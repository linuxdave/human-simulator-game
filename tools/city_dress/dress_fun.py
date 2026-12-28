"""What moves, sounds and answers in New Nibbling, and where: data/city_dress/fun.json, read by NibbleFun. Runs last, when everything else has its place.
A spot is [x, y, z, turn] in metres of the world: where a hand would touch the thing, and which way it looks."""
from stage import *
from dress_places import near, turn, toward, V, N_, E_, S_, W_, D
import dress_places as places
import stage

fun = {"doors": [], "spots": {}, "loose": [], "men": [], "ducks": [], "flocks": [], "steam": [], "boards": {}, "beds": []}
DICE = np.random.default_rng(5150)
def spot(q, y, yaw): return [round(float(q[0] + CX), 2), round(float(y), 2), round(float(q[1] + CZ), 2), round(float((yaw + math.pi) % (2 * math.pi) - math.pi), 3)]


# ---- what answers when somebody presses the button. kind of spot: the pieces, and whether one has to stand before them or may come from any side -------------------------
ASK = {
	"bin": (["town/paris_trashcan_01a_1", "wheelie_pair", "wheelies", "skip", "recycle", "bulky"], 1), "bags": (["bags_a", "bags_b", "bags_c", "bags_d"], 1), "post": (["post_a", "post_b"], 1), "phone": (["phone"], 1), "drink": (["drink"], 1), "hydrant": (["hydrant_a", "hydrant_b"], 0), "telescope": (["kit/telescope_0"], 0),
	"arcade": (["arcade"], 1), "clock": (["clock_post"], 0), "piano": (["piano"], 1), "busker": (["busker"], 0), "hives": (["hives"], 1), "tours": (["booth_tours"], 1), "stop": (["bus_stop"], 1), "plop": (["golden_plop"], 0), "duck_big": (["duck_big"], 0), "whale": (["whale_statue"], 0), "pigeons": (["pigeon_hotel"], 0), "map": (["town_map"], 1), "vote": (["advert_column"], 0),
	"kiosk": (["kiosk"], 1), "echo": (["stand_echo", "wall_echo"], 1), "nap": (["stand_nap", "wall_nap"], 1), "queue": (["stand_queue", "wall_queue"], 1), "moon": (["stand_moon", "wall_moon"], 1), "goat": (["stand_goat", "wall_goat"], 1), "loo": (["stand_loo", "wall_loo"], 1), "paint": (["stand_paint", "wall_paint"], 1), "ring": (["stand_ring", "wall_ring"], 1), "founder": (["founder"], 1),
}
SPLIT = ("stall_", "cart_", "tale_", "den_")		# each of these is a kind of its own
def ask():
	def one(kind, piece, before):
		for i in range(0, len(sets.get(piece, [])), 5):
			x, y, z, yaw, k = sets[piece][i:i + 5]; q = local((x, z)); s = size(piece)
			if before: q = q + along(yaw) * (s[0] + s[3]) * 0.5 * k + out(yaw) * s[5] * k * 0.9
			fun["spots"].setdefault(kind, []).append(spot(q, min(y, WALK + lift(q) + 0.3), yaw))
	for kind, (pieces, before) in ASK.items(): [one(kind, p, before) for p in pieces]
	for p in list(sets):
		if p.startswith(SPLIT): one(p, p, 1)
	for f in FRONTS:
		if f.door and f.ground != "open": q = f.at(f.door[0], 0.10); fun["doors"].append(spot(q, WALK + lift(f.at(f.door[0], 0.8)), f.yaw) + [f.trade])


def pond_(q): x0, y0, g = stage._hill["frame"]; return float(sample(stage._hill["pond"], q, x0, y0, g)) if p_(q) > 0.45 else 99.0		# metres to the water of the park, less than nothing in it
# ---- what lies about and may be kicked ----------------------------------------------------------------------------------------------------------------
lying = []
def lie(kind, q, yaw=None, room_=0.55, grow=0.0, list_=None):
	q = np.asarray(q, float)
	if not free(q, 0.0, room_, room_, grow) or c_(q) < 0.7 or pond_(q) < 0.9 or any(math.hypot(*(q - e)) < 0.8 for e in lying): return False
	h = [lift(q + V(a, b) * 0.35) for a, b in ((-1, 0), (1, 0), (0, -1), (0, 1))]
	if max(h) - min(h) > 0.16: return False
	lying.append(q); (fun["loose"] if list_ is None else list_).append([kind] + spot(q, WALK + lift(q), float(DICE.uniform(-math.pi, math.pi)) if yaw is None else yaw)) if list_ is None else list_.append(spot(q, WALK + lift(q), float(DICE.uniform(-math.pi, math.pi)))); return True
def by(piece, kind, n=1, r=(0.9, 2.6), before=False, only=None):
	"""So many of them, each beside another one of these pieces."""
	at_ = [np.array(q) for q in where.get(piece, [])]; got = 0
	if only is not None: at_ = [q for q in at_ if only(q)]
	for i in DICE.permutation(len(at_)):
		if got >= n: break
		s = size(piece); R0 = max(s[3] - s[0], s[5] - s[2]) * 0.5
		for _ in range(24):
			a = float(DICE.uniform(0, 2 * math.pi)); q = at_[i] + V(math.sin(a), math.cos(a)) * (R0 * 0.5 + float(DICE.uniform(*r)))
			if lie(kind, q): got += 1; break
	return got
def round_(kind, middle, r, n=1):
	got = 0
	for _ in range(n * 60):
		if got >= n: break
		if lie(kind, np.asarray(middle, float) + unit(DICE.normal(size=2)) * r * math.sqrt(DICE.random())): got += 1
	return got
def loose():
	n = 0
	for piece, kind, c in (("den_goal", "ball", 4), ("stall_bread", "bread", 2), ("stall_cheese", "cheese", 2), ("cheese_big", "cheese", 2), ("cone_row", "cone", 1), ("cones", "cone", 5), ("skip", "boot", 2), ("skip", "clock", 1), ("bulky", "teapot", 2), ("bulky", "boot", 1), ("bulky", "bear", 1), ("wheelie_pair", "lid", 2), ("wheelies", "lid", 2), ("wheelie_pair", "tin", 3), ("wheelies", "tin", 3), ("wheelies", "bananas", 2), ("wheelie_pair", "fish", 1), ("cartons", "box", 5), ("bags_a", "bag", 2), ("bags_b", "bag", 2), ("tyres", "tyre", 3), ("cargo", "crate", 2), ("nets", "bucket", 2), ("gnomes", "gnome", 3), ("busker", "trumpet", 1), ("den_dig", "bone", 2), ("den_organ", "trumpet", 1), ("den_dryer", "pants", 2), ("den_grill", "sausage", 2), ("veg_a", "melon", 2), ("veg_b", "pumpkin", 2), ("yard_garden", "can", 2), ("skate_ramp", "boombox", 1), ("tale_books", "globe", 1), ("tale_dragon", "egg", 1), ("bales", "cheese", 1), ("play_swings", "ball", 1), ("picnic_a", "ball", 2), ("picnic_b", "beach", 2), ("cart_donuts", "donut", 1)):
		n += by(piece, kind, c)
	for kind, q, r, c in (("donut", RING, 9.0, 3), ("fish", V(-150, -200), 34.0, 3), ("bucket", V(-150, -205), 30.0, 1), ("ball", V(168, 90), 13.0, 1), ("ball", V(-215, 140), 20.0, 1), ("beach", V(240, 10), 40.0, 3), ("beach", V(236, -60), 30.0, 1), ("cheese", V(146, 168), 12.0, 1), ("pumpkin", V(190, -176), 22.0, 2), ("gnome", V(150, -207), 18.0, 2), ("crate", V(-190, -190), 30.0, 2), ("boombox", V(-150, 178), 16.0, 1), ("box", V(120, 60), 40.0, 2), ("bear", V(110, -20), 11.0, 1), ("bucket", V(110, -18), 6.0, 1), ("egg", V(60, -60), 25.0, 1), ("melon", heart + V(17, 0), 10.0, 1), ("bread", heart + V(-18, -9), 8.0, 1), ("ball", heart + V(6, 24), 9.0, 1), ("globe", V(-60, -190), 40.0, 1)):
		n += round_(kind, q, r, c)
	return n


# ---- the rubber ducks that have walked off -------------------------------------------------------------------------------------------------------------
DUCKS = [(-3.4, 21.6), (47.0, 27.6), (52.6, -30.0), (10.0, -42.0), (-30.0, -20.0), (78.0, -30.0), (100.0, -12.0), (-14.0, -84.0), (30.0, -96.0), (64.0, -70.0), (-60.0, -34.0), (36.0, -52.0)]
def ducks():
	for q in DUCKS:
		for r in np.arange(0.0, 8.0, 0.8):
			if any(lie("duck", np.array(q) + V(math.sin(a), math.cos(a)) * r, list_=fun["ducks"]) for a in np.arange(0, 6.2, 0.9)): break


# ---- the game of chess: how it stood at Easter. White to move ---------------------------------------------------------------------------------------------
GAME = {"w": {"king": "g1", "queen": "e2", "rook": "d1 f1", "bishop": "b3", "knight": "f3", "pawn": "a2 b2 c3 f2 g2 h3"}, "b": {"king": "g8", "queen": "c7", "rook": "a8 e8", "bishop": "b7", "knight": "f6", "pawn": "a6 b5 e5 f7 g7 h6"}}
def chess():
	x, y, z, yaw, k = sets["chess_ground"][:5]; o = local((x, z)); a, n = along(yaw), out(yaw)
	for c, men in GAME.items():
		for what, squares in men.items():
			for s in squares.split(): q = o + a * ("abcdefgh".index(s[0]) - 3.5) + n * (4.5 - int(s[1])); fun["men"].append(["%s_%s" % (what, c)] + spot(q, y + 0.023, yaw + (math.pi if c == "w" else 0) + float(DICE.uniform(-0.12, 0.12))))
	for i, what in enumerate(("pawn_b", "knight_b", "pawn_w", "bishop_w")): q = o + a * (5.6 + 0.15 * (i % 2)) + n * (-1.5 + 0.9 * i); fun["men"].append([what] + spot(q, WALK + lift(q), yaw + float(DICE.uniform(-3, 3)))) if free(q, 0, 0.5, 0.5) else None


# ---- the toys themselves ---------------------------------------------------------------------------------------------------------------------------------
def toys():
	said = []; q = near("toy_piano", heart + V(1.0, -23.0), facing(N_), 1.0, 5.0); fun["piano"] = spot(q, WALK + lift(q), facing(N_)) if q is not None else None; said.append("piano %s" % (q,))
	if "toy_round_foot" in sets: x, y, z, yaw, k = sets["toy_round_foot"][:5]; fun["round"] = [x, y, z, yaw]; said.append("roundabout %.1f %.1f" % (x - CX, z - CZ))
	top, foot = V(-52.0, -67.0), V(-31.0, -51.5); best = None		# somewhere along the brow, where it begins to fall, and where nothing stands in the way down
	for turned in np.radians((0, 8, -8, 16, -16, 25, -25, 35, -35, 50, -50)):
		d = toward(top, foot) + turned; a, n = along(d), out(d)
		for r in np.arange(1.6, 7.0, 0.6):
			for s in (0.0, 1.0, -1.0, 2.0, -2.0, 3.5, -3.5):
				q = top + n * r + a * s; c, w, e = box_at("roll_rack", q, d)
				if not free(c, d, w, e, 0.05) or abs(lift(q + a * 0.4) - lift(q - a * 0.4)) > 0.25: continue
				far = next((i for i in range(2, 30) if not free(q + n * (i + 0.5), d, 2.0, 1.0, 0.0, STANDS) or pond_(q + n * i) < 1.0), 30); drop = lift(q) - lift(q + n * far); score = min(far, 24) * 0.25 + drop - 1.5 * abs(turned)
				if best is None or score > best[0]: best = (score, q, d, far, drop)
	if best is not None:
		score, best, d, far, drop = best; a, n = along(d), out(d); said.append("cheese rolls %d m, %.1f m down" % (far, drop)); y = min(lift(best + n * v + a * u) for u in (-0.5, 0.5) for v in (-0.9, 1.1)); put("roll_rack", best, d, 1.0, WALK + y); c, w, e = box_at("roll_rack", best, d); take(c, d, w, e); L = [best + n * (2.2 + 1.5 * i) for i in range(int((far - 2) / 1.5))]; fun["hill"] = {"rack": spot(best, WALK + y, d), "line": [[round(float(p[0] + CX), 2), round(float(WALK + lift(p)), 2), round(float(p[1] + CZ), 2)] for p in L]}
	said.append("rack %s" % (best,))
	if "rocket_box" in sets: x, y, z, yaw, k = sets.pop("rocket_box")[:5]; fun["rocket"] = [x, y, z, yaw]		# it moves: NibbleToys has it
	for k in ("den_beds",): fun["beds"] = [spot(local((sets[k][i], sets[k][i + 2])), sets[k][i + 1], sets[k][i + 3]) for i in range(0, len(sets.get(k, [])), 5)]
	fun["goals"] = [spot(local((sets["den_goal"][i], sets["den_goal"][i + 2])), sets["den_goal"][i + 1], sets["den_goal"][i + 3]) for i in range(0, len(sets.get("den_goal", [])), 5)]
	return "; ".join(said)


# ---- the boards where the small jobs begin -----------------------------------------------------------------------------------------------------------------
def board(name, q, yaw, r=6.0, w=2.9, d=0.5):
	"""Its posts and the strip before it stay free: one has to get to the button."""
	q = np.asarray(q, float); a, n = along(yaw), out(yaw)
	for e, view in [(e, 4.0) for e in np.arange(0.0, r + 0.1, 0.5)] + [(e, 1.0) for e in np.arange(0.0, r + 0.1, 0.5)]:		# best of all where nothing stands between it and whoever reads it from a few steps back
		for t in ([0.0] if e == 0 else np.arange(0, 2 * math.pi, 0.4)):
			p = q + V(math.sin(t), math.cos(t)) * e
			if free(p, yaw, w, d, 0.06) and free(p + n * (0.5 + view * 0.5), yaw, 1.6 if view < 2 else 2.6, view, 0.0, STANDS) and c_(p) > 1.5 and bed_(p) < 0.3 and max(abs(lift(p + a * s) - lift(p)) for s in (-1.3, 1.3)) < 0.35 and k_(p) > 0.8:
				take(p, yaw, w, d); take(p + n * 1.0, yaw, 1.6, 1.0); high = max(max(lift(p + a * s + n * 0.5) for s in (-1.2, 0, 1.2)) - 0.10, min(lift(p + a * s) for s in (-1.2, 0, 1.2)))
				fun["boards"][name] = spot(p, WALK + high, yaw) + [round(max(0.4, high - min(lift(p + a * s + n * m) for s in np.arange(-1.6, 1.61, 0.2) for m in (-0.2, 0.0, 0.2)) + 0.25), 2)]; return p		# and how deep its posts go, for a slope
	places.failed.append(name); return None
def bells_from():
	"""Where most doors are within half a minute's run, near the first route."""
	P = np.array([f.at(f.door[0], 1.4) for f in FRONTS if f.door and f.ground != "open"]); best = None
	for i, p in enumerate(P):
		d = np.hypot(*(P - p).T); best = (best or []) + [(float((d < 40).sum()) - 0.22 * float(np.hypot(*(p - heart))), i, p, int((d < 40).sum()))]
	return [b[2:] for b in sorted(best, key=lambda b: -b[0])]
def boards():
	said = []
	for p, n in bells_from()[:60]:		# across the pavement or along it, wherever there is room to stand before it
		f = min((f for f in FRONTS if f.door), key=lambda f: float(np.hypot(*(f.at(f.door[0], 1.4) - p)))); q = None
		for yaw in (f.yaw, f.yaw + math.pi / 2, f.yaw - math.pi / 2):
			q = board("job_bells", p, yaw, 7.0) if q is None else q
		if q is not None: said.append("bells at %s with %d doors" % (np.round(q), n)); break
	places.failed[:] = [x for x in places.failed if x != "job_bells"]
	al = sorted((float(np.hypot(*(np.array(q) - heart))), q) for k, v in where.items() if k.startswith("tale_") for q in v); board("job_tales", heart + V(26.5, 24.0), facing(V(-1, -0.6)), 9.0); said.append("next tales %s" % [round(a[0]) for a in al[:6]])
	W = stage._hill["pond"]; x0, y0, g = stage._hill["frame"]; wet = np.argwhere(W < -0.4); near_ = min((V(x0 + j * g, y0 + i * g) for i, j in wet[::7]), key=lambda q: float(np.hypot(*(q - V(30.0, -30.0))))); u = unit(V(30.0, -30.0) - near_); board("job_ducks", near_ + u * 4.6, facing(u), 9.0); swim = max(contours(-W, 3.0, x0=x0, y0=y0, h=g), key=len); fun["swim"] = [[round(float(q[0] + CX), 2), round(float(q[1] + CZ), 2)] for q in even(simple(swim, 0.08), 1.0, True)]; said.append("ducks by %s" % np.round(near_)); fun["pond"] = spot(near_ - u * 4.0, park["water"], 0)
	if "hill" in fun: x, y, z, yaw = fun["hill"]["rack"]; q = local((x, z)); board("job_cheese", q - out(yaw) * 0.4 + along(yaw) * 3.0, yaw + math.pi, 7.0)
	return "; ".join(said)


# ---- birds on the ground, and what steams ------------------------------------------------------------------------------------------------------------------
def birds():
	for i in range(0, len(sets.get("pigeons_a", [])), 5): x, y, z, yaw, k = sets["pigeons_a"][i:i + 5]; fun["flocks"].append([x, y, z, 1.6])
	sets.pop("pigeons_a", None)
	for q, r in ((heart + V(-10.0, 24.6), 2.0), (heart + V(20.0, -21.0), 2.0), (V(-84.0, 30.0), 1.6), (V(150.0, 168.0), 1.8), (V(-216.0, 138.0), 1.8), (V(24.0, 184.0), 2.0), (V(-26.0, -240.0), 1.8), (RING + V(13.0, 0.0), 1.4), (V(132.0, 190.0), 1.8), (V(-150.0, -200.0), 1.8)):
		for _ in range(40):
			p = q + unit(DICE.normal(size=2)) * 7.0 * math.sqrt(DICE.random())
			if free(p, 0.0, r * 1.2, r * 1.2, 0.0, STANDS) and k_(p) > 1.0 and c_(p) > 2.0: fun["flocks"].append(spot(p, WALK + lift(p), 0)[:3] + [r]); break
def steam():
	for piece, h in (("stall_soup", 1.5), ("stall_noodles", 1.5), ("cart_dogs", 1.35), ("cart_pretzel", 1.35), ("cart_coffee", 1.35), ("den_grill", 1.0), ("tale_tea", 0.9), ("tale_dragon", 0.5), ("golden_plop", 2.6)):
		for q in where.get(piece, [])[:6]: fun["steam"].append(spot(q, WALK + lift(q) + h, 0)[:3] + [0.55])
	got = 0
	for piece in ("line_duct_2", "line_duct_3", "lean_cooler", "yard_cooler", "wheelies"):
		for q in where.get(piece, []):
			if got >= 16: break
			if all(math.hypot(q[0] + CX - s[0], q[1] + CZ - s[2]) > 26 for s in fun["steam"]): fun["steam"].append(spot(q, WALK + lift(q) + 0.9, 0)[:3] + [0.9]); got += 1


def all_():
	places.failed.clear(); chess(); a = toys(); b = boards(); birds(); ducks(); n = loose(); ask(); steam()
	# the wheel of the ship, and what goes down by itself: its chute and the big tongue on the playground. The numbers are those of pieces_ship.py and of play_lick
	slip = lambda x, y, z, yaw, k, wide, way: [round(wide * k, 2)] + [[round(float(v), 3) for v in (x + (along(yaw) * a + out(yaw) * c)[0] * k, y + b * k, z + (along(yaw) * a + out(yaw) * c)[1] * k)] for a, b, c in way]; fun["slips"] = []; fun["lids"] = []
	if places.SHIP: q, a = places.SHIP[0]; fun["helm"] = spot(q - along(a) * 3.30, WALK + 2.485, a - math.pi / 2); fun["slips"].append(slip(q[0] + CX, WALK, q[1] + CZ, a, 1.0, 0.80, ((-5.18, 2.255, 0), (-8.55, 0.18, 0), (-9.10, 0.17, 0))))
	U = [i / 6 for i in range(7)]
	for i in range(0, len(sets.get("play_lick", [])), 5): x, y, z, yaw, k = sets["play_lick"][i:i + 5]; fun["slips"].append(slip(x, y, z, yaw, k, 1.2, [(0, 2.06 - 1.85 * (3 * u ** 2 - 2 * u ** 3) * 0.97, 0.9 + 4.1 * u) for u in U])); o = out(yaw); fun["lids"].append([round(float(v), 3) for v in (x + o[0] * 0.075 * k, y + 4.27 * k, z + o[1] * 0.075 * k, yaw, math.radians(11.7), 1.1 * k, 0.22 * k, 1.65 * k)])		# and the roof of its mouth
	fun["plates"] = [[n, *spot(q, WALK, yaw), side] for n, q, yaw, side in stage.PLATES]
	json.dump({"v": 1, **fun}, open(os.path.join(ROOT, "data/city_dress/fun.json"), "w"), separators=(",", ":"))
	kinds = {}; [kinds.__setitem__(k[0], kinds.get(k[0], 0) + 1) for k in fun["loose"]]
	return "%d doors, %d spots of %d kinds, %d loose %s, %d men, %d ducks, %d flocks, %d steam; %s; %s; boards %s; no room for: %s" % (len(fun["doors"]), sum(map(len, fun["spots"].values())), len(fun["spots"]), n, kinds, len(fun["men"]), len(fun["ducks"]), len(fun["flocks"]), len(fun["steam"]), a, b, list(fun["boards"]), "; ".join(places.failed) or "-")
