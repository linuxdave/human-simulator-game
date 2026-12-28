class_name MuseStreet extends RefCounted
## What stands on the pavements: lamps, trees in their grates, benches, hydrants, letter boxes, bicycles, boards that lean before the shops, tables in the sun, and the rubbish in the alley.
## The small things are laid by MuseKit, one piece for a whole block. Lamps, trees, flowers, bins, tables and chairs are the ones of the old town (Amazon Lumberyard Bistro, CC BY 4.0; EZ-Tree, MIT) and stand in `sets`.
## The frame of a side: x to the right as seen from the street, z from the house fronts (0) to the kerb (4). People walk between 1.5 and 2.6 (MuseCrowd); before that is room for a table and a board, behind it for a bench.
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
const IRON := Color(0.055, 0.075, 0.070)
const BAND := 3.15				# the middle of the strip along the kerb
const FOOD := ["cafe", "bakery", "ice", "pizza", "noodles", "burgers", "donuts", "tea", "juice", "tacos", "sushi", "soup", "choc"]
const TREES := { "downtown": [0], "skyglass": [0, 2], "midtown": [0], "university": [0, 1, 2, 3], "arts": [0, 1, 2], "market": [0, 2], "garden": [0, 1, 2, 3], "harbour": [2] }		# the sides that have them


## Where the lamps of a block stand, in its own frame: shaders/city_lamps.gdshaderinc knows the same places.
static func lamps(cut := Vector2.ZERO) -> Array[Vector3]: return [Vector3(-12, 0, 18.1 - cut.y), Vector3(12, 0, 18.1 - cut.y), Vector3(-12, 0, -18.1), Vector3(12, 0, -18.1), Vector3(22.1 - cut.x, 0, 0), Vector3(-22.1, 0, 0)] as Array[Vector3]


static func dress(k: MuseKit, b: Dictionary, ring: Dictionary, sets: Dictionary) -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = hash("street " + String(b.id)); var post := dice.randi_range(0, 3); var column := dice.randi_range(0, 3)
	for p in lamps(b.cut):
		var out := Vector3(signf(p.x), 0, 0) if absf(p.x) > 20.0 else Vector3(0, 0, signf(p.z)); var t := Transform3D(Basis.looking_at(Vector3(out.z, 0, -out.x)), p); _note(b, "lamp", p); k.xf = Transform3D(); k.hard(p + Vector3(-0.12, 0, -0.12), p + Vector3(0.12, 4.5, 0.12)); _stand(sets, "town/paris_streetlight_01b_1", t)
		if b.district != "harbour": _stand(sets, "town/streetlight_flowers_group_1", t)
	for side in 4:
		var long := side in [MuseCityPlan.SOUTH, MuseCityPlan.NORTH]; var at := MuseCityPlan.stand(side, 0.0); k.xf = at; var lamp_x: Array = [-12.0, 12.0] if long else [0.0]; var taken: Array[Vector2] = []; for x: float in lamp_x: taken.append(Vector2(x - 0.6, x + 0.6))
		var gap: Array = ring.gaps.filter(func(g: Dictionary) -> bool: return g.side == side)
		for g: Dictionary in gap: if g.kind != "alley": taken.append(Vector2(g.x - 3.0, g.x + 3.0))
		var room: bool = not (side == MuseCityPlan.SOUTH and b.cut.y > 0.0 or side == MuseCityPlan.EAST and b.cut.x > 0.0)		# on a narrow pavement nothing stands along the kerb but the lamps
		if side in TREES[b.district] and room:
			for x: float in ([-16.6, -6.4, 6.4, 16.6] if long else [-8.2, 8.2]):
				if dice.randf() < 0.12: continue
				_grate(k, x); taken.append(Vector2(x - 0.8, x + 0.8)); var s := dice.randf_range(0.70, 0.88); _stand(sets, "trees/aspen_b" if b.district != "garden" else "trees/oak_c", at * Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * s * (1.0 if b.district != "garden" else 0.86)), Vector3(x, 0, BAND))); k.hard(Vector3(x - 0.13, 0, BAND - 0.13), Vector3(x + 0.13, 4.0, BAND + 0.13)); _note(b, "tree", at * Vector3(x, 0, BAND))
		var things: Array = [["bench", 2.1], ["bin", 1.0], ["rack", 2.4], ["hydrant", 0.6], ["planter", 1.9]] if long else [["news", 1.6], ["bench", 2.1], ["bin", 1.0]]
		if side == post: things.append(["post", 0.8])
		if side == column: things.append(["column", 3.6])
		if long and dice.randf() < 0.5: things.append(["bench", 2.1])
		for q: Array in things if room else []:
			var x := _room(taken, q[1], 18.4 if long else 13.8, dice); if is_nan(x): continue
			k.xf = at * Transform3D(Basis(), Vector3(x, 0, BAND)); _note(b, q[0], k.xf.origin)
			match q[0]:
				"bench": bench(k); for s: float in [-0.45, 0.45]: b.seats.append([side, k.xf * Vector3(s, 0, -0.10), k.xf.basis * Vector3(0, 0, -1), k.xf * Vector3(s, 0, -0.80)])
				"bin": _stand(sets, "town/paris_trashcan_01a_1", k.xf * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)); k.hard(Vector3(-0.34, 0, -0.34), Vector3(0.34, 1.2, 0.34))
				"rack": rack(k, dice)
				"hydrant": k.xf = at * Transform3D(Basis(), Vector3(x, 0, 3.35)); hydrant(k)
				"planter": planter(k, dice)
				"news": news(k, dice)
				"post": post_box(k)
				"column": column_(k, dice)
		k.xf = at
		for h: Dictionary in ring.houses:
			if h.side == side: _before(k, at, h, sets, dice, b.seats)
		for g: Dictionary in gap: if g.kind == "alley": _alley(k, at, g, dice, ring)
	k.xf = Transform3D()


## What stands where, in the block's own frame: for counting, and for the checks.
static func _note(b: Dictionary, what: String, p: Vector3) -> void: (b.stands.get_or_add(what, []) as Array).append(p)
static func _stand(sets: Dictionary, what: String, t: Transform3D) -> void:
	if not sets.has(what): sets[what] = [] as Array[Transform3D]
	sets[what].append(t)


## A free place of this width along the kerb, or NAN.
static func _room(taken: Array[Vector2], w: float, reach: float, dice: RandomNumberGenerator) -> float:
	for n in 24:
		var x := dice.randf_range(-reach + w * 0.5, reach - w * 0.5)
		if taken.any(func(t: Vector2) -> bool: return x + w * 0.5 + 0.25 > t.x and x - w * 0.5 - 0.25 < t.y): continue
		taken.append(Vector2(x - w * 0.5, x + w * 0.5)); return x
	return NAN


## At the foot of a house: a board that tells what is good today, pots beside the door, tables where there is something to eat.
static func _before(k: MuseKit, at: Transform3D, h: Dictionary, sets: Dictionary, dice: RandomNumberGenerator, seats: Array) -> void:
	if h.ground in ["stoop", "loading", "market", "cinema"]: return
	var id: String = MuseTrades.ALL[h.trade][MuseTrades.ID]; var hw: float = h.w * 0.5; var door: int = (1 if h.x < 0.0 else -1) if h.corner else h.door; var dx: float = h.x + door * (hw - 1.4) if door != 0 else h.x; var free: float = h.x + (hw * 0.45 if door < 0 else -hw * 0.45 if door > 0 else hw * 0.62)
	if id in FOOD and h.w > 5.0:
		for i in (2 if door != 0 else 1):
			var c := Vector3(free + (i - 0.5) * 2.5 if door != 0 else free, 0, 0.78); _stand(sets, "town/paris_table_1", at * Transform3D(Basis(Vector3.UP, dice.randf()).scaled(Vector3.ONE * 0.62 * Vector3(1, 1.55, 1)), c)); k.xf = at; k.hard(c + Vector3(-0.34, 0, -0.34), c + Vector3(0.34, 0.80, 0.34))
			for s: float in [-1.0, 1.0]: _stand(sets, "town/paris_bistro_chair_1", at * Transform3D(Basis(Vector3.UP, s * PI * 0.5 + dice.randf_range(-0.3, 0.3) + PI), c + Vector3(s * 0.78, 0, 0))); k.hard(c + Vector3(s * 0.78 - 0.24, 0, -0.24), c + Vector3(s * 0.78 + 0.24, 0.9, 0.24)); seats.append([h.side, at * (c + Vector3(s * 0.73, 0, 0)), at.basis * Vector3(-s, 0, 0), at * (c + Vector3(s * 0.80, 0, 0.95))])
			if dice.randf() < 0.7: _stand(sets, "town/flowers_bistro_1", at * Transform3D(Basis(Vector3.UP, dice.randf() * 6.0).scaled(Vector3.ONE * 0.7), c + Vector3(0, 0.80, 0)))
	elif dice.randf() < 0.55:
		for s: float in [-1.0, 1.0]:
			var x := dx + s * 1.15; if absf(x - h.x) > hw - 0.25: continue
			k.xf = at * Transform3D(Basis(), Vector3(x, 0, 0.42)); pot(k, dice)
	if dice.randf() < 0.62: k.xf = at * Transform3D(Basis(Vector3.UP, dice.randf_range(-0.25, 0.25) + (PI * 0.5 if dice.randf() < 0.5 else 0.0)), Vector3(clampf(dx + (1.25 if dice.randf() < 0.5 else -1.25), h.x - hw + 0.4, h.x + hw - 0.4), 0, 1.10)); a_board(k, h.trade)
	k.xf = at


# ---- the things ----------------------------------------------------------------------------------------------------------
static func _grate(k: MuseKit, x: float) -> void:
	k.use(S.DIRT, S.OWN, Color(0.17, 0.13, 0.10)); k.lathe(PackedVector2Array([Vector2(0.34, 0.012), Vector2(0.0, 0.03)]), Vector3(x, 0, BAND), 12); k.use(S.MESH, S.OWN, Color(0.13, 0.13, 0.13)); var s := 0.62
	for q: Array in [[-s, -s, s, -0.3], [-s, 0.3, s, s], [-s, -0.3, -0.3, 0.3], [0.3, -0.3, s, 0.3]]: k.face(Vector3(x + q[0], 0.010, BAND + q[3]), Vector3(q[2] - q[0], 0, 0), Vector3(0, 0, q[1] - q[3]))
	k.use(S.METAL, S.OWN, Color(0.10, 0.10, 0.10)); for q: Array in [[Vector3(-s, 0.012, -s), Vector3(s, 0.012, -s)], [Vector3(-s, 0.012, s), Vector3(s, 0.012, s)], [Vector3(-s, 0.012, -s), Vector3(-s, 0.012, s)], [Vector3(s, 0.012, -s), Vector3(s, 0.012, s)]]: k.bar(Vector3(x, 0, BAND) + q[0], Vector3(x, 0, BAND) + q[1], 0.06, 0.024)
	k.use(S.METAL, S.OWN, IRON); var n := 8; for i in n: var a := TAU * i / n; var d := Vector3(sin(a), 0, cos(a)); k.bar(Vector3(x, 0.0, BAND) + d * 0.27, Vector3(x, 1.25, BAND) + d * 0.23, 0.018); k.bar(Vector3(x, 1.25, BAND) + d * 0.23, Vector3(x, 1.40, BAND) + d * 0.31, 0.018)
	for y: float in [0.22, 0.72, 1.22]: var r := lerpf(0.27, 0.23, y / 1.25); for i in n: var a := TAU * i / n; var b := TAU * (i + 1) / n; k.bar(Vector3(x + sin(a) * r, y, BAND + cos(a) * r), Vector3(x + sin(b) * r, y, BAND + cos(b) * r), 0.030, 0.012)


## With its back to the street.
static func bench(k: MuseKit) -> void:
	var xs := [-0.86, 0.0, 0.86]; k.use(S.METAL, S.OWN, IRON)
	for x: float in xs: k.wire([Vector3(x, 0.0, -0.30), Vector3(x, 0.20, -0.22), Vector3(x, 0.42, -0.26)], 0.045); k.wire([Vector3(x, 0.0, 0.26), Vector3(x, 0.22, 0.16), Vector3(x, 0.42, 0.14), Vector3(x, 0.66, 0.20), Vector3(x, 0.92, 0.27)], 0.045); k.bar(Vector3(x, 0.415, -0.28), Vector3(x, 0.415, 0.16), 0.045)
	for x: float in [-0.86, 0.86]: k.wire([Vector3(x, 0.42, -0.26), Vector3(x, 0.62, -0.27), Vector3(x, 0.66, -0.20), Vector3(x, 0.66, 0.19)], 0.036)
	k.use(S.GRAIN, S.OWN, Color(0.46, 0.27, 0.14)); for i in 5: var z := -0.235 + i * 0.090; k.block(Vector3(-0.98, 0.435, z - 0.036), Vector3(0.98, 0.468, z + 0.036))
	for i in 4: var y := 0.56 + i * 0.105; var z := 0.165 + (y - 0.42) * 0.235; k.bar(Vector3(-0.98, y, z - 0.02), Vector3(0.98, y, z - 0.02), 0.030, 0.078)
	k.hard(Vector3(-0.98, 0, -0.30), Vector3(0.98, 0.47, 0.20)); k.hard(Vector3(-0.98, 0.47, 0.14), Vector3(0.98, 0.94, 0.28))


static func hydrant(k: MuseKit) -> void:
	k.use(S.METAL, S.OWN, Color(0.66, 0.075, 0.055)); k.lathe(PackedVector2Array([Vector2(0.155, 0), Vector2(0.155, 0.045), Vector2(0.100, 0.06), Vector2(0.095, 0.44), Vector2(0.135, 0.47), Vector2(0.135, 0.51), Vector2(0.115, 0.52), Vector2(0.105, 0.60), Vector2(0.065, 0.67), Vector2(0.030, 0.69), Vector2(0.030, 0.74), Vector2(0, 0.74)]), Vector3.ZERO, 12)
	var was := k.xf
	for q: Array in [[PI * 0.5, 0.052, 0.17], [-PI * 0.5, 0.052, 0.17], [PI, 0.070, 0.19]]: k.xf = was * Transform3D(Basis(Vector3.UP, q[0]) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.36, 0)); k.use(S.METAL, S.OWN, Color(0.66, 0.075, 0.055)); k.lathe(PackedVector2Array([Vector2(q[1], 0.0), Vector2(q[1], q[2] - 0.05)]), Vector3.ZERO, 8); k.use(S.METAL, S.OWN, Color(0.75, 0.73, 0.68)); k.lathe(PackedVector2Array([Vector2(q[1] + 0.016, q[2] - 0.05), Vector2(q[1] + 0.016, q[2]), Vector2(0.018, q[2] + 0.006), Vector2(0.018, q[2] + 0.03), Vector2(0, q[2] + 0.03)]), Vector3.ZERO, 8)
	k.xf = was; k.hard(Vector3(-0.17, 0, -0.17), Vector3(0.17, 0.72, 0.17))


static func post_box(k: MuseKit) -> void:
	k.use(S.METAL, S.OWN, Color(0.030, 0.034, 0.036)); k.lathe(PackedVector2Array([Vector2(0.27, 0), Vector2(0.27, 0.14), Vector2(0.245, 0.16)]), Vector3.ZERO, 16); k.use(S.METAL, S.OWN, Color(0.62, 0.050, 0.045)); k.lathe(PackedVector2Array([Vector2(0.245, 0.16), Vector2(0.245, 1.32), Vector2(0.29, 1.35), Vector2(0.29, 1.41), Vector2(0.25, 1.46), Vector2(0.12, 1.53), Vector2(0, 1.55)]), Vector3.ZERO, 16)
	k.use(S.METAL, S.OWN, Color(0.86, 0.66, 0.22)); k.lathe(PackedVector2Array([Vector2(0.250, 1.02), Vector2(0.250, 1.045)]), Vector3.ZERO, 16); k.lathe(PackedVector2Array([Vector2(0.250, 1.27), Vector2(0.250, 1.30)]), Vector3.ZERO, 16)
	k.use(S.METAL, S.OWN, Color(0.012, 0.012, 0.012)); k.block(Vector3(-0.14, 1.12, -0.262), Vector3(0.14, 1.155, -0.225)); k.use(S.METAL, S.OWN, Color(0.62, 0.050, 0.045)); k.block(Vector3(-0.16, 1.16, -0.285), Vector3(0.16, 1.18, -0.22)); k.use(S.PALE, S.OWN, Color(0.90, 0.88, 0.80)); k.block(Vector3(-0.09, 0.78, -0.252), Vector3(0.09, 0.98, -0.235)); k.hard(Vector3(-0.25, 0, -0.25), Vector3(0.25, 1.5, 0.25))


static func news(k: MuseKit, dice: RandomNumberGenerator) -> void:
	var was := k.xf; var tones := [Color(0.62, 0.10, 0.07), Color(0.08, 0.22, 0.46), Color(0.82, 0.55, 0.08), Color(0.10, 0.34, 0.20), Color(0.86, 0.85, 0.80)]
	for i in 3:
		k.xf = was * Transform3D(Basis(Vector3.UP, PI + dice.randf_range(-0.05, 0.05)), Vector3((i - 1) * 0.52, 0, dice.randf_range(-0.03, 0.03))); k.use(S.METAL, S.OWN, tones[dice.randi_range(0, 4)]); k.block(Vector3(-0.23, 0.30, -0.20), Vector3(0.23, 1.02, 0.20)); k.quad(Vector3(-0.23, 1.02, 0.20), Vector3(0.23, 1.02, 0.20), Vector3(0.23, 1.10, -0.20), Vector3(-0.23, 1.10, -0.20)); k.quad(Vector3(0.23, 1.02, 0.20), Vector3(0.23, 1.02, -0.20), Vector3(0.23, 1.10, -0.20), Vector3(0.23, 1.10, -0.20)); k.quad(Vector3(-0.23, 1.02, -0.20), Vector3(-0.23, 1.02, 0.20), Vector3(-0.23, 1.10, -0.20), Vector3(-0.23, 1.10, -0.20)); k.face(Vector3(0.23, 1.02, -0.20), Vector3(-0.46, 0, 0), Vector3(0, 0.08, 0))
		k.use(S.METAL, S.OWN, Color(0.03, 0.03, 0.03)); for x: float in [-0.18, 0.18]: for z: float in [-0.15, 0.15]: k.bar(Vector3(x, 0, z), Vector3(x, 0.30, z), 0.035)
		k.shop = dice.randi_range(0, MuseTrades.ALL.size() - 1); k.board(Vector3(-0.17, 0.54, 0.204), Vector3(0.34, 0, 0), Vector3(0, 0.40, 0), MuseShops.BILL, 0.12); k.shop = -1; k.use(S.METAL, S.OWN, Color(0.7, 0.7, 0.7)); k.bar(Vector3(-0.10, 0.45, 0.23), Vector3(0.10, 0.45, 0.23), 0.022)
	k.xf = was; k.hard(Vector3(-0.77, 0, -0.22), Vector3(0.77, 1.05, 0.22))


static func rack(k: MuseKit, dice: RandomNumberGenerator) -> void:
	k.use(S.METAL, S.OWN, Color(0.40, 0.41, 0.42)); for x: float in [-0.8, 0.0, 0.8]: k.wire([Vector3(x, 0, -0.32), Vector3(x, 0.70, -0.32), Vector3(x, 0.82, -0.20), Vector3(x, 0.82, 0.20), Vector3(x, 0.70, 0.32), Vector3(x, 0, 0.32)], 0.045)
	var was := k.xf; for x: float in [-0.68, 0.12, 0.92]: if dice.randf() < 0.62: k.xf = was * Transform3D(Basis(Vector3.UP, PI * 0.5 + dice.randf_range(-0.10, 0.10)) * Basis(Vector3.RIGHT, 0.10), Vector3(x, 0, 0)); bicycle(k, Color.from_hsv(dice.randf(), 0.75, 0.55))
	k.xf = was; k.hard(Vector3(-0.95, 0, -0.5), Vector3(1.05, 0.95, 0.5))


## From left (its back wheel) to right.
static func bicycle(k: MuseKit, tone: Color) -> void:
	var a := Vector3(-0.50, 0.33, 0); var b := Vector3(0.52, 0.33, 0); var n := 14
	for c: Vector3 in [a, b]:
		k.use(S.METAL, S.OWN, Color(0.025, 0.025, 0.025)); for i in n: var u := TAU * i / n; var v := TAU * (i + 1) / n; k.bar(c + Vector3(cos(u), sin(u), 0) * 0.32, c + Vector3(cos(v), sin(v), 0) * 0.32, 0.034)
		k.use(S.METAL, S.OWN, Color(0.62, 0.62, 0.62)); for i in 5: var u := PI * i / 5.0; k.bar(c + Vector3(cos(u), sin(u), 0) * 0.30, c - Vector3(cos(u), sin(u), 0) * 0.30, 0.006)
	var seat := Vector3(-0.16, 0.82, 0); var head := Vector3(0.36, 0.80, 0); var foot := Vector3(-0.06, 0.30, 0); k.use(S.METAL, S.OWN, tone); for q: Array in [[a, foot], [a, seat + Vector3(0.02, -0.12, 0)], [foot, seat], [seat + Vector3(0.03, -0.14, 0), head], [foot, head + Vector3(0.02, -0.10, 0)], [head + Vector3(-0.02, 0.08, 0), b]]: k.bar(q[0], q[1], 0.030)
	k.use(S.METAL, S.OWN, Color(0.05, 0.04, 0.035)); k.block(seat + Vector3(-0.15, 0.04, -0.07), seat + Vector3(0.12, 0.10, 0.07)); k.bar(seat, seat + Vector3(0, 0.05, 0), 0.026); k.bar(head + Vector3(-0.02, 0.08, 0), head + Vector3(-0.03, 0.20, 0), 0.026); k.bar(head + Vector3(-0.05, 0.21, -0.26), head + Vector3(-0.05, 0.21, 0.26), 0.028); k.lathe(PackedVector2Array([Vector2(0.02, -0.01), Vector2(0.09, 0.0), Vector2(0.02, 0.01)]), foot, 8)


static func planter(k: MuseKit, dice: RandomNumberGenerator) -> void:
	k.use(S.SMOOTH, S.OWN, Color(0.60, 0.575, 0.535)); k.block(Vector3(-0.85, 0.05, -0.32), Vector3(0.85, 0.52, 0.32), MuseKit.U); k.block(Vector3(-0.90, 0.52, -0.37), Vector3(0.90, 0.60, 0.37)); k.use(S.SMOOTH, S.OWN, Color(0.30, 0.29, 0.28)); k.block(Vector3(-0.78, 0, -0.26), Vector3(0.78, 0.05, 0.26), MuseKit.U | MuseKit.T); k.use(S.DIRT, S.OWN, Color(0.17, 0.12, 0.09)); k.face(Vector3(-0.80, 0.605, 0.28), Vector3(1.60, 0, 0), Vector3(0, 0, -0.56)); MuseFronts._leaves(k, Vector3(-0.78, 0.60, -0.26), Vector3(0.78, 1.10, 0.26), dice, 70); k.hard(Vector3(-0.90, 0, -0.37), Vector3(0.90, 0.75, 0.37))


static func pot(k: MuseKit, dice: RandomNumberGenerator) -> void:
	k.use(S.SMOOTH, S.OWN, [Color(0.66, 0.35, 0.23), Color(0.16, 0.17, 0.18), Color(0.70, 0.67, 0.60)][dice.randi_range(0, 2)]); k.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.21, 0.36), Vector2(0.24, 0.37), Vector2(0.24, 0.43), Vector2(0.19, 0.43), Vector2(0.0, 0.40)]), Vector3.ZERO, 12); MuseFronts._leaves(k, Vector3(-0.17, 0.40, -0.17), Vector3(0.17, 0.95, 0.17), dice, 26); k.hard(Vector3(-0.2, 0, -0.2), Vector3(0.2, 0.6, 0.2))


static func a_board(k: MuseKit, trade: int) -> void:
	var was := k.xf; k.shop = trade
	for s: float in [0.0, PI]: k.xf = was * Transform3D(Basis(Vector3.UP, s), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 0, 0.23)); k.use(S.GRAIN, S.OWN, Color(0.34, 0.20, 0.11)); k.block(Vector3(-0.29, 0, -0.022), Vector3(0.29, 0.96, 0.0)); k.board(Vector3(-0.245, 0.10, 0.004), Vector3(0.49, 0, 0), Vector3(0, 0.80, 0), MuseShops.CARD, 0.10)
	k.shop = -1; k.xf = was; k.hard(Vector3(-0.28, 0, -0.20), Vector3(0.28, 0.93, 0.20))


## A round pillar for posters, as in the old cities of Europe.
static func column_(k: MuseKit, dice: RandomNumberGenerator) -> void:
	k.use(S.SMOOTH, S.OWN, Color(0.42, 0.41, 0.39)); k.lathe(PackedVector2Array([Vector2(0.66, 0), Vector2(0.66, 0.26), Vector2(0.60, 0.30)]), Vector3.ZERO, 16); k.use(S.PAINT, S.OWN, Color(0.10, 0.22, 0.19)); k.lathe(PackedVector2Array([Vector2(0.58, 0.30), Vector2(0.58, 2.62), Vector2(0.70, 2.68), Vector2(0.70, 2.80), Vector2(0.62, 2.88), Vector2(0.40, 3.12), Vector2(0.10, 3.28), Vector2(0.05, 3.42), Vector2(0, 3.55)]), Vector3.ZERO, 16)
	var was := k.xf; var n := 6
	for i in n: k.shop = dice.randi_range(0, MuseTrades.ALL.size() - 1); for m in 4: var a := TAU * (i + (m + 0.5) / 4.0 * 0.86) / n; var step_ := TAU / n * 0.86 / 4.0; var w := 2.0 * 0.592 * tan(step_ * 0.5); k.xf = was * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO); var r := MuseShops.BILL; k.board(Vector3(-w * 0.5, 0.55, 0.592), Vector3(w, 0, 0), Vector3(0, 1.85, 0), Rect2(r.position.x + r.size.x * m / 4.0, r.position.y, r.size.x / 4.0, r.size.y), 0.10)
	k.shop = -1; k.xf = was; k.hard(Vector3(-0.5, 0, -0.5), Vector3(0.5, 3.2, 0.5))


## Between two houses, where the lorries never fit: rubbish, pipes, and lamps on a string.
static func _alley(k: MuseKit, at: Transform3D, g: Dictionary, dice: RandomNumberGenerator, ring: Dictionary) -> void:
	var w: float = g.w; var d: float = g.depth; var x0: float = g.x - w * 0.5; var x1: float = g.x + w * 0.5
	k.xf = at * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x0 + 0.78, 0, -3.3)); dumpster(k, dice); k.xf = at
	k.use(S.METAL, S.OWN, Color(0.018, 0.018, 0.020)); for i in 5: var p := Vector3(x0 + 0.42 + dice.randf() * 0.6, 0.0, -5.0 - dice.randf() * 1.3); k.ball(p + Vector3.UP * 0.24, 0.30, 8, 0.85)
	for i in 4: var p := Vector3(x1 - 0.42 - dice.randf() * 0.2, 0.0, -1.6 - i * 0.62); var s := dice.randf_range(0.34, 0.52); k.xf = at * Transform3D(Basis(Vector3.UP, dice.randf_range(-0.3, 0.3)), p); k.use(S.BOARDS if i % 2 else S.PLANKS, S.OWN, Color(0.60, 0.44, 0.27)); k.box(Vector3(0, s * 0.4, 0), Vector3(s, s * 0.8, s * 0.9)); if i == 1: k.box(Vector3(0.03, s * 0.8 + 0.15, 0), Vector3(0.34, 0.30, 0.32))
	k.xf = at; k.hard(Vector3(x1 - 0.72, 0, -3.8), Vector3(x1 - 0.12, 0.62, -1.3))
	# pipes on both walls, a lamp over a back door, and bulbs from wall to wall
	k.use(S.METAL, S.OWN, Color(0.20, 0.21, 0.21)); for q: Array in [[x0 + 0.09, -1.9], [x1 - 0.09, -4.9]]: k.bar(Vector3(q[0], 0, q[1]), Vector3(q[0], 9.0, q[1]), 0.11)
	var low := 99.0; for h: Dictionary in ring.houses: if h.side == g.side and absf(absf(h.x - g.x) - (h.w + w) * 0.5) < 0.2: low = minf(low, h.roof)
	for n in 3:
		var z := -1.2 - n * 2.6; var y := minf(4.6, low - 0.8); var last := Vector3(x0, y, z); if -z > d - 0.4: continue
		for i in range(1, 9): var u := i / 8.0; var p := Vector3(lerpf(x0, x1, u), y - sin(u * PI) * 0.42, z + sin(u * 9.0) * 0.05); k.use(S.METAL, S.OWN, Color(0.02, 0.02, 0.02)); k.bar(last, p, 0.012); last = p; if i < 8: k.use(S.LAMP, S.OWN, Color(1.0, 0.78, 0.42), 1.1); k.ball(p + Vector3.DOWN * 0.07, 0.045, 6)
	var o := Vector3(x1 - 0.012, 0, -6.6); if d > 7.6: k.use(S.PAINT, S.OWN, Color(0.17, 0.25, 0.27)); k.block(o + Vector3(-0.03, 0.05, -0.48), o + Vector3(0, 2.1, 0.48), MuseKit.R); k.use(S.METAL, S.OWN, Color(0.5, 0.5, 0.5)); k.block(o + Vector3(-0.08, 0.98, 0.32), o + Vector3(-0.03, 1.10, 0.40)); k.use(S.METAL, S.OWN, IRON); k.block(o + Vector3(-0.36, 2.34, -0.13), o + Vector3(0, 2.40, 0.13)); k.use(S.LAMP, S.OWN, Color(1.0, 0.80, 0.50), 1.3); k.block(o + Vector3(-0.32, 2.29, -0.09), o + Vector3(-0.10, 2.34, 0.09))


static func dumpster(k: MuseKit, dice: RandomNumberGenerator) -> void:
	var tone: Color = [Color(0.07, 0.24, 0.17), Color(0.10, 0.20, 0.34), Color(0.33, 0.12, 0.07)][dice.randi_range(0, 2)]; k.use(S.SHUTTER, S.OWN, tone); k.quad(Vector3(-0.85, 0.16, 0.42), Vector3(0.85, 0.16, 0.42), Vector3(0.92, 1.10, 0.60), Vector3(-0.92, 1.10, 0.60)); k.quad(Vector3(0.85, 0.16, -0.50), Vector3(-0.85, 0.16, -0.50), Vector3(-0.92, 1.32, -0.55), Vector3(0.92, 1.32, -0.55)); k.use(S.METAL, S.OWN, tone)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * 0.85, 0.16, 0.42); var b := Vector3(s * 0.85, 0.16, -0.50); var c := Vector3(s * 0.92, 1.32, -0.55); var e := Vector3(s * 0.92, 1.10, 0.60)
		if s > 0.0: k.quad(a, b, c, e)
		else: k.quad(b, a, e, c)
	k.use(S.METAL, S.OWN, tone.darkened(0.25)); for y: float in [0.5, 0.92]: k.bar(Vector3(-0.90, y, 0.50 + y * 0.08), Vector3(0.90, y, 0.50 + y * 0.08), 0.05)
	k.use(S.PAINT, S.OWN, Color(0.05, 0.05, 0.055)); for q: Array in [[-0.94, -0.01, 0.03], [0.01, 0.94, 0.16]]: k.bar(Vector3((q[0] + q[1]) * 0.5, 1.34 + q[2], -0.55), Vector3((q[0] + q[1]) * 0.5, 1.12 + q[2] * 0.3, 0.63), q[1] - q[0], 0.035)
	k.use(S.METAL, S.OWN, Color(0.03, 0.03, 0.03)); for x: float in [-0.7, 0.7]: for z: float in [-0.35, 0.32]: k.block(Vector3(x - 0.03, 0, z - 0.08), Vector3(x + 0.03, 0.16, z + 0.08))
	k.hard(Vector3(-0.92, 0, -0.55), Vector3(0.92, 1.25, 0.60))
