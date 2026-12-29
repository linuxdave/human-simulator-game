"""The lie of the land in The Unplace: one picture of heights, two of what covers them, the runners of carpet that lie on it, the curtains round the way in, and where everything grows.
   Blender -b --factory-startup -P tools/unplace/land.py
x runs east, z south, all in metres from the middle of the bed. The sky is a canvas 215 m away."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forms import *
from book import P as PAGE
from out import raw, ROOT, settings

N, S = 1024, 0.5; HALF = (N - 1) * S / 2; UNIT = 0.004
FOYER, BED, HERD, CHOIR, EARS, SLIT, MILK = (0, 134), (0.7, -0.6), (-104, 6), (106, -8), (-66, 84), (166, 134), -4.0
SKY = 215.0
PATHS = {   # places on the way: x, z, how high (None: as the land lies), in walking order
    'main': [(0, 146, 16), (0, 128, 16), (0, 112, 15.6), (5, 97, 13.0), (-4, 80, 9.8), (-5, 66, 7.6), (0, 54, 6.0), (0, 40.5, 5.1)],
    'west': [(-5, 66, 7.6), (-24, 58, 7.2), (-46, 45, 7.4), (-63, 28, 7.6), (-82, 13, 7.2), (-98, 6, 7.0)],
    'east': [(-4, 64, 7.3), (18, 60, 6.6), (42, 46, 5.8), (60, 26, 5.2), (78, 6, 4.7), (100, -8, 4.2)],
    'north': [(-63, 28, 7.6), (-58, 4, 6.6), (-54, -22, 5.2), (-40, -46, 3.6), (-18, -62, 1.6), (-2, -76, -1.6), (0, -86, -3.1)],
    'ears': [(-4, 82, 10.0), (-20, 92, 10.2), (-40, 92, 9.9), (-58, 86, 9.5)],
    'slit': [(4, 126, 16), (24, 131, 15.8), (56, 134, 15.0), (92, 130, 13.6), (128, 126, 12.6), (152, 129, 12.0), (170, 136, 12.0)] }


def grid():
    a = (np.arange(N) * S - HALF).astype(F); x, z = np.meshgrid(a, a); return x, z
def n2(x, z, size, seed=0, oct_=3): return fbm(np.stack([x.ravel(), np.full(x.size, 3.7 * seed, F), z.ravel()], 1), size, oct_, seed).reshape(x.shape)
def sdbox(x, z, at, half, r=0.0): a, b = np.abs(x - at[0]) - half[0] + r, np.abs(z - at[1]) - half[1] + r; return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - r
def dist(x, z, at): return np.hypot(x - at[0], z - at[1])


def near(x, z, line):
    """How far every spot is from a way, and how high the way is there."""
    best = np.full(x.shape, 1e9, F); high = np.zeros(x.shape, F)
    for i in range(len(line) - 1):
        a, b = line[i], line[i + 1]; dx, dz = b[0] - a[0], b[1] - a[1]; t = np.clip(((x - a[0]) * dx + (z - a[1]) * dz) / max(dx * dx + dz * dz, 1e-9), 0, 1); d = np.hypot(x - a[0] - t * dx, z - a[1] - t * dz); q = d < best; best = np.where(q, d, best); high = np.where(q, a[2] + (b[2] - a[2]) * t, high)
    return best, high
def ways(): return {k: curve(v, 14) for k, v in PATHS.items()}


def heights():
    x, z = grid(); r = np.hypot(x, z); h = 5.0 + 2.6 * n2(x, z, 72, 1) + 0.9 * n2(x, z, 21, 2) + (5.0 + 5.0 * n2(x, z, 60, 5)) * ss(125, 205, r)
    for at, up, wide in (((-126, -30), 15, 25), ((-146, 34), 14, 24), ((-96, 50), 7, 15), ((-112, -84), 11, 26), ((66, 78), 6, 20), ((112, 72), 9, 24), ((58, -46), 5, 14), ((150, -60), 8, 28)): h = h + up * np.exp(-(dist(x, z, at) / wide) ** 2)
    h = mix(h, 7.0 + 0.7 * n2(x, z, 26, 6), ss(36, 18, dist(x, z, HERD))); q = dist(x, z, CHOIR); out = ss(21, 31, q) * ss(62, 46, q) * ss(-0.94, -0.72, (x - CHOIR[0]) / np.maximum(q, 1) * 1.0 + 0.0); h = mix(h, 13.0 + 3.5 * n2(x, z, 30, 7), out * 0.9); h = mix(h, 4.2 + 0.3 * n2(x, z, 9, 8), ss(24, 17, q)); h = mix(h, 9.5, ss(24, 16, dist(x, z, EARS)))
    f = sdbox(x, z, (0, 158), (52, 46), 14); h = mix(h, 16.0, ss(24, 0, f)); shore = -(z + 74 + 9 * n2(x, x * 0, 46, 9) + 0.0011 * x * x * (np.abs(x) > 0)); h = mix(h, MILK - 1.0 - 9.0 * ss(4, 46, shore), ss(-20, 9, shore))
    a = np.degrees(np.arctan2(z, x)); back = ss(SKY - 14, SKY - 5, r) * ss(8, 20, a) * ss(80, 66, a); h = mix(h, 12.0 + 0.0 * h, back); b = sdbox(x, z, BED, (17.0, 22.8), 3); rim = 5.1; bowl = rim * ss(12, 25, b) + 1.5 * np.exp(-np.maximum(b, 0) / 2.4); quilt = ss(27.5, 25.5, b + 0.8 * n2(x, z, 6, 11)); puff = (np.abs(np.cos(np.pi * x / 3.2) * np.cos(np.pi * z / 3.2)) + 1e-6) ** 0.42; h = mix(h, bowl + rim * 0, ss(44, 25, b)); W = ways(); path = np.full(x.shape, 1e9, F)
    for k, l in W.items(): d, y = near(x, z, l); h = mix(h, y, ss(11, 2.6, d) * (ss(24.5, 27, b) if k in ('main',) else 1)); path = np.minimum(path, d)
    lumps = 0.10 * n2(x, z, 3.4, 12) + 0.05 * n2(x, z, 1.3, 13); h = h + lumps * ss(2.2, 5.0, path) * (1 - quilt) * ss(-2, 6, f); h = h + quilt * (0.55 * puff - 0.30) * ss(27.2, 23, b)
    e = 1.0; gx, gz = np.gradient(h, S)[1], np.gradient(h, S)[0]; steep = 1 - 1 / np.sqrt(1 + gx * gx + gz * gz)
    def blur(a, k):
        for ax in (0, 1): p = np.pad(a, [(k + 1, k) if i == ax else (0, 0) for i in (0, 1)], 'edge'); c = np.cumsum(p.astype(np.float64), ax); a = ((np.take(c, np.arange(2 * k + 1, c.shape[ax]), ax) - np.take(c, np.arange(0, c.shape[ax] - 2 * k - 1), ax)) / (2 * k + 1)).astype(F)
        return a
    ao = np.clip(1 - 1.5 * np.maximum(blur(h, 2) - h, 0) - 0.42 * np.maximum(blur(h, 7) - h, 0) - 0.10 * np.maximum(blur(h, 22) - h, 0), 0.25, 1)
    herd = ss(62, 48, dist(x, z, (-112, 4)) + 9 * n2(x, z, 24, 14)) * ss(6, 9, path); sand = np.maximum(ss(52, 36, q + 8 * n2(x, z, 18, 15)), ss(-9, -1, shore + 3 * n2(x, z, 9, 16))); sand = np.maximum(sand, 0.85 * ss(0.20, 0.34, steep + 0.05 * n2(x, z, 5, 17)) * (1 - herd) * np.maximum(ss(90, 60, q), ss(-34, -14, shore))); carpet = ss(2.5, -1.5, f + 6.0) * ss(114, 118, z + 1.4 * n2(x, z, 8, 18)); lush = np.clip(1 - np.maximum.reduce([quilt, sand * 1.15, carpet, ss(4.2, 2.6, path)]), 0, 1) * ss(0.30, 0.18, steep) * np.clip(0.75 + 0.6 * n2(x, z, 15, 19), 0, 1)
    wet = ss(MILK + 1.3, MILK + 0.1, h + 0.25 * n2(x, z, 4, 20)); hue = np.clip(0.5 + 0.55 * n2(x, z, 34, 21) + 0.25 * n2(x, z, 7, 22), 0, 1)
    return x, z, h, dict(a=np.dstack([quilt, herd, np.clip(sand, 0, 1), carpet]), b=np.dstack([ao, wet, hue, lush])), W, dict(path=path, steep=steep, bed=b, shore=shore, r=r, foyer=f, choir=q)


class Ground:
    def __init__(s, h): s.h = h
    def __call__(s, x, z):
        u, v = np.clip((np.asarray(x) + HALF) / S, 0, N - 1.001), np.clip((np.asarray(z) + HALF) / S, 0, N - 1.001); i, j = u.astype(int), v.astype(int); f, g = u - i, v - j; h = s.h; return (h[j, i] * (1 - f) + h[j, i + 1] * f) * (1 - g) + (h[j + 1, i] * (1 - f) + h[j + 1, i + 1] * f) * g


# ---- cloth that lies and hangs -------------------------------------------------------------------------------------------------------
def sheet(P, U, C, page, gloss=1.0, both_sides=True, thick=0.03):
    """A net of places (rows, columns) as cloth with a back to it."""
    r, c = P.shape[:2]; dv, du = np.gradient(P, axis=0), np.gradient(P, axis=1); n = np.cross(du, dv); n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9); i = (np.arange(r - 1)[:, None] * c + np.arange(c - 1)[None]).ravel(); t = np.vstack([np.stack([i, i + 1, i + c + 1], 1), np.stack([i, i + c + 1, i + c], 1)]); p, n, u, k = P.reshape(-1, 3), n.reshape(-1, 3), U.reshape(-1, 2), C.reshape(-1, 4); m = len(p)
    if both_sides: p = np.vstack([p, p - n * thick]); n = np.vstack([n, -n]); u = np.vstack([u, u]); k = np.vstack([k, k * [0.7, 0.7, 0.7, 0.8]]); t = np.vstack([t, t[:, ::-1] + m])
    return dict(vertex=p, normal=n, index=t, color=k, uv=u, uv2=np.tile([PAGE[page], gloss], (len(p), 1)))
def stack(*q): k = np.cumsum([0] + [len(a['vertex']) for a in q]); return {f: np.concatenate([a[f] + (k[i] if f == 'index' else 0) for i, a in enumerate(q)]) for f in q[0]}


def runner(line, ground, wide=1.55, seed=0):
    """A stair carpet that somebody rolled out over hill and dale: flowers in the middle, a stripe along each edge, a fringe at its ends. uv.x runs -1..1 across, uv.y in metres along."""
    l = np.asarray(line, float); d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(l[:, :2], axis=0).T))]); m = int(d[-1] / 0.22) + 1; s = np.linspace(0, d[-1], m); X, Z = np.interp(s, d, l[:, 0]), np.interp(s, d, l[:, 1]); k = np.ones(9) / 9
    X, Z = (np.convolve(np.pad(a, 4, 'edge'), k, 'valid') for a in (X, Z)); tx, tz = np.gradient(X), np.gradient(Z); q = np.hypot(tx, tz); tx, tz = tx / q, tz / q; a = np.linspace(-1, 1, 23); wob = 0.10 * noise(np.stack([s, s * 0, s * 0 + seed], 1).astype(F), 6.0, 3)
    px = X[:, None] - tz[:, None] * (a[None] * wide + wob[:, None]); pz = Z[:, None] + tx[:, None] * (a[None] * wide + wob[:, None]); y = np.maximum(np.maximum(ground(px, pz), ground(px + 0.15, pz)), ground(px, pz + 0.15)); q = np.stack([px.ravel(), np.zeros(px.size), pz.ravel()], 1).astype(F); ruck = (np.maximum(noise(np.stack([np.repeat(s, 23), np.tile(a, m) * 0.5, np.full(px.size, seed)], 1).astype(F) * V(1 / 1.1, 1, 1), 1.0, 7 + seed), 0) ** 2).reshape(px.shape); edge = np.abs(a[None]) ** 8
    py = y + 0.050 + 0.13 * ruck * (1 - edge) - 0.035 * edge + 0.012 * noise(q, 0.6, 5).reshape(px.shape); ao = 1 - 0.35 * edge * np.ones_like(px); return sheet(np.stack([px, py, pz], 2)[:, ::-1], np.stack([np.tile(a, (m, 1)), np.tile(s[:, None], (1, 23))], 2)[:, ::-1], np.dstack([np.ones_like(px)] * 3 + [ao]), 'floral', 1.0, True, 0.045)


def curtain(wide, high, side, seed=0, tie=15.0):
    """Velvet, as high as a church, drawn aside and tied. Its rail is at the top, x 0 is the edge that is drawn to the middle; it hangs to -x * side."""
    cols, rows = 420, 130; u = np.linspace(0, 1, cols); y = np.linspace(0, 1, rows) ** 0.85 * high; W, Y = np.meshgrid(u, y); g = np.interp(Y, [0, tie * 0.55, tie, tie * 1.5, high * 0.62, high], [0.50, 0.36, 0.21, 0.36, 0.80, 1.0]); g = np.maximum(g, 0.2); out = np.interp(Y, [0, tie, high * 0.6, high], [0.44, 0.60, 0.14, 0.0]) ; pleat = 17 * 2 * np.pi * W + 1.1 * noise(np.stack([W.ravel() * 9, Y.ravel() / 17, Y.ravel() * 0 + seed], 1).astype(F), 1.0, 2).reshape(W.shape); deep = np.interp(Y, [0, tie, high], [1.55, 0.62, 1.05]) * (0.75 + 0.5 * noise(np.stack([W.ravel() * 5, Y.ravel() / 30, Y.ravel() * 0 + seed + 4], 1).astype(F), 1.0, 5).reshape(W.shape))
    X = (out + W * g) * wide + 0.30 * np.sin(pleat * 2 + 1) * np.interp(Y, [0, tie, high], [1, 0.4, 0.6]); Z_ = deep * np.sin(pleat) + 0.9 * np.sin(W * np.pi) * np.interp(Y, [0, tie, tie * 1.7, high], [2.2, 0.4, 2.4, 0.5]) + 0.25 * noise(np.stack([X.ravel(), Y.ravel() * 0.5, X.ravel() * 0 + seed], 1).astype(F), 2.4, 6).reshape(W.shape); Yy = Y - 0.7 * (1 - np.sin(pleat)) * 0.0; ao = np.clip(0.55 + 0.45 * np.sin(pleat), 0.16, 1); c = np.dstack([np.full(W.shape, v) * (0.86 + 0.22 * noise(np.stack([X.ravel(), Y.ravel() * 0.3, X.ravel() * 0], 1).astype(F), 6, 8).reshape(W.shape)) for v in (0.36, 0.040, 0.075)] + [ao]); P = np.stack([-side * X, Yy, Z_], 2); a = sheet(P if side < 0 else P[:, ::-1], np.dstack([W * wide * 1.5, Y]) if side < 0 else np.dstack([W * wide * 1.5, Y])[:, ::-1], c if side < 0 else c[:, ::-1], 'velvet', 1.0, True, 0.10)
    return a, float(-side * (0.60 + 0.105) * wide)


def swags(wide, n, drop, seed=0):
    """What hangs along the top: scallops of velvet with a fringe."""
    out = []
    for i in range(n):
        u, v = np.meshgrid(np.linspace(-1, 1, 90), np.linspace(0, 1, 60)); w = wide / n; sag = (1 - u * u); y = -(0.6 + drop * v * (0.30 + 0.70 * sag)) - 0.7 * sag * 0; f = np.sin(v * 7.5 * np.pi * 1.0 + 0.6 * np.sin(u * 3 + seed + i)) * 0.42 * (0.25 + sag) * v ** 0.5; z = 1.0 + 1.7 * sag * np.sin(v * np.pi * 0.62) + f; x = (i + 0.5 + u * 0.53) * w - wide / 2; ao = np.clip(0.62 + 0.38 * np.sin(v * 7.5 * np.pi + 0.6 * np.sin(u * 3 + seed + i)), 0.2, 1); gold = ss(0.90, 0.93, v); c = np.dstack([mix(a, b, gold) for a, b in ((0.36, 0.78), (0.040, 0.52), (0.075, 0.17))] + [ao]); out.append(sheet(np.stack([x, y, z], 2)[::-1], np.dstack([u * w, v * drop])[::-1], c[::-1], 'velvet', 1.0, True, 0.08))
        a = np.linspace(-0.97, 0.97, 74); vy = -(0.6 + drop * (0.30 + 0.70 * (1 - a * a))); X = (i + 0.5 + a * 0.53) * w - wide / 2; z0 = 1.0 + 1.7 * (1 - a * a) * math.sin(math.pi * 0.62) + np.sin(7.5 * np.pi + 0.6 * np.sin(a * 3 + seed + i)) * 0.42 * (0.25 + 1 - a * a)
        for j in range(len(a)):          # the fringe, cord by cord
            t = np.linspace(0, 1, 7)[:, None]; b = np.linspace(0, 2 * np.pi, 7)[None]; R = 0.085 * (1 + 0.9 * ss(0.12, 0.0, t) - 0.5 * ss(0.9, 1.0, t)); P = np.stack([X[j] + R * np.cos(b), vy[j] - 1.25 * t + 0 * b, z0[j] + R * np.sin(b)], 2); out.append(sheet(P, np.dstack([b * R + 0 * t, t * 1.25 + 0 * b]), np.dstack([np.full(P.shape[:2], q) for q in (0.80, 0.55, 0.20, 0.9)]), 'satin', 0.8, False))
    return stack(*out)


def rope_mesh(line, r, page='satin', tint=(0.80, 0.55, 0.20), turns=2.2, sides=20):
    """A thick cord of three strands along a line."""
    c = curve([(*q, 0) for q in line], 40)[:, :3].astype(float); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); m = max(int(d[-1] / (r * 0.35)), 8); s = np.linspace(0, d[-1], m); c = np.stack([np.interp(s, d, c[:, i]) for i in range(3)], 1); T = np.gradient(c, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); up = np.array([0.13, 0.08, 1.0]); A = np.cross(T, up); A /= np.linalg.norm(A, axis=1, keepdims=True); B = np.cross(T, A); a = np.linspace(0, 2 * np.pi, sides + 1); R = r * (0.80 + 0.26 * np.abs(np.cos(1.5 * (a[None] - s[:, None] * turns / r * 0.42)))); P = c[:, None] + R[..., None] * (np.cos(a)[None, :, None] * A[:, None] + np.sin(a)[None, :, None] * B[:, None]); ao = np.clip((R / r - 0.80) / 0.26 * 0.75 + 0.25, 0, 1); return sheet(P, np.dstack([np.tile(a * r, (m, 1)), np.tile(s[:, None], (1, sides + 1))]), np.dstack([np.full(R.shape, v) for v in tint] + [ao]), page, 0.8, False)
def tassel(at, size):
    out = []; o = np.array(at, float); t = np.linspace(0, 1, 40)[:, None]; b = np.linspace(0, 2 * np.pi, 49)[None]; R = size * np.interp(t, [0, 0.10, 0.24, 0.30, 0.36, 0.42, 1.0], [0.05, 0.20, 0.24, 0.13, 0.16, 0.22, 0.32]) * (1 + 0.07 * np.abs(np.sin(b * 16)) * (t > 0.40)); P = np.stack([o[0] + R * np.cos(b), o[1] - size * 1.6 * t + 0 * b, o[2] + R * np.sin(b)], 2); out.append(sheet(P, np.dstack([b * R, 0 * b + t * size]), np.dstack([np.full(R.shape, v) for v in (0.80, 0.55, 0.20)] + [0.45 + 0.55 * np.abs(np.sin(b * 16)) ** 0.5 + 0 * t]), 'satin', 0.8, False)); return out


def canvas(ground, cols=1100, rows=74):
    """The sky: a cloth as high as a hill, sewn from forty-four strips, hung up all the way round and slit open in one place. uv: metres round and up. Colour: seam, crease, stain, open."""
    A = math.atan2(SLIT[1], SLIT[0]); a = A + np.linspace(0, 2 * np.pi, cols); v = np.linspace(0, 1, rows) ** 1.35; far = SKY * 1.0; base = np.array([min(float(ground(far * math.cos(t), far * math.sin(t))), 14.0) for t in a]); base = np.minimum(np.minimum(base, np.roll(base, 3)), np.roll(base, -3)) - 1.6; base[-1] = base[0]
    V_, B = np.meshgrid(v, np.arange(cols), indexing='ij'); P = V_ * np.pi / 2; y = np.where(V_ < 0.22, base[B] + (26 - base[B]) * (V_ / 0.22), 0); q = np.clip((V_ - 0.22) / 0.78, 0, 1) * np.pi / 2; y = np.where(V_ < 0.22, y, 26 + 172 * np.sin(q) ** 0.80); R = np.where(V_ < 0.22, SKY, SKY * np.cos(q) ** 0.72); th = a[B]
    n = np.stack([np.cos(th).ravel() * 9, y.ravel() / 22, np.sin(th).ravel() * 9], 1).astype(F); strip = (th - A) / (2 * np.pi) * 44; f = strip - np.round(strip); seam = np.exp(-(f * 24) ** 2); hang = (0.55 * np.sin(strip * 2 * np.pi * 3 + 4 * noise(n, 1.0, 3).reshape(y.shape)) * (0.25 + 0.75 * np.exp(-y / 46)) + 0.9 * fbm(n * 1.7, 1.0, 4, 6).reshape(y.shape)) * ss(0, 8, R); R2 = R - 0.75 * hang - 0.35 * seam
    d = (th - A) * SKY; d = np.where(d > np.pi * SKY, d - 2 * np.pi * SKY, d); up = y - 12.0; wide = 3.1 * np.clip(1 - up / 13.0, 0, 1) ** 0.8 * (up > -3); near = np.exp(-np.abs(d) / 5.0); side = np.where(B < cols // 2, 1.0, -1.0); push = side * wide * near; th2 = th + push / SKY; R2 = R2 - np.sin(np.clip(1 - np.abs(d) / 6.0, 0, 1) * np.pi * 0.5) ** 3 * wide * 0.8
    p = np.stack([R2 * np.cos(th2), y, R2 * np.sin(th2)], 2); crease = np.clip(0.5 + 0.5 * np.gradient(hang, axis=1) * 3.0, 0, 1); stain = ss(16, -2, y + 5 * fbm(n * 4, 1.0, 4, 12).reshape(y.shape)) * ss(-0.02, -0.35, np.sin(th)); m = sheet(p, np.dstack([(th - A) * SKY, y]), np.dstack([seam, crease, stain, np.clip(near * (wide > 0.05), 0, 1)]), 'linen', 1.0, False); return m


def scraps():
    """Bits of the stair carpet that lie about in the woods, more of them the nearer one comes to the door. In the measure of the bay."""
    h = np.fromfile(os.path.join(ROOT, 'data', 'terrain', 'height.i16'), '<i2').reshape(1024, 1024) * 0.00390625
    def low(x, z): u, v = (np.asarray(x) + 200) / 0.5, (np.asarray(z) + 250) / 0.5; i, j = u.astype(int), v.astype(int); f, g = u - i, v - j; return (h[j, i] * (1 - f) + h[j, i + 1] * f) * (1 - g) + (h[j + 1, i] * (1 - f) + h[j + 1, i + 1] * f) * g
    out = []
    for k, (line, wide, deep) in enumerate([([(-134.6, 12.0), (-132.0, 11.8), (-129.4, 12.3)], 0.80, 0.02), ([(-125.2, 11.2), (-122.0, 10.2)], 0.78, 0.10), ([(-111.6, 8.6), (-109.0, 7.4)], 0.76, 0.12), ([(-91.6, 5.0), (-89.8, 4.8)], 0.74, 0.12), ([(-70.6, 3.4), (-69.4, 2.6)], 0.70, 0.11)]):
        pts = [(x, z, 0.0) for x, z in line]; r = runner(pts, lambda x, z, k=k, deep=deep: low(x, z) - deep * ss(0.35, 0.75, noise(np.stack([np.ravel(x), np.zeros(np.size(x)), np.ravel(z)], 1).astype(F), 0.9, 40 + k)).reshape(np.shape(x)) - 0.01, wide, 20 + k); out.append(r)
    return stack(*out)


def behind(sky, cols=1100, rows=74):
    """Behind the sky: a dark cloth all round, so that nobody sees the rest of it, and a plain copy of that piece of the sky which only throws its shadow, with the slit in it for the light to come through."""
    k = np.interp(np.linspace(0, 1, 1240), [0, 0.13, 0.17, 0.83, 0.87, 1], [17.5, 19.5, 25, 62, 67, 69.5]); far = np.interp(k, [17.5, 19.5, 25, 62, 67, 69.5], [SKY - 1.5, 238, 249, 249, 238, SKY - 1.5]); w = np.hanning(61); w /= w.sum(); far = np.convolve(np.pad(far, 30, 'edge'), w, 'valid'); th = np.radians(k); s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(far * np.cos(th)), np.diff(far * np.sin(th))))])
    t = np.linspace(0, 1, 64)[:, None]; up = np.clip(t / 0.66, 0, 1); over = np.clip((t - 0.66) / 0.34, 0, 1) * np.pi / 2; q = np.stack([np.tile(s / 9, (64, 1)).ravel(), np.tile(t * 2.2, (1, len(s))).ravel(), np.zeros(64 * len(s))], 1).astype(F); a = s[None] * 2 * np.pi / 2.7 + 1.5 * noise(q, 1.0, 3).reshape(64, -1); fold = (0.62 * np.sin(a) + 0.20 * np.sin(2 * a + 1)) * np.interp(t, [0, 0.4, 0.8, 1], [1.0, 0.8, 0.55, 0.2]); R = far[None] - fold - (far[None] - SKY + 4) * (1 - np.cos(over)); Y = 11.4 + 34 * up + 21 * np.sin(over) + 0 * R
    ao = np.clip(0.55 - 0.45 * np.sin(a), 0.12, 1); c = np.dstack([v * (0.8 + 0.4 * noise(q * 3, 1.0, 7).reshape(R.shape)) for v in (0.060, 0.024, 0.066)] + [ao]); cloth = sheet(np.stack([R * np.cos(th), Y, R * np.sin(th)], 2), np.dstack([np.tile(s * 1.3, (64, 1)), Y]), c, 'velvet', 1.0, False)
    p = sky['vertex'].reshape(rows, cols, 3); high = int(np.argmax(p[:, 0, 1] > 100)); bits = [p[:high:2, :100:2], p[:high:2, -76::2]]; plain = [sheet(b, np.zeros(b.shape[:2] + (2,)), np.ones(b.shape[:2] + (4,)), 'linen', 1.0, False) for b in bits]; return cloth, stack(*plain)


# ---- what grows where ------------------------------------------------------------------------------------------------------------------
def scatter(ground, x, z, cover, info):
    rng = np.random.default_rng(1974); put = []; taken = []
    def at(m, px, pz): return m[np.clip(((pz + HALF) / S + 0.5).astype(int), 0, N - 1), np.clip(((px + HALF) / S + 0.5).astype(int), 0, N - 1)]
    def sow(kinds, n, ok, gap, size, big=False, tries=60, region=205):
        k = 0; own = []
        for _ in range(tries):
            if k >= n: break
            px, pz = rng.uniform(-region, region, (2, 4000)); g = ok(px, pz) > rng.random(4000)
            for a, b in zip(px[g], pz[g]):
                if k >= n: break
                if any((a - q[0]) ** 2 + (b - q[1]) ** 2 < (max(gap, q[2])) ** 2 for q in (taken if big else own)): continue
                own.append((a, b, 0)); k += 1; taken.append((a, b, gap)) if big else None; put.append([kinds[rng.integers(len(kinds))], round(float(a), 2), round(float(ground(a, b)), 3), round(float(b), 2), round(float(rng.uniform(0, 360)), 1), round(float(rng.uniform(*size)), 3), round(float(rng.random()), 2)])
        return k
    free = lambda a, b: (at(info['path'], a, b) > 5) & (at(info['bed'], a, b) > 34) & (at(info['foyer'], a, b) > 3) & (at(info['shore'], a, b) < -9) & (np.hypot(a, b) < 203) & (np.hypot(a - CHOIR[0], b - CHOIR[1]) > 34) & (np.hypot(a - EARS[0], b - EARS[1]) > 21) & ~((np.abs(a) < 30) & (b > 20)) & (np.hypot(a - SLIT[0], b - SLIT[1]) > 22) & (np.hypot(a - HERD[0], b - HERD[1]) > 24)
    n = {}; n['trees'] = sow(['jacaranda'], 15, lambda a, b: free(a, b) & (at(info['path'], a, b) > 9), 25, (0.72, 1.25), True); n['quiver'] = sow(['quiver_a', 'quiver_a', 'quiver_b'], 34, lambda a, b: free(a, b) * 1.0, 9, (2.1, 3.6), True); n['hoodoo'] = sow(['cliff_c'], 7, lambda a, b: free(a, b) & (np.hypot(a, b) > 90), 26, (0.6, 1.15), True); n['rocks'] = sow(['rock'], 46, lambda a, b: free(a, b) * 0.8, 6, (0.9, 4.2), True)
    lush = lambda a, b: at(cover['b'][..., 3], a, b) * (at(info['path'], a, b) > 2.4) * (np.hypot(a, b) < 208); clump = lambda a, b: ss(0.10, 0.45, noise(np.stack([a, a * 0, b], 1).astype(F), 15, 31))
    n['ferns'] = sow(['fern_a', 'fern_b'], 620, lambda a, b: lush(a, b) * clump(a, b), 1.1, (1.0, 2.6), tries=200); n['aroids'] = sow(['aroid_a', 'aroid_b', 'aroid_c'], 420, lambda a, b: lush(a, b) * clump(b, a), 1.2, (1.4, 3.6), tries=200); n['flowers'] = sow(['gazania_a', 'gazania_b'], 760, lambda a, b: lush(a, b) * ss(0.0, 0.35, noise(np.stack([a, a * 0 + 5, b], 1).astype(F), 9, 33)), 0.55, (1.6, 3.6), tries=200)
    dry = lambda a, b: np.clip(at(cover['a'][..., 2], a, b), 0, 1) * (at(info['path'], a, b) > 2.4) * (at(info['shore'], a, b) < -3) * (at(info['steep'], a, b) < 0.25) * (np.hypot(a, b) < 208) * (at(info['bed'], a, b) > 30); n['succulents'] = sow(['succulent_a', 'succulent_b', 'iceplant'], 520, dry, 0.7, (2.2, 6.5), tries=300)
    print('LAND grown:', n, flush=True); return put


if __name__ == '__main__':
    import time
    from out import webp
    t0 = time.time(); x, z, h, cover, W, info = heights(); ground = Ground(h); q = np.clip(np.round(h / UNIT), -32768, 32767).astype('<i2'); os.makedirs(os.path.join(ROOT, 'data', 'unplace'), exist_ok=True); q.tofile(os.path.join(ROOT, 'data', 'unplace', 'height.i16')); print(f'LAND heights {h.min():.1f}..{h.max():.1f}, {time.time() - t0:.1f} s', flush=True)
    for k in 'ab': webp(os.path.join(ROOT, 'assets', 'unplace', f'land_{k}.webp'), np.maximum(cover[k], 0.004), 100); settings(f'assets/unplace/land_{k}.webp', 'data')
    run = [runner(W[k][W[k][:, 0] > 58] if k == 'slit' else W[k], ground, 1.62 if k == 'main' else 1.35, i) for i, k in enumerate(PATHS)]; raw('runner', [dict(stack(*run), name='runner')])
    L, tl = curtain(46, 58, 1, 3); R, tr = curtain(46, 58, -1, 11); raw('curtain_l', [L]); raw('curtain_r', [R]); raw('swags', [swags(118, 7, 9.5)]); raw('curtain_tie', [stack(rope_mesh([(-5.6, 0.6, -1.6), (-4.2, -0.5, 1.7), (0, -1.1, 2.7), (4.2, -0.5, 1.7), (5.6, 0.6, -1.6)], 0.42), rope_mesh([(1.2, -1.0, 2.7), (1.5, -3.0, 3.1), (1.35, -5.2, 3.0)], 0.30), *tassel((1.35, -5.0, 3.0), 3.4))])
    sky = canvas(ground); raw('sky', [sky], lods=False); cloth, shade = behind(sky); raw('backcloth', [cloth]); raw('sky_shade', [shade], lods=False); raw('scraps', [scraps()]); print(f'LAND cloth, {time.time() - t0:.1f} s', flush=True)
    if '--cloth' in sys.argv: sys.exit()
    put = scatter(ground, x, z, cover, info); json.dump(dict(size=N, spacing=S, unit=UNIT, milk=MILK, sky=SKY, tie=[tl, tr], paths={k: [[round(float(v), 3) for v in q[:3]] for q in l[::3]] for k, l in W.items()}, grown=put), open(os.path.join(ROOT, 'data', 'unplace', 'land.json'), 'w'), separators=(',', ':')); print(f'LAND done, {time.time() - t0:.1f} s', flush=True)
