"""The drawbridge of New Nibbling: a leaf with its tail and counterweight, the pier it turns on, the keeper's cabin, the gates and the lamps.
Everything but the leaf stands in the frame of its hinge: x to the right for whoever drives to the city, y up from the road, z back from the channel; the far side is the same turned round.
Blender -b --factory-startup -P tools/drive/bascule.py -- [name ...], then tools/drive/pack.gd"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *

GX = 6.66                     # the middle of the big girders, beside the road
TAIL, DEEP_, HEAD = 4.9, -1.9, 1.10
BED = -17.0                   # so far down goes a pier, from the road
WET = SEA - 4.2               # the sea, from the road
TILT = 78.0                   # as far as it opens
ALFA = os.path.join(FONTS, 'alfaslabone', 'AlfaSlabOne-Regular.ttf'); BEBAS = os.path.join(FONTS, 'bebasneue', 'BebasNeue-Regular.ttf'); BLACK_OPS = os.path.join(FONTS, 'blackopsone', next((f for f in os.listdir(os.path.join(FONTS, 'blackopsone')) if f.endswith('.ttf')), ''))
top = lambda z: np.where(z < 1.0, HEAD, HEAD - 0.72 * np.clip((z - 1.0) / 3.4, 0, 1) ** 1.6)
low = lambda z: np.where(z < -1.4, -1.08 - (-DEEP_ - 1.08) * np.clip(1 - (-z - 1.4) / 9.0, 0, 1) ** 2.2, np.where(z < 1.9, DEEP_, DEEP_ - 1.45 * np.clip((z - 1.9) / 0.9, 0, 1) ** 0.8))


def girder(m, sx):
    """One of the two that carry it all: a web, flanges that follow its curve, angles, stiffeners and rows of rivets."""
    x = sx * GX; dark = tuple(np.array(SAGE) * 0.86); zs = np.concatenate([np.linspace(-13.86, -1.4, 26), np.linspace(-1.1, TAIL, 21)]); T, L = top(zs), low(zs)
    for s in (-1, 1):
        rows = np.linspace(0, 1, 5); P = np.array([[(x + s * 0.016, l + (t - l) * r, z) for r in rows] for z, t, l in zip(zs, T, L)]); m.add(sheet(P if s < 0 else P[:, ::-1], P_('paint'), SAGE, 1.0, None, 0.42))
    for edge, sg in ((T, 1), (L, -1)):          # flanges, with a second plate on them where the load is
        for wide, off, a, b in ((0.42, 0.0, -13.86, TAIL), (0.34, 0.032, -9.5, 3.6)):
            i = (zs >= a - 1e-6) & (zs <= b + 1e-6); A = np.array([[(x + w * wide / 2, e + sg * (off + 0.036), z) for w in (-1, 1)] for z, e in zip(zs[i], edge[i])]); m.add(sheet(A if sg < 0 else A[:, ::-1], P_('paint'), SAGE, 1.0, None, 0.42, thick=0.036))
        for s in (-1, 1):                          # the angle irons between web and flange
            A = [[(x + s * 0.03, e - sg * 0.13, z) for z, e in zip(zs, edge)], [(x + s * 0.034, e - sg * 0.02, z) for z, e in zip(zs, edge)], [(x + s * 0.14, e - sg * 0.006, z) for z, e in zip(zs, edge)]]; loft(m, A if s * sg > 0 else A[::-1], 'paint', dark, 0.42)
            d = np.concatenate([[0], np.cumsum(np.hypot(np.diff(zs), np.diff(edge)))])
            for q in np.arange(0.12, d[-1], 0.235): rivet(m, (x + s * 0.032, np.interp(q, d, edge) - sg * 0.085, np.interp(q, d, zs)), (s, 0, 0), 0.021, 'paint', dark)
    for z in list(np.arange(-13.3, -0.9, 1.4)) + [1.55, 2.75, 3.95]:          # stiffeners
        t, l = float(top(np.array(z))), float(low(np.array(z)))
        for s in (-1, 1):
            m.box((0.12, t - l - 0.10, 0.016), (x + s * 0.082, (t + l) / 2, z), 'paint', dark, soft=0.003); m.box((0.016, t - l - 0.10, 0.10), (x + s * 0.026, (t + l) / 2, z + 0.055), 'paint', dark, soft=0.003)
            for y in np.arange(l + 0.24, t - 0.18, 0.26): rivet(m, (x + s * 0.034, y, z + 0.062), (s, 0, 0), 0.019, 'paint', dark)


def hub(m, sx):
    """The boss on the girder that turns on the pin."""
    T = mat((sx * (GX + 0.02), 0, 0), 0, 0, -90 * sx); m.add(lathe([(0, 0.0), (0.92, 0.0), (0.92, 0.07), (0.86, 0.10), (0.62, 0.10), (0.56, 0.16), (0.56, 0.34), (0.50, 0.40), (0.24, 0.40), (0.20, 0.42), (0.20, 1.10), (0, 1.10)], 40, P_('paint'), CREAM, 0.9, 0.5, 30), T)
    m.add(lathe([(0.0, 0.0), (0.80, 0.0), (0.80, -0.06), (0.74, -0.09), (0.0, -0.09)][::-1], 40, P_('paint'), CREAM, 0.9, 0.5, 30), mat((sx * (GX - 0.02), 0, 0), 0, 0, -90 * sx))
    for i in range(16): a = i * math.pi / 8 + 0.2; rivet(m, (sx * (GX + 0.12), 0.745 * math.sin(a), 0.745 * math.cos(a)), (sx, 0, 0), 0.042, 'plate', (0.7, 0.7, 0.72), 6)


def rack(m, sx):
    """A quarter of a big toothed wheel, on spokes; the pinion on the pier pushes it round."""
    x = sx * (GX + 0.32); deg = lambda a: math.radians(a); r0, r1 = 3.22, 3.46; at = lambda r, a: np.array([x, -r * math.sin(deg(a)), r * math.cos(deg(a))]); arc = np.linspace(-15, 64, 41); steel = (0.80, 0.78, 0.74)
    A = [[at(r, a) + [s * 0.075, 0, 0] for a in arc] for r, s in ((r0, -1), (r1, -1), (r1, 1), (r0, 1))]; loft(m, A if sx < 0 else A, 'plate', steel, 0.6, close=True, ends=True)
    for a in np.arange(-13.6, 63.6, 3.3):          # the teeth
        c = at(r1 + 0.05, a); m.add(box((0.15, 0.13, 0.085), 0.018, P_('plate'), (0.92, 0.90, 0.86), 0.8, 0.8), mat(c, 0, a, 0))
    for a in (-8, 26, 58):          # spokes, fastened to the boss
        q = [at(0.55, a), at(r0 + 0.04, a)]; m.beam(q[0], q[1], 0.17, 0.13, 'paint', CREAM, 0.03, roll=90); c = at(r0 - 0.10, a); m.add(box((0.17, 0.05, 0.34), 0.012, P_('paint'), CREAM), mat(c, 0, a, 0))


def leaf():
    m = Deck('leaf'); under = tuple(np.array(SAGE) * 0.80); steel = (0.62, 0.63, 0.65); L = LEAF; road = (0.92, 0.93, 0.97)
    for sx in (-1, 1): girder(m, sx); hub(m, sx); rack(m, sx)
    # the road on it: plates with a thin black skin; steel at both ends, and fingers that reach between those of the other leaf
    n = 10; zs = np.linspace(-0.42, -L + 0.56, n + 1)
    for a, b in zip(zs[:-1], zs[1:]): m.top.box((12.0, 0.10, a - b - 0.012), (0, -0.05, (a + b) / 2), 'asphalt', road, soft=0.006, k=0.33, cut=1.5, skip=('-y',))
    for z0, z1 in ((0.0, -0.40), (-L + 0.54, -L + 0.14)): m.top.box((12.0, 0.10, z0 - z1), (0, -0.05, (z0 + z1) / 2), 'chequer', (0.66, 0.68, 0.72), soft=0.008, k=1.0, cut=2.0, skip=('-y',))
    p = 0.30
    for i in range(-20, 20): x = i * p + p / 4; m.box((p / 2 - 0.014, 0.10, 0.31), (x, -0.05, -L + 0.005), 'plate', (0.86, 0.87, 0.90), soft=0.012, k=0.8)
    for x in np.arange(-5.7, 5.8, 0.6):
        for z in (-0.12, -0.30, -L + 0.44, -L + 0.24): rivet(m, (x, 0.0, z), (0, 1, 0), 0.026, 'plate', (0.5, 0.5, 0.52), 6)
    m.box((12.0, 0.02, L - 0.16), (0, -0.115, -L / 2 + 0.06), 'plate', under, soft=0, k=0.3, cut=1.5, skip=('+y',)); m.box((12.0, 0.10, 0.02), (0, -0.05, -0.004), 'plate', steel, soft=0.0)
    for s in (-1, 1): m.box((0.40, 0.014, L - 0.14), (s * 6.21, -0.010, -L / 2 + 0.07), 'plate', (0.55, 0.57, 0.60), soft=0.003, k=0.6); m.box((0.03, 0.17, L - 0.14), (s * 6.42, 0.07, -L / 2 + 0.07), 'hazard', soft=0.004, k=1.2)
    # paint: yellow between the lanes, white along the edges, and what one reads when it stands up
    yel, whi = (0.95, 0.74, 0.18), (0.94, 0.93, 0.88)
    for s in (-1, 1): stripe(m.top, s * 0.11, 0.11, -0.44, -2.6, yel); stripe(m.top, s * 0.11, 0.11, -L + 1.2, -L + 0.58, yel); stripe(m.top, s * 5.72, 0.16, -0.44, -L + 0.58, whi)
    words(m.top, 'BACK', BLACK_OPS, 3.4, TOPS((0, 0.006, -8.6)), 'paint', whi, 1.0, 10.0); words(m.top, 'SOON', BLACK_OPS, 3.4, TOPS((0, 0.006, -4.4)), 'paint', whi, 1.0, 10.0)
    # what carries the road: stringers on floor beams, with angles crossing between them
    for x in (-5.1, -3.4, -1.7, 0, 1.7, 3.4, 5.1): m.beam((x, -0.26, -0.30), (x, -0.26, -L + 0.34), 0.27, 0.16, 'paint', under, 0.022)
    beams = [-0.95, -4.0, -7.05, -10.1, -13.15]
    for z in beams:
        m.beam((-GX + 0.03, -0.70, z), (GX - 0.03, -0.70, z), 0.60, 0.30, 'paint', SAGE, 0.034)
        for s in (-1, 1):          # and a gusset at each end
            g = Geo(); a, b, c = (s * 6.6, -0.42, z), (s * 6.6, 0.0 - 0.13, z), (s * 6.0, -0.42, z)
            for q, f in (((a, b, c), 1), ((a, c, b), -1)): g.put(q, np.tile(np.cross(np.subtract(q[1], q[0]), np.subtract(q[2], q[0])) / np.linalg.norm(np.cross(np.subtract(q[1], q[0]), np.subtract(q[2], q[0]))), (3, 1)), np.array(q)[:, :2] * 0.5, [[0, 1, 2]], P_('paint'), SAGE)
            m.add(g)
            for x in np.arange(0.25, 6.0, 0.5): rivet(m, (s * x, -1.005, z + 0.09), (0, -1, 0), 0.02, 'paint', under); rivet(m, (s * x, -1.005, z - 0.09), (0, -1, 0), 0.02, 'paint', under)
    for a, b in zip(beams[:-1], beams[1:]):
        for x0, x1 in ((-6.3, 0.0), (0.0, 6.3)):
            for u, v, y in ((x0, x1, -0.925), (x1, x0, -0.955)): m.beam((u, y, a), (v, y, b), 0.075, 0.12, 'paint', under, 0.02)
            m.lathe([(0, 0), (0.24, 0), (0.24, 0.02), (0, 0.02)], ((x0 + x1) / 2, -1.0, (a + b) / 2), 'paint', under, 8)
    # the weight that makes it light
    y0, y1, z0, z1 = -3.30, -1.28, 2.95, 5.0; m.box((12.72, y1 - y0, z1 - z0), (0, (y0 + y1) / 2, (z0 + z1) / 2), 'boards', (0.86, 0.85, 0.82), soft=0.05, k=0.30, cut=1.2)
    for x in (-6.2, -3.1, 0.0, 3.1, 6.2):
        for q, s in (((0.20, 0.035, z1 - z0 + 0.07), (x, y0 - 0.012, (z0 + z1) / 2)), ((0.20, 0.035, z1 - z0 + 0.07), (x, y1 + 0.012, (z0 + z1) / 2)), ((0.20, y1 - y0 + 0.09, 0.035), (x, (y0 + y1) / 2, z0 - 0.012)), ((0.20, y1 - y0 + 0.09, 0.035), (x, (y0 + y1) / 2, z1 + 0.012))): m.box(q, s, 'paint', SAGE, soft=0.006)
        for z in np.arange(z0 + 0.2, z1, 0.33): rivet(m, (x, y0 - 0.03, z), (0, -1, 0), 0.026, 'paint', SAGE)
    words(m, 'I  LIFT  BRIDGES', ALFA, 0.92, np.array([[-1.0, 0, 0, 0], [0, 0, -1.0, y0 - 0.034], [0, -1.0, 0, (z0 + z1) / 2 + 0.46], [0, 0, 0, 1]]), 'paint', CREAM, 1.0, 11.0)
    for s in (-1, 1):          # and lamps at the tip, for the ships: red at the left, green at the right of whoever comes along (the glass is another mesh)
        m.lathe([(0, 0), (0.10, 0), (0.10, 0.05), (0.06, 0.07), (0.06, 0.10)], (s * GX, HEAD + 0.07, -L + 0.45), 'plate', (0.4, 0.4, 0.42), 14); m.lathe([(0.075, 0), (0.095, 0.02), (0.02, 0.10), (0, 0.10)], (s * GX, HEAD + 0.33, -L + 0.45), 'plate', (0.4, 0.4, 0.42), 14)
        for a in range(4): m.tube([(s * GX + 0.082 * math.cos(a * math.pi / 2 + 0.78), HEAD + 0.15, -L + 0.45 + 0.082 * math.sin(a * math.pi / 2 + 0.78)), (s * GX + 0.082 * math.cos(a * math.pi / 2 + 0.78), HEAD + 0.34, -L + 0.45 + 0.082 * math.sin(a * math.pi / 2 + 0.78))], 0.007, 'plate', (0.4, 0.4, 0.42), 5)
    # solid: the road as one plate, the girders as its sides, the weight
    m.wall((12.0, 0.55, L), (0, -0.275, -L / 2))
    for s in (-1, 1): m.wall((0.40, 2.30, L + 1.0), (s * 6.48, 0.02, -L / 2 + 0.5))
    m.wall((12.72, y1 - y0, z1 - z0), (0, (y0 + y1) / 2, (z0 + z1) / 2)); return m


def stripe(m, x, wide, a, b, tint, y=0.005):
    n = max(int(abs(b - a) / 1.2), 1); z = np.linspace(a, b, n + 1); quads(m, [[(x - wide / 2, y, z[i]), (x + wide / 2, y, z[i]), (x + wide / 2, y, z[i + 1]), (x - wide / 2, y, z[i + 1])] for i in range(n)], 'paint', tint, k=0.4)
def TOPS(at): return np.array([[1.0, 0, 0, at[0]], [0, 0, 1.0, at[1]], [0, -1.0, 0, at[2]], [0, 0, 0, 1]])          # flat on the road, to be read from the hinge


def pinion():
    """Turns on x; its teeth fit between those of the rack."""
    m = Model('pinion'); r = 0.40; T = mat((0, 0, 0), 0, 0, -90); m.add(lathe([(0, -0.13), (r - 0.05, -0.13), (r - 0.05, 0.13), (0.20, 0.13), (0.18, 0.20), (0.0, 0.20)], 30, P_('plate'), (0.80, 0.78, 0.74), 0.8, 0.6, 30), T)
    for i in range(13): a = i * 360 / 13; c = np.array([0, r * math.cos(math.radians(a)), r * math.sin(math.radians(a))]); m.add(box((0.25, 0.12, 0.085), 0.018, P_('plate'), (0.92, 0.90, 0.86), 0.8, 0.8), mat(c, 0, a, 0))
    m.tube([(0.15, 0, 0), (0.75, 0, 0)], 0.10, 'plate', (0.7, 0.7, 0.72), 16); return m



# ---- what stands still ------------------------------------------------------------------------------------------------------------
MOSS, DAMP = (0.40, 0.47, 0.36), (0.62, 0.64, 0.54)
def curve(c, r, a0, a1, n): a = np.radians(np.linspace(a0, a1, n)); return [(c[0] + r * math.cos(q), c[1] + r * math.sin(q)) for q in a]


def pier():
    m = Model('pier'); dark = tuple(np.array(SAGE) * 0.8); iron = (0.30, 0.32, 0.34); C = (10.2, 3.25)
    # under water one block carries both halves; there is room to swim out from between them
    out = curve((8.8, 3.25), 5.0, -62, 62, 11) + [(-x, z) for x, z in curve((8.8, 3.25), 5.0, -62, 62, 11)][::-1]
    prism(m, [(x, z) for x, z in out], [(BED, 0.5, MOSS), (-9.0, 0.2, MOSS), (-8.4, 0.0, MOSS)], 'boards', k=0.22)
    for s in (-1, 1):
        shape = [(7.35, 7.4), (7.35, -0.9), (8.55, -0.9)] + curve(C, 2.05, -128, 128, 19) + [(8.55, 7.4)]
        rows = [(-8.6, 0.42, MOSS), (-7.5, 0.38, MOSS), (-6.7, 0.36, DAMP), (-6.05, 0.34, STONE), (-5.9, 0.16, STONE), (-3.4, 0.08, STONE), (-1.30, 0.0, STONE), (-1.22, 0.10, STONE), (-1.02, 0.12, STONE), (-0.90, 0.24, STONE), (-0.62, 0.26, STONE), (-0.58, 0.22, STONE)]
        shape = [(s * x, z) for x, z in shape]; prism(m, shape[::s], rows, 'boards', k=0.24)
        # the bearing the pin lies in: a cast block in two halves, with four long bolts
        m.box((0.98, 0.10, 1.75), (s * 7.93, -0.53, 0.0), 'paint', dark, soft=0.012); m.box((0.72, 0.42, 1.10), (s * 7.93, -0.28, 0.0), 'paint', SAGE, soft=0.05)
        m.lathe([(0.0, -0.40), (0.44, -0.40), (0.47, -0.37), (0.47, 0.37), (0.44, 0.40), (0.0, 0.40)], (s * 7.93, 0.0, 0.0), 'paint', SAGE, 32, roll=-90); m.lathe([(0.0, 0.0), (0.27, 0.0), (0.27, 0.05), (0.22, 0.08), (0.0, 0.08)], (s * 8.32, 0.0, 0.0), 'plate', BRASS, 24, roll=-90 * s, gloss=0.5)
        for dx in (-0.22, 0.22):
            for dz in (-0.42, 0.42): m.box((0.15, 0.09, 0.17), (s * 7.93 + dx, 0.10, dz), 'paint', SAGE, soft=0.012); m.tube([(s * 7.93 + dx, -0.08, dz), (s * 7.93 + dx, 0.24, dz)], 0.026, 'plate', iron, 8); m.tube([(s * 7.93 + dx, 0.145, dz), (s * 7.93 + dx, 0.195, dz)], 0.050, 'plate', iron, 6)
        for dz in (-0.66, 0.66):
            for dx in (-0.36, 0.36): m.tube([(s * 7.93 + dx, -0.50, dz), (s * 7.93 + dx, -0.40, dz)], 0.045, 'plate', iron, 6)
        m.box((0.30, 0.95, 1.2), (s * 7.42, -3.46, 1.84), 'paint', dark, soft=0.03); m.lathe([(0, 0), (0.24, 0), (0.24, 0.06), (0, 0.06)], (s * 7.27, -3.46, 1.84), 'plate', iron, 20, roll=90 * s)          # where the shaft of the pinion comes out
        # the way along the top, with a rail towards the water
        m.railing([(s * 8.66, -0.58, 1.15), (s * 8.66, -0.58, -0.80)][::-1] if False else [(s * 8.62, -0.58, -0.75), (s * 8.62, -0.58, 0.95)], 1.05, 1.2, CREAM); m.railing([(s * 7.50, -0.58, 7.28), (s * 8.62, -0.58, 7.28)], 1.05, 1.2, CREAM)
        p = curve(C, 2.0, -122, 122, 13); m.railing([(s * x, -0.58, z) for x, z in p], 1.05, 1.3, CREAM); m.railing([(s * 7.47, -0.58, 1.25), (s * 7.47, -0.58, 7.28)], 1.05, 1.5, CREAM)
        # a rail that stays beside the road when the tail goes down
        m.railing([(s * 6.32, -0.02, 0.25), (s * 6.32, -0.02, 7.35)], 1.06, 1.42, CREAM, solid=False, r=0.022)
        # solid
        m.wall((1.5, 16.4, 8.3), (s * 8.05, -8.78, 3.25)); m.drum((s * C[0], -8.78, C[1]), 2.15, 16.4); m.wall((0.9, 0.9, 1.0), (s * 7.93, -0.1, 0.0))
    m.wall((26.0, 8.6, 8.9), (0, -12.7, 3.25))
    # the wall at the back, the ledge the road rests on, and what holds the road up over the pit
    m.box((14.8, 7.8, 0.95), (0, -4.75, 6.92), 'boards', STONE, soft=0.03, k=0.24, cut=1.6); m.wall((14.8, 7.8, 0.95), (0, -4.75, 6.92)); m.box((14.7, 0.9, 1.0), (0, -7.0, 6.92), 'boards', DAMP, soft=0.03, k=0.24, cut=1.6)
    for x in (-5.2, -2.6, 0, 2.6, 5.2): m.beam((x, -0.80, 0.42), (x, -0.80, 6.5), 0.46, 0.22, 'paint', dark, 0.03); m.box((0.02, 0.40, 0.7), (x + 0.03, -0.80, 6.1), 'paint', dark, soft=0.002)
    m.beam((-6.2, -0.40, 0.20), (6.2, -0.40, 0.20), 0.56, 0.24, 'paint', dark, 0.03)
    # timber in front, against ships that come too close
    line = [(-12.6, 0.2), (-11.6, -1.7), (-10.0, -3.0)] + [(x, -3.25) for x in (-7.5, -5.0, -2.5, 0, 2.5, 5.0, 7.5)] + [(10.0, -3.0), (11.6, -1.7), (12.6, 0.2)]; wood = (0.74, 0.70, 0.64); wet = (0.42, 0.44, 0.36)
    for i, (x, z) in enumerate(line):
        h = -4.35 - 0.12 * ((i * 7) % 3); m.tube([(x, BED, z), (x, -7.0, z)], 0.19, 'planks', wet, 12, k=0.4, caps=False); m.tube([(x, -7.0, z), (x, h, z)], 0.185, 'planks', wood, 12, k=0.4); m.lathe([(0.205, -0.10), (0.205, 0.02), (0.17, 0.09), (0, 0.13)], (x, h, z), 'plate', iron, 12); m.drum((x, (BED + h) / 2, z), 0.19, h - BED)
    for (xa, za), (xb, zb) in zip(line[:-1], line[1:]):
        d = np.array([xb - xa, zb - za]); l = float(np.hypot(*d)); yaw = math.degrees(math.atan2(d[0], d[1])); o = np.array([d[1], -d[0]]) / l * 0.25
        for y, t in ((-5.05, wood), (-6.15, wood), (-7.25, wet)): m.box((0.17, 0.30, l + 0.16), ((xa + xb) / 2 + o[0], y, (za + zb) / 2 + o[1]), 'planks', t, yaw, soft=0.02, k=0.5, turn=True); m.wall((0.2, 0.34, l + 0.16), ((xa + xb) / 2 + o[0], y, (za + zb) / 2 + o[1]), yaw)
        for y in (-5.05, -6.15): m.tube([(xa + o[0] * 1.42, y, za + o[1] * 1.42), (xa + o[0] * 1.1, y, za + o[1] * 1.1)], 0.045, 'plate', iron, 6)
    for x in (-8.0, 8.0): m.beam((x, -6.55, -0.7), (x, -6.55, -3.1), 0.24, 0.22, 'planks', wet, 0.05)
    return m


OCT = 1.50                    # from the middle of the cabin to its walls
def cabin():
    """The keeper's cabin; stands with its middle at 0 and its door towards the road (-x)."""
    m = Model('cabin'); side = 2 * OCT * math.tan(math.pi / 8); R = OCT / math.cos(math.pi / 8); roof = (0.60, 0.13, 0.08); trim = SAGE; wall = CREAM; r = np.random.default_rng(4); ring = lambda q, y: [(q * math.cos(a), y, q * math.sin(a)) for a in np.radians(np.arange(9) * 45 + 22.5)]
    octo = lambda q: [(x, z) for x, _, z in ring(q, 0)[:8]]
    prism(m, octo(R + 0.16), [(-0.02, 0.06, STONE), (0.10, 0.06, STONE), (0.18, 0.0, STONE), (0.24, 0.0, STONE)], 'boards', k=0.4); prism(m, octo(R - 0.06), [(0.24, 0, (1, 1, 1)), (0.262, 0, (1, 1, 1))], 'planks', k=0.5)
    for i in range(8):
        T = mat((0, 0, 0), i * 45); m.M = T; door = i == 4          # this wall looks along +x of its own frame, turned
        T2 = mat((OCT, 0, 0), 0); c = OCT
        if door:
            m.box((0.07, 2.02, 0.86), (c, 1.27, 0), 'paint', (0.66, 0.12, 0.07), soft=0.012)
            for z in np.linspace(-0.30, 0.30, 4): m.box((0.02, 0.86, 0.17), (c + 0.042, 0.74, z), 'paint', (0.62, 0.11, 0.07), soft=0.008)
            q = [(c + 0.05, 1.75 + 0.20 * math.cos(a), 0.20 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 25)]; m.tube(q, 0.026, 'plate', BRASS, 8, gloss=0.4, caps=False); m.lathe([(0, 0), (0.18, 0), (0.18, 0.012), (0, 0.012)], (c + 0.036, 1.75, 0), 'plain', (0.16, 0.22, 0.26), 20, roll=-90, gloss=0.15)
            m.lathe([(0, 0), (0.03, 0.0), (0.022, 0.05), (0.035, 0.07), (0.030, 0.10), (0, 0.11)], (c + 0.035, 1.22, 0.33), 'plate', BRASS, 12, roll=-90, gloss=0.4)
            for z in (-0.51, 0.51): m.box((0.12, 2.28, 0.16), (c, 1.40, z), 'paint', trim, soft=0.012)
            m.box((0.13, 0.12, 1.2), (c, 2.36, 0), 'paint', trim, soft=0.012); m.box((0.30, 0.05, 1.0), (c + 0.14, 0.235, 0), 'boards', STONE, soft=0.02)
        else:
            n = 7; w = (side - 0.10) / n
            for k in range(n): t = np.array(wall) * (0.94 + 0.10 * r.random()); m.box((0.05, 0.86, w - 0.006), (c, 0.69, -side / 2 + 0.05 + w * (k + 0.5)), 'paint', t, soft=0.010, k=0.6)
            m.box((0.10, 0.12, side + 0.02), (c + 0.01, 0.30, 0), 'paint', trim, soft=0.012); m.box((0.20, 0.055, side + 0.10), (c + 0.03, 1.15, 0), 'paint', trim, soft=0.014); m.box((0.09, 0.10, side), (c, 2.38, 0), 'paint', trim, soft=0.012)
            m.box((0.045, 1.16, 0.045), (c, 1.76, 0), 'paint', trim, soft=0.008); m.box((0.045, 0.045, side - 0.1), (c, 2.02, 0), 'paint', trim, soft=0.008)
            for z in (-1, 1): m.box((0.06, 1.16, 0.05), (c, 1.76, z * (side / 2 - 0.075)), 'paint', trim, soft=0.008)
    m.M = np.eye(4)
    for x, _, z in ring(R - 0.02, 0)[:8]: m.box((0.13, 2.24, 0.13), (x, 1.38, z), 'paint', trim, yaw=-math.degrees(math.atan2(z, x)) + 45, soft=0.02)
    # the roof: a bell of eight curved sheets with a rib on every edge
    prof = [(2.18, 2.44), (2.14, 2.53), (1.72, 2.80), (1.28, 3.12), (0.86, 3.55), (0.50, 4.08), (0.24, 4.58), (0.13, 4.80)]
    for i in range(8):
        a0, a1 = math.radians(i * 45 + 22.5), math.radians(i * 45 + 67.5); G = np.array([[(q * (math.cos(a0) * (1 - t) + math.cos(a1) * t), y, q * (math.sin(a0) * (1 - t) + math.sin(a1) * t)) for t in np.linspace(0, 1, 5)] for q, y in prof]); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(G[:, 2], axis=0), axis=1))]); w = np.linalg.norm(G[:, 0] - G[:, 4], axis=1); uv = np.stack([(np.linspace(-0.5, 0.5, 5)[None] * w[:, None]) * 0.5, np.repeat(-s[:, None], 5, 1) * 0.5], 2); m.add(sheet(G, P_('sheet'), roof, 0.8, uv)) if np.cross(G[1, 2] - G[0, 2], G[0, 3] - G[0, 2])[1] > 0 else m.add(sheet(G[:, ::-1], P_('sheet'), roof, 0.8, uv[:, ::-1]))
        m.tube([(q * math.cos(a0), y + 0.012, q * math.sin(a0)) for q, y in prof], 0.034, 'paint', roof, 8, caps=True)
    under = [(x, z) for x, _, z in ring(2.16, 0)[:8]]; prism(m, under, [(2.40, -0.02, wall), (2.44, 0.0, wall)], 'planks', k=0.5, top=False, under=True)
    e = ring(2.17, 2.42); m.tube(e, 0.05, 'paint', trim, 8, caps=False)
    m.lathe([(0.13, 4.76), (0.16, 4.80), (0.10, 4.88), (0.05, 4.94), (0.05, 5.04), (0.11, 5.10), (0.13, 5.18), (0.11, 5.26), (0.03, 5.32), (0.018, 5.36), (0.018, 6.02), (0, 6.04)], (0, 0, 0), 'plate', BRASS, 20, gloss=0.45)
    # which way the wind blows, as told by a fish
    fish = [(-0.46, 0.0), (-0.36, 0.10), (-0.20, 0.155), (0.0, 0.15), (0.18, 0.085), (0.30, 0.03), (0.46, 0.15), (0.42, 0.0), (0.46, -0.15), (0.30, -0.03), (0.18, -0.085), (0.0, -0.14), (-0.20, -0.13), (-0.36, -0.08)]; g = Geo(); T = mat((0, 5.86, 0), 32)
    for z, s in ((0.012, 1), (-0.012, -1)): q = np.array([(x, y, z) for x, y in fish] + [(-0.05, 0, z)]); n = len(fish); i = np.arange(n); t = np.stack([i, (i + 1) % n, np.full(n, n)], 1); a = np.cross(q[t[0][1]] - q[t[0][0]], q[t[0][2]] - q[t[0][0]])[2] * s; g.put(q, np.tile([0, 0, s], (n + 1, 1)), q[:, :2], t if a > 0 else t[:, ::-1], P_('plate'), BRASS, 0.45)
    m.add(g, T); m.add(tube([(-0.62, -0.30, 0), (0.62, -0.30, 0)], 0.012, 8, P_('plate'), BRASS, 0.45), T); m.add(tube([(0, -0.30, -0.62), (0, -0.30, 0.62)], 0.012, 8, P_('plate'), BRASS, 0.45), T)
    # inside: a desk with three little levers, a mug, a stool, a lamp under the roof
    m.box((0.55, 0.05, 1.5), (1.05, 1.02, 0), 'planks', (0.9, 0.8, 0.7), soft=0.012); m.box((0.05, 0.75, 1.4), (0.85, 0.64, 0), 'planks', (0.8, 0.7, 0.6), soft=0.008)
    for i, t in enumerate(((0.75, 0.10, 0.06), (0.92, 0.66, 0.10), (0.12, 0.36, 0.20))): z = -0.36 + i * 0.14; m.box((0.12, 0.05, 0.08), (1.0, 1.07, z), 'plate', (0.5, 0.5, 0.52), soft=0.01); m.tube([(1.0, 1.08, z), (0.92 + 0.05 * i, 1.32, z)], 0.012, 'plate', (0.8, 0.8, 0.82), 8); m.add(ball(0.032, P_('plain'), t, 0.5, 1.0, 8, 12), mat((0.92 + 0.05 * i, 1.33, z)))
    m.lathe([(0.0, 0.0), (0.045, 0.0), (0.045, 0.10), (0.038, 0.10), (0.036, 0.02), (0, 0.02)], (1.05, 1.045, 0.42), 'plain', (0.90, 0.30, 0.16), 16, gloss=0.4); m.box((0.30, 0.03, 0.22), (1.02, 1.06, 0.18), 'plain', (0.92, 0.88, 0.76), yaw=12, soft=0.006)
    m.lathe([(0, 0.70), (0.17, 0.70), (0.18, 0.73), (0.17, 0.77), (0, 0.78)], (0.25, 0, 0.1), 'planks', (0.8, 0.6, 0.45), 18)
    for a in range(3): m.tube([(0.25 + 0.10 * math.cos(a * 2.09), 0.71, 0.1 + 0.10 * math.sin(a * 2.09)), (0.25 + 0.17 * math.cos(a * 2.09), 0.26, 0.1 + 0.17 * math.sin(a * 2.09))], 0.016, 'plate', (0.4, 0.4, 0.42), 8)
    m.tube([(0, 2.46, 0), (0, 2.28, 0)], 0.008, 'plain', (0.1, 0.1, 0.1), 6); m.lathe([(0.17, 2.12), (0.13, 2.22), (0.04, 2.28), (0, 2.29)], (0, 0, 0), 'paint', SAGE, 18); m.lathe([(0, 2.23), (0.035, 2.215), (0.03, 2.13), (0.17, 2.118)][::-1], (0, 0, 0), 'plain', (0.95, 0.93, 0.85), 18)
    # outside: a window box with geraniums towards the road, a lifebuoy
    for yaw, seed in ((135, 1), (225, 2)):
        T = mat((0, 0, 0), yaw); o = Geo(); o.add(box((0.24, 0.20, 1.0), 0.015, P_('planks'), (0.95, 0.92, 0.86), k=0.6), mat((OCT + 0.17, 0.98, 0))); o.add(box((0.20, 0.03, 0.96), 0.005, P_('rubble'), (0.32, 0.24, 0.18), k=1.0), mat((OCT + 0.17, 1.075, 0))); q = np.random.default_rng(seed)
        for k in range(46):
            x, z, y = OCT + 0.17 + (q.random() - 0.5) * 0.24, (q.random() - 0.5) * 0.98, 1.12 + q.random() * 0.13; f = Geo(); a = q.random() * 6.28; l = 0.055 + 0.03 * q.random(); u = np.array([math.cos(a), 0.35, math.sin(a)]); v = np.cross(u, [0, 1, 0]); v /= np.linalg.norm(v); c = np.array([x, y, z]); G = np.array([[c - v * 0.003, c + v * 0.003], [c + u * l * 0.5 - v * l * 0.5, c + u * l * 0.5 + v * l * 0.5], [c + u * l - v * l * 0.4, c + u * l + v * l * 0.4], [c + u * l * 1.25 - v * 0.002, c + u * l * 1.25 + v * 0.002]]); o.add(sheet(G, P_('plain'), (0.13 + 0.08 * q.random(), 0.34 + 0.1 * q.random(), 0.10), 1.0, None, 1.0, both=True))
        for k in range(20): x, z, y = OCT + 0.18 + (q.random() - 0.5) * 0.24, (q.random() - 0.5) * 0.94, 1.22 + q.random() * 0.10; o.add(ball(0.030 + 0.012 * q.random(), P_('plain'), [(0.86, 0.10, 0.09), (0.92, 0.30, 0.42), (0.95, 0.86, 0.86)][k % 3], 1.0, 1.0, 5, 8), mat((x, y, z)))
        m.add(o, T)
    T = mat((0, 0, 0), 90); q = [(OCT + 0.09, 0.72 + 0.27 * math.cos(a), 0.27 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 33)]
    for k in range(8): m.add(tube(q[k * 4:k * 4 + 5], 0.062, 12, P_('plain'), (0.85, 0.12, 0.07) if k % 2 else (0.94, 0.93, 0.88), 0.7, 1.0, False), T)
    m.drum((0, 1.4, 0), OCT + 0.08, 2.9); return m


def cabin_glass():
    m = Model('cabin_glass'); side = 2 * OCT * math.tan(math.pi / 8)
    for i in range(8):
        if i == 4: continue
        m.M = mat((0, 0, 0), i * 45); m.box((0.012, 1.18, side - 0.06), (OCT, 1.76, 0), 'plain', (1, 1, 1), soft=0)
    return m


def bell():
    """Hangs from its yoke at 0."""
    m = Model('bell'); m.lathe([(0.0, -0.05), (0.045, -0.05), (0.085, -0.075), (0.105, -0.12), (0.115, -0.22), (0.135, -0.30), (0.175, -0.36), (0.185, -0.385), (0.172, -0.39), (0.12, -0.30), (0.10, -0.2), (0.09, -0.12), (0, -0.08)][::-1], (0, 0, 0), 'plate', (1.0, 0.70, 0.22), 28, gloss=0.35, sharp=50)
    m.tube([(0, 0.02, 0), (0, -0.06, 0)], 0.028, 'plate', (0.45, 0.40, 0.32), 10); m.tube([(-0.09, 0.0, 0), (0.09, 0.0, 0)], 0.018, 'plate', (0.45, 0.40, 0.32), 10); m.tube([(0, -0.10, 0), (0.02, -0.37, 0)], 0.009, 'plate', (0.3, 0.3, 0.32), 6); m.add(ball(0.032, P_('plate'), (0.35, 0.35, 0.37), 0.8, 1.0, 8, 12), mat((0.02, -0.38, 0))); return m


def mast():
    """Beside the road, facing whoever comes (+z): two lamps that take turns, a bell, room for a board. The lamps' glass and the bell are meshes of their own."""
    m = Model('mast'); black = (0.075, 0.08, 0.085); iron = tuple(np.array(SAGE) * 0.9); m.lathe([(0.0, -0.30), (0.26, -0.30), (0.26, -0.26), (0.17, -0.20), (0.15, 0.55), (0.17, 0.60), (0.13, 0.68), (0.085, 0.76), (0.075, 3.96), (0.095, 4.0), (0.095, 4.05), (0.05, 4.10), (0.06, 4.20), (0.04, 4.27), (0, 4.29)], (0, 0, 0), 'paint', iron, 24); m.drum((0, 2.0, 0), 0.11, 4.4)
    for a in range(6): m.tube([(0.215 * math.cos(a * 1.047), -0.27, 0.215 * math.sin(a * 1.047)), (0.215 * math.cos(a * 1.047), -0.215, 0.215 * math.sin(a * 1.047))], 0.022, 'plate', (0.45, 0.45, 0.47), 6)
    m.box((1.06, 0.10, 0.07), (0, 3.02, 0.10), 'paint', iron, soft=0.012)
    for x in (-0.38, 0.38):
        T = mat((x, 3.02, 0.17), 0, 90); m.add(lathe([(0.0, -0.02), (0.30, -0.02), (0.30, 0.012), (0.285, 0.02), (0.13, 0.02)], 40, P_('paint'), black, 0.9, 0.6), T); m.add(lathe([(0.270, 0.021), (0.292, 0.021)][::-1], 40, P_('paint'), CREAM, 0.9, 0.6), T); m.add(lathe([(0.0, -0.16), (0.13, -0.16), (0.16, -0.12), (0.16, -0.02)], 24, P_('paint'), black, 0.9, 0.6), T)
        hood = np.array([[(x + 0.150 * math.sin(a) * (1 + 0.05 * t), 3.02 + 0.150 * math.cos(a) * (1 + 0.05 * t), 0.18 + t * (0.26 - 0.10 * abs(a) / 1.9)) for a in np.linspace(-1.9, 1.9, 21)] for t in (0.0, 0.5, 1.0)]); m.add(sheet(hood, P_('paint'), black, 1.0, None, 0.6, both=True, thick=0.008))
    # the arm the bell hangs from
    m.tube([(0, 3.70, 0), (0.12, 3.80, 0.0), (0.30, 3.83, 0.0), (0.46, 3.80, 0.0)], 0.022, 'paint', iron, 10); m.tube([(0, 3.46, 0), (0.20, 3.60, 0.0), (0.34, 3.80, 0.0)], 0.015, 'paint', iron, 8); m.tube([(0.37, 3.80, 0), (0.37, 3.755, 0)], 0.012, 'plate', (0.45, 0.45, 0.47), 6); m.tube([(0.55, 3.80, 0), (0.55, 3.755, 0)], 0.012, 'plate', (0.45, 0.45, 0.47), 6); m.tube([(0.46, 3.80, 0), (0.57, 3.80, 0)], 0.022, 'paint', iron, 10)
    m.box((0.42, 0.34, 0.30), (0, 1.52, 0.0), 'paint', CREAM, soft=0.03); m.box((0.34, 0.26, 0.02), (0, 1.52, 0.155), 'paint', CREAM, soft=0.008); m.tube([(0.14, 1.52, 0.17), (0.14, 1.46, 0.17)], 0.010, 'plate', (0.5, 0.5, 0.5), 6); return m


def gate_post():
    """The box the arm turns on; its shaft is at (0, 1.22, 0) and points along the road (z)."""
    m = Model('gate_post'); d = tuple(np.array(SAGE) * 0.9); m.box((0.62, 0.05, 0.56), (0.10, -0.27, 0), 'plate', (0.45, 0.45, 0.47), soft=0.01); m.box((0.46, 1.30, 0.38), (0.10, 0.40, 0), 'paint', CREAM, soft=0.035, cut=0.5); m.box((0.52, 0.06, 0.44), (0.10, 1.07, 0), 'paint', d, soft=0.02); m.box((0.40, 0.30, 0.34), (0.08, 1.24, 0), 'paint', d, soft=0.05); m.box((0.34, 0.86, 0.02), (0.10, 0.42, 0.195), 'paint', CREAM, soft=0.008); m.box((0.34, 0.86, 0.02), (0.10, 0.42, -0.195), 'paint', CREAM, soft=0.008)
    for s in (-1, 1): m.lathe([(0, 0), (0.12, 0), (0.12, 0.05), (0.08, 0.07), (0.08, 0.12), (0, 0.12)], (0, 1.22, s * 0.16), 'plate', (0.6, 0.6, 0.62), 20, pitch=90 * s)
    for x in (-0.13, 0.33):
        for z in (-0.22, 0.22): m.tube([(x, -0.25, z), (x, -0.20, z)], 0.024, 'plate', (0.4, 0.4, 0.42), 6)
    m.wall((0.46, 1.7, 0.38), (0.10, 0.55, 0)); return m


def gate_arm():
    """Reaches over the road along -x from its shaft at 0; short end with a weight on the other side."""
    m = Model('gate_arm'); L = 5.9; red, white = (0.78, 0.09, 0.05), (0.94, 0.93, 0.88)
    for s in (-1, 1):
        m.box((0.80, 0.14, 0.030), (0.16, 0, s * 0.31), 'paint', white, soft=0.008); n = 9; x = np.linspace(0.20, -L, n + 1)
    n = 9; e = np.linspace(-0.22, -L, n + 1)
    for i in range(n):
        a, b = e[i], e[i + 1]; h = 0.15 - 0.06 * i / n; m.box((a - b, h, 0.050), ((a + b) / 2, 0, 0.31), 'paint', red if i % 2 == 0 else white, soft=0.012, k=0.6); m.box((a - b, h, 0.050), ((a + b) / 2, 0, -0.31), 'paint', red if i % 2 == 0 else white, soft=0.012, k=0.6) if i < 1 else None
    m.box((0.24, 0.34, 0.09), (0.46, 0, 0.31), 'plate', (0.35, 0.36, 0.38), soft=0.02); m.box((0.24, 0.34, 0.09), (0.46, 0, -0.31), 'plate', (0.35, 0.36, 0.38), soft=0.02); m.tube([(0.0, 0, -0.33), (0.0, 0, 0.35)], 0.055, 'plate', (0.6, 0.6, 0.62), 16)
    m.box((0.06, 0.10, 0.62), (-0.80, 0, 0), 'paint', red, soft=0.01)
    for x in (-2.2, -4.0, -5.7): m.lathe([(0, 0), (0.045, 0), (0.045, 0.02), (0.035, 0.03)], (x, 0.05, 0.31), 'plate', (0.3, 0.3, 0.32), 14)
    return m


def lever_post():
    """A stand with a quadrant, for the big lever: it looks to the road (-x)."""
    m = Model('lever_post'); d = tuple(np.array(SAGE) * 0.9); m.lathe([(0, -0.30), (0.24, -0.30), (0.24, -0.25), (0.15, -0.18), (0.12, 0.10), (0.10, 0.70), (0.13, 0.78), (0.20, 0.84), (0.20, 0.90), (0, 0.92)], (0, 0, 0), 'paint', d, 24); m.drum((0, 0.4, 0), 0.16, 1.4)
    for s in (-1, 1):
        a = np.radians(np.linspace(28, 152, 21)); P = np.array([[(s * 0.06, 0.92 + q * math.sin(t), q * math.cos(t)) for q in (0.25, 0.34)] for t in a]); m.add(sheet(P, P_('plate'), BRASS, 0.5, None, 0.8, thick=0.014)); m.add(sheet(P[:, ::-1], P_('plate'), BRASS, 0.5, None, 0.8, thick=0.014))
    m.box((0.16, 0.12, 0.62), (0, 0.95, 0), 'paint', d, soft=0.03); m.tube([(-0.09, 0.98, 0), (0.09, 0.98, 0)], 0.045, 'plate', (0.6, 0.6, 0.62), 14); return m


def lever_arm():
    """The lever itself, up from its pin at 0."""
    m = Model('lever_arm'); m.box((0.035, 0.80, 0.07), (0, 0.36, 0), 'paint', (0.78, 0.09, 0.05), soft=0.010); m.tube([(0, 0.70, 0), (0, 1.02, 0)], [0.022, 0.030], 'plate', (0.85, 0.85, 0.88), 14, gloss=0.6); m.add(ball(0.055, P_('plate'), BRASS, 0.4, 1.0, 10, 18), mat((0, 1.05, 0))); m.tube([(0.03, 0.30, 0.05), (0.03, 0.78, 0.07), (0.0, 0.86, 0.075)], 0.008, 'plate', (0.7, 0.7, 0.72), 6); return m


ALL = {'leaf': (leaf, dict(floor=None, reach=1.6)), 'pinion': (pinion, dict(floor=None)), 'pier': (pier, dict(floor=None, reach=2.6)), 'cabin': (cabin, dict(floor=0.0, reach=1.2)), 'cabin_glass': (cabin_glass, dict(floor=None)), 'bell': (bell, dict(floor=None, reach=0.4)), 'mast': (mast, dict(floor=None, reach=0.6)), 'gate_post': (gate_post, dict(floor=None, reach=0.6)), 'gate_arm': (gate_arm, dict(floor=None, reach=0.3)), 'lever_post': (lever_post, dict(floor=None, reach=0.5)), 'lever_arm': (lever_arm, dict(floor=None, reach=0.3))}
if __name__ == '__main__':
    only = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for k, (f, how) in ALL.items():
        if not only or k in only: f().out(**how)
