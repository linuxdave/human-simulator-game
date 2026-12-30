"""What people have put before their houses, into the lanes, the alleys and the yards, on the walls and on the roofs of New Nibbling. Every act looks at what is there (stage.py) and puts nothing where somebody walks or a door opens."""
from stage import *
import stage

# ---- the shops ---------------------------------------------------------------------------------------------------------------------------------
SHOW = {"books": "show_books", "school": "show_books", "comics": "papers_b", "flowers": "show_flowers", "plants": "show_plants", "market": "show_fruit", "juice": "show_fruit", "antique": "show_antique", "museum": "show_antique", "clocks": "show_clocks", "sofa": "show_sofa", "costume": "show_hats", "tailor": "show_hats", "hats": "show_hats", "shoes": "show_shoes",
	"music": "show_music", "records": "show_records", "tools": "show_tools", "bikes": "show_bikes", "skate": "show_skate", "toys": "show_toys", "kites": "show_toys", "games": "arcade", "fish": "show_fish", "bait": "show_fish", "sails": "show_sails", "boats": "show_sails", "ropes": "crates_b", "depot": "crates_a", "barber": "show_barber", "sweets": "show_sweets", "choc": "show_sweets",
	"ice": "show_ice", "magic": "show_magic", "cinema": "show_cinema", "theatre": "show_cinema", "camera": "show_camera", "glasses": "show_camera", "robots": "show_tools", "mail": "cartons", "honey": "trough_herbs", "wool": "trough", "lamps": "tub_flowers", "gallery": "bench_stone"}
SMALLER = {"show_flowers": ["trough", "tub_flowers"], "show_plants": ["trough_herbs", "tub_bush"], "show_antique": ["show_hats", "tub_bush"], "show_sofa": ["tub_bush"], "show_music": ["show_ice", "tub_flowers"], "show_bikes": ["post_a"], "show_barber": ["barber_pole"], "arcade": ["locker"], "show_camera": ["show_magic"], "show_fruit": ["crates_b"], "show_fish": ["crates_b"], "show_sails": ["crates_b"], "show_toys": ["show_magic"], "show_skate": ["cans_row", "tyres"], "show_shoes": ["show_hats"], "show_tools": ["crates_b"], "show_books": ["show_magic"], "show_records": ["show_magic"], "show_clocks": ["show_magic"]}
FOOD = {"cafe", "bakery", "tea", "pizza", "noodles", "burgers", "donuts", "tacos", "soup", "sushi", "juice", "ice", "choc", "honey", "hotel", "cheese"}
SAYS = {"soup": "soup", "noodles": "soup", "sushi": "fish", "fish": "fish", "bait": "fish", "cafe": "cocoa", "tea": "cocoa", "choc": "cocoa", "hotel": "cocoa", "bakery": "pie", "pizza": "slices", "cheese": "pie", "ice": "scoops", "sweets": "scoops", "burgers": "dogs", "tacos": "dogs", "pets": "paws", "records": "note", "music": "note", "games": "loud", "comics": "loud", "cinema": "note", "theatre": "note",
	"books": "books", "school": "books", "museum": "old", "antique": "old", "depot": "old", "shoes": "socks", "laundry": "socks", "wool": "socks", "tailor": "socks", "tools": "mend", "clocks": "mend", "bikes": "mend", "skate": "mend", "sofa": "chairs", "lamps": "chairs", "flowers": "tulip", "plants": "tulip", "robots": "robot", "toys": "robot", "camera": "robot", "kites": "air", "sails": "air", "boats": "air", "hats": "heads", "costume": "heads", "barber": "heads", "glasses": "heads", "rocket": "moon", "magic": "moon"}
OTHERS = {"you": 2, "nice": 3, "moon": 2, "mind": 3, "sticky": 3, "air": 2, "chairs": 1, "paws": 2, "old": 1}
SHINES = {"pizza": "pizza", "noodles": "noodles", "sushi": "noodles", "soup": "soup", "donuts": "donuts", "games": "arcade", "hotel": "hotel", "records": "jazz", "music": "jazz", "theatre": "jazz", "burgers": "open", "tacos": "open", "cinema": "open", "laundry": "open", "bakery": "open", "robots": "arcade", "barber": "open", "choc": "donuts"}
FINE = {"hotel", "bank", "jewels", "museum", "theatre", "tea", "pharmacy", "gallery", "glasses", "travel", "lamps", "costume"}
GREEN = {"garden": 0.75, "market": 0.60, "university": 0.45, "arts": 0.45, "downtown": 0.35, "midtown": 0.25, "skyglass": 0.25, "harbour": 0.10}


def at_wall(f, kind, x, k=1.0, gap=0.07, turn=0.0):
	"""Something with its back to the wall, in front of a shop."""
	s = size(kind)
	if x + s[0] * k < -f.w / 2 - 0.02 or x + s[3] * k > f.w / 2 + 0.02: return False
	return fit(kind, f.at(x, gap - s[2] * k), f.yaw + turn, k)
def low(f, kind):
	"""The small awnings of an arcade hang at head height: whoever climbed on to something under them would be stuck between the two."""
	return f.ground == "arcade" and bool(f.h["awning"]) and 0.5 < size(kind)[4] < 2.2
def along_wall(f, kind, around=0.0, k=1.0, gap=0.07):
	"""The same, as near to `around` as there is room."""
	for d in np.arange(0.0, f.w, 0.25):
		for s in ((1, -1) if d else (1,)):
			if at_wall(f, kind, around + s * d, k, gap): return True
	return False


def shops():
	cafes = {q: Deck({"cafe_a": 3, "cafe_e": 2, "cafe_d": 2}, 11 + i) for i, q in enumerate(EVERYWHERE)}; wide = Deck({"cafe_b": 2, "cafe_c": 2, "cafe_umbrella": 3, "cafe_barrel": 1}, 5); tub = Deck({"tub_bush": 3, "tub_flowers": 3, "tub_palm": 2}, 8); chat = Deck(OTHERS, 13); n = {"shows": 0, "tables": 0, "boards": 0, "neon": 0}
	for f in FRONTS:
		room, till = f.room(); slot = max(f.slots, key=lambda s: s[1])[0] if f.slots else 0.0; first = f.i == 0; busy = f.trade in FOOD
		if f.w < 2.4: continue
		# what it sells, under its window
		what = SHOW.get(f.trade)
		if what and (first or dice.random() < 0.35):
			for kind in [what] + SMALLER.get(what, []):
				if low(f, kind):		# out at the kerb instead, and turned to the shop
					s = size(kind); z = room - 0.45 + s[2]
					if till == "kerb" and room > 3.4 and any(fit(kind, f.at(x, z), f.yaw + math.pi) for x in (slot, 0.0, -1.2, 1.2, -2.4, 2.4) if abs(x) + (s[3] - s[0]) * 0.5 < f.w * 0.5): n["shows"] += 1; break
				elif along_wall(f, kind, slot): n["shows"] += 1; break
		if f.trade == "barber" and first and f.door: at_wall(f, "barber_pole", f.door[0] - f.door[1] * 0.5 - 0.35)
		# a pair of tubs beside the door of whoever wants to look distinguished
		if f.door and (f.trade in FINE or dice.random() < GREEN[f.quarter] * 0.45):
			kind = tub.draw(); [at_wall(f, kind, f.door[0] + s * (f.door[1] * 0.5 + 0.55), 0.9 if kind != "tub_flowers" else 0.8) for s in (-1, 1)]
		# tables
		if busy:
			many = 3 if f.trade in ("cafe", "bakery", "tea", "pizza", "ice", "donuts") else 2
			for x in np.arange(-f.w / 2 + 0.7, f.w / 2, 0.5):
				if many and at_wall(f, cafes[f.quarter].draw(), x, gap=0.12, turn=float(dice.uniform(-0.12, 0.12))): many -= 1; n["tables"] += 1
			if room > 4.7:		# and more of them at the kerb, or out on the square
				far = min(room, 11.0) - (0.35 if till == "kerb" else 0.8); r = 3.7
				while r < far and n["tables"] < 900:
					for x in np.arange(-f.w / 2 + 0.9, f.w / 2 - 0.4, 0.5):
						kind = wide.draw()
						if r + size(kind)[5] < far + 0.05 and fit(kind, f.at(x, r), f.yaw + float(dice.uniform(-0.4, 0.4)), grow=0.12): n["tables"] += 1; light(f.at(x, r), 0.16) if kind == "cafe_umbrella" else None
					r += 0.5 if till == "kerb" else 1.2
		# a board on the pavement, to be read by whoever comes along it
		if first and (f.trade in SAYS or dice.random() < 0.40):
			x0 = f.door[0] + f.door[1] * 0.5 + 0.55 if f.door else 0.0; side = 1 if dice.random() < 0.5 else -1; text = SAYS.get(f.trade) if dice.random() < 0.72 else None
			for _ in range(4):		# nobody writes what is on the board next door
				if text and apart("aboard_" + text, f.at(0), 42): break
				text = chat.draw()
			for x in (x0, -x0, f.w / 2 - 0.5, -f.w / 2 + 0.5):
				if abs(x) < f.w / 2 and fit("aboard_" + text, f.at(x, 0.95), f.yaw + side * float(dice.uniform(1.0, 1.4))): n["boards"] += 1; break
		# its sign in glass tubes, on the side where no board hangs
		if f.trade in SHINES and first and f.w > 3.2: side = -1 if f.h["fronts"][f.i]["door"] and f.h["fronts"][f.i]["door"][0] <= 0 else 1; q = f.at(side * (f.w / 2 - 0.30), 0.02); put("neon_" + SHINES[f.trade], q, yaw_of(f.n), 1.0 if f.w < 6 else 1.2, WALK + 5.30); light(f.at(side * (f.w / 2 - 0.30), 0.9), 0.22); n["neon"] += 1
		# flowers that hang on the pillars
		if f.ground in ("timber", "deco", "modern") and dice.random() < GREEN[f.quarter] and room > 3.0:
			for s in (-1, 1): put("basket_hang", f.at(s * (f.w / 2 - 0.20), 0.18 if f.ground == "timber" else 0.10), f.yaw, 1.0, WALK + 3.42)
	return n
EVERYWHERE = ["downtown", "skyglass", "midtown", "university", "arts", "market", "garden", "harbour"]


LEFT = {		# what else leans against a wall, quarter by quarter
	"downtown": {"tub_bush": 3, "bench_long": 3, "bags_a": 2, "bags_c": 1, "cartons": 2, "trough": 3, "wheelie_pair": 1, "crates_b": 1, "papers_a": 2, "locker": 1, "pizza_tower": 2},
	"skyglass": {"tub_palm": 3, "bench_stone": 3, "locker": 2, "trough": 2, "cartons": 1, "drink": 2, "bags_d": 1, "papers_c": 2, "tub_bush": 2},
	"midtown": {"bags_a": 3, "bags_b": 3, "bags_c": 2, "wheelie_pair": 3, "cartons": 3, "crates_b": 2, "pizza_tower": 3, "tyres": 1, "trough": 1, "bench_long": 2, "pallets": 1, "locker": 1, "recycle": 1, "papers_b": 1},
	"university": {"bench_long": 3, "trough_herbs": 2, "tub_bush": 2, "show_books": 2, "cartons": 1, "bags_d": 1, "kit/rack_0": 2, "drink": 1, "bench_stone": 2},
	"arts": {"trough": 2, "bench_sofa": 1, "bags_b": 2, "cartons": 2, "crates_a": 2, "tub_flowers": 3, "show_antique": 1, "wheelie_pair": 2, "bench_long": 1, "pallets": 1, "show_music": 1, "pizza_tower": 1, "show_plants": 1},
	"market": {"crates_a": 4, "crates_b": 4, "trough_herbs": 2, "tub_flowers": 2, "bags_c": 2, "barrels": 1, "cartons": 3, "pallets": 1, "show_fruit": 1, "wheelie_pair": 1, "bench_long": 1},
	"garden": {"tub_flowers": 4, "trough": 4, "trough_herbs": 3, "bench_long": 3, "tub_bush": 3, "wheelie_pair": 1, "bags_d": 1, "yard_garden": 1, "show_plants": 1},
	"harbour": {"crates_a": 3, "crates_b": 3, "pallets": 3, "tyres": 2, "quay_pots": 3, "bags_b": 2, "wheelie_pair": 2, "yard_kegs": 2, "show_sails": 1, "cartons": 1},
}
def beside():
	"""Between the shops' own things: whatever a street of its kind leaves about."""
	deck = {q: Deck(c, 31 + i) for i, (q, c) in enumerate(LEFT.items())}; n = 0; keen = {"downtown": 0.62, "skyglass": 0.55, "midtown": 0.85, "university": 0.62, "arts": 0.80, "market": 0.85, "garden": 0.72, "harbour": 0.85}
	for f in FRONTS:
		if f.w < 2.4: continue
		for x in np.arange(-f.w / 2 + 0.6, f.w / 2 - 0.2, 0.75):
			if dice.random() > keen[f.quarter] * 0.55: continue
			for _ in range(3):
				kind = deck[f.quarter].draw()
				if kind in ("locker", "drink", "kit/rack_0", "recycle", "bench_sofa", "tyres", "barrels") and not apart(kind, f.at(x), 45): continue
				if kind.startswith("bags") and not apart(kind, f.at(x), 14): continue
				if at_wall(f, kind, float(x), turn=float(dice.uniform(-0.05, 0.05)) if kind.startswith(("crates", "bags")) else 0.0): n += 1; break
	return n


# ---- signs of the streets ----------------------------------------------------------------------------------------------------------------------
def street_at(q, but=None):
	"""Whose street a place belongs to."""
	best = (1e9, None)
	for n, L in LINES.items():
		if n == but: continue
		d = float(np.hypot(*(L - q).T).min()) - WIDE[n] * 0.5; best = min(best, (d, n))
	return best[1]
def borders(cars):
	"""Where a street runs from one quarter into the next: a post at the kerb, on the right of whoever comes, and a plate over the pavement that says what begins here."""
	found = []
	for name in cars:
		L, c = LINES[name], CLOSED[name]; long = lengths(L, c)[-1]
		for way in (1, -1):
			for s in np.arange(10.0, long - 10.0, 2.0):
				q, t = at(L, s, c); t = t * way; new = quarter(q + t * 3.0)
				if new == quarter(q - t * 3.0): continue
				for more in np.arange(3.0, 30.0, 1.0):
					u = s + way * more
					if not c and not 6.0 < u < long - 6.0: break
					q, t = at(L, u, c); t = t * way; o = out_of(t); e = q + o * (WIDE[name] * 0.5 + 0.5); yaw = facing(-t); side = 1.0 if along(yaw) @ o > 0 else -1.0
					if quarter(e) == new and 0.25 < k_(e) < 0.9 and free(e, yaw, 0.4, 0.4, 0.1) and free(e + o * 0.86, yaw, 1.5, 0.5, 0.0, STANDS) and free(e - t * 4.8 + o * 0.6, yaw, 2.0, 8.0, 0.0, STANDS) and not house_at(e + o * 1.9): found.append((WIDE[name] - more * 0.1, new, e, yaw, side)); break
	found.sort(key=lambda f: -f[0]); kept = []
	for w, new, e, yaw, side in found:
		if sum(k[0] == new for k in kept) >= 4 or any(np.hypot(*(e - k[1])) < (62.0 if k[0] == new else 14.0) for k in kept): continue
		kept.append((new, e, yaw, side)); take(e, yaw, 0.3, 0.3); take(e + along(yaw) * side * 0.86, yaw, 1.7, 1.5); take(e + out(yaw) * 5.6 + along(yaw) * side * 0.6, yaw, 2.2, 10.0, SEEN)
	stage.PLATES[:] = kept; return len(kept)
def signs():
	n = {"plates": 0, "posts": 0, "arms": 0}
	for f in FRONTS:		# plates on the houses at the corners
		h = f.h; many = len(h["fronts"])
		if many < 2 or f.w < 2.6: continue
		name = street_at(f.at(0, 3.0)); ends = [1] if f.i == 0 else [-1] if f.i == many - 1 else []
		for s in ends: put("plate_" + slug(name), f.at(s * (f.w / 2 - 0.72), 0.03), f.yaw, 1.15, WALK + 4.86); n["plates"] += 1
	for g, L in FEET.items():		# and where a lane begins, on whatever house is next to its mouth
		for a, b in ((L[0], L[6]), (L[-1], L[-7])):
			t = unit(b - a); best = None
			for f in FRONTS:
				e = f.at(0) - a
				if f.n @ t < -0.35 and abs(e @ t) < 7 and np.hypot(*e) < 14:
					s = 1 if f.at(1) @ out_of(t) * (1 if (a - f.o) @ out_of(t) > 0 else -1) > f.o @ out_of(t) * (1 if (a - f.o) @ out_of(t) > 0 else -1) else -1; d = np.hypot(*(f.at(s * f.w / 2) - a)); best = min(best or (9e9,), (d, id(f), f, s))
			if best and best[0] < 12: f, s = best[2], best[3]; put("plate_" + slug(g), f.at(s * (f.w / 2 - 0.72), 0.03), f.yaw, 1.15, WALK + 4.86 + (0.32 if len(f.h["fronts"]) > 1 else 0)); n["plates"] += 1
	cars = [r[0] for r in ROADS if r[1] == "car"]; done = []
	for i, a in enumerate(cars):
		for b in cars[i + 1:]:
			D = np.hypot(LINES[a][:, None, 0] - LINES[b][None, :, 0], LINES[a][:, None, 1] - LINES[b][None, :, 1])
			while D.min() < 1.6:
				u, v = np.unravel_index(D.argmin(), D.shape); c = LINES[a][u]; D[max(u - 25, 0):u + 26, :] = 99
				if any(np.hypot(*(c - e)) < 9 for e in done): continue
				done.append(c); A, V = LINES[a], LINES[b]; ways = lambda L, i: [unit(L[min(i + 6, len(L) - 1)] - L[i])] * int(i + 6 < len(L)) + [unit(L[max(i - 6, 0)] - L[i])] * int(i > 6); corner = []
				for p in ways(A, u):
					for q in ways(V, v):
						if abs(p @ q) > 0.9: continue
						d = unit(p + q)
						for r in np.arange(5.0, 17.0, 0.25):
							e = c + d * r
							if k_(e) > 0.55 and free(e, 0, 0.3, 0.3): corner.append((e, p, q)); break
				for e, p, q in corner[:1] + corner[2:3] if len(corner) > 2 else corner[:2]:
					put("sign_post", e); take(e, 0, 0.35, 0.35); put("blade_" + slug(a), e, yaw_of(p), 1.0, WALK + 3.22); put("blade_" + slug(b), e, yaw_of(q), 1.0, WALK + 2.93); n["posts"] += 1
	n["borders"] = borders(cars)
	goals = {"park": (25, -58), "harbour": (-236, 4), "market": (176, 96), "fountain": tuple(heart), "beach": (-10, 196), "hall": tuple(hall)}
	for spot in [(184, 160), (146, 82), (66, 34), (0, 52), (-96, -4), (-150, 26), (-66, -114), (60, -120), (146, -60), (28, -4), (-80, 132), (-14, 166), (120, 176), (-172, 10), (40, 64)]:
		for r in np.arange(0, 9, 0.5):
			c = [np.array(spot, float) + np.array([math.cos(a), math.sin(a)]) * r for a in np.arange(0, 6.28, 0.7)]; c = [e for e in c if k_(e) > 0.5 and b_(e) < -0.6 and free(e, 0, 0.7, 0.7)]
			if c: break
		if not c: continue
		e = c[0]; put("sign_post", e, 0.0, 1.06); take(e, 0, 0.4, 0.4); G_ = sorted(((float(np.hypot(*(np.array(g) - e))), k) for k, g in goals.items() if np.hypot(*(np.array(g) - e)) > 18))[:4]
		for j, (d, k) in enumerate(G_): put("arm_" + k, e, yaw_of(unit(np.array(goals[k]) - e)), 1.0, WALK + 3.20 - 0.25 * j); n["arms"] += 1
		if dice.random() < 0.5: put("arm_somewhere", e, float(dice.uniform(0, 6.28)), 1.0, WALK + 3.20 - 0.25 * len(G_)); n["arms"] += 1
	return n


# ---- along the kerb ----------------------------------------------------------------------------------------------------------------------------
SCENES = {		# what stands there together: x along the street, z from the kerb towards the houses. The first number: how deep it is
	"bin": [["town/paris_trashcan_01a_1", 0, 0.34], ["litter_a", 0.2, 0.75, 20]],
	"bin_pizza": [["town/paris_trashcan_01a_1", 0, 0.34], ["pizza_tower", 0.85, 0.22, 0, 0.9], ["litter_c", -0.5, 0.6]],
	"bench": [["bench_long", 0, 0.32]], "bench_green": [["tub_flowers", -1.55, 0.46, 0, 0.85], ["bench_long", 0, 0.32], ["tub_flowers", 1.55, 0.46, 40, 0.85]], "bench_bin": [["bench_long", 0, 0.32], ["town/paris_trashcan_01a_1", 1.45, 0.34], ["litter_paper", -0.3, 0.8, 30]],
	"papers": [["papers_a", -0.80, 0.36], ["papers_c", 0.66, 0.36], ["post_a", 1.65, 0.36]], "post": [["post_a", 0, 0.36]], "hydrant": [["hydrant_a", 0, 0.34]],
	"cabinets": [["cabinet_b", -0.75, 0.30], ["cabinet_a", 0.55, 0.26], ["litter_b", 0.2, 0.9]], "cabinet": [["cabinet_c", 0, 0.28]], "cabinet_a": [["cabinet_a", 0, 0.25], ["pizza_tower", 0.95, 0.20, 0, 0.85]],
	"phone": [["phone", 0, 0.62]], "column": [["advert_column", 0, 0.76]], "drink": [["drink", 0, 0.42]], "bollards": [["bollards", 0, 0.2]], "troughs": [["trough", -0.95, 0.30], ["trough", 0.95, 0.30]], "herbs": [["trough_herbs", -0.9, 0.32], ["trough", 0.9, 0.30]],
	"map": [["town_map", 0, 0.22]], "clock": [["clock_post", 0, 0.30]], "locker": [["locker", 0, 0.34]], "crates": [["crates_a", 0, 0.32], ["litter_b", 1.2, 0.8]], "crates_b": [["crates_b", 0, 0.32]], "cones": [["cones", 0, 0.32]],
	"rack": [["kit/rack_1", 0, 0.92]], "rack_b": [["kit/rack_2", 0, 0.92]], "bus": [["bus_stop", 0, 0.95]], "bags": [["bags_b", 0, 0.32], ["litter_d", 1.7, 0.6]], "bags_box": [["bags_a", -0.9, 0.42], ["cartons", 1.3, 0.42]], "bulky": [["bulky", 0, 0.52]], "wheelies": [["wheelies", 0, 0.52]], "dig": [["paving", 0, 0.98], ["cones", 2.8, 0.4, 10], ["stand_hole", -2.2, 0.3]], "tree_seat": [["bench_ring", 0, 1.5]],
	"kegs": [["yard_kegs", 0, 0.34]], "pallets": [["pallets", 0, 0.52]], "pots": [["quay_pots", 0, 0.36]], "bollard": [["quay_bollard", 0, 0.3]],
}
KERB = {
	"downtown": {"bin": 4, "bin_pizza": 1, "bench": 2, "bench_bin": 2, "bench_green": 1, "papers": 3, "cabinet": 2, "cabinets": 2, "phone": 2, "column": 2, "hydrant": 3, "post": 1, "clock": 1, "map": 1, "rack": 2, "troughs": 2, "bus": 1, "bags": 2, "bags_box": 2, "bulky": 1, "drink": 1, "cones": 1, "dig": 1, "sign": 1},
	"skyglass": {"bin": 3, "bench": 3, "bench_green": 2, "locker": 2, "bollards": 2, "troughs": 3, "rack": 2, "rack_b": 1, "hydrant": 2, "map": 1, "drink": 2, "column": 1, "cabinet": 1, "bus": 1, "sign": 1, "papers": 1},
	"midtown": {"bin": 3, "bin_pizza": 5, "cabinets": 3, "cabinet_a": 3, "bags": 5, "bags_box": 5, "wheelies": 3, "bulky": 4, "hydrant": 3, "phone": 1, "papers": 2, "rack": 2, "cones": 2, "dig": 2, "bench": 1, "post": 1, "sign": 1, "crates_b": 1, "bus": 1, "column": 1},
	"university": {"rack": 4, "rack_b": 3, "bench": 3, "bench_green": 2, "bin": 3, "troughs": 2, "column": 2, "map": 1, "drink": 2, "hydrant": 1, "cabinet": 1, "papers": 1, "sign": 1, "bus": 1, "herbs": 1},
	"arts": {"bin": 2, "bin_pizza": 3, "cabinet_a": 2, "cabinets": 2, "bags": 4, "bags_box": 2, "bulky": 4, "column": 2, "rack": 2, "bench": 2, "herbs": 2, "crates_b": 2, "hydrant": 2, "phone": 1, "sign": 1, "papers": 1, "dig": 1, "wheelies": 1, "bus": 1},
	"market": {"crates": 4, "crates_b": 4, "bin": 3, "bags_box": 2, "bin_pizza": 2, "herbs": 2, "troughs": 1, "bench": 1, "rack": 1, "hydrant": 1, "cabinet": 1, "pallets": 2, "sign": 1, "kegs": 1, "map": 1},
	"garden": {"troughs": 4, "herbs": 3, "bench_green": 3, "bench": 2, "bin": 2, "post": 2, "hydrant": 2, "rack": 1, "cabinet": 1, "drink": 1, "sign": 1, "bags": 1, "papers": 1, "bus": 1},
	"harbour": {"pots": 3, "pallets": 3, "crates": 3, "kegs": 2, "bin": 2, "bags": 3, "bags_box": 1, "wheelies": 2, "cabinets": 2, "hydrant": 2, "bollards": 1, "cones": 2, "dig": 1, "rack": 1, "sign": 1, "bulky": 1, "bench": 1},
}
ROUND = Deck(["post_round_" + k for k in ("boots", "cheese", "duck", "nibble", "park", "quiet", "smile", "snail")], 4); STANDS_ = Deck(["stand_" + k for k in ("cheese", "crumbs", "duck", "goat", "hamster", "hole", "lick", "loo", "moon", "order", "paint", "parking", "pigeon", "ring", "trombone", "way", "air", "dont", "dragon", "echo", "head", "left", "nap", "poo", "queue", "snail", "squirrel", "toes")], 5)
FARTHER = {"locker": 90, "phone": 60, "column": 55, "map": 110, "clock": 140, "bus": 120, "dig": 100, "bulky": 60, "drink": 70, "wheelies": 50, "bags": 26, "bags_box": 32, "papers": 45, "post": 60, "hydrant": 38, "cabinets": 40, "cabinet": 34, "cabinet_a": 34, "rack": 30, "rack_b": 40, "bin": 17, "bin_pizza": 34, "bollards": 60}
SECOND, AT_MOST = 8.4, 2.5		# so far somebody runs in a second; and so many things as high as a hip may pass them in that time. More of them flicker in front of pale stone
class Passing:
	"""What stands along the kerbs and reaches to the hip, as somebody sees it who runs past."""
	def __init__(s): s.q = []; [s.add(k, q) for k, v in where.items() for q in v if 0.1 < k_(q) < 1.9]
	def weight(s, k):		# a slim post is half a thing
		if k.startswith(("nature/", "farm", "litter", "win_", "roof_", "wall_lamp", "basket", "kit/grate", "town/streetlight")): return 0.0, 0.0
		b = size(k); w = (b[3] - b[0] + b[5] - b[2]) / 2; return (0.0, 0.0) if b[4] < 0.55 or b[1] > 1.6 else ((0.5, 0.2) if k.startswith("trees/") or "streetlight" in k else (min(w / 0.6, 1.0), max(b[3] - b[0], b[5] - b[2]) / 2))
	def add(s, k, q): w, r = s.weight(k); s.q.append((q[0], q[1], w, r)) if w > 0 else None
	def much(s, q, t, new):		# new: [(so far along t, weight, radius)]
		a = np.array(s.q); d = a[:, :2] - q; l = d @ t; c = np.abs(d @ out_of(t)); on = (np.abs(l) < SECOND + 2.0) & (c < 2.2); rows = sorted([(l[i], a[i, 2], a[i, 3], False) for i in np.nonzero(on)[0]] + [(*n, True) for n in new]); heaps = []
		for x, w, r, mine in rows:		# what touches is one thing
			if heaps and x - r - heaps[-1][1] < 0.35: h = heaps[-1]; h[1] = max(h[1], x + r); h[2] = max(h[2], w); h[3] = h[3] or mine
			else: heaps.append([x - r, x + r, w, mine])
		return max((sum(h[2] for h in heaps if a_ <= (h[0] + h[1]) / 2 < a_ + SECOND) for a_ in [(h[0] + h[1]) / 2 - 1e-6 for h in heaps] if any(h[3] and a_ <= (h[0] + h[1]) / 2 < a_ + SECOND for h in heaps)), default=0.0)
def kerbs():
	passing = Passing(); spared = 0
	deck = {q: Deck(c, 51 + i) for i, (q, c) in enumerate(KERB.items())}; seen = {}; n = {}; gap = {"downtown": (0.9, 2.6), "skyglass": (1.6, 4.2), "midtown": (0.6, 2.0), "university": (1.2, 3.4), "arts": (0.7, 2.2), "market": (0.6, 1.9), "garden": (1.2, 3.2), "harbour": (0.9, 2.6)}
	for w, l in zip(plan["walks"], walks):
		if w["kind"] not in ("block", "shore"): continue
		S = lengths(l, True)[-1]; s = float(dice.uniform(0.5, 3.0))
		while s < S:
			q, t = at(l, s, True); o = out_of(t); o = o if k_(q + o * 0.8) < k_(q - o * 0.8) else -o; far = 0.0
			for r in np.arange(0.4, 7.0, 0.1):
				if k_(q + o * r) < 0.02: far = float(r); break
			if far < 1.05: s += 0.8; continue
			here = quarter(q); deep = far - 0.62 - 0.28; base = q + o * (far - 0.28); yaw = facing(-o); ok = False
			for _ in range(5):
				name = deck[here].draw(); parts = SCENES.get(name)
				if name == "sign": parts = [[ROUND.draw() if dice.random() < 0.55 else STANDS_.draw(), 0, 0.12]]
				if any(np.hypot(*(base - e)) < FARTHER.get(name, 9) for e in seen.get(name, [])): continue
				if max(size(p[0])[5] * (p[4] if len(p) > 4 else 1) + p[2] for p in parts if not p[0].startswith("litter")) > deep + 0.04: continue
				new = [(float(p[1]) * (1 if np.dot(along(yaw), t) > 0 else -1), *passing.weight(p[0])) for p in parts if passing.weight(p[0])[0] > 0]
				if new and passing.much(base, t, new) > AT_MOST: spared += 1; continue
				if scene(parts, base, yaw + math.radians(float(dice.uniform(-2, 2))), 0.05): seen.setdefault(name, []).append(base); n[name] = n.get(name, 0) + 1; ok = True; [passing.add(p[0], base + t * e[0]) for p, e in zip([p for p in parts if passing.weight(p[0])[0] > 0], new)]; break
			wide = max(size(p[0])[3] + p[1] for p in parts) if ok else 0.0; s += wide * 1.6 + float(dice.uniform(*gap[here])) if ok else 0.9
	n["too much at once"] = spared; return n


# ---- lanes for feet ----------------------------------------------------------------------------------------------------------------------------
OVER_ = {"garland": (5, 7, 9, 12, 16, 21), "garland_gay": (5, 7, 9, 12, 16, 21), "bunting": (5, 7, 9, 12, 16, 21), "umbrellas": (4, 5, 6, 7, 8, 9, 11), "lanterns": (6, 8), "line_cables": (4, 6, 8), "line_wash": (3, 4, 5, 6, 8)}
def across(kind, c, n, y, most=13.0):
	"""From wall to wall through c, along n."""
	r, a = ray(c, n, most); l, b = ray(c, -n, most)
	if r is None or l is None or a >= 60000 or b >= 60000: return False
	w = r + l; best = min(OVER_[kind], key=lambda v: abs(math.log(w / v))); k = w / best
	if not 0.74 < k < 1.30: return False
	if min(HOMES[a - 1]["end"], HOMES[b - 1]["end"]) < y - WALK + 0.5: return False
	put("%s_%d%s" % (kind, best, pick(["a", "b"]) if kind == "line_wash" else ""), c + n * (r - l) * 0.5, yaw_of(n), k, y); return True
LANES = {		# what hangs over it, how far apart, how high; and what stands along its walls
	"Market Row": (["garland", "bunting", "garland_gay"], 6.4, 5.5, {"crates_a": 4, "crates_b": 4, "barrels": 1, "cafe_a": 2, "trough_herbs": 2, "cartons": 2, "pallets": 1, "tub_flowers": 2, "bags_c": 1}),
	"Umbrella Lane": (["umbrellas"], 3.0, 5.35, {"cafe_a": 4, "cafe_e": 3, "tub_flowers": 4, "trough": 2, "bench_long": 2, "show_ice": 1, "crates_b": 1, "tub_bush": 2}),
	"Crumble Alley": (["bunting", "garland", "line_wash"], 4.2, 5.3, {"cafe_e": 3, "trough_herbs": 2, "crates_b": 2, "cartons": 2, "wheelie_pair": 1, "bags_a": 1, "tub_flowers": 2, "bench_long": 1}),
	"Button Alley": (["line_wash", "garland", "line_wash"], 3.4, 5.6, {"trough": 3, "tub_flowers": 3, "show_shoes": 1, "wheelie_pair": 2, "bench_long": 1, "cartons": 1, "bags_d": 1, "yard_rest": 1}),
	"Herring Steps": (["lanterns", "garland"], 4.0, 5.4, {"quay_pots": 3, "crates_a": 2, "show_fish": 1, "yard_kegs": 2, "tub_flowers": 1, "bench_long": 1, "quay_bollard": 1, "bags_b": 1}),
	"Owl Alley": (["lanterns", "garland"], 4.4, 5.3, {"show_books": 2, "bench_long": 3, "trough_herbs": 2, "tub_bush": 2, "cafe_e": 2, "cartons": 1, "show_magic": 1}),
	"Pickle Alley": (["bunting", "garland_gay"], 4.0, 5.3, {"yard_kegs": 2, "crates_a": 3, "crates_b": 3, "trough_herbs": 2, "bags_c": 1, "cafe_a": 1}),
	"Smudge Lane": (["garland_gay", "line_cables", "bunting"], 4.6, 5.5, {"cans_row": 1, "crates_a": 1, "show_plants": 1, "bench_sofa": 1, "tub_flowers": 2, "show_music": 1, "cafe_e": 2, "pallets": 1, "bags_a": 1, "show_magic": 1, "wheelie_pair": 1, "pizza_tower": 1, "trough": 1}),
	"Crooked Lane": (["lanterns", "line_cables", "garland"], 4.0, 5.4, {"cafe_a": 2, "cafe_e": 2, "show_antique": 1, "show_hats": 1, "crates_b": 1, "bags_b": 1, "wheelie_pair": 1, "trough": 2, "bench_long": 1, "yard_kegs": 1, "cartons": 1}),
	"Mews Lane": (["garland", "line_wash", "bunting"], 4.6, 5.4, {"tub_flowers": 4, "trough": 3, "trough_herbs": 3, "bench_long": 2, "yard_garden": 1, "tub_bush": 2, "wheelie_pair": 1}),
}
def market():
	"""Two rows of stalls back to back, with ways through between them, and a gate at either end."""
	name = "Market Row"; L = FEET[name]; e0, e1 = SPAN[name]; n = {"stalls": 0, "carts": 0}
	for e, d in ((e0 + 1.5, 1), (e1 - 1.5, -1)): c, t = at(L, e); put("gate_market", c, facing(t * -d)); [take(c + out_of(t) * x, facing(t), 0.95, 0.95) for x in (2.86, -2.86)]; light(c, 0.5)
	st = Deck({"stall_fruit": 2, "stall_cheese": 2, "stall_fish": 2, "stall_flowers": 2, "stall_bread": 2, "stall_odds": 2, "stall_closed": 1}, 9); carts = Deck(["cart_pretzel", "cart_juice", "cart_coffee", "cafe_barrel"], 3); s = e0 + 5.6; i = 0
	while s < e1 - 5.0:
		c, t = at(L, s); m = out_of(t)
		if i % 4 == 3: n["carts"] += fit(carts.draw(), c, facing(m * (1 if i % 8 == 3 else -1))); s += 3.5; i += 1; continue
		for d in (1, -1):
			q = c + m * d * 0.98
			if fit(st.draw(), q, facing(m * d), 1.0, grow=0.0): n["stalls"] += 1; light(q + m * d, 0.40)
		s += 3.7; i += 1
	return n
def lanes():
	n = {"over": 0, "along": 0}
	for name, (hang, every, high, stock) in LANES.items():
		L = FEET[name]; begin, full = SPAN[name]; half = WIDE[name] * 0.5; j = 0; s = begin + 2.2; deck = Deck(stock, 71 + len(name))
		while s < full - 1.5:
			c, t = at(L, s); m = out_of(t); w = hang[j % len(hang)]; j += 1
			if across(w, c, m, WALK + high + 0.35 * (j % 2) + (1.0 if w == "line_wash" else 0.0)): n["over"] += 1; s += every; light(c, 0.32) if w.startswith(("garland", "lantern")) else None
			else: s += 1.0; j -= 1
		s = begin + 1.2
		while s < full - 0.8:
			c, t = at(L, s); m = out_of(t)
			for d in (1, -1):
				r, h = ray(c, m * d, half + 3)
				if r is None: continue
				for _ in range(3):
					kind = deck.draw(); z = size(kind); q = c + m * d * (r - 0.07 + z[2]); yaw = facing(-m * d)
					if kind in ("bench_sofa", "cans_row", "show_antique", "show_music") and not apart(kind, q, 26): continue
					if fit(kind, q, yaw, 1.0): n["along"] += 1; break
			s += float(dice.uniform(1.1, 1.9))
	return n


ACROSS_ = {"Nibble Way": (("across_cheese", "garland", "across_hello", "garland", "across_moon", "bunting"), 30.0), "Long Lane": (("garland", "garland_gay", "across_soup", "bunting"), 24.0), "Garden Avenue": (("garland", "bunting", "across_pigeon"), 34.0), "Pepper Street": (("garland_gay", "garland"), 17.0), "Beach Street": (("bunting", "garland_gay", "across_hello"), 20.0), "College Lane": (("garland", "bunting", "across_pigeon"), 26.0), "Rope Walk": (("garland", "line_cables"), 27.0), "Cooper's Row": (("garland_gay", "bunting", "across_moon"), 18.0), "Lamplight Lane": (("lanterns", "garland"), 9.0), "Biscuit Hill": (("bunting", "garland"), 14.0), "Tailor's Hill": (("garland", "bunting"), 15.0), "Gull Street": (("garland",), 16.0), "Cove Street": (("garland", "bunting"), 16.0), "Anchor Street": (("garland", "across_soup"), 18.0), "Acorn Avenue": (("garland", "across_cheese", "bunting"), 34.0), "Rind Street": (("garland",), 22.0), "Crust Road": (("garland", "bunting"), 40.0)}
def over_streets():
	"""Lights, little flags and banners from house to house, high enough for whatever drives below."""
	n = {"hung": 0, "tried": 0}
	for name, (hang, every) in ACROSS_.items():
		L = LINES[name]; full = lengths(L)[-1]; s = 9.0; j = 0
		while s < full - 6:
			c, t = at(L, s); m = out_of(t); kind = hang[j % len(hang)]; high = 7.0 + 0.9 * (j % 3); n["tried"] += 1; ok = False
			if kind.startswith("across_"):
				r, a = ray(c, m, 17); l, b = ray(c, -m, 17)
				if r and l and 0 < a < 60000 and 0 < b < 60000 and 0.66 < (r + l) / 20 < 1.30 and min(HOMES[a - 1]["end"], HOMES[b - 1]["end"]) > high + 1.6: put(kind, c + m * (r - l) * 0.5, yaw_of(m), (r + l) / 20, WALK + high + 1.3); ok = True
			else: ok = across(kind, c, m, WALK + high, 17)
			if ok:
				n["hung"] += 1; j += 1; s += every
				if kind.startswith(("garland", "lantern")): [light(c + m * x, 0.22) for x in (-5, 0, 5)]
			else: s += 2.0; j += int(n["tried"] % 5 == 0)
	return n
NOTES = ["note_" + k for k in ("lost_sock", "found_sock", "not_lost", "free_piano", "swap", "my_way", "goat_rent", "wobbly")]; ENAMEL = ["wall_" + k for k in ("bin", "crumbs", "dont", "dragon", "echo", "goat", "hamster", "head", "hole", "lick", "loo", "moon", "nap", "order", "paint", "parking", "pigeon", "poo", "queue", "ring", "squirrel", "toes", "trombone", "way", "works", "air", "left", "snail")]
def little():
	"""Notes on lamp posts and doors, enamel signs beside them, bills where a wall is bare, and what dogs leave."""
	n = {"notes": 0, "enamel": 0, "bills": 0, "plops": 0}; deck = Deck(NOTES, 14); tin = Deck(ENAMEL, 15); lose = {"midtown": 0.55, "arts": 0.5, "downtown": 0.38, "market": 0.4, "university": 0.45, "harbour": 0.35, "garden": 0.2, "skyglass": 0.15}
	for x, y in where["town/paris_streetlight_01b_1"]:
		q = np.array([x, y])
		if p_(q) > 0 or dice.random() > lose[quarter(q)] * 1.3: continue
		for i in range(1 + int(dice.random() < 0.3)): a = float(dice.uniform(0, 6.28)); put(deck.draw(), q + out(a) * 0.105, a, 1.0, WALK + 1.62 - 0.34 * i); n["notes"] += 1
	for f in FRONTS:
		if not f.door or f.w < 2.4: continue
		for s in (1, -1):		# beside the door, at the height of one's eyes
			x = f.door[0] + s * (f.door[1] * 0.5 + 0.30)
			if any(abs(x - m) < w * 0.5 + 0.16 for m, w, *_ in f.slots) or abs(x) > f.w / 2 - 0.2 or any(a - 0.2 < x < b + 0.2 for a, b, z, y in f.out): continue
			if dice.random() < 0.55: put(deck.draw(), f.at(x, 0.02 if f.ground != "timber" else 0.13), f.yaw, 1.0, WALK + 1.55); n["notes"] += 1
			break
	for w, l in zip(plan["walks"], walks):
		if w["kind"] == "park": continue
		S = lengths(l, True)[-1]; s = float(dice.uniform(0, 30))
		while s < S:
			q, t = at(l, s, True); c = q + out_of(t) * float(dice.uniform(-1.6, 1.6))
			if k_(c) > 0.5 and c_(c) > 1.5 and not house_at(c) and flat("plop_" + pick(["mine", "oops", "art", "two"]), c, float(dice.uniform(0, 6.28))): n["plops"] += 1
			s += float(dice.uniform(24, 70))
	return n


# ---- alleys, yards ---------------------------------------------------------------------------------------------------------------------------------
class Wall:
	"""A wall that nobody was meant to look at: x along it, y up, and on it what is there already."""
	def __init__(s, b): s.o, s.yaw = local(b[:2]), b[2]; s.t, s.n = along(s.yaw), out(s.yaw); s.x0, s.x1, s.high, s.flank, s.door, s.pipe, s.panes, s.id = b[3:11]; s.used = [(a - w / 2 - 0.12, y - 0.16, a + w / 2 + 0.12, y + h + 0.25) for a, y, w, h in s.panes] + [(s.pipe - 0.12, 0, s.pipe + 0.12, s.high)]; s.used += [(s.door - 0.80, 0, s.door + 0.80, 2.75)] if s.door is not None else []
	def at(s, x, z=0.0): return s.o + s.t * x + s.n * z
	def hang(s, kind, y, k=1.0, grow=0.05, ground=False):
		"""Wherever on it there is room for that."""
		z = size(kind); xs = np.arange(s.x0 - z[0] * k + 0.08, s.x1 - z[3] * k - 0.06, 0.25)
		for x in dice.permutation(xs) if len(xs) else []:
			box = (x + z[0] * k - grow, y + z[1] * k - grow, x + z[3] * k + grow, y + z[4] * k + grow)
			if box[3] > s.high - 0.1 or any(box[0] < u[2] and box[2] > u[0] and box[1] < u[3] and box[3] > u[1] for u in s.used): continue
			q = s.at(float(x), 0.01)
			if ground and not fit(kind, q, s.yaw, k, WALK, 0.0): continue
			if not ground: put(kind, q, s.yaw, k, WALK + y)
			s.used.append(box); return float(x)
		return None
WALLS = [Wall(b) for b in TOWN["back"]]
YARD = {
	"downtown": {"wheelies": 3, "bags_a": 2, "bags_c": 3, "cartons": 3, "pallets": 2, "skip": 1, "yard_kegs": 2, "crates_b": 2, "back_dock": 2, "recycle": 1, "yard_rest": 1, "tyres": 1, "cans_row": 1},
	"skyglass": {"wheelies": 2, "cartons": 3, "pallets": 2, "yard_rest": 2, "bags_d": 2, "trough": 2, "back_dock": 1, "recycle": 2, "locker": 1},
	"midtown": {"bags_b": 3, "bags_c": 3, "wheelies": 3, "cans_row": 3, "bulky": 3, "tyres": 2, "skip": 2, "cartons": 2, "pallets": 2, "yard_kegs": 2, "yard_wood": 1, "yard_shed": 1, "yard_rest": 1, "crates_b": 2, "recycle": 2, "back_dock": 1},
	"university": {"yard_garden": 3, "yard_shed": 2, "yard_rest": 2, "yard_wood": 2, "wheelies": 2, "trough_herbs": 2, "cartons": 1, "bench_long": 2, "cans_row": 1},
	"arts": {"yard_wood": 2, "bulky": 2, "bags_a": 2, "yard_rest": 2, "cans_row": 2, "yard_garden": 2, "pallets": 2, "yard_kegs": 2, "crates_a": 2, "bench_sofa": 1, "wheelies": 2, "yard_shed": 1, "tub_flowers": 2},
	"market": {"crates_a": 4, "crates_b": 4, "pallets": 3, "barrels": 2, "bags_c": 2, "yard_kegs": 2, "back_dock": 2, "wheelies": 2, "cartons": 2, "yard_garden": 1},
	"garden": {"yard_garden": 5, "yard_shed": 3, "yard_rest": 3, "yard_wood": 3, "trough_herbs": 3, "tub_flowers": 3, "wheelies": 1, "cans_row": 1, "bench_long": 1},
	"harbour": {"pallets": 4, "quay_nets": 2, "quay_pots": 2, "crates_a": 3, "yard_kegs": 2, "tyres": 3, "skip": 2, "barrels": 2, "yard_wood": 2, "back_dock": 2, "bags_b": 2, "boat_dry": 1, "wheelies": 1},
}
def yards():
	n = {"on walls": 0, "against walls": 0, "leaning": 0, "over": 0, "in the middle": 0}; lean = Deck(LEAN, 90); deck = {q: Deck(c, 91 + i) for i, (q, c) in enumerate(YARD.items())}; up = Deck({"back_coolers_a": 3, "back_vent": 3, "wall_lamp_b": 1, "wall_lamp_a": 1}, 3); low = Deck({"back_pipes_a": 2, "back_pipes_b": 2, "back_ducts": 2, "back_coolers_b": 1, "back_mouse": 1}, 4); wash = 0
	for w in WALLS:
		wide = w.x1 - w.x0; here = quarter(w.at((w.x0 + w.x1) / 2))
		if wide < 1.6: continue
		if w.door is not None and not w.flank and dice.random() < 0.30: w.used[-1] = w.used[-1]
		for i in range(max(int(wide / 3.2), 1)):
			kind = low.draw()
			if dice.random() < 0.75 and not (kind == "back_mouse" and not apart(kind, w.at(0), 60)) and w.hang(kind, 0.0 if kind != "back_coolers_b" else 3.6, ground=kind != "back_coolers_b") is not None: n["on walls"] += 1
		for i in range(max(int(wide / 2.6), 1)):
			kind = up.draw(); y = {"back_coolers_a": 4.2, "back_vent": 2.9}.get(kind, 2.75) + float(dice.choice([0.0, 0.0, 2.9 if kind == "back_coolers_a" else 0.4]))
			if w.hang(kind, y) is not None: n["on walls"] += 1; light(w.at((w.x0 + w.x1) / 2, 1.0), 0.18) if kind.startswith("wall_lamp") else None
		if w.flank or dice.random() < 0.25:		# bills, where people pass
			x = w.hang("bills_" + pick("abcdefghijklmn"), 1.62, 1.0)
			if x is not None: n["on walls"] += 1
			if dice.random() < 0.6: w.hang(pick(ENAMEL), 2.35)
		if not w.flank:		# washing, from here to whoever lives across the yard
			for x in np.arange(w.x0 + 1.2, w.x1 - 1.0, 3.6):
				for y in (6.0, 9.2):
					if w.high < y + 0.6 or dice.random() < 0.35: continue
					r, h = ray(w.at(x, 0.3), w.n, 10.5)
					if r and h < 60000 and HOMES[h - 1]["end"] > y + 0.6 and across("line_wash" if dice.random() < 0.75 else "line_cables", w.at(x, 0.3 + r * 0.5), w.n, WALK + y, 10.5): n["over"] += 1
		for x in np.arange(w.x0 + 0.4, w.x1 - 0.2, 0.5 if w.flank else 0.8):
			if dice.random() < (0.10 if w.flank else 0.25): continue
			for _ in range(6):
				kind = (lean if w.flank or dice.random() < 0.4 else deck[here]).draw(); z = size(kind)
				if x + z[0] < w.x0 - 0.1 or x + z[3] > w.x1 + 0.1 or kind in RARE and not apart(kind, w.at(x), RARE[kind]): continue
				if kind in LEAN and w.door is not None and x + z[0] < w.door + 0.65 and x + z[3] > w.door - 0.65: continue
				if kind.startswith("lean_") and z[4] > 1.3 and any(u[0] < x + z[3] and u[2] > x + z[0] and u[1] < z[4] and u[3] > 0.9 for u in w.used): continue
				if kind == "back_dock" and any(u[0] < x + z[3] and u[2] > x + z[0] and u[1] < 4.0 for u in w.used): continue
				if kind == "yard_shed" and any(u[0] < x + z[3] and u[2] > x + z[0] and u[1] < 2.4 for u in w.used): continue
				if w.flank and z[5] - z[2] > 1.05 and (ray(w.at(x, 0.3), w.n, 6)[0] or 9) < z[5] - z[2] + 1.0: continue
				if w.flank and (ray(w.at(x, 0.3), w.n, 6)[0] or 9) < z[5] - z[2] + 0.85: continue
				if fit(kind, w.at(float(x), 0.0 if kind.startswith("lean_") else 0.06 - z[2]), w.yaw, grow=0.0): n["leaning" if kind.startswith("lean_") else "against walls"] += 1; break
	inner = (B[::4, ::4] > 3.5); J, I = np.nonzero(inner); order = dice.permutation(len(J)); trees = 0		# and in the middle, where there is room to go round it
	for m in order:
		q = np.array([BOX[0] + I[m] * STEP * 4, BOX[2] + J[m] * STEP * 4]) + dice.uniform(-0.8, 0.8, 2); here = quarter(q)
		if not free(q, 0, 0.5, 0.5, 0.2): continue
		if dice.random() < {"garden": 0.55, "university": 0.45, "arts": 0.30}.get(here, 0.16):
			if free(q, 0, 4.4, 4.4, 0.0) and all(math.hypot(q[0] - x, q[1] - y) > 6.5 for k in ("trees/aspen_b", "trees/oak_c", "trees/ash_b") for x, y in where.get(k, [])[-400:]): put(pick(["trees/aspen_b", "trees/oak_c", "trees/ash_b"]), q, float(dice.uniform(0, 6)), float(dice.uniform(0.75, 0.95)), WALK - 0.02); take(q, 0, 0.7, 0.7); trees += 1
			continue
		kind = deck[here].draw(); z = size(kind)
		if kind.startswith("back_") or kind in RARE and not apart(kind, q, RARE[kind] + 4): continue
		yaw = float(dice.integers(0, 4)) * math.pi / 2 + float(dice.uniform(-0.2, 0.2))
		if fit(kind, q, yaw, grow=0.75): n["in the middle"] += 1
	n["trees"] = trees; return n
LEAN = {"lean_tools": 3, "lean_planks": 3, "lean_cartons": 4, "lean_bags": 4, "lean_milk": 3, "lean_pots": 3, "lean_gas": 2, "lean_tyres": 2, "lean_moved": 2, "lean_diner": 2, "lean_library": 2, "bags_a": 2, "bags_c": 2, "cans_row": 1, "wheelies": 2, "wheelie_pair": 2, "crates_a": 2, "crates_b": 2, "pallets": 2, "cartons": 2, "yard_kegs": 1, "yard_wood": 1, "tyres": 1, "pizza_tower": 1, "trough_herbs": 1}
RARE = {"lean_moved": 70, "lean_diner": 60, "lean_library": 80, "lean_gas": 45, "lean_planks": 26, "lean_milk": 32, "lean_tools": 24, "lean_tyres": 40, "pizza_tower": 80, "skip": 20, "bench_sofa": 20, "bulky": 20, "back_dock": 20, "yard_shed": 20, "boat_dry": 20}
DENS = ["den_fort", "den_cinema", "den_car", "den_pool", "den_beds", "den_coop", "den_flyer", "den_grill", "den_sale", "den_gym", "den_dig", "den_goal", "den_organ", "den_dryer", "den_snowman"]
def dens():
	"""What people have set up in the yards: the big things first, each where nobody has the same within a good walk, and always with room to go round it."""
	b = B[::2, ::2]; J, I = np.nonzero(b > 2.2); spots = np.stack([BOX[0] + I * STEP * 2, BOX[2] + J * STEP * 2], 1); spots = np.array([q for q in spots if not house_at(q) and free(q, 0, 1.6, 1.6, 0.3)]); n = {}; done = []; d = np.random.default_rng(4)
	for turn in range(4):
		for kind in DENS:
			for q in spots[d.permutation(len(spots))]:
				if any(math.hypot(q[0] - x, q[1] - y) < 11.0 for x, y in done) or not apart(kind, q, 120 if kind in ("den_snowman", "den_organ", "den_flyer") else 85): continue
				yaw = next((a for a in d.permutation(12) * math.pi / 6 if fits(kind, q, a, 1.0, 0.80)), None)
				if yaw is None: continue
				put(kind, q, float(yaw)); c, w, e = box_at(kind, q, float(yaw)); take(c, float(yaw), w, e); done.append(q); n[kind[4:]] = n.get(kind[4:], 0) + 1; light(q, 0.30); break
	return n
BEHIND = {"trough": 3, "trough_herbs": 3, "bench_long": 2, "cabinet_b": 2, "cabinet_c": 2, "cabinet_a": 1, "wheelies": 3, "cartons": 3, "pallets": 2, "bags_a": 2, "bags_c": 3, "yard_kegs": 2, "crates_a": 2, "crates_b": 2, "yard_rest": 2, "locker": 1, "lean_library": 1, "lean_bags": 2, "lean_cartons": 2, "lean_milk": 1, "lean_tyres": 1, "recycle": 1, "cans_row": 1, "tub_bush": 2, "barrels": 1}
def behind():
	"""Along the glass at the back of the towers, where the caretakers keep what the front must not see."""
	b = B[::2, ::2]; J, I = np.nonzero(b > 1.2); deck = Deck(BEHIND, 131); n = 0; d = np.random.default_rng(6); order = d.permutation(len(J)); ways = [(np.array([math.sin(a), math.cos(a)]), a) for a in np.arange(16) * math.pi / 8]
	for m in order:
		q = np.array([BOX[0] + I[m] * STEP * 2, BOX[2] + J[m] * STEP * 2])
		if house_at(q) or not free(q, 0, 0.6, 0.6, 0.1): continue
		near = [(r, a, w) for w, a in ways for r, h in (ray(q, w, 2.6, 0.12),) if r is not None and h >= 60000]
		if not near: continue
		r, a, w = min(near, key=lambda t: t[0]); kind = deck.draw(); z = size(kind)
		if kind in RARE and not apart(kind, q, RARE[kind]): continue
		if fit(kind, q + w * (r - 0.10 + min(z[2], 0) * 1.0), facing(-w), grow=0.10): n += 1
	low = Deck({"litter_a": 3, "litter_b": 3, "litter_c": 4, "litter_d": 2, "litter_paper": 3, "leaves_a": 2, "leaves_b": 1, "lean_puddle": 1}, 132); k = 0; done = []		# and what nobody has picked up
	for m in d.permutation(len(J)):
		q = np.array([BOX[0] + I[m] * STEP * 2, BOX[2] + J[m] * STEP * 2])
		if house_at(q) or any(math.hypot(q[0] - x, q[1] - y) < 4.6 for x, y in done[-400:]): continue
		kind = low.draw()
		if (kind != "lean_puddle" or apart(kind, q, 60)) and flat(kind, q, float(d.uniform(0, 6.28))): done.append(q); k += 1
	return n, k
def tales(ways):
	"""One thing in every alley that nobody would believe at home: with its back to a wall, and room to go by."""
	T = sorted((k for k in PIECES if k.startswith("tale_")), key=lambda k: -size(k)[5]); done = {}
	for kind in T:
		z = size(kind); best = None
		for i, g in enumerate(GAPS):
			if g["kind"] != "alley" or g["w"] < 1.5 or i in done: continue
			q, o, a = np.array(g["q"]), out(g["yaw"]), along(g["yaw"])
			for w in WALLS:
				if w.high < 3.0 or np.hypot(*(w.at((w.x0 + w.x1) / 2) - q)) > 24 or w.x1 - w.x0 < z[3] - z[0] - 0.3: continue
				for x in np.arange(w.x0 - z[0] - 0.12, w.x1 - z[3] + 0.13, 0.2):
					c = w.at(x, 0.6) - q; deep, off = -float(c @ o), float(c @ a); end = float(w.n @ o) > 0.8
					if not 1.5 < deep + min(z[0], -z[3]) * (0 if end else 1) + 1.4 < 13 or abs(off) > g["w"] / 2 + (1.6 if end else 0.7): continue
					if any(x + z[0] < u[2] - 0.12 and x + z[3] > u[0] + 0.12 and u[1] < z[4] and u[3] > 0.05 for u in w.used): continue
					room = min(ray(w.at(x + e, 0.3), w.n, 9)[0] or 9 for e in (z[0] * 0.8, 0, z[3] * 0.8)) + 0.3 - z[5]
					if room < (0.95 if not end else 0.6) or not fits(kind, w.at(x, 0.0), w.yaw, 1.0, -0.06, STANDS): continue
					v = deep + (0 if end else 1.5) + 2.0 * max(0, 1.4 - room) + 0.04 * i % 1
					if best is None or v < best[0]: best = (v, i, w, float(x), room)
		if best is None: print("      no alley for", kind); continue
		_, i, w, x, room = best; c = w.at(x, 0.0); done[i] = kind; put(kind, c, w.yaw); m, W, D = box_at(kind, c, w.yaw); take(m, w.yaw, W, D); w.used.append((x + z[0] - 0.05, 0, x + z[3] + 0.05, z[4] + 0.1)); light(w.at(x, 0.9), 0.32); ways.setdefault(i, []).append((w.at(x, z[5] + min(room * 0.5, 0.8)), W))
		if kind == "tale_rocket": put("rocket_box", w.at(x, 0.66), w.yaw + 0.12, 1.0, WALK + 0.15)
	return len(done)
def alleys():
	n = {"gates": 0, "over": 0}; ways = {}; n["tales"] = tales(ways); gate = Deck({"gate_alley": 3, "": 4}, 77); hung = Deck({"line_cables": 2, "line_wash": 5, "garland": 2, "garland_gay": 2, "bunting": 2, "lanterns": 1}, 78)
	for i, g in enumerate(GAPS):
		if g["kind"] != "alley" or g["w"] < 1.5: continue
		q, y, w = np.array(g["q"]), g["yaw"], g["w"]; o, a = out(y), along(y); deep = min(ray(q - o * 0.6, -o, 40)[0] or 14.0, 14.0); side = 1 if (i * 7) % 2 else -1
		if gate.draw(): k = min((w - 0.02) / 3.18, 1.25); put("gate_alley", q - o * 0.45, y, k); n["gates"] += 1; light(q - o * 0.45, 0.45); [take(q - o * 0.45 + a * s * (w / 2 - 0.12), y, 0.3, 0.4) for s in (-1, 1)]
		line = [q + o * 0.8, q]; past = [(-float((c - q) @ o), c) for c, W in ways.get(i, [])]		# where one goes through: past what stands there already, else along one of the walls, the whole way down
		for z in np.arange(1.2, deep, 1.2):
			c = q - o * z; r, l = ray(c, a, 5)[0], ray(c, -a, 5)[0]
			if r is None or l is None: break
			near = [e for d, e in past if abs(d - z) < 2.0]
			if near: line.append(near[0] - o * (z - (-float((near[0] - q) @ o)))) if len(near) == 1 else None; continue
			wide = r + l; mid = c + a * (r - l) / 2; line.append(mid if wide > 3.4 else mid + a * side * (wide / 2 - 0.52))
		if len(line) > 1: track(np.array(line), 0.42)
		for j, z in enumerate((1.7, 3.3, 5.2, 7.2, 9.4, 11.6)):
			if z > deep - 0.6: break
			kind = hung.draw(); c = q - o * z
			if across(kind, c, a, WALK + (4.4 if kind[0] in "gb" or kind == "lanterns" else 5.3 + 0.9 * (j % 3)), 6.0): n["over"] += 1; light(c, 0.22) if kind.startswith(("garland", "lantern")) else None
	return n


# ---- on the walls, on the roofs ------------------------------------------------------------------------------------------------------------------
def murals():
	deck = Deck(["mural_" + k for k in ("cat", "fish", "garden", "giraffe", "hello", "moon", "octopus", "whale")], 2); n = 0
	for x, z, yaw, mid, wide, low, high, who in TOWN["bare"]:
		q = local((x, z)); k = min((wide - 0.7) / 5.6, (high - low - 1.3) / 5.6, 1.7)
		for _ in range(8):
			kind = deck.draw()
			if apart(kind, q, 90): break
		put(kind, q + along(yaw) * mid + out(yaw) * 0.01, yaw, k, WALK + low + 0.7 + (high - low - 1.3 - 5.6 * k) * 0.5); n += 1
	return n
ROOF = {
	"downtown": {"roof_tank_a": 3, "roof_tank_b": 2, "roof_vents": 3, "roof_ducts": 3, "roof_aerials": 3, "roof_hut": 2, "roof_skylight": 2, "roof_garden": 1, "roof_stage": 1, "roof_loft": 1},
	"skyglass": {"roof_solar": 4, "roof_ducts": 3, "roof_vents": 3, "roof_garden": 2, "roof_sun": 2, "roof_skylight": 2, "roof_hut": 1, "roof_aerials": 1},
	"midtown": {"roof_tank_a": 3, "roof_loft": 3, "roof_aerials": 4, "roof_vents": 3, "roof_sun": 2, "roof_hut": 2, "roof_skylight": 1, "roof_garden": 1, "roof_ducts": 1},
	"university": {"roof_garden": 2, "roof_skylight": 3, "roof_solar": 2, "roof_vents": 2, "roof_loft": 1, "roof_aerials": 1},
	"arts": {"roof_stage": 2, "roof_garden": 3, "roof_sun": 3, "roof_skylight": 3, "roof_loft": 2, "roof_aerials": 2, "roof_vents": 1, "roof_tank_b": 1},
	"market": {"roof_garden": 3, "roof_loft": 2, "roof_aerials": 2, "roof_sun": 2, "roof_vents": 1}, "garden": {"roof_garden": 4, "roof_sun": 3, "roof_solar": 2, "roof_loft": 2, "roof_skylight": 1},
	"harbour": {"roof_tank_a": 3, "roof_tank_b": 2, "roof_ducts": 2, "roof_vents": 3, "roof_aerials": 2, "roof_hut": 2, "roof_loft": 1},
}
def roofs():
	deck = {q: Deck(c, 121 + i) for i, (q, c) in enumerate(ROOF.items())}; n = {"things": 0, "billboards": 0}; spots = []; best = []
	for r in TOWN["roof"]:
		if not r[8]: continue
		o, yaw = local(r[:2]), r[2]; x0, x1, z0, z1, y = r[3:8]; h = HOMES[r[10]]; far = ray(o + out(yaw) * 0.6, out(yaw), 90)[0] or 90.0
		if x1 - x0 > 6.4 and z1 - z0 > 3.0: best.append((far * (0.75 + 0.25 * min(y / 14, 1)), r))
	sign = Deck(["billboard"], 6); taken_ = {}		# whose face hangs on which: FriendAds.ROOFS, in this order
	for score, r in sorted(best, key=lambda b: -b[0]):
		o, yaw = local(r[:2]), r[2]; x0, x1, z0, z1, y = r[3:8]
		if score < 24 or any(np.hypot(*(o - e)) < 62 for e in spots) or len(spots) >= 18: continue
		spots.append(o); m = (x0 + x1) / 2; up = 1.9 if r[9] == "deco" else 0.0; put(sign.draw(), o + along(yaw) * m + out(yaw) * (z1 - 1.0), yaw, 1.0, WALK + y + up); up and put("billboard_trestle", o + along(yaw) * m + out(yaw) * (z1 - 1.0), yaw, 1.0, WALK + y); taken_[r[10]] = z1 - 2.8; n["billboards"] += 1; light(o + out(yaw) * 3, 0.15)
	for r in TOWN["roof"]:
		if not r[8]: continue
		o, yaw = local(r[:2]), r[2]; x0, x1, z0, z1, y = r[3:8]; h = HOMES[r[10]]; z1 = taken_.get(r[10], z1)
		if r[9] in ("walkup", "clinker", "palais", "gable", "store", "plaster", "college"): x0 += 0.8; x1 -= 0.8
		used = []; many = 0
		for _ in range(7):
			kind = deck[h["quarter"]].draw(); s = size(kind); turn = int(dice.integers(0, 4)); w, d = (s[3] - s[0], s[5] - s[2]) if turn % 2 == 0 else (s[5] - s[2], s[3] - s[0])
			if x1 - x0 < w + 0.1 or z1 - z0 < d + 0.1: continue
			for t in range(9):
				cx, cz = float(dice.uniform(x0 + w / 2, x1 - w / 2)), float(dice.uniform(z0 + d / 2, z1 - d / 2))
				if any(abs(cx - u[0]) < (w + u[2]) / 2 + 0.55 and abs(cz - u[1]) < (d + u[3]) / 2 + 0.55 for u in used): continue
				own = yaw + turn * math.pi / 2; mid = o + along(yaw) * cx + out(yaw) * cz; q = mid - along(own) * (s[0] + s[3]) * 0.5 - out(own) * (s[2] + s[5]) * 0.5; put(kind, q, own, 1.0, WALK + y); used.append((cx, cz, w, d)); many += 1; n["things"] += 1; break
			if many >= max(int((x1 - x0) * (z1 - z0) / 16), 1): break
		lost = ["roof_lost_a", "roof_lost_b", "roof_lost_c", "roof_gulls"] + (["roof_stars"] if y > 12 else []) + (["roof_wash"] if h["quarter"] not in ("skyglass", "downtown") else [])
		for kind in [lost[int(dice.integers(len(lost)))]] * int(dice.random() < 0.62):		# what the wind and the neighbours have brought
			s = size(kind); w, d = s[3] - s[0], s[5] - s[2]
			for t in range(9):
				if x1 - x0 < w + 0.3 or z1 - z0 < d + 0.3: break
				cx, cz = float(dice.uniform(x0 + w / 2, x1 - w / 2)), float(dice.uniform(z0 + d / 2, z1 - d / 2))
				if any(abs(cx - u[0]) < (w + u[2]) / 2 + 0.2 and abs(cz - u[1]) < (d + u[3]) / 2 + 0.2 for u in used): continue
				put(kind, o + along(yaw) * (cx - (s[0] + s[3]) / 2) + out(yaw) * (cz - (s[2] + s[5]) / 2), yaw, 1.0, WALK + y); used.append((cx, cz, w, d)); n["lost"] = n.get("lost", 0) + 1; break
		for i in range(max(int((x1 - x0) * (z1 - z0) / 34), 1)):		# mended, more than once
			if x1 - x0 > 4.2 and z1 - z0 > 4.2: put(["roof_felt_a", "roof_felt_b"][int(dice.integers(2))], o + along(yaw) * float(dice.uniform(x0 + 1.9, x1 - 1.9)) + out(yaw) * float(dice.uniform(z0 + 1.9, z1 - 1.9)), yaw + int(dice.integers(4)) * math.pi / 2, 1.0, WALK + y)
	return n


# ---- what is dropped ---------------------------------------------------------------------------------------------------------------------------------
def litter():
	n = 0; deck = {q: Deck(c, 141 + i) for i, (q, c) in enumerate({"midtown": {"litter_a": 3, "litter_b": 3, "litter_c": 2, "litter_d": 3, "litter_paper": 3}, "downtown": {"litter_a": 2, "litter_c": 3, "litter_paper": 4, "litter_b": 1}, "skyglass": {"litter_c": 3, "litter_paper": 2, "leaves_a": 2}, "university": {"litter_paper": 4, "leaves_a": 4, "leaves_b": 2, "litter_c": 1}, "arts": {"litter_a": 2, "litter_b": 3, "litter_d": 2, "litter_paper": 3, "leaves_a": 1}, "market": {"litter_b": 4, "litter_a": 3, "litter_d": 3, "litter_paper": 2}, "garden": {"leaves_a": 4, "leaves_b": 4, "litter_c": 1, "litter_paper": 1}, "harbour": {"litter_b": 3, "litter_d": 3, "litter_a": 2, "litter_c": 2}}.items())}
	step = {"midtown": 5.0, "downtown": 7.5, "skyglass": 11.0, "university": 8.0, "arts": 6.0, "market": 4.0, "garden": 8.0, "harbour": 6.0}
	for w, l in zip(plan["walks"], walks):
		if w["kind"] == "park": continue
		S = lengths(l, True)[-1]; s = float(dice.uniform(0, 4))
		while s < S:
			q, t = at(l, s, True); o = out_of(t); here = quarter(q); c = q + o * float(dice.choice([-1, 1])) * float(dice.uniform(0.5, 1.7))
			if k_(c) > 0.6 and c_(c) > 1.2 and not house_at(c) and flat(deck[here].draw(), c, float(dice.uniform(0, 6.28)), float(dice.uniform(0.8, 1.05))): n += 1
			s += step[here] * float(dice.uniform(0.6, 1.5))
			if dice.random() < 0.35:		# and what has blown into the gutter
				for r in np.arange(0.5, 7, 0.1):
					if k_(q + o * r) < -0.25:
						if free(q + o * r, 0, 0.5, 0.5, 0, STANDS): put(pick(["litter_c", "litter_paper", "leaves_a", "litter_b"]), q + o * (r + 0.1), yaw_of(t), 0.7, STREET)
						break
	for k in [k for k in where if k.startswith("trees/")]:
		for x, y in where[k]:
			if dice.random() < 0.45 and k_((x, y)) < 3 and p_((x, y)) < 0: flat(pick(["leaves_a", "leaves_b"]), np.array([x, y]) + dice.uniform(-0.8, 0.8, 2), float(dice.uniform(0, 6.28)), float(dice.uniform(0.7, 1.0)))
	return n


# ---- behind the panes ---------------------------------------------------------------------------------------------------------------------------
WIN = {"cafe": "cafe_a", "bakery": "bakery_a", "mail": "mail_a", "market": "market_a", "toys": "toys_a toys_b toys_a", "ice": "ice_a ice_b", "books": "books_a books_b", "flowers": "flowers_a flowers_b", "hats": "hats_a hats_b hats_c", "pizza": "pizza_a", "music": "music_a music_b", "fish": "fish_a", "cheese": "cheese_a", "bikes": "bikes_a bikes_b", "pets": "pets_a pets_b", "clocks": "clocks_a",
	"sweets": "sweets_a sweets_b", "tea": "tea_a tea_b tea_a", "shoes": "shoes_a shoes_a shoes_b", "kites": "kites_a kites_b", "records": "records_a records_b", "noodles": "noodles_a noodles_b", "burgers": "burgers_a burgers_b", "donuts": "donuts_a donuts_b", "plants": "plants_a", "tailor": "tailor_a tailor_b", "laundry": "laundry_a", "pharmacy": "pharmacy_a", "tools": "tools_a", "bank": "bank_a", "hotel": "hotel_a", "cinema": "cinema_a",
	"gallery": "gallery_a gallery_b", "comics": "comics_a comics_b", "robots": "robots_a robots_b", "rocket": "rocket_a", "dino": "dino_a dino_b", "magic": "magic_a magic_b", "costume": "costume_a costume_b", "camera": "camera_a", "lamps": "lamps_a lamps_b", "sofa": "sofa_a", "antique": "antique_a antique_b", "choc": "choc_a choc_b", "juice": "juice_a", "tacos": "tacos_a", "sushi": "sushi_a", "travel": "travel_a", "sails": "sails_a", "boats": "boats_a sails_a",
	"bait": "bait_a", "school": "school_a", "glasses": "glasses_a glasses_b", "games": "games_a games_b", "skate": "skate_a", "barber": "barber_a", "jewels": "jewels_a jewels_b", "soup": "soup_a", "honey": "honey_a", "wool": "wool_a wool_b", "theatre": "theatre_a", "museum": "museum_a dino_a", "depot": "mail_a", "ropes": "sails_a"}
HUNG = {"hotel": "red", "theatre": "red", "cinema": "red", "costume": "navy", "tailor": "green", "hats": "cream", "jewels": "navy", "antique": "green", "tea": "green", "choc": "red", "books": "green", "bank": "cream", "museum": "red", "clocks": "green", "music": "navy", "magic": "navy", "sofa": "cream", "cafe": "cream", "wool": "cream", "shoes": "red"}
SLIM = {"FOOD": {"n_plant": 3, "n_fern": 3, "n_poster": 2, "n_lamp": 1}, "FINE": {"n_vase": 3, "n_fern": 2, "n_lamp": 3, "n_plant": 1}, "": {"n_plant": 3, "n_fern": 2, "n_lamp": 2, "n_vase": 1, "n_poster": 2, "n_poster_b": 2, "n_cat": 1}}
BANK = {"fish": "fish_a fish_b fish_a", "market": "fruit_a fruit_b fruit_c", "juice": "fruit_a fruit_c fruit_b"}
def windows():
	"""In every shop window lies what the shop sells, as wide, deep and high as the window is; curtains, plants and lamps take the corners, and something hangs behind the pane to be read."""
	n = {"pieces": 0, "slim": 0, "curtains": 0, "to read": 0, "lights": 0, "stalls": 0, "bare": 0, "odd": 0}; shown, odd = {}, {}; unique = Deck([k for k in PIECES if k.startswith("win_any_")], 73); say = Deck(["win_say_" + s for s in ("open", "awake", "minutes", "sale", "half", "smells", "dragons", "help", "duck", "new", "wipe", "gift", "push", "ask", "nose", "last")], 71); d_ = np.random.default_rng(72)
	for f in FRONTS:
		if not f.slots: continue
		wares = Deck(["win_" + k for k in WIN[f.trade].split()], 1000 + f.h["id"] * 7 + f.i); slim = Deck({"win_" + k: c for k, c in SLIM["FOOD" if f.trade in FOOD else "FINE" if f.trade in FINE else ""].items()}, 2000 + f.h["id"]); lit = d_.random() < 0.45
		for x, w, z, y, deep, high in f.slots:
			a, b = x - w / 2 + 0.05, x + w / 2 - 0.05; front = z + deep / 2 - 0.035; back = z - deep / 2; top = high - 0.03; low = WALK + y + 0.006
			def lay(kind, u, k, shift=0.0): put(kind, f.at(u, front - size(kind)[5] * k - shift), f.yaw, k, low)
			if f.h["ground"] == "market":		# an open shop: the stall before it is full, and there is more behind
				m = max(int(round(w / 1.04)), 1); k = w / m / 1.04; bank = Deck(["bank_" + q for q in BANK.get(f.trade, f.trade).split()], 3000 + f.h["id"]); [put(bank.draw(), f.at(a - 0.05 + w * (i + 0.5) / m, 0.0), f.yaw, min(k, 1.06), WALK) for i in range(m)]; n["stalls"] += m
			if f.trade in HUNG and w > 2.6 and top > 2.15:
				k = min(top / 2.27, 1.25)
				for e, s in ((a, 1), (b, -1)): lay("win_curtain_" + HUNG[f.trade], e + s * 0.21 * k, k, 0.02); n["curtains"] += 1
				a += 0.40 * k; b -= 0.40 * k
			elif w > 2.2:		# something tall in one corner or in both
				for s in (1, -1):
					if d_.random() < 0.55:
						kind = slim.draw(); q = size(kind); k = min(top / q[4], (deep - 0.06) / (q[5] - q[2]), 1.12) * float(d_.uniform(0.92, 1.0)); wide = (q[3] - q[0]) * k + 0.04
						if (b - a) - wide > 1.0 and k > 0.6: lay(kind, (a - q[0] * k) if s > 0 else (b - q[3] * k), k, 0.04); n["slim"] += 1; a, b = (a + wide, b) if s > 0 else (a, b - wide)
			W = b - a; m = max(int((W + 0.14) / 1.38), 1)
			for i in range(m):
				cell = W / m; mid = a + cell * (i + 0.5); best = None; own = len(set(wares.cards))
				if (m > 1 or w > 2.0) and shown.get(f.h["id"], 0) >= own * (1 if m > 1 else 2) and f.h["ground"] != "market" and odd.get(f.h["id"], 0) < 1 + shown.get(f.h["id"], 0) // 4:		# more window than goods: something of which there is only one
					for _ in range(6):
						kind = unique.draw(); q = size(kind); k = min((cell + 0.02) / (q[3] - q[0]), top / q[4], (deep + 0.10) / (q[5] - q[2]), 1.10)
						if k > 0.80 and apart(kind, f.at(mid), 105): best = (kind, k); break
					if best: kind, k = best; q = size(kind); lay(kind, mid - (q[0] + q[3]) / 2 * k, k); n["odd"] += 1; odd[f.h["id"]] = odd.get(f.h["id"], 0) + 1; continue
				shown[f.h["id"]] = shown.get(f.h["id"], 0) + 1
				for _ in range(3):
					kind = wares.draw(); q = size(kind); k = min((cell - 0.03) / (q[3] - q[0]), top / q[4], (deep + 0.06) / (q[5] - q[2]), 1.14)
					if best is None or k > best[1] + 0.12: best = (kind, k)
					if k > 0.74: break
				kind, k = best; q = size(kind)
				if k < 0.60:		# too slim for that: a plant, a lamp, a cat
					kind = slim.draw(); q = size(kind); k = min((cell - 0.02) / (q[3] - q[0]), top / q[4], (deep - 0.04) / (q[5] - q[2]), 1.1)
					if k < 0.6: n["bare"] += 1; continue
					n["slim"] += 1
				else: n["pieces"] += 1
				lay(kind, mid - (q[0] + q[3]) / 2 * k, k)
				if m > 1 and i and top > 2.2 and d_.random() < 0.30: lay(say.draw(), a + cell * i, min(top / 2.26, 1.2), -0.01); n["to read"] += 1
			if m == 1 and w > 1.5 and top > 2.2 and d_.random() < 0.30: lay(say.draw(), a + W * (0.2 if d_.random() < 0.5 else 0.8), min(top / 2.26, 1.2), -0.01); n["to read"] += 1
			if lit and w > 1.1 and high > 2.0: m = max(int(round((w - 0.06) / 1.24)), 1); k = (w - 0.06) / m / 1.25; [put("win_lights", f.at(x - (w - 0.06) / 2 + (w - 0.06) * (i + 0.5) / m, front - 0.10), f.yaw, k, WALK + y + high - 0.02) for i in range(m)]; n["lights"] += m
			m = max(int(round(w / 1.5)), 1); [light(f.at(x - w / 2 + w * (i + 0.5) / m, z + deep / 2 + 0.35), 0.17) for i in range(m)]
	return n
