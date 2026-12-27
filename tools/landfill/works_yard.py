"""The sorting hall with its belts, and the heavy machines of the dump.
Blender -b --factory-startup -P tools/landfill/works_yard.py [-- name ...]"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import *


def hall():
    """Forty-four by twenty-two metres of steel, open to the south (+z). Origin: its middle, on the ground."""
    m = Model('hall'); L, W, E, R = 44.0, 22.0, 7.4, 9.8; st = np.array(TEAL) * 0.9; a, b = L / 2, W / 2; f = 0.05; roof = lambda z: E + (R - E) * (1 - abs(z) / b); sl = math.degrees(math.atan2(R - E, b)); half = math.hypot(b, R - E)
    m.box((L, 0.30, W), (0, f - 0.15, 0), 'floor', (0.95, 0.95, 0.95), cut=1.8, soft=0.02, k=0.3); m.wall((L, 0.30, W), (0, f - 0.15, 0)); xs = np.linspace(-a + 0.2, a - 0.2, 9)
    for x in xs:
        for s in (-1, 1): m.beam((x, 0, s * (b - 0.2)), (x, E, s * (b - 0.2)), 0.42, 0.26, 'worn', st, 0.03, True, 90); m.beam((x, E - 0.12, s * (b - 0.2)), (x, R - 0.12, 0), 0.40, 0.22, 'worn', st, 0.03); m.box((0.24, 0.9, 0.9), (x, E - 0.55, s * (b - 0.62)), 'worn', st, pitch=s * 45, soft=0.02)
    for i in range(6):
        for s in (-1, 1): z = s * b * (i + 0.4) / 6; m.beam((-a, roof(z) + 0.10, z), (a, roof(z) + 0.10, z), 0.16, 0.10, 'worn', (0.6, 0.62, 0.62), 0.012)
    # push walls of concrete, sheets above; the far side and both ends
    m.box((L, 3.0, 0.35), (0, 1.5, -b + 0.05), 'boards', cut=1.5, soft=0.03); m.wall((L, 3.0, 0.4), (0, 1.5, -b + 0.05)); m.box((L, E - 3.0, 0.08), (0, 3.0 + (E - 3.0) / 2, -b - 0.02), 'sheet', (0.50, 0.66, 0.56), cut=1.6, soft=0.004, k=0.4); m.wall((L, E - 3.0, 0.15), (0, 3.0 + (E - 3.0) / 2, -b))
    for s in (-1, 1):
        m.box((0.35, 3.0, W), (s * (a - 0.05), 1.5, 0), 'boards', cut=1.5, soft=0.03); m.wall((0.4, 3.0, W), (s * (a - 0.05), 1.5, 0)); m.box((0.08, E - 3.0, W), (s * (a + 0.02), 3.0 + (E - 3.0) / 2, 0), 'sheet', (0.50, 0.66, 0.56), cut=1.6, soft=0.004, k=0.4); m.wall((0.15, E - 3.0, W), (s * a, 3.0 + (E - 3.0) / 2, 0))
        z = np.linspace(-b, b, 9); P0 = np.array([[(s * (a + 0.02), E, q) for q in z], [(s * (a + 0.02), roof(q), q) for q in z]]); m.add(sheet(P0 if s < 0 else P0[::-1], P['sheet'], (0.50, 0.66, 0.56), k=0.4, both=True))
    # the open side: a header over four doors, and one sheet that somebody drove into
    m.box((L, 1.7, 0.08), (0, E - 0.85, b + 0.02), 'sheet', (0.50, 0.66, 0.56), cut=1.6, soft=0.004, k=0.4); m.wall((L, 1.7, 0.15), (0, E - 0.85, b)); m.box((L, 0.24, 0.12), (0, E - 1.72, b + 0.04), 'hazard', soft=0.02, k=0.7, cut=3.0)
    for i, x in enumerate(xs[::2]): m.box((0.62, 1.15, 0.62), (x, 0.55, b - 0.2), 'hazard', soft=0.03, k=0.8); m.wall((0.62, 1.15, 0.62), (x, 0.55, b - 0.2))
    m.box((4.6, 5.4, 0.08), (xs[7] + 0.2, 2.75, b + 0.02), 'sheet', (0.50, 0.66, 0.56), cut=0.9, soft=0.004, k=0.4); m.wall((4.6, 5.4, 0.15), (xs[7] + 0.2, 2.75, b))
    # the roof: rusty sheets with strips one can see the sky through
    for s in (-1, 1):
        for i in range(8):
            x = -a + (i + 0.5) * L / 8; t = (1.35, 1.2, 1.05) if (i * 3 + (s > 0)) % 4 else (0.9, 0.85, 0.8); m.box((L / 8 - 0.02, 0.05, half + 0.5), (x, (E + R) / 2 + 0.23, s * (b / 2 + 0.12)), 'rusty_sheet' if (i + (s > 0)) % 3 else 'sheet', t if (i + (s > 0)) % 3 else (0.55, 0.62, 0.55), pitch=s * sl, cut=1.9, soft=0.004, k=0.4)
            if i in (1, 3, 5): m.box((1.0, 0.06, half * 0.72), (x + 0.6, (E + R) / 2 + 0.24, s * (b / 2 + 0.12)), 'plain', (0.72, 0.85, 0.82), pitch=s * sl, soft=0.004, gloss=0.35)
        m.wall((L, 0.16, half + 0.4), (0, (E + R) / 2 + 0.23, s * (b / 2 + 0.1)), 0, s * sl); m.tube([(-a, E + 0.02, s * (b + 0.32)), (a, E + 0.02, s * (b + 0.32))], 0.09, 'rust', sides=8); m.tube([(a - 0.5, E, s * (b + 0.32)), (a - 0.5, 0.1, s * (b + 0.25))], 0.06, 'rust', sides=8)
    m.box((L, 0.06, 0.7), (0, R + 0.28, 0), 'rusty_sheet', (1.3, 1.2, 1.1), soft=0.01)
    for x in (-13.5, 0, 13.5): m.lathe([(0.55, 0), (0.55, 0.5), (0.8, 0.62), (0.8, 0.74), (0.3, 0.98), (0, 1.0)], (x, R + 0.24, 0), 'sheet', (0.8, 0.8, 0.8), 20)
    for x in (-16.4, -8.2, 0, 8.2, 16.4):          # lamps
        for z in (-4.5, 4.5): m.tube([(x, roof(z), z), (x, 6.35, z)], 0.012, 'plain', BLACK, 5); m.lathe([(0.05, 0.42), (0.09, 0.36), (0.34, 0.05), (0.36, 0.0), (0.33, 0.0), (0.07, 0.33)], (x, 5.95, z), 'paint', GREEN, 20); m.add(ball(0.11, P['plain'], (1.0, 0.93, 0.7), 0.3, rings=8, sides=12), mat((x, 6.06, z)))
    # three bays along the back wall
    for x in (-21.6, -14.4, -7.2, 0.0): m.box((0.4, 2.5, 6.0), (x, 1.25, -b + 3.2), 'boards', cut=1.2, soft=0.03, solid=True) if x > -21 else None
    return m


def conveyor():
    """Up from the pit, along the sorters' gangway, and off at the end. Origin: ground, below the low end; it runs towards +x. The belt itself is put in by the game."""
    m = Model('conveyor'); w = 1.1; o = np.array(ORANGE); A = [(0.6, 0.75), (7.2, 3.45), (19.5, 3.45)]
    for (x0, y0), (x1, y1) in zip(A[:-1], A[1:]):
        for s in (-1, 1): m.beam((x0, y0 - 0.10, s * (w / 2 + 0.10)), (x1, y1 - 0.10, s * (w / 2 + 0.10)), 0.34, 0.12, 'paint', o, 0.016); m.beam((x0, y0 + 0.14, s * (w / 2 + 0.12)), (x1, y1 + 0.14, s * (w / 2 + 0.12)), 0.20, 0.03, 'paint', o * 0.85, 0.01)
        l = math.hypot(x1 - x0, y1 - y0); n = int(l / 0.75); pitch = math.degrees(math.atan2(y1 - y0, x1 - x0)); m.solids.append(['box', *[round(float(v), 4) for v in mat((0, 0, 0), 0, 0, pitch)[:3, :3].T.ravel()], (x0 + x1) / 2, (y0 + y1) / 2 - 0.12, 0, round(l, 3), 0.30, 1.36])
        for i in range(n): t = (i + 0.5) / n; m.tube([(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t - 0.14, -w / 2 - 0.02), (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t - 0.14, w / 2 + 0.02)], 0.055, 'plate', GREY, 9)
    for (x, y), r in ((A[0], 0.20), (A[2], 0.20)): m.tube([(x, y - 0.05, -w / 2 - 0.06), (x, y - 0.05, w / 2 + 0.06)], r - 0.03, 'plate', DARK, 18)
    for x, y in ((3.2, 1.75), (7.2, 3.35), (11.2, 3.35), (15.2, 3.35), (19.0, 3.35)):
        for s in (-1, 1): m.beam((x, 0, s * 0.82), (x, y, s * 0.66), 0.14, 0.12, 'paint', o, 0.014, True)
        m.tube([(x, 0.4, -0.8), (x, y - 0.3, 0.7)], 0.025, 'paint', o, 6)
    # the pit it eats from
    for z in (-1, 1): m.box((2.6, 1.1, 0.10), (0.1, 0.75, z * 1.0), 'worn', o, roll=0, pitch=z * 22, soft=0.02, solid=True)
    m.box((0.10, 1.1, 2.3), (-1.15, 0.72, 0), 'worn', o, roll=18, soft=0.02, solid=True)
    # the gangway where nobody sorts any more
    y = 2.5; m.box((10.6, 0.07, 1.5), (13.8, y, 1.55), 'grate', soft=0.005, k=0.8, cut=1.2); m.wall((10.6, 0.12, 1.5), (13.8, y - 0.03, 1.55)); m.railing([(8.5, y + 0.03, 2.28), (19.1, y + 0.03, 2.28)], 1.0, 1.7); m.railing([(19.08, y + 0.03, 0.85), (19.08, y + 0.03, 2.28)], 1.0, 1.4); m.stairs((4.45, 0, 1.55), 90, 1.35, y + 0.03, 4.05, 12)
    for x in (9.0, 13.8, 18.6): m.beam((x, 0, 2.2), (x, y - 0.05, 2.2), 0.14, 0.12, 'paint', o, 0.014, True)
    # three chutes, three bunkers behind them: paper, glass, tins. The piles are put in by place.py.
    for x, c in ((10.2, np.array(BLUE) * 1.5), (13.0, np.array(GREEN) * 1.5), (15.8, np.array(YELLOW))):
        a, b = np.array((x, 3.22, -0.60)), np.array((x, 1.98, -1.55)); l = np.linalg.norm(b - a); pitch = math.degrees(math.atan2(a[1] - b[1], a[2] - b[2])); mid = (a + b) / 2; T = lambda off: tuple(mid + np.array([off, 0, 0])); m.box((1.10, 0.04, l), T(0), 'worn', c * 0.9, pitch=-pitch, soft=0.006, k=0.6)
        for s in (-1, 1): m.box((0.04, 0.42, l), (x + s * 0.55, mid[1] + 0.15, mid[2] + 0.11), 'worn', c, pitch=-pitch, soft=0.006, k=0.6); m.beam((x + s * 0.5, 2.0, -1.30), (x + s * 0.5, 2.95, -0.62), 0.09, 0.07, 'paint', o, 0.012)
        m.wall((1.15, 0.12, l), (mid[0], mid[1], mid[2]), 0, -pitch); m.box((1.14, 0.34, 0.05), (x, 3.50, -0.66), 'worn', c, soft=0.008, k=0.6)
    for x in (8.8, 11.6, 14.4, 17.2): m.box((0.26, 1.75, 3.5), (x, 0.84, -2.95), 'boards', cut=0.9, soft=0.03, solid=True); m.box((0.28, 0.06, 0.34), (x, 1.73, -4.55), 'hazard', soft=0.01, k=0.9); m.box((0.30, 0.9, 0.05), (x, 0.45, -4.72), 'hazard', soft=0.006, k=0.9)
    m.box((8.1, 1.75, 0.22), (13.0, 0.84, -1.12), 'boards', cut=0.9, soft=0.03, solid=True)
    m.box((0.6, 0.75, 0.6), (6.9, 3.3, -1.05), 'paint', BLUE, soft=0.03); m.box((0.5, 0.7, 0.24), (8.3, 1.4, 2.35), 'paint', YELLOW, soft=0.02); m.lathe([(0.06, 0), (0.075, 0.02), (0.075, 0.05), (0, 0.075)], (8.3, 1.5, 2.48), 'plain', RED, 14, pitch=90); return m


def baler():
    """Makes neat cubes out of a mess. Origin: ground; it pushes them out towards +x."""
    m = Model('baler'); g = np.array(GREEN) * 1.1; m.box((5.6, 1.7, 1.9), (0, 0.95, 0), 'paint', g, cut=0.9, soft=0.05, solid=True); m.box((1.9, 2.4, 1.8), (-1.2, 2.9, 0), 'paint', g, cut=0.9, soft=0.05, solid=True)
    for x in np.linspace(-2.4, 2.6, 7): [m.box((0.16, 1.8, 0.10), (x, 0.95, s * 0.99), 'paint', g * 0.8, soft=0.015) for s in (-1, 1)]
    for s in (-1, 1): m.box((2.2, 1.0, 0.07), (-1.2, 4.45, s * 1.12), 'worn', ORANGE, pitch=s * 22, soft=0.01); m.box((0.07, 1.0, 1.9), (-1.2 + s * 1.15, 4.45, 0), 'worn', ORANGE, roll=-s * 14, soft=0.01)
    m.tube([(-2.8, 0.95, 0), (-4.6, 0.95, 0)], 0.26, 'plate', GREY, 18, True); m.tube([(-4.6, 0.95, 0), (-4.75, 0.95, 0)], 0.34, 'paint', DARK, 18); m.box((0.7, 1.5, 0.5), (1.2, 0.75, 1.5), 'paint', YELLOW, soft=0.03, solid=True); m.box((0.5, 0.35, 0.02), (1.2, 1.15, 1.76), 'plain', DARK, soft=0.003, gloss=0.3); [m.lathe([(0.045, 0), (0.05, 0.02), (0, 0.04)], (1.05 + i * 0.15, 0.82, 1.75), 'plain', c, 10, pitch=90) for i, c in enumerate((RED, YELLOW, (0.1, 0.6, 0.2)))]
    m.box((2.6, 0.12, 1.5), (4.0, 0.28, 0), 'chequer', (0.7, 0.7, 0.7), soft=0.01, solid=True); [m.box((0.10, 0.3, 0.10), (x, 0.12, z), 'paint', g) for x in (3.0, 5.0) for z in (-0.6, 0.6)]; m.box((0.05, 1.5, 1.6), (2.82, 0.95, 0), 'hazard', soft=0.01, k=0.8); m.box((0.06, 1.1, 1.2), (2.85, 0.95, 0), 'plain', BLACK, soft=0.002); return m


def wheel_(m, at, r, w, tint=BLACK, rim=GREY, side=1, lugs=0):
    """A fat tyre on its axle (x)."""
    p = [(r * 0.52, -w / 2), (r * 0.90, -w / 2), (r, -w * 0.36), (r, w * 0.36), (r * 0.90, w / 2), (r * 0.52, w / 2)]; m.lathe(p, at, 'plain', tint, 30, roll=90, gloss=1.4); m.lathe([(0, -w * 0.30), (r * 0.54, -w * 0.30), (r * 0.54, w * 0.30), (0, w * 0.30)], at, 'worn', rim, 20, roll=90); m.lathe([(r * 0.20, 0), (r * 0.20, 0.10), (0, 0.13)], (at[0] + side * w * 0.30, at[1], at[2]), 'paint', np.array(rim) * 0.7, 12, roll=-90 * side)
    for i in range(lugs): a = i * math.tau / lugs; m.box((w * 0.92, 0.07, 0.16), (at[0], at[1] + math.cos(a) * r * 1.01, at[2] + math.sin(a) * r * 1.01), 'plain', tint, pitch=math.degrees(a), roll=0, yaw=0, soft=0.02, gloss=1.4)


def squasher():
    """Drives over everything until it is flat. Looks to +z; origin on the ground."""
    m = Model('squasher'); y = np.array(YELLOW); r = 0.92
    for z in (-1.75, 1.85):
        for x in (-1.32, 1.32):
            m.lathe([(0, -0.55), (r, -0.55), (r, 0.55), (0, 0.55)], (x, r + 0.12, z), 'rust', (0.85, 0.80, 0.75), 32, roll=90); m.lathe([(0.62, 0), (0.55, 0.03), (0.3, 0.12), (0, 0.14)], (x * 1.41, r + 0.12, z), 'paint', y, 20, roll=-90 * (1 if x > 0 else -1))
            for q in range(5):
                for i in range(12): a = (i + 0.5 * (q % 2)) * math.tau / 12; c = (x - 0.44 + q * 0.22, r + 0.12 + math.cos(a) * r, z + math.sin(a) * r); m.box((0.13, 0.17, 0.15), c, 'worn', (0.6, 0.55, 0.5), pitch=math.degrees(a), soft=0.03)
            m.solids.append(['pole', x, r + 0.12, z, 1.0, 0, 0, 1.1, r + 0.06])
    m.box((1.5, 1.05, 2.7), (0, 1.75, -1.75), 'paint', y, cut=0.7, soft=0.10, solid=True); m.box((1.35, 0.08, 2.3), (0, 2.31, -1.8), 'paint', DARK, soft=0.02); [m.box((0.04, 0.5, 0.9), (s * 0.76, 1.85, -2.1), 'grate', (0.5, 0.5, 0.5), soft=0.004) for s in (-1, 1)]; [m.box((0.02, 0.08, 1.0), (s * 0.77, 2.18, -1.0), 'paint', DARK) for s in (-1, 1)]; m.box((1.1, 0.7, 0.05), (0, 1.8, -3.12), 'grate', (0.45, 0.45, 0.45), soft=0.004)
    m.box((1.35, 0.72, 2.3), (0, 1.35, 1.3), 'paint', y, cut=0.7, soft=0.08, solid=True); m.lathe([(0, -0.5), (0.26, -0.5), (0.26, 0.5), (0, 0.5)], (0, 1.35, 0.02), 'paint', DARK, 16); m.box((1.52, 0.10, 1.6), (0, 2.02, -0.05), 'paint', DARK, soft=0.02, solid=True)
    for x in (-0.70, 0.70):
        for z in (-0.72, 0.62): m.box((0.10, 1.55, 0.10), (x, 2.82, z), 'paint', y, soft=0.02)
    m.box((1.66, 0.14, 1.72), (0, 3.62, -0.05), 'paint', y, soft=0.05); m.wall((1.66, 0.14, 1.72), (0, 3.62, -0.05)); m.wall((1.5, 1.5, 1.5), (0, 2.8, -0.05)); [m.box((0.02, 1.3, 1.24), (s * 0.70, 2.86, -0.05), 'plain', (0.10, 0.14, 0.15), gloss=0.12, soft=0.002) for s in (-1, 1)]; [m.box((1.3, 1.3, 0.02), (0, 2.86, z), 'plain', (0.10, 0.14, 0.15), gloss=0.12, soft=0.002) for z in (-0.72, 0.62)]
    m.lathe([(0.10, 0), (0.12, 0.04), (0.12, 0.13), (0.07, 0.19), (0, 0.2)], (0.3, 3.69, -0.2), 'plain', ORANGE, 16, gloss=0.3); m.tube([(0.5, 2.3, -2.6), (0.5, 3.2, -2.6), (0.5, 3.32, -2.72)], 0.07, 'rust', sides=12); [m.box((0.24, 0.16, 0.14), (s * 0.55, 3.5, 0.86), 'plain', (1.0, 0.95, 0.8), soft=0.02, gloss=0.3) for s in (-1, 1)]
    for x in (-1, 1): m.beam((x * 0.95, 1.1, 1.1), (x * 0.95, 0.75, 3.35), 0.22, 0.16, 'paint', y, 0.03); m.tube([(x * 0.45, 1.55, 2.3), (x * 0.55, 1.35, 3.3)], 0.06, 'plate', (0.8, 0.8, 0.8), 10)
    a = np.linspace(-0.62, 0.62, 9); m.add(sheet(np.array([[(-1.95 + 3.9 * v, 1.02 + 0.95 * math.sin(q) * 1.45, 3.42 + 0.42 * (1 - math.cos(q)) * 1.6) for v in np.linspace(0, 1, 7)] for q in a]), P['worn'], y * 1.05, k=0.5, thick=0.09)); m.box((3.9, 0.10, 0.08), (0, 0.18, 3.52), 'plate', GREY, soft=0.02); m.wall((3.9, 1.9, 0.35), (0, 1.0, 3.5))
    m.box((3.9, 0.55, 0.05), (0, 2.12, 3.62), 'grate', (0.8, 0.7, 0.4), soft=0.004); [m.tube([(x, 0.6, -0.55 + i * 0.0), (x, 0.6 + 0.0, -0.55)], 0.01, 'plate') for i in range(0) for x in ()]; [m.box((0.36, 0.04, 0.26), (-0.98, 0.75 + i * 0.42, -0.1), 'grate', soft=0.004) for i in range(4)]; return m


def lorry():
    """The one that comes when the bins are full. Looks to +z."""
    m = Model('lorry'); g = np.array(GREEN) * 1.25; w = 2.4
    m.box((0.9, 0.28, 8.0), (0, 0.92, -0.2), 'paint', DARK, soft=0.02); m.wall((2.4, 0.9, 8.2), (0, 0.95, -0.1))
    # the cab
    m.box((w, 1.05, 1.95), (0, 1.32, 3.05), 'paint', WHITE, cut=0.6, soft=0.10); m.box((w - 0.06, 1.15, 1.75), (0, 2.40, 2.95), 'paint', WHITE, cut=0.6, soft=0.10); m.wall((w, 2.35, 1.95), (0, 1.85, 3.0)); m.box((w - 0.3, 0.92, 0.05), (0, 2.42, 3.84), 'plain', (0.07, 0.10, 0.12), soft=0.01, gloss=0.1, pitch=-3); [m.box((0.03, 0.80, 0.95), (s * (w / 2 - 0.02), 2.42, 3.12), 'plain', (0.07, 0.10, 0.12), soft=0.01, gloss=0.1) for s in (-1, 1)]
    m.box((w - 0.2, 0.34, 0.06), (0, 1.62, 4.04), 'paint', DARK, soft=0.01); m.box((w + 0.05, 0.36, 0.28), (0, 0.82, 4.02), 'paint', GREY, soft=0.05); [m.lathe([(0.15, 0), (0.13, 0.03), (0, 0.05)], (s * 0.86, 1.22, 4.02), 'plain', (1.0, 0.97, 0.88), 18, pitch=90, gloss=0.15) for s in (-1, 1)]; [m.box((0.16, 0.10, 0.03), (s * 1.06, 1.22, 4.03), 'plain', ORANGE, soft=0.01, gloss=0.3) for s in (-1, 1)]; [m.box((0.09, 0.42, 0.2), (s * 1.38, 2.42, 3.82), 'paint', DARK, soft=0.03) for s in (-1, 1)]; [m.tube([(s * 1.18, 2.62, 3.75), (s * 1.38, 2.62, 3.80)], 0.018, 'paint', DARK, 6) for s in (-1, 1)]
    m.box((1.3, 0.16, 0.24), (0, 3.06, 2.9), 'plain', ORANGE, soft=0.05, gloss=0.3); [m.box((0.35, 0.05, 0.5), (s * 1.0, 0.55 + i * 0.3, 2.35), 'chequer', (0.7, 0.7, 0.7), soft=0.006) for s in (-1, 1) for i in range(2)]
    # the box, with ribs and a round top
    n = 12; a = np.linspace(0, math.pi, n + 1); prof = [(w / 2, 1.1)] + [(w / 2 * (abs(math.cos(q)) ** 0.42) * (1 if math.cos(q) > 0 else -1), 2.72 + 0.50 * math.sin(q) ** 0.7) for q in a] + [(-w / 2, 1.1)]; z0, z1 = -2.6, 1.85; ring = np.array([(x, y) for x, y in prof]); m.add(sheet(np.array([[(x, y, z) for z in np.linspace(z0, z1, 6)] for x, y in ring])[::-1], P['worn'], g, k=0.45, both=True, thick=0.04)); m.wall((w, 2.15, z1 - z0), (0, 2.12, (z0 + z1) / 2))
    for z in np.linspace(z0 + 0.1, z1 - 0.05, 6): m.add(tube([(x * 1.012, y + 0.01, z) for x, y in ring], 0.045, 7, P['paint'], g * 0.85, caps=True))
    m.add(Geo().put(*(lambda q: (q, np.tile([0, 0, 1.0], (len(q), 1)), q[:, :2] * 0.45, [[0, i + 1, i] for i in range(1, len(q) - 1)]))(np.array([(x, y, z1) for x, y in ring])), P['worn'], g))
    # the mouth at the back
    for s in (-1, 1): m.box((0.10, 2.0, 1.5), (s * (w / 2 - 0.05), 1.95, -3.35), 'worn', g * 0.9, soft=0.02, cut=0.6); m.wall((0.12, 2.0, 1.5), (s * (w / 2 - 0.05), 1.95, -3.35)); m.tube([(s * 1.14, 3.0, -2.3), (s * 1.14, 1.9, -3.9)], 0.05, 'plate', (0.8, 0.8, 0.8), 10)
    m.box((w - 0.2, 0.10, 1.5), (0, 1.0, -3.35), 'rust', soft=0.01, solid=True); m.box((w - 0.2, 0.62, 0.10), (0, 1.25, -4.08), 'worn', g * 0.9, soft=0.02, solid=True); m.box((w - 0.2, 1.7, 0.08), (0, 2.2, -2.68), 'plain', (0.06, 0.05, 0.045), soft=0.004); m.box((w, 0.55, 1.3), (0, 3.02, -3.1), 'worn', g * 0.95, soft=0.08, pitch=-14); m.wall((w, 0.55, 1.3), (0, 3.02, -3.1)); m.box((w - 0.2, 0.14, 0.05), (0, 1.62, -4.12), 'hazard', soft=0.004, k=0.9); [m.box((0.14, 0.22, 0.04), (s * 1.05, 1.25, -4.15), 'plain', RED, soft=0.01, gloss=0.3) for s in (-1, 1)]
    for z in (2.75, -1.35, -2.45): [wheel_(m, (s * 1.02, 0.52, z), 0.52, 0.36, BLACK, (0.75, 0.74, 0.70), s) for s in (-1, 1)]
    [m.box((0.42, 0.06, 1.35), (s * 1.02, 1.11, 2.75), 'plain', BLACK, soft=0.03) for s in (-1, 1)]; return m


def digger():
    """The lower half: tracks and a turntable. Origin: ground."""
    m = Model('digger'); 
    for s in (-1, 1):
        a = np.linspace(0, math.tau, 41); L, r = 1.55, 0.46; path = [(s * 1.25, r + 0.02 + r * math.sin(q), (L if math.cos(q) > 0 else -L) + r * math.cos(q)) for q in a]
        for i in range(44):
            t = i / 44 * (4 * L + math.tau * r)
            if t < 2 * L: p, an = (2 * r + 0.02, -L + t), 0.0
            elif t < 2 * L + math.pi * r: q = (t - 2 * L) / r; p, an = (r + 0.02 + r * math.cos(q), L + r * math.sin(q)), q
            elif t < 4 * L + math.pi * r: p, an = (0.02, L - (t - 2 * L - math.pi * r)), math.pi
            else: q = (t - 4 * L - math.pi * r) / r; p, an = (r + 0.02 - r * math.cos(q), -L - r * math.sin(q)), math.pi + q
            m.box((0.55, 0.05, 0.19), (s * 1.25, p[0], p[1]), 'worn', (0.35, 0.33, 0.31), pitch=math.degrees(an), soft=0.008); m.box((0.52, 0.05, 0.04), (s * 1.25, p[0] + 0.045 * math.cos(an), p[1] + 0.045 * math.sin(an)), 'worn', (0.32, 0.30, 0.28), pitch=math.degrees(an), soft=0.006)
        m.box((0.36, 0.50, 2 * L), (s * 1.25, r + 0.02, 0), 'paint', DARK, soft=0.05); [m.lathe([(0, -0.24), (0.36, -0.24), (0.36, 0.24), (0, 0.24)], (s * 1.25, r + 0.02, z), 'paint', ORANGE, 18, roll=90) for z in (-L, L)]; [m.lathe([(0, -0.22), (0.15, -0.22), (0.15, 0.22), (0, 0.22)], (s * 1.25, 0.20, z), 'plate', GREY, 12, roll=90) for z in (-0.9, -0.3, 0.3, 0.9)]; m.wall((0.6, 0.95, 4.0), (s * 1.25, 0.5, 0))
    m.box((2.0, 0.42, 1.7), (0, 0.66, 0), 'paint', DARK, soft=0.06, solid=True); m.lathe([(0.72, 0.86), (0.72, 1.06), (0, 1.06)], page='plate', tint=GREY, sides=30); m.wall((2.6, 2.0, 2.6), (0, 2.0, -0.2)); return m


def digger_top():
    """The upper half, with the arm and a claw. Turns about its own middle; looks to +z."""
    m = Model('digger_top'); o = np.array(ORANGE); y = 1.06; m.box((2.5, 0.22, 3.4), (0, y + 0.11, -0.45), 'paint', DARK, soft=0.03); m.box((2.5, 1.0, 1.5), (0, y + 0.70, -1.45), 'paint', o, soft=0.10, cut=0.6); m.box((1.1, 0.85, 1.4), (0.68, y + 0.62, 0.05), 'paint', o, soft=0.08, cut=0.6); m.box((1.6, 0.5, 0.05), (0.2, y + 0.7, -2.22), 'grate', (0.5, 0.5, 0.5), soft=0.004)
    c = (-0.72, y + 0.98, 0.35); m.box((1.0, 0.62, 1.6), (c[0], y + 0.5, c[2]), 'paint', WHITE, soft=0.04)
    for a in (-1, 1):
        for b in (-1, 1): m.box((0.08, 1.05, 0.08), (c[0] + a * 0.46, y + 1.32, c[2] + b * 0.74), 'paint', DARK, soft=0.015)
        m.box((0.02, 1.0, 1.4), (c[0] + a * 0.47, y + 1.3, c[2]), 'plain', (0.09, 0.13, 0.15), soft=0.002, gloss=0.12); m.box((0.86, 1.0, 0.02), (c[0], y + 1.3, c[2] + a * 0.75), 'plain', (0.09, 0.13, 0.15), soft=0.002, gloss=0.12)
    m.box((1.06, 0.10, 1.66), (c[0], y + 1.88, c[2]), 'paint', o, soft=0.03); m.lathe([(0.09, 0), (0.11, 0.04), (0.11, 0.12), (0, 0.17)], (c[0], y + 1.93, c[2] - 0.5), 'plain', ORANGE, 14, gloss=0.3); m.tube([(0.9, y + 1.1, -1.5), (0.9, y + 1.75, -1.5)], 0.06, 'rust', sides=10)
    p = [np.array(v, float) for v in ((0.18, y + 0.75, 0.55), (0.18, y + 3.55, 2.3), (0.18, y + 3.75, 3.4), (0.18, y + 1.75, 5.6))]
    for a, b, h0, h1 in ((p[0], p[1], 0.55, 0.62), (p[1], p[2], 0.62, 0.46), (p[2], p[3], 0.50, 0.30)):
        d = b - a; l = np.linalg.norm(d); g = box((0.34, 1.0, l + 0.2), 0.05, P['paint'], o, 1.0, 0.5, cut=0.6); f = (g.p[:, 2] / (l + 0.2) + 0.5); g.p[:, 1] *= h0 + (h1 - h0) * f; m.add(g, mat((a + b) / 2, 0, -math.degrees(math.atan2(d[1], d[2]))))
    for q in p[1:]: m.tube([q - [0.24, 0, 0], q + [0.24, 0, 0]], 0.13, 'plate', GREY, 14)
    for a, b in (((0.18, y + 0.55, 1.2), (0.18, y + 2.6, 2.05)), ((0.18, y + 3.95, 1.95), (0.18, y + 4.1, 3.2))): a, b = np.array(a), np.array(b); mid = a * 0.45 + b * 0.55; m.tube([a, mid], 0.10, 'paint', DARK, 12); m.tube([mid, b], 0.055, 'plate', (0.85, 0.85, 0.85), 10)
    e = p[3]; m.tube([e, e + [0, -0.55, 0]], 0.10, 'plate', GREY, 12); m.lathe([(0, -0.25), (0.26, -0.25), (0.30, 0), (0.18, 0.15), (0, 0.15)], e + [0, -0.75, 0], 'paint', DARK, 16)
    for i in range(5):
        a = i * math.tau / 5; q = np.linspace(0, 1, 9); r_ = 0.25 + 0.62 * np.sin(q * math.pi * 0.80); yy = -0.85 - 1.05 * q; path = np.stack([np.cos(a) * r_, yy, np.sin(a) * r_], 1) + e; m.tube(path, np.linspace(0.11, 0.03, 9), 'worn', (0.75, 0.50, 0.18), 8)
    return m


ALL = {f.__name__: f for f in (hall, conveyor, baler, squasher, lorry, digger, digger_top)}
if __name__ == '__main__':
    for n in (sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ALL): ALL[n]().out(floor=None if n in ('digger_top',) else 0.0)
