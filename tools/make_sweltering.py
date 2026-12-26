"""Shapes Sweltering, the jungle island: the ground, what covers it, what stands and grows there.
   python3 make_sweltering.py <project folder>   ->  data/terrain/sweltering.*, assets/terrain/sweltering_control.png, data/districts/sweltering.json, data/sweltering.json
Axes and angles as in make_world.py: +x east, +z south, an angle runs from south towards east. A lagoon lies in the middle, open to the sea in the east."""
import json, math, os, sys
import cv2
import numpy as np
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as blur
from scipy.interpolate import splprep, splev
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); src = open(os.path.join(HERE, 'make_world.py')).read()
exec(src[src.index('OUT = '):src.index('# ---- the coast')].replace('N, S = 1024, 0.5; X0, Z0 = -200.0, -250.0', 'N, S = 512, 0.5; X0, Z0 = 202.0, -548.0'))
C = np.array([330.0, -420.0]); rel = lambda pts: [(C[0] + a, C[1] + b) for a, b in pts]; hyp = lambda x, z: np.hypot(X - C[0] - x, Z - C[1] - z); D2 = lambda th: np.array([math.sin(math.radians(th)), math.cos(math.radians(th))])
def in_box(at_, w, d, yaw): a = math.radians(yaw); dx, dz = X - at_[0], Z - at_[1]; u, v = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a); return np.maximum(np.abs(u) - w / 2, np.abs(v) - d / 2)

# ---- the coast ------------------------------------------------------------------------------------------------------
COAST = curve(rel([(-6, 77), (-32, 79), (-58, 73), (-80, 56), (-95, 28), (-99, -6), (-90, -40), (-68, -67), (-36, -84), (2, -90), (38, -83), (70, -62), (92, -32), (98, 2), (93, 30), (86, 54), (66, 66), (44, 71), (18, 75)]), closed=True)
land = fill(COAST); shore = np.where(land, dist_in(land), -dist_in(~land)); rx, rz = (X - C[0]) / 95, (Z - C[1]) / 85; cliffy = np.clip(blur(np.clip(ss(.30, .75, -rz * .8 - rx * .25), 0, 1), 9), 0, 1)
bump = lambda x, z, r, h, p=2.0: h * np.exp(-(hyp(x, z) / r) ** p)
hill = 2.0 + bump(-46, -42, 30, 12.5, 3.2) + bump(6, -68, 24, 7.0) + bump(-66, 22, 24, 3.2) + bump(76, 46, 15, 6.0, 3) + bump(-24, 44, 18, 1.8) + noise(40, 13) * 1.7 + noise(14, 15) * 0.7 + noise(5, 16, 3) * 0.16
plain = 1 - ss(26, 44, hyp(54, -44)); hill = lerp(hill, 3.0 + noise(30, 17) * 0.5, plain)
beach = SEA + 0.02 + 0.15 * np.maximum(shore, 0) + 0.9 * ss(6, 15, shore) + 0.8 * np.maximum(shore - 12, 0); cliff = SEA + 1.9 * np.maximum(shore, 0) * (0.72 + 0.5 * noise(14, 41, 3)) + noise(5, 42, 3) * 0.8; edge = lerp(beach, cliff, cliffy); soft = 1.0
H = np.where(shore > 0, -soft * np.log(np.exp(-np.clip(hill, -40, 60) / soft) + np.exp(-np.clip(edge, -40, 60) / soft)), hill)
# the lagoon and its way out to the sea
lag = (np.hypot((X - C[0] - 34) / 27, (Z - C[1] - 8) / 18) - 1) * 20 + noise(16, 21, 3) * 3.0; out = curve(rel([(40, 10), (58, 15), (74, 14), (90, 13), (112, 12)])); on = line(out, 1.0); chan = edt(~on) * S - 6.5 + noise(10, 22, 3) * 1.4; wetd = np.minimum(lag, chan)
bank = np.where(wetd > 0, SEA + 0.05 + 0.34 * wetd + 0.4 * np.maximum(wetd - 5, 0), SEA + 0.02 - 0.42 * np.minimum(-wetd, 5.2) - 0.03 * np.maximum(-wetd - 5.2, 0)); H = np.where((shore > 0) & (wetd < 24), -soft * np.log(np.exp(-np.clip(H, -40, 60) / soft) + np.exp(-np.clip(bank, -40, 60) / soft)), H); H = np.where((shore > 0) & (wetd < 0), np.minimum(H, bank), H)
rim = np.minimum.reduce([X - X0, X0 + (N - 1) * S - X, Z - Z0, Z0 + (N - 1) * S - Z]); floor = SEA - 0.05 - 0.085 * np.maximum(-shore, 0) - 3.0 * ss(20, 60, -shore) + noise(20, 51, 3) * 0.3 * ss(2, 20, -shore); floor = np.where(chan < 0, np.minimum(floor, SEA - 2.0), floor)
floor = lerp(floor, np.minimum(floor, SEA - 1.3 * ss(0, 4, -shore) - 0.10 * np.maximum(-shore, 0)), ss(.1, .8, blur(cliffy, 12))); JETTY = np.array([-6.0, 75.0]); BERTH = C + JETTY + [-4.52, 40.0]; dredged = ss(20, 9, np.abs(X - BERTH[0])) * ss(86, 95, Z - C[1]); floor = lerp(floor, np.minimum(floor, SEA - 3.2), dredged)
floor = lerp(np.full_like(floor, -14.0), floor, ss(1.0, 20, rim)); H = np.where(shore > 0, H, np.maximum(floor, -14))

# ---- paths ----------------------------------------------------------------------------------------------------------
LANES = [curve(rel(p)) for p in ([(-6, 73), (-6, 62), (-6, 50), (-8, 38), (-14, 27), (-12, 14), (-4, 2), (2, -10), (12, -18), (26, -19)], [(-14, 27), (-30, 28), (-46, 20), (-62, 10), (-72, 2)], [(-4, 2), (-18, -6), (-34, -10), (-52, -16), (-66, -28), (-70, -44), (-60, -58), (-44, -62), (-30, -54), (-28, -42), (-33, -36)], [(-6, 60), (10, 60), (26, 57), (46, 52), (60, 44), (66, 33), (67, 26)], [(67, 2), (66, -8), (58, -22), (44, -24), (30, -19)], [(60, 44), (70, 46)])]
def carve(H, pts, w, y0=None):
    k = 12; y = at(H, pts[:, 0], pts[:, 1]); y = np.convolve(np.pad(y, k, 'edge'), np.ones(2 * k + 1) / (2 * k + 1), 'valid')
    if y0 is not None: d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]; y = np.where(d < 18, np.maximum(lerp(y0, y, ss(0, 12, d)), y0 + 0.02 * d), y); y = np.convolve(np.pad(y, 6, 'edge'), np.ones(13) / 13, 'valid')
    on = np.zeros((N, N), bool); val = np.zeros((N, N)); i = np.round((pts - [X0, Z0]) / S).astype(int); on[i[:, 1], i[:, 0]] = True; val[i[:, 1], i[:, 0]] = y; dd, (a, b) = edt(~on, return_indices=True); dd *= S; return lerp(blur(val[a, b], 1.5), H, ss(w, w * 4.0, dd)), dd
lane = np.full((N, N), 99.0)
for k, p in enumerate(LANES): H, dd = carve(H, p, 1.5, -0.62 if k == 0 else None); lane = np.minimum(lane, dd)
H = blur(H, 0.7).astype(np.float32); H = np.where(np.abs(rim) < 0.6, -14.0, H).astype(np.float32); y = lambda x, z: float(at(H, x, z))

# ---- what stands where: name, x and z from the middle of the island, the way it looks -------------------------------
def place(x, z, yaw=0.0, k=1.0, yy=None, dy=0.0, tip=0.0): a, b = math.radians(yaw), math.radians(tip); yy = y(x, z) if yy is None else yy; ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b); return [round(float(v), 4) for v in (ca * k, 0, -sa * k, sa * sb * k, cb * k, ca * sb * k, sa * cb * k, -sb * k, ca * cb * k, x, yy + dy, z)]
info = json.load(open(os.path.join(OUT, 'assets/jungle/jungle.json')))['assets']; items, solid = [], np.zeros((N, N), np.uint8)
def stand(n, x, z, yaw, dy=0.0, k=1.0, tip=0.0, pack='jungle', size=None):
    p = C + [x, z]; s = (size or [info[n]['size'][0], info[n]['size'][2]]); a = math.radians(yaw); R = np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]]); c = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]]) * np.array(s) * k / 2 @ R.T + p; lo = np.median([y(*q) for q in c] + [y(*p)]); items.append({'pack': pack, 'asset': n, 'x': place(p[0], p[1], yaw, k, lo, dy, tip)}); cv2.fillPoly(solid, [px(c)], 1, shift=4)
BUILD = [('stupa', -46, -42, 155, 26, 26), ('palace', 26, -32, 180, 19, 18), ('temple', -28, 12, 40, 10, 20), ('lighthouse', 76, 47, 235, 12, 15), ('hut', -72, -7, 75, 7, 7), ('hut', -79, 7, 100, 7, 7), ('hut', -70, 20, 130, 7, 7), ('lookout', 27, 49, 200, 6, 6), ('outpost', -46, 58, 160, 5, 5), ('tent', 14, 65, 190, 6, 6)]
for x, z in ((67, 31.5), (67, -5.0)): H = lerp(np.full_like(H, 2.05), H, ss(4.5, 13, hyp(x, z))).astype(np.float32)      # both ends of the bridge
for n, x, z, yaw, w, d in BUILD:
    q = in_box(C + [x, z], w, d, yaw); lev = float(np.median(H[q < 1])); H = lerp(np.full_like(H, lev), H, ss(0.5, 7, q)).astype(np.float32)
q = in_box(C + [26, -17.6], 32, 11.2, 0); H = lerp(np.full_like(H, 3.02), H, ss(0.3, 6.5, q)).astype(np.float32)      # the forecourt, and room under its steps down to the lagoon
STEPS = (26, -12.0); q = np.maximum(np.abs(X - C[0] - STEPS[0]) - 11.4, np.abs(Z - C[1] - STEPS[1] - 5.0) - 5.8); H = np.where(q <= 0, np.minimum(H, 3.02 - 0.34 * np.clip((Z - C[1] - STEPS[1]) / 0.46 + 1.0, 0, 22) - 0.65), H).astype(np.float32)
for n, x, z, yaw, w, d in BUILD: stand(n, x, z, yaw, size=[w - 1, d - 1])
items.append({'pack': 'jungle', 'asset': 'steps', 'x': place(*(C + STEPS), 0, 1.0, 3.05)}); cv2.fillPoly(solid, [px(np.array(rel([(14, -13.5), (38, -13.5), (38, -2), (14, -2)])))], 1, shift=4)
stand('gate', -6, 48, 0, size=[16, 4]); cv2.fillPoly(solid, [px(np.array(rel([(-9, 44), (-3, 44), (-3, 52), (-9, 52)])))], 0, shift=4)
for n, x, z, yaw, k in (('campfire', 19.5, 61.5, 0, 1), ('obelisk', 12.4, -14.6, 0, 1), ('obelisk', 39.6, -14.6, 0, 1), ('ashoka', -34, -29.5, 0, 1), ('ashoka', -26, -34.5, 0, 1), ('column', -20, 22, 100, 1), ('column', -39, 4, 30, 1), ('sarcophagus', -21.5, 17.5, 40, 1), ('sarcophagus', -25.5, 21.5, 40, 1)): stand(n, x, z, yaw, k=k)
stand('wreck', -57, 71, 62, dy=0.2, tip=-9); b = [y(*(C + [67, 28.5])), y(*(C + [67, -1.5]))]; items.append({'pack': 'jungle', 'asset': 'rope_bridge', 'x': place(C[0] + 67, C[1] + 28.5, 0, 1.0, 2.05, 0.10)}); cv2.line(solid, *[tuple(int(v) for v in px([C + q])[0] // 16) for q in ([67, 30], [67, -4])], 1, 5); a = 0.0; items.append({'pack': 'level', 'asset': 'jetty', 'x': [1, 0, 0, 0, 1, 0, 0, 0, 1, round(C[0] + JETTY[0], 3), 0.0, round(C[1] + JETTY[1], 3)]})
LAMPS = [(-9.6, 63, 0), (-2.6, 40, 180), (-17.5, 29.5, 60), (-0.5, -2, 200), (17, -17, 250), (-68, 7.5, 90), (-36, -27, 30), (30, 60.5, 0), (62, 40.5, 90)]; lights = []
for x, z, yaw in LAMPS: p = C + [x, z]; h = y(*p); q = math.radians(yaw); items.append({'pack': 'things', 'asset': 'lantern', 'x': place(p[0], p[1], yaw, 1.0, h, -0.03)}); lights.append([round(float(p[0] + 0.58 * math.cos(q)), 2), round(h + 1.72, 2), round(float(p[1] - 0.58 * math.sin(q)), 2)])

# ---- what covers the ground: r grass, g sand, b trail, a earth ------------------------------------------------------
gy, gx = np.gradient(H, S); slope = np.degrees(np.arctan(np.hypot(gx, gy))); hard = solid > 0; sand = np.clip(ss(0.35, -1.0, H + noise(9, 61, 3) * 0.45) * (1 - 0.95 * cliffy * ss(30, 12, np.abs(shore))) + (shore <= 0) + ss(1.2, -0.5, wetd), 0, 1); court = ss(1.0, -1.0, in_box(C + [26, -17.8], 29, 9.6, 0)); path = np.clip(np.maximum(ss(2.1, 0.9, lane + noise(3, 81, 2) * 0.7), court * 0.9), 0, 1) * (1 - sand)
open_ = np.clip(1 - ss(30, 46, hyp(54, -44)), 0, 1); mud = ss(11, 5, hyp(-52, 40) + noise(6, 83, 2) * 2); deepwood = np.clip(ss(4, 9, shore) * (1 - open_) * (0.55 + 0.6 * noise(14, 85, 3)), 0, 1); earth = np.clip(np.maximum(mud, deepwood * 0.8), 0, 1) * (1 - sand) * (1 - path); grass = np.clip((1 - sand) * (1 - path) * (1 - mud) * ss(44, 30, slope) * (0.75 + 0.35 * noise(12, 91, 3)) * (1 - 0.45 * deepwood), 0, 1) * (1 - blur(hard.astype(float), 1.0)); grass = np.where(hard, 0, grass)
ctl = (np.dstack([grass, sand, path, earth]) * 255).clip(0, 255).astype(np.uint8); cv2.imwrite(os.path.join(OUT, 'assets/terrain/sweltering_control.png'), cv2.cvtColor(ctl, cv2.COLOR_RGBA2BGRA)); np.round(H * 256).astype('<i2').tofile(os.path.join(OUT, 'data/terrain/sweltering.i16')); json.dump({'spacing': S, 'size': N, 'origin': [X0, Z0], 'sea': SEA, 'height': 'res://data/terrain/sweltering.i16', 'height_scale': 0.00390625, 'control': 'res://assets/terrain/sweltering_control.png'}, open(os.path.join(OUT, 'data/terrain/sweltering.json'), 'w'), indent=1)

# ---- growing things ---------------------------------------------------------------------------------------------------
_tk = (cv2.dilate(solid, np.ones((5, 5), np.uint8)) | (lane < 2.3).astype(np.uint8) | (court > .2).astype(np.uint8) | (hyp(19, 62) < 7).astype(np.uint8) | (hyp(-52, 40) < 9).astype(np.uint8)); plants = {}
def grow(kind, pts, seed, size=(0.85, 1.2), tint=0.0, tilt=0.0, sink=0.0, pack='jungle'):
    r = np.random.default_rng(seed); L = plants.setdefault((pack, kind), []); [L.append([round(float(a), 2), round(y(a, b) - sink, 2), round(float(b), 2), round(r.uniform(0, 360), 1), round(r.uniform(*size), 3), round(r.uniform(-tint, tint), 3), round(r.uniform(0, tilt), 1)]) for a, b in pts]
def scatter(mask, gap, tries, seed, keep=True):
    r, out_, own = np.random.default_rng(seed), [], np.zeros((N, N), np.uint8); idx = np.flatnonzero(mask & (_tk == 0) & (H > SEA + 0.25))
    for k in r.choice(idx, min(tries * 6, len(idx) * 2)) if len(idx) else []:
        j, i = divmod(int(k), N)
        if own[j, i]: continue
        cv2.circle(own, (i, j), max(1, int(gap * r.uniform(.75, 1.35) / S)), 1, -1); out_.append((xs[i] + r.uniform(-.25, .25), zs[j] + r.uniform(-.25, .25)))
        if len(out_) >= tries: break
    return out_
def mix(pts, kinds, seed, **kw): r = np.random.default_rng(seed); k = r.choice(len(kinds), len(pts)); [grow(kinds[i], [p for p, q in zip(pts, k) if q == i], seed + i + 1, **kw) for i in range(len(kinds))]
wild = (shore > 7) & (open_ < 0.35) & (wetd > 4) & (slope < 36); grove = (np.abs(X - C[0] + 6) < 34) & (np.abs(Z - C[1] - 46) < 7) & (np.abs(X - C[0] + 6) > 9)
grow('banyan', rel([(-58, 40 - 14)]) + rel([(4, 22), (-14, -30)]), 3, (0.85, 1.1), 0.1); mix(scatter(wild, 7.5, 60, 5), ['teak', 'teak', 'fig'], 6, size=(0.75, 1.15), tint=0.25); mix(scatter(wild | (open_ > .3) & (wetd < 10) & (wetd > 3), 4.6, 150, 7), ['palm', 'palm_areca', 'palm_areca', 'banana', 'palm_tall'], 8, size=(0.8, 1.2), tint=0.25, tilt=6)
mix(scatter((shore > 5) & (shore < 14) & (cliffy < .4), 6.5, 60, 9), ['palm', 'palm_tall', 'palm_royal'], 10, size=(0.8, 1.15), tint=0.2, tilt=9); mix(scatter((wetd > 2) & (wetd < 9) & (shore > 6), 6.0, 34, 11), ['palm_royal', 'banana', 'fan'], 12, size=(0.8, 1.15), tint=0.2, tilt=6)
mix(scatter(grove & (shore > 6), 2.6, 60, 13), ['bamboo_a', 'bamboo_b'], 14, size=(0.8, 1.1), tint=0.2); mix(scatter(wild & (noise(18, 95, 2) > 0.15), 3.4, 70, 15), ['bamboo_a', 'bamboo_b', 'banana'], 16, size=(0.75, 1.1), tint=0.2); grow('baobab', rel([(46, -58), (66, -46), (52, -36), (76, -30), (40, -46)]), 17, (0.75, 1.1), 0.1)
under = (shore > 6) & (open_ < 0.5) & (wetd > 1.5) & (slope < 42); mix(scatter(under, 2.5, 420, 21), ['bush_big', 'bush_small', 'shrub_palm', 'fan', 'plant_a', 'shrub_a', 'shrub_b'], 22, size=(0.7, 1.25), tint=0.3); mix(scatter(under, 1.7, 620, 23), ['ferns', 'plant_low', 'shrub_a', 'shrub_b', 'plant_a', 'ferns'], 24, size=(0.6, 1.2), tint=0.3); grow('shrub_flower', scatter(under & (lane < 8), 4.0, 46, 25), 26, (0.8, 1.2), 0.0); grow('shrub_flower', rel([(17 + i * 2.6, -22.5) for i in range(8)]), 27, (0.7, 0.9))
grow('reeds', scatter((wetd > -1.2) & (wetd < 1.6) & (shore > 0) & (noise(9, 96, 2) > -0.15), 1.3, 130, 27), 28, (0.8, 1.4), 0.2) if False else None
def wet(mask, gap, tries, seed):
    r, out_, own = np.random.default_rng(seed), [], np.zeros((N, N), np.uint8); idx = np.flatnonzero(mask & (_tk == 0))
    for k in r.choice(idx, min(tries * 6, len(idx) * 2)) if len(idx) else []:
        j, i = divmod(int(k), N)
        if own[j, i]: continue
        cv2.circle(own, (i, j), max(1, int(gap * r.uniform(.75, 1.35) / S)), 1, -1); out_.append((xs[i], zs[j]))
        if len(out_) >= tries: break
    return out_
grow('reeds', wet((lag > -1.6) & (lag < 1.2) & (shore > 4) & (noise(9, 96, 2) > -0.1), 1.1, 150, 29), 30, (0.8, 1.4), 0.2); grow('cane', wet((lag > -0.5) & (lag < 3) & (shore > 6) & (noise(11, 97, 2) > 0.1), 2.2, 40, 31), 32, (0.7, 1.1), 0.2)
rocks = wet((shore > -5) & (shore < 4) & ((cliffy > 0.3) | (hyp(76, 47) < 22) | (hyp(-90, 34) < 16)) & (np.abs(chan) > 3), 4.6, 150, 61); r = np.random.default_rng(71); k = r.choice(5, len(rocks)); [grow('rock_' + 'abcde'[i], [p for p, q in zip(rocks, k) if q == i], 67 + i, (0.7, 2.1), tilt=16, sink=0.15, pack='nature') for i in range(5)]
json.dump({'id': 'sweltering', 'name': 'Sweltering', 'centre': [C[0], 2, C[1]], 'radius': 105, 'lamps': lights, 'items': items, 'plants': [{'pack': a, 'asset': b, 'at': v} for (a, b), v in plants.items() if v]}, open(os.path.join(OUT, 'data/districts/sweltering.json'), 'w'), separators=(',', ':'))
g3 = lambda x, z: [round(float(C[0] + x), 2), round(y(C[0] + x, C[1] + z), 3), round(float(C[1] + z), 2)]
json.dump({'centre': C.tolist(), 'lagoon': {'at': [C[0] + 34, C[1] + 8], 'radii': [27, 18]}, 'lighthouse': [*items[3]['x'][9:]], 'mud': g3(-52, 40), 'camp': g3(19, 60), 'fire': g3(19.5, 61.5), 'court': g3(26, -17), 'huts': g3(-66, 6), 'berth': BERTH.tolist(), 'jetty': [float(C[0] + JETTY[0]), 0.0, float(C[1] + JETTY[1])]}, open(os.path.join(OUT, 'data/sweltering.json'), 'w'), indent=1)
view = np.clip(0.75 + 0.5 * (gx * 0.7 - gy * 0.7), 0.2, 1.3); rgb = np.dstack([.22 + .55 * sand + .42 * path + .2 * earth, .36 + .3 * grass + .35 * sand + .2 * path, .16 + .35 * sand + .2 * path]) * view[..., None]; under_ = H < SEA; rgb[under_] = np.array([.1, .45, .55]) * (0.4 + 0.6 * ss(-9, SEA, H))[under_][:, None]; rgb[hard] = [.75, .35, .25]; im = (np.clip(rgb, 0, 1)[..., ::-1] * 255).astype(np.uint8); im = cv2.resize(im, None, fx=2, fy=2)
for (a, b), v in plants.items():
    for q in v: big = b in ('banyan', 'teak', 'fig', 'baobab') or b.startswith('palm'); cv2.circle(im, (int((q[0] - X0) / S * 2), int((q[2] - Z0) / S * 2)), 11 if b == 'banyan' else 6 if big else 2, (60, 200, 80) if b.startswith('palm') else (30, 110, 30) if big else (70, 70, 200) if b == 'shrub_flower' else (60, 220, 200) if b.startswith('bamboo') else (50, 140, 60), -1 if not big else 1)
cv2.imwrite('/tmp/gd/sweltering.jpg', im); print('land', round(land.sum() * S * S), 'm2, highest', round(float(H.max()), 1), 'items', len(items), 'plants', {b: len(v) for (a, b), v in plants.items()}); print('berth', BERTH, y(*BERTH), 'lagoon', y(*(C + [34, 8])), 'bridge ends', b if isinstance(b, list) else '')
