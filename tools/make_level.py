"""Builds the few things nobody gives away: the Human's home, the zipline's two ends, the promenade, the sea wall, fences and the three far towers.
They are functional stand-ins, put together from boxes with bevelled edges and dressed in licensed textures, until the child's own art arrives.
   python3 make_level.py <project folder>      (needs data/world_plan.json from make_world.py)"""
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
OUT = os.path.abspath(sys.argv[1]); PLAN = json.load(open(os.path.join(OUT, 'data/world_plan.json'))); P = Pack(os.path.join(OUT, 'assets/level'), 'Built for The Human Simulator; textures from Amazon Lumberyard Bistro (CC BY 4.0) and Poly Haven (CC0)')
rng = np.random.default_rng(11); TT = '../../town/textures/'
def lighten(src, dst, mean, keep):      # an even, pale version of a licensed texture, for painting over
    a = np.asarray(Image.open(os.path.join(OUT, 'assets/town/textures', src)).convert('RGB'), np.float32); g = a.mean(2); g = (g - g.mean()) * keep + mean * 255; Image.fromarray(np.dstack([g] * 3).clip(0, 255).astype(np.uint8)).save(os.path.join(P.dir, 'textures', dst), quality=88)
os.makedirs(os.path.join(OUT, 'assets/level/textures'), exist_ok=True); lighten('wood_painted_flat_grey_01_diff.jpg', 'paint_diff.jpg', 0.84, 1.1); lighten('concrete_smooth_03_diff.jpg', 'tile_diff.jpg', 0.80, 1.0)


def tex(name):
    f = TT + name
    if f not in P.images: P.images.append(f)
    return {'index': P.images.index(f)}
def mat(key, color=(1, 1, 1), t=None, rough=0.75, metal=0.0, emit=None, alpha=None, ext='jpg'):
    def make():
        m = {'name': key, 'pbrMetallicRoughness': {'baseColorFactor': [*color, alpha or 1.0], 'metallicFactor': metal, 'roughnessFactor': rough}}
        if t:
            pale = {'wood_painted_flat_grey_01': 'paint_diff.jpg', 'concrete_smooth_03': 'tile_diff.jpg'}.get(t); n = f'{t}_ddna.jpg'
            if pale: P.images += [] if pale in P.images else [pale]
            m['pbrMetallicRoughness']['baseColorTexture'] = {'index': P.images.index(pale)} if pale else tex(f'{t}_diff.{ext}')
            if os.path.exists(os.path.join(OUT, 'assets/town/textures', n)): m['normalTexture'] = tex(n)
        if emit: m['emissiveFactor'] = list(emit)
        if alpha: m['alphaMode'] = 'BLEND'
        return m
    return P.material(key, make)


GREEN, GREEN2 = mat('home_green', (0.20, 0.52, 0.17), 'wood_painted_flat_grey_01', 0.62), mat('home_green_trim', (0.09, 0.30, 0.09), 'wood_painted_flat_grey_01', 0.55)
RED, ROOF, ROOF2 = mat('home_red', (0.74, 0.07, 0.05), 'wood_painted_flat_grey_01', 0.5), mat('home_roof', (0.80, 0.10, 0.06), 'concrete_smooth_03', 0.7), mat('home_ridge', (0.55, 0.06, 0.05), 'concrete_smooth_03', 0.65)
BLUE, WHITE = mat('home_blue', (0.04, 0.22, 0.78), 'wood_painted_flat_grey_01', 0.42), mat('home_white', (0.93, 0.90, 0.84), 'wood_painted_flat_grey_01', 0.6)
WOOD, DECK, STONE, CAP, PLASTER = mat('wood', (1, 1, 1), 'wood_base_01', 0.7), mat('deck', (0.50, 0.38, 0.26), 'wood_painted_flat_grey_01', 0.75), mat('stone', (1, 1, 1), 'brick_large_01', 0.85), mat('stone_cap', (1, 1, 1), 'concrete_smooth_02', 0.8), mat('plaster', (0.98, 0.93, 0.82), 'plaster_01a', 0.9)
PAVE, COBBLE, CURB, SLAB = mat('pave_brick', (1, 1, 1), 'pavement_brick_01', 0.8), mat('pave_cobble', (1, 1, 1), 'pavement_cobblestone_big_01', 0.75), mat('curb', (0.95, 0.95, 0.95), 'concrete_smooth_01', 0.8), mat('slab', (1, 1, 1), 'pavement_cobblestone_03', 0.8)
MIRROR = mat('mirror', (0.75, 0.78, 0.80), None, 0.03, 1.0)
METAL, GLASS, ROPE = mat('metal', (0.55, 0.57, 0.6), 'metal_clean_01', 0.35, 1.0), mat('glass', (0.04, 0.07, 0.10), None, 0.04), mat('cable', (0.12, 0.12, 0.13), None, 0.4, 0.8)
TOWER, TOWERD = mat('tower_glass', (0.045, 0.17, 0.52), None, 0.35, 0.0, (0.02, 0.05, 0.12)), mat('tower_frame', (0.09, 0.34, 0.90), None, 0.5, 0.0, (0.03, 0.07, 0.16))


COL = {}
def solid(name, at, size, R=None, **kw): COL.setdefault(name, []).append({'kind': 'box', 'at': np.round(np.asarray(at, float), 3).tolist(), 'size': [round(float(abs(v)), 3) for v in size], **({'b': np.round(np.asarray(R).T.reshape(-1), 4).tolist()} if R is not None else {}), **kw})
def ramp(name, a, b, width, thick=0.2, side=(0, 0, 1)):
    a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); x = (b - a) / L; z = np.asarray(side, float); y = np.cross(z, x); y /= np.linalg.norm(y); solid(name, (a + b) / 2 - y * thick / 2, (L, thick, width), np.stack([x, y, z], 1))


class Mesh:
    def __init__(self): self.m = {}
    def tri(self, mat, pos, nor, uv, idx, col=None):
        e = self.m.setdefault(mat, [[], [], [], [], [], 0]); e[0].append(np.asarray(pos, float)); e[1].append(np.asarray(nor, float)); e[2].append(np.asarray(uv, float)); e[3].append(np.asarray(idx) + e[5]); e[4].append(np.ones((len(pos), 4)) if col is None else np.tile([*np.broadcast_to(col, 3), 1.0], (len(pos), 1))); e[5] += len(pos)
    def quad(self, mat, a, b, c, d, uv=1.0, col=None, along=None):
        a, b, c, d = (np.asarray(p, float) for p in (a, b, c, d)); n = np.cross(b - a, d - a); n /= np.linalg.norm(n) + 1e-12; u = (b - a) / (np.linalg.norm(b - a) + 1e-12) if along is None else np.asarray(along, float); v = np.cross(n, u); o = rng.random(2) * 7 if along is None else np.zeros(2)
        self.tri(mat, [a, b, c, d], [n] * 4, [[(p @ u) * uv + o[0], (-(p @ v)) * uv + o[1]] for p in (a, b, c, d)], [0, 1, 2, 0, 2, 3], col)
    def box(self, mat, c, s, ch=0.012, R=None, uv=1.0, col=None, skip=(), grain=0):
        """A box with bevelled edges. grain: which axis the wood runs along."""
        h = np.asarray(s, float) / 2; ch = min(ch, h.min() * 0.45); R = np.eye(3) if R is None else R; c = np.asarray(c, float); off = rng.random(2) * 9; V, NN, UV, I = [], [], [], []
        def face(pts, n):
            k = len(V); ax = int(np.argmax(np.abs(n))); t = [i for i in range(3) if i != ax]
            if grain in t: t = [grain] + [i for i in t if i != grain]
            for p in pts: V.append(c + R @ p); NN.append(R @ n); UV.append([p[t[0]] * uv + off[0], p[t[1]] * uv + off[1]])
            o = np.cross(pts[1] - pts[0], pts[2] - pts[0]) @ n > 0; f = range(1, len(pts) - 1)
            for j in f: I.extend([k, k + j, k + j + 1] if o else [k, k + j + 1, k + j])
        i = h - ch
        for ax in range(3):
            a, b = (ax + 1) % 3, (ax + 2) % 3
            for sg in (-1, 1):
                n = np.zeros(3); n[ax] = sg
                if (ax, sg) in skip: continue
                q = []
                for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)): p = np.zeros(3); p[ax] = sg * h[ax]; p[a] = u * i[a]; p[b] = v * i[b]; q.append(p)
                face(np.array(q), n)
        if ch > 0:
            for ax in range(3):
                a, b = (ax + 1) % 3, (ax + 2) % 3
                for u in (-1, 1):
                    for v in (-1, 1):
                        n = np.zeros(3); n[a] = u; n[b] = v; n /= np.sqrt(2); q = []
                        for sg, w in ((-1, 0), (1, 0), (1, 1), (-1, 1)): p = np.zeros(3); p[ax] = sg * i[ax]; p[a] = u * (h[a] if w == 0 else i[a]); p[b] = v * (i[b] if w == 0 else h[b]); q.append(p)
                        face(np.array(q), n)
        self.tri(mat, V, NN, UV, I, col)
    def tube(self, mat, pts, r, seg=10, uv=1.0, col=None, cap=True):
        pts = np.asarray(pts, float); r = np.broadcast_to(r, len(pts)); d = np.gradient(pts, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-12; s = np.cross(d[0], [0, 1.0, 0] if abs(d[0, 1]) < 0.9 else [1.0, 0, 0]); V, NN, UV, I, L = [], [], [], [], 0.0
        for k, p in enumerate(pts):
            s = s - d[k] * (s @ d[k]); s /= np.linalg.norm(s); u = np.cross(s, d[k]); L += 0 if k == 0 else np.linalg.norm(p - pts[k - 1])
            for j in range(seg + 1): a = 2 * math.pi * j / seg; n = math.cos(a) * s + math.sin(a) * u; V.append(p + n * r[k]); NN.append(n); UV.append([j / seg * 2 * math.pi * max(r[k], .02) * uv, L * uv])
            if k:
                b = (k - 1) * (seg + 1)
                for j in range(seg): I += [b + j, b + j + 1, b + j + seg + 1, b + j + 1, b + j + seg + 2, b + j + seg + 1]
        self.tri(mat, V, NN, UV, I, col)
        if cap:
            for k, sg in ((0, -1), (len(pts) - 1, 1)):
                b = k * (seg + 1); ring = np.array(V[b:b + seg]); self.tri(mat, np.vstack([ring, pts[k]]), [d[k] * sg] * (seg + 1), np.zeros((seg + 1, 2)), [x for j in range(seg) for x in ((seg, j, (j + 1) % seg) if sg > 0 else (seg, (j + 1) % seg, j))], col)
    def save(self, name):
        parts = [(np.concatenate(e[0]), np.concatenate(e[1]), np.concatenate(e[2]), np.concatenate(e[3]).astype(np.int64), k, np.concatenate(e[4])) for k, e in self.m.items()]; return P.mesh(name, parts)


rx = lambda a: np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]]); rz = lambda a: np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1.0]]); ry = lambda a: np.array([[math.cos(a), 0, math.sin(a)], [0, 1.0, 0], [-math.sin(a), 0, math.cos(a)]])
shade = lambda v=0.08: float(np.clip(1 - abs(rng.normal(0, v)), 0.6, 1))

# ---- the home: a green lower storey under a red gabled roof, with blue windows -----------------------------------
HW, HD, FL, WH, RISE, EAVE = 8.4, 9.0, 0.36, 3.05, 4.3, 0.55       # width, depth, floor height, wall height, roof rise, eaves
def home():
    h = Mesh(); top = FL + WH; hw, hd = HW / 2, HD / 2
    doors = {'front': [(-1.55, 0.0, 1.18, 2.28)], 'left': [], 'right': [], 'back': []}; wins = {'front': [(1.75, 0.95, 1.7, 1.35)], 'left': [(-2.2, 0.95, 1.3, 1.35), (2.0, 0.95, 1.3, 1.35)], 'right': [(-2.2, 0.95, 1.3, 1.35), (2.2, 0.95, 1.3, 1.35)], 'back': [(-1.8, 0.95, 1.3, 1.35), (1.8, 0.95, 1.3, 1.35)]}
    side = {'front': (np.eye(3), HW, hd), 'back': (ry(math.pi), HW, hd), 'right': (ry(math.pi / 2), HD, hw), 'left': (ry(-math.pi / 2), HD, hw)}
    h.box(STONE, (0, 0.05, 0), (HW + 0.16, 0.62, HD + 0.16), 0.03, uv=0.4)
    for nm, (R, w, d) in side.items():
        holes = [(x, y, ww, hh) for x, y, ww, hh in doors[nm] + wins[nm]]; rows = int(round(WH / 0.17)); rh = WH / rows
        for r in range(rows):
            y0, y1 = r * rh, (r + 1) * rh; cuts = [(-w / 2 + 0.07, w / 2 - 0.07)]
            for x, y, ww, hh in holes:
                if y1 > y + 0.01 and y0 < y + hh - 0.01: cuts = [c for a, b in cuts for c in ((a, min(b, x - ww / 2)), (max(a, x + ww / 2), b)) if c[1] - c[0] > 0.02]
            for a, b in cuts:
                joints = [a]
                while b - joints[-1] > 3.2: joints.append(joints[-1] + rng.uniform(1.5, 2.8))
                joints.append(b)
                for p, q in zip(joints, joints[1:]): h.box(GREEN, R @ np.array([(p + q) / 2, FL + y0 + rh / 2, d + 0.012]), (q - p - 0.004, rh + 0.022, 0.03), 0.006, R @ rx(-0.10), 0.7, shade(0.07), skip=((2, -1),))
        # the wall behind the boards, in pieces round the openings, seen from inside as plaster
        xs = sorted({-w / 2, w / 2, *[x - ww / 2 for x, y, ww, hh in holes], *[x + ww / 2 for x, y, ww, hh in holes]})
        for a, b in zip(xs, xs[1:]):
            hole = [q for q in holes if q[0] - q[2] / 2 < (a + b) / 2 < q[0] + q[2] / 2]; spans = [(0, WH)] if not hole else [(0, hole[0][1]), (hole[0][1] + hole[0][3], WH)]
            for lo, hi in spans:
                if hi - lo > 0.02: h.box(PLASTER, R @ np.array([(a + b) / 2, FL + (lo + hi) / 2, d - 0.09]), (b - a, hi - lo, 0.17), 0, R, 0.4); solid('home', R @ np.array([(a + b) / 2, FL + (lo + hi) / 2, d - 0.06]), (b - a, hi - lo, 0.24), R)
            if hole and hole[0] in wins[nm]: solid('home', R @ np.array([(a + b) / 2, FL + hole[0][1] + hole[0][3] / 2, d - 0.03]), (b - a, hole[0][3], 0.1), R)
        for sx in (-1, 1): h.box(GREEN2, R @ np.array([sx * (w / 2 - 0.02), FL + WH / 2, d + 0.03]), (0.17, WH + 0.04, 0.075), 0.012, R, 0.7, grain=1)
        h.box(GREEN2, R @ np.array([0, FL + WH - 0.05, d + 0.035]), (w + 0.1, 0.2, 0.08), 0.012, R, 0.7)
        for x, y, ww, hh in wins[nm]:      # blue windows, deep and glazed, with shutters
            cy, z = FL + y + hh / 2, d + 0.03
            for sx in (-1, 1): h.box(BLUE, R @ np.array([x + sx * (ww / 2 + 0.01), cy, z]), (0.11, hh + 0.2, 0.15), 0.014, R, 0.9, grain=1)
            h.box(BLUE, R @ np.array([x, cy + hh / 2 + 0.05, z + 0.01]), (ww + 0.26, 0.13, 0.17), 0.014, R, 0.9); h.box(BLUE, R @ np.array([x, cy - hh / 2 - 0.045, z + 0.05]), (ww + 0.32, 0.09, 0.27), 0.014, R, 0.9)
            n = 3 if ww > 1.5 else 2
            for k in range(1, n): h.box(BLUE, R @ np.array([x - ww / 2 + ww * k / n, cy, d - 0.03]), (0.05, hh, 0.06), 0.008, R, 0.9, grain=1)
            h.box(BLUE, R @ np.array([x, cy + hh * 0.1, d - 0.03]), (ww, 0.05, 0.06), 0.008, R, 0.9); h.quad(GLASS, *(R @ np.array(p) for p in ((x - ww / 2, cy - hh / 2, d - 0.05), (x + ww / 2, cy - hh / 2, d - 0.05), (x + ww / 2, cy + hh / 2, d - 0.05), (x - ww / 2, cy + hh / 2, d - 0.05))))
            for sx in (-1, 1):
                sw = 0.42
                if abs(x + sx * (ww / 2 + 0.1 + sw)) > w / 2 - 0.12: continue
                cx = x + sx * (ww / 2 + 0.09 + sw / 2); h.box(BLUE, R @ np.array([cx, cy, d + 0.045]), (sw, hh + 0.1, 0.03), 0.006, R, 0.9, grain=1)
                for q in np.linspace(-hh / 2 + 0.12, hh / 2 - 0.12, 11): h.box(BLUE, R @ np.array([cx, cy + q, d + 0.066]), (sw - 0.12, 0.075, 0.018), 0.004, R @ rx(-0.45), 0.9, shade(0.05))
                for e in (-1, 1): h.box(BLUE, R @ np.array([cx + e * (sw / 2 - 0.03), cy, d + 0.07]), (0.06, hh + 0.1, 0.035), 0.006, R, 0.9, grain=1)
        for x, y, ww, hh in doors[nm]:
            for sx in (-1, 1): h.box(WHITE, R @ np.array([x + sx * (ww / 2 + 0.05), FL + hh / 2, d + 0.03]), (0.13, hh + 0.1, 0.2), 0.014, R, 0.9, grain=1)
            h.box(WHITE, R @ np.array([x, FL + hh + 0.07, d + 0.05]), (ww + 0.36, 0.16, 0.24), 0.014, R, 0.9)
    h.box(DECK, (0, FL - 0.03, 0), (HW - 0.1, 0.06, HD - 0.1), 0, uv=0.6, grain=2)
    for k in range(int((HW - 0.4) / 0.19)): h.box(DECK, (-HW / 2 + 0.3 + k * 0.19, FL + 0.012, 0), (0.183, 0.024, HD - 0.42), 0.003, uv=0.55, col=shade(0.12), grain=2)
    solid('home', (0, FL / 2 - 0.4, 0), (HW + 0.16, FL + 0.8, HD + 0.16)); solid('home', (0, top + 0.05, 0), (HW, 0.1, HD)); ramp('home', (-1.55, FL, hd + 0.1), (-1.55, -0.12, hd + 1.45), 2.3, side=(1, 0, 0))
    # the ceiling, then the red gables with one round blue window each
    h.box(PLASTER, (0, top + 0.03, 0), (HW, 0.06, HD), 0, uv=0.4); slope = math.atan2(RISE, hw)
    for sg in (1, -1):
        n = int(HW / 0.2)
        for k in range(n):
            x = -hw + (k + 0.5) * HW / n; t = RISE * (1 - (abs(x) + 0.1) / hw)
            if t > 0.05: h.box(RED, (x, top + t / 2 + 0.02, sg * (hd + 0.0)), (HW / n - 0.004, t, 0.05), 0.006, uv=0.8, col=shade(0.08), grain=1)
        ring = [(0.52 * math.cos(a), top + 1.45 + 0.52 * math.sin(a), sg * (hd + 0.05)) for a in np.linspace(0, 2 * math.pi, 29)]; h.tube(BLUE, ring, 0.07, 10, cap=False); pane = np.array([(0.5 * math.cos(a), top + 1.45 + 0.5 * math.sin(a), sg * (hd + 0.035)) for a in np.linspace(0, 2 * math.pi, 25)[:-1]]); h.tri(GLASS, np.vstack([pane, [(0, top + 1.45, sg * (hd + 0.035))]]), [(0, 0, sg)] * 25, np.zeros((25, 2)), [v for j in range(24) for v in ((24, j, (j + 1) % 24) if sg > 0 else (24, (j + 1) % 24, j))])
        h.box(BLUE, (0, top + 1.45, sg * (hd + 0.05)), (0.05, 1.0, 0.05), 0.006); h.box(BLUE, (0, top + 1.45, sg * (hd + 0.05)), (1.0, 0.05, 0.05), 0.006)
    L = math.hypot(hw, RISE) + EAVE + 0.1; ln = HD + 2 * EAVE
    for sg in (1, -1):         # a roof of real, separate tiles, none of them quite straight
        R = rz(-sg * slope); mid = np.array([sg * (hw + EAVE * math.cos(slope)) / 2, top + RISE / 2 - EAVE * math.sin(slope) / 2 + 0.02, 0]); axis = R @ np.array([sg, 0, 0]); out = R @ np.array([0, 1.0, 0]); ridge = np.array([0, top + RISE + 0.06, 0])
        solid('home', ridge + axis * (L / 2), (L, 0.16, ln), R)
        h.box(WOOD, ridge + axis * (L / 2) - out * 0.05, (L, 0.09, ln), 0.01, R, 0.5); rows = int(L / 0.235); cols = int(ln / 0.215)
        for r in range(rows):
            for c in range(cols + 1):
                z = -ln / 2 + (c + (0.5 if r % 2 else 0.0)) * ln / cols
                if abs(z) > ln / 2 - 0.02: continue
                p = ridge + axis * (r * 0.235 + 0.17) + out * (0.045 + 0.004 * rng.standard_normal()) + np.array([0, 0, z]); h.box(ROOF, p, (0.33, 0.024, ln / cols - 0.008), 0.007, R @ rz(-sg * 0.075) @ ry(rng.normal(0, 0.012)), 0.8, float(np.clip(rng.normal(0.86, 0.13), 0.45, 1)), skip=((1, -1),))
        for z in (-ln / 2, ln / 2): h.box(WHITE, ridge + axis * (L / 2) + out * 0.0 + np.array([0, 0, z]), (L + 0.03, 0.2, 0.05), 0.012, R, 0.8)
        h.tube(METAL, [ridge + axis * (L + 0.03) + np.array([0, -0.02, z]) for z in np.linspace(-ln / 2, ln / 2, 8)], 0.065, 10)
    for k in range(int(ln / 0.3)): h.tube(ROOF2, [(0, top + RISE + 0.085, -ln / 2 + k * 0.3 + a) for a in (0, 0.32)], [0.125, 0.112], 12, col=shade(0.1))
    for k in range(3): h.box(STONE, (-1.55, 0.03 + (2 - k) * 0.115 - 0.06, hd + 0.35 + k * 0.32), (1.9 + k * 0.24, 0.14 + (2 - k) * 0.0 + 0.10, 0.36), 0.02, uv=0.5)
    return h.save('home')


def door():
    h = Mesh(); w, t = 1.12, 2.22
    for k in range(6): h.box(BLUE, (w * (k + 0.5) / 6, t / 2, 0), (w / 6 - 0.006, t, 0.05), 0.008, uv=0.9, col=shade(0.05), grain=1)
    for y in (0.35, 1.85): h.box(BLUE, (w / 2, y, 0.035), (w - 0.05, 0.16, 0.03), 0.008, uv=0.9)
    h.box(BLUE, (w / 2, 1.1, 0.035), (0.14, 1.75, 0.028), 0.008, rz(-0.42), 0.9, grain=1); h.tube(METAL, [(w - 0.12, 1.05, 0.03), (w - 0.12, 1.05, 0.10)], [0.02, 0.045], 14); h.tube(METAL, [(w - 0.12, 1.05, -0.03), (w - 0.12, 1.05, -0.10)], [0.02, 0.045], 14); return h.save('home_door')


def rail(h, a, b, posts=1.1, height=1.0, m=WHITE, mp=WHITE):
    a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); n = max(1, int(round(L / posts))); d = (b - a) / L; f = d.copy(); f[1] = 0; f /= np.linalg.norm(f); yaw = math.atan2(-f[2], f[0]); pitch = math.asin(d[1])
    for k in range(n + 1): p = a + (b - a) * k / n; h.box(mp, p + [0, height / 2, 0], (0.09, height + 0.06, 0.09), 0.012, ry(yaw), 0.9, grain=1)
    for y in (height - 0.02, height * 0.52, height * 0.16): h.box(m, (a + b) / 2 + [0, y, 0], (L, 0.075 if y > .9 * height else 0.05, 0.05), 0.01, ry(yaw) @ rz(pitch), 0.9)


def launch():
    """The raised deck beside the home, where the zipline begins. Origin on the lawn; +z is where the cable goes."""
    h = Mesh(); W, D, Y = 3.2, 3.4, 3.2
    for x in (-W / 2 + 0.12, W / 2 - 0.12):
        for z in (-D / 2 + 0.12, D / 2 - 0.12): h.box(WOOD, (x, Y / 2 - 0.5, z), (0.2, Y + 0.95, 0.2), 0.018, uv=0.6, grain=1)
    for z in (-D / 2 + 0.12, D / 2 - 0.12): h.box(WOOD, (0, Y * 0.5, z), (0.1, 3.6, 0.07), 0.01, rz(0.85), 0.6, grain=1); h.box(WOOD, (0, Y * 0.5, z + 0.05), (0.1, 3.6, 0.07), 0.01, rz(-0.85), 0.6, grain=1); h.box(WOOD, (0, Y - 0.14, z), (W, 0.18, 0.12), 0.012, uv=0.6)
    for k in range(int(D / 0.17)): h.box(DECK, (0, Y - 0.025, -D / 2 + 0.085 + k * 0.17), (W + 0.12, 0.05, 0.162), 0.006, uv=0.6, col=shade(0.12))
    rail(h, (-W / 2, Y, -D / 2), (-W / 2, Y, D / 2), m=BLUE, mp=RED); rail(h, (W / 2, Y, -D / 2 + 1.25), (W / 2, Y, D / 2), m=BLUE, mp=RED); rail(h, (-W / 2, Y, -D / 2), (W / 2, Y, -D / 2), m=BLUE, mp=RED)
    for s in (-1, 1): h.box(BLUE, (s * 0.95, Y + 1.7, D / 2 - 0.05), (0.17, 3.5, 0.17), 0.018, uv=0.7, grain=1); h.box(BLUE, (s * 0.62, Y + 3.05, D / 2 - 0.05), (0.09, 0.95, 0.09), 0.012, rz(s * 0.8), 0.7, grain=1)
    h.box(RED, (0, Y + 3.42, D / 2 - 0.05), (2.5, 0.22, 0.24), 0.02, uv=0.7); h.tube(METAL, [(-0.09, Y + 3.2, D / 2 - 0.05), (0.09, Y + 3.2, D / 2 - 0.05)], 0.14, 20)
    solid('zip_launch', (0, Y - 0.1, 0), (W + 0.12, 0.2, D + 0.04)); ramp('zip_launch', (W / 2 + 0.10, Y, -D / 2 + 0.62), (W / 2 + 15 * 0.27 + 0.25, -0.05, -D / 2 + 0.62), 1.15)
    for q in ((-W / 2, 0, 0.1, D), (W / 2, 0.62, 0.1, D - 1.25), (0, -D / 2, W, 0.1)): solid('zip_launch', (q[0], Y + 0.5, q[1]), (q[2], 1.0, q[3]))
    for x in (-W / 2 + 0.12, W / 2 - 0.12):
        for z in (-D / 2 + 0.12, D / 2 - 0.12): solid('zip_launch', (x, Y / 2 - 0.3, z), (0.2, Y + 0.6, 0.2))
    n = 15
    for k in range(n): h.box(DECK, (W / 2 + 0.55 + 0.0, Y - (k + 1) * Y / n + 0.02, -D / 2 + 0.62 + 0.0) if False else (W / 2 + 0.16 + k * 0.27, Y - (k + 1) * Y / (n + 1) + 0.0, -D / 2 + 0.62), (0.3, 0.05, 1.12), 0.008, uv=0.6, col=shade(0.1), grain=2)
    a, b = np.array([W / 2, Y - 0.12, 0]), np.array([W / 2 + n * 0.27 + 0.1, -0.2, 0])
    for z in (-D / 2 + 0.06, -D / 2 + 1.18): h.box(WOOD, (a + b) / 2 + [0, 0, z], (np.linalg.norm(b - a), 0.24, 0.06), 0.01, rz(math.atan2(b[1] - a[1], b[0] - a[0])), 0.6); rail(h, (W / 2 + 0.1, Y - 0.1, z), (W / 2 + n * 0.27, 0.05, z), 1.3, 0.95, BLUE, RED)
    for e in h.m.values():
        e[0] = [a * [-1, 1, 1] for a in e[0]]; e[1] = [a * [-1, 1, 1] for a in e[1]]; e[3] = [i.reshape(-1, 3)[:, ::-1].reshape(-1) for i in e[3]]
    for c in COL['zip_launch']:
        c['at'][0] *= -1
        if 'b' in c: b = np.array(c['b']).reshape(3, 3) * [-1, 1, 1]; b[0] *= -1; c['b'] = b.round(4).reshape(-1).tolist()
    return h.save('zip_launch')


def landing():
    """The red platform on the beach. Origin on the sand; the cable arrives from -z."""
    h = Mesh(); W, D, Y = 5.2, 5.2, PLAN['zipline']['deck_b']
    for x in (-W / 2 + 0.2, 0, W / 2 - 0.2):
        for z in (-D / 2 + 0.2, 0, D / 2 - 0.2): h.tube(RED, [(x, -1.8, z), (x, Y - 0.1, z)], 0.13, 14, 0.6)
        h.box(RED, (x, Y - 0.16, 0), (0.12, 0.2, D), 0.012, uv=0.7, grain=2)
    for k in range(int(W / 0.18)): h.box(RED, (-W / 2 + 0.09 + k * 0.18, Y - 0.025, 0), (0.17, 0.05, D + 0.1), 0.007, uv=0.7, col=float(np.clip(rng.normal(0.88, 0.1), 0.5, 1)), grain=2)
    rail(h, (-W / 2, Y, -D / 2 + 1.7), (-W / 2, Y, D / 2), m=BLUE, mp=RED); rail(h, (W / 2, Y, -D / 2 + 1.7), (W / 2, Y, D / 2 - 1.8), m=BLUE, mp=RED); rail(h, (-W / 2, Y, D / 2), (W / 2, Y, D / 2), m=BLUE, mp=RED)
    for s in (-1, 1): h.box(RED, (s * 1.05, Y + 1.75, D / 2 - 0.6), (0.18, 3.6, 0.18), 0.018, uv=0.7, grain=1)
    h.box(BLUE, (0, Y + 3.5, D / 2 - 0.6), (2.7, 0.22, 0.24), 0.02, uv=0.7); n = int(math.ceil((Y + 0.2) / 0.19))
    for k in range(n): h.box(RED, (W / 2 + 0.16 + k * 0.29, Y - (k + 1) * 0.19, D / 2 - 0.9), (0.32, 0.05, 1.5), 0.008, uv=0.7, col=shade(0.08), grain=2)
    solid('zip_landing', (0, Y - 0.1, 0), (W + 0.05, 0.2, D + 0.05)); ramp('zip_landing', (W / 2 + 0.10, Y, D / 2 - 0.9), (W / 2 + n * 0.29 + 0.2, Y - n * 0.19 - 0.12, D / 2 - 0.9), 1.55)
    for q in ((-W / 2, 0.85, 0.1, D - 1.7), (W / 2, -0.05, 0.1, D - 3.5), (0, D / 2, W, 0.1)): solid('zip_landing', (q[0], Y + 0.5, q[1]), (q[2], 1.0, q[3]))
    for x in (-W / 2 + 0.2, 0, W / 2 - 0.2):
        for z in (-D / 2 + 0.2, 0, D / 2 - 0.2): solid('zip_landing', (x, Y / 2 - 0.6, z), (0.24, Y + 0.9, 0.24))
    a, b = np.array([W / 2, Y - 0.12, 0]), np.array([W / 2 + n * 0.29 + 0.1, Y - 0.12 - n * 0.19, 0])
    for z in (D / 2 - 1.68, D / 2 - 0.12): h.box(RED, (a + b) / 2 + [0, 0, z], (np.linalg.norm(b - a), 0.24, 0.06), 0.01, rz(math.atan2(b[1] - a[1], b[0] - a[0])), 0.6); rail(h, (W / 2 + 0.1, Y - 0.1, z), (W / 2 + n * 0.29, Y - n * 0.19 + 0.0, z), 1.3, 0.95, BLUE, RED)
    return h.save('zip_landing')


def promenade():
    q = PLAN['promenade']; o, T, Nn = np.array(q['origin']), np.array(q['along']), np.array(q['out']); W, t0, t1 = q['width'], q['t0'], q['t1']; Y = 0.165; V = lambda t, d, y=Y: np.array([*(o + T * t + Nn * d)[:1], y, (o + T * t + Nn * d)[1]]); h = Mesh(); al = np.array([T[0], 0, T[1]]); ac = np.array([Nn[0], 0, Nn[1]])
    def flat(m, a, b, c, d, uv, y=Y, step=6.0):
        k = max(1, int((b - a) / step)); e = np.linspace(a, b, k + 1)
        for p, r in zip(e, e[1:]): h.quad(m, V(p, c, y), V(p, d, y), V(r, d, y), V(r, c, y), uv, along=ac)
    flat(PAVE, t0, t1, -0.6, 3.0, 0.42); flat(CURB, t0, t1, 3.0, 3.22, 0.5, Y + 0.012); flat(COBBLE, t0, t1, 3.22, 8.5, 0.32); flat(CURB, t0, t1, 8.5, 8.72, 0.5, Y + 0.012); flat(SLAB, t0, t1, 8.72, W - 0.2, 0.5)
    for a, b, c, d in q['aprons']: flat(COBBLE, a, b, c, d, 0.32, Y - 0.02, 3.0); solid('promenade', V((a + b) / 2, (c + d) / 2, Y - 0.52), (b - a, 1.0, d - c), ry(math.atan2(-T[1], T[0])))
    solid('promenade', V((t0 + t1) / 2, W / 2 - 0.3, Y - 0.5), (t1 - t0, 1.0, W + 0.6), ry(math.atan2(-T[1], T[0])))
    top, bot = 0.72, -2.4; gaps = sorted(q['steps']); edges = [t0]; [edges.extend((g - 1.7, g + 1.7)) for g in sorted(gaps + ([q['pier']] if 'pier' in q else []))]; edges.append(t1); yaw = math.atan2(-T[1], T[0])
    for a, b in zip(edges[::2], edges[1::2]):
        m = V((a + b) / 2, W, (top + bot) / 2); h.box(STONE, m, (b - a, top - bot, 0.42), 0.03, ry(yaw), 0.42); solid('promenade', V((a + b) / 2, W, (top + bot) / 2 + 0.05), (b - a + 0.5, top - bot + 0.1, 0.5), ry(yaw)); n = max(1, int((b - a) / 1.9)); c = (b - a) / n
        for k in range(n): h.box(CAP, V(a + (k + 0.5) * c, W, top + 0.05), (c - 0.012, 0.13, 0.56), 0.022, ry(yaw), 0.5, shade(0.06))
        for e in (a, b): h.box(STONE, V(e, W, 0.42), (0.62, 1.15, 0.62), 0.04, ry(yaw), 0.42); h.box(CAP, V(e, W, 1.04), (0.74, 0.12, 0.74), 0.03, ry(yaw), 0.5)
    for g in gaps:
        for k in range(9): h.box(CAP, V(g, W + 0.05 + k * 0.31, Y - 0.085 - k * 0.165), (3.4, 0.17, 0.36), 0.016, ry(yaw), 0.5, shade(0.05))
        ramp('promenade', V(g, W - 0.15, Y), V(g, W + 2.75, Y - 0.165 * 9 - 0.05), 3.3, side=al)
        for s in (-1.62, 1.62): solid('promenade', V(g + s, W + 1.4, -0.95), (0.3, 1.9, 2.9), ry(yaw)); h.box(STONE, V(g + s, W + 1.4, -0.95), (0.3, 1.9, 2.9), 0.03, ry(yaw), 0.42)
        h.box(STONE, V(g, W - 0.12, -0.85), (3.5, 1.9, 0.3), 0, ry(yaw), 0.42)
    return h.save('promenade')


def fences():
    h = Mesh()
    for path in PLAN['fences']:
        p = np.array(path)
        for i, (a, b) in enumerate(zip(p, p[1:])):
            L = np.linalg.norm(b - a); yaw = math.atan2(-(b - a)[2], (b - a)[0]); pitch = math.atan2((b - a)[1], math.hypot(*(b - a)[[0, 2]])); h.box(WOOD, a + [0, 0.42, 0], (0.13, 1.15, 0.13), 0.02, ry(yaw + rng.normal(0, 0.05)) @ rz(rng.normal(0, 0.025)), 0.6, shade(0.15), grain=1)
            solid('fences', (a + b) / 2 + [0, 0.45, 0], (L, 1.0, 0.1), ry(yaw) @ rz(pitch))
            for y in (0.42, 0.80): h.box(WOOD, (a + b) / 2 + [0, y + rng.normal(0, 0.012), 0], (L + 0.12, 0.10, 0.05), 0.012, ry(yaw) @ rz(pitch + rng.normal(0, 0.008)), 0.6, shade(0.15))
        h.box(WOOD, p[-1] + [0, 0.42, 0], (0.13, 1.15, 0.13), 0.02, None, 0.6, grain=1)
    return h.save('fences')


def goat_pen():
    """A small paddock with an opening on its north side, a trough and a heap of hay."""
    h = Mesh(); W, D, gap = 9.0, 7.0, 2.6; ring = [(-gap / 2, -D / 2), (-W / 2, -D / 2), (-W / 2, D / 2), (W / 2, D / 2), (W / 2, -D / 2), (gap / 2, -D / 2)]
    for (ax, az), (bx, bz) in zip(ring, ring[1:]):
        L = math.hypot(bx - ax, bz - az); n = max(int(round(L / 1.6)), 1); yaw = math.atan2(-(bz - az), bx - ax); solid('goat_pen', ((ax + bx) / 2, 0.55, (az + bz) / 2), (L, 1.3, 0.1), ry(yaw))
        for i in range(n):
            a, b = np.array([ax + (bx - ax) * i / n, 0, az + (bz - az) * i / n]), np.array([ax + (bx - ax) * (i + 1) / n, 0, az + (bz - az) * (i + 1) / n]); h.box(WOOD, a + [0, 0.44, 0], (0.14, 1.36, 0.14), 0.022, ry(yaw + rng.normal(0, 0.05)) @ rz(rng.normal(0, 0.02)), 0.6, shade(0.15), grain=1)
            for y in (0.32, 0.64, 0.95): h.box(WOOD, (a + b) / 2 + [0, y + rng.normal(0, 0.014), 0], (np.linalg.norm(b - a) + 0.12, 0.105, 0.045), 0.012, ry(yaw) @ rz(rng.normal(0, 0.012)), 0.6, shade(0.15))
    for x in (-gap / 2, gap / 2): h.box(WOOD, (x, 0.95, -D / 2), (0.17, 2.5, 0.17), 0.025, None, 0.6, grain=1)
    h.box(RED, (0, 2.12, -D / 2), (gap + 0.7, 0.36, 0.07), 0.02, rz(0.015), 0.8); h.box(BLUE, (0, 2.33, -D / 2), (gap + 0.9, 0.09, 0.12), 0.02, rz(0.015), 0.8)
    for s in (-1, 1): h.box(WOOD, (2.9, 0.27, 1.9 + s * 0.27), (1.7, 0.34, 0.05), 0.012, uv=0.8, grain=0); h.box(WOOD, (2.9 + s * 0.84, 0.27, 1.9), (0.05, 0.34, 0.56), 0.012, uv=0.8); h.box(WOOD, (2.9 + s * 0.6, 0.06, 1.9), (0.10, 0.12, 0.64), 0.01, uv=0.8)
    h.box(WOOD, (2.9, 0.13, 1.9), (1.68, 0.05, 0.52), 0, uv=0.8); h.quad(GLASS, (2.07, 0.38, 2.16), (3.73, 0.38, 2.16), (3.73, 0.38, 1.64), (2.07, 0.38, 1.64)); solid('goat_pen', (2.9, 0.22, 1.9), (1.75, 0.44, 0.62))
    return h.save('goat_pen')


def pier(name, L, foot):
    """A wooden pier. Origin on the shore at the height of its boards; +z runs out to sea. A ship lies on its -x side with its bow out, near the end.
    foot: how far below the boards the ground is where the pier begins (0: it starts from a pavement)."""
    h = Mesh(); W = 3.2; OLD = mat('pier_wood', (0.62, 0.57, 0.50), 'wood_base_01', 0.85); H2 = 7.0; hd = 6.0        # the head, wider than the rest
    n = int(L / 0.2)
    for k in range(n):
        z = (k + 0.5) * L / n; w = W + 0.1 + rng.uniform(-0.05, 0.07); x = 0.0
        if z > L - hd: w, x = W + 3.4, 1.7
        h.box(OLD, (x, -0.03 + rng.normal(0, 0.004), z), (w, 0.06, L / n - 0.014), 0.008, ry(rng.normal(0, 0.006)), 0.55, shade(0.16), grain=0)
    solid(name, (0, -0.15, L / 2), (W + 0.1, 0.3, L)); solid(name, (W / 2 + 1.7, -0.15, L - hd / 2), (3.4, 0.3, hd))
    for x in (-W / 2 + 0.3, W / 2 - 0.3): h.box(WOOD, (x, -0.2, L / 2), (0.16, 0.26, L), 0.012, uv=0.5, grain=2)
    berth = (L - 21.0, L - 1.0); z = 1.2 if foot > 0 else 2.5
    while z < L:
        for x in (-W / 2 + 0.08, W / 2 - 0.08) + ((W / 2 + 3.3,) if z > L - hd else ()):
            up = 0.95 if not (x < 0 and berth[0] < z < berth[1]) else (0.55 if int(z / 3.0) % 2 == 0 else -0.05); h.tube(WOOD, [(x + rng.normal(0, 0.02), -7.5, z), (x, up, z)], 0.13, 10, 0.5); solid(name, (x, (up - 7.5) / 2, z), (0.24, up + 7.5, 0.24))
            if up > 0.4: h.tube(OLD, [(x, up, z), (x, up + 0.05, z)], [0.15, 0.09], 10)
        h.box(WOOD, (0, -0.42, z), (W + 0.3, 0.2, 0.12), 0.012, uv=0.5, grain=0)
        if int(z / 3.0) % 2 == 0: [h.box(WOOD, (0, -1.7, z + 0.1 * s), (0.09, 3.7, 0.07), 0.01, rz(s * 0.92), 0.6, grain=1) for s in (-1, 1)]
        z += 3.0
    side = lambda x, a, b: (rail(h, (x, 0, a), (x, 0, b), 1.5, 0.92, WHITE, WHITE), solid(name, (x, 0.46, (a + b) / 2), (0.08, 0.95, b - a)))
    side(-W / 2 + 0.06, 1.5, berth[0]); side(W / 2 - 0.06, 1.5, L - hd - 4.6); rail(h, (W / 2 + 3.3, 0, L - hd + 0.1), (W / 2 + 3.3, 0, L - 0.1), 1.5, 0.92); solid(name, (W / 2 + 3.3, 0.46, L - hd / 2), (0.08, 0.95, hd)); rail(h, (-W / 2, 0, L - 0.06), (W / 2 + 3.3, 0, L - 0.06), 1.5, 0.92); solid(name, (1.7, 0.46, L - 0.06), (W + 3.4, 0.95, 0.08))
    # steps down to the water, for swimmers
    a = L - hd - 4.4; m = 14
    for k in range(m): h.box(OLD, (W / 2 + 0.62, -0.03 - (k + 1) * 2.62 / m, a + k * 0.30), (1.1, 0.05, 0.31), 0.008, uv=0.6, col=shade(0.12), grain=0)
    ramp(name, (W / 2 + 0.62, 0.0, a - 0.2), (W / 2 + 0.62, -2.75, a + m * 0.30 + 0.1), 1.15, 0.2, (1, 0, 0)); [h.box(WOOD, (W / 2 + 0.62 + s * 0.58, -1.38, a + m * 0.15), (0.06, 0.24, math.hypot(m * 0.3, 2.62) + 0.2), 0.01, rx(math.atan2(2.62, m * 0.3)), 0.6, grain=2) for s in (-1, 1)]
    # the plank across to the ship, with battens to stop feet slipping, and two posts to tie up to
    g = np.array([(-W / 2 + 0.7, 0.03, L - 8.6), (-W / 2 - 1.3, -0.24, L - 8.6)]); t = g[1] - g[0]; l = np.linalg.norm(t); q = rz(math.atan2(-t[1], -t[0])); h.box(OLD, g.mean(0) + [0, 0.03, 0], (l, 0.06, 1.05), 0.012, q, 0.6, grain=0); ramp(name, g[1] + [0, 0.05, 0], g[0] + [0, 0.05, 0], 1.05, 0.12); [h.box(WOOD, g[0] + t * k + [0, 0.075, 0], (0.05, 0.03, 0.95), 0.006, q, 0.6, grain=2) for k in np.linspace(.15, .92, 5)]
    if foot > 0: k = int(math.ceil(foot / 0.15)); [h.box(OLD, (0, -(j + 1) * foot / (k + 1) - 0.03, -0.16 - j * 0.34), (W, 0.06, 0.36), 0.01, uv=0.6, col=shade(0.1), grain=0) for j in range(k)]; ramp(name, (0, 0, 0.1), (0, -foot - 0.1, -(k + 0.5) * 0.34), W, 0.25, (1, 0, 0))
    h.box(WOOD, (W / 2 + 2.9, 0.24, L - 3.0), (0.42, 0.07, 1.9), 0.014, uv=0.6, grain=2); [h.box(WOOD, (W / 2 + 2.9, 0.1, L - 3.0 + s * 0.7), (0.34, 0.22, 0.1), 0.012, uv=0.6) for s in (-1, 1)]; solid(name, (W / 2 + 2.9, 0.14, L - 3.0), (0.42, 0.28, 1.9)); return h.save(name)


def signpost():
    h = Mesh(); h.box(WOOD, (0, 1.2, 0), (0.13, 2.9, 0.13), 0.018, uv=0.6, grain=1)
    for k, (y, a) in enumerate(((2.25, 1), (1.83, -1), (1.41, 1))):
        h.box(WHITE if k != 1 else BLUE, (a * 0.42, y, 0.09), (1.15, 0.3, 0.045), 0.012, uv=0.8); h.box(WHITE if k != 1 else BLUE, (a * 1.0, y, 0.09), (0.215, 0.215, 0.044), 0.01, rz(math.pi / 4), 0.8)
    return h.save('signpost')


def parcel():
    h = Mesh(); w, t = 0.66, 0.5
    for sx in (-1, 1):
        for k in range(4): h.box(WOOD, (sx * w / 2, 0.065 + k * 0.125, 0), (0.028, 0.118, w), 0.007, uv=0.9, col=shade(0.12), grain=2); h.box(WOOD, (0, 0.065 + k * 0.125, sx * w / 2), (w, 0.118, 0.028), 0.007, uv=0.9, col=shade(0.12), grain=0)
        for sz in (-1, 1): h.box(WOOD, (sx * (w / 2 + 0.004), 0.255, sz * (w / 2 + 0.004)), (0.07, 0.51, 0.07), 0.01, uv=0.9, grain=1)
    h.box(WOOD, (0, 0.03, 0), (w, 0.03, w), 0, uv=0.9); h.box(RED, (0, 0.255, 0), (0.12, 0.512, w + 0.075), 0.004); h.box(RED, (0, 0.255, 0), (w + 0.075, 0.511, 0.12), 0.004); h.save('parcel'); h = Mesh()
    for k in range(5): h.box(WOOD, (0, 0.015, -w / 2 + 0.07 + k * 0.131), (w + 0.08, 0.03, 0.125), 0.007, uv=0.9, col=shade(0.12), grain=0)
    h.box(RED, (0, 0.034, 0), (0.12, 0.012, w + 0.09), 0.003); h.box(RED, (0, 0.034, 0), (w + 0.09, 0.012, 0.12), 0.003)
    for a in (0.6, -0.6, 2.54, -2.54): e = np.array([math.cos(a), 0, math.sin(a)]); h.tube(RED, [np.array([0, 0.05, 0]) + e * 0.17 * math.sin(q) ** 0.8 + np.array([0, 0.09 * math.sin(q * 2) * (1 if q < 1.57 else -.6) + 0.02, 0]) for q in np.linspace(0.02, 3.12, 14)], 0.017, 8)
    h.tube(RED, [(0, 0.03, 0), (0, 0.085, 0)], [0.04, 0.028], 12); h.save('parcel_lid')


def furniture():
    h = Mesh(); W, D, HH = 1.5, 0.6, 2.05     # a blue wardrobe with a mirror on its door
    h.box(BLUE, (0, HH / 2, 0), (W, HH, D), 0.02, uv=0.8, grain=1); h.box(BLUE, (0, HH + 0.03, 0.01), (W + 0.12, 0.09, D + 0.10), 0.02, uv=0.8); h.box(WHITE, (0, 0.05, 0.01), (W + 0.05, 0.1, D + 0.04), 0.014, uv=0.8)
    for s in (-1, 1):
        h.box(WHITE, (s * W / 4, HH / 2 + 0.03, D / 2 + 0.012), (W / 2 - 0.05, HH - 0.2, 0.03), 0.01, uv=0.8, grain=1); h.tube(METAL, [(s * 0.075, 1.02, D / 2 + 0.03), (s * 0.075, 1.02, D / 2 + 0.075)], [0.014, 0.03], 12)
        m = MIRROR if s > 0 else BLUE; h.quad(m, (s * W / 4 - 0.25, 0.32, D / 2 + 0.030), (s * W / 4 + 0.25, 0.32, D / 2 + 0.030), (s * W / 4 + 0.25, 1.82, D / 2 + 0.030), (s * W / 4 - 0.25, 1.82, D / 2 + 0.030), 0.8)
    h.save('wardrobe'); h = Mesh()
    for k, (r, m) in enumerate(((1.55, RED), (1.30, WHITE), (1.05, BLUE), (0.80, WHITE), (0.55, RED), (0.30, WHITE))):
        a = np.linspace(0, 2 * math.pi, 41)[:-1]; y = 0.012 + k * 0.0016; ring = np.array([(r * math.cos(q), y, r * math.sin(q) * 0.8) for q in a]); h.tri(m, np.vstack([ring, [(0, y, 0)]]), [(0, 1, 0)] * 41, np.vstack([ring[:, [0, 2]], [(0, 0)]]) * 3, [v for j in range(40) for v in (40, (j + 1) % 40, j)])
    h.save('rug')


def towers():
    """Three tall blue zigzags, far across the bay."""
    for n, (floors, w, d, lean, seg) in enumerate(((44, 30, 26, 13, 7), (54, 26, 26, 15, 9), (38, 34, 24, 12, 6))):
        h = Mesh(); fh = 3.9; H = floors * fh; per = floors / seg; off = lambda f: lean * (abs(((f / per) % 2) - 1) * 2 - 1)
        for f in range(floors):
            a, b = off(f), off(f + 1); y0, y1 = f * fh, (f + 1) * fh; k = 1 - 0.18 * f / floors; c = [np.array([sx * w * k / 2, 0, sz * d * k / 2]) for sx, sz in ((-1, 1), (1, 1), (1, -1), (-1, -1))]; lo, hi = [p + [a, y0 + 0.5, 0] for p in c], [p + [b, y1, 0] for p in c]
            for i in range(4): j = (i + 1) % 4; h.quad(TOWER, lo[i], lo[j], hi[j], hi[i], 0.2, shade(0.12))
            bl, bh = [p * 1.02 + [a, y0, 0] for p in c], [p * 1.02 + [a + (b - a) * 0.13, y0 + 0.55, 0] for p in c]
            for i in range(4): j = (i + 1) % 4; h.quad(TOWERD, bl[i], bl[j], bh[j], bh[i], 0.2)
            h.quad(TOWERD, bh[0], bh[1], bh[2], bh[3], 0.2); h.quad(TOWERD, bl[3], bl[2], bl[1], bl[0], 0.2)
        e = off(floors); r = 0.82; h.box(TOWERD, (e, H + 1.2, 0), (w * r, 2.4, d * r), 0.3); h.tube(TOWERD, [(e, H + 2, 0), (e, H + 26, 0)], [0.9, 0.15], 8); h.save(f'tower_{n + 1}')


for f in (home, door, launch, landing, promenade, fences, goat_pen, signpost, parcel, furniture, towers): f()
pier('pier', 72.0, 0.0); pier('jetty', 50.0, 0.62)
solid('signpost', (0, 1.2, 0), (0.16, 2.8, 0.16)); json.dump(COL, open(os.path.join(OUT, 'data/level_collision.json'), 'w'), separators=(',', ':'))
P.save('level'); print({k: v['tris'] for k, v in P.info.items()}, round(len(P.blob) / 1e6, 1), 'MB')
