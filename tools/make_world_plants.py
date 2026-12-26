# continues make_world.py: where the things stand and grow
D2 = lambda th: np.array([math.sin(math.radians(th)), math.cos(math.radians(th))])
HOME_YAW = 222.0; f, rgt = D2(HOME_YAW), D2(HOME_YAW + 90); LA = HOME - rgt * 7.6 + f * 1.4; LB = np.array([57.5, -9.5]); dv = LB - LA; ZLEN = np.linalg.norm(dv); ZYAW = math.degrees(math.atan2(dv[0], dv[1])); u = dv / ZLEN
ya, yb = float(at(H, *LA)), float(at(H, *LB)); DECKB = 3.2; A3, B3 = [LA[0] + u[0] * 1.65, ya + 3.2 + 3.2, LA[1] + u[1] * 1.65], [LB[0] + u[0] * 2.0, yb + DECKB + 3.35, LB[1] + u[1] * 2.0]
# clear the air under the cable
s_ = (X - A3[0]) * u[0] + (Z - A3[2]) * u[1]; w_ = np.abs((X - A3[0]) * u[1] - (Z - A3[2]) * u[0]); t_ = np.clip(s_ / (ZLEN - 1), 0, 1); cable = lerp(A3[1], B3[1], t_) - 4 * 1.5 * t_ * (1 - t_); lim = cable - 5.2 + 2.2 * ss(3, 9, w_) * 4; H = np.where((s_ > 5) & (s_ < ZLEN - 8), np.minimum(H, lim), H).astype(np.float32)
H = np.where(trail < 5, blur(H, 1.6), H).astype(np.float32); H = np.where(road | prom, np.minimum(H, -0.18), H).astype(np.float32)
np.round(H * 256).astype('<i2').tofile(os.path.join(OUT, 'data/terrain/height.i16'))
gy, gx = np.gradient(H, S); slope = np.degrees(np.arctan(np.hypot(gx, gy)))
y = lambda x, z: float(at(H, x, z))
def place(x, z, yaw=0.0, k=1.0, yy=None, dy=0.0): a = math.radians(yaw); yy = y(x, z) if yy is None else yy; return [round(float(v), 4) for v in (math.cos(a) * k, 0, -math.sin(a) * k, 0, k, 0, math.sin(a) * k, 0, math.cos(a) * k, x, yy + dy, z)]
def walkable(path, most=0.8, low=6.0):      # a fence does not climb down a cliff: the steep stretches are left out
    out = [[]]
    for a in path:
        if out[-1] and (a[1] < low or abs(a[1] - out[-1][-1][1]) / max(math.hypot(a[0] - out[-1][-1][0], a[2] - out[-1][-1][2]), 1e-6) > most): out.append([])
        if a[1] >= low: out[-1].append(a)
    return [o for o in out if len(o) > 2]
def pts3(p, dy=0.0): return [[round(float(a), 3), round(y(a, b) + dy, 3), round(float(b), 3)] for a, b in p]

P0, P1 = -26.0, s + 13.0
fence1 = np.array([TRAIL[i] + 2.3 * np.array([-(TRAIL[i + 1] - TRAIL[i])[1], (TRAIL[i + 1] - TRAIL[i])[0]]) / np.linalg.norm(TRAIL[i + 1] - TRAIL[i]) for i in range(24, len(TRAIL) - 14, 5)])
rim_pts = [p for p in curve([(92, 21), (104, 23), (118, 21), (130, 28), (138, 42), (141, 58), (138, 76), (130, 92)], 2.4)]
gar = [HOME + f * a + rgt * b for a, b in ((8.2, 9.5), (8.2, 7.2), (8.2, 4.9), (8.2, 2.6))]; gar2 = [HOME + f * a + rgt * b for a, b in ((8.2, 9.5), (5.6, 9.7), (3.0, 9.8), (0.4, 9.8), (-2.2, 9.7), (-4.8, 9.5))]
plan = {'home': {'at': [HOME[0], y(*HOME), HOME[1]], 'yaw': HOME_YAW}, 'zipline': {'a': A3, 'b': B3, 'sag': 1.5, 'deck_a': 3.2, 'deck_b': DECKB, 'yaw': ZYAW},
        'promenade': {'origin': FRONT0.tolist(), 'along': T.tolist(), 'out': NORMAL.tolist(), 'width': PROM_W, 't0': -16.0, 't1': P1, 'steps': [-4.0, 15.0, 42.0], 'aprons': [[-27, -16, -8, 7.5], [-16, 0, -14.5, -0.6], [s + 0.5, P1, -7, -0.6]]}, 'fences': [pts3(fence1), *walkable(pts3(rim_pts)), pts3(gar), pts3(gar2)]}
json.dump(plan, open(os.path.join(OUT, 'data/world_plan.json'), 'w'), indent=1)

# ---- growing things --------------------------------------------------------------------------------------------
taken = np.zeros((N, N), bool); taken |= road | prom | cv2.dilate(houses.astype(np.uint8), np.ones((5, 5))).astype(bool) | (trail < 2.2) | ((w_ < 3.2) & (s_ > 0) & (s_ < ZLEN)); lawn = dhome < 13; block = lambda x, z, r: cv2.circle(_tk, tuple(int(v) for v in px([(x, z)])[0] // 16), max(1, int(r / S)), 1, -1)
_tk = taken.astype(np.uint8)
def scatter(mask, gap, tries, seed, grow=None):
    r, out, own = np.random.default_rng(seed), [], np.zeros((N, N), np.uint8); idx = np.flatnonzero(mask & (_tk == 0))
    if not len(idx): return out
    for k in r.choice(idx, min(tries, len(idx) * 2)):
        j, i = divmod(int(k), N)
        if own[j, i] or _tk[j, i]: continue
        g = gap * r.uniform(0.75, 1.35); cv2.circle(own, (i, j), max(1, int(g / S)), 1, -1); out.append((xs[i] + r.uniform(-.25, .25), zs[j] + r.uniform(-.25, .25)))
    return out
def group(pack, kinds, weights, points, seed, size=(0.85, 1.2), sink=0.0, tint=0.0, tilt=0.0):
    r = np.random.default_rng(seed); by = {k: [] for k in kinds}; w = np.array(weights, float); w /= w.sum()
    for x, z in points: by[kinds[r.choice(len(kinds), p=w)]].append([round(float(x), 2), round(y(x, z) - sink, 2), round(float(z), 2), round(r.uniform(0, 360), 1), round(r.uniform(*size), 3), round(r.uniform(-tint, tint), 3), round(r.uniform(0, tilt), 1)])
    return [{'pack': pack, 'asset': k, 'at': v} for k, v in by.items() if v]
near_town = away < 120; dcastle = np.hypot(X - CASTLE[0], Z - CASTLE[1]); wood = ((woods > 0.28) & (slope < 40) & (shore > 6) & (H > 1.2)); headl = inh & (shore > 9) & (H > 6) & (slope < 32) & ~lawn
hills, headland, coast = [], [], []
special = [('pine_a', 110, 80, 1.05), ('oak_a', 92, 74, 1.0), ('pine_b', 121, 66, 1.1), ('oak_b', 88, 60, 1.05), ('pine_b', 97, 82, .95), ('pine_a', 72, 44, 1.0), ('pine_b', 66, 38, 1.0), ('oak_a', 70, 58, 1.0), ('pine_a', 64, 50, 1.08), ('ash_b', 76, 66, 1.0), ('pine_b', 62, 60, 1.0), ('oak_b', 58, 70, 1.05), ('pine_b', 60, 22, .8), ('aspen_a', 82, 78, 1.0), ('aspen_b', 78, 84, 1.0)]
for k, x, z, q in special: block(x, z, 2.2)
trees = scatter(wood & (away < 95), 5.0, 26000, 1); [block(a, b, 1.6) for a, b in trees]; hills += group('trees', ['oak_a', 'oak_b', 'oak_c', 'ash_a', 'ash_b', 'aspen_a', 'aspen_b', 'pine_a', 'pine_b'], [3, 3, 2, 2, 2, 1.3, 1.3, 2.4, 2.4], trees, 2, (0.8, 1.25), 0.15, 1.0)
far = scatter(wood & (away >= 95) & (dcastle > 17), 7.5, 30000, 3); hills += group('trees', ['oak_a', 'ash_a', 'aspen_a', 'pine_a', 'pine_b'], [3, 2, 1, 3, 2], far, 4, (0.9, 1.35), 0.2, 1.0)
headland += [{'pack': 'trees', 'asset': k, 'at': [[x, round(y(x, z) - .1, 2), z, (i * 77) % 360, q, 0.0, 0]]} for i, (k, x, z, q) in enumerate(special)]; more = scatter(headl & (dhome > 20), 11, 700, 5); headland += group('trees', ['pine_b', 'oak_c', 'pine_c'], [3, 1.4, 2], more, 6, (0.8, 1.1), 0.1, 1.0)
back = (away < 26) & ~town & (shore > 20) & (H < 9) & (slope < 35) & ~headl; hills += group('trees', ['oak_b', 'ash_b', 'pine_b', 'oak_a', 'aspen_b'], [3, 2, 2, 2, 1], scatter(back & (rim > 6), 6.0, 5000, 7), 8, (0.8, 1.15), 0.1, 1.0); inside = town & (rim > 5) & ~houses & (shore > 26); hills += group('trees', ['oak_c', 'ash_b', 'pine_b', 'pine_c'], [2, 2, 2, 2], scatter(inside, 6.5, 2500, 17), 18, (0.8, 1.1), 0.1, 1.0)
hills += group('trees', ['bush_a', 'bush_b', 'bush_c'], [3, 2, 2], scatter((wood | back) & (away < 60), 3.6, 9000, 9), 10, (0.7, 1.5), 0.05, 1.0); headland += group('trees', ['bush_a', 'bush_b', 'bush_c'], [2, 1, 3], scatter(headl & (dhome > 14), 6.5, 1600, 11), 12, (0.6, 1.3), 0.05, 1.0)
hills += group('nature', ['fern_a', 'fern_b', 'fern_c', 'fern_d'], [2, 2, 2, 2], scatter((wood | back) & (away < 45), 1.5, 14000, 13), 14, (0.8, 1.7), 0.02, 0.6); hills += group('nature', ['rock_a', 'rock_b', 'rock_c', 'rock_d', 'rock_e'], [2, 2, 1, 1, 1], scatter(wood & (away < 90), 14, 2500, 15), 16, (0.5, 1.5), 0.2, 0.3, 14)
shoreline = (shore > -5) & (shore < 5) & (rocky > 0.4); coast += group('nature', ['rock_a', 'rock_b', 'rock_c', 'rock_d', 'rock_e', 'rock_f'], [3, 3, 2, 2, 2, 1], scatter(shoreline & (X > 60), 3.2, 1500, 21), 22, (0.8, 2.6), 0.35, 0.3, 25); coast += group('nature', ['rock_a', 'rock_b', 'rock_d'], [1, 1, 1], scatter((shore > -7) & (shore < 6) & (rocky < 0.3) & (X > 8) & (Z < 14), 9, 260, 23), 24, (0.35, 1.1), 0.25, 0.3, 20)
coast += group('nature', ['pebble_a', 'pebble_b', 'pebble_c', 'pebble_d', 'pebble_e'], [1, 1, 1, 1, 1], scatter((shore > -3) & (shore < 9) & (X > 8) & (X < 112), 1.3, 1500, 25), 26, (0.5, 1.6), 0.03, 0.4, 30); headland += group('nature', ['rock_a', 'rock_b', 'rock_c', 'rock_d', 'rock_e'], [1, 1, 1, 1, 1], scatter(headl & (dhome > 16), 10, 500, 27), 28, (0.4, 1.2), 0.25, 0.3, 14)
# cliffs: photographed rock faces leaning on the shaped ground, looking out to sea
c_i = [i for i in range(0, len(COAST)) if COAST[i, 0] > 100 and 6 < COAST[i, 1] < 190]; cl, last = [], None; r = np.random.default_rng(31)
for i in c_i:
    if last is not None and np.linalg.norm(COAST[i] - last) < 13.0: continue
    last = COAST[i]; tan = COAST[min(i + 4, len(COAST) - 1)] - COAST[max(i - 4, 0)]; tan /= np.linalg.norm(tan); out = np.array([tan[1], -tan[0]]); out = out if at(shore, *(last + out * 6)) < 0 else -out; yaw = math.degrees(math.atan2(out[0], out[1])); big = len(cl) % 2 == 0; k = r.uniform(1.0, 1.25)
    p = last - out * (2.2 if big else 1.6); cl.append({'pack': 'nature', 'asset': 'cliff_a' if big else 'cliff_b', 'x': place(p[0], p[1], yaw - 180, k, SEA - 2.2 + r.uniform(-.5, .4))})
# and on the steep banks that people walk past, inland of the water
st = scatter((slope > 48) & (H > 0.5) & (shore > 7) & (X > 60) & (X < 150) & (Z < 110) & (trail > 4.5), 9.5, 900, 33)
for x, z in st:
    g = np.array([-at(gx, x, z), -at(gy, x, z)]); g /= np.linalg.norm(g) + 1e-9
    if min(at(trail, x + g[1] * q + g[0] * w, z - g[0] * q + g[1] * w) for q in range(-9, 10, 2) for w in (-4, 0, 3)) < 2.6 or min(at(shore, x + g[1] * q, z - g[0] * q) for q in (-8, 0, 8)) < 3: continue
    yaw = math.degrees(math.atan2(g[0], g[1])); k = r.uniform(0.62, 0.9); q = np.array([x, z]) - g * 0.6; cl.append({'pack': 'nature', 'asset': 'cliff_b', 'x': place(q[0], q[1], yaw - 180 + r.uniform(-8, 8), k, y(x, z) - 4.6 * k)})
castle_y = float(at(H, *CASTLE)); ruins = [{'pack': 'nature', 'asset': 'ruin_a', 'x': place(CASTLE[0], CASTLE[1], 20, 1.35, castle_y - 5.5)}]
count = lambda L: sum(len(g['at']) for g in L); print('height', H.min().round(1), H.max().round(1), 'home', at(H, *HOME).round(2), 'zip', np.round(A3, 1), np.round(B3, 1), round(ZLEN, 1), 'plants', count(hills), count(headland), count(coast), 'cliffs', len(cl), 'trees', len(trees), len(far))

# ---- districts --------------------------------------------------------------------------------------------------
lamps, extra = [], []
def on_prom(t, d): q = PROM_IN(t, d); return float(q[0]), float(q[1])
along = math.degrees(math.atan2(T[0], T[1])); Yp = 0.165
for k in range(8):
    x, z = on_prom(-11 + k * 11.5, 8.0); extra.append({'pack': 'town', 'asset': 'paris_streetlight_01b_1', 'x': place(x, z, FACE + 90, 1, Yp)}); lamps.append([round(x, 2), 4.0, round(z, 2)]); extra.append({'pack': 'town', 'asset': 'streetlight_flowers_group_1', 'x': place(x, z, FACE + 90, 1, Yp + 3.02)})
for k in range(7):
    x, z = on_prom(-5 + k * 11.5, 9.9); extra.append({'pack': 'nature', 'asset': 'quiver', 'x': place(x, z, k * 67, 0.95 + 0.1 * (k % 3), Yp + 0.42)}); extra.append({'pack': 'town', 'asset': 'paris_plant_pot_1', 'x': place(x, z, 0, 1.75, Yp)})
def table(t, d, a, n=3):
    x, z = on_prom(t, d); extra.append({'pack': 'town', 'asset': 'paris_table_1', 'x': place(x, z, a, 1, Yp)})
    return [{'kind': 'chair', 'at': [round(x + 0.86 * math.sin(math.radians(a + q * 360 / n + 20)), 3), Yp + 0.02, round(z + 0.86 * math.cos(math.radians(a + q * 360 / n + 20)), 3)], 'yaw': round((a + q * 360 / n + 20 + 180) % 360, 1)} for q in range(n)]
props = []
for t_, a in ((3, 10), (6.4, 70), (9.6, 30), (27, 50), (30.4, 5), (46, 80), (49.6, 35), (53, 15)): props += table(t_, 1.75, a)
for t_ in (1, 13, 23.5, 34, 43, 56.5): x, z = on_prom(t_, 0.55); extra.append({'pack': 'town', 'asset': 'conifer_1' if int(t_) % 2 else 'paris_plant_pot_1', 'x': place(x, z, t_ * 50, 0.9 if int(t_) % 2 else 1.3, Yp)})
def dist(id, name, centre, radius, **kw): json.dump({'id': id, 'name': name, 'centre': centre, 'radius': radius, **kw}, open(os.path.join(OUT, f'data/districts/{id}.json'), 'w'), separators=(',', ':'))
LOOSE = {'paris_bistro_chair_1': 'chair', 'paris_bistro_interior_chair_1': 'cafe_chair', 'paris_trashcan_01a_1': 'bin_a', 'paris_trashcan_01b_1': 'bin_b'}
def front(asset):       # which way a chair faces: away from its own back
    P = outline(asset); h = P[:, 1].max(); top_, seat = P[P[:, 1] > h * 0.75], P[(P[:, 1] > h * 0.35) & (P[:, 1] < h * 0.55)]; d = seat[:, [0, 2]].mean(0) - top_[:, [0, 2]].mean(0); return math.degrees(math.atan2(d[0], d[1]))
CHAIR = front('paris_bistro_chair_1'); loose_town = [{'kind': LOOSE[i['asset']], 'x': i['x']} for i in LAY['layout'] if i['asset'] in LOOSE]
for p in props: p['yaw'] = round((p['yaw'] - CHAIR) % 360, 1)
town_items = [{'pack': 'town', 'asset': i['asset'], 'x': i['x']} for i in LAY['layout'] if i['asset'] not in LOOSE]; street = [i for i in town_items if 'streetlight_01' in i['asset']]
dist('old_town', 'Old Nibbling', [5, 0, 12], 80, items=town_items + backs, props=loose_town, lamps=[[i['x'][9], i['x'][10] + 3.9, i['x'][11]] for i in street])
dist('seafront', 'The Seafront', [46, 0, -20], 90, items=[{'pack': 'town', **i} for i in seafront] + [{'pack': 'level', 'asset': 'promenade', 'x': place(0, 0, 0, 1, 0)}, {'pack': 'level', 'asset': 'zip_landing', 'x': place(LB[0], LB[1], ZYAW, 1, yb)}] + extra, lamps=lamps, plants=coast, props=props)
lx = place(LA[0], LA[1], ZYAW, 1, ya); hx = place(HOME[0], HOME[1], HOME_YAW, 1, y(*HOME)); dist('headland', 'Homehead', [104, 13, 58], 90, items=[{'pack': 'level', 'asset': 'home', 'x': hx}, {'pack': 'level', 'asset': 'zip_launch', 'x': lx}, {'pack': 'level', 'asset': 'fences', 'x': place(0, 0, 0, 1, 0)}] + cl, plants=headland)
dist('hills', 'Nibbling Woods', [-10, 10, 90], 260, items=ruins, plants=hills)
json.dump({'spacing': S, 'size': N, 'origin': [X0, Z0], 'sea': SEA, 'height': 'res://data/terrain/height.i16', 'height_scale': 1 / 256, 'control': 'res://assets/terrain/control.png'}, open(os.path.join(OUT, 'data/terrain/terrain.json'), 'w'), indent=1)
