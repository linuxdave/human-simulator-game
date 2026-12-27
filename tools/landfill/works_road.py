"""The way in: the old truck bridge, the gate, the weighbridge with its house, skips, fences, lamps and gas vents.
Blender -b --factory-startup -P tools/landfill/works_road.py [-- name ...]"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import *

LONG, DECK = 54.0, 3.262          # the bridge: from the quay at z -290 to the shore at z -236


def bridge():
    """Origin: under the middle of the deck at height 0. North is -z."""
    m = Model('bridge'); h = LONG / 2; g = np.array(GREEN) * 1.15
    m.box((10.9, 0.34, LONG), (0, DECK - 0.17, 0), 'asphalt', (1.0, 1.0, 1.0), cut=1.3, soft=0.02, k=0.28); m.wall((12.4, 0.6, LONG), (0, DECK - 0.3, 0))
    for z in np.linspace(-h + 9, h - 9, 5): m.box((10.7, 0.012, 0.16), (0, DECK + 0.004, z), 'plate', (0.45, 0.42, 0.40), soft=0.002)
    for x in (-1, 1): m.box((0.62, 0.26, LONG), (x * 5.32, DECK + 0.05, 0), 'floor', (0.92, 0.9, 0.86), cut=1.5, soft=0.03); m.wall((0.62, 0.3, LONG), (x * 5.32, DECK + 0.03, 0)); m.box((0.012, 0.22, LONG - 0.4), (x * 5.005, DECK + 0.05, 0), 'hazard', (1, 1, 1), k=0.8, soft=0.001)
    for x in (-3.9, -1.3, 1.3, 3.9): m.beam((x, DECK - 0.85, -h), (x, DECK - 0.85, h), 1.0, 0.42, 'worn', g, 0.05)
    n = 9; w = LONG / n; lo, hi = DECK + 0.05, DECK + 3.0
    for x in (-5.95, 5.95):
        m.beam((x, lo - 0.1, -h), (x, lo - 0.1, h), 0.42, 0.34, 'worn', g, 0.04); m.beam((x, hi, -h + w), (x, hi, h - w), 0.40, 0.36, 'worn', g, 0.04); node = lambda i: -h + i * w
        for i in range(n):
            up = i % 2 == 0; a = (x, lo if up else hi, node(i)); b = (x, hi if up else lo, node(i + 1))
            if i == n - 1 and up: a, b = (x, hi, node(i)), (x, lo, node(i + 1))
            m.beam(a, b, 0.30, 0.26, 'worn', g, 0.03)
        for i in range(1, n): m.beam((x, lo, node(i)), (x, hi, node(i)), 0.20, 0.22, 'worn', g, 0.025)
        for i in range(1, n):
            for y, s in ((lo + 0.12, 0.8), (hi - 0.1, 0.9)):
                for e in (-1, 1):
                    m.box((0.022, 0.62 * s, 0.86 * s), (x + e * 0.15, y, node(i)), 'worn', g * 0.94, soft=0.004)
                    for q in range(6): m.lathe([(0.03, 0), (0.024, 0.016), (0, 0.022)], (x + e * 0.16, y - 0.18 * s + 0.36 * s * (q % 2), node(i) + (q // 2 - 1) * 0.27 * s), 'rust', (0.8, 0.7, 0.6), 7, roll=-90 * e)
        s = -1 if x > 0 else 1; r = x + s * 0.42
        m.box((0.05, 0.31, LONG - 0.3), (r, DECK + 0.62, 0), 'plate', (0.82, 0.82, 0.80), soft=0.02, cut=3.0)
        for y in (-0.09, 0.09): m.tube([(r + s * 0.045, DECK + 0.62 + y, -h + 0.15), (r + s * 0.045, DECK + 0.62 + y, h - 0.15)], 0.042, 'plate', (0.85, 0.85, 0.83), 8)
        m.tube([(r, DECK + 1.12, -h + 0.1), (r, DECK + 1.12, h - 0.1)], 0.035, 'paint', YELLOW, 8); m.wall((0.16, 1.2, LONG), (r, DECK + 0.6, 0))
        for z in np.arange(-h + 0.6, h, 2.2): m.box((0.09, 1.16, 0.07), (r + s * -0.03, DECK + 0.58, z), 'worn', np.array(YELLOW) * 0.8, soft=0.006)
    for i in range(1, n, 2):          # over one's head
        z = -h + i * w
        if 0 < i < n: m.beam((-5.95, hi + 2.3, z), (5.95, hi + 2.3, z), 0.26, 0.22, 'worn', g, 0.03); [m.beam((x, hi + 0.1, z), (x, hi + 2.35, z), 0.24, 0.24, 'worn', g, 0.03) for x in (-5.95, 5.95)]; [m.beam((x, hi + 1.4, z), (x * 0.78, hi + 2.25, z), 0.14, 0.14, 'worn', g, 0.02) for x in (-5.95, 5.95)]
    for z in (-13.0, 1.0, 15.0):
        for x in (-3.4, 3.4): m.lathe([(0, -13), (0.75, -13), (0.75, DECK - 1.95), (0.98, DECK - 1.75), (0.98, DECK - 1.5), (0, DECK - 1.5)], (x, 0, z), 'boards', (0.92, 0.92, 0.88), 20); m.drum((x, -5.0, z), 0.78, 15.5)
        m.box((9.6, 0.62, 1.5), (0, DECK - 1.62, z), 'boards', (0.95, 0.95, 0.92), cut=1.6, soft=0.04, solid=True)
    # where it comes to rest on the dump's side, and the patch of asphalt on the city's
    m.box((13.6, 4.4, 2.6), (0, DECK - 2.215, h + 0.2), 'boards', (0.95, 0.95, 0.92), cut=1.4, soft=0.05); m.wall((13.6, 4.4, 2.6), (0, DECK - 2.215, h + 0.2))
    for x in (-1, 1): m.box((0.55, 3.2, 6.4), (x * 6.9, DECK - 1.0, h + 3.9), 'boards', (0.95, 0.95, 0.92), cut=1.4, soft=0.04, solid=True, yaw=x * 14)
    m.box((13.0, 0.10, 8.1), (0, 3.257, -h - 3.98), 'asphalt', (1.05, 1.05, 1.05), cut=1.6, soft=0.01, k=0.28); m.wall((13.0, 0.10, 8.1), (0, 3.257, -h - 3.98)); return m


def gate():
    """Two pillars and a truss over the road, a hut and a boom that nobody has lowered in years. Origin: middle of the road, ground."""
    m = Model('gate'); g = np.array(OLIVE) * 1.1
    for x in (-7.2, 7.2):
        m.box((1.5, 1.3, 1.5), (x, 0.60, 0), 'boards', (1, 1, 0.96), cut=0.6, soft=0.05, solid=True); m.wall((0.9, 6.2, 0.9), (x, 3.8, 0))
        for a in (-0.36, 0.36):
            for b in (-0.36, 0.36): m.beam((x + a, 1.2, b), (x + a, 6.9, b), 0.14, 0.14, 'worn', g, 0.02)
        for i in range(6):
            y = 1.35 + i * 0.92
            for s in (-1, 1): m.tube([(x - 0.36, y, s * 0.36), (x + 0.36, y + 0.85, s * 0.36)], 0.028, 'worn', g, 6); m.tube([(x + s * 0.36, y, -0.36), (x + s * 0.36, y + 0.85, 0.36)], 0.028, 'worn', g, 6)
    for y in (5.7, 7.3):
        for z in (-0.42, 0.42): m.beam((-7.6, y, z), (7.6, y, z), 0.18, 0.16, 'worn', g, 0.02)
    for i in range(12):
        x = -7.0 + i * 1.167
        for z in (-0.42, 0.42): m.tube([(x, 5.7 if i % 2 else 7.3, z), (x + 1.167, 7.3 if i % 2 else 5.7, z)], 0.035, 'worn', g, 6)
    m.box((10.4, 2.35, 0.09), (0, 6.55, 0.62), 'planks', (0.75, 0.72, 0.68), turn=True, soft=0.01, cut=1.2); m.box((10.4, 2.35, 0.09), (0, 6.55, -0.62), 'planks', (0.75, 0.72, 0.68), turn=True, soft=0.01, cut=1.2)
    for x in (-4.6, -1.5, 1.5, 4.6):
        for s in (-1, 1): m.tube([(x, 7.75, s * 0.66), (x, 8.05, s * 0.8), (x, 8.05, s * 1.35), (x, 7.9, s * 1.45)], 0.022, 'paint', DARK, 7); m.lathe([(0.02, 0.16), (0.06, 0.14), (0.20, 0.0), (0.185, 0.0), (0.05, 0.12)], (x, 7.76, s * 1.45), 'paint', GREEN, 16)
    # the hut
    c = (5.6, 0, -4.6); m.box((2.3, 0.25, 2.3), (c[0], 0.10, c[2]), 'floor', solid=True, soft=0.03); 
    for s in (-1, 1): m.box((0.08, 2.4, 2.0), (c[0] + s * 1.0, 1.42, c[2]), 'sheet', CREAM, cut=0.5, soft=0.01)
    m.box((2.0, 2.4, 0.08), (c[0], 1.42, c[2] - 1.0), 'sheet', CREAM, cut=0.5, soft=0.01); m.box((2.0, 1.0, 0.08), (c[0], 0.72, c[2] + 1.0), 'sheet', CREAM, cut=0.5, soft=0.01); m.box((2.0, 0.35, 0.08), (c[0], 2.45, c[2] + 1.0), 'sheet', CREAM, soft=0.01); m.box((1.84, 1.1, 0.02), (c[0], 1.75, c[2] + 1.0), 'plain', (0.10, 0.14, 0.16), gloss=0.2, soft=0.002); m.box((2.7, 0.12, 2.7), (c[0], 2.72, c[2] + 0.1), 'rusty_sheet', (1.3, 1.2, 1.1), soft=0.02, roll=3); m.wall((2.1, 2.7, 2.1), (c[0], 1.4, c[2])); m.box((0.9, 0.05, 0.4), (c[0], 1.18, c[2] + 1.2), 'planks', soft=0.01)
    m.box((0.42, 1.05, 0.42), (5.4, 0.52, -1.9), 'paint', YELLOW, soft=0.03, solid=True); T = mat((5.4, 1.0, -1.68), 0, 0, -72)
    for i in range(9): m.add(box((0.62, 0.12, 0.06), 0.008, P['paint'], RED if i % 2 else WHITE), T @ mat((-0.3 - i * 0.62, 0, 0)))
    m.add(box((0.7, 0.34, 0.16), 0.02, P['rust']), T @ mat((0.5, 0, 0))); return m


def weigh():
    """The weighbridge: a steel plate that trucks (and everybody else) drive on. Origin: its middle, on the ground; long in z."""
    m = Model('weigh'); m.box((3.9, 0.13, 13.0), (0, 0.06, 0), 'chequer', (0.80, 0.80, 0.82), cut=1.0, soft=0.012, k=0.55); m.wall((3.9, 0.2, 13.0), (0, 0.025, 0))
    for s in (-1, 1): m.box((0.24, 0.15, 13.0), (s * 1.98, 0.065, 0), 'hazard', k=0.9, soft=0.012); m.box((4.2, 0.03, 1.9), (0, 0.055, s * 7.38), 'chequer', (0.62, 0.60, 0.58), pitch=s * 3.9, soft=0.006); m.wall((4.2, 0.03, 1.9), (0, 0.052, s * 7.38), 0, s * 3.9)
    for z in (-4.35, 0, 4.35): m.box((3.6, 0.014, 0.05), (0, 0.126, z), 'plain', DARK, soft=0.001)
    for z, x in ((-7.6, -2.5), (7.6, -2.5)):
        m.tube([(x, 0, z), (x, 2.5, z)], 0.05, 'paint', GREY, 10, True); m.box((0.30, 0.74, 0.22), (x, 2.8, z), 'paint', DARK, soft=0.02); d = 1 if z > 0 else -1
        for y, c in ((2.98, RED), (2.64, (0.1, 0.65, 0.2))): m.lathe([(0.10, 0), (0.12, 0.0), (0.12, 0.09), (0.105, 0.09)], (x, y, z + d * 0.10), 'paint', DARK, 16, pitch=90 * d); m.lathe([(0.10, 0.0), (0.07, 0.03), (0, 0.04)], (x, y, z + d * 0.10), 'plain', c, 16, pitch=90 * d, gloss=0.3)
    return m


def scale_house():
    """Where they weigh what comes in. Origin: ground; its window looks to -x (the road)."""
    m = Model('scale_house'); w, l, h = 3.6, 7.6, 2.9; f = 0.62; g = (0.72, 0.80, 0.66)
    m.box((w + 0.5, f, l + 0.5), (0, f / 2, 0), 'boards', cut=0.9, soft=0.04, solid=True); m.wall((w, h + 0.4, l), (0, f + h / 2, 0))
    for z0, z1, y0, y1 in ((-l / 2, l / 2, 0, 0.95), (-l / 2, l / 2, 2.15, h), (-l / 2, -l / 2 + 0.6, 0.95, 2.15), (l / 2 - 0.6, l / 2, 0.95, 2.15), (-0.1, 0.1, 0.95, 2.15)): m.box((0.10, y1 - y0, z1 - z0), (-w / 2, f + (y0 + y1) / 2, (z0 + z1) / 2), 'sheet', g, cut=0.8, soft=0.006)
    m.box((0.10, h, l), (w / 2, f + h / 2, 0), 'sheet', g, cut=0.8, soft=0.006); [m.box((w, h, 0.10), (0, f + h / 2, s * l / 2), 'sheet', g, cut=0.8, soft=0.006) for s in (-1, 1)]
    for z in (-1.66, 1.66): m.box((0.03, 1.2, 3.0), (-w / 2 + 0.02, f + 1.55, z), 'plain', (0.09, 0.13, 0.15), gloss=0.15, soft=0.002); [m.box((0.14, 0.07, 3.1), (-w / 2 - 0.02, f + y, z), 'paint', WHITE, soft=0.01) for y in (0.93, 2.17)]; [m.box((0.14, 1.24, 0.07), (-w / 2 - 0.02, f + 1.55, z + q), 'paint', WHITE, soft=0.01) for q in (-1.52, 0, 1.52)]
    m.box((w + 1.2, 0.16, l + 1.0), (-0.1, f + h + 0.16, 0), 'rusty_sheet', (1.5, 1.35, 1.2), cut=1.2, soft=0.02, roll=4, k=0.4); m.box((w + 1.24, 0.22, 0.05), (-0.1, f + h + 0.14, l / 2 + 0.52), 'paint', GREEN, roll=4, soft=0.01); m.box((w + 1.24, 0.22, 0.05), (-0.1, f + h + 0.14, -l / 2 - 0.52), 'paint', GREEN, roll=4, soft=0.01); m.wall((w + 1.2, 0.2, l + 1.0), (-0.1, f + h + 0.14, 0), 0, 0, 4)
    m.box((0.95, 2.05, 0.06), (0.7, f + 1.03, l / 2 + 0.05), 'paint', RED, soft=0.01); m.lathe([(0.03, 0), (0.035, 0.05), (0, 0.06)], (0.36, f + 1.0, l / 2 + 0.08), 'plate', YELLOW, 10, pitch=90); m.box((1.7, 0.08, 1.5), (0.7, f - 0.04, l / 2 + 0.98), 'grate', soft=0.01, solid=True); m.stairs((0.7, 0, l / 2 + 2.85), 180, 1.3, f, 1.15, 3)
    m.railing([(-0.12, f, l / 2 + 0.3), (-0.12, f, l / 2 + 1.7)], 1.0, 1.4); m.railing([(1.52, f, l / 2 + 0.3), (1.52, f, l / 2 + 1.7)], 1.0, 1.4)
    m.box((0.16, 0.86, 3.3), (-w / 2 - 0.62, f + h + 0.72, 0), 'paint', DARK, soft=0.03); [m.tube([(-w / 2 - 0.55, f + h + 0.1, z), (-w / 2 - 0.55, f + h + 0.5, z)], 0.035, 'paint', DARK, 8) for z in (-1.2, 1.2)]          # the big number goes on this
    m.box((0.85, 0.62, 0.34), (w / 2 + 0.24, f + 1.9, -2.2), 'paint', (0.80, 0.80, 0.76), soft=0.02); m.lathe([(0.24, 0), (0.24, 0.03), (0.05, 0.02), (0, 0.02)], (w / 2 + 0.41, f + 1.9, -2.2), 'grate', (0.6, 0.6, 0.6), 18, roll=-90); m.tube([(1.2, f + h, -2.8), (1.2, f + h + 2.4, -2.8)], 0.02, 'plate', GREY, 6); [m.tube([(0.95, f + h + 1.4 + i * 0.25, -2.8), (1.45, f + h + 1.4 + i * 0.25, -2.8)], 0.008, 'plate', GREY, 5) for i in range(4)]; m.tube([(w / 2 + 0.08, f + h, 3.2), (w / 2 + 0.08, 0.05, 3.2)], 0.05, 'plate', (0.7, 0.7, 0.68), 8)
    return m


def skip(name, tint, full=False):
    """An open container; one can climb in over the low end and out again."""
    m = Model(name); l, w, h = 5.6, 2.4, 1.55; t = np.array(tint)
    for s in (-1, 1):
        m.box((0.05, h, l), (s * w / 2, 0.16 + h / 2, 0), 'container', t, cut=0.7, soft=0.006, k=0.6); m.wall((0.1, h, l), (s * w / 2, 0.16 + h / 2, 0)); m.box((0.13, 0.12, l + 0.1), (s * w / 2, 0.16 + h, 0), 'worn', t * 0.9, soft=0.015)
        for z in np.linspace(-l / 2 + 0.4, l / 2 - 0.4, 7): m.box((0.09, h - 0.05, 0.10), (s * (w / 2 + 0.05), 0.16 + h / 2, z), 'worn', t * 0.92, soft=0.01)
        for z in (-l / 2 + 0.5, l / 2 - 0.5): m.lathe([(0.0, -0.06), (0.12, -0.06), (0.12, 0.06), (0, 0.06)], (s * 0.8, 0.12, z), 'rust', sides=12, roll=90)
    m.box((w, 0.06, l), (0, 0.17, 0), 'rust', (0.8, 0.75, 0.7), cut=0.8, soft=0.006); m.wall((w, 0.16, l), (0, 0.12, 0)); m.box((w, h, 0.05), (0, 0.16 + h / 2, -l / 2), 'container', t, cut=0.7, soft=0.006, k=0.6); m.wall((w, h, 0.1), (0, 0.16 + h / 2, -l / 2)); m.box((w, 0.62, 0.05), (0, 0.47, l / 2), 'container', t, soft=0.006, k=0.6); m.wall((w, 0.62, 0.1), (0, 0.47, l / 2)); m.box((w + 0.1, 0.10, 0.12), (0, 0.80, l / 2), 'worn', t * 0.9, soft=0.015); m.tube([(-0.3, 1.1, -l / 2 - 0.05), (-0.3, 1.25, -l / 2 - 0.22), (0.3, 1.25, -l / 2 - 0.22), (0.3, 1.1, -l / 2 - 0.05)], 0.03, 'rust', sides=8)
    m.box((w - 0.4, 0.36, 0.012), (0, 1.0, -l / 2 - 0.032), 'hazard', k=1.0, soft=0.001); return m


def fence():
    """Four metres of fence, without the net, which has a shader of its own."""
    m = Model('fence'); 
    for z in (-2, 2): m.tube([(0, -0.4, z), (0, 2.3, z), (0.16, 2.62, z)], 0.038, 'worn', GREY, 9); m.lathe([(0, 0), (0.17, 0), (0.13, 0.12), (0, 0.13)], (0, -0.04, z), 'floor', sides=12)
    for y in (0.08, 2.26): m.tube([(0, y, -2), (0, y, 2)], 0.022, 'worn', GREY, 7)
    for i in range(3):
        a = np.linspace(-2, 2, 9); m.tube([(0.05 + i * 0.045, 2.40 + i * 0.09 - 0.02 * math.cos(z * math.pi / 4), z) for z in a], 0.007, 'rust', (0.9, 0.85, 0.8), 4)
    m.wall((0.08, 2.4, 4.0), (0, 1.15, 0)); return m


def vent():
    """Lets out what a hill of rubbish has to let out. A little flame burns on top."""
    m = Model('vent'); m.lathe([(0, -0.5), (0.42, -0.5), (0.38, 0.10), (0, 0.12)], page='floor', sides=16); m.tube([(0, 0, 0), (0, 1.7, 0)], 0.11, 'paint', YELLOW, 14); m.tube([(0, 1.7, 0), (0, 1.95, 0)], 0.16, 'rust', sides=14, caps=False); m.tube([(0, 1.95, 0), (0, 1.7, 0)], 0.135, 'plain', BLACK, 14, caps=False)
    for y in (0.35, 0.75, 1.15): m.tube([(0, y, 0), (0, y + 0.16, 0)], 0.1125, 'paint', DARK, 14, caps=False)
    m.lathe([(0.02, 0), (0.11, 0), (0.11, 0.03), (0.02, 0.03)], (0.17, 1.35, 0), 'paint', RED, 16, roll=-90); m.tube([(0.08, 1.35, 0), (0.19, 1.35, 0)], 0.025, 'plate', GREY, 8); m.drum((0, 0.95, 0), 0.17, 2.0); return m


def lamp():
    m = Model('lamp'); m.lathe([(0, -0.3), (0.26, -0.3), (0.24, 0.22), (0.10, 0.26), (0, 0.26)], page='floor', sides=14); m.tube([(0, 0.2, 0), (0, 5.6, 0), (0, 6.05, 0.12), (0, 6.3, 0.5), (0, 6.36, 1.1)], [0.085, 0.062, 0.055, 0.05, 0.045], 'worn', (0.62, 0.68, 0.62), 10); m.box((0.30, 0.13, 0.62), (0, 6.34, 1.35), 'paint', (0.45, 0.48, 0.45), soft=0.04); m.box((0.22, 0.02, 0.46), (0, 6.27, 1.36), 'plain', (1.0, 0.93, 0.75), gloss=0.4, soft=0.004); m.box((0.2, 0.42, 0.12), (0, 1.1, 0.10), 'paint', GREY, soft=0.015); m.drum((0, 3.0, 0), 0.10, 6.0); return m


def post():
    """Holds up a signboard: two posts and a rail. The board itself is painted by the game's sign painter."""
    m = Model('post')
    for x in (-1, 1): m.box((0.11, 2.6, 0.11), (x * 0.75, 1.2, -0.07), 'planks', (0.8, 0.76, 0.7), soft=0.01, k=0.9); m.wall((0.12, 2.5, 0.12), (x * 0.75, 1.25, -0.07))
    m.box((1.9, 0.09, 0.05), (0, 2.38, -0.03), 'planks', (0.75, 0.7, 0.65), turn=True, soft=0.006); m.box((1.9, 0.09, 0.05), (0, 1.35, -0.03), 'planks', (0.75, 0.7, 0.65), turn=True, soft=0.006); return m


def throne():
    """The golden one, on top of it all. Origin: ground; looks to +z."""
    from own import toilet, roll
    m = Model('throne'); gold = (1.0, 0.70, 0.16)
    for i, (r, h) in enumerate(((2.6, 0.24), (2.0, 0.48), (1.45, 0.72))): m.lathe([(r, h - 0.5), (r, h - 0.03), (r - 0.03, h), (0, h)], page='tiles' if i else 'boards', tint=(1, 1, 1) if i else (1, 0.98, 0.92), sides=40, k=0.6); m.drum((0, h - 0.3, 0), r, 0.6)
    t = toilet(lid=True); t.page[:] = P['plate']; t.c[:] = gold; t.gloss[:] = 0.35; t.uv *= 0.3; T = mat((0, 0.72, -0.1), k=1.6); m.add(t, T); m.wall((0.66, 0.66, 0.9), (0, 1.02, 0.0)); m.wall((0.72, 1.4, 0.34), (0, 1.45, -0.50))
    for x in (-1, 1): m.tube([(x * 1.02, 0.7, -0.45), (x * 1.02, 2.9, -0.45)], 0.05, 'plate', gold, 12, gloss=0.35); m.lathe([(0.10, 0), (0.13, 0.05), (0.09, 0.16), (0.0, 0.28)], (x * 1.02, 2.9, -0.45), 'plate', gold, 14, gloss=0.35); m.drum((x * 1.02, 1.8, -0.45), 0.06, 2.2)
    a = np.linspace(0, math.pi, 13); m.tube([(1.02 * math.cos(q), 2.75 + 0.55 * math.sin(q), -0.45) for q in a], 0.045, 'plate', gold, 10, gloss=0.35); m.tube([(1.0, 1.55, -0.15), (1.0, 1.55, 0.18)], 0.018, 'plate', gold, 8); m.tube([(0.98, 1.55, -0.45), (0.98, 1.55, -0.12)], 0.02, 'plate', gold, 8); m.lathe([(0.03, -0.09), (0.12, -0.09), (0.12, 0.09), (0.03, 0.09), (0.03, -0.09)], (1.0, 1.55, 0.05), 'plain', WHITE, 20, pitch=90, gloss=1.4); return m


def clip(poly, n, c):
    """The part of a flat shape on one side of a line."""
    out = []
    for a, b in zip(poly, poly[1:] + poly[:1]):
        da, db = np.dot(a, n) - c, np.dot(b, n) - c
        if da >= 0: out.append(a)
        if (da >= 0) != (db >= 0): out.append(a + (b - a) * da / (da - db))
    return out


def plate(m, poly, y=0.0, tilt=(0.0, 0.0), page='floor', tint=(1, 1, 1), deep=0.13, soft=0.022):
    """A flat piece of concrete with a worn edge, from an outline (x, z)."""
    q = np.array(poly); c = q.mean(0); g = Geo(); n = len(q); area = sum(q[i][0] * q[(i + 1) % n][1] - q[(i + 1) % n][0] * q[i][1] for i in range(n)); q = q if area < 0 else q[::-1]; inn = c + (q - c) * (1 - soft * 2 / np.maximum(np.linalg.norm(q - c, axis=1, keepdims=True), 0.2)); h = lambda v: y + tilt[0] * (v[:, 0] - c[0]) + tilt[1] * (v[:, 1] - c[1]); up = np.array([-tilt[0], 1, -tilt[1]]); up /= np.linalg.norm(up)
    top = np.column_stack([inn[:, 0], h(inn), inn[:, 1]]); g.put(top, np.tile(up, (n, 1)), inn * 0.42, [[0, i, i + 1] for i in range(1, n - 1)], P[page], tint)
    for i in range(n):
        j = (i + 1) % n; e = q[j] - q[i]; o = np.array([-e[1], 0, e[0]]); o = o / max(np.linalg.norm(o), 1e-6); o = o if o[0] * (q[i][0] - c[0]) + o[2] * (q[i][1] - c[1]) > 0 else -o; a, b = q[i], q[j]; lo = [np.array([a[0], h(a[None])[0] - soft, a[1]]), np.array([b[0], h(b[None])[0] - soft, b[1]])]; k = (o + up) / np.linalg.norm(o + up)
        g.put([top[i], top[j], lo[1], lo[0]], np.tile(k, (4, 1)), np.array([inn[i], inn[j], b, a]) * 0.42, quadface(top[i], top[j], lo[1], lo[0], k), P[page], np.array(tint) * 0.85); d = np.array([0, -deep, 0]); g.put([lo[0], lo[1], lo[1] + d, lo[0] + d], np.tile(o, (4, 1)), np.array([a, b, b + 0.1, a + 0.1]) * 0.42, quadface(lo[0], lo[1], lo[1] + d, lo[0] + d, o), P[page], np.array(tint) * 0.7)
    m.add(g); return m


def quadface(a, b, c, d, n): f = np.cross(np.array(b) - a, np.array(c) - a); return [[0, 1, 2], [0, 2, 3]] if np.dot(f, n) > 0 else [[0, 2, 1], [0, 3, 2]]


def slab(kind):
    m = Model('slab_' + kind); r = np.random.default_rng(ord(kind)); s = 1.965; sq = [np.array(v, float) for v in ((-s, -s), (s, -s), (s, s), (-s, s))]
    if kind == 'a': return plate(m, sq)
    if kind == 'b':
        parts = [sq]
        for ang, off in ((0.5, 0.25), (1.9, -0.45), (2.75, 0.9)):
            nxt = []; nn = np.array([math.cos(ang), math.sin(ang)])
            for p in parts:
                u, v = clip(p, nn, off + 0.012), clip(p, -nn, -off + 0.012)
                if len(u) > 2 and len(v) > 2 and r.random() < 0.95: nxt += [u, v]
                else: nxt.append(p)
            parts = nxt
        for p in parts:
            a = 0.5 * abs(sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p))))
            if a > 0.35: plate(m, p, r.uniform(-0.010, 0.0), r.normal(0, 0.004, 2), tint=np.ones(3) * r.uniform(0.86, 1.0))
        return m
    for x0, x1, z0, z1 in ((-s, s, -s, -0.55), (-s, s, 0.55, s), (-s, -0.55, -0.55, 0.55), (0.55, s, -0.55, 0.55)): plate(m, [np.array(v, float) for v in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))], soft=0.008)
    m.box((1.06, 0.03, 1.06), (0, -0.06, 0), 'plain', BLACK, soft=0.002); m.box((1.08, 0.05, 1.08), (0, -0.026, 0), 'grate', (0.9, 0.9, 0.9), soft=0.006, k=1.3); return m


def slab_a(): return slab('a')
def slab_b(): return slab('b')
def slab_c(): return slab('c')


ALL = {'slab_a': slab_a, 'slab_b': slab_b, 'slab_c': slab_c, 'bridge': lambda: bridge(), 'gate': gate, 'weigh': weigh, 'scale_house': scale_house, 'skip_blue': lambda: skip('skip_blue', BLUE), 'skip_green': lambda: skip('skip_green', GREEN), 'skip_yellow': lambda: skip('skip_yellow', YELLOW), 'skip_red': lambda: skip('skip_red', RED), 'fence': fence, 'vent': vent, 'lamp': lamp, 'post': post, 'throne': throne}
if __name__ == '__main__':
    for n in (sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ALL): ALL[n]().out(floor=None if n == 'bridge' else 0.0)
