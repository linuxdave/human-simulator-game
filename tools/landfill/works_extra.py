"""What fills the yards: pipes nobody has laid yet, pumps, tanks with something in them, containers, two machines, manholes, the gas bag, reeds, weeds and puddles.
Blender -b --factory-startup -P tools/landfill/works_extra.py [-- name ...]"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import *


def ring(R, r, L, lip=0.0, sides=30, page='boards', tint=(0.95, 0.94, 0.9), k=0.5):
    """A length of concrete pipe about the y axis, open at both ends, with a collar at the top."""
    h = L / 2; q = [(r, -h), (R - 0.02, -h), (R, -h + 0.02), (R, h - 0.32), (R + lip, h - 0.26), (R + lip, h - 0.02), (R + lip - 0.02, h), (r + 0.03, h), (r, h - 0.03), (r, -h)]; return lathe(q, sides, P[page], tint, 1.0, k, sharp=30)


def pipe_stack():
    """Six pipes that were ordered twice. Origin: ground, middle; they lie along x."""
    m = Model('pipe_stack'); R, r, L = 0.60, 0.46, 2.9; d = 2 * R + 0.10
    for i, (z, y) in enumerate(((-d, R), (0, R), (d, R), (-d / 2, R + d * 0.84), (d / 2, R + d * 0.84), (0.03, R + d * 1.68))):
        o = (-0.18, 0.05, 0.22, 0.10, -0.12, 0.55)[i]; T = mat((o, y + 0.06, z), 0, 0, 90 if i % 2 else -90); m.add(ring(R, r, L, 0.08, tint=(0.97 - 0.05 * (i % 3), 0.95 - 0.05 * (i % 3), 0.9 - 0.05 * (i % 3))), T); m.solids.append(['pole', round(o, 3), round(y + 0.06, 3), round(z, 3), 1.0, 0.0, 0.0, L, R + 0.03])
    for x in (-0.9, 0.95): m.box((0.16, 0.12, 4.3), (x, 0.05, 0), 'planks', (0.9, 0.85, 0.75), soft=0.01, k=0.8, turn=True); [m.box((0.14, 0.30, 0.30), (x, 0.2, s * (d + 0.72)), 'planks', (0.85, 0.8, 0.7), roll=0, pitch=s * 45, soft=0.01, k=0.8) for s in (-1, 1)]
    return m


def sewer_pipe():
    """Big enough to walk through. Origin: the ground in its middle; it lies along x."""
    m = Model('sewer_pipe'); R, r, L = 1.62, 1.40, 3.1; g = ring(R, r, L, 0.12, 40, tint=(0.95, 0.94, 0.9), k=0.4).moved(mat((0, r + 0.02, 0), 0, 0, 90)); m.add(g); m.mesh(ring(R, r, L, 0.12, 20).moved(mat((0, r + 0.02, 0), 0, 0, 90)))
    # what has run along the bottom of it
    q = np.array([[(x, r + 0.02 - (r - 0.035 - 0.055 * (1 - v * v) + 0.075 * abs(v) ** 7) * math.cos(b), (r - 0.035) * math.sin(b)) for v in np.linspace(-1, 1, 11) for b in (math.radians(30 + 5 * math.sin(x * 2.6 + 1) + 3 * math.sin(x * 6.1)) * v,)] for x in np.linspace(-L / 2 + 0.03, L / 2 - 0.03, 16)]); g = sheet(q, P['sludge'], (0.9, 0.88, 0.75), k=0.5, gloss=0.7); m.add(g if g.n[:, 1].mean() > 0 else sheet(q[::-1], P['sludge'], (0.9, 0.88, 0.75), k=0.5, gloss=0.7)); return m


def chem_tanks():
    """Two tall tanks in a basin of concrete: one green, one yellow, and nobody remembers which is which. Origin: ground, middle; the ladder is on +z."""
    m = Model('chem_tanks'); a, b = 3.5, 2.1
    for s in (-1, 1): m.box((2 * a, 0.75, 0.22), (0, 0.35, s * b), 'boards', cut=1.2, soft=0.025, solid=True); m.box((0.22, 0.75, 2 * b - 0.2), (s * a, 0.35, 0), 'boards', cut=1.2, soft=0.025, solid=True); m.box((2 * a + 0.24, 0.05, 0.24), (0, 0.75, s * b), 'hazard', k=0.8, soft=0.01, cut=2.4)
    m.box((2 * a, 0.08, 2 * b), (0, 0.03, 0), 'floor', (0.7, 0.7, 0.66), cut=1.4, soft=0.0, solid=True)
    for x, c, liquid in ((-1.65, np.array(TEAL) * 1.25, (0.25, 0.75, 0.12)), (1.65, np.array(YELLOW) * 0.95, (0.80, 0.55, 0.05))):
        R = 1.22; m.lathe([(R - 0.1, 0.08), (R, 0.14), (R, 1.35), (R + 0.035, 1.37), (R + 0.035, 1.47), (R, 1.49), (R, 2.75), (R + 0.035, 2.77), (R + 0.035, 2.87), (R, 2.89), (R, 3.72), (R - 0.10, 3.92), (0.42, 4.20), (0.42, 4.30), (0, 4.30)], (x, 0, 0), 'paint', c, 36, k=0.6); m.drum((x, 2.08, 0), R, 4.0); m.drum((x, 4.15, 0), 0.6, 0.3)
        m.lathe([(0.34, 0), (0.34, 0.16), (0.28, 0.20), (0, 0.20)], (x, 4.28, 0), 'plate', DARK, 20); m.tube([(x, 4.4, 0), (x, 4.95, 0), (x + 0.25, 5.1, 0), (x + 0.45, 4.9, 0)], 0.06, 'plate', GREY, 10)
        # how much is left: a glass pipe, and a diamond nobody has read
        z = R + 0.09; m.tube([(x - 0.55, 0.5, z), (x - 0.55, 3.4, z)], 0.035, 'plain', (0.72, 0.80, 0.82), 8, gloss=0.2); m.tube([(x - 0.55, 0.52, z), (x - 0.55, 2.3 if x < 0 else 1.1, z)], 0.045, 'plain', liquid, 8, gloss=0.25); [m.box((0.14, 0.05, 0.12), (x - 0.55, y, z - 0.05), 'plate', GREY, soft=0.005) for y in (0.5, 1.95, 3.4)]
        m.box((0.52, 0.52, 0.02), (x + 0.12, 2.12, z - 0.01), 'plain', (0.92, 0.92, 0.90), roll=45, soft=0.004); m.box((0.46, 0.46, 0.02), (x + 0.12, 2.12, z + 0.002), 'plain', (0.90, 0.45, 0.04) if x < 0 else (0.80, 0.06, 0.05), roll=45, soft=0.003); m.lathe([(0, 0), (0.09, 0), (0.09, 0.012), (0, 0.012)], (x + 0.12, 2.16, z + 0.016), 'plain', BLACK, 14, pitch=90); m.box((0.05, 0.13, 0.012), (x + 0.12, 2.03, z + 0.018), 'plain', BLACK, soft=0.002)
        m.pipe([(x, 0.42, -R + 0.1), (x, 0.42, -2.7), (x, -0.3, -2.7)], 0.13, np.array(GREEN) if x < 0 else np.array(ORANGE), flange=1.0, sides=14)
    m.pipe([(-0.5, 3.3, 0), (0.5, 3.3, 0)], 0.10, GREY, sides=12, solid=False)
    # the ladder up between them, and the plank on top where somebody has had lunch
    for s in (-1, 1): m.tube([(s * 0.24, 0.05, 1.72), (s * 0.24, 4.9, 1.72)], 0.026, 'paint', YELLOW, 8)
    for y in np.arange(0.35, 4.7, 0.32): m.tube([(-0.24, y, 1.72), (0.24, y, 1.72)], 0.018, 'paint', YELLOW, 6)
    m.box((3.4, 0.06, 0.95), (0, 4.04, 0.62), 'grate', k=0.8, soft=0.005); m.wall((3.4, 0.1, 0.95), (0, 4.02, 0.62)); m.wall((0.5, 4.1, 0.08), (0, 2.02, 1.66)); m.railing([(-1.7, 4.07, 1.08), (-0.35, 4.07, 1.08)], 0.95, 1.3); m.railing([(0.35, 4.07, 1.08), (1.7, 4.07, 1.08)], 0.95, 1.3); return m


def pump_set():
    """Two pumps, side by side, humming. Origin: ground, middle; the pipes come up behind (-z)."""
    m = Model('pump_set'); m.box((3.3, 0.34, 1.7), (0, 0.15, 0.1), 'boards', cut=0.9, soft=0.03, solid=True); y = 0.78
    for x, c in ((-0.85, BLUE), (0.85, GREEN)):
        c = np.array(c) * 1.25; T = lambda z: (x, y, z)
        m.box((0.56, 0.10, 1.35), (x, 0.36, 0.22), 'worn', np.array(c) * 0.8, soft=0.01); [m.box((0.44, 0.30, 0.10), (x, 0.52, z), 'worn', np.array(c) * 0.8, soft=0.01) for z in (0.30, 0.72)]
        m.lathe([(0, 0), (0.20, 0), (0.30, 0.03), (0.30, 0.66), (0.26, 0.72), (0.26, 0.80), (0, 0.80)], T(0.22), 'paint', c, 24, pitch=90, k=0.8)
        for a in np.linspace(0, 360, 20, endpoint=False): m.box((0.035, 0.012, 0.58), (x + 0.315 * math.cos(math.radians(a)), y + 0.315 * math.sin(math.radians(a)), 0.55), 'paint', c, roll=a, soft=0.002)
        m.box((0.22, 0.16, 0.26), (x, y + 0.36, 0.55), 'paint', DARK, soft=0.02); m.tube([(x + 0.1, y + 0.42, 0.55), (x + 0.42, y + 0.40, 0.6), (x + 0.52, 0.36, 0.8)], 0.022, 'plain', BLACK, 6)
        m.lathe([(0.05, 0), (0.17, 0.02), (0.17, 0.24), (0.05, 0.26)], T(-0.03), 'hazard', (1, 1, 1), 18, pitch=90)
        m.lathe([(0, 0), (0.16, 0), (0.40, 0.05), (0.46, 0.14), (0.46, 0.22), (0.40, 0.31), (0.18, 0.35), (0, 0.35)], T(-0.38), 'paint', c * 0.92, 28, pitch=90, k=0.8)
        m.pipe([(x + 0.30, y, -0.22), (x + 0.30, 1.72, -0.22), (x + 0.30, 1.72, -1.1), (x + 0.30, -0.3, -1.1)], 0.13, c, flange=0.8, sides=16); m.pipe([(x, y, -0.36), (x, y, -0.75), (x, -0.3, -0.75)], 0.16, BROWN, flange=0.6, sides=16)
        m.lathe([(0.02, 0), (0.12, 0), (0.12, 0.03), (0.02, 0.05)], (x + 0.30, 1.48, -0.08), 'plain', (0.92, 0.92, 0.9), 18, pitch=90); m.box((0.012, 0.09, 0.008), (x + 0.32, 1.51, -0.026), 'plain', RED, roll=-38, soft=0.001)
        m.wall((0.75, 0.95, 1.55), (x, 0.80, 0.18)); m.solids.append(['pole', round(x + 0.3, 3), 0.9, -1.1, 0, 1, 0, 1.8, 0.16])
    return m


def cable_drum():
    """A big wooden reel with a thick black hose on it, standing on its rims. Origin: ground; it rolls along z."""
    m = Model('cable_drum'); R, w = 0.86, 0.86
    for s in (-1, 1): m.lathe([(0.07, 0), (R, 0), (R, 0.075), (0.07, 0.075), (0.07, 0)], (s * (w / 2 + 0.035) + 0.0375, R, 0), 'planks', (1.05, 0.95, 0.8), 32, roll=90, k=0.75); [m.lathe([(0.03, 0), (0.03, 0.02), (0, 0.025)], (s * (w / 2 + 0.075), R + 0.34 * math.cos(a), 0.34 * math.sin(a)), 'rust', sides=8, roll=-90 * s) for a in np.linspace(0, 6.283, 6, endpoint=False)]
    n = 9; q = [(0.05, -w / 2)]; [q.extend([(0.60 + 0.035 * math.sin(t), -w / 2 + w * (i + t / math.pi) / n) for t in np.linspace(0.15, math.pi - 0.15, 5)]) for i in range(n)]; q.append((0.05, w / 2)); m.lathe(q, (0, R, 0), 'plain', (0.055, 0.055, 0.06), 28, roll=90, gloss=0.75); m.tube([(w / 2 - 0.09, R + 0.60, 0.1), (w / 2 - 0.05, R + 0.30, 0.66), (w / 2 + 0.05, 0.25, 0.95), (w / 2 + 0.3, 0.05, 1.15), (w / 2 + 0.7, 0.045, 1.0)], 0.045, 'plain', (0.055, 0.055, 0.06), 10, gloss=0.75)
    m.solids.append(['pole', 0, R, 0, 1, 0, 0, w + 0.14, R]); [m.box((0.7, 0.10, 0.14), (0, 0.04, s * 0.42), 'planks', (0.9, 0.8, 0.7), pitch=s * 14, soft=0.008) for s in (-1, 1)]; return m


def manhole():
    """The rim of a manhole that is in a bad mood. Origin: ground."""
    m = Model('manhole'); m.lathe([(1.02, -0.2), (0.98, 0.18), (0.92, 0.24), (0.66, 0.24), (0.62, 0.20), (0.62, -0.05)], (0, 0, 0), 'boards', (0.95, 0.94, 0.9), 36, k=0.6); m.lathe([(0.75, 0.235), (0.75, 0.262), (0.60, 0.262), (0.60, 0.05)], (0, 0, 0), 'plate', DARK, 36); m.lathe([(0.63, 0.03), (0.0, 0.05)], (0, 0, 0), 'sludge', (0.95, 0.9, 0.72), 30); m.drum((0, 0.10, 0), 0.97, 0.28)
    r = np.random.default_rng(4)          # what has come out of it: thin at the neck, fat at the end, like anything that takes its time
    for i in range(11):
        a = 6.283 * i / 11 + r.normal(0, 0.16); l = r.uniform(1.02, 1.42); w = r.uniform(0.07, 0.15); u = np.linspace(0, 1, 15); q = np.zeros((15, 7, 3)); c, s = math.cos(a), math.sin(a)
        for j, t in enumerate(u):
            d = 0.60 + (l - 0.60) * t; y = 0.264 if d < 0.90 else 0.264 - (d - 0.90) * 1.1 if d < 0.97 else 0.187 - (d - 0.97) * 3.2 if d < 1.02 else max(0.027 - (d - 1.02) * 0.05, 0.006); half = w * (0.75 + 0.55 * t) * math.sqrt(max(1 - max(t - 0.80, 0) ** 2 / 0.04, 0.0)) * (1 - 0.25 * math.exp(-((t - 0.25) / 0.12) ** 2))
            for k, v in enumerate(np.linspace(-1, 1, 7)): h = 0.030 * math.sqrt(max(1 - v * v, 0)) * min(half / w * 1.3, 1); o = d + (h if 0.95 < d < 1.03 else 0); q[j, k] = (c * o - s * v * half, y + h, s * o + c * v * half)
        n = np.cross(q[2, 3] - q[1, 3], q[1, 4] - q[1, 3])[1]; m.add(sheet(q if n > 0 else q[:, ::-1], P['sludge'], (0.95, 0.9, 0.72), k=0.9, gloss=0.7))
    return m


def manhole_lid():
    """Its lid. Origin: the middle of its underside."""
    m = Model('manhole_lid'); m.lathe([(0, 0), (0.58, 0), (0.60, 0.02), (0.60, 0.055), (0.58, 0.07), (0.54, 0.07), (0.53, 0.055), (0, 0.055)], (0, 0, 0), 'plate', (0.42, 0.40, 0.38), 32, k=0.8)
    for r in (0.16, 0.30, 0.44):
        n = int(r * 34)
        for i in range(n): a = 6.283 * i / n; m.box((0.075, 0.016, 0.05), (r * math.cos(a), 0.060, r * math.sin(a)), 'plate', (0.50, 0.47, 0.44), yaw=-math.degrees(a), soft=0.004)
    for s in (-1, 1): m.box((0.05, 0.012, 0.13), (s * 0.46, 0.066, 0), 'plain', BLACK, soft=0.003)
    return m


def container(name, tint, door):
    """Six metres of steel box, one door open. Origin: ground, middle; the doors are at +x."""
    m = Model(name); L, H, W = 6.06, 2.62, 2.44; c = np.array(tint); f = 0.14
    def wall(a, b, y0, y1, out):          # sheet with real folds
        n = int(np.linalg.norm(np.array(b) - np.array(a)) / 0.27); d = (np.array(b, float) - np.array(a)) / n; o = np.array(out, float); u = []
        for i in range(n): u += [a + d * i + o * 0.0, a + d * (i + 0.30) + o * 0.0, a + d * (i + 0.45) - o * 0.04, a + d * (i + 0.85) - o * 0.04]
        u.append(np.array(b, float)); u = np.array(u); ys = (y0, (y0 + y1) / 2, y1); g = np.stack([np.stack([u[:, 0], np.full(len(u), y), u[:, 1]], 1) for y in ys], 0); along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(u, axis=0), axis=1))]); pic = np.stack([np.stack([along + abs(a[0]) + b[1], np.full(len(u), -y)], 1) for y in ys], 0) * 0.38; s = 1 if np.cross(g[1, 0] - g[0, 0], g[0, 1] - g[0, 0]) @ np.array([o[0], 0, o[1]]) > 0 else -1; m.add(sheet(g[::s], P['worn'], c, uv=pic[::s])); m.add(sheet(g[::-s] - np.array([o[0], 0, o[1]]) * 0.03, P['worn'], c * 0.55, uv=pic[::-s]))
    a, w = L / 2, W / 2
    wall((-a + f, w - 0.02), (a - f, w - 0.02), 0.2, H - 0.1, (0, 1)); wall((-a + f, -w + 0.02), (a - f, -w + 0.02), 0.2, H - 0.1, (0, -1)); wall((-a + 0.02, -w + f), (-a + 0.02, w - f), 0.2, H - 0.1, (-1, 0))
    m.box((L - 0.1, 0.05, W - 0.1), (0, H - 0.05, 0), 'container', c, cut=1.5, soft=0.004, k=0.4); m.box((L - 0.1, 0.10, W - 0.1), (0, 0.14, 0), 'planks', (0.75, 0.7, 0.62), cut=1.5, soft=0.004, k=0.5)
    for x in (-a + f / 2, a - f / 2):
        for z in (-w + f / 2, w - f / 2): m.box((f, H, f), (x, H / 2, z), 'worn', c * 0.92, soft=0.012); [m.box((f * 1.25, 0.14, f * 1.25), (x, y, z), 'worn', c * 0.8, soft=0.01) for y in (0.07, H - 0.07)]
        for y in (0.10, H - 0.08): m.box((f * 0.9, 0.16, W - 0.2), (x, y, 0), 'worn', c * 0.92, soft=0.01)
    for z in (-w + f / 2, w - f / 2):
        for y in (0.10, H - 0.07): m.box((L - 0.2, 0.15, f * 0.8), (0, y, z), 'worn', c * 0.92, soft=0.01)
    for s, turn in ((-1, 0), (1, door)):          # the doors: one shut, one not
        old = m.M; m.M = old @ mat((a - 0.02, 0, s * (w - 0.10)), -s * turn); b = W / 2 - 0.13; mid = -s * b / 2; m.box((0.06, H - 0.36, b), (0.02, H / 2 + 0.02, mid), 'container', c * 1.02, cut=1.2, soft=0.006, k=0.45, solid=True)
        for z in (0.30, 0.78):
            m.tube([(0.085, 0.24, -s * z * b), (0.085, H - 0.2, -s * z * b)], 0.022, 'plate', GREY, 8); m.box((0.05, 0.05, 0.36), (0.12, 1.12 + 0.12 * (z > 0.5), -s * (z * b - 0.12)), 'plate', GREY, soft=0.006); [m.box((0.06, 0.07, 0.10), (0.075, y, -s * z * b), 'plate', DARK, soft=0.005) for y in (0.36, 1.0, 1.7, H - 0.32)]
        m.M = old
    t = 0.07; m.wall((L, 0.2, W), (0, 0.10, 0)); m.wall((L, 0.1, W), (0, H - 0.05, 0)); [m.wall((L, H, t), (0, H / 2, s * (w - 0.05))) for s in (-1, 1)]; m.wall((t, H, W), (-a + 0.05, H / 2, 0)); return m


def container_a(): return container('container_a', (0.16, 0.34, 0.46), 118)
def container_b(): return container('container_b', (0.58, 0.20, 0.10), 96)


def gas_bag():
    """All the gas of the works, in a green bag. One can jump on it. Origin: ground, middle."""
    m = Model('gas_bag'); R, H = 6.2, 4.7; c = np.array((0.40, 0.52, 0.16)); n = 16; a = np.linspace(0, math.pi / 2, 15); prof = [(R * math.cos(x) ** 0.82 if x < math.pi / 2 - 1e-6 else 0.0, 0.42 + H * math.sin(x) ** 1.05) for x in a]
    g = lathe(prof, n * 6, P['plain'], c, 0.62, 0.35, sharp=70); th = np.arctan2(g.p[:, 2], g.p[:, 0]); puff = np.abs(np.sin(th * n / 2)) ** 0.7; r = np.hypot(g.p[:, 0], g.p[:, 2]); k = 1 + 0.045 * puff * np.clip(r / 2.2, 0, 1); g.p[:, 0] *= k; g.p[:, 2] *= k; g.p[:, 1] += 0.10 * puff * np.clip(r / 3, 0, 1) * np.clip((g.p[:, 1] - 0.5) / 2, 0, 1); q = g.p.reshape(-1, 3); e1 = q[g.t[:, 1]] - q[g.t[:, 0]]; e2 = q[g.t[:, 2]] - q[g.t[:, 0]]; f = np.cross(e1, e2); key = np.unique(np.round(q * 500).astype(int), axis=0, return_inverse=True)[1].ravel(); s = np.zeros((key.max() + 1, 3)); [np.add.at(s, key[g.t[:, j]], f) for j in range(3)]; nn = s[key]; g.n = nn / np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
    band = (np.arange(len(g.p)) * 0 + np.floor((th + math.pi) / (2 * math.pi / n) - 1e-6)).astype(int) % 2; g.c = g.c * np.where(band[:, None] == 0, 1.0, 0.86); m.add(g)
    for i in range(n): b = 2 * math.pi * i / n; m.tube([(math.cos(b) * (x + 0.012), y + 0.012, math.sin(b) * (x + 0.012)) for x, y in prof[:-1]], 0.035, 'plain', c * 0.55, 6, gloss=0.8)
    m.lathe([(R + 0.55, -0.1), (R + 0.55, 0.38), (R + 0.48, 0.45), (R - 0.05, 0.45), (R - 0.1, 0.40)], (0, 0, 0), 'boards', (0.95, 0.94, 0.9), 64, k=0.5); m.lathe([(R + 0.12, 0.44), (R + 0.18, 0.47), (R + 0.18, 0.53), (R - 0.02, 0.56)], (0, 0, 0), 'plate', GREY, 64)
    for i in range(32): b = 2 * math.pi * (i + 0.5) / 32; m.lathe([(0.05, 0), (0.05, 0.05), (0, 0.055)], (math.cos(b) * (R + 0.12), 0.53, math.sin(b) * (R + 0.12)), 'rust', sides=6)
    # somebody has mended it, twice
    for b, x, w, tint in ((0.7, 7, 0.95, (0.88, 0.70, 0.52)), (2.9, 5, 0.7, (0.55, 0.60, 0.66)), (4.6, 9, 0.8, (0.88, 0.70, 0.52))):
        for turn in (-1, 1):
            u, v = np.linspace(-1, 1, 7), np.linspace(-1, 1, 3); Q = np.zeros((7, 3, 3))
            for i in range(7):
                for j in range(3):
                    s = u[i] * w; t = v[j] * w * 0.22; bb = b + (s * 0.7 + turn * t * 0.7) / prof[x][0]; h = x + (turn * s * 0.7 - t * 0.7) / 0.52; h0 = int(np.clip(math.floor(h), 0, 13)); fr = h - h0; rr = prof[h0][0] * (1 - fr) + prof[h0 + 1][0] * fr; yy = prof[h0][1] * (1 - fr) + prof[h0 + 1][1] * fr; pf = abs(math.sin(bb * n / 2)) ** 0.7; kk = 1 + 0.045 * pf * min(rr / 2.2, 1); Q[i, j] = (math.cos(bb) * (rr * kk + 0.03), yy + 0.10 * pf * min(rr / 3, 1) * min(max((yy - 0.5) / 2, 0), 1) + 0.03, math.sin(bb) * (rr * kk + 0.03))
            nn = np.cross(Q[1, 1] - Q[0, 1], Q[0, 2] - Q[0, 1]); m.add(sheet(Q if nn @ np.array([Q[3, 1][0], 1.0, Q[3, 1][2]]) > 0 else Q[::-1], P['plain'], tint, k=0.8, gloss=0.9))
    m.pipe([(R + 0.3, 0.35, 0), (R + 1.6, 0.35, 0), (R + 1.6, -0.5, 0)], 0.26, YELLOW, flange=1.0); low = lathe(prof, 32, 0); m.mesh(low); m.drum((0, 0.16, 0), R + 0.55, 0.58); return m


def forklift():
    """The hall's own, with nobody on it. Origin: ground, middle; the forks point to +z."""
    m = Model('forklift'); c = np.array((0.95, 0.55, 0.04)); wheel = lambda x, z, r: (m.lathe([(0, -0.10), (r * 0.62, -0.10), (r * 0.66, -0.13), (r * 0.96, -0.13), (r, -0.09), (r, 0.09), (r * 0.96, 0.13), (r * 0.66, 0.13), (r * 0.62, 0.10), (0, 0.10)], (x, r, z), 'plain', (0.06, 0.06, 0.065), 26, roll=90), m.lathe([(0, -0.115), (r * 0.6, -0.115), (r * 0.6, 0.115), (0, 0.115)], (x, r, z), 'worn', (0.8, 0.8, 0.78), 18, roll=90))
    for x in (-0.52, 0.52): wheel(x, 0.62, 0.36); wheel(x * 0.94, -0.72, 0.29)
    m.box((0.92, 0.44, 1.70), (0, 0.50, -0.02), 'worn', c, soft=0.05); m.box((1.10, 0.72, 0.52), (0, 0.72, -1.02), 'worn', DARK, soft=0.16, k=0.7); m.box((1.04, 0.42, 0.80), (0, 0.90, -0.58), 'worn', c, soft=0.10); m.box((0.96, 0.30, 0.34), (0, 0.80, 0.66), 'worn', c, soft=0.06, pitch=-18)
    m.box((0.56, 0.14, 0.52), (0, 1.17, -0.40), 'plain', BLACK, soft=0.05); m.box((0.54, 0.52, 0.13), (0, 1.46, -0.68), 'plain', BLACK, soft=0.05, pitch=-10); m.tube([(0, 0.92, 0.52), (0, 1.32, 0.30)], 0.028, 'plate', DARK, 8); q = np.linspace(0, 2 * math.pi, 19); m.tube([(0.17 * math.cos(t), 1.34 + 0.17 * math.sin(t) * 0.55, 0.28 + 0.17 * math.sin(t) * -0.83 * -1) for t in q], 0.017, 'plain', BLACK, 6, caps=False)
    for x in (-0.48, 0.48): m.tube([(x, 0.98, 0.72), (x, 2.12, 0.42), (x, 2.16, 0.30), (x, 2.16, -0.78), (x, 2.08, -0.88), (x, 1.08, -0.92)], 0.032, 'worn', np.array(DARK), 8)
    for z in np.linspace(-0.72, 0.30, 6): m.tube([(-0.48, 2.17, z), (0.48, 2.17, z)], 0.022, 'worn', DARK, 6)
    for x in (-0.33, 0.33):
        m.beam((x, 0.12, 0.98), (x, 2.32, 0.98), 0.10, 0.13, 'worn', DARK, 0.014, roll=90); m.box((0.13, 0.05, 1.12), (x * 0.82, 0.16, 1.68), 'plate', (0.45, 0.45, 0.46), soft=0.012); m.box((0.13, 0.62, 0.05), (x * 0.82, 0.44, 1.12), 'plate', (0.45, 0.45, 0.46), soft=0.01)
    for y in (0.34, 0.66, 1.25, 2.28): m.box((0.80, 0.09, 0.07), (0, y, 1.06), 'worn', DARK, soft=0.01)
    for x in (-0.40, 0.40): m.lathe([(0, 0), (0.07, 0), (0.08, 0.05), (0, 0.075)], (x, 2.05, 0.50), 'plain', (0.95, 0.93, 0.8), 14, pitch=75)
    m.lathe([(0.055, 0), (0.055, 0.10), (0.03, 0.13), (0, 0.13)], (0.3, 2.19, -0.6), 'plain', (0.95, 0.42, 0.02), 12, gloss=0.3); m.box((1.08, 0.05, 0.012), (0, 0.95, -1.285), 'hazard', k=1.2, soft=0.002); m.wall((1.12, 1.15, 2.25), (0, 0.62, -0.12)); m.wall((1.0, 0.08, 1.2), (0, 2.16, -0.25)); m.wall((0.8, 2.3, 0.2), (0, 1.2, 1.02)); m.wall((0.75, 0.08, 1.12), (0, 0.16, 1.68)); return m


def loader():
    """It pushes things on to bigger things. Origin: ground, middle; the bucket is at +z."""
    m = Model('loader'); c = np.array((0.93, 0.60, 0.03)); black = (0.06, 0.06, 0.065)
    for x in (-1.12, 1.12):
        for z in (-1.55, 1.35):
            r = 0.82; m.lathe([(0, -0.24), (r * 0.52, -0.24), (r * 0.58, -0.30), (r * 0.94, -0.30), (r, -0.22), (r, 0.22), (r * 0.94, 0.30), (r * 0.58, 0.30), (r * 0.52, 0.24), (0, 0.24)], (x, r, z), 'plain', black, 30, roll=90); m.lathe([(0, -0.26), (0.10, -0.29), (0.16, -0.26), (0.40, -0.22), (0.43, -0.26), (0.43, 0.26), (0.40, 0.22), (0.16, 0.26), (0.10, 0.29), (0, 0.26)], (x, r, z), 'worn', c * 0.95, 22, roll=90); m.solids.append(['pole', x, r, z, 1, 0, 0, 0.58, r])
            for i in range(20):
                a = 6.283 * i / 20
                for s in (-1, 1): m.box((0.26, 0.055, 0.115), (x + s * 0.14, r + (r + 0.008) * math.sin(a + 0.08 * s), z + (r + 0.008) * math.cos(a + 0.08 * s)), 'plain', black, pitch=-math.degrees(a + 0.08 * s) + 90, yaw=0, soft=0.012)
    m.box((1.30, 0.50, 5.0), (0, 1.02, -0.45), 'worn', DARK, soft=0.05); m.box((1.72, 1.15, 2.15), (0, 1.72, -2.05), 'worn', c, soft=0.12, cut=1.0); m.box((1.66, 0.85, 0.30), (0, 1.62, -3.18), 'worn', DARK, soft=0.10); [m.box((1.2, 0.05, 0.06), (0, 1.38 + 0.13 * i, -3.33), 'plate', BLACK, soft=0.008) for i in range(5)]
    m.tube([(0.55, 2.25, -1.55), (0.55, 2.95, -1.55), (0.55, 3.05, -1.68)], 0.065, 'rust', sides=12); [m.box((0.02, 0.5, 0.9), (s * 0.87, 1.75, -2.1), 'plate', BLACK, soft=0.004) for s in (-1, 1)]
    # the cab: posts, glass, a roof with lamps
    a, z0, z1, y0, y1 = 0.72, -0.86, 0.62, 1.35, 3.15
    m.box((2 * a + 0.12, 0.62, z1 - z0 + 0.12), (0, y0 + 0.24, (z0 + z1) / 2), 'worn', c, soft=0.05); m.box((2 * a, y1 - y0 - 0.55, z1 - z0), (0, (y1 + y0 + 0.62) / 2, (z0 + z1) / 2), 'plain', (0.035, 0.05, 0.055), soft=0.05, gloss=0.12)
    for x in (-a, a):
        for z in (z0, z1): m.box((0.09, y1 - y0, 0.09), (x, (y0 + y1) / 2, z), 'worn', c * 0.9, soft=0.015)
    m.box((2 * a + 0.36, 0.14, z1 - z0 + 0.42), (0, y1 + 0.05, (z0 + z1) / 2 + 0.05), 'worn', c, soft=0.05); [m.box((0.24, 0.15, 0.10), (x, y1 + 0.02, z1 + 0.30), 'plain', (0.95, 0.93, 0.82), soft=0.02, gloss=0.3) for x in (-0.55, 0.55)]; m.lathe([(0.07, 0), (0.07, 0.13), (0.035, 0.17), (0, 0.17)], (0.4, y1 + 0.12, -0.5), 'plain', (0.95, 0.42, 0.02), 12, gloss=0.3)
    for i in range(3): m.box((0.42, 0.04, 0.26), (-a - 0.34, 0.62 + i * 0.36, -0.15), 'chequer', soft=0.006)
    m.railing([(-a - 0.52, 1.28, -0.5), (-a - 0.52, 1.28, 0.22)], 0.8, 0.8, solid=False)
    # two arms and what they carry
    for s in (-1, 1): m.beam((s * 0.52, 1.95, 0.85), (s * 0.52, 1.32, 2.35), 0.34, 0.15, 'worn', c, 0.03); m.beam((s * 0.52, 1.32, 2.35), (s * 0.52, 0.52, 3.05), 0.30, 0.15, 'worn', c, 0.03); m.tube([(s * 0.30, 1.05, 0.95), (s * 0.40, 1.18, 1.65)], 0.075, 'worn', DARK, 10); m.tube([(s * 0.40, 1.18, 1.65), (s * 0.50, 1.38, 2.2)], 0.045, 'plate', (0.8, 0.8, 0.82), 10, gloss=0.4)
    q = np.array([(0.10, 1.15), (0.02, 0.62), (0.10, 0.22), (0.36, 0.08), (1.12, 0.06)]); w = 1.42; P0 = np.array([[(x, y, 2.98 + z) for z, y in q] for x in np.linspace(-w, w, 7)]); m.add(sheet(P0[::-1], P['worn'], c * 0.85, k=0.5, both=True, thick=0.04)); [m.add(sheet(np.array([[(s * w, 1.15, 3.08), (s * w, 0.62, 3.0), (s * w, 0.22, 3.08), (s * w, 0.08, 3.34)], [(s * w, 1.12, 3.2), (s * w, 0.75, 3.6), (s * w, 0.40, 3.95), (s * w, 0.07, 4.08)]])[::s], P['worn'], c * 0.85, k=0.5, both=True, thick=0.04)) for s in (-1, 1)]
    for x in np.linspace(-w + 0.12, w - 0.12, 7): m.box((0.12, 0.06, 0.28), (x, 0.055, 4.2), 'plate', (0.55, 0.55, 0.56), soft=0.015, pitch=3)
    m.wall((1.75, 1.7, 2.6), (0, 1.55, -2.0)); m.wall((1.6, 2.4, 1.7), (0, 2.05, -0.12)); m.wall((1.3, 0.55, 5.0), (0, 1.02, -0.45)); m.wall((1.2, 0.5, 2.0), (0, 1.55, 1.75), 0, 28); m.wall((2 * w, 1.05, 0.2), (0, 0.62, 3.05)); m.wall((2 * w, 0.12, 1.1), (0, 0.08, 3.6)); return m


def stink_pipe():
    """Fifteen metres high, so that nobody notices. Everybody notices. Origin: ground."""
    m = Model('stink_pipe'); m.box((2.2, 0.7, 2.2), (0, 0.3, 0), 'boards', cut=0.8, soft=0.05, solid=True); H = 15.0; n = 7; r = lambda y: 0.62 - 0.16 * y / H; w = np.array((0.90, 0.88, 0.84)); d = np.array((0.66, 0.11, 0.06))
    for i in range(n): a, b = 0.6 + (H - 0.6) * i / n, 0.6 + (H - 0.6) * (i + 1) / n; m.lathe([(r(a), a), (r(b), b)], (0, 0, 0), 'paint', d if i % 2 else w, 30, k=0.4); m.lathe([(r(b), b - 0.06), (r(b) + 0.05, b - 0.05), (r(b) + 0.05, b + 0.03), (r(b), b + 0.04)], (0, 0, 0), 'plate', GREY, 30)
    m.lathe([(r(H), H - 0.1), (r(H) + 0.16, H + 0.25), (r(H) + 0.16, H + 0.36), (r(H) + 0.05, H + 0.36), (r(H) - 0.06, H), (0.0, H - 0.3)], (0, 0, 0), 'rust', (0.8, 0.75, 0.7), 30); m.drum((0, H / 2, 0), 0.6, H); q = [(0.62, 0.5), (0.95, 0.5)]; m.lathe([(0.60, 0.62), (0.78, 0.62), (0.78, 0.78), (0.60, 0.85)], (0, 0, 0), 'plate', GREY, 30)
    for a in np.linspace(0, 6.283, 12, endpoint=False): m.lathe([(0.03, 0), (0.03, 0.05), (0, 0.06)], (0.70 * math.cos(a), 0.79, 0.70 * math.sin(a)), 'rust', sides=6)
    for s in (-1, 1): m.tube([(s * 0.22, 0.7, r(0.7) + 0.20), (s * 0.22, H - 0.8, r(H) + 0.20)], 0.022, 'paint', YELLOW, 6)
    for y in np.arange(1.0, H - 0.9, 0.34): m.tube([(-0.22, y, r(y) + 0.20), (0.22, y, r(y) + 0.20)], 0.015, 'paint', YELLOW, 5)
    for y in np.arange(2.6, H - 1.0, 1.1): t = np.linspace(-0.35, math.pi + 0.35, 9); m.tube([(0.36 * math.cos(a), y, r(y) + 0.24 + 0.36 * math.sin(a)) for a in t], 0.016, 'paint', YELLOW, 5)
    m.pipe([(0, 1.6, 0), (0, 1.6, -1.9), (0, -0.4, -1.9)], 0.36, BROWN, flange=1.0); return m


def pipe_gantry():
    """A bridge for pipes, across the road. Origin: the road; it goes along x. Eight metres wide between the legs' feet, five and a half clear."""
    m = Model('pipe_gantry'); a, y = 7.4, 6.0; g = np.array(OLIVE) * 1.1
    for x in (-a, a):
        for z in (-0.8, 0.8): m.beam((x, 0, z), (x, y + 1.0, z), 0.24, 0.22, 'worn', g, 0.025, True); m.box((0.6, 0.22, 0.6), (x, 0.08, z), 'boards', soft=0.03)
        for y0 in (0.6, 2.4, 4.2): m.tube([(x, y0, -0.8), (x, y0 + 1.7, 0.8)], 0.035, 'worn', g, 7); m.tube([(x, y0, 0.8), (x, y0 + 1.7, -0.8)], 0.035, 'worn', g, 7)
    for z in (-0.8, 0.8):
        for h in (y - 0.25, y + 1.0): m.beam((-a - 0.4, h, z), (a + 0.4, h, z), 0.20, 0.16, 'worn', g, 0.02)
        for i in range(8): x0 = -a + i * 2 * a / 8; m.tube([(x0, y - 0.2, z), (x0 + a / 4, y + 0.95, z)] if i % 2 else [(x0, y + 0.95, z), (x0 + a / 4, y - 0.2, z)], 0.035, 'worn', g, 7)
    for x in np.linspace(-a, a, 7): m.beam((x, y - 0.25, -0.8), (x, y - 0.25, 0.8), 0.14, 0.12, 'worn', g, 0.016)
    m.wall((2 * a + 0.8, 1.45, 1.75), (0, y + 0.38, 0))
    m.pipe([(-a - 1.7, -0.4, -0.32), (-a - 1.7, y + 0.28, -0.32), (a + 1.7, y + 0.28, -0.32), (a + 1.7, -0.4, -0.32)], 0.36, np.array(GREEN) * 1.1, flange=3.2); m.pipe([(-a - 1.1, -0.4, 0.46), (-a - 1.1, y + 0.14, 0.46), (a + 1.1, y + 0.14, 0.46), (a + 1.1, -0.4, 0.46)], 0.23, np.array(BROWN) * 1.2, flange=2.6)
    # it leaks, of course
    r = np.random.default_rng(6)
    for x in (-3.1, 2.2, 2.7): l = r.uniform(0.5, 0.9); m.tube([(x, y - 0.06, -0.32), (x + 0.01, y - 0.06 - l * 0.6, -0.32), (x, y - 0.06 - l, -0.32)], [0.055, 0.025, 0.045], 'sludge', (0.55, 0.85, 0.3), 8, gloss=0.8)
    m.box((3.4, 0.5, 0.04), (0, y + 0.40, 0.90), 'hazard', k=0.7, soft=0.004); return m


def reeds():
    """They grow round the pond, and look the way they look. Origin: ground."""
    m = Model('reeds'); r = np.random.default_rng(12)
    for i in range(20):
        a = r.random() * 6.283; d = r.uniform(0.02, 0.36); x, z = d * math.cos(a), d * math.sin(a); h = r.uniform(0.9, 1.75); b = r.uniform(0.15, 0.55); w = r.uniform(0.016, 0.028); u = np.linspace(0, 1, 6); c, s = math.cos(a + r.normal(0, 0.6)), math.sin(a + r.normal(0, 0.6)); mid = np.stack([x + c * b * u ** 2, h * u * (1 - 0.10 * u), z + s * b * u ** 2], 1); side = np.array([-s, 0, c]); q = np.stack([mid - side * (w * (1 - u) ** 0.6 + 0.001)[:, None], mid + side * (w * (1 - u) ** 0.6 + 0.001)[:, None]], 1); m.add(sheet(q, P['plain'], np.array((0.20, 0.33, 0.07)) * r.uniform(0.75, 1.25), both=True, gloss=0.9))
    for i in range(6):
        a = r.random() * 6.283; d = r.uniform(0, 0.25); x, z = d * math.cos(a), d * math.sin(a); h = r.uniform(1.25, 1.95); tx, tz = r.normal(0, 0.09, 2); m.tube([(x, 0, z), (x + tx, h, z + tz)], 0.008, 'plain', (0.26, 0.34, 0.10), 5); t = lambda v: (x + tx * v / h, v, z + tz * v / h); m.tube([t(h - 0.02), t(h + 0.02), t(h + 0.18), t(h + 0.22)], [0.012, 0.034, 0.034, 0.012], 'plain', (0.20, 0.095, 0.035), 9, gloss=1.1); m.tube([t(h + 0.2), t(h + 0.34)], 0.005, 'plain', (0.45, 0.38, 0.2), 4)
    return m


def weed_a():
    """A dock, gone to seed. Origin: ground."""
    m = Model('weed_a'); r = np.random.default_rng(5)
    for i in range(13):
        a = i * 2.4 + r.normal(0, 0.2); l = r.uniform(0.26, 0.46); w = l * r.uniform(0.15, 0.21); lift = r.uniform(0.25, 1.0); u = np.linspace(0, 1, 6); c, s = math.cos(a), math.sin(a); mid = np.stack([c * l * u, l * lift * np.sin(u * 1.9) * 0.62 + 0.01, s * l * u], 1); side = np.array([-s, 0, c]); W = w * np.sin(np.clip(u, 0.06, 1) ** 0.7 * math.pi * 0.97) ** 0.8 + 0.003; q = np.stack([mid - side * W[:, None], mid + [0, -0.012, 0], mid + side * W[:, None]], 1); m.add(sheet(q, P['plain'], np.array((0.17, 0.27, 0.06)) * r.uniform(0.75, 1.3), both=True, gloss=0.95))
    for i in range(3):
        x, z = r.normal(0, 0.05, 2); h = r.uniform(0.45, 0.80); tx, tz = r.normal(0, 0.10, 2); m.tube([(x, 0, z), (x + tx, h, z + tz)], 0.006, 'plain', (0.30, 0.22, 0.10), 4)
        for j in range(9): v = h * (0.52 + 0.052 * j); b = r.random() * 6.283; m.add(ball(0.018, P['plain'], (0.38, 0.17, 0.07), rings=3, sides=5, at=(x + tx * v / h + 0.018 * math.cos(b), v, z + tz * v / h + 0.018 * math.sin(b))))
    return m


def weed_b():
    """Dry grass and three dandelions. Origin: ground."""
    m = Model('weed_b'); r = np.random.default_rng(9)
    for i in range(26):
        a = r.random() * 6.283; d = r.uniform(0, 0.10); x, z = d * math.cos(a), d * math.sin(a); h = r.uniform(0.18, 0.52); b = r.uniform(0.05, 0.26); w = 0.007; u = np.linspace(0, 1, 4); c, s = math.cos(a), math.sin(a); mid = np.stack([x + c * b * u ** 1.8, h * u * (1 - 0.12 * u), z + s * b * u ** 1.8], 1); side = np.array([-s, 0, c]); q = np.stack([mid - side * (w * (1 - u) + 0.001)[:, None], mid + side * (w * (1 - u) + 0.001)[:, None]], 1); t = r.random(); m.add(sheet(q, P['plain'], (0.24 + 0.24 * t, 0.30 + 0.08 * t, 0.07 + 0.06 * t), both=True, gloss=0.95))
    for i in range(3): x, z = r.normal(0, 0.10, 2); h = r.uniform(0.16, 0.30); m.tube([(x, 0, z), (x, h, z)], 0.004, 'plain', (0.35, 0.45, 0.15), 4); m.add(ball(0.030, P['plain'], (0.95, 0.68, 0.03) if i else (0.9, 0.9, 0.88), rings=4, sides=8, at=(x, h, z), squash=0.6 if i else 1.0))
    return m


def puddle(name, seed, tint, page='plain', gloss=0.10):
    """Flat, wet, and it has a skin. Origin: ground."""
    m = Model(name); r = np.random.default_rng(seed); n = 40; a = np.linspace(0, 2 * math.pi, n + 1); ph = r.random(5) * 6.283; R = 1.0 + 0.24 * np.sin(2 * a + ph[0]) + 0.15 * np.sin(3 * a + ph[1]) + 0.08 * np.sin(5 * a + ph[2]) + 0.04 * np.sin(9 * a + ph[3]); q = np.array([[(math.cos(a[j]) * R[j] * f, y, math.sin(a[j]) * R[j] * f) for j in range(n + 1)] for f, y in ((0.0, 0.014), (0.55, 0.014), (0.90, 0.013), (0.98, 0.009), (1.0, -0.03))]); q = q if np.cross(q[2, 0] - q[1, 0], q[1, 1] - q[1, 0])[1] > 0 else q[:, ::-1]; g = sheet(q, P[page], tint, gloss, uv=q[:, :, [0, 2]] * 0.7); out = q * [1, 0, 1]; out /= np.maximum(np.linalg.norm(out, axis=2, keepdims=True), 1e-9); lean = np.array([0, 0, 0.10, 0.35, 0.8])[:, None, None]; nn = out * lean + [0, 1.0, 0]; g.n = (nn / np.linalg.norm(nn, axis=2, keepdims=True)).reshape(-1, 3); g.t = g.t[np.linalg.norm(np.cross(g.p[g.t[:, 1]] - g.p[g.t[:, 0]], g.p[g.t[:, 2]] - g.p[g.t[:, 0]]), axis=1) > 1e-9]; m.add(g); return m


def puddle_a(): return puddle('puddle_a', 3, (0.075, 0.062, 0.045))
def puddle_b(): return puddle('puddle_b', 8, (1.0, 1.0, 0.95), 'sludge', 0.7)
def puddle_c(): return puddle('puddle_c', 14, (0.16, 0.24, 0.035), 'plain', 0.16)


def duckboard():
    """A pallet's cousin: a way across the mud. Origin: ground; it goes along z."""
    m = Model('duckboard'); r = np.random.default_rng(2)
    for x in (-0.42, 0.42): m.box((0.10, 0.08, 3.0), (x, 0.03, 0), 'planks', (0.7, 0.62, 0.5), soft=0.006, k=0.7)
    for i, z in enumerate(np.linspace(-1.42, 1.42, 13)):
        if i != 8: m.box((1.14 + r.normal(0, 0.03), 0.032, 0.17), (r.normal(0, 0.02), 0.088, z), 'planks', np.array((1.0, 0.92, 0.78)) * r.uniform(0.75, 1.1), yaw=r.normal(0, 1.6), soft=0.005, k=0.7, turn=True)
    m.wall((1.1, 0.10, 3.0), (0, 0.05, 0)); return m


FINE = {'reeds': (0.5, 0.22), 'weed_a': (0.5, 0.2), 'weed_b': (0.5, 0.2), 'puddle_a': (0.6, 0.3), 'puddle_b': (0.6, 0.3), 'puddle_c': (0.6, 0.3)}
if __name__ == '__main__':
    names = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['pipe_stack', 'sewer_pipe', 'chem_tanks', 'pump_set', 'cable_drum', 'manhole', 'manhole_lid', 'container_a', 'container_b', 'gas_bag', 'forklift', 'loader', 'stink_pipe', 'pipe_gantry', 'duckboard', *FINE]
    for n in names:
        m = globals()[n]()
        if n in FINE: m.out(floor=-0.02, reach=0.5, rays=14, share=FINE[n], errors=(0.02, 0.06))
        else: m.out()
