"""Shapes the ground of the landfill: the coast across the water from Muse City, the dump hills, the truck road and what covers it all.
Writes data/terrain/landfill.i16 + .json (heights), assets/terrain/landfill_control.png (cover) and data/landfill/plan.json (roads, hills and pads for the game).
The east edge is the west edge of the main island, sample for sample, so that there is no seam.
Blender -b --factory-startup -P tools/landfill/land.py [-- picture.png]"""
import json, math, os, struct, sys, zlib
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
N, SP, OX, OZ, SEA, K = 1024, 0.5, -711.5, -250.0, -2.6, 0.00390625
FLAT = 3.30                     # the yards: as high as the city's pavement, near enough
xs = OX + np.arange(N) * SP; zs = OZ + np.arange(N) * SP
X, Z = np.meshgrid(xs, zs)


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0.0, 1.0); return t * t * (3 - 2 * t)


def lerp(a, b, t): return a + (b - a) * t


def noise(size, seed):
    """Value noise from -1 to 1 with a knot every `size` metres."""
    r = np.random.default_rng(seed); gx = (X - OX) / size; gz = (Z - OZ) / size
    i = np.floor(gx).astype(int); j = np.floor(gz).astype(int); f = gx - i; g = gz - j
    f = f ** 3 * (f * (f * 6 - 15) + 10); g = g ** 3 * (g * (g * 6 - 15) + 10); k = r.random((j.max() + 2, i.max() + 2))
    return lerp(lerp(k[j, i], k[j, i + 1], f), lerp(k[j + 1, i], k[j + 1, i + 1], f), g) * 2 - 1


def fbm(size, seed, octaves=4):
    s = np.zeros_like(X); w = 0.0
    for o in range(octaves): s += noise(size / 2 ** o, seed + o) * 0.5 ** o; w += 0.5 ** o
    return s / w


def smax(a, b, k): return np.maximum(a, b) + np.maximum(k - np.abs(a - b), 0) ** 2 / (4 * k)         # exactly the higher one wherever they are further apart than k


def depth(poly):
    """Metres inside a polygon, negative outside."""
    p = np.array(poly, float); best = np.full(X.shape, 1e9); within = np.zeros(X.shape, bool)
    for a, b in zip(p, np.roll(p, -1, 0)):
        d = b - a; t = np.clip(((X - a[0]) * d[0] + (Z - a[1]) * d[1]) / (d @ d), 0, 1)
        best = np.minimum(best, np.hypot(X - a[0] - t * d[0], Z - a[1] - t * d[1]))
        if a[1] != b[1]: within ^= ((a[1] > Z) != (b[1] > Z)) & (X < (b[0] - a[0]) * (Z - a[1]) / (b[1] - a[1]) + a[0])
    return np.where(within, best, -best)


def along(points, step=0.5):
    """A smooth line through the given places, one point every half metre: x, z, height."""
    p = np.array(points, float); q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]; n = max(int(np.hypot(*(c - b)[:2]) / step), 1)
        for t in np.arange(n) / n: out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(p[-1]); return np.array(out)


def near(line, reach):
    """For every sample: how far it is from the line, and how high the line is there."""
    far = np.full(X.shape, 1e9); y = np.zeros(X.shape); r = int(reach / SP) + 1
    for x, z, h in line:
        i = int(round((x - OX) / SP)); j = int(round((z - OZ) / SP)); a, b, c, d = max(j - r, 0), min(j + r + 1, N), max(i - r, 0), min(i + r + 1, N)
        if a >= b or c >= d: continue
        e = np.hypot(X[a:b, c:d] - x, Z[a:b, c:d] - z); m = e < far[a:b, c:d]; far[a:b, c:d][m] = e[m]; y[a:b, c:d][m] = h
    return far, y


# --- the coast and the wooded side of the hill ----------------------------------------------------------------------------------
raw = np.fromfile(os.path.join(ROOT, 'data/terrain/height.i16'), '<i2').reshape(1024, 1024); edge = raw[:, 0] * K
soft = np.convolve(np.pad(edge, 40, mode='edge'), np.hanning(81) / np.hanning(81).sum(), 'valid')
COAST = [(-190, -192), (-232, -204), (-262, -216), (-300, -227), (-360, -233), (-384, -241), (-416, -241), (-440, -236), (-505, -238), (-548, -224), (-560, -180), (-560, -100), (-552, -30), (-543, 30), (-518, 78), (-466, 102), (-400, 108), (-340, 106), (-296, 118), (-272, 152), (-264, 200), (-260, 300), (-150, 300), (-150, -192)]
shore = depth(COAST); quiet = smooth(20, 34, np.hypot(X + 400, (Z + 238) * 0.9)); shore = shore + fbm(38, 11) * 5.5 * quiet + fbm(9, 21) * 1.3 * quiet
B = np.interp(shore, [-150, -60, -26, -11, -3, 9.5, 14], [-13.5, -11.0, -8.6, -6.6, -4.4, 3.05, FLAT])
B += (fbm(21, 31) * 0.30 + fbm(6, 41) * 0.12) * smooth(14, 24, shore)

d = -200.0 - X; W = 57 + 9 * fbm(70, 51, 3); s = smooth(0, 1, d / W)
E = lerp(np.repeat(edge[:, None], N, 1), np.repeat(soft[:, None], N, 1), smooth(0, 16, d))
F = lerp(E, B, s) + fbm(17, 61) * 2.3 * (4 * s * (1 - s)) * smooth(0, 9, d) * smooth(FLAT, 12, E)

# --- the yards are level ---------------------------------------------------------------------------------------------------------
PADS = {'plant': [-548, -410, -226, -92], 'hall': [-386, -314, -216, -176], 'gate': [-414, -386, -238, -170], 'scrap': [-448, -326, 44, 92]}
pad = np.zeros_like(X)
for a, b, c, e in PADS.values(): pad = np.maximum(pad, smooth(-9, 0, np.minimum(np.minimum(X - a, b - X), np.minimum(Z - c, e - Z))))
H = lerp(F, np.maximum(FLAT, np.where(shore < 9, F, FLAT)), pad * smooth(4, 12, shore) * smooth(0.90, 0.99, s))

# --- hills of rubbish ------------------------------------------------------------------------------------------------------------
HILLS = {'stinkmore': dict(at=[-316, -52], r=[70, 78], high=33.0, top=0.20, seed=71, bench=3), 'smelly': dict(at=[-456, -14], r=[50, 56], high=17.0, top=0.36, seed=81, bench=2)}


def rise(u): return 1 - lerp(u, u * u * (3 - 2 * u), 0.55)


def mound(q):
    dx = (X - q['at'][0]) / q['r'][0]; dz = (Z - q['at'][1]) / q['r'][1]; r = np.hypot(dx, dz) * (1 + 0.07 * fbm(46, q['seed'], 3)); u = np.clip((r - q['top']) / (1 - q['top']), 0, 1); p = rise(u)
    y = p + 0.55 * np.sin(p * 2 * math.pi * q['bench']) / (2 * math.pi * q['bench']) * -1.0
    return r, FLAT + q['high'] * y - 7.0 * smooth(1.0, 1.35, r) - 40.0 * smooth(1.3, 1.9, r)          # far away it must not lift the bottom of the sea


piles = np.zeros_like(X)
for q in HILLS.values(): r, h = mound(q); H = smax(H, h, 1.6); piles = np.maximum(piles, smooth(1.04, 0.90, r))
FACE = [(-361, -146), (-338, -152), (-308, -147), (-293, -134), (-296, -114), (-330, -104), (-357, -116)]; TOP = 13.0
f = depth(FACE) + fbm(13, 91, 3) * 1.6; h = TOP - np.maximum(-f, 0) * 0.80 - 2.0 * smooth(12, 22, -f); H = smax(H, np.where(f < -26, -20, h), 1.0); piles = np.maximum(piles, smooth(-14, -10, f))
lumps = fbm(8.5, 101) * 1.05 + fbm(2.9, 111, 3) * 0.42; summit = np.ones_like(X)       # where trucks turn on the tops it is level
for q in HILLS.values(): far = np.hypot(X - q['at'][0], Z - q['at'][1]); summit = np.minimum(summit, smooth(9, 15, far)); H = lerp(H, FLAT + q['high'], 1 - smooth(8, 14, far))
H += lumps * piles * (1 - 0.65 * smooth(-1, 4, f)) * smooth(0, 14, d) * summit

# --- a hollow for the green pond ---------------------------------------------------------------------------------------------------
POND = dict(at=[-446, -81], r=[16.5, 8.6], bed=0.12, top=2.62)
r = np.hypot((X - POND['at'][0]) / POND['r'][0], (Z - POND['at'][1]) / POND['r'][1]) * (1 + 0.09 * fbm(14, 121, 3)); H = lerp(H, POND['bed'] + 0.12 * fbm(3, 131, 2), smooth(1.06, 0.42, r)); pond = smooth(1.35, 0.95, r)

# --- roads ---------------------------------------------------------------------------------------------------------------------
q = HILLS['stinkmore']; us = np.linspace(0, 1, 2001); ps = rise(us); ps = ps - 0.55 * np.sin(ps * 2 * math.pi * q['bench']) / (2 * math.pi * q['bench']); spiral = [(-394.5, -40, 3.6), (-387, -20, 3.6)]; A0, A1 = math.radians(138), math.radians(-150)
for t in np.linspace(0, 1, 30):
    y = lerp(0.022, 0.985, t); u = float(np.interp(-y, -ps, us)); r = q['top'] + (1 - q['top']) * u; a = lerp(A0, A1, t); spiral.append((q['at'][0] + math.cos(a) * r * q['r'][0], q['at'][1] + math.sin(a) * r * q['r'][1], FLAT + q['high'] * y))
spiral.append((q['at'][0] - 4, q['at'][1] - 3, FLAT + q['high']))
back = lambda z: float(np.interp(z, zs, edge))
mid = min(spiral[2:], key=lambda v: abs(v[1] + 44) + abs(v[0] + 270) * 0.2)
ROADS = {
    'gate': dict(half=5.0, line=[(-400, -236, 3.232), (-400, -230, 3.255), (-400, -210, FLAT), (-400, -178, 3.33)]),
    'valley': dict(half=4.6, line=[(-400, -178, 3.33), (-399, -120, 3.4), (-396, -70, 3.6), (-394, -20, 3.6), (-391, 30, 3.5), (-392, 58, 3.4)]),
    'face': dict(half=4.6, line=[(-400, -178, 3.33), (-376, -171, 3.33), (-330, -169, 3.4), (-298, -164, 4.2), (-279, -148, 7.8), (-283, -129, 11.3), (-306, -124, TOP), (-326, -126, TOP)]),
    'spiral': dict(half=4.4, line=spiral),
    'shore': dict(half=4.2, line=[(-392, 58, 3.4), (-432, 62, 3.4), (-482, 60, 3.4), (-515, 38, 3.4), (-526, -10, 3.4), (-523, -60, 3.4), (-508, -92, FLAT), (-504, -106, FLAT)]),
    'woods': dict(half=1.25, follow=True, line=[mid, (-257, -33, 0), (-246, -10, 0), (-235, 14, 0), (-225, 36, 0), (-216, 15, 0), (-208, -5, 0), (-200, -14, back(-14))]),
}
road = np.zeros_like(X); trail = np.zeros_like(X); centre = np.full(X.shape, 1e9)
for name, q in ROADS.items():
    line = along(q['line'])
    if q.get('follow'):         # a footpath lies on the slope as it is, only smoother
        a, b = line[0, 2], line[-1, 2]; y = H[np.clip(((line[:, 1] - OZ) / SP).round().astype(int), 0, N - 1), np.clip(((line[:, 0] - OX) / SP).round().astype(int), 0, N - 1)]; y[0] = a; y[-1] = b
        for _ in range(3): y = np.convolve(np.pad(y, 12, mode='edge'), np.ones(25) / 25, 'valid')
        n = len(y); t = np.arange(n) * 0.5; line[:, 2] = y + (a - y[0]) * np.exp(-t / 5) + (b - y[-1]) * np.exp(-t[::-1] / 5)
    q['way'] = line; far, y = near(line, q['half'] + 7); foot = name == 'woods'; w = 1 - smooth(q['half'], q['half'] + (2.4 if foot else 4.2), far); w *= smooth(0, 9, d)
    H = lerp(H, y + fbm(5, 141, 2) * 0.05 * smooth(-236, -226, Z), w); here = 1 - smooth(q['half'] - 0.6, q['half'] + 0.7, far + fbm(3, 151, 2) * 0.6)
    if foot: trail = np.maximum(trail, here)
    else: road = np.maximum(road, here); centre = np.minimum(centre, far)
# --- the tanks of the works go down into the ground; their walls stand on the edge of these holes -----------------------------------
TANKS = [(-506, -196), (-470, -196), (-506, -160)]; BASIN = [-500, -118, 18.0, 7.0]
for x, z in TANKS: H = np.where(np.hypot(X - x, Z - z) < 13.3 - SP, FLAT - 2.15, H)
H = np.where((np.abs(X - BASIN[0]) <= BASIN[2] + 0.3 - SP) & (np.abs(Z - BASIN[1]) <= BASIN[3] + 0.3 - SP), FLAT - 2.0, H)
# --- where concrete slabs lie: a square in front of the control house, ways between the tanks, the apron of the hall ---------------------
PAVED = [[-436, -412, -188, -140], [-524, -436, -180, -176], [-490, -486, -176, -128], [-498, -490, -132, -128], [-452, -436, -144, -140], [-372, -328, -188, -184], [-388, -376, -210, -194], [-524, -520, -176, -140]]
paved = np.zeros_like(X)
for a, b, c, e in PAVED: paved = np.maximum(paved, smooth(-SP, 0, np.minimum(np.minimum(X - a, b - X), np.minimum(Z - c, e - Z))))
H = np.where((H > FLAT - 0.4), lerp(H, np.maximum(H, FLAT + 0.04), paved), H)
H = np.where((Z < -234.9) & (np.abs(X + 400) < 9), np.minimum(H, 2.95 - 0.35 * np.maximum(-236 - Z, 0)), H)       # under the bridge and the block it rests on
H[:, -1] = edge

# --- what covers it: r how green, g gravel, b mud, a rubbish (or, in the woods: sand, trail, forest floor) -----------------------------
wild = np.clip(1 - smooth(0.76, 0.90, s + 0.16 * fbm(24, 201) + 0.05 * fbm(5, 205)), 0, 1) * (1 - piles); wild = np.maximum(wild, smooth(108, 122, Z + 9 * fbm(24, 211)) * (1 - piles)); wild = np.where(shore < 3, np.where((Z > 112) | (X > -262), 1.0, 0.0), wild)
yard = smooth(4, 12, shore) * (1 - wild); n1 = fbm(12, 161); n2 = fbm(4.2, 171, 3)
gravel = np.maximum(road * 0.92, pad * yard * smooth(-0.35, 0.25, n1) * 0.85); gravel = np.maximum(gravel, smooth(12, 6, shore) * (1 - wild) * 0.9)
rubbish = piles * smooth(-0.55, -0.05, n1 + 0.35) * (1 - road); rubbish = np.maximum(rubbish, yard * smooth(0.12, 0.42, n1 + 0.3 * n2) * (1 - pad) * (1 - road) * 0.8)
mud = np.maximum(pond, np.maximum(smooth(3.4, 1.9, np.abs(centre - 1.3)) * 0.42, yard * smooth(0.05, 0.40, n2 - 0.4 * n1) * 0.75)); mud = np.maximum(mud, (road > 0.05) * (1 - road) * 0.8)
g = np.where(wild > 0.5, smooth(5.0, 1.0, H - SEA) * smooth(-14, -4, -np.abs(H - SEA)), gravel); b = np.where(wild > 0.5, trail, mud * (1 - 0.55 * gravel)); a = np.where(wild > 0.5, smooth(-0.15, 0.35, fbm(26, 181)) * (1 - trail) * smooth(4.5, 8, H - SEA), rubbish)
# where the lorries go: two ruts, a hand deep, with gaps where nobody braked; on the roads, and across the yards to wherever something had to be tipped
TRACKS = [[(-400, -220), (-407, -210), (-421, -195), (-441, -187.5), (-470, -178), (-512, -178), (-527, -170), (-530, -148), (-526, -118), (-518, -101), (-482, -98.5), (-448, -98), (-420, -100), (-402, -112)], [(-400, -184), (-390, -176), (-372, -178), (-350, -179), (-330, -183), (-321, -194), (-318, -212)], [(-400, -160), (-389, -166), (-376, -172), (-366, -177), (-363, -183)], [(-401, 44), (-404, 60), (-414, 74), (-432, 77), (-451, 74)], [(-397, 46), (-393, 62), (-384, 78), (-358, 79), (-347, 70), (-353, 60)], [(-527, -170), (-534, -190), (-529, -208), (-505, -217), (-470, -216), (-448, -212), (-430, -200)], [(-436, 60), (-428, 68), (-410, 90), (-384, 94), (-350, 92)]]
ruts = smooth(0.66, 0.24, np.abs(centre - 1.15)) * (road > 0.5)
for t in TRACKS: far, _ = near(along([(x, z, 0) for x, z in t]), 3); ruts = np.maximum(ruts, smooth(0.62, 0.22, np.abs(far - 1.05)) * 0.92 * yard)
ruts *= smooth(-0.62, -0.05, fbm(8, 231) + 0.35 * fbm(3, 233)) * (1 - wild) * (1 - paved) * (Z > -233); g = g * (1 - 0.80 * ruts); a = a * (1 - 0.6 * ruts); b = np.maximum(b, 0.95 * ruts); H = H - 0.045 * ruts
seam = smooth(0.05, 0.22, np.abs(wild - 0.5)); total = np.maximum(g + b + a, 1.0); g, b, a = [v / total * seam for v in (g, b, a)]
green = np.where(wild > 0.5, 1.0 - 0.75 * a, 0.20 * smooth(-0.1, 0.5, fbm(18, 191)) * (1 - g - b - a)); green = np.where(np.abs(wild - 0.5) < 0.22, wild, np.where(wild > 0.5, np.maximum(green, 0.72), np.minimum(green, 0.28)))

# --- out with it -----------------------------------------------------------------------------------------------------------------
Q = np.clip(np.round(H / K), -32768, 32767).astype('<i2'); Q[:, -1] = raw[:, 0]; Q.tofile(os.path.join(ROOT, 'data/terrain/landfill.i16'))
json.dump({'spacing': SP, 'size': N, 'origin': [OX, OZ], 'sea': SEA, 'height': 'res://data/terrain/landfill.i16', 'height_scale': K, 'control': 'res://assets/terrain/landfill_control.png'}, open(os.path.join(ROOT, 'data/terrain/landfill.json'), 'w'), indent=1)


def png(path, im):
    h, w, c = im.shape; body = b''.join(b'\0' + im[j].tobytes() for j in range(h)); chunk = lambda t, v: struct.pack('>I', len(v)) + t + v + struct.pack('>I', zlib.crc32(t + v))
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, {3: 2, 4: 6}[c], 0, 0, 0)) + chunk(b'IDAT', zlib.compress(body, 9)) + chunk(b'IEND', b''))


png(os.path.join(ROOT, 'assets/terrain/landfill_control.png'), (np.clip(np.dstack([green, g, b, a]), 0, 1) * 255 + 0.5).astype(np.uint8))
plan = {'paved': PAVED, 'tanks': TANKS, 'basin': BASIN, 'flat': FLAT, 'pads': PADS, 'pond': POND, 'hills': {k: {'at': v['at'], 'r': v['r'], 'high': v['high'], 'top': FLAT + v['high']} for k, v in HILLS.items()}, 'face': {'edge': FACE, 'top': TOP}, 'coast': COAST,
        'roads': {k: {'half': v['half'], 'way': [[round(float(c), 2) for c in p] for p in v['way'][::4]] + [[round(float(c), 2) for c in v['way'][-1]]]} for k, v in ROADS.items()}}
json.dump(plan, open(os.path.join(ROOT, 'data/landfill/plan.json'), 'w'), indent=None, separators=(',', ':'))
gy, gx = np.gradient(H, SP); steep = np.degrees(np.arctan(np.hypot(gx, gy))); land = H > SEA
print('heights %.1f to %.1f, land %.0f m2, steeper than 50 degrees %.2f %% of the land' % (H.min(), H.max(), land.sum() * SP * SP, 100 * (steep[land] > 50).mean()))
for k, v in ROADS.items():
    w = v['way']; run = np.hypot(np.diff(w[:, 0]), np.diff(w[:, 1])); print('road %-7s %5.0f m, steepest %4.1f degrees, from %.1f to %.1f m' % (k, run.sum(), np.degrees(np.arctan(np.abs(np.diff(w[:, 2])) / np.maximum(run, 1e-6))).max(), w[0, 2], w[-1, 2]))
if '--' in sys.argv and len(sys.argv) > sys.argv.index('--') + 1:
    light = np.clip(0.55 + 0.9 * (gx * 0.6 + gy * 0.5) / np.sqrt(1 + gx * gx + gy * gy), 0.12, 1.3)[..., None]
    col = np.dstack([0.42 - 0.2 * green, 0.38 + 0.16 * green, 0.24 + 0 * green]); 
    for v, c in ((g, (0.72, 0.68, 0.58)), (b, (0.34, 0.22, 0.13)), (a, (0.62, 0.45, 0.62))): col = col * (1 - v[..., None]) + np.array(c) * v[..., None]
    col = np.where(land[..., None], col * light, np.array([0.10, 0.28, 0.40]) * np.clip(1 + (H[..., None] - SEA) / 14, 0.3, 1)); png(sys.argv[sys.argv.index('--') + 1], (np.clip(col, 0, 1) * 255).astype(np.uint8)[:, 300:])
