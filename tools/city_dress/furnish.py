"""Where everything stands that is not a house: trees, lamps, benches, stalls, bins, signs, litter. Reads the survey (survey.py) and what the houses look like (houses.tscn), and writes data/city_dress/things.json for DressCells, and what shines on the ground for light.py.

    PY=/Applications/Blender.app/Contents/Resources/*/python/bin/python3.13
    $PY tools/city_dress/furnish.py [picture.png]"""
import glob, time
from stage import *
import dress_town as town
import dress_places as places
import dress_fun as fun
import stage

clock = time.time()
def act(name, f):		# every act throws dice of its own: whoever changes one of them does not shuffle the whole city
	stage.dice.bit_generator.state = np.random.default_rng([20261227, *name.encode()]).bit_generator.state; n = f(); print("%5.1f s  %-12s %s" % (time.time() - clock, name, n if n is not None else ""))


# ---- lamps: where the light of the streets was worked out ---------------------------------------------------------------------------------------
def lamps():
	n = {"posts": 0, "on walls": 0}; done = []
	for x, z, yaw, kind in plan["lamps"]:
		q = local((x, z))
		if kind == 1:		# in the lanes they hang on the houses
			best = min(((ray(q, np.array([math.sin(a), math.cos(a)]), 4.0)[0] or 99, a) for a in np.arange(0, 2 * math.pi, 0.1)), key=lambda b: b[0])
			if best[0] < 4: a = best[1]; d = np.array([math.sin(a), math.cos(a)]); put(pick(["wall_lamp_old", "wall_lamp_old", "wall_lamp_c"]), q + d * (best[0] + 0.02), facing(-d), 1.0, WALK + 3.55); n["on walls"] += 1
			continue
		if any(np.hypot(*(q - e)) < 4.0 for e in done): continue
		done.append(q); take(q, yaw, 0.6, 0.6); put("town/paris_streetlight_01b_1", q, yaw - math.pi / 2); n["posts"] += 1
		if kind in (0, 3): put("town/streetlight_flowers_group_1", q, yaw - math.pi / 2, 1.0, WALK + 2.82)
	return n


# ---- trees along the streets ---------------------------------------------------------------------------------------------------------------------
KIND = {"downtown": [("aspen_a", 0.78, 1.0), ("ash_b", 0.80, 0.9)], "skyglass": [("aspen_b", 0.95, 1.15)], "midtown": [("ash_b", 0.80, 0.95), ("aspen_b", 0.9, 1.1)], "university": [("oak_c", 0.95, 1.1), ("oak_b", 0.8, 0.9)], "arts": [("ash_b", 0.75, 0.9), ("oak_c", 0.9, 1.05)], "market": [("aspen_b", 0.9, 1.1), ("oak_c", 0.85, 1.0)], "garden": [("oak_b", 0.85, 1.0), ("oak_c", 1.0, 1.15), ("ash_b", 0.8, 0.95)], "harbour": [("aspen_b", 0.8, 1.0)]}
EVERY = {"downtown": 13.0, "skyglass": 11.0, "midtown": 14.0, "university": 10.0, "arts": 12.0, "market": 15.0, "garden": 9.0, "harbour": 24.0}
def trees():
	n = 0
	for w, l in zip(plan["walks"], walks):
		if w["kind"] != "block": continue
		S = lengths(l, True); s = float(dice.uniform(2, 8)); row = None
		while s < S[-1]:
			q, t = at(l, s, True); o = out_of(t); o = o if b_(q + o) < b_(q) else -o; here = quarter(q); far = 0.0		# out to the kerb
			for r in np.arange(0.2, 6.0, 0.1):
				if k_(q + o * r) < 0.95: far = r; break
			if far < 0.85: s += 2.0; continue
			p = q + o * far; name, lo, hi = KIND[here][0 if row is None else row % len(KIND[here])]; yaw = yaw_of(t)
			if free(p, yaw, 1.3, 1.3) and free(p, yaw, 3.6, 3.6, 0.0, SEEN | OPEN) and all(np.hypot(*(p - m)) > 4.0 for m, _ in LIFTS):
				put("trees/" + name, p, float(dice.uniform(0, 6.28)), float(dice.uniform(lo, hi))); put("kit/grate_0", p, yaw); take(p, yaw, 1.4, 1.4); n += 1; s += EVERY[here] * float(dice.uniform(0.85, 1.15)); row = (row or 0) + (1 if dice.random() < 0.25 else 0)
			else: s += 1.0
	return n


def others():
	"""What stands somewhere already: in the park (park.py)."""
	for f in sorted(glob.glob(os.path.join(WORK, "sets_*.json"))):
		for k, v in json.load(open(f)).items():
			sets.setdefault(k, []).extend(v)
			for i in range(0, len(v), 5):
				q = local((v[i], v[i + 2])); where.setdefault(k, []).append(tuple(q))
				if not k.startswith(("nature/fern", "nature/tuft", "farm", "town/flowers")): c, w, d = box_at(k, q, v[i + 3], v[i + 4]); take(c, v[i + 3], min(w, 2.2), min(d, 2.2))


def vary():
	"""Now and then another one of the same: where they stand is settled by then, and they take no more room."""
	n = 0
	for one, other in (("post_a", "post_b"), ("hydrant_a", "hydrant_b")):
		v = sets.get(one, []); rows = [v[i:i + 5] for i in range(0, len(v), 5)]; sets[one] = [x for i, r in enumerate(rows) if i % 3 != 1 for x in r]; sets.setdefault(other, []).extend(x for i, r in enumerate(rows) if i % 3 == 1 for x in r); places_ = where.get(one, []); where[one] = [q for i, q in enumerate(places_) if i % 3 != 1]; where.setdefault(other, []).extend(q for i, q in enumerate(places_) if i % 3 == 1); n += len(rows)
	return n


def hints():
	"""One of the signs belongs before a certain shop."""
	f = next(f for f in FRONTS if f.h.get("inside") == "in_music"); r = f.room()[0]
	return next((round(float(x), 1) for b in np.arange(0.3, 4.0, 0.3) for x in (f.w / 2 + b, -f.w / 2 - b) if fit("stand_trombone", f.at(x, r - 0.32), f.yaw + math.pi)), "no room")


act("elsewhere", others); act("lamps", lamps); act("signs", town.signs); act("alleys", town.alleys); act("market", town.market); act("places", places.squares); act("shops", town.shops); act("trees", trees); act("beside", town.beside); act("lanes", town.lanes); act("over streets", town.over_streets); act("kerbs", town.kerbs); act("little ones", town.little); act("dens", town.dens); act("yards", town.yards); act("behind", town.behind); act("murals", town.murals); act("windows", town.windows); act("roofs", town.roofs); act("park", places.park_); act("shore", places.shore); act("litter", town.litter); act("another one", vary); act("hints", hints); act("fun", fun.all_)
json.dump({"v": 1, "sets": {k: sets[k] for k in sorted(sets)}}, open(os.path.join(ROOT, "data/city_dress/things.json"), "w"), separators=(",", ":")); json.dump(stage.glow, open(os.path.join(WORK, "lamps_dress.json"), "w"))
n = {k: len(v) // 5 for k, v in sets.items()}; family = {}
for k, v in n.items(): f = k.split("/")[0] if "/" in k else k.split("_")[0]; family[f] = family.get(f, 0) + v
print("%d things of %d kinds, %d lights" % (sum(n.values()), len(n), len(stage.glow))); print(", ".join("%s %d" % (k, family[k]) for k in sorted(family, key=lambda k: -family[k])))
print("never used:", " ".join(k for k in PIECES if k not in n and not k.startswith(("plate_", "blade_", "loose_", "man_", "toy_", "hat_", "bird_", "roll_"))))
