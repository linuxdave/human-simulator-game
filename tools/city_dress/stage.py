"""The stage of New Nibbling for whoever puts things on it (furnish.py, dress_town.py, dress_places.py): the plan, the survey, the houses with their doors and windows, and a picture of the ground that says what is taken already.
Here q is always a place in metres from the middle of the island, x to the east and y to the south. yaw is the turn about the vertical: along(yaw) is where x of a thing points then, out(yaw) where its front looks."""
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); ROOT = os.path.abspath(os.path.join(HERE, "..", "..")); WORK = os.path.join(ROOT, ".godot", "city_build")
from geo2 import *
from plan_city import *

plan = json.load(open(os.path.join(ROOT, "data/city_dress/plan.json"))); park = json.load(open(os.path.join(ROOT, "data/city_dress/park.json"))); F = np.load(os.path.join(WORK, "survey.npz")); K, B, COAST, PARK = F["K"], F["B"], F["coast"], F["park"]
TOWN = json.load(open(os.path.join(WORK, "houses.json"))); PIECES = json.load(open(os.path.join(ROOT, "assets/city_dress/pieces.json")))
WALK, STREET = 3.39, 3.31
out_of = lambda t: np.array([-t[1], t[0]])
local = lambda q: np.array([q[0] - CX, q[1] - CZ], float)
k_ = lambda q: float(sample(K, q)[0]); b_ = lambda q: float(sample(B, q)[0]); c_ = lambda q: float(sample(COAST, q)[0]); p_ = lambda q: float(sample(PARK, q)[0])		# how far from the kerb, inside a block, from the sea, inside the park
yaw_of = lambda t: math.atan2(-t[1], t[0])			# so that x runs along t
facing = lambda n: math.atan2(n[0], n[1])			# so that the front looks along n
def along(yaw): return np.array([math.cos(yaw), -math.sin(yaw)])
def out(yaw): return np.array([math.sin(yaw), math.cos(yaw)])
def unit(v): return np.asarray(v, float) / max(float(np.hypot(*v)), 1e-9)
quarter = lambda q: min(QUARTERS, key=lambda k: math.hypot(q[0] - k[1], q[1] - k[2]))[0]
slug = lambda n: n.lower().replace("'", "").replace(" ", "_")


# ---- what is taken already: a picture of the ground, four points to the metre -------------------------------------------------------------------
WALKED, STANDS, OVER, SEEN, OPEN = 1, 2, 4, 8, 16		# somebody walks here; something stands here; something hangs over it; nothing tall may stand here, because a sign is read across it; nothing above the knee, because one looks into a shop here
Q = 4; TW, TH = int((BOX[1] - BOX[0]) * Q), int((BOX[3] - BOX[2]) * Q); taken = np.zeros((TH, TW), np.uint8); HOUSE = np.zeros((TH, TW), np.uint16)		# HOUSE: whose house stands there (its number + 1; 60000 and more: a tower)
_j, _i = (np.clip(np.round((np.arange(n) + 0.5) / Q / STEP).astype(int), 0, m - 1) for n, m in ((TH, K.shape[0]), (TW, K.shape[1]))); taken[K[_j][:, _i] < -0.10] |= WALKED		# the asphalt belongs to the cars: they would wait for ever behind whatever stands on it
def _window(q, r): x, y = (q[0] - BOX[0]) * Q, (q[1] - BOX[2]) * Q; return max(int(x - r * Q), 0), min(int(x + r * Q) + 2, TW), max(int(y - r * Q), 0), min(int(y + r * Q) + 2, TH)
def _inside(q, yaw, w, d, grow=0.0):
	x0, x1, y0, y1 = _window(q, math.hypot(w, d) * 0.5 + grow + 0.3); X, Y = np.meshgrid((np.arange(x0, x1) + 0.5) / Q + BOX[0] - q[0], (np.arange(y0, y1) + 0.5) / Q + BOX[2] - q[1]); a, o = along(yaw), out(yaw)
	return (slice(y0, y1), slice(x0, x1)), (np.abs(X * a[0] + Y * a[1]) <= max(w * 0.5 + grow, 0.13)) & (np.abs(X * o[0] + Y * o[1]) <= max(d * 0.5 + grow, 0.13))
def free(q, yaw, w, d, grow=0.05, mask=3): s, m = _inside(q, yaw, w, d, grow); return m.any() and not (taken[s][m] & mask).any()
def take(q, yaw, w, d, bit=STANDS, grow=0.0): s, m = _inside(q, yaw, w, d, grow); taken[s][m] |= bit
def track(line, half, closed=False, bit=WALKED):
	L = np.vstack([line, line[:1]]) if closed else np.asarray(line, float)
	for a, b in zip(L[:-1], L[1:]):
		d = b - a; n = float(np.hypot(*d))
		if n > 1e-6: take((a + b) * 0.5, yaw_of(d / n), n + half, half * 2, bit)
def _fill(P, who, over=True):
	lo, hi = P.min(0), P.max(0); x0, x1 = max(int((lo[0] - BOX[0]) * Q), 0), min(int((hi[0] - BOX[0]) * Q) + 2, TW); y0, y1 = max(int((lo[1] - BOX[2]) * Q), 0), min(int((hi[1] - BOX[2]) * Q) + 2, TH); X, Y = np.meshgrid((np.arange(x0, x1) + 0.5) / Q + BOX[0], (np.arange(y0, y1) + 0.5) / Q + BOX[2]); m = np.zeros(X.shape, bool)
	for i in range(len(P)): (ax, ay), (bx, by) = P[i], P[(i + 1) % len(P)]; m ^= ((ay > Y) != (by > Y)) & (X < (bx - ax) * (Y - ay) / ((by - ay) or 1e-9) + ax)
	s = (slice(y0, y1), slice(x0, x1)); HOUSE[s][m] = who; e = np.full(X.shape, 9.0)
	for i in range(len(P)): a, d = P[i], P[(i + 1) % len(P)] - P[i]; l = max(float(d @ d), 1e-9); t = np.clip(((X - a[0]) * d[0] + (Y - a[1]) * d[1]) / l, 0, 1); e = np.minimum(e, np.hypot(X - a[0] - d[0] * t, Y - a[1] - d[1] * t))
	taken[s][m & (e > 0.17)] |= STANDS		# what leans on a wall is not in the house
def house_at(q): i, j = int((q[0] - BOX[0]) * Q), int((q[1] - BOX[2]) * Q); return int(HOUSE[j, i]) if 0 <= i < TW and 0 <= j < TH else 0
def ray(q, d, far=30.0, start=0.3):
	"""How far it is from a place to the next wall, and whose that is; (None, 0) where there is none."""
	for s in np.arange(start, far, 0.125):
		h = house_at(q + d * s)
		if h: return float(s) - 0.06, h
	return None, 0


# ---- the houses ---------------------------------------------------------------------------------------------------------------------------------
class Front:
	"""A front of a house: x along it (0 in its middle), z out to the street."""
	def __init__(s, h, i, f):
		s.h, s.i, s.o, s.yaw, s.w, s.k = h, i, local((f["x"], f["z"])), f["yaw"], f["real"], f["real"] / f["w"]; s.t, s.n = along(s.yaw), out(s.yaw); s.door = [f["door"][0] * s.k, f["door"][1] * s.k] if f["door"] else None; s.slots = [[a * s.k, b * s.k, *r] for a, b, *r in f["slots"]]; s.out = [[a * s.k, b * s.k, c, d] for a, b, c, d in f["out"]]; s.over = [[a * s.k, b * s.k, c, d, e] for a, b, c, d, e in f["over"]]; s.trade, s.goods, s.ground, s.quarter, s.street = h["trade"], h["goods"], h["ground"], h["quarter"], h["street"]
	def at(s, x, z=0.0): return s.o + s.t * x + s.n * z
	def room(s, x=0.0):
		"""How much pavement there is before it: as far as the kerb, or half as far as the next wall."""
		for r in np.arange(0.5, 26.0, 0.25):
			q = s.at(x, r)
			if k_(q) < 0.12: return float(r), "kerb"
			if house_at(q): return float(r), "wall"
			if c_(q) < 1.0: return float(r), "sea"
		return 26.0, "open"


for p in plan["plots"]:
	o, yaw = local(p["at"]), p["yaw"]; a, n = along(yaw), out(yaw)
	for h in p["houses"]: _fill(np.array([o + a * x + n * z for x, z in h["poly"]]), h["id"] + 1)
	if "tower" in p: t = p["tower"]; w, d = t["wide"] * 0.5 + 0.2, t["deep"] * 0.5 + 0.2; _fill(np.array([o + a * x + n * z for x, z in ((-w, -d), (w, -d), (w, d), (-w, d))]), 60000)
HOMES = {h["id"]: h for h in TOWN["houses"]}; FRONTS = [Front(h, i, f) for h in TOWN["houses"] for i, f in enumerate(h["fronts"])]
for f in FRONTS:		# steps, stalls and doors keep what is before them
	for a, b, z, y in f.out: take(f.at((a + b) * 0.5, z * 0.5), f.yaw, b - a, z)
	if f.door: take(f.at(f.door[0], 0.8), f.yaw, max(f.door[1], 1.2) + 0.1, 1.7, WALKED)
	if f.ground == "open": take(f.at(0, 4.6), f.yaw, f.w - 0.5, 8.0, OPEN)


# ---- where people walk -------------------------------------------------------------------------------------------------------------------------
walks = [np.array([local(q) for q in w["line"]]) for w in plan["walks"]]
for w, l in zip(plan["walks"], walks): track(l, 0.62, True)
for a, i, b, j, z in plan["links"]:
	p, q = walks[a][i], walks[b][j]
	if z >= 0: m = plan["zebras"][z]; c = local(m["at"]); o = out(m["yaw"]) * (m["half"] + 0.6); o = o if o @ (p - c) > 0 else -o; track([p, c + o, c - o, q], 0.9)
	else: track([p, q], 0.8)
for z in plan["zebras"]: take(local(z["at"]), z["yaw"], 3.6, z["half"] * 2 + 3.2, WALKED)
for s in plan["flights"]: q = local(s["at"]); take(q - out(s["yaw"]) * 1.6, s["yaw"], 26.0 if s["kind"] == "wall" else 5.0, 3.6, WALKED)
for p in plan["piers"]: a, b = local(p["from"]), local(p["to"]); e = unit(b - a); track([a, b], 2.0); track([a, a - e * 4], 2.0)
GAPS = []; LIFTS = []
for i, p in enumerate(plan["plots"]):
	o, a = local(p["at"]), p["yaw"]
	for g in p["gaps"]:
		q = o + along(a) * g["at"][0] + out(a) * g["at"][1]; y = a + g["yaw"]; take(q + out(y) * 1.5, y, min(g["w"], 2.2) if g["kind"] == "alley" else g["w"], 4.0, WALKED); GAPS.append({"q": q, "yaw": y, "w": g["w"], "kind": g["kind"], "street": g["street"], "quarter": p["quarter"], "plot": i})
		if g["kind"] == "lift": LIFTS.append((q, y)); take(q + out(y) * 2.0, y, 6.0, 5.0, WALKED); take(q - out(y) * 2.0, y, 4.4, 4.2); take(q + out(y) * 1.0, y, 2.6, 2.0)		# before it one walks, and in its shaft the cabin comes down
PLATES = []		# where a quarter begins: which, where, which way its face looks, on which side of the post it hangs
FEET = {n: curve(P) for n, kind, w, P, c in ROADS if kind == "foot"}; WIDE = {n: w for n, kind, w, P, c in ROADS}; LINES = {n: curve(P, c) for n, kind, w, P, c in ROADS}; CLOSED = {n: c for n, kind, w, P, c in ROADS}
for n, l in FEET.items():		# nothing stands in the mouth of a lane
	S = lengths(l); half = min(WIDE[n], 7.0) * 0.5 - 0.7; track(l[S <= 17.0], half); track(l[S >= S[-1] - 17.0], half)
SPAN = {}		# where a lane really is one: from the first house to the last, metres along its line
for n, l in FEET.items():
	S = lengths(l); on = []
	for s in np.arange(0.0, S[-1], 0.5):
		q, t = at(l, s); o = out_of(t); on += [s] if (ray(q, o, WIDE[n] * 0.5 + 1.6)[0] and ray(q, -o, WIDE[n] * 0.5 + 1.6)[0]) else []
	SPAN[n] = (on[0], on[-1]) if on else (0.0, float(S[-1]))
MISSIONS = (-4.0, 33.4)		# from the fountain to the first of the three boards, in v17_adapter.gd as well
x, z, big, small_ = plan["ring"]; RING = local((x, z)); hall = local(plan["hall"]); take(hall + (0, 11.5), 0.0, 14.0, 12.0, WALKED); take(hall, 0.0, 19.0, 14.0); take(hall + (6.5, 9.0), 0.0, 5.0, 5.0); heart = local(plan["fountain"]); take(local((-298.0, -304.0)), 0.0, 3.0, 4.0)
for q, r in [((0, 0), 5.6), ((0, -13.4), 3.0), ((-22.15, 8.4), 1.6), ((22.15, -8.0), 1.2), ((-4.5, 18.0), 1.2)] + [((math.sin(a) * 8.3, math.cos(a) * 8.3), 1.2) for a in (0.52, -0.52, 2.62, -2.62)]: take(heart + np.array(q), 0.0, r * 2, r * 2)		# what stands on the plaza (MuseSquare)
for q, w, d in [((-18.0, 0), 3.4, 8.6), ((18.0, 0), 3.4, 8.6), ((-16.0, 11.0), 0.8, 0.8), ((16.0, 11.0), 0.8, 0.8)]: take(heart + np.array(q), 0.0, w, d)		# the two terraces with chairs one can take home, and their bins (MuseCityDetail)
for i in range(3): take(heart + np.array([MISSIONS[0] + 4.0 * i, MISSIONS[1]]), 0.0, 3.9, 2.6)		# the boards where the city's jobs begin (V17Adapter), with room before and behind them


# ---- things ------------------------------------------------------------------------------------------------------------------------------------
sets = {}; glow = []; dice = np.random.default_rng(20261227); where = {}; counts = {}		# glow: light that falls on the ground [x, y, how much]
SIZE = {"town/paris_trashcan_01a_1": (-0.32, 0, -0.32, 0.32, 1.0, 0.32), "kit/bench_0": (-1.0, 0, -0.5, 1.0, 0.9, 0.4), "kit/rack_0": (-1.1, 0, -0.9, 1.1, 1.0, 0.9), "kit/rack_1": (-1.1, 0, -0.9, 1.1, 1.0, 0.9), "kit/rack_2": (-1.1, 0, -0.9, 1.1, 1.0, 0.9), "kit/hydrant_0": (-0.3, 0, -0.3, 0.3, 0.8, 0.3), "kit/post_box_0": (-0.35, 0, -0.35, 0.35, 1.4, 0.35), "kit/telescope_0": (-0.4, 0, -0.4, 0.4, 1.6, 0.4), "kit/bollard_0": (-0.2, 0, -0.2, 0.2, 0.9, 0.2), "town/bux_hedge_box_long_low_1": (-1.2, 0, -1.2, 1.2, 1.25, 1.2)}
for i in range(4): SIZE["kit/news_%d" % i] = (-0.6, 0, -0.35, 0.6, 1.2, 0.35)
def size(kind): return PIECES[kind]["size"] if kind in PIECES else SIZE.get(kind, (-0.3, 0, -0.3, 0.3, 1.0, 0.3))
_green = np.load(os.path.join(WORK, "greens.npz")) if os.path.exists(os.path.join(WORK, "greens.npz")) else None; _hill = np.load(os.path.join(WORK, "park.npz")) if os.path.exists(os.path.join(WORK, "park.npz")) else None
def lift(q):
	"""How much higher than the pavements the ground is there: on a lawn, in the park."""
	h = float(sample(_green["high"], q)) if _green is not None and sample(_green["deep"], q) > 0.1 else 0.0
	if _hill is not None and p_(q) > 0.45: x0, y0, g = _hill["frame"]; h = float(sample(_hill["high"], q, x0, y0, g))
	return h
deep_ = lambda q: float(sample(_green["deep"], q)); way_ = lambda q: float(sample(_green["edge"], q)); bed_ = lambda q: float(sample(_green["bed"], q))		# metres into a lawn; metres to its path; a flower bed
def put(kind, q, yaw=0.0, k=1.0, y=None):
	assert "/" in kind or kind in PIECES, "no such piece: " + kind
	y = WALK + lift(q) if y is None else y
	sets.setdefault(kind, []).extend([round(float(q[0] + CX), 2), round(float(y), 3), round(float(q[1] + CZ), 2), round(float((yaw + math.pi) % (2 * math.pi) - math.pi), 3), round(float(k), 3)]); where.setdefault(kind, []).append((float(q[0]), float(q[1])))
def box_at(kind, q, yaw, k=1.0): s = size(kind); return q + along(yaw) * (s[0] + s[3]) * 0.5 * k + out(yaw) * (s[2] + s[5]) * 0.5 * k, (s[3] - s[0]) * k, (s[5] - s[2]) * k
def fits(kind, q, yaw, k=1.0, grow=0.03, mask=3): c, w, d = box_at(kind, q, yaw, k); h = size(kind)[4] * k; return free(c, yaw, w, d, grow, mask | (SEEN if h > 1.7 else 0) | (OPEN if h > 0.8 else 0) if mask else mask)
def fit(kind, q, yaw, k=1.0, y=None, grow=0.03, mask=3, bit=STANDS):
	"""Puts it there if nothing is in the way."""
	if not fits(kind, q, yaw, k, grow, mask): return False
	put(kind, q, yaw, k, y); c, w, d = box_at(kind, q, yaw, k); take(c, yaw, w, d, bit) if bit else None; return True
def flat(kind, q, yaw, k=1.0, y=None):
	"""What lies on the ground, so thin that one walks over it: it may lie where people walk, but not under something that stands."""
	return fit(kind, q, yaw, k, y, 0.0, STANDS, 0)
def scene(parts, q, yaw, grow=0.03, mask=3, y=None):
	"""Several things that belong together: [kind, x, z, turn in degrees, size]. All of them, or none."""
	a, o = along(yaw), out(yaw); spots = [(p[0], q + a * p[1] + o * p[2], yaw + math.radians(p[3] if len(p) > 3 else 0), p[4] if len(p) > 4 else 1.0) for p in parts]
	if not all(fits(kind, c, w, k, grow, STANDS if kind.startswith(("litter", "leaves")) else mask) for kind, c, w, k in spots): return False
	for kind, c, w, k in spots:
		put(kind, c, w, k, y); m, wide, deep = box_at(kind, c, w, k)
		if not kind.startswith(("litter", "leaves")): take(m, w, wide, deep)
	return True
def apart(kind, q, r): return all(math.hypot(q[0] - x, q[1] - y) >= r for x, y in where.get(kind, []))
def light(q, k): glow.append([round(float(q[0] + CX), 2), round(float(q[1] + CZ), 2), k])
class Deck:
	"""Cards to draw from: each comes as often as it should, and never twice in a row."""
	def __init__(s, cards, seed=1): s.cards = [c for c, n in (cards.items() if isinstance(cards, dict) else [(c, 1) for c in cards]) for _ in range(n)]; s.d = np.random.default_rng(seed); s.pile = []; s.last = None
	def draw(s):
		if not s.pile: s.pile = [s.cards[i] for i in s.d.permutation(len(s.cards))]
		for i in range(len(s.pile) - 1, -1, -1):
			if s.pile[i] != s.last or i == 0: s.last = s.pile.pop(i); return s.last
def pick(a): return a[int(dice.integers(len(a)))]
