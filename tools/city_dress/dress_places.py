"""The squares, the park and the shore of New Nibbling, each with what belongs there and nowhere else. Places are in metres from the middle of the island; what is asked for goes there, or as near to it as there is room."""
from stage import *
import stage

V = lambda x, y: np.array([x, y], float)
D = np.random.default_rng(4107); failed = []; SEA = -2.6
N_, E_, S_, W_ = V(0, -1), V(1, 0), V(0, 1), V(-1, 0)
turn = lambda: float(D.uniform(-math.pi, math.pi))
def toward(q, to): return facing(np.asarray(to, float) - np.asarray(q, float))
def ground(kind, q, yaw, k):
	"""How high the ground is under it at most and at least: a lawn is no floor."""
	c, w, d = box_at(kind, q, yaw, k); a, o = along(yaw) * w * 0.42, out(yaw) * d * 0.42; h = [lift(p) for p in (c, c + a + o, c + a - o, c - a + o, c - a - o)]; return min(h), max(h)
def near(kind, q, yaw=0.0, k=1.0, r=3.0, y=None, grow=0.05, mask=3, level=0.30, dry=0.25, bit=STANDS, quiet=False):
	"""level: so much may the ground differ under it. dry: so far from the edge of the quay at least."""
	q = np.asarray(q, float)
	for d in np.arange(0.0, r + 0.01, 0.5):
		for a in ([0.0] if d == 0 else np.arange(0, 2 * math.pi, min(0.6 / d, 1.5))):
			p = q + V(math.sin(a), math.cos(a)) * d
			if c_(p) < dry or not fits(kind, p, yaw, k, grow, mask) or bed_(p) > 0.4: continue
			lo, hi = ground(kind, p, yaw, k)
			if y is None and hi - lo > level: continue
			fit(kind, p, yaw, k, WALK + lo - min(hi - lo, 0.05) if y is None else y, grow, mask, bit); return p
	if not quiet: failed.append("%s %.0f %.0f" % (kind, *q))
	return None
def on_foot(kind, q, yaw, w, d, r=4.0):
	"""Something whose arm reaches far out over others: only its foot needs room."""
	q = np.asarray(q, float)
	for e in np.arange(0.0, r + 0.01, 0.5):
		for a in np.arange(0, 2 * math.pi, 0.5):
			p = q + V(math.sin(a), math.cos(a)) * e
			if free(p, yaw, w, d, 0.1): put(kind, p, yaw, 1.0); take(p, yaw, w, d); return p
	failed.append("%s %.0f %.0f" % (kind, *q))
def some(kinds, middle, r, n, yaw=None, apart_=2.5, k=(1.0, 1.0), **more):
	"""So many of them, scattered about a place."""
	got = 0; middle = np.asarray(middle, float); done = []
	for i in range(n * 14):
		if got >= n: break
		q = middle + unit(D.normal(size=2)) * r * math.sqrt(D.random()); s = float(D.uniform(*k)); kind = kinds[got % len(kinds)] if isinstance(kinds, list) else kinds
		if any(np.hypot(*(q - e)) < apart_ for e in done): continue
		p = near(kind, q, turn() if yaw is None else yaw + float(D.uniform(-0.25, 0.25)), s, 0.0, quiet=True, **more)
		if p is not None: got += 1; done.append(p)
	return got
def tree(kind, q, lo=0.85, hi=1.05, clear=1.1):
	"""A tree of the old country, on a lawn or in a hole in the stones."""
	q = np.asarray(q, float)
	if not free(q, 0.0, clear, clear, 0.0) or not free(q, 0.0, 3.6, 3.6, 0.0, SEEN | OPEN) or bed_(q) > 0.3 or (deep_(q) > 0.05 and (deep_(q) < 0.7 or way_(q) < 1.1)): return False
	put("trees/" + kind, q, turn(), float(D.uniform(lo, hi))); take(q, 0.0, clear, clear)
	if deep_(q) <= 0.05 and p_(q) < 0.4 and c_(q) > 0: put("kit/grate_0", q, 0.0)
	return True
def lines(kind): return {n: size("%s_%d" % (kind, n))[3] - size("%s_%d" % (kind, n))[0] for n in (5, 7, 9, 12, 16, 21) if "%s_%d" % (kind, n) in PIECES}
LINE = {k: lines(k) for k in ("garland", "garland_gay", "bunting")}
def hang(a, b, y=5.08, kind="garland"):
	"""A string of lights or flags from here to there."""
	a, b = np.asarray(a, float), np.asarray(b, float); d = float(np.hypot(*(b - a))); n = min(LINE[kind], key=lambda n: abs(math.log(d / LINE[kind][n]))); put("%s_%d" % (kind, n), (a + b) / 2, yaw_of(unit(b - a)), d / LINE[kind][n], WALK + y + (lift(a) + lift(b)) / 2)
	if kind != "bunting": [light(a + (b - a) * t, 0.32) for t in (0.25, 0.5, 0.75)]
def masts(P, ring=True, kind="garland", r=1.0):
	"""Poles in barrels of flowers, and what hangs between them."""
	at_ = [near("mast", p, turn(), 1.0, r) for p in P]
	for i in range(len(at_) if ring else len(at_) - 1):
		a, b = at_[i], at_[(i + 1) % len(at_)]
		if a is not None and b is not None: hang(a, b, kind=kind)
	[light(p, 0.75) for p in at_ if p is not None]; return at_
def row(kinds, a, b, n, face, k=1.0, **more): a, b = np.asarray(a, float), np.asarray(b, float); return sum(near(kinds[i % len(kinds)], a + (b - a) * ((i + 0.5) / n), facing(face), k, 0.8, quiet=True, **more) is not None for i in range(n))
def lamp(q, face, k=1.0, bowl=True):
	if not free(q, 0.0, 0.6, 0.6): return False
	h = WALK + lift(q); yaw = facing(face) - math.pi / 2; put("town/paris_streetlight_01b_1", q, yaw, k, h); take(q, 0.0, 0.6, 0.6); light(q, 0.95)
	if bowl: put("town/streetlight_flowers_group_1", q, yaw, k, h + 2.82 * k)
	return True
def flood(q, d, r=3.0):
	p = near("flood_mast", q, facing(d), 1.0, r)
	if p is not None: [light(p + unit(d) * e + out_of(unit(d)) * s, 0.85) for e, s in ((2.5, 0), (7.5, -3.5), (7.5, 3.5))]
def guide(q, r=2.0): return near("post_round_" + stage.pick(["smile", "duck", "snail", "nibble"]), q, turn(), 1.0, r, quiet=True)


# ---- the squares ------------------------------------------------------------------------------------------------------------------------------------------------
WAYS = [stage._green["ways"][stage._green["ways"][:, 2] == i][:, :2] for i in np.unique(stage._green["ways"][:, 2])]
def flowers():
	"""Every bed of the lawns: lavender round it, summer flowers within."""
	n = 0
	for x, y, w, d, t in stage._green["beds"]:
		m = max(w, d) + 0.3; take(V(x, y), t, w * 2, d * 2)
		for i in np.arange(-m, m, 0.44):
			for j in np.arange(-m, m, 0.44):
				q = V(x + i, y + j) + D.uniform(-0.07, 0.07, 2)
				if bed_(q) < 0.55: continue
				rim = any(bed_(q + e) < 0.5 for e in (V(0.42, 0), V(-0.42, 0), V(0, 0.42), V(0, -0.42)))
				if rim: put("farm/lavender_a", q, turn(), float(D.uniform(0.75, 1.0))); n += 1
				elif D.random() < 0.62: put("town/flowers_bistro_1", q, turn(), float(D.uniform(0.85, 1.05))); n += 1
	return n
ASKEW = 0.775
def hedge(a, b, k=0.62):
	"""Box leaves from the old town, 3.95 by 1.05 by 1.25 metres, one behind the other. The model lies aslant in its own frame, ASKEW from its x axis towards z."""
	a, b = V(*a), V(*b); l = float(np.hypot(*(b - a))); n = max(math.ceil(l / (3.9 * k) - 0.2), 1); u = unit(b - a)
	for i in range(n):
		q = a + u * l * (i + 0.5) / n
		if deep_(q) > 0.3 and free(q, yaw_of(u), 3.7 * k, 1.1 * k): put("town/bux_hedge_box_long_low_1", q, yaw_of(u) + ASKEW, k, WALK + lift(q) - 0.05); take(q, yaw_of(u), l / n, 1.2 * k)
def fountain():
	"""Four lawns round the water, a hall of light over it, a terrace in the west, giant chess in the east; the Golden Plop looks at whoever comes out of Umbrella Lane."""
	at_ = lambda x, y: heart + V(x, y); x, y = heart
	near("golden_plop", at_(17.5, 26.2), facing(V(0.45, -1))); near("founder", at_(0, 15.8), facing(S_)); near("chess_ground", at_(28.7, -19.8), 0.0, bit=STANDS)
	near("piano", at_(25.4, -11.0), facing(V(-1, 0.35))); near("busker", at_(26.8, 14.5), facing(V(-1, -0.2)))
	near("kiosk", at_(0.0, -17.6), facing(S_), 1.0, 4.0); near("cart_ice", at_(-10.5, -24.0), facing(S_)); near("cart_dogs", at_(12.0, -24.0), facing(S_)); near("cart_pretzel", at_(-8.6, 23.6), facing(V(0.3, 1))); near("cart_juice", at_(9.8, 25.6), facing(V(0, 1)))
	ring = masts([at_(12.05 * math.sin(math.radians(22.5 + 45 * i)), 12.05 * math.cos(math.radians(22.5 + 45 * i))) for i in range(8)], r=0.6)
	out_ = [at_(6.4, 21.2), at_(25.2, 7.6), at_(25.2, -7.4), at_(6.2, -21.6), at_(-6.2, -21.6), at_(-22.4, -7.3), at_(-23.4, 8.2), at_(-6.4, 21.2)]
	for i, p in enumerate(out_):
		q = near("mast", p, turn(), 1.0, 1.6)
		if q is not None and ring[i] is not None: hang(ring[i], q); light(q, 0.7)
	for gx in (-21.6, -14.2):
		for gy in (-5.4, -2.0, 2.0, 5.4): near("cafe_umbrella", at_(gx, gy), turn(), 1.0, 0.6, quiet=True)
	for i, (gx, gy, kind) in enumerate(((13.4, -5.6, "stall_flowers"), (22.4, -5.6, "stall_odds"), (13.4, 5.6, "stall_bread"), (22.4, 5.6, "stall_cheese"))): near(kind, at_(gx, gy), facing(V(0, 1 if gy < 0 else -1)), 1.0, 1.2)		# a small market on the way to Umbrella Lane
	for q, kind in ((at_(26.4, -3.2), "ash_b"), (at_(26.4, 4.4), "oak_c"), (at_(33.6, -9.8), "aspen_b"), (at_(30.6, 21.0), "aspen_b"), (at_(-0.4, 33.0), "oak_c"), (at_(-13.6, 33.4), "ash_b"), (at_(22.6, 34.2), "aspen_b")):
		if tree(kind, q, 0.82, 0.95) and kind != "aspen_b": taken[stage._inside(q, 0.0, 1.2, 1.2)[0]] &= np.uint8(255 - STANDS); near("bench_ring", q, 0.0, 1.0, 0.0, quiet=True)
	near("cart_coffee", at_(-22.6, 0.0), facing(E_), 1.0, 1.0); near("aboard_cocoa", at_(-12.6, -1.6), facing(E_), 1.0, 1.5)
	for s in (-1, 1):		# benches along the ways, their backs to the lawns
		for i, v in enumerate((-18.6, -15.9, -13.2, 13.4, 16.1, 18.8)): near(["bench_long", "bench_stone", "bench_long"][i % 3], at_(s * 6.95, v), facing(V(-s, 0)), 1.0, 0.3, quiet=True)
		for i, u in enumerate((14.0, 17.2, 20.4)): near(["bench_stone", "bench_long", "bench_stone"][i], at_(u, s * 6.95), facing(V(0, -s)), 1.0, 0.3, quiet=True)
		near("town/paris_trashcan_01a_1", at_(s * 7.0, -11.6), 0.0, 1.0, 0.6, quiet=True); near("town/paris_trashcan_01a_1", at_(s * 7.0, 20.6), 0.0, 1.0, 0.6, quiet=True); near("town/paris_trashcan_01a_1", at_(11.6, s * 7.0), 0.0, 1.0, 0.6, quiet=True)
	for sx in (-1, 1):		# hedges on the outer sides, three trees in every corner
		for sy in (-1, 1):
			hedge(at_(sx * 9.6, sy * 20.3), at_(sx * 21.6, sy * 20.3)); hedge(at_(sx * 21.9, sy * 10.2), at_(sx * 21.9, sy * 19.4))
			for kind, u, v in (("ash_b", 19.6, 18.0), ("oak_c", 19.4, 11.2), ("aspen_b", 12.0, 18.2)): tree(kind, at_(sx * u, sy * v), 0.82, 0.98)
			tree("bush_c", at_(sx * 16.4, sy * 18.4), 0.8, 1.1, 0.9); tree("bush_a", at_(sx * 20.4, sy * 14.6), 0.8, 1.1, 0.8)
	near("picnic_a", at_(14.6, -13.2), 0.7, level=0.5); near("picnic_b", at_(-15.4, 14.2), -0.6, level=0.5); near("gnomes", at_(15.0, 12.4), 2.4, level=0.6); near("stand_toes", at_(-9.0, -18.9), facing(V(0.4, -1)), 0.8); near("stand_nap", at_(17.0, -9.0), facing(V(0.2, 1)), 0.8)
	near("town_map", at_(-3.4, -23.6), facing(N_)); near("town_map", at_(4.4, 25.4), facing(S_)); near("clock_post", at_(-4.6, 25.4), facing(S_)); near("advert_column", at_(-20.4, 24.4), 0.4)
	for i, (u, v) in enumerate(((-15.4, 26.8), (-11.0, 28.4), (-6.6, 29.6), (11.6, 32.2))): near("flag_" + "abcd"[i], at_(u, v), facing(V(0.1, 1)), 1.0, 1.6)
	for u, v in ((-5.4, -5.2), (6.6, 7.0), (16.0, 0.6), (28.0, 3.4), (-3.0, 20.4)): near("pigeons_a", at_(u, v), turn(), 1.0, 1.5, quiet=True, bit=0)
	flat("chalk_hop", at_(30.2, -5.4), 0.15); flat("chalk_sun", at_(-5.0, 23.0), 0.4); flat("chalk_cat", at_(3.6, 11.6), -0.5); flat("chalk_snail", at_(26.4, 6.0), 1.3)
	for i in range(3): flat("chalk_arrow", V(61.0 - i * 5.2, 36.6 + i * 4.9), yaw_of(unit(V(-0.73, 0.69))))		# to the plop
def pickle():
	m = V(177.6, 91.4); near("pickle_big", m, facing(V(-0.15, 1))); masts([m + V(8.6 * math.sin(a), 8.0 * math.cos(a)) for a in np.arange(0.5, 6.7, math.pi / 3)][:6], kind="garland_gay", r=2.0)
	for q, kind in ((V(188.6, 96.6), "aspen_b"), (V(166.4, 95.4), "oak_c"), (V(183.4, 80.4), "ash_b")):
		if tree(kind, q, 0.8, 0.95): taken[stage._inside(q, 0.0, 1.2, 1.2)[0]] &= np.uint8(255 - STANDS); near("bench_ring", q, 0.0, 1.0, 0.0)
	near("cart_pretzel", (170.2, 86.4), facing(V(1, 0.4))); near("yard_kegs", (185.0, 90.6), facing(V(-1, 0))); near("stall_odds", (190.6, 89.4), facing(V(-1, 0.3)), 1.0, 4.0); near("cheese_wheels", (172.6, 100.4), 0.6); near("advert_column", (167.0, 89.4)); near("post_a", (182.4, 101.6), 2.0); near("arcade", (187.4, 99.4), facing(V(-1, -0.3)), 1.0, 5.0)
	some(["bench_long", "tub_flowers", "bench_stone"], m, 9.0, 6, apart_=3.0); flat("chalk_snail", (173.0, 96.6), 0.4); flat("chalk_dino", (184.6, 86.4), -0.5); near("pigeons_a", (180.6, 97.0), 0.0, bit=0); near("stand_goat", (164.4, 98.0), facing(V(1, 0.2)))
SHIP = []		# where the Soggy Biscuit lies, for its wheel and its chute (dress_fun.py)
def ship():
	"""It fills the bare end of Herring Square and lies off the way of everybody who walks there. Its bowsprit is over all heads. Its keel is at x 0, its plank at +z, its chute behind it."""
	best = None; blocks = lambda s, m, bit: int((taken[s][m] & bit > 0).sum())
	for turn_ in np.radians(np.arange(-124.0, -56.0, 2.0)):
		a, o = along(turn_), out(turn_)
		for x in np.arange(-167.0, -153.0, 0.25):
			for y in np.arange(-16.0, 12.0, 0.5):
				m = V(x, y) + a * -1.6 + o * 0.52
				if house_at(m) or not all(k_(m + a * u + o * v) > 0.45 for u in (-7.1, 6.6) for v in (-2.45, 2.45)): continue
				w = stage._inside(m, turn_, 14.2, 4.9)
				if blocks(*w, STANDS): continue
				got = blocks(*w, WALKED); best = min(best or (1e9,), (got, abs(x + 160.0) + abs(y), float(turn_), x, y))
	print("ship   ", best and [round(float(v), 2) for v in best])
	if best is None or best[0] > 6: failed.append("ship"); return
	turn_, q = best[2], V(*best[3:]); a, o = along(turn_), out(turn_); put("ship_biscuit", q, turn_, 1.0, WALK); take(q + a * -1.6 + o * 0.52, turn_, 14.2, 4.9); take(q + a * 6.2, turn_, 1.6, 1.2, OVER); light(q + a * 2.6, 0.7); light(q - a * 2.6, 0.7); SHIP[:] = [(q, turn_)]
def herring():
	ship()
	m = V(-174.4, -3.6); near("herring_big", m, facing(V(-0.3, 1))); masts([m + V(*q) for q in ((-6.6, -9.4), (6.0, -9.0), (7.6, 1.6), (3.6, 11.0), (-6.4, 9.0))], kind="garland", r=2.5)
	for q, kind in ((V(-169.4, 5.4), "aspen_b"), (V(-179.6, 4.6), "oak_c"), (V(-170.2, -11.8), "aspen_b")):
		if tree(kind, q, 0.8, 0.95) and kind == "oak_c": taken[stage._inside(q, 0.0, 1.2, 1.2)[0]] &= np.uint8(255 - STANDS); near("bench_ring", q, 0.0, 1.0, 0.0)
	near("stall_fish", (-178.4, -10.4), facing(V(1, 0.5)), 1.0, 4.0); near("anchor", (-166.4, -1.2), facing(V(-1, 0))); near("quay_nets", (-179.6, 9.6), 0.5); near("quay_pots", (-172.6, 9.8), 0.1); near("cart_coffee", (-168.0, 10.6), facing(V(-1, -0.4)), 1.0, 4.0); near("town_map", (-181.4, -2.4), facing(W_)); near("advert_column", (-182.4, 3.4))
	some(["bench_long", "tub_palm", "bench_stone", "tub_bush"], m, 8.6, 6, apart_=3.0); [near("gull_" + "ab"[i % 2], m + V(D.uniform(-7, 7), D.uniform(-9, 9)), turn(), bit=0) for i in range(7)]; flat("chalk_arrow", (-180.6, -13.4), yaw_of(W_))
def palette():
	m = V(-78.6, 143.4); near("palette_big", m + V(0.4, 3.6), facing(N_)); near("easels", m + V(-5.4, -1.6), facing(V(0.6, -1))); near("busker", m + V(5.6, -0.6), facing(V(-1, -0.3)))
	for q, kind in ((m + V(6.2, 5.4), "ash_b"), (m + V(-6.2, 4.2), "oak_c")):
		if tree(kind, q, 0.72, 0.85): taken[stage._inside(q, 0.0, 1.2, 1.2)[0]] &= np.uint8(255 - STANDS); near("bench_ring", q, 0.0, 1.0, 0.0)
	masts([m + V(-7.4, -4.4), m + V(0.2, -4.8), m + V(7.0, -4.2)], False, "garland_gay", 1.6); masts([m + V(-3.6, 7.0), m + V(4.0, 7.2)], False, "garland_gay", 1.6); some(["tub_flowers", "bench_stone", "tub_bush"], m, 7.6, 4, apart_=2.6); flat("chalk_cat", m + V(-1.4, -2.8), 0.4); flat("chalk_dino", m + V(3.2, 1.4), -0.7); near("pigeons_a", m + V(-1.0, 0.4), 0.0, bit=0); near("aboard_loud", m + V(2.4, -4.4), facing(N_))
def corner():
	near("cheese_big", (140.4, 162.4), facing(V(-0.5, 0.4)), 1.0, 3.0, level=0.55); near("cheese_board", (150.6, 164.6), facing(V(0.42, -1)), 1.0, 3.0, level=0.5)
	for kind, q in (("oak_c", (137.0, 168.2)), ("ash_b", (145.6, 165.0)), ("aspen_b", (159.4, 167.4)), ("aspen_b", (136.6, 158.6))): tree(kind, q, 0.85, 1.0)
	near("gnomes", (154.6, 166.4), 1.0, level=0.6); near("wheelie_pair", (128.6, 170.6), 0.0); row(["bench_long", "bench_stone", "town/paris_trashcan_01a_1", "bench_long"], (134.0, 171.6), (166.0, 171.6), 6, S_); row(["bench_long", "tub_flowers", "bench_stone"], (132.6, 168.0), (132.6, 158.0), 3, W_); near("stand_cheese", (168.4, 168.2), facing(V(1, 0))); near("bus_stop", (146.0, 173.4), facing(S_), 1.0, 3.0)
def doughnut():
	h = min(lift(RING + V(3.4 * math.sin(a), 3.4 * math.cos(a))) for a in np.arange(0, 6.3, 0.4)); put("doughnut_big", RING, facing(V(0.55, 0.45)), 1.0, WALK + h - 0.02); take(RING, 0.0, 8.0, 7.4); light(RING + V(4.6, 0), 0.8); light(RING + V(-4.6, 0), 0.8)
def welcome():
	near("welcome_board", (215.4, 196.6), facing(V(1, -0.30)), 1.0, 5.0, level=0.45); put("doormat", V(233.4, 193.2), facing(V(1, 0.05)), 1.55, STREET); near("booth_tours", (132.4, 194.2), facing(V(-1, -0.25))); near("stand_poo", (129.6, 191.0), facing(V(-0.4, -1))); near("bench_long", (138.0, 193.6), facing(S_)); near("town_map", (136.0, 190.8), facing(N_)); near("pigeons_a", (131.0, 197.0), 0.4, bit=0)
	near("coffee_van", (146.0, 194.4), facing(V(-0.2, -1)), 1.0, 4.0); some(["cafe_b", "cafe_c", "cafe_umbrella"], (141.6, 195.6), 4.0, 4, apart_=3.0); masts([V(130.2, 197.6), V(140.4, 198.2), V(150.0, 198.0)], False, "garland", 2.0)
def squares():
	for l in WAYS: track(l, 1.35)
	n = flowers(); [f() for f in (fountain, pickle, herring, palette, corner, doughnut, welcome)]; return "%d flowers; no room for: %s" % (n, "; ".join(failed) or "-")


# ---- Central Snack ------------------------------------------------------------------------------------------------------------------------------------------------
def contour():
	"""Where the low wall of the park runs: just inside its edge, and never so near to the street that the pavement gets too narrow."""
	P = np.array([local(q) for q in plan["places"]["park"]]); P = P if ((P - np.roll(P, 1, 0))[:, 0] * (P + np.roll(P, 1, 0))[:, 1]).sum() > 0 else P[::-1]; L = []
	S = lengths(P, True)
	for s in np.arange(0, S[-1], 1.0):
		q, t = at(P, s, True); o = out_of(t); o = o if p_(q + o) > p_(q) else -o
		for r in np.arange(0.25, 7.0, 0.25):
			if p_(q + o * r) > 0.22 and k_(q + o * r) > 2.35: break
		L.append(q + o * r)
	L = np.array(L)
	for _ in range(6): L = (np.roll(L, 1, 0) + L * 2 + np.roll(L, -1, 0)) / 4
	return L
def gates():
	"""One for every way that leaves the park, square to it. Gives back where the wall is open."""
	G = []
	for w in park["ways"]:
		if w["closed"] or not (w["name"].endswith("Gate") or w["name"].endswith("Avenue")): continue
		L = np.array([local((q[0], q[2])) for q in w["line"]]); L = L if p_(L[0]) < p_(L[-1]) else L[::-1]
		if p_(L[0]) > 3.5: continue
		i = next((i for i, q in enumerate(L) if p_(q) > 0.4), 0); t = unit(L[min(i + 2, len(L) - 1)] - L[max(i - 1, 0)]); G.append((L[i], facing(-t), "gate_snack_wide" if w["wide"] > 6 else "gate_snack", w["name"]))
	return G
def park_():
	n = {}; before = {k: len(v) for k, v in sets.items()}; failed.clear()
	for w in park["ways"]: track(np.array([local((q[0], q[2])) for q in w["line"]]), w["wide"] * 0.5 + 0.1, w["closed"])
	G = gates()
	for q, yaw, kind, name in G: put(kind, q, yaw, 1.0, WALK + lift(q) - 0.02); [take(q + along(yaw) * s * (3.95 if kind.endswith("wide") else 2.7), yaw, 1.0, 1.0) for s in (-1, 1)]; light(q, 0.6)
	L = contour(); S = lengths(L, True); s = 0.0; wall = 0
	def open_(q): return any(np.hypot(*(q - g[0])) < (6.4 if g[2].endswith("wide") else 5.0) for g in G) or any(np.hypot(*(q - walks[a][i])) < 2.7 for a, i in DOORS)
	pk = [i for i, w in enumerate(plan["walks"]) if w["kind"] == "park"]; DOORS = [(a, i) for a, i, b, j, z in plan["links"] if a in pk] + [(b, j) for a, i, b, j, z in plan["links"] if b in pk]
	while s < S[-1] - 1.0:
		done = False
		for piece, long in (("wall_park", 4.0), ("wall_park_half", 2.0)):
			a, b = at(L, s, True)[0], at(L, s + long, True)[0]; m = (a + b) / 2; u = unit(b - a)
			if s + long > S[-1] + 0.5 or open_(a) or open_(b) or open_(m): continue
			put(piece, m, yaw_of(u), 1.0, WALK + min(lift(a), lift(b), lift(m)) - 0.03); take(m, yaw_of(u), long, 0.5); s += float(np.hypot(*(b - a))) * 0.998; wall += 1; done = True; break
		if not done: s += 0.5
	n["wall"] = wall; pad = {k: (local((v[0], v[2])), v[1], v[3]) for k, v in park["pads"].items()}
	q, y, r = pad["bandstand"]; put("bandstand", q, 0.6, 1.0, y); take(q, 0.6, 9.0, 9.0); [light(q + V(5 * math.sin(a), 5 * math.cos(a)), 0.5) for a in (0.6, 2.7, 4.8)]; hold = lambda k, x, z, yaw=0.0, s=1.0: near(k, q + V(x, z), yaw, s, 1.5, y)
	[hold("bench_long", 7.4 * math.sin(0.6 + a), 7.4 * math.cos(0.6 + a), 0.6 + a + math.pi) for a in (-0.72, -0.36, 0.36, 0.72)]
	q, y, r = pad["playground"]; hold("play_lick", -4.6, -2.4, 0.9); hold("play_dome", 4.7, -4.8, 0.3); hold("play_swings", 5.4, 3.4, 1.3); hold("play_sand", -1.4, 6.8, 0.2); hold("toy_round_foot", -6.8, 4.9, 0.4); hold("bench_sofa", 3.2, 8.7, facing(N_)); hold("stand_dragon", 8.6, -0.4, facing(W_)); hold("bench_long", 0.6, -9.2, facing(S_)); flat("chalk_hop", q + V(0.6, 0.2), 0.8, 1.0, y); flat("chalk_dino", q + V(1.2, 6.6), -0.3, 1.0, y)
	q, y, r = pad["terrace"]; [hold("cafe_umbrella", 5.6 * math.sin(a), 5.6 * math.cos(a), a) for a in (0.75, 1.65, 2.45, 3.85, 4.65, 5.5)]; hold("cart_ice", -7.6, -1.2, facing(V(1, 0.2))); hold("kiosk", 7.8, 1.6, facing(W_)); hold("pigeons_a", 1.0, 3.0); hold("stand_duck", 3.4, -7.8, facing(S_)); masts([q + V(8.6 * math.sin(a), 8.6 * math.cos(a)) for a in np.arange(0.35, 6.5, math.pi / 3)][:6], r=1.8)
	q, y, r = pad["rose"]; hold("rose_arch", -5.4, 0.6, facing(E_)); hold("rose_arch", 5.2, 2.2, facing(V(1, 0.6))); hold("bench_stone", 0.6, -5.6, facing(S_)); hold("gnomes", 2.0, 5.0, 2.0); hold("pigeon_hotel", 7.6, -5.4)
	a, b = (np.array(p) for p in park["bridge"]); put("park_bridge", (local(a[[0, 2]]) + local(b[[0, 2]])) / 2, yaw_of(unit((b - a)[[0, 2]])), 1.0, (a[1] + b[1]) / 2)
	n["picnics"] = some(["picnic_a", "picnic_b", "picnic_a", "picnic_b", "bench_sofa"], (-20, -50), 19.0, 8, apart_=6.0, level=0.5); top, foot = V(-52.0, -67.0), V(-31.0, -51.5)
	near("cheese_wheels", top, toward(top, foot), level=0.9); near("stand_cheese", top + V(2.6, -1.6), toward(top, foot), level=0.9); [near("bales", foot + V(-1.9 + 3.5 * i, 2.6 - 3.0 * i), toward(foot, top), level=0.6) for i in range(3)]; near("flag_d", foot + V(4.6, -4.4), 0.8, level=0.6); near("stand_snail", V(-8.0, -36.0), 0.6)
	W = stage._hill["pond"]; x0, y0, g = stage._hill["frame"]; deep = np.argwhere(W < np.quantile(W[W < 0], 0.4)) if (W < 0).any() else []; wet = lambda q: float(sample(W, q, x0, y0, g)); water = park["water"]
	spots = [V(x0 + j * g, y0 + i * g) for i, j in deep]; bridge_ = (local(a[[0, 2]]) + local(b[[0, 2]])) / 2; spots = [q for q in spots if np.hypot(*(q - bridge_)) > 9.0]; done = []
	for kind, k, yy in (("duck_big", 1.25, -0.35), ("boat_row", 1.0, -0.16), ("boat_row", 1.0, -0.16)):
		for i in D.permutation(len(spots)):
			if all(np.hypot(*(spots[i] - e)) > 8.0 for e in done): done.append(spots[i]); put(kind, spots[i], turn(), k, water + yy); break
	for q, kind in ((V(-96, -84), "gnomes"), (V(118, -92), "gnomes"), (V(60, -92), "gnomes"), (V(-84, -20), "picnic_b"), (V(84, -18), "picnic_a"), (V(10, -86), "stand_squirrel"), (V(120, -76), "stand_head"), (V(-90, -60), "stand_goat"), (V(-44, -26), "stand_queue"), (V(72, -34), "stand_dont"), (V(20, -34), "stand_duck")): near(kind, q, turn(), 1.0, 7.0, level=0.7)
	near("hives", V(112, -64), turn(), 1.0, 16.0, level=0.12)
	for i in range(16): q = V(D.uniform(-94, 132), D.uniform(-104, -14)); flat("plop_" + ["mine", "oops", "art", "two"][i % 4], q, turn(), 1.0) if p_(q) > 4 and wet(q) > 0.5 and free(q, 0, 0.6, 0.6, 0.0, 3) else None
	for i in range(9): q = V(D.uniform(-90, 128), D.uniform(-100, -14)); near("pigeons_a", q, turn(), 1.0, 0.0, level=0.3, bit=0, quiet=True) if p_(q) > 4 and wet(q) > 0.5 else None
	return "%s, %d gates; no room for: %s" % (n, len(G), "; ".join(failed) or "-")


# ---- the shore ----------------------------------------------------------------------------------------------------------------------------------------------------
def region(q):
	x, y = q
	if x < -170 and -66 < y < 92: return "harbour"
	if x < -95 and y <= -66: return "yard"
	if y < -200 and x < 100: return "north"
	if y < -60 and x >= 100: return "gardens"
	if x > 170 and y < 118: return "cove"
	if x > 118: return "gate"
	if -80 < x < 58: return "beach"
	return "arts"
TREES = {"yard": (["pine_b", "pine_a", "pine_c", "pine_b", "aspen_b", "pine_c"], 5.2, 0.85), "north": (["ash_b", "ash_b", "oak_c", "ash_a"], 7.5, 0.6), "gardens": (["oak_b", "ash_b", "aspen_a", "oak_a", "oak_c", "aspen_b"], 7.2, 0.7), "cove": (["pine_b", "pine_c", "aspen_b", "pine_c", "oak_c"], 6.0, 0.8), "gate": (["ash_b", "oak_c", "oak_b", "aspen_b"], 7.0, 0.7), "beach": (["pine_b", "pine_c", "pine_b", "aspen_b"], 6.5, 0.7), "arts": (["oak_c", "ash_b", "aspen_b", "oak_a", "oak_b"], 7.0, 0.75), "harbour": (["pine_b"], 8.0, 0.5)}
seaward = lambda q: -unit(V(c_(q + V(1.5, 0)) - c_(q - V(1.5, 0)), c_(q + V(0, 1.5)) - c_(q - V(0, 1.5))))
WALL = np.array([local(q) for q in plan["shore"]]) if "shore" in plan else None
def sand(q):
	"""As Quay.sand: how high the beach lies there."""
	x = q[0] + CX; aside = max(-580.0 - x, x + 484.0, 0.0); o = -c_(q)
	if aside > 18 or q[1] < 100 or o < -1.7: return None
	return WALK - 0.04 - abs(o) * (0.30 if o > 0 else 0.5) - aside * 0.5 - max(o - 25, 0) * 0.30
def along_path():
	"""Lamps with bowls of flowers and benches along the winding path, every one looking at the sea."""
	n = [0, 0]
	for l in WAYS:
		S = lengths(l); s = 4.0; i = 0
		while s < S[-1] - 2.0:
			q, t = at(l, s); o = out_of(t); sea = seaward(q); o = o if o @ sea > 0 else -o; side = -o if i % 2 == 0 else o; r = next((r for r in np.arange(0.8, 3.4, 0.1) if way_(q + side * r) > 0.42), None)
			if r is not None and deep_(q + side * r) > 0.3: n[0] += lamp(q + side * r, -side, 0.92)
			q, t = at(l, min(s + 5.5, S[-1])); o = out_of(t); o = o if o @ seaward(q) > 0 else -o; r = next((r for r in np.arange(0.8, 3.6, 0.1) if way_(q - o * r) > 0.62), None)
			if r is not None and deep_(q - o * r) > 0.6:
				b = q - o * r; kind = ["bench_long", "kit/bench_0", "bench_long", "bench_stone"][i % 4]; h = lift(q - o * (r - 0.3))
				if fits(kind, b, facing(o)): fit(kind, b, facing(o), 1.0, WALK + h - 0.03); n[1] += 1; near("town/paris_trashcan_01a_1", b + t * 1.6, 0.0, 1.0, 0.5, quiet=True, level=0.5) if i % 3 == 1 else near("tub_flowers", b - t * 1.7, 0.0, 0.85, 0.4, quiet=True, level=0.5) if i % 3 == 2 else None
			s += 11.0; i += 1
	return n
def along_wall():
	"""The promenade on the edge of the quay: benches that look at the water, telescopes, bins, boxes of books."""
	n = {}
	for w, l in zip(plan["walks"], walks):
		if w["kind"] != "shore": continue
		S = lengths(l, True); i = 0
		for s in np.arange(3.0, S[-1], 7.5):
			q, t = at(l, s, True)
			if c_(q) > 4.4: continue		# this is its other side, along the street
			sea = seaward(q); here = region(q); b = q - sea * 1.25; i += 1; what = {"harbour": ["", "bench_stone", "", "barrels", "", "bench_long"], "north": ["bench_long", "tub_flowers", "bench_long", "kit/telescope_0", "bench_stone", "town/paris_trashcan_01a_1"]}.get(here, ["bench_long", "", "bench_stone", "town/paris_trashcan_01a_1", "bench_long", "tub_palm", "kit/telescope_0", ""])
			kind = what[i % len(what)]
			if kind == "": continue
			p = q + sea * 1.5 if kind.startswith("kit/tele") else b
			if near(kind, p, facing(sea), 1.0, 0.6, quiet=True) is not None: n[kind] = n.get(kind, 0) + 1
	return sum(n.values())
def grove():
	n = 0; deep = stage._green["deep"]; stems = []; small = 0; ny, nx = deep.shape; gx, gy = (BOX[1] - BOX[0]) / (nx - 1), (BOX[3] - BOX[2]) / (ny - 1); grass = np.argwhere(deep > 0.9); some_ = lambda m: [V(BOX[0] + (j + D.random() - 0.5) * gx, BOX[2] + (i + D.random() - 0.5) * gy) for i, j in grass[D.permutation(len(grass))[:m]]]
	for q in some_(9000):
		if p_(q) > 0 or c_(q) > 60: continue
		here = region(q); kinds, gap, much = TREES[here]; back = min(max((c_(q) - 7.0) / 9.0, 0.12), 1.0)		# the view to the sea stays open
		if D.random() > much * back: continue
		if any((q[0] - x) ** 2 + (q[1] - y) ** 2 < gap ** 2 for x, y in stems): continue
		if tree(kinds[int(D.integers(len(kinds)))], q, 0.72, 0.98): stems.append(tuple(q)); n += 1
	for q in some_(5000):		# bushes and ferns at their feet
		if small >= 420 or p_(q) > 0 or c_(q) > 60 or way_(q) < 0.9 or not free(q, 0, 0.7, 0.7): continue
		d = min((math.hypot(q[0] - x, q[1] - y) for x, y in stems), default=99.0)
		if d > 3.4 or D.random() > 0.5: continue
		kind = ["trees/bush_b", "nature/fern_a", "trees/bush_a", "nature/tuft_b", "nature/fern_a", "trees/bush_c"][int(D.integers(6))]; put(kind, q, turn(), float(D.uniform(0.7, 1.1))); take(q, 0, 0.7, 0.7); small += 1
	return n, small
def harbour():
	at_ = lambda x, y: V(x, y)
	near("fish_hall", (-202.4, -2.0), facing(W_), 1.0, 5.0); near("gate_harbour", (-197.6, -16.0), facing(V(1, 0.35)), 1.0, 4.0); on_foot("crane_quay", (-207.2, 23.5), facing(E_), 4.9, 5.6); near("boathouse", (-224.5, 83.0), facing(V(-1, -0.1)), 1.0, 5.0); near("container_b", (-203.0, 37.6), facing(V(1, 0.1)), 1.0, 5.0); near("container_a", (-206.4, 46.4), 0.35, 1.0, 5.0)
	for kind, x, y in (("crates_high", -203.6, 53.0), ("cargo_a", -208.6, 53.4), ("cargo_b", -205.0, 58.6), ("cargo_c", -213.0, 60.4), ("cargo_a", -218.6, 66.0), ("crates_high", -224.0, 60.8), ("nets_dry", -214.6, 71.6), ("nets_dry", -205.8, 13.0), ("nets_dry", -223.4, -40.0), ("fish_rack", -219.0, -30.4), ("fish_rack", -226.6, -49.4), ("fish_rack", -221.6, -46.0), ("boat_dry", -228.0, 94.0), ("boat_row", -229.0, 70.6), ("quay_crates", -208.8, 15.6), ("quay_crates", -213.0, -20.6), ("anchor", -201.0, -22.0), ("pallets", -198.6, 25.4), ("barrels", -201.6, 30.6), ("tyres", -212.4, 48.2), ("quay_nets", -227.4, -56.0), ("boat_dry", -215.0, -33.6), ("cargo_b", -206.6, -24.6), ("yard_shed", -212.0, -39.4), ("skip", -199.0, 62.4)): near(kind, (x, y), turn(), 1.0, 5.0)
	near("town_map", (-196.8, 8.6), facing(E_), 1.0, 3.0); n = 0; flood((-206.4, 12.6), V(-1, 0.4)); flood((-209.0, 40.4), V(-1, -0.2)); flood((-216.6, 56.8), V(-1, 0.3)); flood((-208.6, -17.4), V(-1, -0.4)); flood((-222.6, -37.0), V(-1, -0.6)); flood((-220.4, 90.4), V(-1, 0.1)); [light(V(-202.4 + x, -2.0 + y), 0.75) for x in (-2, 2) for y in (-4.5, 0, 4.5)]
	for w, l in zip(plan["walks"], walks):
		if w["kind"] != "shore": continue
		S = lengths(l, True)
		for i, s in enumerate(np.arange(0.0, S[-1], 4.4)):		# on the very edge
			q = at(l, s, True)[0]
			if c_(q) > 4.4 or region(q) != "harbour": continue
			sea = seaward(q); e = c_(q); kind = ["quay_bollard", "quay_pots", "quay_bollard", "quay_nets", "quay_bollard", "quay_fish"][i % 6]; back = 0.6 if kind == "quay_bollard" else 1.35; n += near(kind, q + sea * (e - back), facing(-sea), 1.0, 0.0, quiet=True, grow=0.0) is not None
	return n
def afloat():
	"""Boats at the wall, and buoys that say where the harbour ends."""
	n = 0
	for kind, q, away in (("boat_cod", (-213, -18), 3.0), ("boat_biscuit", (-209, 38), 3.0), ("boat_tea", (-221, 66), 3.0), ("boat_row", (-206, 8), 2.0), ("boat_row", (-229, 58), 2.0), ("boat_row", (-232, -52), 2.0), ("boat_biscuit", (232, -84), 3.0), ("boat_row", (229, -96), 2.0), ("boat_row", (238, 8), 2.0), ("boat_cod", (246, 30), 3.0), ("boat_row", (118, -224), 2.0), ("boat_row", (-124, -222), 2.0), ("boat_tea", (-108, -226), 3.0), ("marker", (-250, -30), 0), ("marker", (-246, 40), 0), ("marker", (-16, 240), 0), ("marker", (262, -40), 0), ("marker", (-60, 232), 0)):
		q = V(*q)
		for _ in range(200):		# until it lies so far from the wall
			c = c_(q); w = (away and -away - 0.2 or min(c, -9.0)) - c
			if abs(w) < 0.1: break
			q = q - seaward(q) * w * 0.7
		sea = seaward(q); put(kind, q, yaw_of(out_of(sea)) + float(D.uniform(-0.08, 0.08)), 1.0, SEA - (0.10 if kind == "boat_row" else 0.0)); n += 1
	return n
def piers():
	"""Four round piers, and what each is for."""
	P = {p["name"]: (local(p["at"]), unit(local(p["at"]) - local(p["from"]))) for p in plan["piers"]}; on = lambda kind, m, a, r, yaw=None, k=1.0, y=WALK: (put(kind, m + V(math.sin(a), math.cos(a)) * r, a + math.pi if yaw is None else yaw, k, y), take(box_at(kind, m + V(math.sin(a), math.cos(a)) * r, a + math.pi if yaw is None else yaw, k)[0], a, 1.5, 1.0))
	def green(m, r0=5.2, r1=6.6, n=46, pad=None):
		for i in range(n):
			a = i * 2.39996; r = r0 + (r1 - r0) * ((i * 0.618) % 1)
			if pad is None or np.hypot(*(m + V(math.sin(a), math.cos(a)) * r - pad)) > 7.3: put(["farm/lavender_a", "nature/tuft_b", "farm/lavender_b", "nature/fern_a"][i % 4], m + V(math.sin(a), math.cos(a)) * r, a, float(D.uniform(0.7, 1.0)), WALK)
	# a helicopter lands in the middle of each: six metres round it stay free, and nothing grows through its plate, which is seven wide
	m, o = P["North"]; put("lighthouse", m + o * 8.7, facing(-o), 0.82, WALK); green(m + o * 8.7, 2.1, 3.4, 60, m); a0 = math.atan2(-o[0], -o[1]); [on("bench_stone", m, a0 + a, 8.4) for a in (0.9, 1.9, -0.9, -1.9)]; on("kit/telescope_0", m, a0 + 2.4, 9.4, a0 + 2.4)
	m, o = P["East"]; put("whale_statue", m + o * 8.6, facing(-o), 0.92, WALK); green(m + o * 8.6, 2.4, 3.6, 60, m); a0 = math.atan2(-o[0], -o[1]); [on("bench_long", m, a0 + a, 8.5) for a in (0.9, 1.9, -0.9, -1.9)]; on("cart_ice", m, a0 + 2.36, 8.7); on("gull_a", m, a0 - 2.5, 9.4, 1.0)
	m, o = P["Garden"]; put("trees/oak_b", m + o * 7.8, 1.0, 1.0, WALK); put("bench_ring", m + o * 7.8, 0.0, 1.0, WALK); green(m + o * 7.8, 1.9, 3.4, 60, m); a0 = math.atan2(-o[0], -o[1]); M = []
	for a in (0.60, 1.45, 2.25, 4.05, 4.85, 5.65): q = m + V(math.sin(a0 + a), math.cos(a0 + a)) * 8.9; put("mast", q, turn(), 1.0, WALK); M.append(q)
	[hang(M[i], M[(i + 1) % 6]) for i in range(5)]; [on("cafe_a", m, a0 + a, 8.2) for a in (1.02, 1.85, 4.45)]
	m, o = P["Harbour"]; a0 = math.atan2(-o[0], -o[1]); [on(kind, m, a0 + a, r) for kind, a, r in (("stall_fish", 0.78, 7.9), ("fish_rack", 1.32, 8.2), ("fish_rack", 1.86, 8.2), ("quay_crates", 2.48, 8.2), ("nets_dry", 3.14, 8.6), ("cargo_b", 3.76, 8.2), ("quay_pots", 4.28, 8.6), ("barrels", 4.72, 8.2), ("quay_nets", 5.36, 8.2))]; [on("gull_" + "ab"[i % 2], m, a0 + 0.9 + i * 0.8, 9.4, i * 1.7) for i in range(6)]
	return 4
def beach():
	"""Sand down to the water: huts along the wall, parasols, castles, somebody's boat."""
	n = {}; rng = np.random.default_rng(88)
	for q in plan["beach"]: track([local(q[:2]), local(q[2:])], 1.6)
	def lay(kind, x, o, k=1.0, tilt=0.0, grow=0.15):
		"""x along the bay, o metres down from the wall."""
		q = V(x, 184.0)
		for _ in range(120):
			w = -o - c_(q)
			if abs(w) < 0.05: break
			q = q - seaward(q) * w * 0.7
		h = sand(q)
		if h is None or h < SEA + 0.12 or not fits(kind, q, facing(seaward(q)) + tilt, k, grow): return False
		c, w, d = box_at(kind, q, facing(seaward(q)) + tilt, k); put(kind, q, facing(seaward(q)) + tilt, k, h); take(c, facing(seaward(q)) + tilt, w, d); n[kind] = n.get(kind, 0) + 1; return True
	for x in np.arange(-44.0, 17.0, 3.1): lay("sand_hut", x, 2.3, grow=0.1)
	for kind, x, o, tilt in (("sand_volley", -29.0, 12.0, 0.0), ("sand_guard", -12.0, 12.5, 0.0), ("sand_castles", 4.0, 13.5, 0.0), ("sand_castles", -39.0, 13.5, 0.0), ("sand_surf", -20.0, 8.4, 0.0), ("sand_surf", 9.0, 8.6, 0.0), ("sand_boat", 13.0, 15.0, 0.7), ("sand_boat", -44.0, 15.5, -0.5)):
		if not any(lay(kind, x + dx, o + do, 1.0, tilt, 0.05) for do in (0.0, 1.5, -1.5, 3.0, -3.0) for dx in (0.0, 2.0, -2.0, 4.0, -4.0, 6.5, -6.5, 9.0, -9.0)): failed.append(kind)
	kinds = Deck({"sand_beds": 5, "sand_towels": 4, "sand_wind": 3}, 3)
	for _ in range(420): lay(kinds.draw(), rng.uniform(-52, 26), rng.uniform(6.0, 16.5), tilt=rng.uniform(-0.3, 0.3))
	for i in range(40): x, o = rng.uniform(-54, 28), rng.uniform(4, 18.5); lay("gull_a" if i % 2 else "gull_b", x, o, 1.0, rng.uniform(-3, 3), 0.0) if i < 22 else None
	for x in (-24.0, -2.0): near("gate_beach", (x, 178.4), facing(N_), 1.0, 3.0)
	flood((-14.0, 182.0), S_); near("cart_ice", (-13.0, 178.2), facing(N_), 1.0, 5.0); near("cart_juice", (-34.0, 180.6), facing(N_), 1.0, 5.0); near("cart_dogs", (12.6, 180.6), facing(N_), 1.0, 5.0); near("kiosk", (24.6, 190.6), facing(V(-0.4, -1)), 1.0, 5.0); [near("cafe_umbrella", (22.0 + i * 3.2, 194.0 + (i % 2) * 1.6), turn(), 1.0, 3.0, quiet=True) for i in range(5)]; near("stand_ring", (-40.0, 183.0), facing(N_), 1.0, 4.0); near("stand_way", (3.0, 178.0), facing(N_), 1.0, 4.0)
	return n
def yard():
	for kind, x, y in (("boat_dry", -148.0, -214.6), ("boat_row", -153.0, -210.0), ("picnic_a", -140.0, -210.4), ("yard_wood", -160.0, -204.0), ("boat_dry", -166.0, -205.6), ("tool_boat", 0, 0), ("nets_dry", -172.0, -203.0), ("bales", -106.0, -217.0), ("gnomes", -134.0, -214.0), ("picnic_b", -256.0, -92.0), ("boat_row", -257.6, -100.0), ("bench_sofa", -259.0, -86.6), ("hives", -178.0, -198.0), ("stand_paint", -150.0, -217.6), ("stand_squirrel", -162.0, -209.0)):
		if kind in PIECES: near(kind, (x, y), turn(), 1.0, 5.0, level=0.6)
def north():
	q = V(-29.4, -241.4); [near("flag_" + "abcd"[i], (x, -236.6), 0.0, 1.0, 2.0) for i, x in enumerate((-33.6, -27.4, 3.0, 9.0))]; [near("tub_palm", (x, y), 0.0, 1.0, 1.5) for x, y in ((-24.0, -238.4), (-1.6, -238.4), (-24.0, -246.0), (0.4, -246.0))]; near("founder", q, facing(S_), 1.0, 3.0); near("town_map", (6.0, -238.0), facing(S_)); near("books_quay", (-31.0, -248.4), facing(V(0.6, 1)), 1.0, 3.0); near("cart_coffee", (5.6, -245.0), facing(V(-0.4, 1)), 1.0, 3.0)
	n = 0
	for x in list(np.arange(-88, -38, 6.6)) + list(np.arange(20, 78, 6.6)):
		q = V(x, -244.0)
		for _ in range(120):
			w = 1.35 - c_(q)
			if abs(w) < 0.05: break
			q = q - seaward(q) * w * 0.7
		n += near("books_quay", q, facing(-seaward(q)), 1.0, 0.9, quiet=True, dry=0.8, grow=0.0) is not None
	some(["cafe_long", "cafe_d", "cafe_umbrella"], (-6.0, -252.0), 8.0, 4, apart_=4.0); some(["picnic_b", "gnomes", "bench_ring"], (-60.0, -238.0), 16.0, 3, apart_=8.0, level=0.6); return n
def gardens():
	"""Allotments between the path and the sea, roses over the path, Nigel."""
	n = 0
	for i, (x, y) in enumerate(((214, -146), (218, -141), (213.6, -141.0), (222, -133), (217.6, -135), (225, -127), (220.6, -124), (226.4, -119), (222.0, -116.4), (227.4, -110.6), (209.4, -153.0), (205.6, -158.6))): n += near(["veg_cabbage", "veg_pumpkin", "veg_herbs"][i % 3], (x, y), facing(seaward(V(x, y))) + 0.2 * (-1) ** i, 1.0, 3.0, level=0.42) is not None
	near("scarecrow", (219.4, -138.0), facing(V(-1, 0.3)), 1.0, 3.0, level=0.6); near("scarecrow", (224.6, -122.4), facing(V(-1, -0.4)), 1.0, 3.0, level=0.6); near("hives", (207.0, -165.0), facing(V(-0.4, 1)), 1.0, 5.0, level=0.5); near("yard_shed", (211.6, -127.0), facing(V(1, 0.3)), 1.0, 5.0, level=0.5); near("pigeon_hotel", (176.0, -193.0), 0.4, 1.0, 5.0, level=0.5); near("yard_wood", (209.8, -121.6), facing(V(1, 0.2)), 1.0, 5.0, level=0.5)
	for l in WAYS:
		S = lengths(l); mid = at(l, S[-1] / 2)[0]
		if region(mid) != "gardens": continue
		for f in (0.06, 0.34, 0.62, 0.90):
			q, t = at(l, S[-1] * f); near("rose_arch", q, facing(t), 1.0, 0.0, level=0.6, mask=STANDS, bit=0)
	some(["picnic_a", "picnic_b", "gnomes", "picnic_a"], (150.0, -207.0), 14.0, 4, apart_=6.0, level=0.6); some(["picnic_b", "gnomes", "bench_sofa"], (190.0, -176.0), 16.0, 4, apart_=7.0, level=0.6); some(["picnic_a", "bench_sofa"], (219.0, -88.0), 14.0, 3, apart_=7.0, level=0.6); return n
def cove():
	for x, y in ((212.6, -73.4), (212.4, -70.4), (212.6, -67.4), (213.6, -64.2), (213.4, -57.0), (212.6, -53.8), (212.5, -50.6), (213.0, -47.4), (214.4, -44.6)): near("beach_hut", (x, y), facing(E_), 1.0, 1.6, level=0.45, mask=STANDS)		# a row of them on the grass behind the promenade
	near("surf_rack", (216.4, -41.4), facing(V(1, 0.4)), 1.0, 2.5, level=0.45)
	for kind, x, y in (("boat_dry", 232.0, -30.0), ("boat_row", 236.0, 2.0), ("quay_pots", 238.0, 20.0), ("picnic_a", 234.0, 40.0), ("nets_dry", 236.0, 64.0), ("kiosk", 232.6, 97.0), ("cart_ice", 236.0, 110.0), ("stand_ring", 238.0, 92.0), ("bench_sofa", 234.0, 78.0), ("gnomes", 232.4, 84.0), ("boat_row", 236.4, -12.0)): near(kind, (x, y), facing(seaward(V(x, y))), 1.0, 5.0, level=0.6)
	some(["cafe_umbrella", "cafe_b", "cafe_umbrella"], (234.0, 103.0), 6.0, 5, apart_=3.2, level=0.5)
def arts():
	"""The skaters' ground with the fork, pictures in the open with sofas before them."""
	c, a = V(-191.0, 171.0), 0.72; u = V(math.cos(a), math.sin(a)); w = V(-u[1], u[0]); at_ = lambda x, y: c + u * x + w * y
	near("skate_quarter", at_(-13.4, 0.5), facing(u), 1.0, 3.0); near("skate_quarter", at_(12.8, -0.8), facing(-u), 1.0, 3.0); near("skate_box", at_(-3.4, -1.6), yaw_of(u), 1.0, 2.5); near("skate_rail", at_(4.6, 2.8), yaw_of(u) + 0.2, 1.0, 2.5); near("skate_rail", at_(-7.0, 4.0), yaw_of(u) - 0.3, 1.0, 2.5); near("fork_big", at_(3.4, -6.4), facing(V(0.5, -1)), 1.0, 3.5); near("stand_way", at_(-10.0, -6.0), facing(N_), 1.0, 3.0); [near("tyres", at_(x, y), turn(), 1.0, 3.0) for x, y in ((9.0, 5.6), (-11.0, 5.4))]; near("cart_dogs", at_(8.4, -5.6), facing(-w), 1.0, 4.0); near("bench_sofa", at_(-1.0, 7.6), facing(-w), 1.0, 4.0); near("advert_column", at_(13.8, 5.0), 0.0, 1.0, 4.0)
	flood(at_(-12.6, 6.6), at_(0, 0) - at_(-12.6, 6.6)); flood(at_(13.4, -5.0), at_(0, 0) - at_(13.4, -5.0)); flat("chalk_dino", at_(0.5, 5.0), 0.3); flat("chalk_cat", at_(8.0, 1.6), 1.2); flat("chalk_sun", at_(-7.6, -4.6), 0.0); flat("chalk_hop", at_(12.0, 4.0), 0.9)
	q = near("screen_open", (-232.0, 112.0), facing(V(0.55, 1)), 1.0, 9.0, level=0.6)
	if q is not None:
		o = unit(V(0.55, 1)); s = V(-o[1], o[0]); [near("bench_sofa", q + o * (8.0 + 2.6 * j) + s * x, facing(-o), 1.0, 1.8, level=0.7, quiet=True) for j in range(2) for x in (-3.4, 1.2)]; near("projector_stand", q + o * 14.6, facing(-o), 1.0, 3.0, level=0.7); light(q + o * 3, 0.8)
	near("easels", (-215.0, 140.0), facing(V(-1, 0.4)), 1.0, 6.0, level=0.6); near("easels", (-112.0, 197.0), facing(S_), 1.0, 5.0, level=0.5); near("play_dome", (-150.0, 178.0), 0.3, 1.0, 6.0, level=0.6); some(["picnic_a", "picnic_b", "gnomes"], (-226.0, 150.0), 14.0, 4, apart_=6.0, level=0.6); some(["picnic_b", "gnomes", "picnic_a"], (-130.0, 188.0), 22.0, 4, apart_=7.0, level=0.6); some(["busker", "stall_odds"], (90.0, 194.0), 9.0, 2, apart_=6.0)
def gate_():
	near("bench_sofa", (231.0, 158.0), facing(E_), 1.0, 5.0, level=0.5); near("picnic_a", (229.0, 146.0), 0.4, 1.0, 4.0, level=0.6); near("gnomes", (228.4, 170.0), 1.0, 1.0, 4.0, level=0.6); near("coffee_van", (232.6, 122.0), facing(E_), 1.0, 5.0, level=0.5); some(["picnic_b", "picnic_a", "gnomes"], (190.0, 193.0), 16.0, 3, apart_=7.0, level=0.6)
def shore():
	failed.clear(); n = {"on the edge": harbour()}; yard(); n["book boxes"] = north(); n["vegetables"] = gardens(); cove(); arts(); gate_(); n["piers"] = piers(); n["beach"] = beach(); n["afloat"] = afloat(); n["path lamps, benches"] = along_path(); n["promenade"] = along_wall(); n["trees, bushes"] = grove()
	for w, l in zip(plan["walks"], walks):		# gulls where the wall ends
		if w["kind"] == "shore":
			for s in np.arange(6.0, lengths(l, True)[-1], 21.0):
				q = at(l, s, True)[0]
				if c_(q) < 4.4: e = q + seaward(q) * (c_(q) - 0.55) + D.uniform(-0.2, 0.2, 2); near("gull_" + "ab"[int(D.integers(2))], e, turn(), 1.0, 0.0, bit=0, quiet=True, dry=0.2)
	return "%s; no room for: %s" % (n, "; ".join(failed) or "-")
