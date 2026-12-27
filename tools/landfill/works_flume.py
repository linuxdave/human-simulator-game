"""The Log Flume: from the way over the eggs down into the foam, through a toilet seat. Also the express loo that takes one up there.
The line it follows goes to data/landfill/flume.json, and that is what people slide along; the trough is built round the same line, in the world's own coordinates.
Blender -b --factory-startup -P tools/landfill/works_flume.py [-- name ...]"""
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import *
from layout import height, clear

HERE = os.path.dirname(os.path.abspath(__file__))
R = 1.30                    # of the trough
RIM = math.radians(106)     # how far round it goes on each side, from the bottom
EGGS, TURN, DECK = (-461.0, -146.0), math.radians(236.3), 3.30 + 13.45 + 0.035
def egg(x, z): return EGGS[0] + x * math.cos(TURN) + z * math.sin(TURN), EGGS[1] - x * math.sin(TURN) + z * math.cos(TURN)      # from the eggs' own coordinates
MOUTH = egg(3.95, 8.1); OUT = (math.cos(TURN), -math.sin(TURN))
KNOTS = [(MOUTH[0] - OUT[0] * 0.5, DECK + R, MOUTH[1] - OUT[1] * 0.5), (MOUTH[0] + OUT[0] * 2.6, DECK + R - 0.12, MOUTH[1] + OUT[1] * 2.6), (-475.6, 15.8, -139.6), (-482.0, 12.6, -134.7), (-491.0, 10.7, -132.3), (-500.5, 10.0, -135.0), (-509.5, 10.9, -139.8), (-519.0, 10.2, -141.6), (-528.0, 8.9, -138.6), (-533.6, 8.1, -131.2), (-532.4, 7.5, -122.8), (-525.8, 7.0, -118.4), (-516.4, 6.75, -117.8)]


def line(step=1.0):
    """A soft curve through the knots, one point for every `step` metres."""
    k = np.array(KNOTS); t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(k, axis=0), axis=1) ** 0.5)]); k = np.vstack([2 * k[0] - k[1], k, 2 * k[-1] - k[-2]]); t = np.concatenate([[2 * t[0] - t[1]], t, [2 * t[-1] - t[-2]]]); out = []
    for i in range(1, len(k) - 2):
        for u in np.linspace(t[i], t[i + 1], 200, endpoint=False):
            f = lambda a, b, p, q: ((q - u) * a + (u - p) * b) / (q - p)
            a1, a2, a3 = f(k[i - 1], k[i], t[i - 1], t[i]), f(k[i], k[i + 1], t[i], t[i + 1]), f(k[i + 1], k[i + 2], t[i + 1], t[i + 2]); b1, b2 = f(a1, a2, t[i - 1], t[i + 1]), f(a2, a3, t[i], t[i + 2]); out.append(f(b1, b2, t[i], t[i + 1]))
    q = np.array(out + [k[-2]]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); n = int(L[-1] / step); return np.stack([np.interp(np.arange(n + 1) * step, L, q[:, i]) for i in range(3)], 1)


def frame(p):
    d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); u = np.array([0, 1.0, 0]) - d * d[:, 1:2]; u /= np.linalg.norm(u, axis=1, keepdims=True); return d, u, np.cross(d, u)
def shell(p, r, a0, a1, n): d, u, s = frame(p); a = np.linspace(a0, a1, n); return p[:, None] + (s[:, None] * np.sin(a)[None, :, None] - u[:, None] * np.cos(a)[None, :, None]) * r


def flume():
    m = Model('flume'); p = line(0.5); d, u, s = frame(p); n = len(p); LOG = (0.40, 0.235, 0.105)
    m.add(sheet(shell(p, R, -RIM, RIM, 25)[::-1], P["paint"], (0.90, 0.90, 0.84), 0.45, k=0.5)); m.add(sheet(shell(p, R + 0.07, -RIM, RIM, 19), P['paint'], LOG, k=0.5))
    m.mesh(sheet(shell(line(1.0), R + 0.035, -RIM, RIM, 13), 0, both=True, thick=0.05))
    for e in (-1, 1): m.tube(shell(p, R + 0.035, e * RIM, e * RIM, 1)[:, 0], 0.062, 'paint', YELLOW, 8)
    for i in (0, n - 1): m.tube(shell(p[[i, max(i - 1, 0) if i else 1]], R + 0.035, -RIM, RIM, 25)[0], 0.06, 'paint', YELLOW, 8)
    for i in range(9, n - 3, 9): m.tube(shell(p, R + 0.085, -RIM, RIM, 19)[i], 0.045, 'paint', TEAL, 6)
    # legs: two and a crossbar, wherever nothing drives and nobody swims
    feet = []; q = line(1.0); D, U, S = frame(q); at = 6.0
    while at < len(q) - 4:
        for off in (0, 1, -1, 2, -2, 3):
            i = int(at + off); side = np.array([S[i][0], 0, S[i][2]]); side /= np.linalg.norm(side); low = q[i] - U[i] * (R + 0.16); h = low[1] - height(low[0], low[2]); w = 0.75 + 0.11 * h; ends = [low + side * e * w for e in (-1, 1)]
            if all(clear(v[0], v[2]) > 0.8 and not (-520.2 < v[0] < -480.0 and -127.2 < v[2] < -108.8) for v in ends): break
        else: at += 2; continue
        yaw = math.degrees(math.atan2(side[0], side[2])); m.beam(low - side * 0.95, low + side * 0.95, 0.22, 0.20, 'worn', TEAL, 0.02)
        for e, v in zip((-1, 1), ends): g = height(v[0], v[2]); feet.append((float(v[0]), float(v[2]))); m.beam(low + side * e * 0.7 + [0, -0.06, 0], [v[0], g + 0.12, v[2]], 0.18, 0.18, 'worn', TEAL, 0.018, True); m.box((0.62, 0.55, 0.62), (v[0], g - 0.08, v[2]), 'boards', (0.95, 0.94, 0.9), yaw=yaw, soft=0.03, solid=True); m.beam(low + side * e * 0.55, q[i] + (side * e * 0.93 - U[i] * 0.55) * (R + 0.10) / 1.08, 0.12, 0.12, 'worn', TEAL, 0.016)
        k = max(int(h / 3.4), 1); y = lambda t, e: low + side * e * (0.7 + (w - 0.7) * t) - [0, 0.06 + (h - 0.18) * t, 0]
        for j in range(1, k + 1): m.tube([y(j / (k + 1), -1), y(j / (k + 1), 1)], 0.045, 'worn', TEAL, 8); m.tube([y((j - 1) / (k + 1), -1), y(j / (k + 1), 1)], 0.03, 'worn', TEAL, 6)
        at += 9.0
    # the way in: a seat of the size it takes, with its lid up
    o = q[0] + D[0] * 0.55 + U[0] * 0.22; f = np.array([D[0][0], 0, D[0][2]]); f /= np.linalg.norm(f); r = np.cross(f, [0, 1.0, 0]); a = np.linspace(0, math.tau, 41); ring = []
    for k_, z in ((1.0, 0.0), (1.02, 0.10), (1.10, 0.17), (1.22, 0.17), (1.31, 0.09), (1.33, 0.0), (1.31, -0.09), (1.22, -0.15), (1.10, -0.15), (1.02, -0.08), (1.0, 0.0)): ring.append([o + r * math.cos(b) * 1.32 * k_ + np.array([0, 1.0, 0]) * (math.sin(b) * 1.52 * k_ + 0.0) - f * z for b in a])
    g = sheet(np.array(ring), P['plain'], (1, 1, 1), 0.3); c = np.array(ring).reshape(-1, 3).mean(0); w = np.einsum('ij,ij->i', g.n, -(g.p - o)); m.add(g); m.mesh(sheet(np.array(ring)[::2, ::2], 0, both=True))
    for e in (-1, 1): h = o + r * e * 0.55 + np.array([0, 1.95, 0]) + f * 0.10; m.tube([h - r * 0.16, h + r * 0.16], 0.085, 'plate', (0.9, 0.9, 0.9), 14, gloss=0.4)
    lid = []; back = o + np.array([0, 2.02, 0]) + f * 0.16
    for k_, y_ in ((0.02, 0.10), (0.75, 0.09), (0.94, 0.05), (1.0, 0.0), (0.94, -0.05), (0.75, -0.07), (0.02, -0.07)): lid.append([back + r * math.cos(b) * 1.72 * k_ + (np.array([0, 0.94, 0]) + f * 0.34) * (1.72 + math.sin(b) * 1.72 * k_) + (np.array([0, -0.34, 0]) + f * 0.94) * -y_ for b in a])
    m.add(sheet(np.array(lid), P['plain'], (1, 1, 1), 0.3)); m.mesh(sheet(np.array(lid)[[1, 3, 5]][:, ::2], 0, both=True))
    json.dump({'radius': R, 'rim': RIM, 'line': [[round(float(v), 3) for v in w] for w in q], 'feet': [[round(v, 2) for v in w] for w in feet]}, open(os.path.join(HERE, '../../data/landfill/flume.json'), 'w'), separators=(',', ':')); print('FLUME %d m long, %d legs, from %.1f down to %.1f; steepest %.0f degrees; tightest bend %.1f m' % (len(q) - 1, len(feet), q[0][1], q[-1][1], math.degrees(math.asin(-D[:, 1].min())), 1 / np.linalg.norm(np.gradient(D, axis=0), axis=1).max()))
    return m


def flume_goo():
    """What runs down it. The picture on it moves, so it is a thing of its own; along it one metre is one."""
    m = Model('flume_goo'); p = line(0.5); n = len(p); a = np.linspace(-1, 1, 9); wide = 0.70 + 0.10 * np.sin(np.arange(n) * 0.23) + 0.06 * np.sin(np.arange(n) * 0.61 + 1); d, u, s = frame(p); P_ = np.array([[p[i] + (s[i] * math.sin(b * wide[i]) - u[i] * math.cos(b * wide[i])) * (R - 0.095 * (1 - abs(b) ** 4) + 0.012) for b in a] for i in range(n)])
    uv = np.stack(np.meshgrid(np.arange(n) * 0.5, (a + 1) / 2, indexing='ij'), 2)[..., ::-1]; g = sheet(P_[::-1], P['sludge'], (1, 1, 1), 0.3, uv=uv[::-1]); m.add(g); return m


def arrow(k, thick):
    """A fat arrow that points up, cut out of a board; it looks to +z."""
    q = np.array([(0, 0.62), (0.62, 0.0), (0.27, 0.0), (0.27, -0.55), (-0.27, -0.55), (-0.27, 0.0), (-0.62, 0.0)]) * k; g = Geo(); n = len(q)
    for z, e in ((thick / 2, 1.0), (-thick / 2, -1.0)):
        p = np.column_stack([q, np.full(n, z)]); t = np.array([(0, 6, 1), (2, 5, 4), (2, 4, 3)]); w = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])[:, 2]; t[w * e < 0] = t[w * e < 0][:, ::-1]; g.put(p, np.tile([0, 0, e], (n, 1)), q, t, P['paint'], (1, 1, 1), 0.6)
    for i in range(n):
        a, b = q[i], q[(i + 1) % n]; d = b - a; o = np.array([-d[1], d[0]]) / np.linalg.norm(d); p = np.array([(*a, -thick / 2), (*b, -thick / 2), (*b, thick / 2), (*a, thick / 2)]); t = np.array([(0, 1, 2), (0, 2, 3)]); w = np.cross(p[1] - p[0], p[2] - p[0]); o3 = np.array([*o, 0.0]); t = t if w @ o3 > 0 else t[:, ::-1]; g.put(p, np.tile(o3, (4, 1)), p[:, :2], t, P['paint'], (1, 1, 1), 0.6)
    return g


def express():
    """Up, in one flush. Origin: ground; looks to +z. The pipe comes out of the ground and has been under pressure for some time."""
    from own import toilet
    m = Model('express'); m.lathe([(1.55, -0.5), (1.55, 0.14), (1.50, 0.18), (0, 0.18)], page='boards', tint=(1, 0.98, 0.92), sides=36, k=0.6); m.drum((0, -0.16, 0), 1.55, 0.68)
    m.lathe([(1.42, 0.18), (1.42, 0.186), (1.12, 0.186), (1.12, 0.18)], page='hazard', tint=(1, 1, 1), sides=36, k=0.8); m.lathe([(0.62, 0.18), (0.62, 0.30), (0.80, 0.32), (0.80, 0.42), (0.62, 0.44), (0.60, 0.70), (0, 0.70)], page='paint', tint=BROWN, sides=30); m.drum((0, 0.44, 0), 0.72, 0.52)
    for i in range(10): b = i * math.tau / 10; m.lathe([(0.045, 0), (0.045, 0.06), (0, 0.06)], (math.cos(b) * 0.71, 0.42, math.sin(b) * 0.71), 'worn', (0.5, 0.5, 0.5), 6)
    t = toilet(tint=(1, 1, 1), lid=True); t.page[:] = P['plain']; t.uv *= 0.3; m.add(t, mat((0, 0.70, -0.10), k=1.75), tint=(1.0, 0.50, 0.64)); m.wall((0.70, 0.72, 0.98), (0, 1.04, 0.0)); m.wall((0.78, 1.5, 0.36), (0, 1.45, -0.54))
    # which way it goes: three fat arrows up a pole, for whoever cannot read yet
    m.tube([(-1.12, 0.18, -0.75), (-1.12, 4.1, -0.75)], 0.07, 'paint', YELLOW, 12, solid=True); [m.add(arrow(0.52, 0.09), mat((-1.12, y, -0.66), 0, 0, 0), tint=c) for y, c in ((2.0, YELLOW), (2.75, ORANGE), (3.5, RED))]
    m.tube([(1.05, 0.18, -0.9), (1.05, 1.75, -0.9), (0.9, 2.0, -0.8), (0.5, 2.0, -0.62)], 0.08, 'paint', YELLOW, 12); m.lathe([(0.0, 0), (0.20, 0), (0.20, 0.05), (0, 0.05)], (1.05, 1.35, -0.80), 'plain', WHITE, 22, pitch=90); m.box((0.024, 0.15, 0.012), (1.09, 1.385, -0.745), 'plain', RED, soft=0.002, roll=-55); return m


ALL = {f.__name__: f for f in (flume, flume_goo, express)}
if __name__ == '__main__':
    for n in (sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ALL): ALL[n]().out(floor=0.0 if n == 'express' else None, share=() if n == 'flume_goo' else (0.34, 0.10), errors=() if n == 'flume_goo' else (0.018, 0.09))
