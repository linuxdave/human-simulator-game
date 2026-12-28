"""Central Snack, the great park of New Nibbling: its hills and its pond, its paths, what grows in it, where its lamps and benches stand. Drawn by hand below, in metres from the middle of the island (x to the east, y to the south).

    PY=/Applications/Blender.app/Contents/Resources/*/python/bin/python3.13
    $PY tools/city_dress/park.py [picture.png]
-> .godot/city_build/park.npz (for lay_park.py), data/city_dress/park.json (for the game), .godot/city_build/{lamps,sets}_park.json (for light.py and furnish.py)"""
import json, math, os, struct, sys, zlib
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); ROOT = os.path.abspath(os.path.join(HERE, "..", "..")); WORK = os.path.join(ROOT, ".godot", "city_build")
from geo2 import *
from plan_city import CX, CZ

X0, X1, Y0, Y1, G = -106.0, 150.0, -122.0, 4.0, 0.5
W, H = int((X1 - X0) / G) + 1, int((Y1 - Y0) / G) + 1; X, Y = np.meshgrid(X0 + np.arange(W) * G, Y0 + np.arange(H) * G); XY = np.stack([X.ravel(), Y.ravel()], 1)
WALK = 3.39; WATER = -0.55		# the water of the pond, against the pavements round about
inside_ = sample(np.load(os.path.join(WORK, "survey.npz"))["park"], XY).reshape(H, W)		# how far inside its edge
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
out_of = lambda t: np.array([-t[1], t[0]])


def noise(size, seed, x=X, y=Y):
	r = np.random.default_rng(seed); T = r.random((256, 256)); u, v = x / size + 91.3, y / size + 57.9; i, j = np.floor(u).astype(int), np.floor(v).astype(int); a, b = u - i, v - j; a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b); t = lambda p, q: T[q % 256, p % 256]
	return (t(i, j) * (1 - a) + t(i + 1, j) * a) * (1 - b) + (t(i, j + 1) * (1 - a) + t(i + 1, j + 1) * a) * b
def curve(P, closed=False, step=1.0):
	"""A soft line through its points, a point every so many metres."""
	P = np.array(P, float); n = len(P); out = []
	for i in range(n if closed else n - 1):
		a, b, c, d = (P[(i + k) % n] for k in (-1, 0, 1, 2)) if closed else (P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, n - 1)]); m = max(int(np.hypot(*(c - b)) / 0.5), 2)
		for t in np.arange(m) / m: out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
	if not closed: out.append(P[-1])
	return even(np.array(out), step, closed)
def reach(L, closed=False, pts=XY, far=1e9):
	"""How far it is from every point to a line, how far along it that is, and on which side (right of the way: more than nothing)."""
	Q = np.vstack([L, L[:1]]) if closed else L; a, b = Q[:-1], Q[1:]; d = b - a; l = np.maximum((d ** 2).sum(1), 1e-9); s0 = np.concatenate([[0], np.cumsum(np.sqrt(l))]); D = np.full(len(pts), 1e9); S = np.zeros(len(pts)); R = np.zeros(len(pts)); lo, hi = L.min(0) - far, L.max(0) + far; use = np.nonzero(((pts > lo) & (pts < hi)).all(1))[0]
	for k in range(0, len(use), 4000):
		u = use[k:k + 4000]; q = pts[u][:, None] - a[None]; t = np.clip((q * d[None]).sum(2) / l[None], 0, 1); e = q - d[None] * t[..., None]; r = (e ** 2).sum(2); i = r.argmin(1); j = np.arange(len(u)); D[u] = np.sqrt(r[j, i]); S[u] = s0[i] + t[j, i] * np.sqrt(l[i]); R[u] = np.sign(d[i, 0] * q[j, i, 1] - d[i, 1] * q[j, i, 0])
	return D, S, R


# ---- the pond: two bowls and a narrow place between them, over which the bridge goes -------------------------------------------------------------------------
def egg(cx, cy, rx, ry, turn): a = math.radians(turn); u, v = (X - cx) * math.cos(a) + (Y - cy) * math.sin(a), (Y - cy) * math.cos(a) - (X - cx) * math.sin(a); return (np.sqrt((u / rx) ** 2 + (v / ry) ** 2) - 1) * min(rx, ry)
def both(a, b, k): h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
raw = both(both(egg(74, -57, 29, 17, 10), egg(94, -66, 13, 12, 0), 8), egg(19, -75, 14.5, 10.5, -12), 9); raw = both(raw, egg(43, -68.5, 9, 5.2, 18), 5) + (noise(11, 3) - 0.5) * 3.4 + (noise(4.5, 4) - 0.5) * 1.1
SHORE = max((c for c in contours(-raw, 0.0, 8, X0, Y0, G)), key=len); SHORE = simple(SHORE, 0.05); d, _, _ = reach(SHORE, True); pond = np.where(raw.ravel() < 0, -d, d).reshape(H, W)		# metres to the water's edge, less than nothing in it

# ---- paths: name, kind, width, line, closed ------------------------------------------------------------------------------------------------------------------
KINDS = {"loop": 0, "avenue": 1, "walk": 2, "wood": 3, "stone": 4, "steps": 5}
BRIDGE = [(38.6, -58.2), (45.0, -77.0)]
PATHS = [
	("Slow Loop", "loop", 4.4, [(36, -15), (64, -13.5), (96, -13), (121, -15), (131, -28), (129, -50), (123, -74), (117, -95), (102, -101), (84, -99), (60, -102), (34, -104), (4, -102), (-18, -99.5), (-42, -95), (-66, -90), (-80, -81), (-86.5, -66), (-88, -46), (-84, -27), (-74, -17), (-50, -15.5), (-22, -15), (8, -15)], True),
	("Front Avenue", "avenue", 7.0, [(36, -5), (36, -15), (36.6, -36), (38.2, -57)], False),
	("Back Avenue", "avenue", 4.6, [(45.4, -78), (49, -88), (57, -97), (60, -102), (60, -114)], False),
	("West Gate", "walk", 4.0, [(-97, -52), (-88, -50)], False), ("Hill Gate", "walk", 4.0, [(-66, -103.5), (-65, -90)], False), ("North Gate", "walk", 4.0, [(-14, -113.5), (-15, -100)], False), ("Wood Gate", "walk", 4.0, [(122, -115), (111, -99)], False),
	("East Gate", "walk", 4.0, [(141, -62), (126, -62)], False), ("Rind Gate", "walk", 4.0, [(145, -14), (125, -18)], False), ("South Gate", "walk", 4.0, [(-50, -6), (-50, -15.5)], False),
	("Lawn Way", "walk", 2.8, [(-88, -48), (-70, -47), (-50, -39), (-24, -27), (6, -28), (36.4, -33)], False),
	("Meatball Way", "walk", 2.2, [(-46, -94), (-37, -84), (-35.5, -72), (-42, -60), (-55, -54.5), (-69, -58), (-75, -69), (-70, -80), (-58, -83.5), (-48, -79), (-46, -70), (-51, -63.5), (-60, -64), (-62.5, -70), (-59, -74)], False),
	("Crouton Way", "wood", 1.8, [(121, -82), (111, -86), (101, -92), (91, -88), (93, -80), (104, -77), (112, -70), (126, -64)], False),
	("Fiddle Way", "walk", 2.6, [(-50, -15.5), (-58, -21), (-60, -28)], False), ("Fiddle Back Way", "walk", 2.6, [(-73, -30), (-86, -36)], False),
	("Sand Way", "walk", 2.4, [(100, -13), (101, -20)], False), ("Rose Way", "walk", 2.4, [(129.5, -44), (118, -43), (109, -46), (104, -50)], False), ("Crumb Way", "walk", 2.4, [(4, -102), (6, -94), (14, -89)], False),
]
paths = [(n, k, w, curve(P, c), c) for n, k, w, P, c in PATHS]
ring = max((c for c in contours(-pond, -3.7, 8, X0, Y0, G)), key=len); ring = even(simple(ring, 0.25), 1.0, True)		# round the water, right beside it
for _ in range(3): ring = (np.roll(ring, 1, 0) + ring * 2 + np.roll(ring, -1, 0)) / 4
paths.append(("Pond Way", "stone", 2.5, ring, True))

# ---- the ground ---------------------------------------------------------------------------------------------------------------------------------------------
hill = lambda x, y, rx, ry, high, flat=0.0: high * (lambda r: ss(1.0, flat, r))(np.sqrt(((X - x) / rx) ** 2 + ((Y - y) / ry) ** 2))
rim = ss(0.45, 8.0, inside_); deep_in = ss(0.45, 16.0, inside_)
high = rim * (0.35 + 0.75 * noise(34, 11) + 0.22 * noise(12, 12)) + deep_in * (hill(-57, -71, 25, 21, 6.4, 0.14) + hill(106, -87, 24, 17, 2.4) + hill(8, -92, 17, 9, 1.7) + hill(-26, -78, 16, 13, 1.2) + hill(92, -27, 15, 9, 1.2) + hill(-10, -20, 18, 7, 0.7) - hill(-24, -47, 30, 19, 0.5))
lawn = np.sqrt(((X + 21) / 33) ** 2 + ((Y + 48) / 17) ** 2); high = high + (0.45 - high) * ss(1.15, 0.7, lawn)		# the great lawn: all but level
PADS = [("bandstand", -66.5, -29.0, 6.6, 10.5, 0.55), ("playground", 111.0, -25.5, 10.5, 14.0, 0.45), ("lookout", -57.0, -72.0, 3.8, 6.5, None), ("terrace", 36.0, -24.0, 9.0, 12.0, 0.30), ("rose", 114.0, -51.0, 7.0, 9.5, 0.55)]
pads = {}
for n, x, y, r0, r1, z in PADS:
	r = np.hypot(X - x, Y - y); z = float(high[r < r0].mean()) + 0.15 if z is None else z; high += (z - high) * ss(r1, r0, r); pads[n] = (x, y, r0, z)
shelf = WATER + 0.06 + 0.10 * np.maximum(pond, 0); high = np.where(pond > 0, shelf + (high - shelf) * ss(0.0, 10.0, pond), high); high = np.where(pond <= 0, WATER + 0.06 - 0.72 * ss(0.0, 4.5, -pond) + (noise(5, 8) - 0.5) * 0.10 * ss(0.5, 3, -pond), high)
# every path is level from side to side, and goes up and down softly
bridge_at = [np.array(q, float) for q in BRIDGE]; sum_, weight, most = np.zeros((H, W)), np.zeros((H, W)), np.zeros((H, W)); edge = np.full((H, W), 9.0); kind = np.full((H, W), 255, np.uint8); lanes = []
field = lambda F, q: sample(F, np.atleast_2d(q), X0, Y0, G)
for n, k, w, L, c in paths:
	z = field(high, L); reps = 9 if n != "Pond Way" else 4; m = np.ones(len(L))
	for _ in range(reps * 4):
		z2 = (np.roll(z, 1) + z * 2 + np.roll(z, -1)) / 4
		if not c: z2[0], z2[-1] = z[0], z[-1]
		z = z2
	z = np.minimum(z, 0.12) if n == "Pond Way" else z; d, s, _ = reach(L, c, XY, w / 2 + 5.5); d, s = d.reshape(H, W), s.reshape(H, W); S = lengths(L, c); zz = np.interp(s, S, np.append(z, z[0]) if c else z); t = ss(w / 2 + (3.6 if n in ("Slow Loop", "Meatball Way") else 2.6), w / 2 - 0.1, d) * (ss(0.3, 1.2, pond) if n != "Front Avenue" else 1.0); sum_ += zz * t ** 2; weight += t ** 2; most = np.maximum(most, t); e = d - w / 2; new = e < edge; edge = np.where(new, e, edge); kind = np.where(new & (e < 2.5), KINDS[k], kind); lanes.append((n, k, w, L, c, z))
high = np.where(weight > 1e-6, high + (sum_ / np.maximum(weight, 1e-6) - high) * most, high)
high = high * ss(0.40, 1.6, inside_) - 0.05 * ss(0.75, 0.35, inside_)		# it meets the pavement round about, and goes on under its edge

# ---- what covers it: 1 = all of it -----------------------------------------------------------------------------------------------------------------------------
patch = noise(9, 21) * 0.6 + noise(3.5, 22) * 0.4
wood = np.maximum.reduce([ss(1.12, 0.80, np.sqrt(((X - 108) / 34) ** 2 + ((Y + 93) / 21) ** 2) + (patch - 0.5) * 0.5), ss(1.1, 0.75, np.sqrt(((X - 10) / 24) ** 2 + ((Y + 99) / 14) ** 2) + (patch - 0.5) * 0.5) * 0.9, ss(1.1, 0.75, np.sqrt(((X + 87) / 13) ** 2 + ((Y + 76) / 26) ** 2) + (patch - 0.5) * 0.5) * 0.85, ss(1.1, 0.8, np.sqrt(((X - 138) / 9) ** 2 + ((Y + 40) / 26) ** 2) + (patch - 0.5) * 0.5) * 0.8]) * ss(0.2, 1.4, edge) * ss(1.0, 3.0, pond)
wild = np.clip(np.maximum.reduce([ss(6.5, 1.5, np.abs(pond - 1.5)) * 1.0, ss(0.35, 0.8, hill(-57, -71, 25, 21, 1.0)) * 0.8, ss(0.55, 0.75, patch) * 0.6 * ss(0.9, 1.3, lawn)]), 0, 1) * ss(1.0, 1.35, lawn) * (1 - wood)
sand = ss(10.6, 9.6, np.hypot((X - 111) * 0.93, (Y + 25.5) * 1.18)); BEDS = []		# (x, y, half wide, half deep, turned): flower beds
for sx in (-1, 1):
	for j in range(3): BEDS.append((36 + sx * 6.6, -19.0 - j * 6.2, 1.5, 2.4, 0.0))
for i in range(8): a = i * math.pi / 4 + 0.39; BEDS.append((114 + math.cos(a) * 5.2, -51 + math.sin(a) * 5.2, 1.5, 0.9, a + math.pi / 2))
for x in (-34, -26, 14, 22): BEDS.append((x, -9.8, 2.6, 0.9, 0.0))
bed = np.zeros((H, W))
for x, y, a, b, t in BEDS: u, v = (X - x) * math.cos(t) + (Y - y) * math.sin(t), (Y - y) * math.cos(t) - (X - x) * math.sin(t); bed = np.maximum(bed, ss(0.10, -0.06, np.maximum(np.abs(u) - a, np.abs(v) - b)))
bed *= ss(0.05, 0.2, edge); high += bed * 0.10
np.savez(os.path.join(WORK, "park.npz"), high=high.astype(np.float32), pond=pond.astype(np.float32), edge=edge.astype(np.float32), kind=kind, wood=wood.astype(np.float32), wild=wild.astype(np.float32), sand=sand.astype(np.float32), bed=bed.astype(np.float32), inside=inside_.astype(np.float32), shore=SHORE, frame=np.array([X0, Y0, G]))
print("highest %.2f m, steepest beside the water %.0f degrees, elsewhere %.0f; pond %.0f m2" % (high.max(), *(math.degrees(math.atan(float(np.hypot(*np.gradient(high, G))[m & (inside_ > 2)].max()))) for m in (pond < 6, pond >= 6)), (pond < 0).sum() * G * G))


# ---- what stands and grows there ------------------------------------------------------------------------------------------------------------------------------
sets = {}; dice = np.random.default_rng(2407); stems = []; yaw_of = lambda t: math.atan2(-t[1], t[0]); lamps = []
def put(kind_, q, yaw=0.0, k=1.0, lift=0.0, y=None): sets.setdefault(kind_, []).extend([round(float(q[0] + CX), 2), round(float(WALK + (field(high, q)[0] if y is None else y) + lift), 3), round(float(q[1] + CZ), 2), round(float((yaw + math.pi) % (2 * math.pi) - math.pi), 3), round(float(k), 3)])
def lane(n): return next(l for l in lanes if l[0] == n)
taken = []		# (x, y, radius): nothing else there
def room(q, r): return all((q[0] - x) ** 2 + (q[1] - y) ** 2 > (r + s) ** 2 for x, y, s in taken)
def keep(q, r): taken.append((q[0], q[1], r))
for n, x, y, r0, r1, z in PADS: keep((x, y), r0 if n != "terrace" else 3.0)
for x, y, a, b, t in BEDS: keep((x, y), max(a, b))
mid = (bridge_at[0] + bridge_at[1]) / 2; keep(mid, 11.0); keep((36, -8), 6)

# lamps and benches: along the paths, on one side and the other, never where another path comes in
def beside_path(name, first, every, off, kinds, back=0.0):
	n, k, w, L, c, z = lane(name); S = lengths(L, c); side = 1; s = first; i = 0
	while s < S[-1] - 1.0:
		q, t = at(L, s, c); o = out_of(t) * side; p = q + o * (w / 2 + off); what = kinds[i % len(kinds)]
		if field(edge, p + o * back)[0] > off * 0.8 and field(inside_, p)[0] > 1.5 and field(pond, p)[0] > 0.6 and room(p, 0.8): yield what, p, o, t; side = -side; i += 1; keep(p, 1.1); s += every
		else: s += 1.0
for name, first, every in (("Slow Loop", 6.0, 24.0), ("Front Avenue", 4.0, 12.0), ("Back Avenue", 5.0, 16.0), ("Lawn Way", 12.0, 24.0), ("Meatball Way", 14.0, 26.0), ("Pond Way", 9.0, 26.0), ("Crouton Way", 12.0, 24.0), ("Rose Way", 6.0, 20.0)):
	for what, p, o, t in beside_path(name, first, every, 0.55, ["lamp"]): put("town/paris_streetlight_01b_1", p, yaw_of(-o) , 0.92); lamps.append([p[0] + CX, p[1] + CZ, 0.95])
for name, first, every, kinds in (("Slow Loop", 14.0, 11.0, ["bench", "bench", "bin", "bench"]), ("Front Avenue", 7.0, 5.5, ["bench"]), ("Lawn Way", 6.0, 12.0, ["bench", "bench", "bin"]), ("Meatball Way", 24.0, 19.0, ["bench"]), ("Pond Way", 4.0, 9.0, ["bench", "bench", "bin", "bench"]), ("Rose Way", 4.0, 6.0, ["bench"]), ("Back Avenue", 9.0, 9.0, ["bench", "bin"])):
	for what, p, o, t in beside_path(name, first, every, 0.70, kinds): put("kit/bench_0" if what == "bench" else "town/paris_trashcan_01a_1", p, math.atan2(o[0], o[1]))
x, y, r, z = pads["bandstand"]
for i in range(12):
	a = math.radians(-60 + i * 20 + (0 if i < 6 else 60)); 
	q = np.array([x + math.sin(a) * 9.2, y + math.cos(a) * 9.2])
	if field(edge, q)[0] > 0.7 and room(q, 0.7): put("kit/bench_0", q, a); keep(q, 1.0)

# trees: thick in the woods, in rows along the avenue, alone and in groups on the grass
SIZE = {"oak_a": 4.8, "oak_b": 3.0, "oak_c": 2.6, "ash_a": 5.0, "ash_b": 3.3, "aspen_a": 2.4, "aspen_b": 1.8, "pine_a": 5.0, "pine_b": 3.0, "pine_c": 1.3}
def tree(name, q, k, gap=0.75):
	r = SIZE[name] * k; u = np.clip(((q[0] + 57) * 25 + (q[1] + 71) * 18) / 949.0, 0, 1.15); slope = math.hypot(q[0] + 57 - 25 * u, q[1] + 71 - 18 * u)
	if slope < 4.5 + r * 0.6: return False		# where the cheese rolls
	if field(inside_, q)[0] < 2.0 or field(edge, q)[0] < 1.0 or field(pond, q)[0] < 1.6 or field(sand, q)[0] > 0.02 or field(bed, q)[0] > 0.02 or not room(q, 0.9): return False
	if any((q[0] - x) ** 2 + (q[1] - y) ** 2 < ((r + s) * gap) ** 2 for x, y, s in stems): return False
	stems.append((q[0], q[1], r)); keep(q, 0.6); put("trees/" + name, q, dice.uniform(0, 6.28), k, -0.05); return True
L = lane("Front Avenue")[3]; S = lengths(L)
for s in np.arange(6.0, S[-1] - 4, 8.4):
	for side in (-1, 1): q, t = at(L, s); tree("ash_a" if 1 else "", q + out_of(t) * side * 10.0, 0.86 + 0.08 * dice.random(), 0.6)
def scatter(n, where, names, gap):
	done = 0
	for _ in range(n * 40):
		if done >= n: break
		q = np.array([dice.uniform(X0 + 4, X1 - 4), dice.uniform(Y0 + 4, Y1 - 4)])
		if dice.random() < where(q): name, lo, hi = names[int(dice.integers(len(names)))]; done += tree(name, q, dice.uniform(lo, hi), gap)
	return done
F = lambda A: (lambda q: float(field(A, q)[0])); in_wood, on_lawn, off_edge, wet = F(wood), F(lawn), F(inside_), F(pond)
counts = [scatter(150, in_wood, [("oak_a", 0.85, 1.15), ("ash_a", 0.8, 1.1), ("pine_a", 0.75, 1.05), ("pine_b", 0.9, 1.25), ("oak_b", 0.9, 1.2), ("ash_b", 0.9, 1.2), ("pine_c", 0.9, 1.6)], 0.42),
	scatter(34, lambda q: 1.0 if on_lawn(q) > 1.05 and off_edge(q) > 9 and in_wood(q) < 0.2 else 0.0, [("oak_a", 1.0, 1.35), ("ash_a", 0.95, 1.25)], 1.05),			# the old ones, each with room for its crown
	scatter(90, lambda q: 1.0 if 2.5 < off_edge(q) < 10 else 0.0, [("ash_a", 0.7, 0.95), ("oak_b", 1.0, 1.25), ("oak_c", 1.0, 1.3), ("ash_b", 1.0, 1.25), ("aspen_a", 0.8, 1.0)], 0.72),		# along the edge, so that the town stays outside
	scatter(26, lambda q: 1.0 if 2 < wet(q) < 9 else 0.0, [("aspen_a", 0.75, 1.05), ("aspen_b", 0.9, 1.3), ("ash_b", 0.9, 1.1)], 0.7), scatter(60, lambda q: 0.7 if on_lawn(q) > 1.1 else 0.0, [("oak_c", 0.9, 1.25), ("aspen_b", 0.9, 1.2), ("pine_c", 0.8, 1.3), ("ash_b", 0.8, 1.1), ("oak_b", 0.85, 1.1)], 0.85)]
def strew(kind_, n, where, lo, hi, gap, lift=0.0, on_path=0.35):
	done = 0
	for _ in range(n * 30):
		if done >= n: break
		q = np.array([dice.uniform(X0 + 4, X1 - 4), dice.uniform(Y0 + 4, Y1 - 4)])
		if field(edge, q)[0] > on_path and field(inside_, q)[0] > 1.6 and field(sand, q)[0] < 0.02 and field(bed, q)[0] < 0.02 and dice.random() < where(q) and room(q, gap): k = dice.uniform(lo, hi); put(kind_, q, dice.uniform(0, 6.28), k, lift * k); keep(q, gap); done += 1
	return done
shade = lambda q: in_wood(q) * (1.0 if wet(q) > 1 else 0.0)
for name, n, lo, hi in (("nature/fern_a", 260, 0.7, 1.5), ("trees/bush_c", 40, 0.7, 1.2), ("trees/bush_a", 26, 0.7, 1.1), ("nature/tuft_b", 90, 0.8, 1.5), ("nature/log", 9, 0.8, 1.2)): strew(name, n, shade, lo, hi, 0.35 if "fern" in name or "tuft" in name else 0.9)
for name, n, lo, hi in (("trees/bush_a", 46, 0.8, 1.3), ("trees/bush_b", 60, 0.8, 1.4), ("trees/bush_c", 34, 0.7, 1.1)): strew(name, n, lambda q: 1.0 if 1.8 < off_edge(q) < 7 or (on_lawn(q) > 1.15 and wet(q) > 7 and patch_(q) > 0.62) else 0.0, lo, hi, 0.8) if (patch_ := F(patch)) else 0
strew("nature/tuft_d", 150, lambda q: 1.0 if 0.2 < wet(q) < 2.2 else 0.0, 0.8, 1.6, 0.25); strew("nature/fern_a", 40, lambda q: 1.0 if 0.6 < wet(q) < 2.4 else 0.0, 0.7, 1.1, 0.4); strew("nature/rock_b", 26, lambda q: 1.0 if -0.8 < wet(q) < 1.8 else 0.0, 0.5, 1.4, 0.7, -0.10)
strew("nature/pebble_c", 60, lambda q: 1.0 if -0.6 < wet(q) < 1.5 else 0.0, 0.8, 2.0, 0.2)
for b in BEDS:		# flowers, close together
	x, y, a, d, t = b; c, s = math.cos(t), math.sin(t)
	for u in np.arange(-a + 0.25, a, 0.46):
		for v in np.arange(-d + 0.25, d, 0.46): e = np.array([u, v]) + dice.uniform(-0.09, 0.09, 2); q = np.array([x + e[0] * c - e[1] * s, y + e[0] * s + e[1] * c]); put("farm/lavender_a" if abs(u) > a - 0.45 or abs(v) > d - 0.45 else "town/flowers_bistro_1", q, dice.uniform(0, 6.28), dice.uniform(0.8, 1.15))
print("trees %d: %s" % (len(stems), counts)); json.dump(sets, open(os.path.join(WORK, "sets_park.json"), "w"), separators=(",", ":")); json.dump([[round(float(v), 2) for v in q] for q in lamps], open(os.path.join(WORK, "lamps_park.json"), "w"))
for k in sorted(sets): print("%5d  %s" % (len(sets[k]) // 5, k))
w3 = lambda L, z: [[round(float(q[0] + CX), 2), round(float(WALK + h), 2), round(float(q[1] + CZ), 2)] for q, h in zip(L, z)]
json.dump({"v": 1, "water": WALK + WATER, "bridge": [[round(float(q[0] + CX), 2), round(float(WALK + field(high, q)[0]), 3), round(float(q[1] + CZ), 2)] for q in bridge_at], "pads": {n: [round(x + CX, 2), round(WALK + z, 3), round(y + CZ, 2), r] for n, (x, y, r, z) in pads.items()},
	"ways": [{"name": n, "kind": k, "wide": w, "closed": c, "line": w3(L[::2], z[::2])} for n, k, w, L, c, z in lanes], "shore": [[round(float(q[0] + CX), 2), round(float(q[1] + CZ), 2)] for q in SHORE]}, open(os.path.join(ROOT, "data", "city_dress", "park.json"), "w"), separators=(",", ":"))

if len(sys.argv) > 1:		# a look at it
	g = np.gradient(high, G); light = np.clip(0.72 - g[1] * 0.9 - g[0] * 0.9, 0.2, 1.3)[..., None]; C = np.ones((H, W, 3)) * (0.42, 0.58, 0.28); mix = lambda A, c, t: A * (1 - t[..., None]) + np.array(c) * t[..., None]; C = mix(C, (0.30, 0.45, 0.20), wild); C = mix(C, (0.32, 0.26, 0.17), wood); C = mix(C, (0.85, 0.75, 0.52), sand); C = mix(C, (0.70, 0.30, 0.50), bed)
	for k, c in ((0, (0.36, 0.37, 0.40)), (1, (0.78, 0.66, 0.58)), (2, (0.80, 0.74, 0.60)), (3, (0.52, 0.40, 0.26)), (4, (0.68, 0.68, 0.66))): C = mix(C, c, ss(0.15, -0.15, edge) * (kind == k))
	C = C * light; C = mix(C, (0.16, 0.34, 0.42), ss(0.1, -0.1, pond)); C = mix(C, (0.85, 0.85, 0.85), (inside_ < 0.45) * 1.0); P = np.repeat(np.repeat(np.clip(C, 0, 1), 3, 0), 3, 1)
	def dot(x, y, r, c, ring_=False): i, j = (x - X0) / G * 3, (y - Y0) / G * 3; r *= 6; a, b = np.ogrid[max(int(j - r), 0):int(j + r) + 1, max(int(i - r), 0):int(i + r) + 1]; q = np.hypot(a - j, b - i); m = (np.abs(q - r) < 0.9) if ring_ else q < r; w = P[max(int(j - r), 0):int(j + r) + 1, max(int(i - r), 0):int(i + r) + 1]; m = m[:w.shape[0], :w.shape[1]]; w[m] = c
	for x, y, r in stems: dot(x, y, r, (0.08, 0.25, 0.08), True); dot(x, y, 0.4, (0.05, 0.12, 0.05))
	for q in lamps: dot(q[0] - CX, q[1] - CZ, 0.5, (1, 0.9, 0.2))
	b = sets["kit/bench_0"]; [dot(b[i] - CX, b[i + 2] - CZ, 0.4, (0.75, 0.15, 0.1)) for i in range(0, len(b), 5)]
	for t in np.linspace(0, 1, 60): dot(*(bridge_at[0] * (1 - t) + bridge_at[1] * t), 1.3, (0.9, 0.9, 0.88))
	P = (P * 255).astype(np.uint8); raw_ = np.hstack([np.zeros((len(P), 1), np.uint8), P.reshape(len(P), -1)]).tobytes(); f = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d)); open(sys.argv[1], "wb").write(b"\x89PNG\r\n\x1a\n" + f(b"IHDR", struct.pack(">IIBBBBB", P.shape[1], P.shape[0], 8, 2, 0, 0, 0)) + f(b"IDAT", zlib.compress(raw_, 6)) + f(b"IEND", b""))
