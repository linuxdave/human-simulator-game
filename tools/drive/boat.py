"""The Tall Story: a small boat with a passenger who does not fit under the bridge. The passenger is one of the game's own giraffes (expansions/drive/scripts/tall_boat.gd); here is only what floats, the ring round its neck, and the glass of the lantern.
y = 0 is the water, the bow looks to +z.
Blender -b --factory-startup -P tools/drive/boat.py -- [names]     Then tools/drive/pack.gd."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
ALFA = os.path.join(FONTS, 'alfaslabone', 'AlfaSlabOne-Regular.ttf')
LONG, WIDE_, STERN, DECK_ = 9.0, 1.52, -4.3, 0.52
OXIDE, CREAM_, TEAL, OAK, GOLD = (0.52, 0.17, 0.12), (0.95, 0.88, 0.70), (0.12, 0.40, 0.42), (0.80, 0.60, 0.40), (1.0, 0.74, 0.30)
U = np.linspace(0, 1, 27)
half = lambda u: WIDE_ * np.where(u < 0.45, 0.86 + 0.14 * np.sin(np.minimum(u / 0.45, 1) * np.pi / 2), np.cos(np.clip((u - 0.45) / 0.55, 0, 1) * np.pi / 2) ** 0.72 + 0.012)
top_ = lambda u: 1.02 + 0.80 * np.maximum(u - 0.40, 0) ** 1.7 * 2.1 + 0.06 * (1 - u) ** 2
keel = lambda u: -0.72 + 9.5 * np.maximum(u - 0.70, 0) ** 2.3
z_ = lambda u: STERN + u * LONG
def out(u, y): v = np.clip((y - keel(u)) / (top_(u) - keel(u)), 0, 1); return half(u) * v ** 0.40          # how far its side is from the middle at that height
def rake(u, y): return z_(u) + 0.55 * np.clip((y - keel(u)) / (top_(u) - keel(u)), 0, 1) * np.maximum(u - 0.72, 0) ** 1.3 * 5 * 0.42          # the bow leans forward


def band(m, lo, hi, page, tint, k=0.5, n=5, inwards=0.0, both=(1, -1), u=U):
    """A strip of the hull between two heights, each a function of u."""
    for s in both:
        P = np.array([[(s * max(float(out(a, lo(a) + (hi(a) - lo(a)) * t)) - inwards, 0.004), lo(a) + (hi(a) - lo(a)) * t, float(rake(a, lo(a) + (hi(a) - lo(a)) * t))) for a in u] for t in np.linspace(0, 1, n)])
        m.add(sheet(P if (s > 0) == (inwards == 0.0) else P[::-1], P_(page), tint, 1.0, None, k))


def line_(f, n=40, a=0.0, b=1.0, more=0.0): return [[(s * (float(out(q, f(q))) + more), f(q), float(rake(q, f(q)))) for q in np.linspace(a, b, n)] for s in (1, -1)]


def boat():
    m = Model('boat_tall'); wet = lambda u: np.minimum(0.10, top_(u) - 0.5); shoulder = lambda u: top_(u) - 0.30
    band(m, keel, wet, 'paint', OXIDE, 0.45, 7); band(m, wet, shoulder, 'paint', CREAM_, 0.45, 5); band(m, shoulder, top_, 'paint', TEAL, 0.45, 3); band(m, lambda u: np.maximum(DECK_ - 0.03, keel(u)), top_, 'planks', (0.92, 0.80, 0.62), 0.6, 4, 0.07, u=np.linspace(0.0, 0.965, 25))
    # the stern is flat
    for lo, hi, page, tint in ((keel, wet, 'paint', OXIDE), (wet, shoulder, 'paint', CREAM_), (shoulder, top_, 'paint', TEAL)):
        y = np.linspace(lo(0.0), hi(0.0), 7); w = [max(float(out(0.0, q)), 0.004) for q in y]; quads(m, [[(w[i], y[i], STERN), (-w[i], y[i], STERN), (-w[i + 1], y[i + 1], STERN), (w[i + 1], y[i + 1], STERN)] for i in range(6)], page, tint, k=0.45)
    y = np.linspace(DECK_ - 0.03, top_(0.0), 4); w = [float(out(0.0, q)) - 0.05 for q in y]; quads(m, [[(-w[i], y[i], STERN + 0.07), (w[i], y[i], STERN + 0.07), (w[i + 1], y[i + 1], STERN + 0.07), (-w[i + 1], y[i + 1], STERN + 0.07)] for i in range(3)], 'planks', (0.92, 0.80, 0.62), k=0.6)
    # deck, rails, ribs
    d = np.linspace(0.008, 0.90, 20); q = np.array([[(x * (float(out(a, DECK_)) - 0.03), DECK_, float(rake(a, DECK_))) for a in d] for x in np.linspace(-1, 1, 7)]); m.add(sheet(q[::-1], P_('planks'), (0.86, 0.72, 0.54), 1.0, None, 0.62))
    for l in line_(lambda a: top_(a) + 0.015, 44, 0, 0.995, -0.03): m.tube(l, 0.055, 'planks', OAK, 10, k=1.2)
    for l in line_(shoulder, 44, 0, 0.99, 0.012): m.tube(l, 0.030, 'planks', (0.62, 0.44, 0.28), 8, k=1.2)
    m.box((2 * float(half(0.0)) - 0.02, 0.09, 0.15), (0, top_(0.0) + 0.02, STERN + 0.03), 'planks', OAK, soft=0.02); m.tube([(0, keel(a) - 0.02, z_(a)) for a in np.linspace(0, 0.90, 16)] + [(0, float(top_(a)) * t + float(keel(a)) * (1 - t), float(rake(a, float(top_(a)) * t + float(keel(a)) * (1 - t))) + 0.03) for a, t in ((0.955, 0.25), (0.985, 0.55), (0.998, 0.85), (1.0, 1.10))], 0.060, 'planks', (0.50, 0.36, 0.24), 8, k=1.0)
    for a in np.linspace(0.07, 0.86, 11):
        for s in (-1, 1): m.tube([(s * (float(out(a, y)) - 0.095), y, float(rake(a, y))) for y in np.linspace(DECK_, float(top_(a)) - 0.02, 5)], 0.036, 'planks', (0.70, 0.52, 0.34), 8, k=1.2)
    for a in (0.80, 0.17): w = float(out(a, 0.80)) * 2 - 0.10; m.box((w, 0.05, 0.34), (0, 0.86, float(z_(a))), 'planks', OAK, soft=0.014, solid=True); [m.box((0.07, 0.32, 0.26), (s * (w / 2 - 0.30), 0.68, float(z_(a))), 'planks', (0.66, 0.48, 0.32), soft=0.01) for s in (-1, 1)]
    # its name, on both sides and behind
    for s in (-1, 1):
        m.box((0.05, 0.27, 2.25), (s * 1.545, 0.90, -0.45), 'paint', (0.05, 0.16, 0.18), soft=0.012, k=0.5); T = np.array([[0, 0, s, s * 1.572], [0, 1.0, 0, 0.815], [-s, 0, 0, -0.45], [0, 0, 0, 1.0]]); words(m, 'TALL STORY', ALFA, 0.165, T, 'plain', GOLD, 1.0, 2.05, 0.012)
    m.box((1.62, 0.24, 0.04), (0, 0.80, STERN - 0.02), 'paint', (0.05, 0.16, 0.18), soft=0.010, k=0.5); words(m, 'TALL STORY', ALFA, 0.14, np.array([[-1.0, 0, 0, 0], [0, 1.0, 0, 0.73], [0, 0, -1.0, STERN - 0.046], [0, 0, 0, 1]]), 'plain', GOLD, 1.0, 1.45, 0.012)
    # a motor, with its handle; nobody holds it
    x = 0.98; m.box((0.26, 0.34, 0.12), (x - 0.0, 0.96, STERN - 0.02), 'worn', (0.55, 0.57, 0.60), soft=0.02); m.box((0.30, 0.34, 0.46), (x, 1.26, STERN - 0.20), 'paint', (0.72, 0.15, 0.10), soft=0.07); m.box((0.31, 0.05, 0.47), (x, 1.20, STERN - 0.20), 'plain', CREAM_, soft=0.01); m.box((0.12, 1.20, 0.17), (x, 0.52, STERN - 0.22), 'paint', (0.24, 0.26, 0.28), soft=0.03); m.lathe([(0.0, -0.18), (0.07, -0.14), (0.08, 0.10), (0.0, 0.20)], (x, -0.12, STERN - 0.22), 'paint', (0.24, 0.26, 0.28), 12, pitch=90); m.tube([(x, 1.16, STERN + 0.02), (x - 0.03, 1.26, STERN + 0.42), (x - 0.04, 1.27, STERN + 0.70)], [0.022, 0.020, 0.028], 'worn', (0.30, 0.31, 0.33), 10)
    # luggage: two cases and something to eat on the way
    for at, size, t, yaw in (((-0.62, DECK_ + 0.24, -3.05), (0.86, 0.46, 0.26), (0.62, 0.30, 0.16), 14), ((-0.55, DECK_ + 0.19, -2.66), (0.70, 0.38, 0.22), (0.20, 0.42, 0.50), -9)):
        m.box(size, at, 'plain', t, yaw=yaw, soft=0.035, k=0.8, solid=True); c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        for e in (-0.30, 0.30): m.box((0.045, size[1] + 0.012, size[2] + 0.012), (at[0] + e * size[0] * c, at[1], at[2] - e * size[0] * s), 'plain', (0.34, 0.20, 0.10), yaw=yaw, soft=0.006)
        m.tube([(at[0] + q * c, at[1] + size[1] / 2 + h, at[2] - q * s) for q, h in ((-0.10, 0.0), (-0.09, 0.05), (0.0, 0.065), (0.09, 0.05), (0.10, 0.0))], 0.014, 'plain', (0.30, 0.18, 0.09), 8)
    c = np.array([0.55, DECK_, -2.75]); r = np.random.default_rng(3)
    for h in (0.10, 0.27, 0.44):
        for a, b, q in ((0, 0.30, (0.92, 0.12, 0.03)), (0, -0.30, (0.92, 0.12, 0.03)), (0.45, 0, (0.03, 0.12, 0.62)), (-0.45, 0, (0.03, 0.12, 0.62))): m.box(q, c + [a, h, b], 'planks', (0.90, 0.72, 0.48), soft=0.006, k=0.9)
    m.wall((0.92, 0.5, 0.62), tuple(c + [0, 0.25, 0])); m.box((0.86, 0.02, 0.56), tuple(c + [0, 0.30, 0]), 'planks', (0.5, 0.36, 0.22), soft=0)
    for i in range(20): p = c + [r.uniform(-0.36, 0.36), 0.38 + 0.12 * r.random(), r.uniform(-0.21, 0.21)]; m.add(ball(0.078, P_('plain'), (0.36, 0.58, 0.10) if i % 5 else (0.72, 0.16, 0.08), 0.7, 1.0, 8, 12), mat(tuple(p)))
    # a lantern on a pole, a flag, fenders, a rope
    m.tube([(-1.02, DECK_, -3.75), (-1.02, 2.70, -3.75)], 0.030, 'planks', OAK, 10, k=1.2); m.tube([(-1.02, 2.58, -3.75), (-0.92, 2.66, -3.75), (-0.80, 2.64, -3.75), (-0.76, 2.56, -3.75)], 0.012, 'worn', (0.32, 0.33, 0.35), 8); m.lathe([(0.0, 0.0), (0.03, 0.0), (0.05, -0.05), (0.105, -0.09), (0.105, -0.11), (0.0, -0.10)], (-0.76, 2.56, -3.75), 'paint', TEAL, 14); m.lathe([(0.0, -0.36), (0.09, -0.36), (0.10, -0.33), (0.0, -0.31)], (-0.76, 2.56, -3.75), 'paint', TEAL, 14); [m.tube([(-0.76 + 0.088 * math.cos(q), 2.46, -3.75 + 0.088 * math.sin(q)), (-0.76 + 0.088 * math.cos(q), 2.22, -3.75 + 0.088 * math.sin(q))], 0.006, 'worn', (0.32, 0.33, 0.35), 6) for q in (0.785, 2.356, 3.927, 5.498)]
    g = np.array([[(-1.02 + 0.10 * math.sin(4.2 * t) * t, y - 0.10 * t * t, -3.78 - 0.80 * t) for t in np.linspace(0, 1, 11)] for y in np.linspace(2.18, 2.66, 5)])
    for i in range(4): m.add(sheet(g[i:i + 2], P_('plain'), GOLD if i % 2 == 0 else (0.72, 0.15, 0.10), 1.0, None, 0.6, both=True, thick=0.006))
    for a in (0.24, 0.42, 0.62):
        for s in (-1, 1): h = float(shoulder(a)); x = float(out(a, h)) + 0.085; z = float(z_(a)); m.lathe([(0.0, -0.27), (0.05, -0.25), (0.085, -0.19), (0.085, 0.19), (0.05, 0.25), (0.022, 0.29), (0.0, 0.29)], (s * x, h - 0.42, z), 'plain', (0.92, 0.90, 0.84), 14); m.tube([(s * x, h - 0.15, z), (s * (x + 0.005), h + 0.05, z), (s * (float(out(a, float(top_(a)))) - 0.02), float(top_(a)) + 0.07, z)], 0.010, 'planks', (0.92, 0.84, 0.66), 6)
    m.tube([(0.10 + 0.21 * math.cos(i * 0.5) * (1 - i / 120), DECK_ + 0.03 + 0.024 * (i / 12.6), 2.35 + 0.21 * math.sin(i * 0.5) * (1 - i / 120)) for i in range(64)], 0.020, 'planks', (0.92, 0.84, 0.66), 7)
    # solid: the bottom, the sides, and whoever stands in it
    m.wall((2.7, 1.1, 7.2), (0, DECK_ - 0.55, -0.70)); m.wall((1.5, 1.1, 1.2), (0, DECK_ - 0.55, 3.4)); [m.wall((0.12, 0.62, 6.2), (s * 1.42, 0.80, -1.1)) for s in (-1, 1)]; [m.wall((0.12, 0.85, 2.7), (s * 0.90, 0.95, 3.05), -s * 26) for s in (-1, 1)]; m.wall((2.6, 0.62, 0.12), (0, 0.80, STERN + 0.03)); m.wall((0.70, 2.2, 1.9), (0, DECK_ + 1.9, -0.45)); m.wall((0.45, 2.3, 0.9), (0, DECK_ + 3.6, 0.85)); return m


def ring_():
    m = Model('boat_ring'); n = 6
    for i in range(8):
        a = np.linspace(i * math.pi / 4, (i + 1) * math.pi / 4, n); m.tube([(0.365 * math.cos(t), 0, 0.365 * math.sin(t)) for t in a], 0.088, 'plain', (0.95, 0.93, 0.88) if i % 2 else (0.92, 0.26, 0.08), 14, k=1.0)
    for i in range(4): a = i * math.pi / 2 + math.pi / 8; m.tube([(0.365 * math.cos(a) + 0.100 * math.cos(q) * math.cos(a), 0.100 * math.sin(q), 0.365 * math.sin(a) + 0.100 * math.cos(q) * math.sin(a)) for q in np.linspace(0, 2 * math.pi, 15)], 0.012, 'planks', (0.92, 0.84, 0.66), 6)
    return m


def glass_(): m = Model('boat_glass'); m.lathe([(0.0, -0.31), (0.05, -0.30), (0.062, -0.22), (0.05, -0.13), (0.0, -0.11)], (-0.76, 2.56, -3.75), 'plain', (1, 1, 1), 14); return m


ALL = {'boat_tall': (boat, (), dict(floor=None, reach=0.9)), 'boat_ring': (ring_, (), dict(floor=None, reach=0.2)), 'boat_glass': (glass_, (), dict(floor=None, reach=0.2))}
if __name__ == '__main__':
    only = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for k, (f, a, how) in ALL.items():
        if not only or k in only: f(*a).out(**how)
