"""The Number Two Works: round clarifiers with a bridge that goes round and round, two gassy digesters, a foam basin, screw pumps, a control house, the Dookie Meter and a great many pipes. Nothing here is how a real one works.
Blender -b --factory-startup -P tools/landfill/works_plant.py [-- name ...]"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import *
from own import swirl

GOO, TANK, RIM, TOP = 0.75, 12.7, 14.2, 1.10          # over the yard: the goo; the tank's radius inside and out; its rim


def poop(m, at, h, yaw=0, eyes=True, crown=False, solid=True, seed=1):
    """A big one, with a face."""
    s = h / 0.24; g = swirl(seed=seed, sides=20, step=36); g.page[:] = P['sludge']; g.uv *= 1.15 * s * 0.35; T = mat(at, yaw, k=s); m.add(g, T)
    if solid: m.mesh(plainer(g, 420, 60).moved(T))
    if eyes:
        for x in (-1, 1): e = mat(at, yaw, k=s) @ mat((x * 0.030, 0.150, 0.066), x * 12, -14); m.add(ball(0.026, P['plain'], (1, 1, 1), 0.25, rings=12, sides=20), e); m.add(ball(0.0135, P['plain'], BLACK, 0.2, rings=8, sides=14, squash=1.0), e @ mat((x * -0.004, 0.004 * x, 0.0165)))
        a = np.linspace(-0.9, 0.9, 11); m.add(tube([(math.sin(q) * 0.052, 0.104 - 0.022 * math.cos(q * 1.5), 0.062 + 0.030 * math.cos(q)) for q in a], 0.0055, 8, P['plain'], (0.10, 0.03, 0.02), 0.5), T)
    if crown:
        gold = (1.0, 0.70, 0.16); c = T @ mat((0.0, 0.222, 0.0), 0, -6); m.add(lathe([(0.036, 0), (0.038, 0.0), (0.040, 0.018), (0.036, 0.018), (0.036, 0)], 24, P['plate'], gold, 0.35), c)
        for i in range(7): b = i * math.tau / 7; m.add(lathe([(0.008, 0), (0.0, 0.026)], 6, P['plate'], gold, 0.35), c @ mat((math.cos(b) * 0.038, 0.016, math.sin(b) * 0.038))); m.add(ball(0.0045, P['plain'], RED, 0.3, rings=6, sides=8), c @ mat((math.cos(b) * 0.038, 0.043, math.sin(b) * 0.038)))
    return m


def clarifier():
    """Origin: its middle, on the ground of the yard."""
    m = Model('clarifier'); wall = [(TANK, -2.3), (TANK, TOP - 0.03), (TANK + 0.03, TOP), (RIM - 0.04, TOP), (RIM, TOP - 0.04), (RIM, TOP - 0.26), (RIM - 0.10, TOP - 0.34), (RIM - 0.10, -0.35)]
    m.g.add(lathe(wall[::-1], 72, P['boards'], (0.96, 0.95, 0.90), 1.0, 0.4)); m.mesh(lathe([(RIM, -0.4), (RIM, TOP), (TANK, TOP), (TANK, -2.3)], 48))
    m.g.add(lathe([(TANK - 0.012, GOO + 0.26), (TANK - 0.02, GOO - 0.35)], 72, P['sludge'], (0.8, 0.85, 0.7), 1.0, 0.5)); m.g.add(lathe([(RIM - 0.09, 0.05), (RIM - 0.09, 0.42)][::1], 72, P['plain'], (0.24, 0.27, 0.12), 1.1, 0.5))
    for i in range(96): a = i * math.tau / 96; m.add(box((0.30, 0.17, 0.012), 0.002, P['plate'], (0.70, 0.72, 0.68)), mat((math.cos(a) * 12.05, GOO + 0.10 + 0.025 * (i % 2), math.sin(a) * 12.05), 90 - math.degrees(a)))
    m.g.add(lathe([(12.03, GOO - 0.3), (12.03, GOO + 0.07), (11.98, GOO + 0.07), (11.98, GOO - 0.3)], 72, P['plate'], (0.6, 0.62, 0.58)))
    gaps = [(90, 6.6), (270, 6.6), (180, 6.6)]          # where the stairs come up, in degrees round the rim
    a = np.arange(0, 360, 4.0); free = lambda q: all(abs((q - g + 180) % 360 - 180) > w for g, w in gaps); run = []
    for q in np.append(a, 360.0):
        if free(q): run.append((math.cos(math.radians(q)) * (RIM - 0.10), TOP, math.sin(math.radians(q)) * (RIM - 0.10)))
        if (not free(q) or q == 360.0) and len(run) > 1: m.railing(run, 1.0, 2.0); run = []
        elif not free(q): run = []
    for g, _ in gaps: r = math.radians(g); m.stairs((math.cos(r) * (RIM + 1.70), 0, math.sin(r) * (RIM + 1.70)), -90 - g, 1.9, TOP, 1.72, 5)
    # steps inside, so that whoever falls in can walk out again
    for i in range(9): m.box((2.0, 0.24, 0.62), (0, TOP - 0.12 - (i + 0.6) * 0.33, -TANK + 0.32 + i * 0.52), 'boards', (0.8, 0.82, 0.7), soft=0.02)
    m.wall((2.0, 0.12, 5.6), (0, TOP - 1.55, -TANK + 2.3), 0, 32.4)
    m.lathe([(0, -2.3), (1.0, -2.3), (1.0, TOP + 0.02), (1.35, TOP + 0.10), (1.35, TOP + 0.24), (0, TOP + 0.24)], page='boards', tint=(0.95, 0.94, 0.9), sides=28); m.drum((0, -0.5, 0), 1.2, 3.7)
    m.pipe([(RIM - 0.4, 0.38, 5.2), (RIM + 1.6, 0.38, 5.2), (RIM + 1.6, -0.6, 5.2)], 0.34, GREEN, flange=1.6); m.pipe([(-RIM + 0.4, 0.38, -5.2), (-RIM - 1.6, 0.38, -5.2), (-RIM - 1.6, -0.6, -5.2)], 0.34, BROWN, flange=1.6); return m


def skimmer():
    """Goes round for ever and lets people ride along. Origin: the tank's middle; reaches along +x."""
    m = Model('skimmer'); L = 13.55; d = TOP + 0.27; m.box((L - 0.2, 0.05, 1.15), (L / 2, d - 0.025, 0), 'grate', (0.9, 0.9, 0.9), soft=0.004, k=0.8); m.wall((L - 0.2, 0.14, 1.15), (L / 2, d - 0.07, 0))
    for z in (-0.58, 0.58): m.beam((0.2, d - 0.09, z), (L, d - 0.09, z), 0.20, 0.10, 'paint', YELLOW, 0.015); m.railing([(1.2, d, z), (L - 0.6, d, z)], 1.0, 1.85, YELLOW)
    m.lathe([(0, 0), (0.95, 0), (0.95, 0.09), (0.55, 0.13), (0.55, 0.75), (0.48, 0.85), (0, 0.88)], (0, d - 0.07, 0), 'paint', TEAL, 28); m.drum((0, d + 0.35, 0), 0.6, 0.9); m.lathe([(0.10, 0), (0.14, 0.05), (0.09, 0.12), (0, 0.14)], (0, d + 0.80, 0), 'plain', ORANGE, 14, gloss=0.3)
    m.box((0.95, 0.42, 1.5), (L - 0.25, d + 0.10, 0), 'paint', TEAL, soft=0.04); m.wall((0.95, 0.42, 1.5), (L - 0.25, d + 0.10, 0)); m.lathe([(0.2, 0), (0.2, 0.5), (0.16, 0.56), (0, 0.56)], (L - 0.25, d + 0.31, 0.2), 'paint', DARK, 16)
    for z in (-0.6, 0.6): m.lathe([(0, -0.07), (0.15, -0.07), (0.16, 0), (0.15, 0.07), (0, 0.07)], (L - 0.15, TOP + 0.16, z), 'plain', BLACK, 18, roll=90)
    m.box((L - 2.2, 0.42, 0.05), (L / 2 + 0.1, GOO + 0.12, 0.35), 'worn', (0.6, 0.62, 0.55), soft=0.006)
    for x in np.linspace(2, L - 1.8, 6): m.tube([(x, d - 0.1, 0.35), (x, GOO + 0.2, 0.35)], 0.03, 'paint', YELLOW, 8)
    return m


def eggs():
    """Two digesters and the way over them. They are called Eggbert and Eggna, and they burp. Origin: between them; the eggs stand along z."""
    m = Model('eggs'); Z = 10.8; H = 13.0; D = H + 0.45
    def r(y): a = 6.2 if y < 5.4 else H - 5.4 + 0.25; return 5.2 * math.sqrt(max(1 - ((y - 5.4) / a) ** 2, 0.0))
    ys = np.concatenate([np.linspace(0.0, 5.4, 9), np.linspace(6.2, H - 0.9, 9), [H - 0.45, H - 0.15, H]])
    for z, tint, band in ((-Z, (0.42, 0.60, 0.34), YELLOW), (Z, (0.72, 0.48, 0.24), TEAL)):
        prof = [(r(y), y) for y in ys]; m.lathe([(0, 0), (prof[0][0], 0)] + prof[1:] + [(0, H + 0.02)], (0, 0, z), 'paint', tint, 48, solid=False, k=0.35, sharp=60); m.mesh(lathe([(r(y), y) for y in (0, 1.5, 3.4, 5.4, 7.6, 9.6, 11.4, 12.4, H)] + [(0, H + 0.02)], 20, at=(0, 0, z)))
        for y in (2.4, 4.1, 8.4, 10.3): m.lathe([(r(y - 0.09) + 0.01, y - 0.09), (r(y) + 0.045, y - 0.06), (r(y) + 0.045, y + 0.06), (r(y + 0.09) + 0.01, y + 0.09)], (0, 0, z), 'paint', band, 48)
        m.lathe([(0, -0.4), (4.4, -0.4), (4.4, 0.35), (4.2, 0.45), (3.2, 0.5), (0, 0.5)], (0, 0, z), 'boards', (0.95, 0.94, 0.9), 40, solid=True)
        for i in range(10): a = i * math.tau / 10 + 0.3; m.box((0.26, 1.9, 0.5), (math.cos(a) * 3.5, 1.15, z + math.sin(a) * 3.5), 'boards', (0.95, 0.94, 0.9), yaw=90 - math.degrees(a), roll=0, pitch=-14, soft=0.03)
    # faces: they look to -x, where the people come from
    for z, up in ((-Z, 1.0), (Z, 0.86)):
        for s in (-1, 1):
            y = 7.5; a = s * 0.27; q = r(y) - 0.10; c = (-math.cos(a) * q, y, z + math.sin(a) * q); T = mat(c, -90 - math.degrees(a), 0); m.add(lathe([(0.98 * up, 0), (0.92 * up, 0.24), (0.62 * up, 0.46), (0, 0.55)], 28, P['plain'], (1, 1, 1), 0.25, sharp=60), T @ mat((0, 0, 0), 0, 90)); m.add(lathe([(0.42, 0), (0.38, 0.10), (0, 0.16)], 22, P['plain'], BLACK, 0.2, sharp=60), T @ mat((0.14 * s * up, -0.10, 0.44), 0, 90)); m.add(ball(0.09, P['plain'], (1, 1, 1), 0.3, rings=6, sides=10), T @ mat((0.14 * s * up - 0.12, 0.06, 0.58)))
        a = np.linspace(-0.34, 0.34, 13); m.tube([(-(r(5.2 - 0.55 * math.cos(q * 4.0)) + 0.03) * math.cos(q), 5.75 - 0.75 * math.cos(q * 4.0), z + (r(5.2) + 0.03) * math.sin(q)) for q in a], 0.11, 'plain', (0.08, 0.03, 0.03), 10)
    # the gangway over their heads, and the stairs up to it
    m.box((1.5, 0.07, 2 * Z + 3.6), (0, D, 0), 'grate', cut=1.2, soft=0.005, k=0.8); m.wall((1.5, 0.12, 2 * Z + 3.6), (0, D - 0.03, 0)); [m.beam((x, D - 0.17, -Z - 1.8), (x, D - 0.17, Z + 1.8), 0.26, 0.14, 'worn', TEAL, 0.02) for x in (-0.74, 0.74)]; e = Z + 1.75
    m.railing([(-0.72, D + 0.03, -e), (-0.72, D + 0.03, e)], 1.05, 2.0); m.railing([(0.72, D + 0.03, -e), (0.72, D + 0.03, -3.40)], 1.05, 2.0); m.railing([(0.72, D + 0.03, -2.15), (0.72, D + 0.03, 6.70)], 1.05, 2.0); m.railing([(0.72, D + 0.03, 9.50), (0.72, D + 0.03, e)], 1.05, 2.0); [m.railing([(-0.72, D + 0.03, s * e), (0.72, D + 0.03, s * e)], 1.05, 2.0) for s in (-1, 1)]
    for z in (-Z, Z): m.lathe([(0.55, 0), (0.55, 0.5), (0.75, 0.55), (0.75, 0.7), (0.4, 0.85), (0.0, 0.88)], (0, D, z + (1.1 if z > 0 else -1.1)), 'paint', DARK, 20); m.drum((0, D + 0.4, z + (1.1 if z > 0 else -1.1)), 0.7, 0.9)
    # a landing on the side, for the Log Flume: works_flume.py goes on from here
    m.box((2.9, 0.07, 2.88), (2.17, D, 8.1), 'grate', cut=1.2, soft=0.005, k=0.8); m.wall((2.9, 0.12, 2.88), (2.17, D - 0.03, 8.1)); [m.beam((0.74, D - 0.17, z), (3.60, D - 0.17, z), 0.22, 0.12, 'worn', TEAL, 0.02) for z in (6.76, 9.44)]; m.beam((3.52, D - 0.17, 6.7), (3.52, D - 0.17, 9.5), 0.22, 0.12, 'worn', TEAL, 0.02)
    [m.railing([(0.72, D + 0.03, z), (3.50, D + 0.03, z)], 1.05, 1.4) for z in (6.70, 9.50)]
    for a, b in (((3.4, D - 0.25, 9.35), (3.05, 11.05, 9.35)), ((3.4, D - 0.25, 6.85), (1.75, 9.80, 7.15))): m.beam(a, b, 0.14, 0.14, 'worn', TEAL, 0.018, True); m.box((0.42, 0.06, 0.42), (b[0], b[1] + 0.02, b[2]), 'worn', DARK, soft=0.01, roll=-38)
    n = 5; rise = (D + 0.03) / n; run = 4.3; x0, x1 = 1.55, 3.05
    for i in range(n):          # up and back and up again
        x = x0 if i % 2 == 0 else x1; y = rise * i; f = i % 2 == 0; m.stairs((x, y, run / 2 if f else -run / 2), 180 if f else 0, 1.25, rise, run, 13, rtint=YELLOW)
        if i < n - 1: s = -1 if f else 1; m.box((2.95, 0.07, 1.25), ((x0 + x1) / 2, y + rise - 0.035, s * (run / 2 + 0.62)), 'grate', soft=0.005, k=0.8); m.wall((2.95, 0.10, 1.25), ((x0 + x1) / 2, y + rise - 0.05, s * (run / 2 + 0.62))); m.railing([(x1 + 0.68, y + rise, s * (run / 2 + 0.02)), (x1 + 0.68, y + rise, s * (run / 2 + 1.2)), (x0 - 0.66, y + rise, s * (run / 2 + 1.2)), (x0 - 0.66, y + rise, s * (run / 2 + 0.02))], 1.05, 1.5)
    m.box((2.2, 0.07, 1.25), (1.25, D, -run / 2 - 0.62), 'grate', soft=0.005, k=0.8); m.wall((2.2, 0.12, 1.25), (1.25, D - 0.03, -run / 2 - 0.62)); m.railing([(2.32, D + 0.03, -run / 2 - 0.02), (2.32, D + 0.03, -run / 2 - 1.22), (0.72, D + 0.03, -run / 2 - 1.22)], 1.05, 1.5)
    for x in (0.75, 3.85):
        for z in (-3.45, 3.45): m.beam((x, 0, z), (x, D - 0.2, z), 0.16, 0.16, 'worn', TEAL, 0.018, True)
    for z in (-Z, Z): m.pipe([(4.4, 0.55, z), (6.0, 0.55, z), (6.0, 2.8, z), (6.0, 2.8, z * 0.45), (6.0, 0.2, z * 0.45)], 0.30, GREEN if z < 0 else BROWN, flange=2.0)
    return m


def basin():
    """Thirty-six by fourteen metres of foam. Origin: its middle, on the ground; long in x."""
    m = Model('basin'); a, b, t = 18.0, 7.0, 0.55; h = 0.95
    for s in (-1, 1): m.box((2 * a + 2 * t, h + 2.2, t), (0, (h - 2.2) / 2, s * (b + t / 2)), 'boards', (0.95, 0.95, 0.9), cut=1.3, soft=0.03, solid=True); m.box((t, h + 2.2, 2 * b), (s * (a + t / 2), (h - 2.2) / 2, 0), 'boards', (0.95, 0.95, 0.9), cut=1.3, soft=0.03, solid=True)
    for s in (-1, 1): m.box((2 * a, 0.5, 0.02), (0, h - 0.42, s * (b - 0.012)), 'sludge', (0.8, 0.85, 0.7), soft=0.001, k=0.6)
    m.box((1.5, 0.08, 2 * b + 2.4), (4.0, h + 0.36, 0), 'grate', soft=0.005, k=0.8, cut=1.2); m.wall((1.5, 0.12, 2 * b + 2.4), (4.0, h + 0.34, 0)); [m.railing([(4.0 + s * 0.72, h + 0.40, -b - 1.1), (4.0 + s * 0.72, h + 0.40, b + 1.1)], 1.0, 1.9) for s in (-1, 1)]; [m.beam((4.0 + s * 0.7, h + 0.22, -b - 1.1), (4.0 + s * 0.7, h + 0.22, b + 1.1), 0.22, 0.12, 'paint', TEAL, 0.016) for s in (-1, 1)]
    for s in (-1, 1): m.stairs((4.0, 0, s * (b + 3.1)), 90 + s * 90, 1.5, h + 0.40, 1.95, 6)
    for x in (-13.5, -9.0, -4.5, 10.0, 14.0): m.pipe([(x, h + 0.55, -b - 0.9), (x, h + 0.55, b - 1.2), (x, -0.6, b - 1.2)], 0.11, YELLOW, flange=4.0, sides=12, solid=False); [m.box((0.14, 0.62, 0.14), (x, h + 0.28, s * (b + t / 2)), 'paint', DARK, soft=0.01) for s in (-1, 1)]
    m.pipe([(-a - 0.6, h + 0.55, -b - 0.9), (16.0, h + 0.55, -b - 0.9)], 0.20, YELLOW, flange=6.0, sides=14, solid=False); m.wall((34.6, 0.3, 0.4), (-1.3, h + 0.55, -b - 0.9)); m.pipe([(-a - 0.6, h + 0.55, -b - 0.9), (-a - 2.3, h + 0.55, -b - 0.9), (-a - 2.3, 0.6, -b - 0.9), (-a - 2.3, 0.6, 0.0)], 0.20, YELLOW, sides=14)
    m.box((1.5, 1.4, 2.4), (-a - 2.3, 0.70, 0.9), 'paint', BLUE, soft=0.05, solid=True); m.lathe([(0.7, 0), (0.7, 0.10), (0.3, 0.16), (0, 0.16)], (-a - 1.52, 0.8, 0.9), 'grate', (0.6, 0.6, 0.6), 24, roll=-90)
    for i in range(6): m.box((2.0, 0.24, 0.62), (-14.5, h - 0.10 - (i + 0.6) * 0.33, b - 0.32 - i * 0.52), 'boards', (0.8, 0.82, 0.7), soft=0.02)
    m.wall((2.0, 0.12, 4.4), (-14.5, h - 1.12, b - 1.85), 0, -32.4); return m


def headworks():
    """Where it all comes in: three screws lift it up a slope. Origin: ground, middle of the foot; goes up towards -z."""
    m = Model('headworks'); L, up = 9.0, 5.0; slope = math.degrees(math.atan2(up, L)); long = math.hypot(L, up)
    for i, x in enumerate((-2.4, 0, 2.4)):
        for s in (-1, 1): m.box((0.22, 1.35, long), (x + s * 1.10, up / 2 + 0.40, -L / 2), 'boards', (0.95, 0.95, 0.9), pitch=slope, cut=1.2, soft=0.03)
        g = lathe([(0.98, -long / 2), (0.98, long / 2)], 14, P['sludge'], (0.75, 0.75, 0.65), 1.0, 0.5, arc=180, start=0); g.t = g.t[:, ::-1]; g.n = -g.n; m.add(g, mat((x, up / 2 + 0.62, -L / 2), 0, 0, 0) @ mat((0, 0, 0), 0, slope - 90) @ mat((0, 0, 0), 0, 0, 0)); 
    m.box((7.4, 0.5, long), (0, up / 2 - 0.62, -L / 2), 'boards', (0.95, 0.95, 0.9), pitch=slope, cut=1.4, soft=0.03); m.wall((7.2, 1.2, long), (0, up / 2 - 0.35, -L / 2), 0, slope); [m.wall((0.24, 1.4, long), (x, up / 2 + 0.42, -L / 2), 0, slope) for x in (-3.5, -1.2, 1.2, 3.5)]
    for x in (-3.5, 3.5): m.mesh(Geo().put([(x - 0.2, 0, 0), (x - 0.2, 0, -L), (x - 0.2, up, -L), (x + 0.2, 0, 0), (x + 0.2, 0, -L), (x + 0.2, up, -L)], np.zeros((6, 3)), np.zeros((6, 2)), [[0, 1, 2], [3, 5, 4], [0, 2, 5], [0, 5, 3]])); g = Geo(); k = 1 if x > 0 else -1; q = np.array([(x + k * 0.2, 0, 0), (x + k * 0.2, 0, -L), (x + k * 0.2, up, -L)]); g.put(q, np.tile([k, 0, 0.0], (3, 1)), q[:, [2, 1]] * 0.4, [[0, 1, 2]] if k > 0 else [[0, 2, 1]], P['boards'], (0.95, 0.95, 0.9)); m.add(g)
    # the house on top that they pour into
    m.box((8.6, up + 0.2, 5.2), (0, up / 2 - 0.1, -L - 2.6), 'boards', (0.96, 0.95, 0.9), cut=1.3, soft=0.04, solid=True); m.box((8.2, 3.0, 4.8), (0, up + 1.6, -L - 2.6), 'sheet', (0.42, 0.58, 0.40), cut=1.2, soft=0.02, solid=True); m.box((9.0, 0.18, 5.6), (0, up + 3.25, -L - 2.6), 'rusty_sheet', (1.4, 1.25, 1.1), cut=1.4, soft=0.03, pitch=-4, k=0.4); m.wall((9.0, 0.2, 5.6), (0, up + 3.25, -L - 2.6), 0, -4)
    for x in (-2.4, 0, 2.4): m.box((1.7, 1.5, 0.05), (x, up + 1.15, -L - 0.20), 'plain', (0.05, 0.045, 0.035), soft=0.003); m.box((1.95, 0.16, 0.14), (x, up + 1.95, -L - 0.17), 'paint', YELLOW, soft=0.01); m.lathe([(0, -0.35), (0.34, -0.35), (0.38, -0.2), (0.38, 0.3), (0.2, 0.42), (0, 0.42)], (x, up + 2.4, -L + 0.25), 'paint', BLUE, 18, pitch=slope - 90 + 180)
    m.box((3.4, 0.10, 0.10), (0, 0.5, 0.35), 'hazard', soft=0.01, k=0.9); m.pipe([(4.2, up * 0.45, -L - 2.6), (6.3, up * 0.45, -L - 2.6), (6.3, -0.4, -L - 2.6)], 0.42, BROWN, flange=1.4); m.pipe([(-4.2, up * 0.6, -L - 3.4), (-6.0, up * 0.6, -L - 3.4), (-6.0, -0.4, -L - 3.4)], 0.36, GREEN, flange=1.4); return m


def screw():
    """One of the three. Turns round its length, which is y here."""
    m = Model('screw'); L = 9.7; m.lathe([(0, -L / 2 - 0.3), (0.10, -L / 2 - 0.3), (0.10, -L / 2), (0.26, -L / 2), (0.26, L / 2), (0.12, L / 2), (0.12, L / 2 + 0.6), (0, L / 2 + 0.6)], page='paint', tint=(0.75, 0.42, 0.12), sides=16)
    n = 150; turns = 8; a = np.linspace(0, turns * math.tau, n); y = np.linspace(-L / 2 + 0.05, L / 2 - 0.05, n); q = np.stack([np.stack([np.cos(a) * r, y, np.sin(a) * r], 1) for r in (0.25, 0.60, 0.94)], 0); m.add(sheet(q, P['worn'], (0.85, 0.50, 0.16), k=0.5, both=True, thick=0.035)); e = q[2] + [0, -0.017, 0]; m.tube(e, 0.024, 'rust', (0.8, 0.7, 0.6), 5); return m


def control():
    """The control house. Its front looks to +z."""
    m = Model('control'); w, d, h = 11.0, 7.6, 4.6; t = (0.78, 0.90, 0.80); m.box((w + 0.5, 0.36, d + 0.5), (0, 0.12, 0), 'boards', cut=1.4, soft=0.03, solid=True); m.wall((w, h, d), (0, 0.3 + h / 2, 0)); y0 = 0.3
    m.box((w, h, 0.2), (0, y0 + h / 2, -d / 2 + 0.1), 'tiles', t, cut=1.1, soft=0.01); [m.box((0.2, h, d), (s * (w / 2 - 0.1), y0 + h / 2, 0), 'tiles', t, cut=1.1, soft=0.01) for s in (-1, 1)]
    for a, b, c, e in ((-5.5, 5.5, 0, 0.9), (-5.5, 5.5, 3.1, h), (-5.5, -4.6, 0.9, 3.1), (-0.7, 0.7, 0.9, 3.1), (4.9, 5.5, 0.9, 3.1)): m.box((b - a, e - c, 0.2), ((a + b) / 2, y0 + (c + e) / 2, d / 2 - 0.1), 'tiles', t, cut=1.1, soft=0.01)
    for x0, x1 in ((-4.6, -0.7), (0.7, 4.9)):
        c, l = (x0 + x1) / 2, x1 - x0; m.box((l, 2.2, 0.03), (c, y0 + 2.0, d / 2 - 0.10), 'plain', (0.08, 0.13, 0.14), gloss=0.12, soft=0.002); [m.box((l + 0.1, 0.09, 0.2), (c, y0 + y, d / 2 - 0.02), 'paint', YELLOW, soft=0.012) for y in (0.9, 3.1)]; [m.box((0.08, 2.2, 0.18), (x0 + l * f, y0 + 2.0, d / 2 - 0.03), 'paint', YELLOW, soft=0.012) for f in (0, 0.333, 0.667, 1)]
    m.box((w + 0.9, 0.34, d + 0.9), (0, y0 + h + 0.12, 0), 'boards', (0.95, 0.95, 0.92), cut=1.4, soft=0.05); m.wall((w + 0.9, 0.36, d + 0.9), (0, y0 + h + 0.12, 0)); m.box((w + 0.94, 0.12, d + 0.94), (0, y0 + h - 0.02, 0), 'paint', TEAL, soft=0.02, cut=2.0)
    m.box((1.2, 2.25, 0.08), (-w / 2 - 0.02, y0 + 1.12, 1.6), 'paint', RED, yaw=90, soft=0.012); m.box((0.5, 0.5, 0.03), (-w / 2 - 0.07, y0 + 1.65, 1.6), 'plain', (0.08, 0.13, 0.14), yaw=90, gloss=0.15, soft=0.004)
    for x, z in ((-3.6, -1.8), (-1.2, -2.0)): m.box((1.5, 0.9, 1.1), (x, y0 + h + 0.74, z), 'paint', (0.75, 0.76, 0.74), soft=0.03, solid=True); m.lathe([(0.4, 0), (0.4, 0.05), (0.08, 0.02), (0, 0.02)], (x, y0 + h + 1.19, z), 'grate', (0.6, 0.6, 0.6), 20)
    m.pipe([(3.8, y0 + h + 0.2, -2.2), (3.8, y0 + h + 2.1, -2.2), (3.8, y0 + h + 2.1, -1.4)], 0.28, GREEN, flange=0); m.pipe([(w / 2 + 0.02, 1.2, -2.0), (w / 2 + 1.5, 1.2, -2.0), (w / 2 + 1.5, -0.4, -2.0)], 0.32, BROWN, flange=1.2)
    for i, x in enumerate((-4.3, -3.4, -2.6)): m.lathe([(0.16, 0), (0.19, 0.0), (0.19, 0.05), (0.165, 0.055)], (x, y0 + 0.55, d / 2 + 0.0), 'paint', DARK, 16, pitch=90); m.lathe([(0.165, 0.02), (0, 0.025)], (x, y0 + 0.55, d / 2 + 0.0), 'plain', WHITE, 16, pitch=90)
    return m


def meter():
    """The Dookie Meter: how much has been delivered today. Origin: ground; the dial looks to +z. The painted dial and the needle are put on by the game."""
    m = Model('meter'); R = 2.45; c = 5.3; g = np.array(TEAL)
    m.box((4.6, 0.6, 2.2), (0, 0.2, 0), 'boards', cut=0.9, soft=0.05, solid=True)
    for x in (-1.75, 1.75): m.beam((x, 0.4, -0.35), (x, c + 2.9, -0.35), 0.30, 0.26, 'worn', g, 0.03); m.wall((0.3, 8, 0.4), (x, 4.2, -0.35)); m.beam((x, 0.5, -0.95), (x, c - 0.5, -0.45), 0.20, 0.18, 'worn', g, 0.025)
    for y in (1.4, c + 2.8): m.beam((-1.9, y, -0.35), (1.9, y, -0.35), 0.26, 0.22, 'worn', g, 0.025)
    m.lathe([(0, -0.30), (R + 0.05, -0.30), (R + 0.22, -0.20), (R + 0.22, 0.26), (R + 0.10, 0.36), (R, 0.30), (R, 0.10), (0, 0.10)], (0, c, 0), 'paint', g * 1.1, 64, pitch=90, k=0.4); m.wall((2 * R, 2 * R, 0.6), (0, c, 0.02))
    for i in range(24): a = i * math.tau / 24; m.lathe([(0.075, 0), (0.06, 0.04), (0, 0.05)], (math.cos(a) * (R + 0.14), c + math.sin(a) * (R + 0.14), 0.34), 'plate', YELLOW, 8, pitch=90)
    m.box((4.4, 0.16, 1.7), (0, c + 3.0, -0.2), 'boards', soft=0.03, solid=True); poop(m, (0, c + 3.06, -0.15), 2.1, 0, crown=False, solid=True)
    # the pipe that feeds it, with a bulb of something at its foot
    m.pipe([(-2.9, 0.0, -0.4), (-2.9, c + 1.2, -0.4), (-2.3, c + 1.2, -0.4)], 0.30, BROWN, flange=2.2); m.pipe([(2.9, 0.0, -0.4), (2.9, c - 1.2, -0.4), (2.3, c - 1.2, -0.4)], 0.30, GREEN, flange=2.2); return m


def needle():
    """Lies along +y from its hub."""
    m = Model('needle'); q = np.array([(-0.10, -0.5, 0.0), (0.10, -0.5, 0), (0.055, 1.75, 0), (0, 2.0, 0), (-0.055, 1.75, 0)]); g = Geo()
    for z, s in ((0.05, 1), (0.0, -1)): p = q + [0, 0, z]; t = [[0, 1, 2], [0, 2, 4], [4, 2, 3]]; g.put(p, np.tile([0, 0, s * 1.0], (5, 1)), p[:, :2], t if s > 0 else [x[::-1] for x in t], P['plain'], (0.055, 0.028, 0.016))
    m.add(g); m.lathe([(0.24, 0), (0.24, 0.08), (0.14, 0.15), (0, 0.17)], page='plate', tint=(1.0, 0.75, 0.25), sides=24, pitch=90); return m


def hopper():
    """The Muncher: whatever is dropped in here counts. A wide mouth at the height of a child's chin. Origin: ground, middle of the mouth; the machine is behind it, towards -z."""
    m = Model('hopper'); a, b, h, t = 1.75, 0.62, 1.10, np.array(ORANGE)
    q = lambda r, y: [np.array(v, float) for v in ((-r, y, -r), (r, y, -r), (r, y, r), (-r, y, r))]
    for i in range(4):
        o, u, lo, lu = q(a, h)[i], q(a, h)[(i + 1) % 4], q(b, 0.12)[i], q(b, 0.12)[(i + 1) % 4]; P0 = np.array([[o * (1 - s) + lo * s, u * (1 - s) + lu * s] for s in np.linspace(0, 1, 4)]); P0 = np.array([[row[0] * (1 - v) + row[1] * v for v in np.linspace(0, 1, 6)] for row in P0]); inn = sheet(P0, P['worn'], t * 0.8, k=0.5); 
        if (inn.n[7] @ np.array([-P0[1, 2][0], 1.0, -P0[1, 2][2]])) < 0: inn.n = -inn.n; inn.t = inn.t[:, ::-1]
        m.add(inn); m.mesh(inn); n = (o + u) / 2; yaw = math.degrees(math.atan2(n[0], n[2])); m.box((2 * a + 0.2, 0.16, 0.16), (n[0], h, n[2]), 'hazard', yaw=yaw, soft=0.03, k=0.9); m.box((2 * a, h, 0.07), (n[0] * 0.98, h / 2, n[2] * 0.98), 'worn', t, yaw=yaw, soft=0.02, cut=0.7); m.wall((2 * a + 0.1, h, 0.14), (n[0], h / 2, n[2]), yaw)
    m.box((1.24, 0.05, 1.24), (0, 0.14, 0), 'plain', BLACK, soft=0.002); 
    for x in (-0.3, 0.3): m.lathe([(0.0, -0.6), (0.24, -0.6), (0.24, 0.6), (0, 0.6)], (x, 0.24, 0), 'rust', (0.9, 0.8, 0.7), 10, pitch=90)
    # behind: the works, with a frame on its roof for the name
    m.box((3.5, 0.98, 0.07), (0, 3.04, -a - 0.17), 'worn', DARK, cut=0.6, soft=0.015, solid=True); [m.beam((x, 2.8, -a - 1.0), (x, 3.4, -a - 0.22), 0.09, 0.09, 'worn', DARK, 0.012) for x in (-1.45, 1.45)]
    m.box((3.4, 2.7, 2.6), (0, 1.35, -a - 1.45), 'paint', TEAL, cut=0.9, soft=0.06, solid=True); m.box((3.5, 0.2, 2.7), (0, 2.75, -a - 1.45), 'paint', DARK, soft=0.04); 
    for x in (-1.0, 0.0, 1.0): m.lathe([(0.30, 0), (0.36, 0.0), (0.36, 0.07), (0.31, 0.08)], (x, 2.05, -a - 0.15), 'paint', DARK, 22, pitch=90); m.lathe([(0.31, 0.02), (0, 0.03)], (x, 2.05, -a - 0.15), 'plain', WHITE, 22, pitch=90); m.box((0.03, 0.22, 0.02), (x + 0.05, 2.12, -a - 0.10), 'plain', RED, roll=-30 + 25 * x, soft=0.004)
    m.lathe([(0.62, 0), (0.62, 0.8), (0.5, 1.0), (0.5, 2.0), (0.68, 2.1), (0.68, 2.25), (0.5, 2.25), (0.4, 2.1)], (0.8, 2.8, -a - 1.9), 'worn', np.array(GREEN), 26); m.drum((0.8, 3.9, -a - 1.9), 0.62, 2.2); m.pipe([(-0.9, 2.6, -a - 1.6), (-0.9, 4.2, -a - 1.6), (-3.2, 4.2, -a - 1.6), (-3.2, -0.4, -a - 1.6)], 0.38, BROWN, flange=1.5); m.pipe([(1.7, 0.9, -a - 1.4), (3.0, 0.9, -a - 1.4), (3.0, -0.4, -a - 1.4)], 0.30, GREEN, flange=1.0); return m


def spout():
    """The Plopper: a bent pipe with a mouth, out of which a poop drops when somebody pulls the lever. Origin: ground below the mouth; the pipe comes from -z."""
    m = Model('spout'); t = np.array(BROWN) * 1.25; m.pipe([(0, -0.4, -2.0), (0, 3.6, -2.0), (0, 3.6, 0.0), (0, 2.75, 0.0)], 0.52, t, flange=1.5, bend=0.95, sides=24); m.lathe([(0.52, 0), (0.80, -0.05), (0.84, 0.06), (0.80, 0.34), (0.54, 0.40)], (0, 2.35, 0), 'paint', t * 0.8, 28); m.lathe([(0.60, 0.38), (0.70, 0.0)], (0, 2.35, 0), 'plain', (0.05, 0.03, 0.02), 24, k=1); m.box((1.7, 0.5, 1.7), (0, 0.15, -2.0), 'boards', soft=0.05, solid=True)
    m.lathe([(1.25, 0), (1.25, 0.05), (1.1, 0.10), (0, 0.10)], (0, 0, 0), 'chequer', (0.8, 0.8, 0.8), 32); m.drum((0, 0.03, 0), 1.25, 0.12)
    m.box((0.34, 1.0, 0.34), (1.35, 0.5, -1.15), 'paint', YELLOW, soft=0.03, solid=True); m.box((0.36, 0.10, 0.36), (1.35, 1.0, -1.15), 'hazard', soft=0.02, k=1.2)
    for x in (-1, 1): m.add(ball(0.20, P['plain'], (1, 1, 1), 0.25, rings=12, sides=18), mat((x * 0.22, 3.95, 0.40))); m.add(ball(0.095, P['plain'], BLACK, 0.2, rings=8, sides=12), mat((x * 0.22 - x * 0.03, 3.93, 0.545)))
    return m


def lever(): m = Model('lever'); m.tube([(0, 0, 0), (0, 0.62, 0)], 0.028, 'plate', GREY, 10); m.add(ball(0.085, P['plain'], RED, 0.3), mat((0, 0.68, 0))); m.lathe([(0, -0.08), (0.09, -0.08), (0.09, 0.08), (0, 0.08)], page='paint', tint=DARK, sides=14, roll=90); return m


def wheel(): m = Model('wheel'); a = np.linspace(0, math.tau, 29); m.add(tube(np.stack([np.cos(a) * 0.34, np.sin(a) * 0.34, a * 0], 1), 0.032, 9, P['paint'], RED, closed=True)); [m.tube([(0, 0, 0.03), (math.cos(q) * 0.33, math.sin(q) * 0.33, 0)], 0.02, 'paint', RED, 7) for q in np.arange(5) * math.tau / 5]; m.lathe([(0, -0.12), (0.07, -0.12), (0.07, 0.05), (0, 0.07)], page='plate', tint=GREY, sides=12, pitch=90); return m


def outfall():
    """The end of the pipe, on the shore. Origin: the mouth's middle; it looks to -x."""
    m = Model('outfall'); r = 1.35; t = np.array(BROWN) * 1.15; m.pipe([(-0.2, 0, 0), (9.0, 0, 0)], r, t, flange=3.0, sides=36, solid=False); m.lathe([(r - 0.16, 0.0), (r + 0.26, 0.0), (r + 0.26, 0.55), (r, 0.55)], (0, 0, 0), 'boards', (0.9, 0.88, 0.8), 36, roll=90, solid=True); m.lathe([(r - 0.10, 3.6), (r - 0.10, 0.0)], (0, 0, 0), 'sludge', (0.35, 0.35, 0.3), 32, roll=-90)
    m.box((2.6, 5.4, 5.6), (2.2, -1.7, 0), 'boards', (0.95, 0.95, 0.9), cut=1.2, soft=0.06); m.wall((2.4, 5.4, 5.6), (2.3, -1.7, 0)); m.wall((1.4, 2.6, 0.3), (0.5, 0, 1.45)); m.wall((1.4, 2.6, 0.3), (0.5, 0, -1.45)); m.drum((0, 0, 0), 0.01, 0.01)
    for z in np.linspace(-1.0, 1.0, 5): m.tube([(0.12, -math.sqrt(max(r * r - z * z, 0)) * 0.92, z), (0.12, math.sqrt(max(r * r - z * z, 0)) * 0.92, z)], 0.04, 'rust', sides=8)
    m.wall((0.12, 2.5, 2.5), (0.12, 0, 0)); g = sheet(np.array([[(-0.05 - 0.55 * math.sin(s * 1.5), -r * 0.80 - s * 2.6, z * (0.75 - 0.18 * s)) for z in np.linspace(-1, 1, 9)] for s in np.linspace(0, 1, 8)]), P['sludge'], (1.0, 1.0, 0.9), k=0.6, both=True); m.add(g)
    # what stands in the mouth, thick as custard
    u = np.linspace(-1, 1, 13); q = np.array([[(x, -r * 0.30 + 0.05 * math.sin(v * 5 + x * 3) - 0.28 * max(0.25 - x, 0) ** 1.6, v * (math.sqrt(r * r - (r * 0.30) ** 2) - 0.10)) for v in u] for x in (3.0, 1.6, 0.6, 0.2, -0.05, -0.32)]); g = sheet(q, P['sludge'], (1.0, 1.0, 0.92), k=0.6, gloss=0.75); m.add(g if g.n[:, 1].mean() > 0 else sheet(q[::-1], P['sludge'], (1.0, 1.0, 0.92), k=0.6, gloss=0.75)); s = np.linspace(0, 1, 12); q = np.array([[(-0.32 - 0.62 * math.sin(t * 1.35), -r * 0.30 - 0.10 - t * 3.0 - 0.06 * math.sin(t * 9 + v * 6), v * (1.16 - 0.35 * t + 0.10 * math.sin(t * 7 + v * 3))) for v in u] for t in s]); g = sheet(q, P['sludge'], (1.0, 1.0, 0.92), k=0.6, gloss=0.75, both=True, thick=0.10); m.add(g); return m


def stream():
    """What runs from the end of the pipe over the beach into the sea. It lies where the ground lies, so its origin is the world's."""
    from layout import height
    m = Model('stream'); r = np.random.default_rng(3); xs = np.arange(-557.6, -575.0, -0.35); u = np.linspace(-1, 1, 11); rows = []; end = None
    for i, x in enumerate(xs):
        t = i * 0.35; mid = -140 + 0.55 * math.sin(t * 0.55) + 0.25 * math.sin(t * 1.3 + 1); w = 0.95 + 0.10 * t + 0.16 * math.sin(t * 1.9) + 0.10 * math.sin(t * 3.7 + 2); row = []
        for v in u: z = mid + v * w; row.append((x, max(height(x, z), -2.9) + (0.075 * (1 - v * v) + 0.02 * math.sin(t * 5 + v * 4) * (1 - v * v) - 0.05 * abs(v) ** 5), z))
        rows.append(row)
        if height(x, mid) < -2.85: break
    q = np.array(rows); g = sheet(q, P['sludge'], (1.0, 1.0, 0.92), k=0.55, gloss=0.6); m.add(g if g.n[:, 1].mean() > 0 else sheet(q[::-1], P['sludge'], (1.0, 1.0, 0.92), k=0.55, gloss=0.6)); return m


def king():
    """King Dookie. He bounces."""
    m = Model('king'); poop(m, (0, 0.30, 0), 5.2, 0, True, True, True); m.lathe([(0, -0.3), (3.5, -0.3), (3.5, 0.22), (3.4, 0.32), (0, 0.34)], page='tiles', tint=(0.9, 0.95, 0.9), sides=48, k=0.6); m.drum((0, 0.02, 0), 3.5, 0.6); return m


def trestle():
    """Carries a pipe over people's heads. Origin: ground; the pipe lies along z at 4.2 m."""
    m = Model('trestle'); 
    for x in (-0.75, 0.75): m.beam((x, 0, 0), (x * 0.7, 3.55, 0), 0.16, 0.16, 'worn', TEAL, 0.018, True); m.box((0.5, 0.25, 0.5), (x, 0.05, 0), 'boards', soft=0.03)
    m.beam((-0.9, 3.62, 0), (0.9, 3.62, 0), 0.18, 0.2, 'worn', TEAL, 0.018); m.tube([(-0.68, 0.9, 0), (0.55, 3.3, 0)], 0.03, 'worn', TEAL, 7); m.tube([(0.68, 0.9, 0), (-0.55, 3.3, 0)], 0.03, 'worn', TEAL, 7); return m


ALL = {f.__name__: f for f in (stream, clarifier, skimmer, eggs, basin, headworks, screw, control, meter, needle, hopper, spout, lever, wheel, outfall, king, trestle)}
if __name__ == '__main__':
    for n in (sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ALL): ALL[n]().out(floor=None if n in ('screw', 'needle', 'lever', 'wheel', 'outfall', 'skimmer', 'stream') else 0.0)
