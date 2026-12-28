class_name MuseBlock extends Node3D
## One plot of the city: a tower with the houses round it, or a handful of houses, wall to wall along the streets, and the yard behind them.
## Near by, every front is a copy of one of those in the store (MuseFronts, MuseShops) in colours of its own. Further off all fronts of the plot are one single plain piece (`far`),
## and the engine shows either that or the others, never both: they hang on it as their visibility parent.
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
const STREET := MuseCityConfig.WALK_Y		# the pavement
const FAR := 92.0				# from the middle of the plot to the camera
const REACH := { "paris_streetlight_01b_1": 190.0, "streetlight_flowers_group_1": 75.0, "paris_trashcan_01a_1": 85.0, "flowers_bistro_1": 60.0 }		# how far away one still sees them
const INK := Color(0.055, 0.058, 0.062)
const FLANKS := [Color(0.50, 0.35, 0.28), Color(0.42, 0.32, 0.27), Color(0.60, 0.52, 0.43), Color(0.35, 0.29, 0.26), Color(0.64, 0.60, 0.54), Color(0.46, 0.41, 0.37), Color(0.55, 0.43, 0.35)]		# the cheaper brick of the walls that nobody was meant to see
static var _store := {}			# key -> { kit, mesh }
static var _sides := {}			# lot -> how high its roof is, and how long its wall to the left and to the right
var plan: Dictionary			# of MuseCityPlan.plots
var ring: Dictionary			# of MuseCityPlan.houses
var ground: MuseKit				# roofs, backs, walls between neighbours: always there
var small: MuseKit				# pipes, sills, back doors and lamps in the yard and in the alleys: near by only
var plain: MuseKit				# all fronts, for the distance
var tower: MuseKit				# the tower in the middle: its ledges and its roof
var walls: MuseTowers.Walls		# and its glass and stone
var sets := {}					# and what comes from the packs: "pack/asset" -> where
var slots: Array[Dictionary] = []	# shop windows: where, how large, whose
var solid: StaticBody3D
static var noting := false			# tools/city_dress/houses.gd wants to know what is where on the walls and the roofs
var notes := { "bare": [], "back": [], "roof": [] }


static func forget() -> void: _store.clear(); _sides.clear()
static func make(b: Dictionary, turns: Dictionary) -> MuseBlock:
	var m := MuseBlock.new(); m.plan = b; m.ring = MuseCityPlan.houses(b, turns)
	for h: Dictionary in m.ring.houses:
		var p: PackedVector2Array = h.poly; var f: int = h.fronts.size(); var c := p.size(); _sides[h.id] = { "roof": h.roof, "left": p[c - 1].distance_to(p[0]), "right": p[f].distance_to(p[(f + 1) % c]) }
	return m


# ---- the store -----------------------------------------------------------------------------------------------------------
static func _lay(key: Array) -> MuseKit: return MuseFronts.lay(key[1], key[2], key[3], key[4], false) if key[0] == "upper" else MuseShops.lay(key[1], key[2], key[3], key[4], key[5], false)


## Lays everything that these plots will need: every front once, and what is behind it.
## One after the other: when two threads run the same line with undeclared types for the very first time at the same moment, Godot 4.8 can crash. That happened twice in some 2,500 starts, always here, and it would save half a second.
static func stock(blocks: Array[MuseBlock]) -> void:
	var keys := {}; for b in blocks: for f in b.fronts(): keys[f.upper] = true; keys[f.shop] = true
	var todo: Array = keys.keys().filter(func(k: Array) -> bool: return not _store.has(k)); var out: Array[MuseKit] = []; out.resize(todo.size())
	for i in todo.size(): out[i] = _lay(todo[i])
	for i in todo.size(): _store[todo[i]] = { "kit": out[i], "mesh": out[i].mesh() }
	for b in blocks: b.lay()


## Every front of the plot: { house, at, w, upper, shop }. at takes it to its place, and makes it as wide as the lot is.
func fronts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h: Dictionary in ring.houses: for f: Dictionary in h.fronts:
		var at: Transform3D = f.at; at.basis = at.basis * Basis.from_scale(Vector3(f.real / f.w, 1.0, 1.0)); out.append({ "house": h, "at": at, "w": f.w, "upper": ["upper", h.design, f.w, h.floors, f.ends], "shop": ["shop", h.ground, f.w, f.ends, f.door, h.awning] })
	return out


# ---- laying, away from the tree ------------------------------------------------------------------------------------------
func lay() -> void:
	ground = MuseKit.new(); small = MuseKit.new(); plain = MuseKit.new(); plain.far = true; for h: Dictionary in ring.houses: _house(ground, h)
	if plan.tower: tower = MuseKit.new(); walls = MuseTowers.Walls.new(); MuseTowers.lay(tower, walls, plan, sets)
	for f in fronts():		# what lies in the windows comes from DressCells (win_…, tools/city_dress/dress_town.py)
		var h: Dictionary = f.house; plain.own_paint = [h.wall, h.trim, h.wood, h.cloth]; plain.shop = h.sign; plain.number = 1 + int(h.own * 200.0); var at: Transform3D = f.at; var wide: float = f.w; plain.xf = at.scaled_local(Vector3(1.0 - 0.002 / wide, 1.0, 1.0)); var k: Array = f.shop		# a hair narrower: the plan counts in millimetres, and two neighbours must not lie in one another
		MuseShops.into(plain, k[1], k[2], k[3], k[4], k[5]); plain.own_paint = [h.wall, h.trim, h.sash, h.cloth]; MuseFronts.into(plain, h.design, f.w, h.floors, f.upper[4])


## What a house is besides its fronts: its walls to both sides as far as they show, its back, its roof, and all that people put on roofs.
func _note(what: String, q: Array, e: Transform3D) -> void:
	if noting: var w := Transform3D(Basis(Vector3.UP, plan.yaw), plan.at) * e; notes[what].append([snappedf(w.origin.x, 0.001), snappedf(w.origin.z, 0.001), snappedf(atan2(w.basis.z.x, w.basis.z.z), 0.0001)] + q)


func _house(k: MuseKit, h: Dictionary) -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = hash(["house", h.id]); var P: PackedVector2Array = h.poly; var many: int = h.fronts.size(); var c := P.size(); var roof: float = h.roof; var end: float = h.end; var kind: String = MuseFronts.DESIGNS[h.design].top; var flat := kind not in ["mansard", "eaves", "gable"]; var start: float = { "mansard": 0.85, "eaves": 1.6, "gable": 0.30 }.get(kind, 0.0)
	var wall: Color = h.wall; var brick: bool = MuseFronts.DESIGNS[h.design].wall in [S.BRICK, S.CLINKER, S.PAINT, S.PALE, S.GRAIN, S.BLOCKS]; var layer := S.BRICK if brick else S.STUCCO; var tone: Color = FLANKS[dice.randi_range(0, FLANKS.size() - 1)] if brick else wall.lerp(Color(0.62, 0.58, 0.52), 0.45); var rim := minf(end, h.top + 0.9); var high := roof if not flat else rim
	# its other walls: from the roof of the neighbour, or from the ground where there is a gap or a yard. They stand 5 mm within the outline: in an inner corner, where the house next door is deeper, a wall runs on
	# behind that of the neighbour, or daylight comes in between the two
	var far_right: bool = _sides.has(h.right) and _sides[h.right].left > P[many].distance_to(P[(many + 1) % c]) + 0.01; var far_left: bool = _sides.has(h.left) and _sides[h.left].right > P[c - 1].distance_to(P[0]) + 0.01
	for i in range(many, c):
		var a := P[i]; var d := P[(i + 1) % c] - a; var long := d.length(); if long < 0.05: continue
		d /= long; var e := Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), Vector3(a.x, 0, a.y)); var cover: Array[Vector3] = []		# from, to, how high
		if i == many and _sides.has(h.right): cover.append(Vector3(0.0, minf(_sides[h.right].left, long), _sides[h.right].roof))
		if i == c - 1 and _sides.has(h.left): cover.append(Vector3(maxf(long - float(_sides[h.left].right), cover[0].y if cover.size() else 0.0), long, _sides[h.left].roof))
		k.xf = e; small.xf = e; var x := 0.0; var flank := (i == many or i == c - 1) and c - many > 1
		for q in cover + ([Vector3(long, long, 0.0)] as Array[Vector3]):
			if q.x - x > 0.10: _back(k, h, x, q.x, high, layer, tone, flank, dice, TUCK if x > 0.0 or i == many + 1 and far_right else 0.0, TUCK if q.y > q.x or i == c - 2 and i > many and far_left else 0.0)
			if q.y - q.x > 0.02 and q.z < high - 0.05:
				k.use(layer, S.OWN, tone); k.face(Vector3(q.x, q.z - 0.02, -0.005), Vector3(q.y - q.x, 0, 0), Vector3(0, high - q.z + 0.02, 0), 0.85, 1.0)		# a hair behind the cheeks of the front, which lie in the same plane
				if high - q.z > 7.0 and q.y - q.x > 6.6: _note("bare", [(q.x + q.y) * 0.5, q.y - q.x, q.z, high, h.id], e)		# large enough for a painter (mural_…, tools/city_dress/furnish.py)
				elif high - q.z > 3.4 and q.y - q.x > 4.5 and dice.randf() < 0.85: _mural(k, h, (q.x + q.y) * 0.5, q.y - q.x, q.z + 1.0, high - 0.6, dice)
			x = maxf(x, q.y)
		if flat:		# a low wall along the roof, with a stone on top
			var t := 0.26; k.use(layer, S.OWN, tone); k.face(Vector3(long, roof, -t), Vector3(-long, 0, 0), Vector3(0, rim - roof, 0), 0.7, 1.0); k.use(S.SMOOTH, S.OWN, Color(0.62, 0.60, 0.56)); k.block(Vector3(0.0, rim, -t - 0.03), Vector3(long, rim + 0.07, 0.03)); k.hard(Vector3(0, roof, -t), Vector3(long, rim + 0.07, 0))
	small.xf = Transform3D()
	# the roof
	k.xf = Transform3D(); var body := P; var under := P; var over := P
	for f: Dictionary in h.fronts: var o := Vector2(f.at.origin.x, f.at.origin.z); var n := Vector2(f.at.basis.z.x, f.at.basis.z.z); body = MuseCityPlan.behind(body, o, n, maxf(start, 1.5)); over = MuseCityPlan.behind(over, o, n, start); under = MuseCityPlan.behind(under, o, n, start + 0.02)
	k.use(S.DIRT if flat else S.TIN, S.OWN, Color(0.40, 0.385, 0.365) if flat else Color(0.33, 0.36, 0.38)); k.plate(over, roof + (0.0 if flat else 0.009)); k.hull(body, 0.0 if not h.has("inside") else MuseFronts.HALL, roof); if start < 1.5: k.hull(under, MuseFronts.HALL, roof)
	if h.has("inside"): _room(k, h)
	if flat:
		var t := 0.26; var fr := end - 0.02
		for f: Dictionary in h.fronts: var w: float = f.real; k.xf = f.at; k.use(layer, S.OWN, tone); k.face(Vector3(w * 0.5, roof, -t), Vector3(-w, 0, 0), Vector3(0, fr - roof, 0), 0.7, 1.0); k.use(S.SMOOTH, S.OWN, Color(0.62, 0.60, 0.56)); k.face(Vector3(-w * 0.5, fr, 0), Vector3(w, 0, 0), Vector3(0, 0, -t))
	# room for what stands up there: the largest square place behind its first front
	var at: Transform3D = h.fronts[0].at; var back := at.affine_inverse(); var Q := PackedVector2Array(); for p in P: var q := back * Vector3(p.x, 0, p.y); Q.append(Vector2(q.x, q.z))
	var z1 := -start - (0.6 if flat else 0.4); var best := 0.0; var room := Vector3.ZERO
	for n in 6:
		var z0 := z1 - (float(h.depth) - 1.0) * (1.0 - n * 0.13); var r0 := _chord(Q, z0); var r1 := _chord(Q, z1); var lo := maxf(r0.x, r1.x) + 0.5; var hi := minf(r0.y, r1.y) - 0.5; var size := (hi - lo) * (z1 - z0)
		if hi - lo > 1.6 and z1 - z0 > 1.6 and size > best: best = size; room = Vector3(lo, hi, z0)
	if best > 0.0: k.xf = at; _on_the_roof(k, h, room.x, room.y, room.z, z1, roof, flat, dice)
	k.xf = Transform3D()


## A shop one can walk into: solid is its floor, its ceiling, and what is round the room.
func _room(k: MuseKit, h: Dictionary) -> void:
	var P: PackedVector2Array = h.poly; var f: Dictionary = h.fronts[0]; var at: Transform3D = f.at; var o := Vector2(at.origin.x, at.origin.z); var n := Vector2(at.basis.z.x, at.basis.z.z); var r := Vector2(at.basis.x.x, at.basis.x.z); var wide: float = f.real; var deep: float = h.deep; var side := wide * 0.5 - MuseCityPlan.CHEEK
	k.hull(P, -0.40, 0.0); k.hull(P, MuseCityPlan.ROOM, MuseFronts.HALL); k.hull(MuseCityPlan.behind(P, o, n, deep), 0.0, MuseCityPlan.ROOM)
	k.hull(MuseCityPlan.behind(P, o - r * side, r, 0.0), 0.0, MuseCityPlan.ROOM); k.hull(MuseCityPlan.behind(P, o + r * side, -r, 0.0), 0.0, MuseCityPlan.ROOM)


## From where to where one gets in an outline on the line y = z.
static func _chord(p: PackedVector2Array, z: float) -> Vector2:
	var lo := 1e9; var hi := -1e9
	for i in p.size():
		var a := p[i]; var b := p[(i + 1) % p.size()]; if (a.y < z) == (b.y < z): continue
		var x := lerpf(a.x, b.x, (z - a.y) / (b.y - a.y)); lo = minf(lo, x); hi = maxf(hi, x)
	return Vector2(lo, hi)


## A wall that was never meant to be looked at, on to a yard or an alley: other windows, a door for the bins, pipes, and whatever hums. In the frame of that wall.
## more0, more1: how far it runs on at its ends, behind the wall of the house next door.
const TUCK := 0.03
func _back(k: MuseKit, h: Dictionary, x0: float, x1: float, high: float, layer: int, tone: Color, flank: bool, dice: RandomNumberGenerator, more0 := 0.0, more1 := 0.0) -> void:
	k.use(layer, S.OWN, tone); k.face(Vector3(x0 - more0, -0.05, -0.005), Vector3(x1 - x0 + more0 + more1, 0, 0), Vector3(0, minf(1.2, high), 0), 0.62, 0.9); k.face(Vector3(x0 - more0, 1.15, -0.005), Vector3(x1 - x0 + more0 + more1, 0, 0), Vector3(0, high - 1.15, 0), 0.9, 1.0); var w := x1 - x0; if w < 1.5: return
	var n := maxi(int((w - 0.3) / (3.1 if flank else 2.35)), 1); var step := w / n; var fh: float = MuseFronts.DESIGNS[h.design].fh; var y := small; var frame: Color = [Color(0.80, 0.78, 0.72), Color(0.20, 0.27, 0.25), Color(0.42, 0.38, 0.33), Color(0.16, 0.17, 0.19)][dice.randi_range(0, 3)]; var stone := Color(0.60, 0.575, 0.53); var door := dice.randi_range(0, n - 1) if not flank or dice.randf() < 0.4 else -1; var ww := minf(1.05, step - 0.5); var pipe := x0 + 0.22 if dice.randf() < 0.5 else x1 - 0.22; var panes := []
	for f in range(-1, int(h.floors)):
		var foot := 0.0 if f < 0 else MuseFronts.HALL + f * fh; if foot + 2.2 > high: break
		for i in n:
			var cx := x0 + step * (i + 0.5); var tiny := dice.randf() < 0.22
			if f < 0 and i == door:		# steel, dented, with a lamp over it and a step before it
				var dw := minf(1.02, step - 0.3); k.use(S.PAINT, S.OWN, [Color(0.17, 0.25, 0.27), Color(0.33, 0.13, 0.09), Color(0.30, 0.31, 0.30), Color(0.12, 0.22, 0.16)][dice.randi_range(0, 3)]); k.block(Vector3(cx - dw * 0.5, 0.10, 0.0), Vector3(cx + dw * 0.5, 2.20, 0.045), MuseKit.K); y.use(S.METAL, S.OWN, INK); y.block(Vector3(cx - dw * 0.5 - 0.07, 0.10, 0.0), Vector3(cx - dw * 0.5, 2.28, 0.08), MuseKit.K); y.block(Vector3(cx + dw * 0.5, 0.10, 0.0), Vector3(cx + dw * 0.5 + 0.07, 2.28, 0.08), MuseKit.K); y.block(Vector3(cx - dw * 0.5, 2.20, 0.0), Vector3(cx + dw * 0.5, 2.28, 0.08), MuseKit.K)
				y.use(S.METAL, S.OWN, Color(0.55, 0.55, 0.53)); y.block(Vector3(cx + dw * 0.34, 1.02, 0.045), Vector3(cx + dw * 0.40, 1.14, 0.12)); y.block(Vector3(cx - dw * 0.44, 0.16, 0.045), Vector3(cx + dw * 0.44, 0.42, 0.052), MuseKit.K); k.use(S.SMOOTH, S.OWN, stone.darkened(0.2)); k.block(Vector3(cx - 0.75, -0.05, 0.0), Vector3(cx + 0.75, 0.10, 0.55), MuseKit.K | MuseKit.U); k.hard(Vector3(cx - 0.75, -0.05, 0.0), Vector3(cx + 0.75, 0.10, 0.55))
				y.use(S.METAL, S.OWN, INK); y.block(Vector3(cx - 0.16, 2.56, 0.0), Vector3(cx + 0.16, 2.62, 0.40)); y.use(S.LAMP, S.OWN, Color(1.0, 0.76, 0.46), 1.3); y.block(Vector3(cx - 0.12, 2.50, 0.10), Vector3(cx + 0.12, 2.56, 0.36)); continue
			if dice.randf() < (0.35 if flank else 0.14) or ww < 0.4: continue
			var tall := 0.75 if f < 0 or tiny else minf(1.65, fh - 1.35); var wide := ww * (0.62 if tiny else 1.0); var low := foot + (2.35 if f < 0 else 1.55 if tiny else 0.95); if low + tall + 0.2 > high: continue
			if dice.randf() < 0.07: k.use(layer, S.OWN, tone.darkened(0.30)); k.face(Vector3(cx - wide * 0.5, low, 0.003), Vector3(wide, 0, 0), Vector3(0, tall, 0)); continue		# bricked up
			panes.append([snappedf(cx, 0.01), snappedf(low, 0.01), snappedf(wide, 0.01), snappedf(tall, 0.01)]); var who := dice.randi_range(1, 250); var own := dice.randi_range(1, 250); var cool := f >= 0 and dice.randf() < 0.10
			if _hidden(k, h, cx, low, wide): continue
			k.pane(cx, low + tall * 0.5, wide, tall, 0.004, who, own); y.use(S.SMOOTH, S.OWN, stone); y.block(Vector3(cx - wide * 0.5 - 0.10, low - 0.13, 0.0), Vector3(cx + wide * 0.5 + 0.10, low - 0.03, 0.14), MuseKit.K); y.face(Vector3(cx - wide * 0.5 - 0.08, low + tall + 0.03, 0.02), Vector3(wide + 0.16, 0, 0), Vector3(0, 0.20, 0))
			y.use(S.PAINT, S.OWN, frame); for q: Array in [[-1.0, 0.0], [1.0, 0.0]]: var o: float = cx + q[0] * wide * 0.5; y.block(Vector3(o - 0.035, low - 0.03, 0.0), Vector3(o + 0.035, low + tall + 0.03, 0.055), MuseKit.K)
			y.block(Vector3(cx - wide * 0.5, low - 0.03, 0.0), Vector3(cx + wide * 0.5, low + 0.035, 0.055), MuseKit.K); y.block(Vector3(cx - wide * 0.5, low + tall - 0.035, 0.0), Vector3(cx + wide * 0.5, low + tall + 0.03, 0.055), MuseKit.K); y.face(Vector3(cx - wide * 0.5, low + tall * 0.52, 0.03), Vector3(wide, 0, 0), Vector3(0, 0.055, 0)); if not tiny: y.face(Vector3(cx - 0.018, low, 0.026), Vector3(0.036, 0, 0), Vector3(0, tall, 0))
			if f < 0: y.use(S.METAL, S.OWN, INK); for j in 6: var bx := cx - wide * 0.5 + wide * (j + 0.5) / 6.0; y.bar(Vector3(bx, low - 0.02, 0.09), Vector3(bx, low + tall + 0.02, 0.09), 0.022)
			elif cool: MuseFronts._cooler(y, cx, low, wide)
	MuseFronts._pipe(y, pipe, 0.0, high - 0.1)
	_note("back", [snappedf(x0, 0.01), snappedf(x1, 0.01), snappedf(high, 0.01), flank, snappedf(x0 + step * (door + 0.5), 0.01) if door >= 0 else null, snappedf(pipe, 0.01), panes, h.id], k.xf)


## Whether another house of the plot stands right before a window of this wall. In the inner corners of a yard two houses would have their windows in one another.
func _hidden(k: MuseKit, h: Dictionary, x: float, low: float, wide: float) -> bool:
	var own: int = h.id
	for o: Dictionary in ring.houses:
		var id: int = o.id; var end: float = o.end; if id == own or low > end: continue
		var p: PackedVector2Array = o.poly; for s: float in [-0.5, 0.0, 0.5]: var q := k.xf * Vector3(x + s * (wide + 0.2), 0.0, 0.15); if Geometry2D.is_point_in_polygon(Vector2(q.x, q.z), p): return true
	return false


## Painted on the bare wall above the neighbour's roof: a picture as high as a floor, or the name of the shop in long letters. In the frame of that wall.
func _mural(k: MuseKit, h: Dictionary, x: float, d: float, low: float, high: float, dice: RandomNumberGenerator) -> void:
	var tall := high - low; var size := minf(minf(tall, d - 1.2), 5.2); var name_ := tall < 3.2 or dice.randf() < 0.35; k.shop = h.sign if name_ or dice.randf() < 0.5 else dice.randi_range(0, MuseTrades.ALL.size() - 1); k.ao = 0.80
	var w := minf(d - 1.0, 7.5) if name_ else size; var up := w / 6.02 if name_ else size; var y := low + (tall - up) * 0.62; var piece := MuseShops.SIGN if name_ else MuseShops.BILL if dice.randf() < 0.7 else MuseShops.ICON
	if tall > up: k.board(Vector3(x - w * 0.5, y, 0.012), Vector3(w, 0, 0), Vector3(0, up, 0), piece, 0.0)
	k.shop = -1; k.ao = 1.0


func _on_the_roof(k: MuseKit, h: Dictionary, x0: float, x1: float, z0: float, z1: float, y: float, flat: bool, dice: RandomNumberGenerator) -> void:
	var w := x1 - x0; var d := z1 - z0; if w < 1.6 or d < 1.6: return
	if h.design in ["walkup", "clinker", "palais", "gable", "store", "plaster", "college"]:		# chimneys with pots, against the wall of the neighbour
		var x := x0 - 0.12 if dice.randf() < 0.5 else x1 - 0.78; var z := z0 + d * 0.35; var tall := 1.35 if flat else 1.1; var n := 2 + dice.randi_range(0, 2); k.use(S.BRICK, S.OWN, Color(0.50, 0.30, 0.23)); k.block(Vector3(x, y, z), Vector3(x + 0.9, y + tall, z + n * 0.46), MuseKit.U); k.use(S.SMOOTH, S.OWN, Color(0.55, 0.53, 0.49)); k.block(Vector3(x - 0.07, y + tall, z - 0.07), Vector3(x + 0.97, y + tall + 0.12, z + n * 0.46 + 0.07)); k.hard(Vector3(x, y, z), Vector3(x + 0.9, y + tall + 0.12, z + n * 0.46))
		for i in n: k.use(S.SMOOTH, S.OWN, Color(0.66, 0.36, 0.24)); k.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.13, 0.30), Vector2(0.16, 0.34), Vector2(0.16, 0.42), Vector2(0.10, 0.42)]), Vector3(x + 0.45, y + tall + 0.12, z + 0.23 + i * 0.46), 8)
	_note("roof", [snappedf(x0, 0.01), snappedf(x1, 0.01), snappedf(z0, 0.01), snappedf(z1, 0.01), snappedf(y, 0.01), flat, h.design, h.id], k.xf)		# what else stands up there comes from tools/city_dress/furnish.py


# ---- in the tree ---------------------------------------------------------------------------------------------------------
func _instance(mesh: Mesh, at: Transform3D, parent: Node3D) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = mesh; m.transform = at; m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; parent.add_child(m); return m


func stand(gen: Node3D) -> void:
	name = "Plot" + String(plan.id); position = Vector3(plan.at.x, STREET, plan.at.z); rotation.y = plan.yaw; gen.add_child(self); solid = StaticBody3D.new(); solid.name = "Solid"; solid.collision_layer = 1; solid.collision_mask = 0; MuseKit.boxes(solid, ground.solid); MuseKit.prisms(solid, ground.hulls)
	var under := _instance(ground.mesh(), Transform3D(), self); under.name = "Ground"; under.set_instance_shader_parameter("own", float(plan.idx) * 0.137)
	var far := _instance(plain.mesh(), Transform3D(), self); far.name = "Far"; far.visibility_range_begin = FAR; far.visibility_range_begin_margin = 3.0; far.set_instance_shader_parameter("own", float(plan.idx) * 0.137)
	if plan.tower: var high := _instance(MuseTowers.mesh(tower, walls), Transform3D(), self); high.name = "Tower"; high.set_instance_shader_parameter("own", float(plan.idx) * 0.137); MuseKit.boxes(solid, tower.solid)
	_hides(); var near := Node3D.new(); near.name = "Fronts"; add_child(near); var cloth := StaticBody3D.new(); cloth.name = "Bouncy1"; cloth.collision_layer = 1 | CameraRig.EAVES; cloth.collision_mask = 0; cloth.set_meta("bounce", 1.0)
	var hoods := StaticBody3D.new(); hoods.name = "Hoods"; hoods.collision_layer = CameraRig.SCREENS | CameraRig.EAVES; hoods.collision_mask = 0
	for f in fronts():
		var h: Dictionary = f.house
		for part: String in ["shop", "upper"]:
			var q: Dictionary = _store[f[part]]; var m := _instance(q.mesh, f.at, near); m.visibility_parent = m.get_path_to(far); m.set_instance_shader_parameter("wall", h.wall); m.set_instance_shader_parameter("trim", h.trim); m.set_instance_shader_parameter("wood", h.wood if part == "shop" else h.sash); m.set_instance_shader_parameter("cloth", h.cloth); m.set_instance_shader_parameter("shop", float(h.sign)); m.set_instance_shader_parameter("own", h.own)
			var kit: MuseKit = q.kit; MuseKit.boxes(solid, kit.solid, f.at); MuseKit.boxes(cloth, kit.soft, f.at); MuseKit.boxes(hoods, kit.hoods, f.at)
			for s: Dictionary in kit.slots: slots.append({ "at": f.at * Transform3D(Basis(), s.at), "w": s.w, "d": s.d, "h": s.h, "trade": h.trade })
	for b: StaticBody3D in [cloth, hoods]:
		if b.get_shape_owners().size(): solid.add_child(b)
		else: b.free()
	if small.idx.size(): var yard := _instance(small.mesh(), Transform3D(), self); yard.name = "Yard"; yard.visibility_range_end = 105.0; yard.visibility_range_end_margin = 8.0; MuseKit.boxes(solid, small.solid)
	_packs()
	add_child(solid); ground = null; plain = null; small = null; tower = null; walls = null


## What comes from the packs.
func _packs() -> void:
	for what: String in sets:
		var q := what.split("/"); var mesh := Packs.mesh(q[0], q[1]); if mesh == null: push_error("not in the packs: " + what); continue
		var at: Array[Transform3D] = sets[what]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = at.size(); for i in at.size(): mm.set_instance_transform(i, at[i])
		var mi := MultiMeshInstance3D.new(); mi.name = q[1]; mi.multimesh = mm; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; mi.visibility_range_end = REACH.get(q[1], 230.0 if q[0] == "trees" else 80.0); mi.visibility_range_end_margin = 10.0; add_child(mi)


## What is behind the houses and the tower need not be drawn: bodies a little smaller than they are, for the engine's own test.
func _hides() -> void:
	var v := PackedVector3Array(); var idx := PackedInt32Array(); var bodies: Array = []		# outline, from, to
	if plan.tower:
		for t: Dictionary in MuseTowers.tiers(plan):
			var w: float = (t.r * 0.70 if t.has("r") else t.hw) - 0.2; var d: float = (t.r * 0.70 if t.has("r") else t.hd) - 0.2
			if w > 1.0 and d > 1.0: bodies.append([PackedVector2Array([Vector2(t.x - w, t.z + d), Vector2(t.x + w, t.z + d), Vector2(t.x + w, t.z - d), Vector2(t.x - w, t.z - d)]), t.y0 - 0.1, t.y1 - 0.4])
	for h: Dictionary in ring.houses:
		var p: PackedVector2Array = h.poly; for f: Dictionary in h.fronts: p = MuseCityPlan.behind(p, Vector2(f.at.origin.x, f.at.origin.z), Vector2(f.at.basis.z.x, f.at.basis.z.z), 1.55)		# the deepest entrance is 1.35 m: a camera in there must not stand inside the box, or everything outside of it is left out of the picture
		if p.size() > 2: bodies.append([p, 0.0 if not h.has("inside") else MuseFronts.HALL, h.top - 0.2])
	for q: Array in bodies:
		var p: PackedVector2Array = q[0]; var c := p.size(); var n := v.size(); for u in p: v.append(Vector3(u.x, q[1], u.y)); v.append(Vector3(u.x, q[2], u.y))
		for i in c: var j := (i + 1) % c; idx.append_array([n + i * 2, n + j * 2 + 1, n + j * 2, n + i * 2, n + i * 2 + 1, n + j * 2 + 1])
		for i in range(1, c - 1): idx.append_array([n + 1, n + i * 2 + 3, n + i * 2 + 1])
	var o := ArrayOccluder3D.new(); o.set_arrays(v, idx); var i := OccluderInstance3D.new(); i.name = "Hides"; i.occluder = o; i.set_meta("corners", bodies.map(func(q: Array) -> int: return (q[0] as PackedVector2Array).size())); add_child(i)
