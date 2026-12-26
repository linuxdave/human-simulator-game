"""Lower Nibbling: the drains under the town. A flooded hall of brick vaults, two tunnels, a pump room and a very long pipe down to the sea.
   python3 make_drains.py <project folder>      ->  assets/drains, data/districts/drains.json, data/slide.json, data/drains.json, drains/* in data/collision.json
Built by script from the town's own brick and stone pictures. Here +x is east, +z south, y = 0 the floor of the hall; the whole thing is put down at AT."""
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
exec(open(os.path.join(HERE, 'make_level.py')).read().split('# ---- the home:')[0].replace('assets/level', 'assets/drains').replace("; lighten('wood_painted_flat", "; 0 and lighten('wood_painted_flat").replace("; lighten('concrete_smooth", "; 0 and lighten('concrete_smooth").replace("'paint_diff.jpg'", "'../../level/textures/paint_diff.jpg'").replace("'tile_diff.jpg'", "'../../level/textures/tile_diff.jpg'"))
HOLE = (-4.45, 0.22, 22.90)      # a real manhole cover in the old street
B, NX, NZ, A, RISE_, SPRING, WATER, PATH = 6.4, 6, 5, 3.2, 2.6, 5.2, 0.55, 0.85; HX, HZ = B * NX, B * NZ / 2; AT = (HOLE[0] - A, 400.0, HOLE[2])
BRICK, BRICK2, BLOCK, SLAB_, COBBLE_ = mat('drain_brick', (1, 1, 1), 'brick_small_02', .8), mat('drain_brick_red', (1, 1, 1), 'brick_small_03', .8), mat('drain_block', (1, 1, 1), 'brick_large_03', .8), mat('drain_slab', (1, 1, 1), 'pavement_cobblestone_big_01', .8), mat('drain_cobble', (1, 1, 1), 'cobble_02b', .8)
SMOOTH, IRON, RUST, PLANK, CHINA, BRASS = mat('drain_stone', (.82, .77, .67), 'concrete_smooth_02', .7), mat('drain_iron', (.10, .10, .11), 'concrete_smooth_03', .5, .7), mat('drain_rust', (.34, .17, .09), 'concrete_smooth_03', .7, .35), mat('drain_plank', (.62, .44, .28), 'wood_base_01', .7), mat('drain_china', (.93, .93, .90), None, .12), mat('drain_brass', (.80, .55, .20), None, .3, 1.0)
WATER_, LAMP = mat('drain_water', (.1, .3, .3), None, .1), mat('drain_lamp', (1, .8, .5), None, .5, 0, (1, .72, .36))


class M(Mesh):
    def tri(self, mat, pos, nor, uv, idx, col=None):
        if col is not None and np.ndim(col) == 2: super().tri(mat, pos, nor, uv, idx); self.m[mat][4][-1] = np.c_[col, np.ones(len(col))] if np.shape(col)[1] == 3 else np.asarray(col)
        else: super().tri(mat, pos, nor, uv, idx, col)
    def surf(self, m, P_, UV, flip=False, col=None, N=None):
        """a bent sheet from a grid of points; the front is du x dv"""
        P_ = np.asarray(P_, float); n, k = P_.shape[:2]; UV = np.asarray(UV, float)
        if N is None: a, b = np.gradient(P_, axis=0), np.gradient(P_, axis=1); N = np.cross(a, b); N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-9
        i, j = np.meshgrid(np.arange(n - 1), np.arange(k - 1), indexing='ij'); q = (i * k + j).ravel(); T = np.concatenate([np.c_[q, q + k, q + 1], np.c_[q + k, q + k + 1, q + 1]])
        V = P_.reshape(-1, 3); ar = np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1); T = T[ar > 1e-7]
        if flip: T = T[:, ::-1]; N = -N
        self.tri(m, V, N.reshape(-1, 3), UV.reshape(-1, 2), T.ravel(), None if col is None else np.asarray(col).reshape(-1, 3))
    def lathe(self, m, prof, at=(0, 0, 0), seg=28, uv=.5, inside=False, a0=0.0, a1=2 * math.pi, col=None):
        p = np.asarray(prof, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; a = np.linspace(a0, a1, seg + 1); R = max(p[:, 0].max(), .05)
        P_ = np.stack([np.outer(np.cos(a), p[:, 0]) + at[0], np.tile(p[:, 1], (seg + 1, 1)) + at[1], np.outer(np.sin(a), p[:, 0]) + at[2]], 2); UV = np.stack([np.repeat((a * R * uv)[:, None], len(p), 1), np.tile(-L * uv, (seg + 1, 1))], 2); self.surf(m, P_, UV, flip=not inside, col=col)


ell = lambda t: RISE_ * np.sqrt(np.clip(1 - (t / A) ** 2, 0, 1)); dark = lambda v: np.repeat(np.asarray(v)[..., None], 3, -1); BK, BL = 1 / 2.5, 1 / 2.6
def arc(phi, a=A, b=RISE_): t = np.linspace(0, np.abs(phi).max(), 200); s = np.r_[0, np.cumsum(np.hypot(np.diff(a * np.sin(t)), np.diff(b * np.cos(t))))]; return np.sign(phi) * np.interp(np.abs(phi), t, s)


# ---- one bay of the ceiling: two barrels crossing ---------------------------------------------------------------------
def vault(name, hole=0.0):
    m = M(); pm = np.linspace(0, math.pi / 2, 17); s = np.linspace(-1, 1, 25)
    for k in range(4):
        ph = np.outer(pm, s); x, y, z = A * np.sin(ph), RISE_ * np.cos(ph), np.repeat((A * np.sin(pm))[:, None], 25, 1)
        if hole: r = np.hypot(x, z); f = np.where(r < hole, hole / np.maximum(r, 1e-6), 1.0); x, z = np.where(r < 1e-6, hole * np.sin(s * math.pi / 4)[None, :], x * f), np.where(r < 1e-6, hole * np.cos(s * math.pi / 4)[None, :], z * f); y = np.maximum(ell(x), ell(z))
        P_ = np.stack([x, y + SPRING, z], 2); n = np.stack([-x / A ** 2, -y / RISE_ ** 2, 0 * x], 2); n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-9; R = ry(k * math.pi / 2); shade_ = .50 + .50 * np.clip(y / RISE_, 0, 1) ** .7
        P_, n = P_ @ R.T, n @ R.T; a, b = np.gradient(P_, axis=0), np.gradient(P_, axis=1); flip = (np.cross(a, b) * n).sum() < 0; m.surf(BRICK, P_, np.stack([z * BK, arc(ph) * BK], 2), flip, dark(shade_), N=-n if flip else n)
    if hole: m.lathe(BLOCK, [(hole + .30, SPRING + ell(hole) - .10), (hole - .06, SPRING + ell(hole) - .16), (hole - .06, SPRING + ell(hole) + .45)], uv=BL, inside=True, seg=32)
    m.save(name)
def rib(name, wide=.72):
    m = M(); ph = np.linspace(-math.pi / 2, math.pi / 2, 33); ai, bi, ao, bo = A - .34, RISE_ - .24, A + .03, RISE_ + .06; L = arc(ph, ai, bi); w = wide / 2
    inner = np.c_[ai * np.sin(ph), SPRING + bi * np.cos(ph)]; outer = np.c_[ao * np.sin(ph), SPRING + bo * np.cos(ph)]; sh = .6 + .4 * np.cos(ph) ** .6; col = dark(np.stack([sh, sh], 1))
    m.surf(BLOCK, np.stack([np.c_[inner, np.full(33, z)] for z in (-w, w)], 1), np.stack([np.c_[L * BL, np.full(33, z * BL)] for z in (-w, w)], 1), True, col)
    for z, f in ((w, True), (-w, False)): m.surf(BLOCK, np.stack([np.c_[inner, np.full(33, z)], np.c_[outer, np.full(33, z)]], 1), np.stack([np.c_[L * BL, np.zeros(33)], np.c_[L * BL, np.full(33, .34 * BL)]], 1), f, col)
    m.save(name)
def column(name, half=False):
    m = M(); a = (0, 2 * math.pi) if not half else (0, math.pi); seg = 28 if not half else 14
    m.box(BLOCK, (0, .20, 0 if not half else .26), (1.12, 1.0, 1.12 if not half else .60), .03, uv=BL)
    m.lathe(SMOOTH, [(.56, .70), (.58, .78), (.55, .86), (.47, .90), (.46, .94), (.50, .99), (.49, 1.05), (.42, 1.09), (.415, 1.6), (.405, 2.6), (.385, 3.6), (.355, 4.34), (.39, 4.36), (.40, 4.42), (.37, 4.46), (.37, 4.50), (.40, 4.62), (.50, 4.82), (.60, 4.92), (.60, 4.98)], seg=seg, uv=.45, a0=a[0], a1=a[1])
    m.box(SMOOTH, (0, 5.09, 0 if not half else .30), (1.26, .24, 1.26 if not half else .66), .02, uv=.45); m.save(name)


# ---- walls, one bay wide, looking towards +z ---------------------------------------------------------------------------
OPEN, FOOT = 2.2, 2.3      # half the width of a tunnel, and where its arch begins
def wall(name, opening=None):
    m = M(); lo, hi = -.3, 8.1; xs = np.unique(np.r_[np.linspace(-A, A, 17), np.linspace(-OPEN, OPEN, 25), -OPEN, OPEN]) if opening == 'tunnel' else np.linspace(-A, A, 17) if opening is None else np.unique(np.r_[np.linspace(-A, A, 17), np.linspace(-.8, .8, 21)])
    for a, b in zip(xs, xs[1:]):
        c = (a + b) / 2; f = (lambda x: lo) if opening is None or abs(c) > (OPEN if opening == 'tunnel' else .8) else (lambda x: FOOT + math.sqrt(max(OPEN ** 2 - x * x, 0))) if opening == 'tunnel' else (lambda x: 2.7 + math.sqrt(max(.64 - x * x, 0)))
        for y0, y1 in (((f(a), hi), (f(b), hi)),) if opening != 'pipe' or abs(c) > .8 else (((f(a), hi), (f(b), hi)), ((lo, 2.7 - math.sqrt(max(.64 - a * a, 0))), (lo, 2.7 - math.sqrt(max(.64 - b * b, 0))))):
            t = np.linspace(0, 1, 12)[None, :]; ya, yb = y0[0] + (y0[1] - y0[0]) * t, y1[0] + (y1[1] - y1[0]) * t; Y = np.r_[ya, yb]; Xx = np.r_[np.full((1, 12), a), np.full((1, 12), b)]; P_ = np.stack([Xx, Y, 0 * Y], 2); sh = .55 + .45 * np.clip((Y + .2) / 2.2, 0, 1) * np.clip((8.4 - Y) / 2.2, .3, 1); m.surf(BRICK, P_, P_[..., :2] * BK, False, dark(sh))
    if opening != 'tunnel':
        for x0, x1 in ([(-A, A)] if opening is None else [(-A, A)]): m.box(BLOCK, ((x0 + x1) / 2, .45, .05), (x1 - x0, 1.5, .16), .03, uv=BL)
    else:
        for s in (-1, 1): m.box(BLOCK, (s * (OPEN + A) / 2 + s * .0, .45, .05), (A - OPEN, 1.5, .16), .03, uv=BL)
        ph = np.linspace(-math.pi / 2, math.pi / 2, 25); r0, r1 = OPEN - .02, OPEN + .46; z = .16; i, o = np.c_[r0 * np.sin(ph), FOOT + r0 * np.cos(ph)], np.c_[r1 * np.sin(ph), FOOT + r1 * np.cos(ph)]; L = ph * OPEN
        m.surf(BLOCK, np.stack([np.c_[i, np.full(25, z)], np.c_[o, np.full(25, z)]], 1), np.stack([np.c_[L * BL, np.zeros(25)], np.c_[L * BL, np.full(25, .46 * BL)]], 1), True); m.surf(BLOCK, np.stack([np.c_[o, np.full(25, z)], np.c_[o, np.full(25, -.02)]], 1), np.stack([np.c_[L * BL, np.zeros(25)], np.c_[L * BL, np.full(25, .1)]], 1), True); m.surf(BLOCK, np.stack([np.c_[i, np.full(25, -.3)], np.c_[i, np.full(25, z)]], 1), np.stack([np.c_[L * BL, np.zeros(25)], np.c_[L * BL, np.full(25, .2)]], 1), True)
        for s in (-1, 1): m.box(BLOCK, (s * (OPEN + .22), (FOOT - .3) / 2, 0), (.48, FOOT + .3, .34), .03, uv=BL)
    if opening == 'pipe':
        m.lathe(RUST, [(.80, 0), (.80, .55), (.98, .55), (.98, .40), (.86, .38), (.86, -.05)], seg=24, uv=.5, inside=True); e = m.m[RUST]; e[0][-1] = e[0][-1] @ rx(math.pi / 2).T + [0, 2.7, 0]; e[1][-1] = e[1][-1] @ rx(math.pi / 2).T
        m.lathe(BRICK, [(.02, -5.0), (.79, -5.0), (.79, .5)], seg=24, uv=BK, inside=True, col=dark(np.full((25, 3), .25))); e = m.m[BRICK]; e[0][-1] = e[0][-1] @ rx(math.pi / 2).T + [0, 2.7, 0]; e[1][-1] = e[1][-1] @ rx(math.pi / 2).T
    m.box(SMOOTH, (0, 5.20, .07), (B, .22, .22), .02, uv=.45); m.save(name)


# ---- floors and paths ---------------------------------------------------------------------------------------------------
POOL = (.95, 5.45, -2.25, 2.25)
def ground():
    m = M(); x0, x1, z0, z1 = POOL
    for a, b, c, d in ((x1, HX, -HZ, HZ), (0, x1, -HZ, z0), (0, x1, z1, HZ), (0, x0, z0, z1)):
        nx, nz = max(2, int((b - a) / 3) + 1), max(2, int((d - c) / 3) + 1); X_, Z_ = np.meshgrid(np.linspace(a, b, nx), np.linspace(c, d, nz), indexing='ij'); m.surf(COBBLE_, np.stack([X_, 0 * X_ - .15, Z_], 2), np.stack([X_ / 2, Z_ / 2], 2), True)
    for (a, c), (b, d) in (((x0, z1), (x0, z0)), ((x1, z0), (x1, z1)), ((x0, z0), (x1, z0)), ((x1, z1), (x0, z1))): m.quad(BRICK, (a, -4.2, c), (b, -4.2, d), (b, .5, d), (a, .5, c), BK)
    m.quad(COBBLE_, (x0, -4.2, z0), (x0, -4.2, z1), (x1, -4.2, z1), (x1, -4.2, z0), .5); m.save('ground')
def way(m, x0, x1, z0, z1, top=PATH, cap=SLAB_, edge=.26):      # a stone causeway with a kerb
    m.box(BLOCK, ((x0 + x1) / 2, (top - .3) / 2 - .06, (z0 + z1) / 2), (x1 - x0, top + .18, z1 - z0), .02, uv=BL, skip=((1, -1),)); X_, Z_ = np.meshgrid([x0 + edge, x1 - edge], [z0 + edge, z1 - edge], indexing='ij'); m.surf(cap, np.stack([X_, 0 * X_ + top + .006, Z_], 2), np.stack([X_ / 2, Z_ / 2], 2), True)
def paths():
    m = M(); x0, x1, z0, z1 = POOL; way(m, 0, x0, -A, A); way(m, x1, B + .2, -A, A); way(m, x0, x1, -A, z0); way(m, x0, x1, z1, A); way(m, B + .2, 19.8, -1.35, 1.35); way(m, 14.8, 17.2, -HZ + 2.2, -1.35); way(m, 21.2, 23.6, 5.4, HZ - 2.2); way(m, 13.2, 18.8, -HZ, -HZ + 2.2); way(m, 19.6, 25.2, HZ - 2.2, HZ)      # a landing in front of each tunnel
    m.box(BLOCK, (25.6, .40, 0), (11.6, 1.10, 10.8), .03, uv=BL); m.quad(PLANK, (19.95, 1.0, -5.25), (19.95, 1.0, 5.25), (31.25, 1.0, 5.25), (31.25, 1.0, -5.25), .5, along=(1, 0, 0))
    for i in range(3): m.box(BLOCK, (19.8 - .0 - .14 * (i + 1), PATH - .0 + .05 - .05 * i, 0), (.3, .1, 2.6), .02, uv=BL)
    m.save('paths')
def water_sheet(name, x0, x1, z0, z1, step=1.0):
    m = M(); X_, Z_ = np.meshgrid(np.linspace(x0, x1, max(2, int((x1 - x0) / step) + 1)), np.linspace(z0, z1, max(2, int((z1 - z0) / step) + 1)), indexing='ij'); m.surf(WATER_, np.stack([X_, 0 * X_, Z_], 2), np.stack([X_, Z_], 2), True); m.save(name)


# ---- a tunnel along any line: walls, arch, two paths and a gutter between them ---------------------------------------
GUT = 1.05
def sweep(m, line, sections):
    line = np.asarray(line, float); d = np.gradient(line, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); s = np.stack([-d[:, 2], 0 * d[:, 0], d[:, 0]], 1); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]      # s: to the right
    for mt, pts, sc, sh in sections:
        p = np.asarray(pts, float); w = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; P_ = line[:, None] + s[:, None] * p[None, :, :1] + np.array([0, 1.0, 0]) * p[None, :, 1:]; m.surf(mt, P_, np.stack([np.repeat((L * sc)[:, None], len(p), 1), np.tile(w * sc, (len(line), 1))], 2), False, dark(np.tile(np.broadcast_to(sh, len(p)), (len(line), 1))))
def tunnel(name, line, end=False):
    m = M(); ph = np.linspace(-math.pi / 2, math.pi / 2, 21); up = np.c_[OPEN * np.sin(ph), FOOT + OPEN * np.cos(ph)]; prof = np.r_[[[-OPEN, PATH], [-OPEN, 1.5]], up, [[OPEN, 1.5], [OPEN, PATH]]]; sh = .62 + .38 * np.sin(np.linspace(0, math.pi, len(prof))) ** .5
    sweep(m, line, [(BRICK, prof, BK, sh), (SLAB_, [[-OPEN, PATH], [-GUT, PATH]][::-1], .5, .8), (SLAB_, [[GUT, PATH], [OPEN, PATH]][::-1], .5, .8), (BLOCK, [[-GUT, PATH], [-GUT, -.15]][::-1], BL, [.5, .9]), (BLOCK, [[GUT, -.15], [GUT, PATH]][::-1], BL, [.9, .5]), (COBBLE_, [[-GUT, -.15], [GUT, -.15]][::-1], .5, .6), (WATER_, [[-GUT, WATER], [GUT, WATER]][::-1], 1.0, 1.0)])
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]; d = np.gradient(np.asarray(line, float), axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); k = np.interp(np.arange(3.2, L[-1], 6.4), L, np.arange(len(L)))
    for q in k:      # a stone arch every six metres
        i = int(round(q)); t = d[i]; r = np.array([-t[2], 0, t[0]]); a = np.linspace(-math.pi / 2, math.pi / 2, 17); pr = np.r_[[[-1, PATH]], np.c_[np.sin(a), FOOT + OPEN * np.cos(a) - .16 * np.cos(a)], [[1, PATH]]]; pr[:, 0] = np.where(np.abs(pr[:, 0]) >= .999, np.sign(pr[:, 0]) * (OPEN - .16), pr[:, 0] * (OPEN - .16)); wl = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pr, axis=0), axis=1))]; c = np.asarray(line[i], float)
        g = lambda e, k_=1.0: c + r * (pr[:, :1] * k_) + np.array([0, 1.0, 0]) * (pr[:, 1:] + (k_ - 1) * 2.2 * (pr[:, 1:] > FOOT)) + t * e
        m.surf(BLOCK, np.stack([g(-.3), g(.3)], 1), np.stack([np.c_[wl * BL, np.zeros(len(wl))], np.c_[wl * BL, np.full(len(wl), .6 * BL)]], 1), True)
        for e, f in ((.3, True), (-.3, False)): m.surf(BLOCK, np.stack([g(e), g(e, 1.09)], 1), np.stack([np.c_[wl * BL, np.zeros(len(wl))], np.c_[wl * BL, np.full(len(wl), .1)]], 1), f)
    m.save(name)


# ---- the pump room: round, with a dome, a basin, and an enormous cistern on the wall --------------------------------
PR, PC, BASIN = 9.0, (54.0, 0.0, -48.0), 4.2; SPOUT = [0, 0]
def pump_room():
    m = M(); half = math.asin(OPEN / PR); a = np.unique(np.r_[np.linspace(0, 2 * math.pi, 73), np.linspace(math.pi - half, math.pi + half, 21)])
    for p, q in zip(a, a[1:]):
        c = (p + q) / 2; f = (lambda t: PATH) if abs(c - math.pi) > half else (lambda t: FOOT + math.sqrt(max(OPEN ** 2 - (PR * math.sin(t)) ** 2, 0))); t = np.linspace(0, 1, 9); P_ = np.stack([np.stack([np.full(9, PR * math.cos(e)), f(e) + (6 - f(e)) * t, np.full(9, PR * math.sin(e))], 1) for e in (p, q)]); UV = np.stack([np.stack([np.full(9, e * PR * BK), P_[k][:, 1] * BK], 1) for k, e in enumerate((p, q))]); m.surf(BRICK, P_, UV, False, dark(.6 + .4 * np.clip(t, 0, 1) * np.ones((2, 1))))
    b = np.linspace(0, math.pi / 2, 13); m.lathe(BRICK, np.c_[PR * np.cos(b), 6 + 4.2 * np.sin(b)], seg=64, uv=BK, inside=True)
    for k in range(8):
        e = k * math.pi / 4 + math.pi / 8; c, s = math.cos(e), math.sin(e); m.box(BLOCK, ((PR - .1) * c, 3.4, (PR - .1) * s), (.5, 5.2, .7), .03, ry(-e), uv=BL); b2 = np.linspace(0, 1.45, 15); m.tube(BLOCK, np.c_[(PR - .08) * np.cos(b2) * c, 6 + 4.1 * np.sin(b2), (PR - .08) * np.cos(b2) * s], .20, 8, BL)
    m.lathe(SMOOTH, [(PR + .02, 5.84), (PR - .26, 5.88), (PR - .28, 6.06), (PR + .02, 6.12)], seg=64, uv=.45, inside=True); m.lathe(SLAB_, [(BASIN + .4, PATH), (PR, PATH)], seg=64, uv=.5, inside=True); m.lathe(SMOOTH, [(BASIN, PATH - .5), (BASIN, PATH + .10), (BASIN + .42, PATH + .10), (BASIN + .42, PATH)], seg=64, uv=.45, inside=True); m.lathe(BRICK, [(SR, -3.7), (3.2, -3.4), (BASIN, -2.6), (BASIN, PATH - .4)], seg=64, uv=BK, inside=True)
    # the cistern, its pipes and its valve wheels
    x = PR - 1.25; m.box(CHINA, (x + .1, 5.15, 0), (2.5, 3.0, 7.0), .30); m.box(CHINA, (x + .1, 6.80, 0), (2.75, .36, 7.35), .15); m.box(BRASS, (x - 1.17, 5.6, 0), (.05, .55, 2.2), .02); m.tube(RUST, [(x - .2, 3.7, 0), (x - .2, 2.6, 0), (x - .7, 1.9, 0), (x - 2.2, 1.55, 0), (x - 3.2, 1.5, 0), (x - 3.7, 1.2, 0)], .34, 16, .5); SPOUT[:] = [x - 3.7, 1.2]; m.tube(BRASS, [(x - 3.7 + .857 * .20, 1.2 + .514 * .20, 0), (x - 3.7 - .857 * .035, 1.2 - .514 * .035, 0)], .41, 20)
    for z in (-1.6, 1.6): m.tube(RUST, [(x + .3, 6.8, z), (x + .3, 7.4, z), (x - .6, 8.1, z)], .16, 10, .5); m.box(IRON, (x + .2, 3.72, z), (1.3, .16, .16), .02)
    m.tube(BRASS, [(x - 1.15, 5.95, 2.6), (x - 1.7, 5.95, 2.6), (x - 2.6, 5.95, .9), (x - 4.6, 6.0, 0)], .055, 8); m.lathe(BRASS, [(.0, 5.95), (.12, 5.96), (.13, 6.04), (0, 6.06)], (x - 4.6, 0, 0), 14)
    for e in (1.0, 2.2, 4.1, 5.3): c, s = math.cos(e), math.sin(e); m.tube(RUST, [((PR - .35) * c, .85, (PR - .35) * s), ((PR - .35) * c, 5.9, (PR - .35) * s)], .13, 10, .5)
    m.save('pump_room')
def trickle():      # what runs out of the copper pipe, down into the basin
    m = M(); a = np.linspace(-math.pi, math.pi, 17); t = np.linspace(-.02, .80, 22); v = np.array([-.857, -.514]) * 1.5; r = .27 - .07 * np.clip(t / .5, 0, 1); x, y = SPOUT[0] + .02 + v[0] * t, SPOUT[1] + v[1] * t - 4.9 * np.maximum(t, 0) ** 2; dx, dy = np.gradient(x), np.gradient(y); L = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]; n = np.hypot(dx, dy); nx, ny = -dy / n, dx / n
    P_ = np.stack([x[:, None] + nx[:, None] * r[:, None] * np.cos(a), y[:, None] + ny[:, None] * r[:, None] * np.cos(a), r[:, None] * np.sin(a)], 2); f = (np.cross(np.gradient(P_, axis=0), np.gradient(P_, axis=1)) * (P_ - np.stack([x, y, 0 * x], 1)[:, None])).sum() < 0; m.surf(WATER_, P_, np.stack([np.tile(a * .27, (len(t), 1)), np.repeat(-L[:, None], 17, 1)], 2), f); m.save('trickle')
def chain(): m = M(); m.tube(BRASS, [(0, 0, 0), (0, -2.55, 0)], .022, 6); m.lathe(CHINA, [(0, -3.14), (.10, -3.10), (.13, -2.96), (.10, -2.80), (.05, -2.68), (.055, -2.6), (0, -2.55)], seg=16); m.save('chain')


# ---- the long pipe ------------------------------------------------------------------------------------------------------
SR = 2.0
KNOTS = np.array([(54, -3.6, -48), (56.2, -8.2, -48), (60, -12.8, -47.6), (67, -16.4, -46), (79, -19.6, -40), (88, -22.6, -27), (89, -25.4, -10), (80, -28.2, 5), (63, -30.8, 10), (47, -33.4, 2), (41, -36.4, -14), (48, -39.6, -30), (64, -42.6, -37), (80, -45.8, -29), (86, -49, -12), (78, -52, 4), (61, -54.6, 14), (41, -56.8, 20), (20, -58.8, 20), (2, -60.6, 14), (-16, -61.8, 10), (-34, -62.6, 10)], float)
def slide_line(step=1.0):
    from scipy.interpolate import CubicSpline
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(KNOTS, axis=0), axis=1) ** .5)]; f = CubicSpline(t, KNOTS, bc_type=((1, KNOTS[1] - KNOTS[0]), (1, KNOTS[-1] - KNOTS[-2])) if False else 'natural'); q = f(np.linspace(0, t[-1], 6000)); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; n = int(L[-1] / step); return np.stack([np.interp(np.linspace(0, L[-1], n + 1), L, q[:, k]) for k in range(3)], 1)
LINE = slide_line(); D = np.gradient(LINE, axis=0); D /= np.linalg.norm(D, axis=1, keepdims=True); U = np.array([0, 1.0, 0]) - D * D[:, 1:2]; U /= np.linalg.norm(U, axis=1, keepdims=True); S_ = np.cross(D, U)
def pipe():
    names = []; n = len(LINE); a = np.linspace(-math.pi, math.pi, 25); w = np.linspace(-.86, .86, 11)      # 0 is the bottom
    for k in range(0, n - 1, 16):
        i = np.arange(k, min(k + 17, n)); m = M(); c, u, s, v = LINE[i][:, None], U[i][:, None], S_[i][:, None], i * 1.0; ring = lambda r, ang: c - u * (r * np.cos(ang))[None, :, None] + s * (r * np.sin(ang))[None, :, None]
        P_ = ring(SR, a); nn = c - P_; nn /= np.linalg.norm(nn, axis=2, keepdims=True); x, y = np.gradient(P_, axis=0), np.gradient(P_, axis=1); f = (np.cross(x, y) * nn).sum() < 0; m.surf(BRICK, P_, np.stack([np.repeat((v * BK)[:, None], 25, 1), np.tile(a * SR * BK, (len(i), 1))], 2), f, dark(np.tile(.62 + .38 * np.abs(a / math.pi), (len(i), 1))), N=-nn if f else nn)
        P_ = ring(SR - .09, w); f = (np.cross(np.gradient(P_, axis=0), np.gradient(P_, axis=1)) * u).sum() < 0; m.surf(WATER_, P_, np.stack([np.tile(w * SR, (len(i), 1)), np.repeat(-v[:, None], 11, 1)], 2), f)
        for j in i[:-1]:
            if j % 6 == 3:      # a stone ring every six metres
                b = np.linspace(.95, 2 * math.pi - .95, 25); cc, uu, ss, t = LINE[j], U[j], S_[j], D[j]; g = lambda r, e: cc + t * e - uu * (r * np.cos(b))[:, None] + ss * (r * np.sin(b))[:, None]; L = b * SR * BL
                P_ = np.stack([g(SR - .14, -.28), g(SR - .14, .28)], 1); f = (np.cross(np.gradient(P_, axis=0), np.gradient(P_, axis=1)) * (cc - P_)).sum() < 0; m.surf(BLOCK, P_, np.stack([np.c_[L, 0 * L], np.c_[L, 0 * L + .56 * BL]], 1), f)
                for e in (-.28, .28): P_ = np.stack([g(SR - .14, e), g(SR + .02, e)], 1); f = (np.cross(np.gradient(P_, axis=0), np.gradient(P_, axis=1)) * t * np.sign(e)).sum() < 0; m.surf(BLOCK, P_, np.stack([np.c_[L, 0 * L], np.c_[L, 0 * L + .06]], 1), f)
        names.append(f'pipe_{len(names):02d}'); m.save(names[-1])
    return names
def outfall():      # what sticks out of the cliff; it points along +z and the water comes out of it
    m = M(); m.lathe(BLOCK, [(SR + .55, 0), (SR + .60, -.06), (SR + .60, -.9), (SR + .34, -.95), (SR + .34, -7.0)], seg=36, uv=BL, inside=True); m.lathe(BLOCK, [(SR, -.35), (SR, -.02), (SR + .55, 0)][::-1], seg=36, uv=BL, inside=False); m.lathe(BRICK, [(SR, -9.0), (SR, 0)], seg=36, uv=BK, inside=True, col=dark(np.tile(np.array([.05, .8]), (37, 1))))
    for e in m.m.values(): e[0] = [p @ rx(math.pi / 2).T for p in e[0]]; e[1] = [p @ rx(math.pi / 2).T for p in e[1]]
    w = np.linspace(-.80, .80, 11); t = np.r_[np.linspace(-6, 0, 7), np.linspace(.25, 3.4, 16)]; drop = np.where(t > 0, .5 * 9.8 * (np.maximum(t, 0) / 6.0) ** 2, 0); P_ = np.stack([np.stack([(SR - .09) * np.sin(w) * (1 - .10 * max(z, 0)), -(SR - .09) * np.cos(w) - d, np.full(11, z)], 1) for z, d in zip(t, drop)]); f = np.cross(np.gradient(P_, axis=0), np.gradient(P_, axis=1))[:, :, 1].sum() < 0; m.surf(WATER_, P_, np.stack([np.tile(w * SR, (len(t), 1)), np.repeat(-(t + drop)[:, None], 11, 1)], 2), f); m.save('outfall')


# ---- up to the street, and the office ------------------------------------------------------------------------------------
def shaft():
    m = M(); y0 = SPRING + ell(1.35) + .4; m.lathe(BRICK, [(1.30, y0 - .1), (1.30, y0 + 9)], seg=32, uv=BK, inside=True, col=dark(np.tile(np.array([.8, 1.0]), (33, 1)))); m.lathe(BLOCK, [(1.30, y0 + 8.6), (1.12, y0 + 8.65), (1.12, y0 + 9.0)], seg=32, uv=BL, inside=True); m.save('shaft')
    m = M(); n = 34
    for s in (-.24, .24): m.tube(IRON, [(0, -2.4, s), (0, y0 + 8.4, s)], .028, 8)
    for i in range(n): y = -2.2 + i * (y0 + 10.4) / n; m.tube(IRON, [(0, y, -.24), (0, y, .24)], .018, 6)
    m.save('ladder')
def cover():      # the lid: a thick iron plate with the town's own picture on it
    t = 'paris_manholecover_01b'; lid = P.material('drain_lid', lambda: {'name': 'drain_lid', 'pbrMetallicRoughness': {'baseColorTexture': tex(t + '_diff.png'), 'metallicFactor': .6, 'roughnessFactor': .55}, 'normalTexture': tex(t + '_ddna.jpg')}); m = M(); a = np.linspace(0, 2 * math.pi, 33); r = .425; k = .262
    for y, f in ((.03, False), (-.03, True)): V = np.r_[[[0, y, 0]], np.c_[r * np.cos(a), np.full(33, y), r * np.sin(a)]]; uv = np.r_[[[.5, .5]], np.c_[.5 + k * np.cos(a), .5 + k * np.sin(a)]]; T = [[0, i + 2, i + 1] if not f else [0, i + 1, i + 2] for i in range(32)]; m.tri(lid, V, [[0, -1 if f else 1, 0]] * 34, uv, np.ravel(T))
    m.lathe(IRON, [(r, .03), (r, -.03)], seg=32); m.save('lid')
def counter():
    m = M(); m.box(PLANK, (0, .52, 0), (5.2, 1.0, .62), .02, uv=.6); m.box(PLANK, (0, 1.06, .02), (5.5, .09, .86), .03, uv=.6, col=(.8, .7, .6))
    for i in range(7): x = -2.25 + i * .75; m.box(PLANK, (x, .55, .33), (.60, .78, .05), .02, uv=.6, col=(.75, .62, .5)); m.box(PLANK, (x, .55, .355), (.44, .60, .03), .02, uv=.6, col=(.95, .85, .7))
    m.box(PLANK, (0, .06, .34), (5.2, .12, .10), .02, uv=.6, col=(.6, .5, .4)); m.save('counter')
def shelf():
    m = M()
    for s in (-1, 1): m.box(PLANK, (s * 1.3, 1.3, 0), (.07, 2.6, .52), .012, uv=.6, grain=1)
    for y in (.12, .74, 1.36, 1.98, 2.57): m.box(PLANK, (0, y, 0), (2.6, .05, .52), .01, uv=.6)
    m.box(PLANK, (0, 1.3, -.25), (2.6, 2.6, .02), 0, uv=.6, col=(.6, .55, .5)); m.save('shelf')
def board(): m = M(); m.box(PLANK, (0, 0, 0), (4.4, .95, .10), .03, uv=.6, col=(.55, .45, .38)); m.box(BRASS, (0, 0, .01), (4.2, .76, .10), .02); m.box(PLANK, (0, 0, .035), (4.06, .64, .09), .01, uv=.6, col=(.42, .30, .22)); [m.tube(IRON, [(x, .45, 0), (x, 2.6, 0)], .02, 6) for x in (-1.8, 1.8)]; m.save('board')
def lamp():      # a caged lamp for the walls and the pipe; it hangs from its own top
    m = M(); m.lathe(IRON, [(.0, 0), (.11, 0), (.12, -.05), (.05, -.10), (.05, -.16), (.13, -.18), (.15, -.24), (0, -.24)][::-1], seg=16); m.lathe(LAMP, [(.10, -.25), (.115, -.36), (.09, -.48), (0, -.53)][::-1], seg=16)
    for i in range(6): e = i * math.pi / 3; c, s = math.cos(e), math.sin(e); m.tube(IRON, [(.145 * c, -.24, .145 * s), (.155 * c, -.40, .155 * s), (.09 * c, -.56, .09 * s), (0, -.60, 0)], .009, 5)
    m.save('lamp')


vault('vault'); vault('vault_hole', 1.35); rib('rib'); column('column'); column('pilaster', True); wall('wall'); wall('wall_tunnel', 'tunnel'); wall('wall_pipe', 'pipe'); ground(); paths(); water_sheet('hall_water', 0, HX, -HZ, HZ); shaft(); cover(); counter(); shelf(); board(); lamp()
N1 = np.array([(16, 0, -16 - i * 1.0) for i in range(23)] + [(26 - 10 * math.cos(e), 0, -38 - 10 * math.sin(e)) for e in np.linspace(0, math.pi / 2, 17)[1:]] + [(26 + i * 1.0, 0, -48) for i in range(1, 20)] + [(PC[0] - math.sqrt(PR ** 2 - OPEN ** 2) + .05, 0, -48)]); N2 = np.array([(22.4, 0, 16 + i * 1.0) for i in range(15)])
tunnel('tunnel_a', N1[:23]); tunnel('tunnel_b', N1[22:40]); tunnel('tunnel_c', N1[39:]); tunnel('tunnel_s', N2); pump_room(); trickle(); chain(); names = pipe(); outfall()
P.save('drains'); print(len(P.nodes), 'models', sum(i['tris'] for i in P.info.values()), 'triangles', len(P.blob) // 1024, 'kB; the pipe is', len(LINE) - 1, 'm long and drops', round(LINE[0, 1] - LINE[-1, 1]), 'm')


# ---- where everything stands ---------------------------------------------------------------------------------------------
items, glows = [], []
def put(asset, x=0.0, y=0.0, z=0.0, yaw=0.0, k=1.0, pack='drains', tip=0.0, roll=0.0):
    R = ry(math.radians(yaw)) @ rx(math.radians(tip)) @ rz(math.radians(roll)) * k; items.append({'pack': pack, 'asset': asset, 'x': [round(float(v), 4) for v in (*R[:, 0], *R[:, 1], *R[:, 2], x + AT[0], y + AT[1], z + AT[2])]})
def glow(x, y, z, far=8.0, power=1.6, color=(1.0, .72, .40), **kw): glows.append({'at': [round(float(v), 3) for v in (x + AT[0], y + AT[1], z + AT[2])], 'far': far, 'power': power, 'color': list(color), **kw})
WARM, TEAL, PINK, LIME, COOL = (1.0, .70, .38), (.20, .85, .78), (1.0, .35, .62), (.55, 1.0, .35), (.62, .80, 1.0)
zs = [B * (k + .5) - HZ for k in range(NZ)]
for i in range(NX):
    for k in range(NZ): put('vault_hole' if (i, k) == (0, 2) else 'vault', B * (i + .5), 0, zs[k])
    for z in np.arange(NZ + 1) * B - HZ: put('rib', B * (i + .5), 0, z)
    put({2: 'wall_tunnel', 1: 'wall_pipe', 4: 'wall_pipe'}.get(i, 'wall'), B * (i + .5), 0, -HZ, 0); put({3: 'wall_tunnel', 0: 'wall_pipe', 5: 'wall_pipe'}.get(i, 'wall'), B * (i + .5), 0, HZ, 180)
for k in range(NZ):
    for x in np.arange(NX + 1) * B: put('rib', x, 0, zs[k], 90)
    put('wall_pipe' if k in (0, 4) else 'wall', 0, 0, zs[k], 90); put('wall_pipe' if k in (0, 4) else 'wall', HX, 0, zs[k], -90)
for i in range(NX + 1):
    for k in range(NZ + 1):
        x, z = B * i, B * k - HZ; ex, ez = i in (0, NX), k in (0, NZ)
        if ex and ez: put('column', x, 0, z)
        elif ez: put('pilaster', x, 0, z, 0 if k == 0 else 180)
        elif ex: put('pilaster', x, 0, z, 90 if i == 0 else -90)
        else: put('column', x, 0, z)
put('ground'); put('paths'); put('hall_water', 0, WATER, 0); put('shaft', 3.2, 0, 0); put('ladder', 2.06, 0, 0)
for n in ('tunnel_a', 'tunnel_b', 'tunnel_c', 'tunnel_s'): put(n)
put('wall_pipe', 22.4, 0, 30.0, 180); put('pump_room', *PC)
for n in names: put(n)
# lamps: on the columns beside the way in, dim and green in the far corners, along the tunnels and the pipe
def hang(x, y, z, color=WARM, far=8.0, power=1.7, k=1.3): put('lamp', x, y, z, 0, k); glow(x, y - .5 * k, z, far, power, color)
for x in (6.4, 12.8, 19.2): [hang(x, 7.42, z, WARM, 9.0, 2.0) for z in ((0,) if x < 19 else (-6.4, 6.4))]
for x, z in ((9.6, -12.8), (28.8, -12.8), (9.6, 12.8), (32.0, 12.8), (35.6, -3.2)): glow(x, 1.1, z, 10.0, 1.3, TEAL)
for x, z in ((16, -9.6), (22.4, 11.0)): hang(x, 7.42, z, WARM, 9.0, 1.7)
line = np.r_[N1, N2]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(N1, axis=0), axis=1))]
for q in np.arange(6.4, L[-1], 9.6): p = [np.interp(q, L, N1[:, j]) for j in range(3)]; hang(p[0], FOOT + OPEN - .15, p[2], WARM, 7.5, 1.6)
for z in (21.0, 28.0): hang(22.4, FOOT + OPEN - .15, z, LIME if z > 25 else WARM, 7.0, 1.4)
for e in (.9, 2.35, 3.9, 5.4): put('barn_lamp', PC[0] + (PR - .30) * math.cos(e), 3.6, PC[2] + (PR - .30) * math.sin(e), 90 - math.degrees(e) + 180, 1.3, 'lost'); glow(PC[0] + (PR - .95) * math.cos(e), 3.3, PC[2] + (PR - .95) * math.sin(e), 9.0, 1.7, WARM)
glow(PC[0], 7.4, PC[2], 11.0, 1.2, COOL)
for n, i in enumerate(range(12, len(LINE) - 12, 15)): p = LINE[i] + U[i] * (SR - .20); hang(*p, (WARM, TEAL, PINK, LIME)[n % 4], 11.0, 2.6, .8)

# the office of Lost Property
OX = 25.6; put('counter', 21.6, 1.0, 0, -90); put('board', 21.4, 4.55, 0, -90)
for i, (x, z, yaw) in enumerate(((23.4, -5.05, 0), (26.1, -5.05, 0), (28.8, -5.05, 0), (30.95, -3.4, -90), (30.95, 3.4, -90), (28.8, 5.05, 180), (26.1, 5.05, 180))): put('shelf', x, 1.0, z, yaw)
SH = (.145, .765, 1.385, 2.005); rr = np.random.default_rng(8)
def on(shelf_, row, along, asset, pack, k=1.0, yaw=0.0, up=0.0):
    x, z, a = ((23.4, -5.05, 0), (26.1, -5.05, 0), (28.8, -5.05, 0), (30.95, -3.4, -90), (30.95, 3.4, -90), (28.8, 5.05, 180), (26.1, 5.05, 180))[shelf_]; q = math.radians(a); put(asset, x + along * math.cos(q), 1.0 + SH[row] + up, z - along * math.sin(q), a + yaw, k, pack)
for s, r, a, n, p, k, y in ((0, 0, -.8, 'basket', 'farm', .9, 0), (0, 0, .1, 'boombox', 'things', .8, 12), (0, 0, .85, 'trainer', 'things', 1.5, 80), (0, 1, -.85, 'flask', 'things', 1.1, 0), (0, 1, -.35, 'flask', 'things', 1.1, 60), (0, 1, .4, 'vase', 'lost', 1.0, 20), (0, 1, .95, 'teacup', 'lost', .8, 40), (0, 2, -.75, 'straw_hat', 'farm_hats', .62, 0), (0, 2, .1, 'crown', 'jungle_hats', .8, 20), (0, 2, .85, 'sea_cap', 'farm_hats', .85, -20), (0, 3, -.6, 'wig_long', 'wigs', .42, 0), (0, 3, .2, 'wig_plait', 'wigs', .42, 0), (0, 3, .9, 'wig_fleece', 'wigs', .7, 0),
                         (1, 0, -.6, 'toy_car', 'things', .8, 75), (1, 0, .7, 'cone', 'things', 1.0, 0), (1, 1, -.9, 'avocado', 'things', .8, 0), (1, 1, -.1, 'turban', 'jungle_hats', .75, 0), (1, 1, .8, 'space_hat', 'things', 1.0, 10), (1, 2, -.8, 'pilot_hat', 'things', 1.0, 0), (1, 2, -.2, 'pilot_hat', 'things', 1.0, 30), (1, 2, .7, 'horns_hat', 'goat_things', .9, 0), (1, 3, -.5, 'teacup', 'lost', .9, 0), (1, 3, .6, 'trainer', 'things', 1.5, 200),
                         (2, 0, -.6, 'crate', 'farm', .72, 8), (2, 0, .4, 'crate', 'farm', .72, -10), (2, 1, -.6, 'house_plant', 'things', .55, 0), (2, 1, .6, 'ring', 'toys', .7, 0), (2, 2, -.6, 'wig_bob', 'wigs', .7, 0), (2, 2, .3, 'trilby', 'hats', 1.6, 20), (2, 2, .9, 'trilby', 'hats', 1.6, -30), (2, 3, 0.0, 'fish', 'things', .8, 90),
                         (3, 0, -.5, 'basket', 'farm', .9, 40), (3, 0, .6, 'cone', 'things', 1.0, 0), (3, 1, 0, 'boombox', 'things', .8, -10), (3, 1, .8, 'flask', 'things', 1.2, 0), (3, 2, -.6, 'rice_hat', 'jungle_hats', .42, 0), (3, 2, .5, 'straw_hat', 'farm_hats', .55, 50), (3, 3, 0, 'toy_car', 'things', .75, 85),
                         (4, 0, -.6, 'crate', 'farm', .72, 20), (4, 0, .6, 'food', 'farm', .7, 0), (4, 1, -.5, 'teacup', 'lost', .9, 90), (4, 1, .5, 'house_plant', 'things', .55, 40), (4, 2, 0, 'space_hat', 'things', 1.0, -15), (4, 3, -.5, 'wig_tail', 'wigs', .6, 0), (4, 3, .6, 'crown', 'jungle_hats', .8, 0),
                         (5, 0, 0, 'toy_car', 'things', .8, 80), (5, 1, -.6, 'trainer', 'things', 1.5, 100), (5, 1, .2, 'trainer', 'things', 1.5, 60), (5, 1, .9, 'flask', 'things', 1.1, 0), (5, 2, -.5, 'sea_cap', 'farm_hats', .85, 10), (5, 2, .5, 'turban', 'jungle_hats', .75, 0), (5, 3, .4, 'cone', 'things', .9, 0),
                         (6, 0, .3, 'boombox', 'things', .8, 5), (6, 0, -.7, 'basket', 'farm', .9, 0), (6, 1, 0, 'vase', 'lost', 1.0, 0), (6, 1, .8, 'avocado', 'things', .7, 0), (6, 2, -.6, 'horns_hat', 'goat_things', .9, 20), (6, 2, .5, 'wig_fleece', 'wigs', .7, 0), (6, 3, -.4, 'teacup', 'lost', .9, 10), (6, 3, .6, 'trilby', 'hats', 1.6, 0)): on(s, r, a, n, p, k, y)
put('glass_lamp', 21.55, 2.105, -1.75, 0, 1.0, 'lost'); glow(21.55, 2.75, -1.75, 5.0, 1.5, (1.0, .62, .25)); put('teacup', 21.6, 2.105, .7, 30, .8, 'lost'); put('glass_lamp', 28.6, 1.71, 2.55, 40, 1.0, 'lost'); glow(28.6, 2.4, 2.55, 5.5, 1.5, (1.0, .62, .25))
put('armchair', 27.2, 1.0, 1.9, 60, 1.25, 'lost'); put('armchair', 29.7, 1.0, 3.9, -150, 1.25, 'lost'); put('paris_table_1', 28.6, 1.0, 2.55, 0, .84, 'town'); put('camera', 24.4, 1.0, 3.4, 215, 1.0, 'lost'); put('paris_coat_rack_01a_1', 23.0, 1.0, 4.5, 0, 1.0, 'town'); put('sofa', 27.4, 1.0, -3.6, 0, 1.0, 'things'); put('doormat_1', 20.7, .87 + .14, 0, 90, .8, 'town'); put('paris_radiator_1', 30.8, 1.0, 0, 90, 1.0, 'town')
put('vespa_1', 33.6, -.05, 7.4, 35, 1.0, 'town', roll=14); put('traffic_sign_1', 10.5, -.6, -6.3, 20, 1.0, 'town', roll=9); put('barrier_1', 33.0, -.1, -7.0, 70, 1.0, 'town'); put('paris_trashcan_01b_1', 12.6, -.3, 8.0, 0, 1.0, 'town', roll=70); put('paris_bistro_chair_1', 30.6, -.1, 10.8, 140, 1.0, 'town', roll=80); put('traffic_sign_1', 34.8, -.9, 11.5, 200, 1.0, 'town', roll=-16)
hang(24.4, 7.42, 0, WARM, 9.0, 1.9); hang(28.8, 7.42, 0, WARM, 9.0, 1.9) if False else glow(28.0, 4.6, 0, 9.0, 1.5, WARM); put('paris_stringlights_geomcache_01a_1', 25.6, 5.2, 0, 0, 1.0, 'town'); put('paris_stringlights_geomcache_01c_1', 12.8, 5.6, 0, 0, 1.0, 'town')

centre = [AT[0] + HX / 2, AT[1], AT[2] - 14]; json.dump({'id': 'drains', 'name': 'Lower Nibbling', 'centre': centre, 'radius': 90, 'lamps': [], 'items': items, 'plants': []}, open(os.path.join(OUT, 'data/districts/drains.json'), 'w'))
w = lambda x, y, z: [round(float(v), 3) for v in (x + AT[0], y + AT[1], z + AT[2])]
json.dump({'at': list(AT), 'hole': list(HOLE), 'water': AT[1] + WATER, 'floor': AT[1] - .15, 'drop': w(3.2, 13.5, 0), 'ladder': w(2.06, WATER, 0), 'pool': [round(v, 3) for v in (POOL[0] + AT[0], POOL[1] + AT[0], POOL[2] + AT[2], POOL[3] + AT[2], AT[1] - 4.2)], 'hall': [AT[0], AT[2] - HZ, AT[0] + HX, AT[2] + HZ], 'pump': {'at': w(*PC), 'r': BASIN, 'deep': AT[1] - 3.4, 'chain': w(PC[0] + PR - 1.25 - 4.6, 5.95, PC[2]), 'hole': SR}, 'office': w(21.6, 1.0, 0), 'counter': w(20.9, 1.0, 0), 'glows': glows, 'shaft': w(3.2, 16.9, 0), 'outfall': [118.95, 1.1, 5.3, 150.0]}, open(os.path.join(OUT, 'data/drains.json'), 'w'), indent=1)
json.dump({'radius': SR, 'line': [w(*p) for p in LINE]}, open(os.path.join(OUT, 'data/slide.json'), 'w'))
F = os.path.join(OUT, 'data/collision.json'); C_ = json.load(open(F)); own = [{'kind': 'own'}]
for n in ('vault', 'vault_hole', 'rib', 'wall', 'wall_tunnel', 'wall_pipe', 'ground', 'paths', 'tunnel_a', 'tunnel_b', 'tunnel_c', 'tunnel_s', 'pump_room', 'shaft', 'counter', 'shelf', 'outfall'): C_['drains/' + n] = own
C_['drains/column'] = [{'kind': 'cyl', 'r': .43, 'h': 5.4, 'at': [0, 2.7, 0]}, {'kind': 'box', 'size': [1.12, 1.0, 1.12], 'at': [0, .2, 0]}]; C_['drains/pilaster'] = [{'kind': 'cyl', 'r': .43, 'h': 5.4, 'at': [0, 2.7, 0]}]
C_['lost/armchair'] = [{'kind': 'box', 'size': [.85, .42, .58], 'at': [0, .24, 0]}, {'kind': 'box', 'size': [.8, .7, .14], 'at': [0, .4, -.25]}]; json.dump(C_, open(F, 'w'), separators=(',', ':')); print(len(items), 'things placed,', len(glows), 'lights')
