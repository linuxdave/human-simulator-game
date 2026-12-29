"""The furniture of a theatre that never opened: doors that stand by themselves, signs with carved letters, a rope to pull, jars with a day in them, sugar with wings, and hats.
   Blender -b --factory-startup -P tools/unplace/props.py -- [name ...] [--look] [--h 1.0]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forms import *
from folk import Doll, lathe, angle, folds, rumple, beads, row, GOLD, WINE
from book import P as PAGE

HERE = os.path.dirname(os.path.abspath(__file__)); FONTS = os.path.join(HERE, '..', 'city_dress', 'fonts')
WOOD, TEAL, ROSE, CREAM, PLUM, CHINA = (0.42, 0.32, 0.22), (0.20, 0.36, 0.35), (0.60, 0.30, 0.30), (0.80, 0.70, 0.52), (0.26, 0.15, 0.30), (0.90, 0.86, 0.80)
_text = {}


# ---- letters: a picture of the words, a little out of focus, that lifts the wood ---------------------------------------------------
SLAB, SHOW = 'alfaslabone/AlfaSlabOne-Regular.ttf', 'limelight/Limelight-Regular.ttf'
def words(text, font=SLAB):
    if text in _text: return _text[text]
    import bpy
    f = bpy.data.fonts.load(os.path.abspath(os.path.join(FONTS, font)), check_existing=True); c = bpy.data.curves.new('words', 'FONT'); c.body = text; c.font = f; c.resolution_u = 6; o = bpy.data.objects.new('words', c); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.update(); m = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); m.calc_loop_triangles()
    v = np.array([q.co[:2] for q in m.vertices], F); t = np.array([q.vertices[:] for q in m.loop_triangles]); lo, hi = v.min(0), v.max(0); size = 110 / float(hi[1] - lo[1]); v = (v - lo) * size; w, h = (np.ceil((hi - lo) * size)).astype(int) + 1; a = np.zeros((h, w), F)
    for i, j, k in v[t]:          # every triangle of the outlines, filled in
        x0, y0 = np.floor(np.minimum(np.minimum(i, j), k)).astype(int); x1, y1 = np.ceil(np.maximum(np.maximum(i, j), k)).astype(int) + 1; X, Y = np.meshgrid(np.arange(x0, min(x1, w)), np.arange(y0, min(y1, h))); e = lambda p, q: (q[0] - p[0]) * (Y - p[1]) - (q[1] - p[1]) * (X - p[0]); A, B_, C_ = e(i, j), e(j, k), e(k, i); a[Y, X] = np.maximum(a[Y, X], (((A >= -0.01) & (B_ >= -0.01) & (C_ >= -0.01)) | ((A <= 0.01) & (B_ <= 0.01) & (C_ <= 0.01))).astype(F))
    bpy.data.objects.remove(o); a = np.pad(a[::-1], 12); k = np.exp(-np.linspace(-1.6, 1.6, 7) ** 2); k /= k.sum(); y = np.zeros(110)
    for ax in (0, 1): a = np.apply_along_axis(lambda v: np.convolve(v, k, 'same'), ax, a)
    _text[text] = (a.astype(F), len(y)); return _text[text]
def say(u, v, text, at, high, wide=None, font=SLAB):
    """How much of a letter there is at (u, v), 0..1. high: of the capitals; wide: at most so long."""
    a, cap = words(text, font); k = cap / high; k = max(k, a.shape[1] / wide) if wide else k; x = (u - at[0]) * k + a.shape[1] / 2 - 0.5; y = -(v - at[1]) * k + a.shape[0] / 2 - 0.5; h, w = a.shape; good = (x > 0) & (x < w - 1.01) & (y > 0) & (y < h - 1.01); x = np.clip(x, 0, w - 1.01); y = np.clip(y, 0, h - 1.01); i, j = x.astype(int), y.astype(int); f, g = (x - i).astype(F), (y - j).astype(F)
    return np.where(good, (a[j, i] * (1 - f) + a[j, i + 1] * f) * (1 - g) + (a[j + 1, i] * (1 - f) + a[j + 1, i + 1] * f) * g, 0).astype(F)


# ---- old paint -----------------------------------------------------------------------------------------------------------------------
def peeled(p, coat, bare=WOOD, much=0.5, low=0.0, seed=0, along=1):
    """Paint that has come off in flakes, more of it near the ground."""
    k = np.full(3, 1.0, F); k[along] = 0.30; q = p * k; w = 0.62 * fbm(q, 0.13, 4, seed) + 0.38 * noise(q, 0.022, seed + 5) + F(0.55) * np.exp(-np.maximum(p[:, 1] - low, 0) / 0.42); t = ss(0.62 - much, 0.70 - much, w)[:, None]; rim = np.exp(-((w - (0.63 - much)) / 0.035) ** 2)[:, None]; return (np.array(coat, F) * (1 - t) + np.array(bare, F) * t) * (1 + 0.25 * rim)
def cracks(p, much=0.004, along=1, seed=0): k = np.full(3, 1.0, F); k[along] = 0.07; return F(much) * (ss(0.80, 0.97, 1 - np.abs(noise(p * k, 0.045, seed))) + 0.5 * noise(p * k, 0.012, seed + 3))


# ---- doors ---------------------------------------------------------------------------------------------------------------------------
W2, HIGH = 0.56, 2.30		# half as wide as the opening, and how high it is
def door_frame():
    D = Doll((-1.02, -0.06, -0.28), (1.02, 3.16, 0.30), 0.0068, 0.10); X = lambda p: np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1); coat = lambda p, n: peeled(p, TEAL, much=0.44, seed=4)
    def posts(p):
        q = X(p); d = box(q, (0.675, 1.24, 0), (0.115, 1.24, 0.125), 0.012); on = ss(0.40, 0.46, p[:, 1]) * ss(2.16, 2.10, p[:, 1]) * ss(0.09, 0.11, np.abs(p[:, 2])); g = np.zeros(len(p), F)
        for k in (-1, 0, 1): g = np.maximum(g, np.exp(-((q[:, 0] - 0.675 - 0.052 * k) / 0.013) ** 2))
        d = d + F(0.014) * g * on; return many(0.004, d, box(q, (0.68, 0.17, 0), (0.150, 0.17, 0.165), 0.014), box(q, (0.68, 0.365, 0), (0.135, 0.022, 0.150), 0.016), box(q, (0.68, 2.43, 0), (0.150, 0.135, 0.160), 0.012)) + cracks(p, 0.0045, 1, 2)
    D.add(posts, 'paint', TEAL, 1.0, 0.004, 0.55, coat)
    D.add(lambda p: many(0.004, box(p, (0, 2.42, 0), (0.60, 0.115, 0.120), 0.010), box(p, (0, 2.36, 0), (0.60, 0.016, 0.142), 0.012), box(p, (0, 2.600, 0), (0.90, 0.030, 0.185), 0.018), box(p, (0, 2.655, 0), (0.96, 0.026, 0.215), 0.016)) + cracks(p, 0.0045, 0, 7), 'paint', TEAL, 1.0, 0.004, 0.55, lambda p, n: peeled(p, TEAL, much=0.36, seed=9, along=0))
    # the crown: half a shell, and in it something round, asleep
    def shell(p): q = p - V(0, 2.665, 0); a = np.arctan2(q[:, 0], q[:, 1]); r = np.hypot(q[:, 0] / F(0.86), q[:, 1] / F(0.46)); d = np.maximum((r - 1) * F(0.46), np.abs(q[:, 2]) - F(0.072) - F(0.026) * r * np.cos(a * 13)); return np.maximum(d, -q[:, 1])
    D.add(lambda p: shell(p) + cracks(p, 0.003, 1, 3), 'paint', CREAM, 1.0, 0.008, 0.7, lambda p, n: peeled(p, (0.62, 0.50, 0.40), much=0.40, low=2.3, seed=2))
    C = V(0, 2.865, 0.085)
    def moon(p): q = p - C; M = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1); d = egg(q, (0, 0, 0), (0.185, 0.185, 0.080)); d = both(d, egg(q, (0, -0.018, 0.085), (0.026, 0.040, 0.030)), 0.03); d = both(d, egg(M, (0.072, 0.034, 0.060), (0.040, 0.030, 0.026)), 0.014); d = both(d, egg(M, (0.092, -0.050, 0.050), (0.040, 0.034, 0.024)), 0.035); d = cut(d, rope(M, [(0.036, 0.024, 0.090, 0.005), (0.072, 0.012, 0.092, 0.006), (0.108, 0.026, 0.078, 0.005)], 6), 0.006); return cut(d, rope(q, [(-0.070, -0.082, 0.070, 0.004), (0, -0.104, 0.082, 0.008), (0.070, -0.082, 0.070, 0.004)], 8), 0.008)
    D.add(moon, 'brass', (0.74, 0.55, 0.26), 0.8, 0.006, 0.8); Q = lambda p: X(p) - V(0.68, 2.43, 0)
    D.add(lambda p: many(0.004, *[(lambda q: many(0.005, np.hypot(np.hypot(q[:, 0], q[:, 1]) - 0.085, q[:, 2]) - 0.012, egg(q, (0, 0, 0), (0.036, 0.036, 0.030)), (np.hypot(np.hypot(q[:, 0], q[:, 1]) - 0.055, q[:, 2]) - (0.012 + 0.006 * np.cos(np.arctan2(q[:, 0], q[:, 1]) * 8)))))(Q(p) - V(0, 0, s)) for s in (0.160, -0.160)]), 'brass', (0.72, 0.52, 0.24), 0.8, 0.003, 0.8)
    D.add(lambda p: box(p, (0, 0.010, 0), (0.86, 0.055, 0.235), 0.022) + cracks(p, 0.007, 0, 12) + F(0.012) * ss(0.45, 0.0, np.abs(p[:, 0])) * ss(0.0, 0.06, p[:, 1]), 'planks', WOOD, 1.0, 0.004, 0.6); return D


def door_leaf():
    """Hung on the line x 0, 1.10 wide. Both sides are the same, as far as anybody knows."""
    D = Doll((-0.03, -0.02, -0.14), (1.13, 2.31, 0.14), 0.0062, 0.08); P_ = [(0.295, 1.66, 0.170, 0.46), (0.805, 1.66, 0.170, 0.46), (0.295, 0.62, 0.170, 0.38), (0.805, 0.62, 0.170, 0.38)]
    def slab(p):
        d = box(p, (0.55, 1.145, 0), (0.545, 1.135, 0.028), 0.005); z = np.abs(p[:, 2]); q = np.stack([p[:, 0], p[:, 1], z], 1)
        for i, (x, y, a, b) in enumerate(P_):
            if i < 2: r = np.maximum(np.abs(p[:, 0] - x) - a, np.maximum(np.where(p[:, 1] > y + b - a, np.hypot(p[:, 0] - x, p[:, 1] - (y + b - a)) - a, -1.0), -(p[:, 1] - y + b))); r = np.maximum(r, p[:, 1] - y - b)
            else: r = np.maximum(np.abs(p[:, 0] - x) - a, np.abs(p[:, 1] - y) - b)
            d = cut(d, np.maximum(r, 0.012 - z), 0.004); field = np.maximum(r + 0.052, z - 0.023); d = both(d, np.maximum(field, (r + 0.036) * 0.5 + (z - 0.013) * 0.86), 0.003); d = both(d, np.hypot(r + 0.004, z - 0.026) - 0.0085, 0.003)
        return d + cracks(p, 0.0032, 1, 21)
    D.add(slab, 'paint', ROSE, 1.0, 0.004, 0.6, lambda p, n: peeled(p, (0.50, 0.15, 0.15), much=0.38, seed=31)); Z = lambda p: np.stack([p[:, 0], p[:, 1], np.abs(p[:, 2])], 1)
    D.add(lambda p: many(0.006, ball(Z(p), (1.015, 1.06, 0.092), 0.036) - F(0.003) * np.cos(np.arctan2(p[:, 1] - 1.06, p[:, 0] - 1.015) * 12), rod(Z(p), (1.015, 1.06, 0.02), (1.015, 1.06, 0.07), 0.013), egg(Z(p), (1.015, 1.06, 0.028), (0.046, 0.070, 0.010)), egg(Z(p), (1.015, 0.93, 0.028), (0.020, 0.034, 0.008))), 'brass', (0.78, 0.56, 0.24), 0.6, 0.002, 0.8)
    D.add(lambda p: many(0.003, *[np.hypot(np.hypot(p[:, 0] - 0.55, p[:, 1] - 1.52) - 0.062, np.abs(p[:, 2]) - 0.031) - 0.0125 - F(0.003) * np.cos(angle(np.stack([p[:, 0] - 0.55, p[:, 2] * 0, p[:, 1] - 1.52], 1)) * 14)]), 'brass', (0.78, 0.56, 0.24), 0.6, 0.002, 0.8)
    plate = lambda p: np.maximum(np.hypot((p[:, 0] - 0.55) / 0.085, (p[:, 1] - 1.78) / 0.058) - 1, 0) * 0.058 + np.maximum(np.abs(np.abs(p[:, 2]) - 0.030) - 0.0055, 0) - F(0.002); D.add(lambda p: plate(p) - F(0.0055) * say(p[:, 0] * np.sign(p[:, 2]) + 0.55 * (1 - np.sign(p[:, 2])), p[:, 1], '0', (0.55, 1.78), 0.066), 'brass', (0.76, 0.56, 0.26), 0.7, 0.001, 0.9)
    D.add(lambda p: many(0.002, *[many(0.002, box(Z(p), (0.15, y, 0.030), (0.155, 0.020, 0.0045), 0.004), rod(p, (0.0, y - 0.06, 0), (0.0, y + 0.06, 0), 0.016)) for y in (0.22, 1.14, 2.06)]), 'brass', (0.42, 0.34, 0.24), 1.0, 0.002, 0.6); return D


def mat():
    D = Doll((-0.52, -0.02, -0.34), (0.52, 0.06, 0.34), 0.0036, 0.03); low = lambda p: say(p[:, 0], -p[:, 2], 'YOU ARE EARLY', (0, 0), 0.105, 0.80)
    D.add(lambda p: (box(p, (0, 0.012, 0), (0.475, 0.016, 0.290), 0.010) + F(0.0045) * noise(p, 0.012, 2) + F(0.004) * noise(p, 0.05, 6) + F(0.007) * low(p) * ss(0.0, 0.015, p[:, 1])), 'sack', (0.62, 0.44, 0.24), 1.0, 0.003, 0.5, lambda p, n: np.array((0.60, 0.42, 0.22), F) * (1 - 0.90 * ss(0.3, 0.6, low(p)))[:, None])
    D.add(lambda p: np.hypot(box(p, (0, 0.014, 0), (0.480, 0.0, 0.295), 0.0), 0) - 0.0 if False else np.hypot(np.maximum(np.abs(p[:, 0]) - 0.478, np.abs(p[:, 2]) - 0.293), p[:, 1] - 0.013) - 0.012 - F(0.003) * np.sin((p[:, 0] + p[:, 2]) * 260), 'cord', (0.36, 0.10, 0.10), 1.0, 0.002); return D


# ---- signs ---------------------------------------------------------------------------------------------------------------------------
def arrow(text, coat, ink=GOLD, seed=0, wide=1.60, way=1.0):
    """A board with one pointed end; it hangs from its blunt third and points to +x, or to -x if way is -1. The letters are on the side of +z either way."""
    x0, x1 = sorted((-0.60 * way, (wide - 0.14) * way)); D = Doll((x0, -0.24, -0.06), (x1, 0.24, 0.07), 0.0043, 0.05); R = wide - 0.20; mid = (R - 0.24 - 0.50) / 2 + 0.02
    def plank(p): p = p * V(way, 1, 1); x, y = p[:, 0], p[:, 1]; tip = ss(R - 0.30, R, x) if False else np.clip((x - R + 0.26) / 0.26, 0, 1); d = np.maximum(np.maximum(np.abs(y + 0.010 * np.sin(x * 3 + seed)) - F(0.170) * (1 - tip) - F(0.004), x - R), -0.50 - x - F(0.016) * noise(p * V(0, 1, 1), 0.05, seed)); return inside(d * F(0.80), np.abs(p[:, 2]) - 0.021, 0.008) + cracks(p, 0.0042, 0, seed + 5)
    L = lambda p: say(p[:, 0], p[:, 1], text, (mid * way, 0.0), 0.150, R - 0.20 + 0.36) * ss(0.0, 0.01, p[:, 2])
    def paint(p, n): c = peeled(p, coat, much=0.34, low=-2.0, seed=seed, along=0); t = ss(0.35, 0.6, L(p))[:, None]; return c * (1 - t) + np.array(ink, F) * (0.85 + 0.25 * noise(p, 0.03, 8))[:, None] * t
    D.add(lambda p: plank(p) - F(0.0085) * L(p), 'paint', coat, 1.0, 0.003, 0.5, paint); D.add(lambda p: many(0.001, *[egg(p, (0.0, y, 0.022), (0.017, 0.017, 0.010)) for y in (-0.09, 0.09)]), 'brass', (0.45, 0.36, 0.24), 1.0, 0.001, 0.5); return D
def board(lines, coat, ink=GOLD, wide=0.80, high=0.36, seed=0):
    """A sign to hang over a door or to lean against something."""
    D = Doll((-wide - 0.05, -high - 0.05, -0.07), (wide + 0.05, high + 0.05, 0.08), 0.0043, 0.05)
    def L(p): return np.maximum.reduce([say(p[:, 0], p[:, 1], t, (0, y), h, wide * 1.72, SHOW if h > 0.14 else SLAB) for t, y, h in lines]) * ss(0.0, 0.01, p[:, 2])
    def plank(p): d = box(p, (0, 0, 0), (wide - 0.03, high - 0.03, 0.017), 0.004); seam = np.minimum(np.abs(p[:, 1] - high * 0.33), np.abs(p[:, 1] + high * 0.33)); return d + cracks(p, 0.0036, 0, seed + 5) + F(0.007) * np.exp(-(seam / 0.004) ** 2)
    def paint(p, n): c = peeled(p, coat, much=0.30, low=-3.0, seed=seed, along=0); t = ss(0.35, 0.6, L(p))[:, None]; return c * (1 - t) + np.array(ink, F) * (0.85 + 0.25 * noise(p, 0.03, 8))[:, None] * t
    D.add(lambda p: plank(p) - F(0.0085) * L(p), 'paint', coat, 1.0, 0.003, 0.5, paint); f = lambda p: np.hypot(np.maximum(np.abs(p[:, 0]) - wide + 0.02, np.abs(p[:, 1]) - high + 0.02), p[:, 2] - 0.004); D.add(lambda p: both(f(p) - 0.026, np.hypot(np.maximum(np.abs(p[:, 0]) - wide + 0.055, np.abs(p[:, 1]) - high + 0.055), p[:, 2] - 0.016) - 0.009, 0.006) + cracks(p, 0.003, 0, seed + 11), 'paint', (0.55, 0.36, 0.14), 0.8, 0.002, 0.8); return D
def post():
    D = Doll((-0.16, -0.05, -0.16), (0.16, 3.62, 0.16), 0.0060, 0.10); D.add(lambda p: lathe(p, [(-0.04, 0.095), (0.10, 0.088), (0.22, 0.062), (1.6, 0.056), (3.20, 0.052), (3.26, 0.052)], r=0.008) + cracks(p, 0.005, 1, 3), 'paint', TEAL, 1.0, 0.004, 0.6, lambda p, n: peeled(p, (0.62, 0.52, 0.42), much=0.44, seed=14)); D.add(lambda p: many(0.006, ring(p, (0, 3.26, 0), 0.052, 0.016), ball(p, (0, 3.38, 0), 0.078), egg(p, (0, 3.49, 0), (0.030, 0.060, 0.030)), ring(p, (0, 0.24, 0), 0.066, 0.014)), 'brass', GOLD, 0.6, 0.003, 0.7); return D


# ---- a rope, and what one pulls it by ---------------------------------------------------------------------------------------------------
TURN = 0.42
def twist(p, r=0.040, n=3): a = angle(p); return a - p[:, 1] * F(2 * math.pi / TURN), np.hypot(p[:, 0], p[:, 2])
def strands(p, r): a, x = twist(p); return (x - F(r) - F(r * 0.26) * np.abs(np.cos(a * 1.5)) + F(r * 0.03) * np.cos(a * 24)) * F(0.75)
def cord():
    """Six metres of bell rope; one piece goes on where the other one ends."""
    D = Doll((-0.09, -0.01, -0.09), (0.09, TURN * 14 + 0.01, 0.09), 0.0062, 0.05); D.add(lambda p: np.maximum(strands(p, 0.044), np.abs(p[:, 1] - TURN * 7) - TURN * 7), 'cord', GOLD, 0.8, 0.0, 0.6, lambda p, n: np.where((np.floor((twist(p)[0] / (2 * np.pi) * 3) % 3) == 0)[:, None], np.array((0.46, 0.07, 0.09), F), np.array((0.72, 0.49, 0.18), F))); return D
def tassel():
    """Hangs from y 0, about a metre long."""
    D = Doll((-0.24, -1.12, -0.24), (0.24, 0.10, 0.24), 0.0052, 0.08); D.add(lambda p: np.maximum(strands(p, 0.044), np.abs(p[:, 1] - 0.02) - 0.07), 'cord', GOLD, 0.8, 0.004); D.add(lambda p: lathe(p, [(-0.34, 0.050), (-0.29, 0.105), (-0.20, 0.135), (-0.11, 0.105), (-0.05, 0.050)], r=0.01) - F(0.006) * np.abs(np.cos(angle(p) * 15)), 'satin', (0.50, 0.07, 0.10), 0.8, 0.004)
    D.add(lambda p: many(0.004, ring(p, (0, -0.05, 0), 0.056, 0.020), ring(p, (0, -0.345, 0), 0.066, 0.024), beads(p, 16, 0.128, 0.017, (0, -0.195, 0))), 'brass', GOLD, 0.6, 0.002, 0.7)
    D.add(lambda p: lathe(p, [(-1.08, 0.205), (-0.95, 0.190), (-0.70, 0.155), (-0.46, 0.105), (-0.36, 0.072)], r=0.02) - F(0.011) * np.abs(np.cos(angle(p) * 21 + 1.2 * noise(p * V(1, 0.3, 1), 0.10, 3))) - F(0.004) * np.cos(angle(p) * 76) + F(0.022) * noise(p * V(1, 0, 1), 0.035, 5) * ss(-0.9, -1.08, p[:, 1]), 'cord', (0.74, 0.50, 0.19), 0.9, 0.004, 0.8); return D


# ---- for a queue --------------------------------------------------------------------------------------------------------------------------
SPAN, SAG = 2.30, 0.34
def stanchion():
    """A brass post a metre high, with a ball on top and a ring to hang a rope in on either side (x)."""
    D = Doll((-0.24, -0.02, -0.24), (0.24, 1.16, 0.24), 0.0048, 0.06); dent = lambda p: F(0.0022) * noise(p, 0.035, 4) + F(0.0012) * noise(p, 0.012, 9)
    D.add(lambda p: lathe(p, [(0.0, 0.196), (0.022, 0.200), (0.040, 0.186), (0.058, 0.120), (0.085, 0.062), (0.12, 0.036), (0.20, 0.0275), (0.90, 0.0265), (0.94, 0.036), (0.965, 0.040), (0.99, 0.030), (1.01, 0.026)], r=0.004) + dent(p), 'brass', (0.78, 0.56, 0.24), 1.0, 0.0, 0.7)
    D.add(lambda p: many(0.004, ball(p, (0, 1.065, 0), 0.062), ring(p, (0, 0.62, 0), 0.028, 0.007), ring(p, (0, 0.952, 0), 0.040, 0.008), *[ring(p, (x, 0.945, 0), 0.026, 0.0065, 2) for x in (0.062, -0.062)]) + dent(p), 'brass', (0.80, 0.58, 0.26), 0.8, 0.0, 0.7); return D
def velvet():
    """The rope between two of them: hung at x -/+ 1.15 and y 0, and in the middle a hand lower than one would like."""
    D = Doll((-SPAN / 2 - 0.02, -SAG - 0.07, -0.07), (SPAN / 2 + 0.02, 0.07, 0.07), 0.0056, 0.05); t = np.linspace(-1, 1, 15); line = [(x * (SPAN / 2 - 0.085), -SAG + (SAG - 0.02) * abs(x) ** 2.1, 0.0, 0.031 + 0.003 * math.cos(i * 2.3)) for i, x in enumerate(t)]
    D.add(lambda p: rope(p, line, 6) + F(0.0035) * noise(p, 0.030, 3) + F(0.0022) * np.cos(p[:, 0] * 95 + 3 * noise(p, 0.12, 5)), 'velvet', (0.40, 0.045, 0.085), 1.0, 0.004, 0.7)
    D.add(lambda p: many(0.003, *[f for s in (1, -1) for f in (rod(p, (s * (SPAN / 2 - 0.120), -0.062, 0), (s * (SPAN / 2 - 0.062), -0.022, 0), 0.037, 0.030), rope(p, [(s * (SPAN / 2 - 0.066), -0.026, 0, 0.0085), (s * (SPAN / 2 - 0.020), 0.006, 0, 0.0075), (s * (SPAN / 2 + 0.002), -0.010, 0, 0.007), (s * (SPAN / 2 - 0.018), -0.028, 0, 0.0055)], 8))]), 'brass', (0.80, 0.58, 0.26), 0.8, 0.002, 0.8); return D


# ---- a day in a jar -----------------------------------------------------------------------------------------------------------------------
def jar():
    D = Doll((-0.26, -0.02, -0.26), (0.26, 0.60, 0.26), 0.0036, 0.05); a_ = lambda p: angle(p) * 0.176
    cap = lambda p: lathe(p, [(0.405, 0.176), (0.425, 0.152), (0.455, 0.140), (0.485, 0.142), (0.500, 0.120), (0.510, 0.05), (0.512, 0.004)], r=0.004) - F(0.016) * np.cos(angle(p) * 13 + 0.5 * np.sin(angle(p) * 3)) * ss(0.455, 0.40, p[:, 1]) + folds(p, 0.004, 0.04, 0.2, 5); D.add(cap, 'gingham', (0.66, 0.20, 0.22), 1.0, 0.003, 0.5); D.add(lambda p: many(0.003, ring(p, (0, 0.452, 0), 0.146, 0.007) - F(0.002) * np.sin(angle(p) * 60), rope(p, [(0.0, 0.452, 0.150, 0.006), (0.05, 0.47, 0.19, 0.006), (0.075, 0.44, 0.195, 0.006), (0.0, 0.450, 0.155, 0.006)], 8), rope(p, [(0.0, 0.452, 0.150, 0.006), (-0.05, 0.47, 0.19, 0.006), (-0.075, 0.44, 0.195, 0.006), (0.0, 0.450, 0.155, 0.006)], 8), rope(p, [(0.0, 0.45, 0.155, 0.006), (0.03, 0.40, 0.195, 0.005), (0.035, 0.34, 0.20, 0.005)], 8)), 'cord', (0.72, 0.60, 0.40), 1.0, 0.002)
    T = lambda p: say(a_(p), p[:, 1], 'TUESDAY', (0, 0.215), 0.044, 0.215); D.add(lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - 0.1735) - 0.0032, np.maximum(np.abs(a_(p)) - 0.128, np.abs(p[:, 1] - 0.215) - 0.062) + F(0.005) * noise(p, 0.02, 3)) - F(0.0022) * T(p), 'linen', (0.86, 0.78, 0.60), 1.0, 0.001, 0.4, lambda p, n: np.array((0.86, 0.78, 0.60), F) * (1 - 0.88 * ss(0.3, 0.6, T(p)))[:, None])
    D.add(lambda p: np.maximum(p[:, 1] - 0.070 - F(0.050) * noise(p * V(1, 0, 1), 0.16, 4) - F(0.008) * noise(p, 0.02, 6), np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.150, 0.010 - p[:, 1])), 'moss', (0.30, 0.44, 0.22), 1.0, 0.003); D.add(lambda p: many(0.03, ball(p, (0.050, 0.315, -0.02), 0.034), ball(p, (0.010, 0.325, -0.03), 0.042), ball(p, (-0.035, 0.312, -0.02), 0.030)) + F(0.004) * noise(p, 0.016, 5), 'curly', (0.92, 0.88, 0.86), 1.0, 0.004); return D
def jar_glass():
    D = Doll((-0.22, -0.02, -0.22), (0.22, 0.50, 0.22), 0.0070, 0.05); D.add(lambda p: lathe(p, [(0.0, 0.140), (0.015, 0.162), (0.04, 0.170), (0.34, 0.170), (0.38, 0.158), (0.41, 0.134), (0.47, 0.130)], r=0.012), 'satin', (1, 1, 1)); return D
def jar_sun():
    D = Doll((-0.12, 0.08, -0.12), (0.12, 0.30, 0.12), 0.0042, 0.05); D.add(lambda p: ball(p, (-0.030, 0.195, 0.010), 0.043) - F(0.012) * np.maximum(np.cos(np.arctan2(p[:, 0] + 0.03, p[:, 1] - 0.195) * 10), 0) * np.exp(-((p[:, 2] - 0.01) / 0.016) ** 2), 'satin', (1.0, 0.80, 0.36)); return D


# ---- sugar --------------------------------------------------------------------------------------------------------------------------------
def wing():
    """Grows out of x 0 towards +x and lies flat; thin enough for light to come through."""
    D = Doll((-0.03, -0.05, -0.18), (0.46, 0.07, 0.24), 0.0033, 0.05)
    def f(p): x, z = p[:, 0], p[:, 2]; t = np.clip(x / 0.42, 0, 1); lead = -0.050 - 0.075 * np.sin(t * np.pi * 0.8); back = 0.060 + 0.115 * np.sin(np.clip(t, 0, 1) ** 0.8 * np.pi * 0.88) + 0.012 * np.cos(x * 58); edge = np.maximum(np.maximum(lead - z, z - back), np.maximum(-x - 0.01, np.hypot(np.maximum(x - 0.30, 0), z - 0.02) - 0.135)); a = np.arctan2(z - 0.0, x + 0.10); v = np.exp(-(np.abs(np.sin(a * 11)) / 0.10) ** 2) + 0.7 * np.exp(-((z - lead) / 0.008) ** 2); return np.maximum(np.abs(p[:, 1] - F(0.055) * np.sin(t * 2.2) + F(0.010) * noise(p, 0.09, 2)) - F(0.0030) - F(0.0048) * v * (1 - 0.7 * t), edge) * F(0.8)
    D.add(f, 'skin', (0.86, 0.72, 0.66), 0.5, 0.002, 0.6, lambda p, n: lerp3((0.90, 0.70, 0.66), (0.62, 0.72, 0.86), ss(0.05, 0.40, p[:, 0]))); return D
def lerp3(a, b, t): return np.array(a, F) * (1 - t[:, None]) + np.array(b, F) * t[:, None]


# ---- behind the sky ------------------------------------------------------------------------------------------------------------------------
def timber():
    """Four metres of beam, lying along x."""
    D = Doll((-2.08, -0.11, -0.13), (2.08, 0.11, 0.13), 0.0085, 0.08); D.add(lambda p: box(p, (0, 0, 0), (2.0, 0.062, 0.085), 0.010) + cracks(p, 0.008, 0, 4) + F(0.012) * ss(0.35, 0.7, noise(p * V(0.4, 1, 1), 0.3, 7)) * ss(0.04, 0.06, np.abs(p[:, 1])), 'planks', (0.52, 0.38, 0.24), 1.0, 0.003, 0.6); D.add(lambda p: many(0.001, *[egg(p, (x, y, 0.082), (0.013, 0.013, 0.007)) for x in (-1.90, 1.90) for y in (-0.028, 0.028)]), 'brass', (0.20, 0.18, 0.17), 1.0, 0.001); return D
def sandbag():
    """Hangs from y 0."""
    D = Doll((-0.30, -1.06, -0.26), (0.30, 0.05, 0.26), 0.0062, 0.08); D.add(lambda p: lathe(p, [(-1.00, 0.06), (-0.97, 0.19), (-0.80, 0.245), (-0.55, 0.225), (-0.32, 0.140), (-0.22, 0.060), (-0.14, 0.100), (-0.08, 0.115)], 1.0, 0.85, r=0.02) + folds(p, 0.020, 0.09, 0.45, 5) + rumple(p, 0.007, 0.08, 3), 'sack', (0.62, 0.50, 0.34), 1.0, 0.004, 0.6); D.add(lambda p: many(0.004, ring(p, (0, -0.215, 0), 0.068, 0.017), ring(p, (0, -0.245, 0), 0.074, 0.016), rod(p, (0, -0.21, 0.06), (0, 0.04, 0.0), 0.012)), 'cord', (0.66, 0.54, 0.36), 1.0, 0.003); return D
def stencil():
    """What it says on the back of the sky, six metres wide. As thin as paint, and it hangs a finger's breadth before the cloth."""
    D = Doll((-3.3, -1.25, -0.03), (3.3, 1.25, 0.03), 0.0165, 0.05); gap = lambda p: ss(0.018, 0.034, np.abs(((p[:, 0] + 0.11) % 0.46) - 0.23)); wear = lambda p: ss(0.72, 0.60, 0.5 * noise(p, 0.10, 3) + 0.5 * noise(p, 0.35, 8))
    def L(p): return np.maximum.reduce([say(p[:, 0], p[:, 1], t, (0, y), h, 6.2, f) for t, y, h, f in (('SKY  No. 2', 0.52, 0.72, SLAB), ('THIS SIDE UP', -0.62, 0.52, SLAB))]) * gap(p) * wear(p)
    D.add(lambda p: np.maximum(np.abs(p[:, 2]) - 0.014, (0.5 - L(p)) * 0.05), 'linen', (0.050, 0.042, 0.050), 1.0, 0.0, 0.2); return D
def bucket():
    D = Doll((-0.28, -0.02, -0.28), (0.28, 0.62, 0.30), 0.0052, 0.08); D.add(lambda p: many(0.004, lathe(p, [(0.0, 0.150), (0.18, 0.180), (0.36, 0.210)], r=0.004, thick=0.006), np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.150, np.abs(p[:, 1] - 0.008) - 0.008), ring(p, (0, 0.36, 0), 0.212, 0.011), ring(p, (0, 0.05, 0), 0.158, 0.007), rope(p, [(-0.212, 0.33, 0, 0.007), (-0.19, 0.46, 0.09, 0.007), (0, 0.555, 0.15, 0.010), (0.19, 0.46, 0.09, 0.007), (0.212, 0.33, 0, 0.007)], 10)), 'brass', (0.42, 0.42, 0.42), 1.2, 0.003, 0.7)
    D.add(lambda p: np.minimum(np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.195, np.abs(p[:, 1] - 0.285 - F(0.004) * noise(p, 0.1, 3)) - 0.012), np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - np.interp(p[:, 1], [0, 0.36], [0.158, 0.218]).astype(F)) - 0.008, F(0.12) + F(0.17) * (1 - np.maximum(np.cos(angle(p) * 5 + 1.0), 0) * (0.6 + 0.4 * np.sin(angle(p) * 2))) - (p[:, 1] - 0.02))) , 'satin', (0.36, 0.50, 0.74), 0.5, 0.006, 0.2); return D


# ---- hats ----------------------------------------------------------------------------------------------------------------------------------
def hat_cosy():
    """A tea cosy, with the tea pot still in it. Sits on a head whose top is at y 0.10."""
    D = Doll((-0.40, -0.06, -0.26), (0.40, 0.42, 0.26), 0.0042, 0.06); C = [(-0.03, 0.180), (0.02, 0.196), (0.10, 0.198), (0.18, 0.168), (0.24, 0.108), (0.272, 0.030)]
    knit = lambda p: lathe(p, C, r=0.01) - F(0.0070) * np.abs(np.cos(angle(p) * 17)) - F(0.0035) * np.cos(p[:, 1] * 2 * np.pi / 0.014 + 3.0 * np.abs(np.cos(angle(p) * 17))); band_ = lambda p, n: np.where((np.floor((p[:, 1] + 0.03) / 0.046) % 3)[:, None] == 0, np.array((0.78, 0.34, 0.30), F), np.where((np.floor((p[:, 1] + 0.03) / 0.046) % 3)[:, None] == 1, np.array((0.86, 0.72, 0.42), F), np.array((0.30, 0.50, 0.48), F)))
    D.add(knit, 'knit', (0.7, 0.4, 0.3), 1.0, 0.004, 0.6, band_); D.add(lambda p: ball(p, (0, 0.318, 0), 0.056) + F(0.016) * noise(p, 0.022, 4) + F(0.008) * noise(p, 0.010, 5), 'curly', (0.86, 0.40, 0.36), 1.0, 0.004)
    D.add(lambda p: many(0.01, rope(p, [(0.15, 0.03, 0, 0.040), (0.235, 0.055, 0, 0.033), (0.285, 0.125, 0, 0.024), (0.345, 0.165, 0, 0.022)], 10), rope(p, [(-0.17, 0.140, 0, 0.018), (-0.27, 0.165, 0, 0.019), (-0.315, 0.095, 0, 0.018), (-0.265, 0.020, 0, 0.017), (-0.17, 0.010, 0, 0.016)], 10)), 'satin', CHINA, 0.35, 0.004, 0.4); D.add(lambda p: many(0.0, ring(p, (0.187, 0.045, 0), 0.052, 0.013, 0), ring(p, (-0.190, 0.140, 0), 0.030, 0.010, 0), ring(p, (-0.193, 0.012, 0), 0.028, 0.010, 0)), 'knit', (0.86, 0.72, 0.42), 1.0, 0.003); return D
def hat_horn():
    """A brass flower that hums along. It grows out of a velvet band."""
    D = Doll((-0.34, -0.06, -0.30), (0.34, 0.62, 0.52), 0.0052, 0.07); T = turned(0, 52, 0)
    D.add(lambda p: lathe(p, [(-0.03, 0.182), (0.0, 0.190), (0.035, 0.186), (0.06, 0.176)], r=0.012) + folds(p, 0.004, 0.05, 0.2, 3), 'velvet', (0.30, 0.10, 0.18), 1.0, 0.004); D.add(lambda p: beads(p, 22, 0.190, 0.011, (0, 0.016, 0)), 'brass', GOLD, 0.5, 0.002); D.add(lambda p: np.maximum(np.hypot(np.hypot(p[:, 0], p[:, 2]), (p[:, 1] - 0.05) * 1.5) - 0.150, 0.05 - p[:, 1]), 'velvet', (0.30, 0.10, 0.18), 1.0, 0.01)
    D.add(lambda p: rope(p, [(0.0, 0.10, -0.03, 0.018), (0.06, 0.20, -0.09, 0.019), (0.0, 0.29, -0.13, 0.021), (-0.055, 0.36, -0.07, 0.024), (0.0, 0.41, 0.02, 0.030)], 12), 'brass', GOLD, 0.45, 0.006)
    def flare(p): q = (p - V(0, 0.41, 0.02)) @ T; return lathe(q, [(0.0, 0.030), (0.10, 0.040), (0.20, 0.066), (0.27, 0.110), (0.315, 0.185)], r=0.003, thick=0.0075, wave=lambda q: F(0.017) * np.cos(angle(q) * 8) * ss(0.17, 0.31, q[:, 1]))
    D.add(flare, 'brass', GOLD, 0.45, 0.004, 0.8); return D
def eyeball(p, n, k, iris): q = p @ np.eye(3, dtype=F); return q


ARROWS = dict(sign_opening=('THE OPENING', WINE, 1), sign_pasture=('SITTING PASTURE', (0.34, 0.42, 0.26), -1), sign_choir=('THE CHOIR', (0.56, 0.30, 0.20), 1), sign_aunts=('THREE AUNTS', PLUM, -1), sign_hedge=('IT LISTENS', TEAL, -1), sign_queue=('THE QUEUE', (0.24, 0.26, 0.40), 1))
LIST = dict(door_frame=door_frame, door_leaf=door_leaf, mat=mat, post=post, cord=cord, tassel=tassel, wing=wing, timber=timber, sandbag=sandbag, bucket=bucket, hat_cosy=hat_cosy, hat_horn=hat_horn,
            sign_out=lambda: board([('WAY OUT', 0.085, 0.235), ('TO THE WOODS', -0.175, 0.095)], (0.20, 0.36, 0.30), (0.92, 0.80, 0.52), 0.80, 0.33, 3), sign_early=lambda: board([('THE OPENING', 0.13, 0.13), ('IS IN A MOMENT', -0.10, 0.115)], WINE, GOLD, 0.80, 0.33, 5),
            sign_wet=lambda: board([('TOMORROW', 0.11, 0.15), ('STILL WET', -0.12, 0.12)], CREAM, (0.30, 0.10, 0.12), 0.62, 0.30, 7), sign_moons=lambda: board([('SPARE MOONS', 0.0, 0.16)], (0.13, 0.15, 0.28), (0.86, 0.72, 0.42), 0.70, 0.19, 9), stanchion=stanchion, velvet=velvet, stencil=stencil, **{k: (lambda t=t, c=c, i=i, w=w: arrow(t, c, seed=i * 3 + 1, way=w)) for i, (k, (t, c, w)) in enumerate(ARROWS.items())})


def hat_moon(h):
    """The spare moon: the same face as the large one, a hand high, with its nightcap on."""
    from faces import ready
    s, r = ready('moon', 0.017 * h); k = 0.165; S = [r['skin'], r['teeth'], r['tongue']]; m = np.array(s.at, F)
    for side in (1.0, -1.0): l = r['lid']; v = l['vertex'] * V(side, 1, 1); a = -0.10; c, d = math.cos(a), math.sin(a); R = np.array([[1, 0, 0], [0, c, d], [0, -d, c]], F); S.append(dict(l, vertex=(v @ R) + m * V(side, 1, 1), normal=(l['normal'] * V(side, 1, 1)) @ R, index=l['index'] if side > 0 else l['index'][:, ::-1]))
    for side in (1.0, -1.0):
        E = Doll((-0.3, -0.3, -0.3), (0.3, 0.3, 0.3), 0.022 * h, 0.1); R_ = float(s.R) * 0.965; g = lambda p: np.hypot(p[:, 0], p[:, 1]) / R_; E.add(lambda p: ball(p, (0, 0, 0), R_), 'satin', (0.9, 0.86, 0.8), 0.2, 0.0, 0.0, lambda p, n: np.where((g(p) < 0.24)[:, None], np.array((0.01, 0.01, 0.015), F), np.where((g(p) < 0.52)[:, None], np.array((0.24, 0.42, 0.44), F), np.array((0.88, 0.84, 0.76), F)))); q = E.cast('', 0.014 * h); S.append(dict(q, vertex=q['vertex'] + m * V(side, 1, 1)))
    return [dict(vertex=np.concatenate([q['vertex'] for q in S]) * k + V(0, 0.165, 0.0), normal=np.concatenate([q['normal'] for q in S]), color=np.concatenate([q['color'] for q in S]), uv=np.concatenate([q['uv'] for q in S]), uv2=np.concatenate([q['uv2'] * 0 for q in S]), index=np.vstack([q['index'] + o for q, o in zip(S, np.cumsum([0] + [len(q['vertex']) for q in S[:-1]]))]))]


if __name__ == '__main__':
    from out import raw
    from look import look
    a = sys.argv[sys.argv.index('--') + 1:]; see = '--look' in a; h = float(a[a.index('--h') + 1]) if '--h' in a else 1.0; names = [q for q in a if not q.startswith('--') and not q.replace('.', '').isdigit()] or list(LIST) + ['jar', 'hat_moon']
    for n in names:
        if n == 'jar': S = []; [S.append(dict((lambda D: D.cast(k, D.h * h))(f()), name=k)) for k, f in (('jar', jar), ('glass', jar_glass), ('sun', jar_sun))]
        elif n == 'hat_moon': S = hat_moon(h)
        else: D = LIST[n](); S = [D.cast(n, D.h * h)]
        if see: look(f"{os.environ['S']}/{n}.png", [(q['vertex'], q['index'], q['normal'], q['color'][:, :3]) for q in S if q.get('name') != 'glass'], [(0, 4, 1.62, 0), (-40, 8, 1.62, 0)], (460, 460), 20, 0.6, 0.0)
        else: raw(n, S)
