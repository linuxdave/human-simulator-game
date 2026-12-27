"""What somebody at the dump has made of it: a museum, a very old circle of fridges, a castle one can jump on, and a cinema. Names with pile_ wear the pictures of the rubbish, the others those of the works.
Blender -b --factory-startup -P tools/landfill/works_fun.py [-- name ...]"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import *
from pieces import piece, size
from works_plant import poop

WHO = ['mouse', 'rabbit', 'cow', 'wombat', 'elephant', 'unicorn', 'dragon']
RING, STEP = 5.3, 33.0
def stand(i): a = math.radians((i - 3) * STEP); return math.sin(a) * RING, -math.cos(a) * RING, -(i - 3) * STEP          # where the plinth is, and which way it looks


def bolls(m, at, spots, r, page, tint, rings=8, sides=14, squash=1.0):
    for x, y, z in spots: m.add(ball(r, P[page], tint, 0.9, 1.5, rings, sides, squash=squash), mat((at[0] + x, at[1] + y, at[2] + z), x * 900, z * 700))


def heap_of(n, r, wide, rng):
    """Balls that lie on each other: each goes where it comes down lowest."""
    out = []
    for i in range(n):
        best = None
        for _ in range(26):
            a, d = rng.random() * math.tau, wide * math.sqrt(rng.random()); x, z = math.cos(a) * d, math.sin(a) * d; y = r
            for p in out:
                q = (x - p[0]) ** 2 + (z - p[2]) ** 2
                if q < 4 * r * r: y = max(y, p[1] + math.sqrt(4 * r * r - q))
            y += 0.10 * d          # rather in the middle than at the edge
            if best is None or y < best[3]: best = (x, y - 0.10 * d, z, y)
        out.append(best[:3])
    return out


def museum():
    """Seven plinths in a half circle on a floor of their own. Origin: ground, in the middle; visitors come from +z."""
    m = Model('museum'); rng = np.random.default_rng(3); CLAY = (0.62, 0.50, 0.36)
    m.lathe([(7.2, -0.5), (7.2, 0.07), (7.15, 0.10), (0, 0.10)], page='tiles', tint=(0.98, 0.95, 0.86), sides=64, k=0.45); m.drum((0, -0.2, 0), 7.2, 0.6); m.lathe([(6.95, 0.10), (6.95, 0.108), (6.70, 0.108), (6.70, 0.10)], page='plain', tint=(0.42, 0.06, 0.07), sides=64)
    m.box((1.7, 0.02, 7.0), (0, 0.105, 3.4), 'plain', (0.55, 0.05, 0.07), soft=0.004); [m.box((0.07, 0.022, 7.0), (s * 0.80, 0.106, 3.4), 'plate', (1.0, 0.70, 0.16), soft=0.003, gloss=0.4) for s in (-1, 1)]          # the red carpet
    for i, who in enumerate(WHO):
        x, z, yaw = stand(i); T = mat((x, 0.10, z), yaw); keep = m.M; m.M = keep @ T; dark = (0.30, 0.27, 0.26) if who == 'dragon' else (0.97, 0.96, 0.92)
        m.box((1.25, 0.14, 1.25), (0, 0.07, 0), 'boards', dark, soft=0.02); m.box((1.00, 0.62, 1.00), (0, 0.45, 0), 'boards', dark, soft=0.03, k=0.7); m.box((1.18, 0.10, 1.18), (0, 0.81, 0), 'boards', dark, soft=0.025); m.wall((1.18, 0.86, 1.18), (0, 0.43, 0)); y = 0.86
        if who == 'mouse':
            m.box((0.52, 0.13, 0.52), (0, y + 0.065, 0), 'plain', (0.62, 0.05, 0.08), soft=0.06); m.tube([(sx * 0.27, y + 0.07, sz * 0.27) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))], 0.012, 'plate', (1.0, 0.70, 0.16), 6, gloss=0.4)
            m.add(ball(0.020, P['sludge'], (0.7, 0.6, 0.5), 0.6, 2.0, 8, 12, squash=1.0), mat((0, y + 0.148, 0.02), 0, 0, 0, (1.0, 0.8, 1.9)))
        elif who == 'rabbit': bolls(m, (0, y, 0), heap_of(84, 0.060, 0.40, rng), 0.063, 'sludge', (0.95, 0.80, 0.55))
        elif who == 'cow':
            a = np.linspace(0, 1, 40); prof = [(0.0, 0.10)]; q = [(0.62 * t ** 0.9, 0.105 * (1 - t ** 3) + 0.022 * math.sin(t * 26) * (1 - t) ** 0.4) for t in a]; g = lathe(q[::-1], 40, P['sludge'], (0.85, 0.80, 0.55), 1.3, 1.2, sharp=80); w = 1 + 0.10 * np.sin(np.arctan2(g.p[:, 2], g.p[:, 0]) * 3 + 1) + 0.05 * np.sin(np.arctan2(g.p[:, 2], g.p[:, 0]) * 7); g.p[:, 0] *= w; g.p[:, 2] *= w; m.add(g, mat((0, y + 0.004, 0)))
            m.tube([(0.10, y + 0.08, 0.06), (0.12, y + 0.24, 0.08), (0.10, y + 0.38, 0.12)], 0.010, 'plain', (0.20, 0.50, 0.12), 6); T2 = mat((0.10, y + 0.39, 0.12), 0, 24); m.add(ball(0.035, P['plain'], (1.0, 0.75, 0.05), 0.8, rings=6, sides=12, squash=0.5), T2); [m.add(ball(0.036, P['plain'], (1, 1, 1), 0.8, rings=5, sides=8, squash=0.25), T2 @ mat((math.cos(b) * 0.066, 0, math.sin(b) * 0.066))) for b in np.arange(9) * math.tau / 9]
        elif who == 'wombat':
            for (cx, cy, cz, cyaw) in ((-0.21, 0, 0.05, 8), (0.04, 0, -0.14, 31), (0.20, 0, 0.12, -12), (-0.06, 0, 0.26, 50), (-0.12, 1, 0.02, 24), (0.10, 1, 0.04, -20), (0.0, 2, 0.05, 12)): m.box((0.21, 0.20, 0.21), (cx * 1.12, y + 0.10 + cy * 0.20, cz * 1.12), 'sludge', (0.90, 0.72, 0.50), yaw=cyaw, soft=0.045, k=1.4)
        elif who == 'elephant':
            for bx, by, bz, br in ((-0.26, 0.25, 0.10, 0.29), (0.27, 0.24, 0.16, 0.28), (0.02, 0.26, -0.27, 0.30), (0.02, 0.63, 0.02, 0.28), (0.72, -0.62, 0.42, 0.27)):
                g = ball(br, P['sludge'], (1.0, 0.92, 0.62), 1.4, 0.9, 14, 22, squash=0.88); f = np.arctan2(g.p[:, 2], g.p[:, 0]); g.p *= (1 + 0.035 * np.sin(f * 5 + g.p[:, 1] * 11) + 0.025 * np.sin(g.p[:, 1] * 23 + f * 2))[:, None]; m.add(g, mat((bx, y + by, bz), bx * 300))
                for s in range(9): b, c = rng.random() * math.tau, rng.uniform(-0.2, 0.9); o = np.array([math.cos(b) * math.sqrt(max(1 - c * c, 0)), c * 0.88, math.sin(b) * math.sqrt(max(1 - c * c, 0))]) * br; e = o * 1.16 + rng.normal(0, 0.05, 3); m.tube([np.array([bx, y + by, bz]) + o * 0.95, np.array([bx, y + by, bz]) + e], 0.006, 'plain', (0.80, 0.66, 0.28), 4)          # there is still hay in it
        elif who == 'unicorn':
            n = 150; t = np.linspace(0, 1, n + 1); a = t * 3.3 * math.tau; thick = 0.185 * (1 - 0.66 * t); way = (0.40 - thick * 0.9) * (1 - t) ** 0.85; hy = 0.15 + 0.78 * t ** 1.05; q = np.stack([np.cos(a) * way, y + hy, np.sin(a) * way], 1); q[-4:] += np.array([[0, 0.02, 0], [0.01, 0.05, 0], [0.02, 0.09, 0.01], [0.04, 0.14, 0.02]]); thick[-4:] *= (0.9, 0.7, 0.45, 0.15); C = [(0.93, 0.13, 0.16), (1.0, 0.45, 0.05), (1.0, 0.85, 0.10), (0.20, 0.72, 0.22), (0.12, 0.42, 0.92), (0.50, 0.20, 0.80), (0.98, 0.45, 0.72)]
            for j in range(0, n, 6): m.tube(q[j:min(j + 7, n) + 1], thick[j:min(j + 7, n) + 1], 'plain', C[(j // 6) % 7], 18, gloss=0.5, caps=j + 7 >= n)
            for j in range(12): b, h = rng.random() * math.tau, rng.uniform(0.1, 0.8); d = 0.47 * (1 - h) + 0.03; m.add(ball(0.020, P['plate'], (1.0, 0.86, 0.35), 0.3, rings=4, sides=6), mat((math.cos(b) * d, y + h * 0.95, math.sin(b) * d), rng.random() * 90))
        else:
            q = Model('x'); poop(q, (0, 0, 0), 0.92, 0, eyes=False, solid=False, seed=5); g = q.g; g.page[:] = P['plain']; f = np.arctan2(g.p[:, 2], g.p[:, 0]); w = np.sin(f * 5 + g.p[:, 1] * 17) * 0.6 + np.sin(f * 11 - g.p[:, 1] * 31 + 1) * 0.4; glow = np.clip(1 - np.abs(w) / 0.20, 0, 1)[:, None]; g.c = np.ones_like(g.c) * (0.075, 0.062, 0.060) * (1 - glow) + glow * np.array([1.0, 0.36, 0.03]); g.gloss[:] = 1.2; m.add(g, mat((0, y, 0)))
        m.M = keep
        if i < 6:          # a rope from post to post, so that one knows it is a museum
            a = math.radians((i - 2.5) * STEP); c = np.array([math.sin(a) * RING, 0.10, -math.cos(a) * RING]); d = np.array([math.cos(a), 0, math.sin(a)])
            for s in (-1, 1): o = c + d * s * 0.62; m.lathe([(0.15, 0), (0.15, 0.03), (0.03, 0.06), (0.026, 0.92), (0.05, 0.95), (0.05, 1.0), (0.0, 1.04)], o, 'plate', (1.0, 0.70, 0.16), 14, gloss=0.4); m.drum(o + [0, 0.5, 0], 0.05, 1.0)
            m.tube([c + d * s * 0.60 + np.array([0, 0.90 - 0.26 * (1 - (s) ** 2), 0]) for s in np.linspace(-1, 1, 13)], 0.032, 'plain', (0.60, 0.04, 0.07), 10)
    return m


def bit(m, name, at, yaw=0.0, k=1.0, tint=None, pitch=0.0, roll=0.0, solid=True, level=0, fat=1.0):
    """A piece of rubbish with its feet at that height, and a box round it that one can stand on."""
    s = np.array(size(name)); m.add(piece(name, level, tint), mat((at[0], at[1] + s[1] * k / 2, at[2]), yaw, pitch, roll, k))
    if solid: m.wall([float(v) for v in s * k * fat], (at[0], at[1] + s[1] * k / 2, at[2]), yaw, pitch, roll)


def pile_henge():
    """Origin: ground, in the middle; one comes in from +x. The big ones stand half a hand deep in the ground."""
    m = Model('pile_henge'); r = np.random.default_rng(9); R = 4.7; K = 1.32; f = size('fridge'); TINT = [(1, 1, 1), (0.95, 0.90, 0.72), (0.80, 0.92, 1.0), (1.0, 0.80, 0.78)]
    for i in range(8):
        if i == 0: continue
        a = i * math.tau / 8; c = np.array([math.cos(a) * R, -0.16, math.sin(a) * R]); d = np.array([-math.sin(a), 0, math.cos(a)]); yaw = 90 - math.degrees(a) + 180
        for s in (-1, 1): bit(m, 'fridge_mint' if (i * 2 + s) % 3 == 0 else 'fridge', c + d * s * 0.80, yaw + r.normal(0, 3), K, TINT[int(r.integers(0, 4))], roll=r.normal(0, 1.2))
        if i in (2, 3, 4, 5, 6): bit(m, 'bathtub', c + np.array([0, f[1] * K - 0.02, 0]), yaw + 90 + r.normal(0, 3), 1.34, ((1, 1, 1), (1.0, 0.72, 0.80), (0.70, 0.92, 0.95))[i % 3], fat=0.96)
    a = math.tau / 8 * 7; bit(m, 'bathtub', (math.cos(a) * 6.1, 0.0, math.sin(a) * 6.1), 20, 1.34, roll=24)          # this one came down in the great storm
    bit(m, 'fridge', (math.cos(math.tau / 8) * 6.4, -0.52, math.sin(math.tau / 8) * 6.4), 70, K, (0.95, 0.9, 0.72), pitch=90)
    for i in range(5): a = math.radians(180 + (i - 2) * 42); bit(m, 'toilet' if i % 2 == 0 else 'toilet_pink', (math.cos(a) * 2.35, 0.0, math.sin(a) * 2.35), 90 - math.degrees(a) + 180 + r.normal(0, 4), 1.12)
    bit(m, 'washer', (0.25, 0, 0), 90, 1.05); m.add(piece('swirl', 0), mat((0.25, 0.85 * 1.05 + size('swirl')[1] * 1.45, 0), 90, k=2.9)); return m


BEDS = [(0, 0, 1), (1, 0, 1), (2, 0, 1), (0, 1, 2), (1, 1, 2), (2, 1, 2), (3, 1, 2), (0, 2, 2), (1, 2, 4), (2, 2, 4), (3, 2, 6)]          # column, row, how many on top of each other
def pile_beds():
    """Steps of mattresses to jump on, higher and higher. Origin: ground, in the middle; the low end is at +z."""
    m = Model('pile_beds'); r = np.random.default_rng(21); K = 1.22; s = np.array(size('mattress')) * K; H = s[1] * 0.86; COL = [(1, 1, 1), (0.74, 0.86, 1.0), (1.0, 0.78, 0.84), (0.80, 1.0, 0.84), (1.0, 0.94, 0.70)]; p = piece('mattress', 0)
    for i, (cx, cz, n) in enumerate(BEDS):
        x, z = (cx - 1.5) * s[0] * 0.99, (1.0 - cz) * s[2] * 0.99
        for j in range(n): m.add(piece('mattress', 0 if j == n - 1 or j == 0 else 1, COL[int(r.integers(0, 5))]), mat((x + r.normal(0, 0.03), H * (j + 0.5), z + r.normal(0, 0.03)), r.normal(0, 1.6) + (180 if r.random() < 0.5 else 0), r.normal(0, 0.6), r.normal(0, 0.8), (K, K * 0.90, K)))
        m.wall((float(s[0]), float(H * n), float(s[2])), (x, H * n / 2, z))
    return m


def seats():
    """Who sits in the cinema, and how: name, x, z, turn, tint."""
    return [('sofa_a', -1.35, 3.3, 176, None), ('armchair', 0.55, 3.2, 183, (0.9, 0.55, 0.50)), ('sofa_b', 2.25, 3.4, 186, (0.75, 0.85, 1.0)), ('lounge', -2.35, 5.1, 172, None), ('daybed', -0.35, 5.25, 180, (1.0, 0.86, 0.66)), ('armchair', 1.75, 5.15, 184, None), ('toilet', 3.15, 5.0, 190, None)]
SCREENS = [(-1.86 + 0.93 * i, 0.30 + 0.66 * j) for j in range(3) for i in range(5)]
def pile_cinema():
    """Fifteen screens and not one plug. Origin: ground, under the screens; people sit at +z."""
    m = Model('pile_cinema'); r = np.random.default_rng(17); K = 1.42; T = np.array(size('tv_a')) * K
    for x in (-1.85, -0.62, 0.62, 1.85): [bit(m, 'pallet', (x, 0.15 * j - 0.02, 0), 0 + r.normal(0, 2), 1.08, level=0 if j else 1, solid=False) for j in range(2)]
    m.wall((4.9, 0.30, 0.9), (0, 0.15, 0))
    for i, (x, y) in enumerate(SCREENS): m.add(piece('tv_a', 0, ((1, 1, 1), (0.92, 0.80, 0.62), (0.72, 0.80, 0.84))[int(r.integers(0, 3))]), mat((x, y + T[1] / 2, 0), 0, k=(K * 1.06, K, K)))
    m.wall((4.7, 1.98, 0.62), (0, 1.29, 0)); bit(m, 'teddy', (0.95, 2.28, 0.02), 10, 1.5, solid=False); bit(m, 'duck', (-1.4, 2.28, 0), -14, 1.3, solid=False)
    for n, x, z, yaw, tint in seats(): bit(m, n, (x, 0, z), yaw, 1.05, tint, fat=0.92)
    bit(m, 'gnome', (0.55, 0.52, 3.12), 183, 1.0, solid=False); bit(m, 'teddy', (-1.75, 0.46, 3.22), 172, 1.25, solid=False); bit(m, 'gnome', (3.15, 0.50, 4.95), 188, 0.9, solid=False)
    for x, z in ((-0.35, 2.75), (1.35, 2.7), (-1.25, 4.45)): bit(m, 'bucket', (x, 0, z), r.random() * 360, 0.85, (1.0, 0.45, 0.40), solid=False)
    return m


ALL = {f.__name__: f for f in (museum, pile_henge, pile_beds, pile_cinema)}
if __name__ == '__main__':
    for n in (sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ALL): ALL[n]().out(floor=0.0, errors=(0.022, 0.09))
