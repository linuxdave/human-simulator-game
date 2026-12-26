"""Shapes Great Nibbling Bay: the ground, what grows where, and which building stands where. Everything it writes is plain data that the game reads.
   python3 make_world.py <project folder> [--quick]
Axes: +x east, +y up, -z north. A direction is an angle in degrees from south (+z) towards east (+x), as Godot turns things."""
import json, math, os, sys
import cv2
import numpy as np
from scipy.interpolate import splprep, splev, PchipInterpolator
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as blur
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
OUT = os.path.abspath(sys.argv[1]); N, S = 1024, 0.5; X0, Z0 = -200.0, -250.0; SEA = -2.6
xs, zs = X0 + np.arange(N) * S, Z0 + np.arange(N) * S; X, Z = np.meshgrid(xs, zs); rng = np.random.default_rng(7)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)); lerp = lambda a, b, t: a + (b - a) * t
px = lambda pts: np.round((np.asarray(pts, float) - [X0, Z0]) / S * 16).astype(np.int32)


def fill(pts): m = np.zeros((N, N), np.uint8); cv2.fillPoly(m, [px(pts)], 1, shift=4); return m > 0
def line(pts, w): m = np.zeros((N, N), np.uint8); cv2.polylines(m, [px(pts)], False, 1, max(1, int(round(w / S))), shift=4); return m > 0
def curve(pts, step=0.5, closed=False):
    p = np.array(pts, float)
    if closed: p = np.vstack([p, p[:1]])
    tck, _ = splprep(p.T, s=0, k=min(3, len(p) - 1), per=closed); u = np.linspace(0, 1, 4000); q = np.array(splev(u, tck)).T; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; t = np.linspace(0, d[-1], max(2, int(d[-1] / step))); return np.stack([np.interp(t, d, q[:, i]) for i in range(q.shape[1])], 1)
def noise(scale, seed, octaves=4, gain=0.5):
    out, amp, tot, r = np.zeros((N, N)), 1.0, 0.0, np.random.default_rng(seed)
    for o in range(octaves):
        k = max(2, int(N * S / scale * 2 ** o) + 3); g = cv2.resize(r.random((k, k)).astype(np.float32), (N, N), interpolation=cv2.INTER_CUBIC); out += (g - 0.5) * 2 * amp; tot += amp; amp *= gain
    return out / tot
def dist_in(mask): return edt(mask) * S
def at(field, x, z):
    u, v = np.clip((np.asarray(x) - X0) / S, 0, N - 1.001), np.clip((np.asarray(z) - Z0) / S, 0, N - 1.001); i, j = u.astype(int), v.astype(int); f, h = u - i, v - j
    return field[j, i] * (1 - f) * (1 - h) + field[j, i + 1] * f * (1 - h) + field[j + 1, i] * (1 - f) * h + field[j + 1, i + 1] * f * h


# ---- the coast --------------------------------------------------------------------------------------------------
COAST = curve([(-270, -196), (-190, -190), (-110, -175), (-70, -152), (-34, -136), (-4, -122), (22, -104), (44, -80), (57, -52), (64, -26), (72, -4), (84, 9), (98, 13), (112, 8), (128, 14), (143, 31), (151, 52), (150, 76), (140, 98), (135, 122), (142, 150), (158, 182), (184, 220), (206, 262)])
land = fill(np.vstack([COAST, [(206, 300), (-280, 300), (-280, -196)]])); shore = np.where(land, dist_in(land), -dist_in(~land))
_i = np.round((COAST - [X0, Z0]) / S).astype(int); _k = (_i >= 0).all(1) & (_i < N).all(1); _on, _v = np.zeros((N, N), bool), np.zeros((N, N)); _on[_i[_k, 1], _i[_k, 0]] = True
_v[_i[_k, 1], _i[_k, 0]] = np.where((COAST[_k, 1] > 0) | (COAST[_k, 0] < 40), np.maximum(ss(96, 112, COAST[_k, 0]) + (COAST[_k, 1] > 30), ss(-112, -124, COAST[_k, 1])), 0); _d, (_a, _b) = edt(~_on, return_indices=True); cliffy = np.clip(blur(_v[_a, _b], 9), 0, 1)

# ---- the town and what it stands on -----------------------------------------------------------------------------
TOWN = Glb(os.path.join(OUT, 'assets/town/town.gltf')); LAY = json.load(open(os.path.join(OUT, 'assets/town/layout.json'))); byname = {n['name']: n for n in TOWN.N}
def footprint(items, up=False):
    m = np.zeros((N, N), np.uint8)
    for it in items:
        q = np.array(it['x']).reshape(4, 3)
        for k, (p, no, uv, idx) in TOWN.bake(byname[it['asset']]['mesh']).items():
            t = (p @ q[:3] + q[3])[idx.reshape(-1, 3)]
            if up: c = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); t = t[(np.abs(c[:, 1]) > 0.7 * np.linalg.norm(c, axis=1)) & (t[:, :, 1].max(1) < 1)]
            for tri in px(t[:, :, [0, 2]].reshape(-1, 2)).reshape(-1, 3, 2): cv2.fillConvexPoly(m, tri, 1, shift=4)
    return m > 0
road = footprint([x for x in LAY['layout'] if x['asset'] == 'road_1'], up=True); road = cv2.morphologyEx(road.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5))) > 0

# ---- the seafront row: buildings of the town pack, standing back to back with the old street -------------------
FRONT0, FRONT1 = np.array([38.0, 7.0]), np.array([27.0, -56.0]); T = (FRONT1 - FRONT0) / np.linalg.norm(FRONT1 - FRONT0); NORMAL = np.array([-T[1], T[0]]); FACE = math.degrees(math.atan2(NORMAL[0], NORMAL[1])) % 360
def outline(name):
    return np.concatenate([p for p, *_ in TOWN.bake(byname[name]['mesh']).values()])
def turn(yaw): a = math.radians(yaw); return np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
seafront, s = [], 0.0
for name, front in (('paris_building_4', 137.8), ('paris_building_6', 251.2), ('paris_building_10', 231.2), ('paris_building_2', 156.8)):
    yaw = FACE - front; R = turn(yaw); P = outline(name) @ R.T; t3 = np.array([T[0], 0, T[1]]); n3 = np.array([NORMAL[0], 0, NORMAL[1]]); wall = P[(P[:, 1] > 1.5) & (P[:, 1] < 9)]; a, f = wall @ t3, np.percentile(wall @ n3, 99.0); lo, hi = np.percentile(a, 0.4), np.percentile(a, 99.6)
    o = np.array([FRONT0[0], 0, FRONT0[1]]) + t3 * (s - lo) - n3 * f; o[1] = 0.12; s += hi - lo + 0.02; x = np.vstack([R.T, o]).round(4).reshape(-1).tolist(); seafront.append({'asset': name, 'x': x})
print('seafront', round(s, 1), 'm facing', round(FACE, 1))
def stand(asset, front_, x, z, face, sink=0.0, k=1.0):     # puts a building with its front's middle at x, z, looking towards an angle
    yaw = face - front_; R = turn(yaw); Q = outline(asset) @ R.T * k; n3 = np.array([math.sin(math.radians(face)), 0, math.cos(math.radians(face))]); t3 = np.array([n3[2], 0, -n3[0]]); wall = Q[(Q[:, 1] > 1.5) & (Q[:, 1] < 9)]; f_ = np.percentile(wall @ n3, 99.0); a_ = wall @ t3; o = np.array([x, sink, z]) - n3 * f_ - t3 * (np.percentile(a_, 1) + np.percentile(a_, 99)) / 2; return {'pack': 'town', 'asset': asset, 'x': np.vstack([R.T * k, o]).round(4).reshape(-1).tolist()}
backs = [stand('paris_building_1', 157.8, 66.5, 38.5, 98, 0.1), stand('paris_building_8', 130.8, 68.0, 53.0, 98, 0.1), stand('paris_building_2', 156.8, 44.0, 82.5, 8, 0.1), stand('paris_building_1', 157.8, 28.5, 81.0, 8, 0.1)]
houses = footprint([x for x in LAY['layout'] if x['asset'].startswith('paris_building')] + seafront + backs)
PROM_IN = lambda t, d: FRONT0 + T * t + NORMAL * d      # t metres north along the row, d metres towards the sea
PROM_W = 11.0; prom = fill([PROM_IN(-16, -13), PROM_IN(-16, PROM_W), PROM_IN(s + 13, PROM_W), PROM_IN(s + 13, -9)]) | fill([PROM_IN(-26, 0), PROM_IN(-16, PROM_W), PROM_IN(0, PROM_W), PROM_IN(0, -12), PROM_IN(-14, -14)])
town = fill([(-52, -46), (-30, -52), (22, -58), (34, -58), (52, -20), (56, 8), (66, 26), (70, 60), (54, 86), (18, 84), (0, 60), (-30, 38), (-52, 6)]) | prom
flat = np.clip(1 - edt(~town) * S / 30.0, 0, 1); flat = flat * flat * (3 - 2 * flat)

# ---- hills ------------------------------------------------------------------------------------------------------
away = edt(~town) * S; west = ss(30, -60, X); south = ss(66, 150, Z); hill = (30 * ss(5, 80, away) * np.maximum(west, south) + 20 * ss(110, 230, Z) * ss(120, 10, X) + 10 * ss(-40, -150, X)); hill += noise(120, 3) * 7 * ss(10, 70, away) + noise(34, 5) * 2.4 * ss(6, 40, away) + noise(9, 6, 3) * 0.35 * ss(2, 14, away)
HOME = np.array([103.0, 60.0]); HOME_Y = 13.6
HEAD = curve([(66, 34), (80, 14), (104, -14), (150, -10), (180, 40), (176, 96), (140, 128), (106, 124), (80, 112), (64, 90), (58, 60)], closed=True); inh = fill(HEAD); dh = np.where(inh, dist_in(inh), 0)
head = HOME_Y * ss(0, 32, dh) + noise(26, 11) * 1.5 * ss(4, 30, dh)
CASTLE = np.array([-6.0, 164.0]); castle = np.hypot(X - CASTLE[0], Z - CASTLE[1]); hill = hill + 15 * np.exp(-(castle / 34) ** 2)
H = np.maximum(hill * (1 - flat), 0) ; H = np.where(town, 0, H); H = np.maximum(H, head) + 0.8 * np.minimum(H, head) * 0.0
H += noise(18, 21, 3) * 0.5 * ss(3, 18, away) * ss(6, 20, shore)
beach = SEA + 0.02 + 0.085 * np.maximum(shore, 0) + 0.7 * ss(16, 34, shore) + 1.4 * np.maximum(shore - 27, 0) + noise(7, 31, 3) * 0.10 * ss(1, 8, shore); cliff = SEA + 2.3 * np.maximum(shore, 0) * (0.72 + 0.5 * noise(14, 41, 3)) + noise(5, 42, 3) * 0.9
edge = lerp(beach, cliff, cliffy); soft = 1.2; H = np.where(shore > 0, -soft * np.log(np.exp(-np.clip(H, -40, 60) / soft) + np.exp(-np.clip(edge, -40, 60) / soft)), H)
floor = SEA - 0.05 - 0.075 * np.maximum(-shore, 0) - 3.0 * ss(24, 90, -shore) + noise(20, 51, 3) * 0.35 * ss(2, 20, -shore); floor = lerp(floor, np.minimum(floor, SEA - 1.2 * ss(0, 4, -shore) - 0.09 * np.maximum(-shore, 0)), ss(0.10, 0.80, blur(cliffy, 16))); H = np.where(shore > 0, H, np.maximum(floor, -14))
# the home's lawn, level enough to run about on
dhome = np.hypot(X - HOME[0], Z - HOME[1]); H = lerp(H, HOME_Y + 0.02 * (HOME[1] - Z), 1 - ss(12.5, 23, dhome))

# ---- the trail from the promenade up to the home, and one into the hills --------------------------------------
TRAIL = curve([(53.5, 11.0), (59, 11.8), (66, 15), (74, 22), (80, 31), (86, 39), (92, 47), (97.5, 52.5)]); TRAIL2 = curve([(103, 70), (100, 84), (90, 97), (74, 104), (54, 108), (34, 118), (16, 134), (4, 148), (-2, 158)])
def carve(H, pts, w, y0=None, y1=None):
    k = int(13 / 0.5); y = at(H, pts[:, 0], pts[:, 1]); y = np.convolve(np.pad(y, k, 'edge'), np.ones(2 * k + 1) / (2 * k + 1), 'valid')
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
    if y0 is not None: y = lerp(y0, y, ss(0, 10, d))
    if y1 is not None: y = lerp(y, y1, ss(d[-1] - 10, d[-1], d))
    on = np.zeros((N, N), bool); val = np.zeros((N, N)); i = np.round((pts - [X0, Z0]) / S).astype(int); on[i[:, 1], i[:, 0]] = True; val[i[:, 1], i[:, 0]] = y; dd, (a, b) = edt(~on, return_indices=True); dd *= S; return lerp(val[a, b], H, ss(w, w * 6.5, dd)), dd
H, dt1 = carve(H, TRAIL, 1.5, -1.1, HOME_Y); H, dt2 = carve(H, TRAIL2, 1.2, HOME_Y, None); trail = np.minimum(dt1, dt2)
H = np.where(prom, np.minimum(H, -0.25), H); H = np.where(road, -0.18, H); near = np.maximum(road, prom); rim = edt(~near) * S; H = np.where(~near & (shore > 4) & ~(houses), lerp(np.where(shore > 22, 0.10, H), H, ss(0.4, 5, rim)), H); H = np.where(houses, np.minimum(H, -0.1), H)
seawall = line([PROM_IN(-16, PROM_W), PROM_IN(s + 13, PROM_W)], 0.5)
bd = (X - FRONT0[0]) * NORMAL[0] + (Z - FRONT0[1]) * NORMAL[1] - PROM_W; al = (X - FRONT0[0]) * T[0] + (Z - FRONT0[1]) * T[1]; bside = (bd > -0.3) & (al > -14) & (al < s + 14); H = np.where(bside, np.minimum(H, lerp(-1.15, 0.2, ss(6, 26, bd) * 0)), H)
H = np.where(road | houses | prom, H, blur(H, 0.8)).astype(np.float32)

# ---- what covers the ground: r grass, g sand, b trail, a woodland litter ----------------------------------------
gy, gx = np.gradient(H, S); slope = np.degrees(np.arctan(np.hypot(gx, gy))); town_soft = blur((road | prom | houses).astype(float), 2)
rocky = cliffy * ss(34, 16, np.abs(shore)); sand = np.clip(ss(1.2, -0.7, H + noise(9, 61, 3) * 0.5) * (1 - 0.9 * rocky) * ss(46, 30, shore) + (shore <= 0), 0, 1); woods = np.clip(ss(8, 34, away) * np.maximum(west, south) * (1 - ss(0, 14, dh)) + 0.35 * noise(30, 71) * ss(4, 20, away), 0, 1) * (1 - sand); path = np.clip(ss(1.9, 0.9, trail + noise(3, 81, 2) * 0.5), 0, 1)
grass = np.clip((1 - sand) * (1 - path) * ss(41, 27, slope) * (1 - 0.72 * woods) * (0.72 + 0.4 * noise(12, 91, 3) + 0.15), 0, 1) * (1 - town_soft); grass = np.where(road | prom | houses, 0, grass)
ctl = (np.dstack([grass, sand, path, woods]) * 255).clip(0, 255).astype(np.uint8); cv2.imwrite(os.path.join(OUT, 'assets/terrain/control.png'), cv2.cvtColor(ctl, cv2.COLOR_RGBA2BGRA)); np.round(H * 256).astype('<i2').tofile(os.path.join(OUT, 'data/terrain/height.i16'))
view = np.clip((H - SEA) / 45, 0, 1); shade = np.clip(0.75 + 0.5 * (gx * 0.7 - gy * 0.7), 0.2, 1.3); rgb = np.dstack([0.25 + 0.4 * woods + 0.6 * sand + 0.4 * path, 0.4 + 0.35 * grass + 0.35 * sand, 0.2 + 0.35 * sand]) * shade[..., None]; rgb[shore <= 0] = np.array([0.1, 0.35, 0.5]) * (0.6 + 0.4 * ss(-12, SEA, H))[shore <= 0][:, None]; rgb[houses] = [0.7, 0.3, 0.25]; rgb[road | prom] = [0.6, 0.58, 0.55]; cv2.imwrite('/tmp/shots/map.jpg', (np.clip(rgb, 0, 1)[..., ::-1] * 255).astype(np.uint8))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'make_world_plants.py')).read())
