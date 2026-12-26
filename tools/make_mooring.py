"""Shapes Mooring, the farm island: the ground, what covers it, what stands and grows there, and who lives there.
   python3 make_mooring.py <project folder>   ->  data/terrain/mooring.*, assets/terrain/mooring_control.png, data/districts/mooring.json, data/mooring.json
Axes and angles as in make_world.py: +x east, +z south, an angle runs from south towards east."""
import json, math, os, sys
import cv2
import numpy as np
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as blur
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'make_world.py')).read(); head = src[src.index('OUT = '):src.index('# ---- the coast')].replace('N, S = 1024, 0.5; X0, Z0 = -200.0, -250.0', 'N, S = 512, 0.5; X0, Z0 = 466.0, -116.0'); from scipy.interpolate import splprep, splev; exec(head)
C = np.array([594.0, 12.0]); rel = lambda pts: [(C[0] + a, C[1] + b) for a, b in pts]; D2 = lambda th: np.array([math.sin(math.radians(th)), math.cos(math.radians(th))])
hyp = lambda x, z: np.hypot(X - C[0] - x, Z - C[1] - z)

# ---- the coast: a small harbour in the west, beaches in the south, cliffs in the north and east -------------------
COAST = curve(rel([(-70, -4), (-80, -15), (-93, -26), (-92, -42), (-80, -58), (-56, -72), (-22, -82), (16, -86), (50, -79), (80, -60), (97, -30), (100, 6), (89, 40), (62, 66), (26, 80), (-12, 79), (-44, 70), (-72, 54), (-91, 36), (-93, 22), (-81, 12)]), closed=True)
land = fill(COAST); shore = np.where(land, dist_in(land), -dist_in(~land)); rx, rz = (X - C[0]) / 95, (Z - C[1]) / 82
cliffy = np.clip(blur(np.clip(ss(.35, .75, rx * .75 - rz * .65), 0, 1), 9), 0, 1) * ss(26, 46, hyp(-78, 0))

# ---- hills ----------------------------------------------------------------------------------------------------------
bump = lambda x, z, r, h, p=2.0: h * np.exp(-(hyp(x, z) / r) ** p)
hill = 1.6 + bump(60, -40, 30, 15.5) + bump(8, -52, 32, 6.5) + bump(70, 18, 30, 6.0) + bump(-52, -46, 20, 4.2) + bump(-60, 44, 18, 1.8) + noise(46, 3) * 1.5 + noise(15, 5) * 0.5 + noise(6, 6, 3) * 0.14
yard = 1 - ss(20, 38, hyp(-14, 2)); hill = lerp(hill, 1.35, yard); FIELD = np.array([C[0] + 38, C[1] + 39]); FSIZE, FYAW = 40.0, 12.0
def in_box(at, w, d, yaw): a = math.radians(yaw); dx, dz = X - at[0], Z - at[1]; u, v = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a); return np.maximum(np.abs(u) - w / 2, np.abs(v) - d / 2)
f_in = in_box(FIELD, FSIZE, FSIZE, FYAW); slope_f = 1.7 + (X - FIELD[0]) * 0.028 - (Z - FIELD[1]) * 0.012; hill = lerp(hill, slope_f, 1 - ss(0, 14, f_in))
beach = SEA + 0.02 + 0.15 * np.maximum(shore, 0) + 0.9 * ss(6, 15, shore) + 0.8 * np.maximum(shore - 12, 0); cliff = SEA + 2.1 * np.maximum(shore, 0) * (0.72 + 0.5 * noise(14, 41, 3)) + noise(5, 42, 3) * 0.8; edge = lerp(beach, cliff, cliffy); soft = 1.0
H = np.where(shore > 0, -soft * np.log(np.exp(-np.clip(hill, -40, 60) / soft) + np.exp(-np.clip(edge, -40, 60) / soft)), hill)
rim = np.minimum.reduce([X - X0, X0 + (N - 1) * S - X, Z - Z0, Z0 + (N - 1) * S - Z]); floor = SEA - 0.05 - 0.085 * np.maximum(-shore, 0) - 3.0 * ss(20, 60, -shore) + noise(20, 51, 3) * 0.3 * ss(2, 20, -shore)
floor = lerp(floor, np.minimum(floor, SEA - 1.3 * ss(0, 4, -shore) - 0.10 * np.maximum(-shore, 0)), ss(.1, .8, blur(cliffy, 12))); BERTH = np.array([C[0] - 106, C[1] - 3.6]); dredged = ss(20, 9, np.abs(Z - BERTH[1])) * ss(-84, -92, X - C[0]); floor = lerp(floor, np.minimum(floor, SEA - 3.2), dredged); floor = lerp(np.full_like(floor, -14.0), floor, ss(1.0, 20, rim)); H = np.where(shore > 0, H, np.maximum(floor, -14))

# ---- lanes ----------------------------------------------------------------------------------------------------------
LANES = [curve(rel(p)) for p in ([(-74, 0), (-62, 1), (-46, 3), (-30, 3), (-14, 4), (2, 6)], [(-14, 4), (-9, 18), (3, 34), (16, 38)], [(2, 6), (18, 10), (34, 6), (46, -6), (50, -20), (57, -30)], [(-20, 2), (-32, -10), (-30, -28), (-16, -42), (-4, -48)], [(-30, 3), (-38, 18), (-40, 32)])]
def carve(H, pts, w, y0=None):
    k = 12; y = at(H, pts[:, 0], pts[:, 1]); y = np.convolve(np.pad(y, k, 'edge'), np.ones(2 * k + 1) / (2 * k + 1), 'valid')
    if y0 is not None: d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]; y = np.where(d < 18, np.maximum(lerp(y0, y, ss(0, 12, d)), y0 + 0.02 * d), y); y = np.convolve(np.pad(y, 6, 'edge'), np.ones(13) / 13, 'valid')
    on = np.zeros((N, N), bool); val = np.zeros((N, N)); i = np.round((pts - [X0, Z0]) / S).astype(int); on[i[:, 1], i[:, 0]] = True; val[i[:, 1], i[:, 0]] = y; dd, (a, b) = edt(~on, return_indices=True); dd *= S; return lerp(blur(val[a, b], 1.5), H, ss(w, w * 4.5, dd)), dd
lane = np.full((N, N), 99.0)
for k, p in enumerate(LANES): H, dd = carve(H, p, 1.7, -0.62 if k == 0 else None); lane = np.minimum(lane, dd)
H = blur(H, 0.7).astype(np.float32); H = np.where(np.abs(rim) < 0.6, -14.0, H).astype(np.float32); y = lambda x, z: float(at(H, x, z))

# ---- what stands where: name, x and z from the middle of the island, the way it looks -------------------------------
def place(x, z, yaw=0.0, k=1.0, yy=None, dy=0.0): a = math.radians(yaw); yy = y(x, z) if yy is None else yy; return [round(float(v), 4) for v in (math.cos(a) * k, 0, -math.sin(a) * k, 0, k, 0, math.sin(a) * k, 0, math.cos(a) * k, x, yy + dy, z)]
BUILD = [('farmhouse', -15, -19, 0), ('barn', 11, -8, 270), ('stable', 6, 22, 220), ('dairy', -36, 22, 30), ('store', -39, -12, 100), ('hayshed', 23, 7, 250), ('sty', -4, 40, 200), ('cottage', -60, -13, 160), ('mill_tower', 60, -40, 235)]
SMALL = [('well', -13, 3, 20), ('hay_cart', 2.5, 0.5, 300), ('wagon', -5, 12.5, 65), ('hay_heap', 18.5, -0.5, 0), ('hay_heap', 28.5, 1.5, 120), ('hay_heap', 1.6, -8.4, 40), ('hay_heap', -4.2, 20.5, 200), ('planks', -34, -5, 80), ('table', -22.5, -9.6, 5), ('handcart', -31.5, 13.5, 200), ('hay_row', 29.5, 11, 65)]
items, solid = [], np.zeros((N, N), np.uint8)
def stand(n, x, z, yaw, size, dy=0.0):
    p = C + [x, z]; a = math.radians(yaw); R = np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]]); c = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]]) * np.array(size) / 2 @ R.T + p; lo = np.median([y(*q) for q in c] + [y(*p)]); items.append({'pack': 'farm', 'asset': n, 'x': place(p[0], p[1], yaw, 1.0, lo, dy)}); cv2.fillPoly(solid, [px(c)], 1, shift=4); return c, lo
info = json.load(open(os.path.join(OUT, 'assets/farm/farm.json')))
for n, x, z, yaw in BUILD:      # the ground is levelled under every house
    p = C + [x, z]; sz = info['assets'][n]['size']; q = in_box(p, sz[0], sz[2], yaw); lev = float(np.median(H[q < 1])); H = lerp(np.full_like(H, lev), H, ss(0.5, 7, q)).astype(np.float32)
for n, x, z, yaw in BUILD: stand(n, x, z, yaw, [info['assets'][n]['size'][0], info['assets'][n]['size'][2]])
for n, x, z, yaw in SMALL: stand(n, x, z, yaw, [info['assets'][n]['size'][0], info['assets'][n]['size'][2]])
MILL = C + [60, -40]
# dry stone walls, laid along lines, each piece standing on the ground it covers
def wall(pts, gap=()):
    p = curve(rel(pts), 0.25); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; L = 3.26; k = 0
    while (k + 1) * L < d[-1]:
        a, b = [np.array([np.interp(v, d, p[:, i]) for i in (0, 1)]) for v in (k * L, (k + 1) * L)]; m = (a + b) / 2; k += 1
        if any(np.hypot(m[0] - C[0] - gx, m[1] - C[1] - gz) < r for gx, gz, r in gap): continue
        ya, yb = y(*a), y(*b); t = b - a; l = np.linalg.norm(t); t = t / l; tilt = np.array([t[0] * l, yb - ya, t[1] * l]) / 6.73; up = np.array([0, 1.0, 0]) * 0.92; side = np.array([-t[1], 0, t[0]]) * 1.15; items.append({'pack': 'farm', 'asset': 'wall_long', 'x': [round(float(v), 4) for v in [*tilt, *up, *side, m[0], (ya + yb) / 2 - 0.06, m[1]]]}); cv2.line(solid, tuple(int(v) for v in px([a])[0] // 16), tuple(int(v) for v in px([b])[0] // 16), 1, 1)
wall([(-20, -60), (-24, -48), (-20, -36), (-6, -30), (12, -30), (28, -36), (34, -50), (26, -64)], [(-22, -41, 3.4)]); wall([(-64, 28), (-50, 26), (-36, 31), (-30, 44), (-36, 60)], [(-40, 29, 3.2)]); wall([(4.5, 41), (6, 50), (1, 57), (-10, 57), (-14, 50), (-12, 42)], [(6, 46, 2.6)])
wall([(-66, 5.6), (-54, 6.6), (-42, 7.6)], []); wall([(-66, -4.6), (-54, -3.8)], [])

# ---- what covers the ground: r grass, g sand, b trail, a earth ------------------------------------------------------
gy, gx = np.gradient(H, S); slope = np.degrees(np.arctan(np.hypot(gx, gy))); hard = solid > 0; sand = np.clip(ss(0.35, -1.0, H + noise(9, 61, 3) * 0.45) * (1 - 0.95 * cliffy * ss(30, 12, np.abs(shore))) + (shore <= 0), 0, 1)
yard_ = np.clip(ss(20, 11, hyp(-12, 2) + noise(9, 71, 3) * 6), 0, 1) * 0.85 * (1 - 0.95 * ss(0.12, 0.40, noise(5, 171, 3)) * ss(4, 9, hyp(-12, 2))); path = np.clip(np.maximum(ss(2.3, 1.1, lane + noise(3, 81, 2) * 0.6), yard_), 0, 1) * (1 - sand); wheat = ss(0.4, -0.2, f_in); mud = np.maximum(ss(9, 4, hyp(-4, 50) + noise(6, 83, 2) * 2) * 0.9, wheat); lav = np.maximum(ss(1.5, -1.5, in_box(C + [78, 14], 20, 20, 20)), ss(1.5, -1.5, in_box(C + [66, -8], 17, 17, 25)))
earth = np.clip(np.maximum(mud, lav * 0.75), 0, 1) * (1 - sand); grass = np.clip((1 - sand) * (1 - path) * (1 - earth * 1.1) * ss(42, 28, slope) * (0.80 + 0.35 * noise(12, 91, 3)), 0, 1) * (1 - blur(hard.astype(float), 1.0)); grass = np.where(hard | (wheat > 0.1), 0, grass)
ctl = (np.dstack([grass, sand, path, earth]) * 255).clip(0, 255).astype(np.uint8); cv2.imwrite(os.path.join(OUT, 'assets/terrain/mooring_control.png'), cv2.cvtColor(ctl, cv2.COLOR_RGBA2BGRA)); np.round(H * 256).astype('<i2').tofile(os.path.join(OUT, 'data/terrain/mooring.i16')); json.dump({'spacing': S, 'size': N, 'origin': [X0, Z0], 'sea': SEA, 'height': 'res://data/terrain/mooring.i16', 'height_scale': 0.00390625, 'control': 'res://assets/terrain/mooring_control.png'}, open(os.path.join(OUT, 'data/terrain/mooring.json'), 'w'), indent=1)

# ---- growing things ---------------------------------------------------------------------------------------------------
_tk = (cv2.dilate(solid, np.ones((3, 3), np.uint8)) | (lane < 2.6).astype(np.uint8) | (f_in < 2).astype(np.uint8) | (lav > 0.2).astype(np.uint8)); plants = {}
def grow(pack, kind, pts, seed, size=(0.85, 1.2), tint=0.0, tilt=0.0, sink=0.0, yaw=None):
    r = np.random.default_rng(seed); L = plants.setdefault((pack, kind), []); [L.append([round(float(a), 2), round(y(a, b) - sink, 2), round(float(b), 2), round(r.uniform(0, 360) if yaw is None else yaw + r.uniform(-12, 12), 1), round(r.uniform(*size), 3), round(r.uniform(-tint, tint), 3), round(r.uniform(0, tilt), 1)]) for a, b in pts]
def scatter(mask, gap, tries, seed):
    r, out, own = np.random.default_rng(seed), [], np.zeros((N, N), np.uint8); idx = np.flatnonzero(mask & (_tk == 0))
    for k in r.choice(idx, min(tries, len(idx) * 2)) if len(idx) else []:
        j, i = divmod(int(k), N)
        if own[j, i] or _tk[j, i]: continue
        cv2.circle(own, (i, j), max(1, int(gap * r.uniform(.75, 1.35) / S)), 1, -1); out.append((xs[i] + r.uniform(-.25, .25), zs[j] + r.uniform(-.25, .25)))
    return out
def split(pts, kinds, seed): r = np.random.default_rng(seed); k = r.choice(len(kinds), len(pts)); return [(kinds[i], [p for p, q in zip(pts, k) if q == i]) for i in range(len(kinds))]
rows = lambda at, w, d, yaw, gx, gz: [C + at + D2(yaw + 90) * u + D2(yaw) * v for u in np.arange(-w / 2, w / 2 + .01, gx) for v in np.arange(-d / 2, d / 2 + .01, gz)]
jit = lambda pts, s, k: [p + np.random.default_rng(k + i).uniform(-s, s, 2) for i, p in enumerate(pts)]
lane1 = [p for i, p in enumerate(LANES[0][14::17]) if i < 6]; t1 = np.gradient(LANES[0], axis=0)[14::17]; grow('farm', 'poplar', [p + s * 5.2 * np.array([-t[1], t[0]]) / np.linalg.norm(t) for p, t in zip(lane1, t1) for s in (1, -1) if y(*(p + s * 5.2 * np.array([-t[1], t[0]]) / np.linalg.norm(t))) > -1.2 and in_box(C + [-60, -13], 13, 12, 160)[int((p[1] - s * 0 - Z0) / S), int((p[0] - X0) / S)] > -2][:11], 3, (0.85, 1.05), 0.15)
orch = [p for p in jit(rows([36, -19], 26, 17, 20, 6.6, 5.7), .5, 5) if lane[int((p[1] - Z0) / S), int((p[0] - X0) / S)] > 2.6]; [grow('farm', k, p, 7 + i, (0.85, 1.15), 0.1) for i, (k, p) in enumerate(split(orch, ['blossom', 'blossom', 'apple'], 11))]
grow('farm', 'vine', rows([66, -8], 15, 15, 25, 2.5, 1.55), 13, (0.85, 1.05), 0.2, yaw=25 + 90); lv = jit(rows([78, 14], 18.5, 18.5, 20, 1.55, .72), .07, 17); [grow('farm', k, p, 19 + i, (0.8, 1.15), 0.0) for i, (k, p) in enumerate(split(lv, ['lavender_a', 'lavender_b'], 23))]
grow('farm', 'olive', scatter((H > 0) & (hyp(-62, 40) < 34) & (hyp(-46, 46) > 17), 8, 60, 29)[:9], 31, (0.85, 1.25), 0.2); edge_wood = (H > 1.2) & (slope < 34) & (shore > 7) & ((hyp(-56, -46) < 24) | (hyp(84, -8) < 17) | ((hyp(30, -72) < 26) & (hyp(8, -52) > 27)) | (hyp(-14, 66) < 15))
wood = scatter(edge_wood, 5.2, 260, 37); [grow('trees', k, p, 41 + i, (0.7, 1.05), 0.4) for i, (k, p) in enumerate(split(wood, ['oak_a', 'oak_b', 'ash_a', 'ash_b', 'aspen_a'], 43))]; bush = scatter((H > 0.2) & (slope < 38) & (shore > 5) & (hyp(-14, 2) > 24) & (f_in > 4) & (hyp(8, -50) > 24), 9, 220, 47); [grow('trees', k, p, 53 + i, (0.6, 1.1), 0.4) for i, (k, p) in enumerate(split(bush, ['bush_a', 'bush_b', 'bush_c'], 59))]
rocks = scatter((shore > -5) & (shore < 4) & ((cliffy > 0.3) | (hyp(-90, -34) < 16) | (hyp(-92, 28) < 14)), 5, 160, 61); [grow('nature', k, p, 67 + i, (0.7, 2.0), tilt=16, sink=0.15) for i, (k, p) in enumerate(split(rocks, ['rock_a', 'rock_b', 'rock_c', 'rock_d', 'rock_e'], 71))]; grow('nature', 'fern_a', [q for q in scatter(edge_wood, 1.9, 420, 73)], 79, (0.7, 1.2), 0.3) if any(n['name'] == 'fern_a' for n in json.load(open(os.path.join(OUT, 'assets/nature/nature.gltf')))['nodes']) else None
a = math.radians(270); items.append({'pack': 'level', 'asset': 'jetty', 'x': [round(v, 4) for v in (math.cos(a), 0, -math.sin(a), 0, 1, 0, math.sin(a), 0, math.cos(a), C[0] - 73.2, 0.0, C[1])]})
# lanterns by the ways, and where each one's light hangs
LAMPS = [(-65.5, 3.6, 90), (-47.5, 6.1, 80), (-26.5, 6.8, 60), (-12.2, -10.6, 270), (3.6, -15.2, 180), (0.2, 14.2, 200), (-6.6, -36.4, 100), (14.2, 23.2, 330), (53.6, -36.4, 45)]; lights = []
for x, z, yaw in LAMPS: p = C + [x, z]; h = y(*p); q = math.radians(yaw); items.append({'pack': 'things', 'asset': 'lantern', 'x': place(p[0], p[1], yaw, 1.0, h, -0.03)}); lights.append([round(float(p[0] + 0.58 * math.cos(q)), 2), round(h + 1.72, 2), round(float(p[1] - 0.58 * math.sin(q)), 2)])
json.dump({'id': 'mooring', 'name': 'Mooring', 'centre': [C[0], 2, C[1]], 'radius': 100, 'lamps': lights, 'items': items, 'plants': [{'pack': a, 'asset': b, 'at': v} for (a, b), v in plants.items() if v]}, open(os.path.join(OUT, 'data/districts/mooring.json'), 'w'), separators=(',', ':'))
g3 = lambda x, z: [round(float(C[0] + x), 2), round(y(C[0] + x, C[1] + z), 3), round(float(C[1] + z), 2)]
json.dump({'centre': C.tolist(), 'mill': {'at': [float(MILL[0]), round(y(*MILL), 3), float(MILL[1])], 'yaw': 235, 'hub': info['hub']}, 'field': {'at': FIELD.tolist(), 'size': FSIZE, 'yaw': FYAW}, 'berth': {'at': [BERTH[0], BERTH[1]]}, 'yard': g3(-12, 4), 'meadow': g3(6, -48), 'pasture': g3(-46, 46), 'mud': g3(-4, 50), 'lane': [[round(float(a), 2), round(float(b), 2)] for a, b in LANES[0][::8]]}, open(os.path.join(OUT, 'data/mooring.json'), 'w'), indent=1)
view = np.clip(0.75 + 0.5 * (gx * 0.7 - gy * 0.7), 0.2, 1.3); rgb = np.dstack([.22 + .55 * sand + .42 * path + .3 * earth, .36 + .3 * grass + .35 * sand + .2 * path, .18 + .35 * sand + .2 * path]) * view[..., None]; rgb[shore <= 0] = np.array([.1, .35, .5]) * (0.5 + 0.5 * ss(-14, SEA, H))[shore <= 0][:, None]; rgb[hard] = [.75, .35, .25]; rgb[wheat > .5] = [.85, .72, .3]; im = (np.clip(rgb, 0, 1)[..., ::-1] * 255).astype(np.uint8); im = cv2.resize(im, None, fx=2, fy=2)
for (a, b), v in plants.items():
    for q in v: cv2.circle(im, (int((q[0] - X0) / S * 2), int((q[2] - Z0) / S * 2)), 5 if a == 'trees' or b in ('poplar', 'apple', 'blossom', 'olive') else 1, {'blossom': (200, 170, 255), 'poplar': (60, 160, 60), 'apple': (60, 200, 80)}.get(b, (200, 90, 160) if 'lav' in b else (40, 110, 40) if a == 'trees' else (90, 90, 90)), -1)
cv2.imwrite('/tmp/gd/mooring.jpg', im); print('land', round(land.sum() * S * S), 'm2, highest', round(float(H.max()), 1), 'items', len(items), 'plants', {b: len(v) for (a, b), v in plants.items()}); print('yard', y(*(C + [-12, 4])), 'berth depth', y(*BERTH), 'mill', y(*MILL))
