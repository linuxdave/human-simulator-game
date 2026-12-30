"""What the boards beside the road hang on, and what the road signs stand on (tools/drive/bench.py is the workbench).
Blender -b --factory-startup -P tools/drive/boards.py -- [names]     Then tools/drive/pack.gd. Where each stands is written to data/drive/boards.json as well, so that the legs and the game agree.
A board: 0 is the middle of its paper, x to the right for whoever reads it, y up, z towards the reader."""
import os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
WIDE, HIGH = 12.0, 5.0
MOSS, IRON, ZINC, RUST = (0.13, 0.29, 0.25), (0.34, 0.40, 0.38), (0.72, 0.76, 0.78), (0.62, 0.44, 0.32)
POSTS = (-4.8, -1.6, 1.6, 4.8)
# what it says, what it says behind (or nothing), where, which way it looks (degrees about y, 0 is south), how high the middle of the paper is
PLACES = [
    ('creator', 'board_creator', None, 28.6, -302.0, 0.0, 9.5),
    ('ciaran', 'board_ciaran', None, -37.0, -306.5, 74.0, 11.0),
    ('roland', 'board_roland', None, 45.5, -285.0, -86.0, 10.2),
    ('otto', 'board_otto', None, 13.5, -151.0, 19.0, 8.1),          # beyond the trees on the beach and the first lamp: whoever comes out of the old town sees all of it
    ('dax', 'board_dax', 'board_home', 48.0, -192.0, -28.0, 8.8),
    ('turtle', 'board_turtle', None, -161.0, -307.0, 70.0, 11.0),
    ('ottobot', 'board_ottobot', None, -183.0, -272.5, -112.0, 11.0),
    ('all', 'board_all', None, -226.0, -272.0, 116.0, 10.9)]
ABOVE = ('creator',)          # whose lamps stand over the board. All the others have theirs on the walk below it: nothing hangs in front of a face then, and no shadow falls on it


# ---- the ground there ----------------------------------------------------------------------------------------------------
_land = []
def ground(x, z):
    """As high as the terrain is (data/terrain): the bed of the sea too."""
    if not _land:
        for n in ('terrain', 'mooring', 'sweltering', 'landfill'): d = json.load(open(os.path.join(ROOT, 'data', 'terrain', n + '.json'))); _land.append((d, open(os.path.join(ROOT, d['height'].replace('res://', '')), 'rb').read()))
    def rect(d): s = (d['size'] - 1) * d['spacing']; return d['origin'][0], d['origin'][1], d['origin'][0] + s, d['origin'][1] + s
    d, raw = next((q for q in _land[1:] if rect(q[0])[0] < x < rect(q[0])[2] and rect(q[0])[1] < z < rect(q[0])[3]), _land[0]); s = d['size']; u = min(max((x - d['origin'][0]) / d['spacing'], 0), s - 1.001); v = min(max((z - d['origin'][1]) / d['spacing'], 0), s - 1.001); i, j = int(u), int(v); f, g = u - i, v - j; a = j * s + i; q = lambda k: struct.unpack_from('<h', raw, k * 2)[0] * d['height_scale']
    return (q(a) * (1 - f) + q(a + 1) * f) * (1 - g) + (q(a + s) * (1 - f) + q(a + s + 1) * f) * g


# ---- parts ---------------------------------------------------------------------------------------------------------------
def moulding(m, w, h, prof, page, tint, k=0.5, z=1.0):
    """A frame round a rectangle, mitred at its corners: (outwards, forwards), from the paper outwards."""
    q = np.array(prof, float); mid = q.mean(0); P, U = [], []; corner = lambda o, i: np.array([(-1, 1), (1, 1), (1, -1), (-1, -1)][i % 4]) * np.array([w / 2 + o, h / 2 + o])
    for a, b in zip(q[:-1], q[1:]):
        d = b - a; n = np.array([d[1], -d[0]]); n = n if n @ ((a + b) / 2 - mid) > 0 else -n
        for i in range(4):
            c = [np.array([*corner(a[0], i), a[1]]), np.array([*corner(a[0], i + 1), a[1]]), np.array([*corner(b[0], i + 1), b[1]]), np.array([*corner(b[0], i), b[1]])]; side = unit([(0, 1), (1, 0), (0, -1), (-1, 0)][i]); out = np.array([side[0] * n[0], side[1] * n[0], n[1]]); real = np.cross(c[1] - c[0], c[2] - c[0]); long = max(w, h) if i % 2 == 0 else min(w, h); s = np.linalg.norm(d)
            if real @ out < 0: c = [c[1], c[0], c[3], c[2]]
            e = unit(c[1] - c[0]); t = unit(np.cross(out, e)); o = c[0]; P.append(c); U.append([[(p - o) @ e, (p - o) @ t] for p in c])
    P = np.array(P); P[:, :, 2] *= z; quads(m, P if z > 0 else P[:, ::-1], page, tint, uv=np.array(U)[:, :: (1 if z > 0 else -1)] * k); return m


def gooseneck(m, x, z=1.0):
    """A lamp that stands over the board on a bent pipe and looks down at it."""
    f = lambda y, d: (x, y, d * z); path = [f(2.55, -0.12), f(2.95, -0.12), f(3.13, -0.06), f(3.27, 0.12), f(3.33, 0.40), f(3.33, 1.02), f(3.29, 1.24), f(3.18, 1.40), f(3.08, 1.47)]; q = np.array(path); n = 26; t = np.linspace(0, len(q) - 1, n); i = np.clip(t.astype(int), 0, len(q) - 2); u = (t - i)[:, None]; g = lambda k: q[np.clip(k, 0, len(q) - 1)]
    m.tube(0.5 * (2 * g(i) + (g(i + 1) - g(i - 1)) * u + (2 * g(i - 1) - 5 * g(i) + 4 * g(i + 1) - g(i + 2)) * u ** 2 + (3 * g(i) - g(i - 1) - 3 * g(i + 1) + g(i + 2)) * u ** 3), 0.030, 'paint', MOSS, 10); m.box((0.16, 0.34, 0.03), f(2.62, -0.155), 'paint', MOSS, soft=0.006)
    for y in (2.51, 2.73): rivet(m, (x + 0.05, y, -0.17 * z), (0, 0, -z), 0.016); rivet(m, (x - 0.05, y, -0.17 * z), (0, 0, -z), 0.016)
    lean = 30 * z; m.lathe([(0.030, 0.10), (0.060, 0.08), (0.070, 0.0), (0.110, -0.05), (0.235, -0.15), (0.325, -0.27), (0.340, -0.32), (0.330, -0.325)], f(3.04, 1.49), 'paint', MOSS, 28, pitch=lean); m.lathe([(0.330, -0.325), (0.312, -0.27), (0.222, -0.16), (0.10, -0.07), (0.0, -0.06)], f(3.04, 1.49), 'plain', CREAM, 28, pitch=lean)


def bulb(m, x, z=1.0): m.lathe([(0.0, -0.265), (0.05, -0.255), (0.085, -0.215), (0.085, -0.17), (0.05, -0.11), (0.045, -0.06)], (x, 3.04, 1.49 * z), 'plain', (1, 1, 1), 16, pitch=30 * z)


def flood(m, x, z=1.0):
    """A lamp that stands on an arm in front of the walk and looks up at the board."""
    f = lambda y, d: (x, y, d * z); q = np.array([f(-3.50, 0.80), f(-3.56, 1.00), f(-3.62, 1.18), f(-3.60, 1.36), f(-3.48, 1.50), f(-3.36, 1.565)]); n = 20; t = np.linspace(0, len(q) - 1, n); i = np.clip(t.astype(int), 0, len(q) - 2); u = (t - i)[:, None]; g = lambda k: q[np.clip(k, 0, len(q) - 1)]
    m.tube(0.5 * (2 * g(i) + (g(i + 1) - g(i - 1)) * u + (2 * g(i - 1) - 5 * g(i) + 4 * g(i + 1) - g(i + 2)) * u ** 2 + (3 * g(i) - g(i - 1) - 3 * g(i + 1) + g(i + 2)) * u ** 3), 0.032, 'paint', MOSS, 10); m.box((0.20, 0.11, 0.03), f(-3.495, 0.932), 'paint', MOSS, soft=0.006)
    for s in (-1, 1): rivet(m, (x + s * 0.07, -3.495, 0.947 * z), (0, 0, z), 0.014)
    lean = 152 * z; at = f(-3.34, 1.575); m.lathe([(0.0, 0.115), (0.060, 0.105), (0.085, 0.06), (0.130, 0.02), (0.235, -0.10), (0.300, -0.215), (0.318, -0.27), (0.318, -0.31), (0.300, -0.315)], at, 'paint', MOSS, 32, pitch=lean); m.lathe([(0.300, -0.315), (0.286, -0.27), (0.215, -0.13), (0.10, -0.05), (0.0, -0.04)], at, 'plain', CREAM, 32, pitch=lean); m.lathe([(0.322, -0.255), (0.332, -0.262), (0.332, -0.300), (0.322, -0.307)], at, 'worn', ZINC, 32, pitch=lean)
def lens(m, x, z=1.0): m.lathe([(0.0, -0.318), (0.12, -0.312), (0.22, -0.296), (0.292, -0.272)], (x, -3.34, 1.575 * z), 'plain', (1, 1, 1), 32, pitch=152 * z)


def face(m, z=1.0, ladder=0.0, above=True):
    """What the paper sticks to, with its frame, the walk below it, and the lamps."""
    m.box((WIDE + 0.10, HIGH + 0.10, 0.05), (0, 0, -0.045 * z), 'plate', ZINC, soft=0.0, k=0.4)
    moulding(m, WIDE, HIGH, [(-0.03, 0.0), (-0.03, 0.040), (0.0, 0.055), (0.05, 0.055), (0.065, 0.03), (0.065, 0.0)], 'paint', CREAM, z=z); moulding(m, WIDE, HIGH, [(0.06, 0.0), (0.06, 0.085), (0.085, 0.105), (0.215, 0.105), (0.24, 0.08), (0.24, -0.13), (0.10, -0.13)], 'paint', MOSS, z=z)
    for i in range(4): (gooseneck if above else flood)(m, (i + 0.5) / 4 * WIDE - WIDE / 2, z)
    if above: m.tube([(-5.0, 2.80, -0.19 * z), (5.0, 2.80, -0.19 * z), (5.05, 2.75, -0.19 * z), (5.05, 1.6, -0.21 * z)], 0.018, 'plate', ZINC, 8)
    else: m.tube([(-5.6, -3.60, 0.80 * z), (5.6, -3.60, 0.80 * z), (5.72, -3.60, 0.72 * z), (5.72, -3.60, 0.0), (5.72, -3.52, -0.20 * z), (5.72, -2.2, -0.21 * z)], 0.018, 'plate', ZINC, 8)
    # the walk
    y = -3.42
    for a in np.arange(-6.0, 5.99, 2.0): m.box((1.985, 0.035, 0.70), (a + 1.0, y, 0.52 * z), 'grate', ZINC, soft=0.004, k=0.6)
    for d in (0.15, 0.89): m.box((12.1, 0.13, 0.055), (0, y - 0.075, d * z), 'paint', MOSS, soft=0.008)
    m.box((12.1, 0.12, 0.018), (0, y + 0.075, 0.895 * z), 'paint', MOSS, soft=0.004); m.railing([(-6.02, y, 0.89 * z), (6.02, y, 0.89 * z)], 0.98, 2.0, MOSS, r=0.021)
    for x in (-6.02, 6.02):
        if x != ladder: m.railing([(x, y, 0.17 * z), (x, y, 0.89 * z)], 0.98, 1.0, MOSS, r=0.021)
    for x in POSTS: m.beam((x, y - 0.17, -0.30 * z), (x, y - 0.17, 0.94 * z), 0.12, 0.09, 'paint', IRON, 0.014); m.tube([(x, y - 0.95, -0.20 * z), (x, y - 0.24, 0.72 * z)], 0.024, 'paint', IRON, 8)
    m.wall((WIDE + 0.5, HIGH + 0.5, 0.30), (0, 0, -0.14 * z)); m.wall((12.1, 0.10, 0.80), (0, y - 0.03, 0.52 * z))


def rear(m):
    """Behind it: ribbed sheet, and the rails it is bolted to."""
    m.box((WIDE + 0.16, HIGH + 0.16, 0.02), (0, 0, -0.085), 'rusty_sheet', (0.86, 0.90, 0.88), soft=0.0, k=0.36, skip=('+z',))
    for y in np.linspace(-2.2, 2.2, 5): m.box((WIDE + 0.20, 0.10, 0.05), (0, y, -0.12), 'paint', IRON, soft=0.006); m.box((WIDE + 0.20, 0.016, 0.075), (0, y + 0.05, -0.135), 'paint', IRON, soft=0.004)


def foot(m, p, size=0.52):
    """A steel plate with its bolts and stiffeners on whatever is there; p: the middle of its underside."""
    x, y, z = p; m.box((size, 0.035, size), (x, y + 0.017, z), 'paint', IRON, soft=0.006)
    for sx in (-1, 1):
        for sz in (-1, 1): m.tube([(x + sx * size * 0.38, y, z + sz * size * 0.38), (x + sx * size * 0.38, y + 0.115, z + sz * size * 0.38)], 0.016, 'worn', ZINC, 8); m.lathe([(0.0, 0.036), (0.034, 0.036), (0.034, 0.066), (0.0, 0.066)], (x + sx * size * 0.38, y, z + sz * size * 0.38), 'worn', ZINC, 6)
        g = Geo(); a = np.array([(x + sx * 0.10, y + 0.03, z), (x + sx * size * 0.46, y + 0.03, z), (x + sx * 0.10, y + 0.34, z)]); quads(m, [[a[0], a[1], (a[1] + a[2]) / 2, a[2]]], 'paint', IRON); quads(m, [[a[2], (a[1] + a[2]) / 2, a[1], a[0]]], 'paint', IRON)


def ladder(m, x, z, y0, y1, side):
    for s in (-1, 1): m.tube([(x + s * 0.21, y0, z), (x + s * 0.21, y1 + 1.0, z)], 0.021, 'paint', MOSS, 8)
    for y in np.arange(y0 + 0.28, y1 + 0.95, 0.30): m.tube([(x - 0.21, y, z), (x + 0.21, y, z)], 0.013, 'worn', ZINC, 6)
    for y in np.arange(max(y0 + 2.4, y1 - 5.5), y1 + 0.95, 0.72): a = np.radians(np.linspace(0, 180, 11)); m.tube([(x + 0.33 * math.cos(t) * (1 if side > 0 else -1), y, z + side * 0.62 * math.sin(t)) for t in a], 0.013, 'paint', MOSS, 6)
    for t in (45, 90, 135): m.tube([(x + 0.33 * math.cos(math.radians(t)), max(y0 + 2.4, y1 - 5.5), z + side * 0.62 * math.sin(math.radians(t))), (x + 0.33 * math.cos(math.radians(t)), y1 + 0.95, z + side * 0.62 * math.sin(math.radians(t)))], 0.011, 'paint', MOSS, 6)


def stand(name, front, back, X, Z, yaw, Y):
    """A whole board. On land each post has a footing of its own; in the sea they share a frame of concrete on piles."""
    m = Model('board_' + name); a = math.radians(yaw); world = lambda x, z: (X + x * math.cos(a) + z * math.sin(a), Z - x * math.sin(a) + z * math.cos(a)); land = lambda x, z: ground(*world(x, z)) - Y; wet = max(land(x, -1.8) for x in POSTS) + Y < SEA + 0.3; pz = -0.34 if back is None else -0.62; bz = -3.55
    face(m, above=name in ABOVE)
    if back is None: rear(m)
    else: old = m.M; m.M = old @ mat((0, 0, 2 * pz), 180); face(m, above=name in ABOVE); m.M = old
    top = SEA + 1.30 - Y; low = SEA - Y
    for x in POSTS:
        y0 = top if wet else land(x, pz) + 0.16; m.beam((x, y0, pz), (x, 2.45, pz), 0.34, 0.24, 'paint', IRON, 0.022); foot(m, (x, y0, pz)); m.wall((0.24, 2.45 - y0, 0.34), (x, (2.45 + y0) / 2, pz))
        for y in np.linspace(-2.2, 2.2, 5):
            for s in (-1, 1): rivet(m, (x + s * 0.075, y, pz + 0.17 + 0.022 if back is None else pz + 0.18), (0, 0, 1), 0.016)
        if back is None:
            y1 = top if wet else land(x, bz) + 0.16; hi = np.array([x, 0.6, pz - 0.17]); lo = np.array([x, y1, bz]); m.beam(hi, lo, 0.16, 0.14, 'paint', IRON, 0.016, solid=True); foot(m, (x, y1, bz), 0.44); mid = -3.3; t = (mid - hi[1]) / (lo[1] - hi[1]); m.beam((x, mid, pz - 0.15), hi + (lo - hi) * t, 0.12, 0.10, 'paint', IRON, 0.014); m.box((0.02, 0.42, 0.42), (x, 0.42, pz - 0.30), 'paint', IRON, soft=0.004)
        if not wet:
            for z, w in ((pz, 1.05), (bz, 0.90)) if back is None else ((pz, 1.2),): g = land(x, z); m.box((w, 1.1, w), (x, g + 0.16 - 0.55, z), 'concrete', (0.92, 0.91, 0.88), solid=True, soft=0.03, cut=0.0)
    legs = (top if wet else max(land(x, pz) for x in POSTS) + 0.3) + 0.35; deep = -3.75
    for p, q in ((-4.8, -1.6), (1.6, 4.8)):
        for u, v in (((p, legs), (q, deep)), ((q, legs), (p, deep))): m.tube([(u[0], u[1], pz + 0.02), (v[0], v[1], pz + 0.02)], 0.020, 'worn', ZINC, 8)
    m.beam((-4.8, deep - 0.05, pz), (4.8, deep - 0.05, pz), 0.16, 0.12, 'paint', IRON, 0.016)
    if legs < -8.0: m.beam((-4.8, (legs + deep) / 2, pz), (4.8, (legs + deep) / 2, pz), 0.14, 0.10, 'paint', IRON, 0.014)
    lz = 0.52; ladder(m, 6.32, lz, (top + 0.05) if wet else land(6.32, lz), -3.42, 1)
    if wet:
        # the frame on its piles, with a skirt of weed where the tide stands
        wood = (0.82, 0.80, 0.76); rows = (pz, bz) if back is None else (pz - 1.1, pz + 1.1)
        for z in rows: m.box((12.4, 0.62, 0.95), (0, top - 0.31, z), 'concrete', wood, solid=True, soft=0.045, cut=0.0)
        if back is not None: m.box((11.2, 0.34, 1.6), (0, top - 0.17, pz), 'concrete', wood, solid=True, soft=0.02)
        for x in (-5.6, -1.9, 1.9, 5.6): m.box((0.62, 0.50, abs(rows[0] - rows[1])), (x, top - 0.34, sum(rows) / 2), 'concrete', wood, solid=True, soft=0.03)
        m.box((1.5, 0.05, 1.35), (6.35, top - 0.10, 0.30), 'grate', ZINC, soft=0.006, solid=True); m.box((1.5, 0.12, 0.06), (6.35, top - 0.17, 0.95), 'paint', MOSS)
        for x in (-5.6, -1.9, 1.9, 5.6):
            for z in rows:
                bed = land(x, z) - 0.6; m.tube([(x, top - 0.55, z), (x, low + 0.42, z)], 0.31, 'paint', (0.42, 0.46, 0.45), 18, k=0.35); m.tube([(x, low + 0.46, z), (x, low - 0.9, z)], [0.315, 0.335], 'sludge', (0.40, 0.50, 0.30), 18, k=0.5); m.tube([(x, low - 0.85, z), (x, bed, z)], 0.31, 'worn', (0.30, 0.36, 0.30), 14, k=0.35); m.drum((x, (top + bed) / 2, z), 0.33, top - bed)
                m.lathe([(0.31, 0.0), (0.40, 0.0), (0.40, 0.10), (0.31, 0.12)], (x, top - 0.74, z), 'worn', ZINC, 18)
        for s in (-1, 1):          # what a boat may lean on
            for z in rows: m.tube([(s * 6.25, top - 0.15, z), (s * 6.25, low - 1.4, z)], 0.17, 'planks', (0.75, 0.68, 0.60), 14, k=0.4)
    return m


def ledge(m, wide=0.5, deep=0.62, x=0.0):
    """What a pole stands on: a bracket at the edge of the deck, which is OFF to the left of the pole; its top is 0.30 below the road."""
    s = x - OFF; m.box((deep, 0.05, wide), (s + deep / 2 - 0.05, -0.325, 0), 'paint', SAGE, soft=0.01); m.box((0.03, 0.44, wide), (s + 0.012, -0.42, 0), 'paint', SAGE, soft=0.006)
    for z in (-wide / 2 + 0.06, wide / 2 - 0.06): web(m, (s + 0.02, -0.35, z), (s + 0.02, -0.64, z), (s + deep - 0.10, -0.35, z))


def web(m, a, b, c, thick=0.024):
    """A three-cornered plate between two pieces of steel, to be seen from both sides."""
    a, b, c = (np.array(q, float) for q in (a, b, c)); n = unit(np.cross(b - a, c - a)) * thick / 2; mid = (b + c) / 2; quads(m, [[a + n, b + n, mid + n, c + n], [c - n, mid - n, b - n, a - n]], 'paint', SAGE)


OFF = 6.95 - 6.70
def pole(m, x, tall, r=0.046):
    m.lathe([(0, -0.30), (0.16, -0.30), (0.16, -0.262), (0.075, -0.24), (0.060, -0.16), (r + 0.006, 0.0)], (x, 0, 0), 'paint', SAGE, 18); m.tube([(x, -0.05, 0), (x, tall, 0)], r, 'paint', (0.80, 0.82, 0.82), 14); m.lathe([(r, 0.0), (r + 0.010, 0.01), (r + 0.004, 0.05), (0.0, 0.075)], (x, tall - 0.02, 0), 'paint', SAGE, 14)
    for a in range(4): b = a * math.pi / 2 + 0.785; rivet(m, (x + 0.118 * math.cos(b), -0.262, 0.118 * math.sin(b)), (0, 1, 0), 0.018)
    m.drum((x, tall / 2 - 0.12, 0), r + 0.010, tall + 0.3)


def signpost(name='signpost', tall=3.62, on='ledge'):
    """For a sign at the edge of the bridge: a pole outside the railing, as the lamps have them; 0 is the road's height, the road is to the left (-x), whoever reads it is at +z."""
    m = Model(name); pole(m, 0, tall)
    if on == 'ledge': ledge(m)
    return m


def signframe():
    """For a big one: two poles on a frame that reaches out over the water. 0 is where the first pole of a small one would stand."""
    m = Model('signframe'); x0, x1 = -OFF, 3.75
    for z in (-0.24, 0.24): m.beam((x0, -0.38, z), (x1, -0.38, z), 0.16, 0.10, 'paint', SAGE, 0.012); m.beam((3.0, -0.47, z), (x0 - 0.85, -1.16, z), 0.10, 0.08, 'paint', SAGE, 0.010)
    for x in (x0 + 0.02, 0.9, 1.95, 3.0, x1 - 0.02): m.box((0.10, 0.14, 0.40), (x, -0.385, 0), 'paint', SAGE, soft=0.006)
    m.box((0.03, 0.44, 0.72), (x0 + 0.012, -0.42, 0), 'paint', SAGE, soft=0.006); m.box((1.0, 0.03, 0.40), (0.9, -0.30, 0), 'grate', ZINC, soft=0.004); m.box((1.0, 0.03, 0.40), (3.0, -0.30, 0), 'grate', ZINC, soft=0.004)
    for x in (0.9, 3.0): pole(m, x, 4.05, 0.062)
    m.beam((0.9, 1.15, 0), (3.0, 1.15, 0), 0.08, 0.06, 'paint', (0.80, 0.82, 0.82), 0.010)
    for a, b in (((0.95, 1.2, 0), (2.95, 2.45, 0)), ((2.95, 1.2, 0.0), (0.95, 2.45, 0.0))): m.tube([a, b], 0.014, 'worn', ZINC, 6)
    m.wall((4.1, 0.2, 0.6), (1.7, -0.38, 0)); return m


def clamp():
    """What holds a plate to a pole: two bands round it. 0 is the middle of the plate's back; the pole stands behind it."""
    m = Model('clamp'); a = np.radians(np.linspace(0, 360, 19)); m.box((0.34, 0.036, 0.020), (0, 0, -0.012), 'worn', ZINC, soft=0.004); m.tube([(0.056 * math.cos(t), 0, -0.068 + 0.056 * math.sin(t)) for t in a], 0.011, 'worn', ZINC, 6)
    for s in (-1, 1): m.box((0.030, 0.034, 0.075), (s * 0.066, 0, -0.045), 'worn', ZINC, soft=0.004); rivet(m, (s * 0.13, 0, -0.023), (0, 0, -1), 0.011)
    return m


def gantry():
    """Two legs and a lattice over the road, on brackets outside the railing: 0 is the road under its middle, the sign hangs in front of it (+z) and behind it."""
    m = Model('gantry'); w = 7.15; y0, y1 = 5.75, 6.75
    for s in (-1, 1):
        m.lathe([(0, -0.30), (0.30, -0.30), (0.30, -0.25), (0.19, -0.20), (0.17, 0.10), (0.19, 0.15), (0.15, 0.25), (0.125, 1.0), (0.145, 1.05), (0.115, 1.16), (0.10, 6.95), (0.13, 7.0), (0.13, 7.05), (0.05, 7.12), (0.0, 7.2)], (s * w, 0, 0), 'paint', SAGE, 24); m.drum((s * w, 3.4, 0), 0.14, 7.4); m.lathe([(0.0, 0.18), (0.10, 0.12), (0.13, 0.0), (0.09, -0.10), (0.0, -0.12)][::-1], (s * w, 7.22, 0), 'plain', CREAM, 18)
        old = m.M; m.M = old @ mat((s * w, 0, 0), 0 if s > 0 else 180); ledge(m, 0.72, 1.05, 6.95 - w); m.M = old
        t = np.linspace(0, math.pi / 2, 9); m.tube([(s * (w - 0.10 - 0.95 * (1 - math.cos(q))), y0 - 0.95 + 0.95 * math.sin(q), 0) for q in t], 0.035, 'paint', SAGE, 10)
    for y in (y0, y1):
        for z in (-0.16, 0.16): m.tube([(-w, y, z), (w, y, z)], 0.040, 'paint', SAGE, 12)
    n = 14; xs = np.linspace(-w + 0.1, w - 0.1, n + 1)
    for i in range(n):
        a, b = xs[i], xs[i + 1]; lo, hi = (y0, y1) if i % 2 == 0 else (y1, y0)
        for z in (-0.16, 0.16): m.tube([(a, lo, z), (b, hi, z)], 0.020, 'paint', SAGE, 8)
        for y in (y0, y1): m.tube([(a, y, -0.16), (b, y, 0.16)], 0.014, 'paint', SAGE, 6)
    for x in xs[1:-1:2]: m.tube([(x, y0, -0.16), (x, y0, 0.16)], 0.018, 'paint', SAGE, 6)
    for x in (-1.5, 1.5):          # what a board is bolted to
        for z in (-1, 1): m.box((0.09, 1.26, 0.022), (x, (y0 + y1) / 2, z * 0.211), 'worn', ZINC, soft=0.004)
    m.wall((2 * w, y1 - y0 + 0.1, 0.40), (0, (y0 + y1) / 2, 0)); return m


def board_glass(name='board_glass', what=bulb):
    m = Model(name)
    for i in range(4): what(m, (i + 0.5) / 4 * WIDE - WIDE / 2)
    return m


ALL = {**{'board_' + q[0]: (stand, q, dict(floor=None, reach=1.6, share=(0.36, 0.12))) for q in PLACES}, 'board_glass': (board_glass, (), dict(floor=None, reach=0.3)), 'board_lens': (board_glass, ('board_lens', lens), dict(floor=None, reach=0.3)), 'signpost': (signpost, (), dict(floor=None, reach=0.5)), 'signpost_low': (signpost, ('signpost_low', 2.12), dict(floor=None, reach=0.5)), 'signpost_bare': (signpost, ('signpost_bare', 2.62, None), dict(floor=None, reach=0.5)), 'signframe': (signframe, (), dict(floor=None, reach=0.6)), 'clamp': (clamp, (), dict(floor=None, reach=0.2)), 'gantry': (gantry, (), dict(floor=None, reach=0.8))}
if __name__ == '__main__':
    only = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for k, (f, a, how) in ALL.items():
        if not only or k in only: f(*a).out(**how)
    json.dump({'boards': [dict(name=n, front=f, back=b, at=[x, y, z], turn=t, lamps='above' if n in ABOVE else 'below') for n, f, b, x, z, t, y in PLACES]}, open(os.path.join(ROOT, 'data', 'drive', 'boards.json'), 'w'), indent=1)
