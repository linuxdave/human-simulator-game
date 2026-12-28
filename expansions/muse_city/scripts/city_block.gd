class_name MuseBlock extends Node3D
## One block of the city: a pavement with a granite kerb, a ring of houses wall to wall round the tower in its middle, and what lies between them.
## Near by, every front is a copy of one of those in the store (MuseFronts, MuseShops) in colours of its own. Further off all fronts of the block are one single plain piece (`far`),
## and the engine shows either that or the others, never both: they hang on it as their visibility parent.
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
const STREET := MuseCityConfig.DECK_Y + 0.39		# the pavement
const FAR := 92.0				# from the middle of the block to the camera
const REACH := { "paris_streetlight_01b_1": 190.0, "streetlight_flowers_group_1": 75.0, "paris_trashcan_01a_1": 85.0, "flowers_bistro_1": 60.0 }		# how far away one still sees them
const ROUND := 2.5				# the corners of the pavement
const DIP := 0.075				# so far the kerb is let down where cars cross the pavement
const INK := Color(0.055, 0.058, 0.062)
const FLANKS := [Color(0.50, 0.35, 0.28), Color(0.42, 0.32, 0.27), Color(0.60, 0.52, 0.43), Color(0.35, 0.29, 0.26), Color(0.64, 0.60, 0.54), Color(0.46, 0.41, 0.37), Color(0.55, 0.43, 0.35)]		# the cheaper brick of the walls that nobody was meant to see
static var _store := {}			# key -> { kit, mesh }
var plan: Dictionary			# of MuseCityPlan.blocks
var ring: Dictionary			# of MuseCityPlan.houses
var ground: MuseKit				# pavement, roofs, walls between neighbours: always there
var plain: MuseKit				# all fronts, for the distance
var things: MuseKit				# what stands on the pavement: near by only
var goods: MuseKit				# what lies in the shop windows: from the other side of the street at most
var tower: MuseKit				# the tower in the middle: its ledges and its roof
var walls: MuseTowers.Walls		# and its glass and stone
var sets := {}					# and what comes from the packs: "pack/asset" -> where
var slots: Array[Dictionary] = []	# shop windows: where, how large, whose
var solid: StaticBody3D


static func forget() -> void: _store.clear()
static func make(b: Dictionary, turns: Dictionary) -> MuseBlock: var m := MuseBlock.new(); m.plan = b; m.ring = MuseCityPlan.houses(b, turns); return m


# ---- the store -----------------------------------------------------------------------------------------------------------
static func _upper_key(h: Dictionary, w: float, ends: Vector2) -> Array: return ["upper", h.design, w, h.floors, ends]
static func _shop_key(h: Dictionary, w: float, ends: Vector2, door: int, awning: String) -> Array: return ["shop", h.ground, w, ends, door, awning]


static func _lay(key: Array) -> MuseKit: return MuseFronts.lay(key[1], key[2], key[3], key[4], false) if key[0] == "upper" else MuseShops.lay(key[1], key[2], key[3], key[4], key[5], false)


## Lays everything that these blocks will need: every front once, and the ground of every block.
## One after the other: when two threads run the same line with undeclared types for the very first time at the same moment, Godot 4.8 can crash. That happened twice in some 2,500 starts, always here.
static func stock(blocks: Array[MuseBlock]) -> void:
	var keys := {}; for b in blocks: for f in b.fronts(): keys[f.upper] = true; keys[f.shop] = true
	var todo: Array = keys.keys().filter(func(k: Array) -> bool: return not _store.has(k)); var out: Array[MuseKit] = []; out.resize(todo.size())
	for i in todo.size(): out[i] = _lay(todo[i])
	for i in todo.size(): _store[todo[i]] = { "kit": out[i], "mesh": out[i].mesh() }
	for b in blocks: b.lay()


## Every front of the block: { house, at, w, upper, shop }
func fronts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h: Dictionary in ring.houses:
		var ends := Vector2.ZERO; if h.corner: ends = Vector2(1, 0) if h.x < 0.0 else Vector2(0, 1)
		var door: int = h.door; if h.corner: door = 1 if h.x < 0.0 else -1
		out.append({ "house": h, "at": MuseCityPlan.stand(h.side, h.x), "w": h.w, "upper": _upper_key(h, h.w, ends), "shop": _shop_key(h, h.w, ends, door, h.awning) })
		if h.corner:		# the same house round the corner: on the left of a side begins the next side to the west, on its right the next to the east
			var next: int = posmod(h.side + (1 if h.x > 0.0 else -1), 4); var x := -(MuseCityPlan.LINE.y - MuseCityPlan.CORNER.y * 0.5) if h.x > 0.0 else MuseCityPlan.LINE.y - MuseCityPlan.CORNER.y * 0.5; var e := Vector2(1, 0) if h.x > 0.0 else Vector2(0, 1)
			out.append({ "house": h, "at": MuseCityPlan.stand(next, x), "w": MuseCityPlan.CORNER.y, "upper": _upper_key(h, MuseCityPlan.CORNER.y, e), "shop": _shop_key(h, MuseCityPlan.CORNER.y, e, 2, h.awning) })
	return out


# ---- laying, away from the tree ------------------------------------------------------------------------------------------
func lay() -> void:
	ground = MuseKit.new(); plain = MuseKit.new(); plain.far = true; _pavement(ground); for h: Dictionary in ring.houses: _house(ground, h)
	for g: Dictionary in ring.gaps: _gap(ground, g)
	things = MuseKit.new(); MuseStreet.dress(things, plan, ring, sets)
	if plan.has("open"): return
	tower = MuseKit.new(); walls = MuseTowers.Walls.new(); MuseTowers.lay(tower, walls, plan, sets)
	goods = MuseKit.new(); var dice := RandomNumberGenerator.new(); dice.seed = hash(plan.id + "goods")
	for f in fronts():
		for q: Dictionary in (_store[f.shop].kit as MuseKit).slots:
			var mid: Vector3 = q.at; var wide: float = q.w; var c := -1.0 if f.shop[3].x > 0.5 else 1.0
			if f.shop[4] == 2 and wide > 1.6 and f.w * 0.5 - (c * mid.x + wide * 0.5) < 0.7: mid.x -= c * 0.30; wide -= 0.60		# on the corner lie the wares of the front already
			MuseGoods.fill(goods, f.at * Transform3D(Basis(), mid), wide, q.d, q.h, MuseTrades.ALL[f.house.trade][MuseTrades.GOODS], dice)
		var h: Dictionary = f.house; plain.own_paint = [h.wall, h.trim, h.wood, h.cloth]; plain.shop = h.trade; plain.number = 1 + int(h.own * 200.0); plain.xf = f.at; var k: Array = f.shop
		MuseShops.into(plain, k[1], k[2], k[3], k[4], k[5]); plain.own_paint = [h.wall, h.trim, h.sash, h.cloth]; MuseFronts.into(plain, h.design, f.w, h.floors, f.upper[4])


## Granite all round, a band of small stones where trees and lamps stand, and slabs to walk on.
func _pavement(k: MuseKit) -> void:
	var tones: Dictionary = { "downtown": Color(0.60, 0.585, 0.56), "skyglass": Color(0.57, 0.58, 0.59), "midtown": Color(0.56, 0.53, 0.50), "university": Color(0.62, 0.57, 0.49), "arts": Color(0.60, 0.50, 0.44), "market": Color(0.63, 0.55, 0.46), "garden": Color(0.58, 0.54, 0.48), "harbour": Color(0.50, 0.50, 0.50) }
	var edge := _round(0.0, plan.cut, plan.bay); var inner := _round(0.30, plan.cut, plan.bay); var band := _round(1.45, plan.cut, plan.bay); var n := edge.size(); var down := Vector3.DOWN; var kerb := Color(0.66, 0.655, 0.64)
	for i in n:
		var j := (i + 1) % n; var e0 := edge[i].lerp(inner[i], 0.03) + down * 0.018; var e1 := edge[j].lerp(inner[j], 0.03) + down * 0.018; var f0 := edge[i].lerp(inner[i], 0.12); var f1 := edge[j].lerp(inner[j], 0.12)
		k.use(S.ASHLAR, S.OWN, kerb); k.quad(edge[i] + down * 0.16, edge[j] + down * 0.16, e1, e0, 0.6, 1.0); k.quad(e0, e1, f1, f0); k.quad(f0, f1, inner[j], inner[i])
		k.use(S.SETTS, S.OWN, Color(0.44, 0.43, 0.42)); k.quad(inner[i], inner[j], band[j], band[i])
	var tone: Color = tones[plan.district]; k.use(S.SETTS_ZIGZAG, S.OWN, tone); var a := MuseCityPlan.HALF - Vector2.ONE * 1.45; var r := ROUND - 1.45		# a frame of eight pieces round the houses
	var l := MuseCityPlan.LINE; var o: Vector2 = a - plan.cut; var strips := [[-a.x + r, l.y, o.x - r, o.y], [l.x, -a.y + r, o.x, o.y - r], [-a.x, -a.y + r, -l.x, o.y - r]]; strips.append_array([[-a.x + r, -a.y, -2.4, -l.y], [2.4, -a.y, o.x - r, -l.y]] if plan.bay else [[-a.x + r, -a.y, o.x - r, -l.y]])
	for q: Array in strips: k.face(Vector3(q[0], 0, q[3]), Vector3(q[2] - q[0], 0, 0), Vector3(0, 0, q[1] - q[3]))
	if plan.bay: k.use(S.SETTS, S.OWN, Color(0.30, 0.295, 0.29)); k.face(Vector3(-2.4, 0, -l.y), Vector3(4.8, 0, 0), Vector3(0, 0, l.y - a.y))		# here cars cross the pavement
	for c in 4:
		var sx := 1.0 if c in [0, 3] else -1.0; var sz := 1.0 if c < 2 else -1.0; var m := Vector3(o.x - r if sx > 0.0 else r - a.x, 0, o.y - r if sz > 0.0 else r - a.y); var seg := 5
		for i in seg:
			var u := PI * 0.5 * i / seg; var v := PI * 0.5 * (i + 1) / seg; var p := m + Vector3(cos(u) * sx, 0, sin(u) * sz) * r; var q := m + Vector3(cos(v) * sx, 0, sin(v) * sz) * r
			if sx * sz > 0.0: k.quad(m, q, p, p)
			else: k.quad(m, p, q, q)
	var h := MuseCityPlan.HALF; var e: Vector2 = h - plan.cut
	if plan.has("open"):		# only a frame, with a stone along its inner edge: one steps down on to the old paving of the deck
		for s: float in [-1.0, 1.0]: k.hard(Vector3(ROUND - h.x, -0.60, s * l.y), Vector3(h.x - ROUND, 0.0, s * h.y)); k.hard(Vector3(s * l.x, -0.60, ROUND - h.y), Vector3(s * h.x, 0.0, h.y - ROUND))
		for side in 4: var long := l.x if side % 2 == 0 else l.y; var out := l.y if side % 2 == 0 else l.x; k.xf = Transform3D(MuseCityPlan.turned(side), Vector3.ZERO); k.use(S.ASHLAR, S.OWN, kerb); k.quad(Vector3(long, -0.16, out), Vector3(-long, -0.16, out), Vector3(-long, 0.012, out), Vector3(long, 0.012, out), 0.7, 1.0); k.quad(Vector3(-long - 0.24, 0.012, out + 0.24), Vector3(long + 0.24, 0.012, out + 0.24), Vector3(long, 0.012, out), Vector3(-long, 0.012, out))
		k.xf = Transform3D(); return
	k.hard(Vector3(-h.x, -0.60, ROUND - h.y), Vector3(e.x, 0.0, e.y - ROUND)); k.hard(Vector3(ROUND - h.x, -0.60, e.y - ROUND), Vector3(e.x - ROUND, 0.0, e.y))
	if not plan.bay: k.hard(Vector3(ROUND - h.x, -0.60, -h.y), Vector3(e.x - ROUND, 0.0, ROUND - h.y)); return
	k.hard(Vector3(ROUND - h.x, -0.60, -h.y), Vector3(-2.4, 0.0, ROUND - h.y)); k.hard(Vector3(2.4, -0.60, -h.y), Vector3(e.x - ROUND, 0.0, ROUND - h.y)); k.hard(Vector3(-2.4, -0.60, 1.45 - h.y), Vector3(2.4, 0.0, ROUND - h.y)); k.hard_at(Transform3D(Basis(Vector3.RIGHT, -atan2(DIP, 1.45)), Vector3(0, -DIP * 0.5 - 0.10, 0.725 - h.y)), Vector3(4.8, 0.20, 1.45))


## The outline of the pavement, so far in from the kerb: against the clock as seen from above. In front of a parking bay the kerb goes down to the road.
static func _round(inset: float, cut := Vector2.ZERO, bay := false) -> PackedVector3Array:
	var out := PackedVector3Array(); var r := ROUND - inset; var seg := 6; var low := -DIP * clampf(1.0 - inset / 1.45, 0.0, 1.0)
	for c in 4:
		var m := _corner(c, cut); var from := [0.0, PI * 0.5, PI, PI * 1.5][c] as float
		for i in seg + 1: var a := from + PI * 0.5 * i / seg; out.append(m + Vector3(cos(a), 0, -sin(a)) * r)
		if bay and c == 0:
			for q: Array in [[2.9, 0.0], [2.4, low], [-2.4, low], [-2.9, 0.0]]: out.append(Vector3(q[0], q[1], -MuseCityPlan.HALF.y + inset))
	return out


## The middle of each of its four round corners.
static func _corner(c: int, cut: Vector2) -> Vector3:
	return Vector3([MuseCityPlan.HALF.x - cut.x - ROUND, ROUND - MuseCityPlan.HALF.x, ROUND - MuseCityPlan.HALF.x, MuseCityPlan.HALF.x - cut.x - ROUND][c], 0, [ROUND - MuseCityPlan.HALF.y, ROUND - MuseCityPlan.HALF.y, MuseCityPlan.HALF.y - cut.y - ROUND, MuseCityPlan.HALF.y - cut.y - ROUND][c])


## What a house is besides its fronts: its walls to both sides as far as they show, its roof, and all that people put on roofs.
func _house(k: MuseKit, h: Dictionary) -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = hash([plan.id, h.side, h.x, "roof"]); var at := MuseCityPlan.stand(h.side, h.x); k.xf = at; var w: float = h.w; var x0 := -w * 0.5; var x1 := w * 0.5; var d: float = h.depth; var roof: float = h.roof; var end: float = h.end; var kind: String = MuseFronts.DESIGNS[h.design].top; var flat := kind not in ["mansard", "eaves", "gable"]; var start: float = { "mansard": -0.85, "eaves": -1.6, "gable": -0.30 }.get(kind, 0.0)
	var wall: Color = h.wall; var brick: bool = MuseFronts.DESIGNS[h.design].wall in [S.BRICK, S.CLINKER, S.PAINT, S.PALE, S.GRAIN, S.BLOCKS]; var layer := S.BRICK if brick else S.STUCCO; var side_tone: Color = FLANKS[dice.randi_range(0, FLANKS.size() - 1)] if brick else wall.lerp(Color(0.62, 0.58, 0.52), 0.45); var c0: bool = h.corner and h.x < 0.0; var c1: bool = h.corner and h.x > 0.0
	# its flanks: from the roof of the neighbour, or from the ground where there is a gap
	for s: int in [-1, 1]:
		if c0 and s < 0 or c1 and s > 0: continue
		var low := _beside(h, s); var x := x0 if s < 0 else x1; var high := roof if not flat else minf(end, h.top + 0.9)
		if low > high - 0.05: continue
		k.use(layer, S.OWN, side_tone); var foot := low - 0.02; if s < 0: k.face(Vector3(x + 0.005, foot, -d), Vector3(0, 0, d), Vector3(0, high - foot, 0), 0.85, 1.0)		# a hair behind the cheeks of the front, which lie in the same plane
		else: k.face(Vector3(x - 0.005, foot, 0.0), Vector3(0, 0, -d), Vector3(0, high - foot, 0), 0.85, 1.0)
		if high - low > 3.4 and d > 4.5 and dice.randf() < 0.85: _mural(k, h, x, low + 1.0, high - 0.6, -d * 0.5, s, d, dice)
	k.use(layer, S.OWN, side_tone); if not h.corner: k.face(Vector3(x1, 0, -d), Vector3(-w, 0, 0), Vector3(0, roof, 0))		# its back, where the tower leaves some of it free
	# the roof
	k.use(S.DIRT if flat else S.TIN, S.OWN, Color(0.40, 0.385, 0.365) if flat else Color(0.33, 0.36, 0.38)); k.face(Vector3(x0, roof + (0.0 if flat else 0.009), start), Vector3(w, 0, 0), Vector3(0, 0, -d - start)); k.hard(Vector3(x0, 0, -d), Vector3(x1, roof, minf(start, -1.5) if start > -1.5 else start)); if start > -1.5: k.hard(Vector3(x0, MuseFronts.HALL, -1.5), Vector3(x1, roof, start - 0.02))
	if flat:		# a low wall round it, with a stone on top
		var t := 0.26; var rim := minf(end, h.top + 0.9); var fr := end - 0.02
		k.use(layer, S.OWN, side_tone); k.face(Vector3(x1, roof, -t), Vector3(-w, 0, 0), Vector3(0, fr - roof, 0), 0.7, 1.0); k.use(S.SMOOTH, S.OWN, Color(0.62, 0.60, 0.56)); k.face(Vector3(x0, fr, 0), Vector3(w, 0, 0), Vector3(0, 0, -t)); k.hard(Vector3(x0, roof, -t), Vector3(x1, fr, 0))
		for s: int in [-1, 1]:
			var a := x0 if s < 0 else x1 - t; k.use(layer, S.OWN, side_tone); var inside := a + t if s < 0 else a; k.face(Vector3(inside, roof, -t if s < 0 else -d), Vector3(0, 0, -d + t if s < 0 else d - t), Vector3(0, rim - roof, 0), 0.7, 1.0); k.use(S.SMOOTH, S.OWN, Color(0.62, 0.60, 0.56)); k.block(Vector3(a - 0.03, rim, -d), Vector3(a + t + 0.03, rim + 0.07, -t * 0.5)); k.hard(Vector3(a, roof, -d), Vector3(a + t, rim + 0.07, 0))
	_on_the_roof(k, h, x0 + 0.5, x1 - 0.5, -d + 0.4, start - (0.6 if flat else 0.4), roof, flat, dice); k.xf = Transform3D()


## How high the neighbour on this side reaches: 0 where there is a gap.
func _beside(h: Dictionary, s: int) -> float:
	var edge: float = h.x + s * h.w * 0.5
	for q: Dictionary in ring.houses:
		if q.side == h.side and absf(q.x - s * q.w * 0.5 - edge) < 0.1 and q != h: return q.roof
	if h.side in [MuseCityPlan.EAST, MuseCityPlan.WEST] and absf(absf(edge) - 7.0) < 0.1:		# next to it stands a house of the long side, on the corner
		var z := -edge if h.side == MuseCityPlan.EAST else edge; var side := MuseCityPlan.SOUTH if z > 0.0 else MuseCityPlan.NORTH; var right: bool = (h.side == MuseCityPlan.EAST) == (side == MuseCityPlan.SOUTH)
		for q: Dictionary in ring.houses: if q.side == side and q.corner and (q.x > 0.0) == right: return q.roof
	return 0.0


## An old advertisement on a bare wall, worn by the weather.
## Painted on the bare wall above the neighbour's roof: a picture as high as a floor, or the name of the shop in long letters.
func _mural(k: MuseKit, h: Dictionary, x: float, low: float, high: float, z: float, s: int, d: float, dice: RandomNumberGenerator) -> void:
	var tall := high - low; var size := minf(minf(tall, d - 1.2), 5.2); var name_ := tall < 3.2 or dice.randf() < 0.35; k.shop = h.trade if name_ or dice.randf() < 0.5 else dice.randi_range(0, MuseTrades.ALL.size() - 1); k.ao = 0.80; var o := x + s * 0.012
	var w := minf(d - 1.0, 7.5) if name_ else size; var up := w / 6.02 if name_ else size; var y := low + (tall - up) * 0.62; var piece := MuseShops.SIGN if name_ else MuseShops.BILL if dice.randf() < 0.7 else MuseShops.ICON
	if tall > up: k.board(Vector3(o, y, z + w * 0.5 * s), Vector3(0, 0, -w * s), Vector3(0, up, 0), piece, 0.0)
	k.shop = -1; k.ao = 1.0


func _on_the_roof(k: MuseKit, h: Dictionary, x0: float, x1: float, z0: float, z1: float, y: float, flat: bool, dice: RandomNumberGenerator) -> void:
	var w := x1 - x0; var d := z1 - z0; if w < 1.6 or d < 1.6: return
	if h.design in ["walkup", "clinker", "palais", "gable", "store", "plaster", "college"]:		# chimneys with pots, against the wall of the neighbour
		var x := x0 - 0.12 if dice.randf() < 0.5 else x1 - 0.78; var z := z0 + d * 0.35; var tall := 1.35 if flat else 1.1; var n := 2 + dice.randi_range(0, 2); k.use(S.BRICK, S.OWN, Color(0.50, 0.30, 0.23)); k.block(Vector3(x, y, z), Vector3(x + 0.9, y + tall, z + n * 0.46), MuseKit.U); k.use(S.SMOOTH, S.OWN, Color(0.55, 0.53, 0.49)); k.block(Vector3(x - 0.07, y + tall, z - 0.07), Vector3(x + 0.97, y + tall + 0.12, z + n * 0.46 + 0.07)); k.hard(Vector3(x, y, z), Vector3(x + 0.9, y + tall + 0.12, z + n * 0.46))
		for i in n: k.use(S.SMOOTH, S.OWN, Color(0.66, 0.36, 0.24)); k.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.13, 0.30), Vector2(0.16, 0.34), Vector2(0.16, 0.42), Vector2(0.10, 0.42)]), Vector3(x + 0.45, y + tall + 0.12, z + 0.23 + i * 0.46), 8)
	if not flat: return
	var what := dice.randi_range(0, 6); var c := Vector3((x0 + x1) * 0.5 + dice.randf_range(-0.2, 0.2) * w, y, (z0 + z1) * 0.5)
	if what in [0, 1] and w > 4.0 and plan.district in ["downtown", "midtown", "skyglass", "harbour"]:		# a water tank on four legs
		var r := 1.05; k.use(S.METAL, S.OWN, Color(0.16, 0.15, 0.14)); for sx: float in [-0.75, 0.75]: for sz: float in [-0.75, 0.75]: k.bar(c + Vector3(sx, 0, sz), c + Vector3(sx, 1.9, sz), 0.11)
		for sx: float in [-0.75, 0.75]: k.bar(c + Vector3(sx, 0.1, -0.75), c + Vector3(sx, 1.8, 0.75), 0.05); k.bar(c + Vector3(-0.75, 0.1, sx), c + Vector3(0.75, 1.8, sx), 0.05)
		k.use(S.PLANKS, S.OWN, Color(0.36, 0.25, 0.17), 0.0, true); k.lathe(PackedVector2Array([Vector2(0, 1.9), Vector2(r, 1.9), Vector2(r * 0.97, 4.2)]), c, 14); k.use(S.SLATE, S.OWN, Color(0.27, 0.25, 0.23)); k.lathe(PackedVector2Array([Vector2(r + 0.16, 4.15), Vector2(0.0, 5.05)]), c, 14); k.use(S.METAL, S.OWN, Color(0.20, 0.19, 0.18)); for q: float in [2.2, 2.8, 3.4, 3.95]: k.lathe(PackedVector2Array([Vector2(r + 0.012, q), Vector2(r + 0.02, q + 0.05)]), c, 14)
		k.hard(c + Vector3(-0.85, 0, -0.85), c + Vector3(0.85, 4.6, 0.85))
	elif what == 2 and w > 3.0:		# a skylight
		var a := Vector3(1.1, 0, 0.8); k.use(S.METAL, S.OWN, Color(0.30, 0.33, 0.34)); k.block(c - a, c + a + Vector3(0, 0.35, 0), MuseKit.U | MuseKit.T); var ridge := 1.0; k.use(S.FROST, S.OWN, Color(0.50, 0.60, 0.63), 0.5); k.quad(c + Vector3(-1.1, 0.35, 0.8), c + Vector3(1.1, 0.35, 0.8), c + Vector3(1.1, ridge, 0), c + Vector3(-1.1, ridge, 0)); k.quad(c + Vector3(1.1, 0.35, -0.8), c + Vector3(-1.1, 0.35, -0.8), c + Vector3(-1.1, ridge, 0), c + Vector3(1.1, ridge, 0)); k.quad(c + Vector3(1.1, 0.35, 0.8), c + Vector3(1.1, 0.35, -0.8), c + Vector3(1.1, ridge, 0), c + Vector3(1.1, ridge, 0)); k.quad(c + Vector3(-1.1, 0.35, -0.8), c + Vector3(-1.1, 0.35, 0.8), c + Vector3(-1.1, ridge, 0), c + Vector3(-1.1, ridge, 0)); k.hard(c - a, c + a + Vector3(0, 0.7, 0))
	elif what == 3 and w > 3.6 and d > 2.4:		# somebody's garden: beds, a parasol, two chairs
		k.use(S.PLANKS, S.OWN, Color(0.48, 0.36, 0.25)); k.block(c + Vector3(-1.6, 0, -1.1), c + Vector3(1.6, 0.06, 1.1), MuseKit.U)
		for s: float in [-1.0, 1.0]: k.use(S.GRAIN, S.OWN, Color(0.40, 0.28, 0.18)); k.block(c + Vector3(s * 1.55 - 0.22, 0.06, -1.0), c + Vector3(s * 1.55 + 0.22, 0.50, 1.0), MuseKit.U); MuseFronts._leaves(k, c + Vector3(s * 1.55 - 0.22, 0.45, -1.0), c + Vector3(s * 1.55 + 0.22, 0.95, 1.0), dice, 34); k.hard(c + Vector3(s * 1.55 - 0.22, 0, -1.0), c + Vector3(s * 1.55 + 0.22, 0.5, 1.0))
		var cloth := Color.from_hsv(dice.randf(), 0.55, 0.80); k.use(S.METAL, S.OWN, Color(0.7, 0.7, 0.7)); k.rod(c, 0.025, 2.2, 6); for i in 8: var a := TAU * i / 8.0; var b := TAU * (i + 1) / 8.0; var tone := cloth if i % 2 == 0 else Color(0.92, 0.90, 0.84); k.use(S.CLOTH, S.OWN, tone); var p := c + Vector3(cos(a) * 1.25, 1.85, sin(a) * 1.25); var q := c + Vector3(cos(b) * 1.25, 1.85, sin(b) * 1.25); k.quad(q, p, c + Vector3.UP * 2.25, c + Vector3.UP * 2.25); k.use(S.CLOTH, S.OWN, tone.darkened(0.45)); k.quad(p, q, c + Vector3.UP * 2.24, c + Vector3.UP * 2.24)
	elif what == 4:		# washing on a line
		var a := Vector3(x0 + 0.2, y, c.z); var b := Vector3(x1 - 0.2, y, c.z); k.use(S.METAL, S.OWN, Color(0.4, 0.4, 0.4)); for p: Vector3 in [a, b]: k.rod(p, 0.035, 1.95, 6); k.bar(p + Vector3(0, 1.85, -0.4), p + Vector3(0, 1.85, 0.4), 0.04)
		var n := int((b.x - a.x - 0.4) / 0.62)
		for i in n: var x := a.x + 0.35 + i * 0.62; var tall := dice.randf_range(0.55, 1.05); k.use(S.CLOTH, S.OWN, Color.from_hsv(dice.randf(), dice.randf_range(0.0, 0.55), 0.88)); var o := Vector3(x, y + 1.80 - tall, c.z + dice.randf_range(-0.05, 0.05)); k.quad(o, o + Vector3(0.52, 0, 0), Vector3(x + 0.52, y + 1.82, c.z), Vector3(x, y + 1.82, c.z)); k.quad(o + Vector3(0.52, 0, 0), o, Vector3(x, y + 1.82, c.z), Vector3(x + 0.52, y + 1.82, c.z))
		k.use(S.METAL, S.OWN, Color(0.75, 0.75, 0.72)); k.bar(a + Vector3.UP * 1.83, b + Vector3.UP * 1.83, 0.012)
	else:		# machines that cool the shop below, and a hut over the stairs
		for i in 1 + dice.randi_range(0, 1): var p := Vector3(x0 + 0.8 + i * 1.5, y, z1 - 0.8 - dice.randf() * 0.4); k.use(S.METAL, S.OWN, Color(0.62, 0.62, 0.60)); k.block(p + Vector3(-0.55, 0.12, -0.45), p + Vector3(0.55, 0.95, 0.45)); k.use(S.MESH, S.OWN, Color(0.20, 0.20, 0.20)); k.lathe(PackedVector2Array([Vector2(0.36, 0.96), Vector2(0.0, 0.965)]), p, 12); k.face(p + Vector3(-0.45, 0.2, 0.455), Vector3(0.9, 0, 0), Vector3(0, 0.65, 0)); k.hard(p + Vector3(-0.55, 0, -0.45), p + Vector3(0.55, 0.96, 0.45))
		if w > 5.0 and d > 3.6: var p := Vector3(x1 - 1.5, y, z0 + 1.4); k.use(S.BRICK, S.OWN, Color(0.52, 0.36, 0.29)); k.block(p + Vector3(-1.1, 0, -1.2), p + Vector3(1.1, 2.4, 1.2), MuseKit.U); k.use(S.TIN, S.OWN, Color(0.33, 0.36, 0.38)); k.block(p + Vector3(-1.25, 2.4, -1.35), p + Vector3(1.25, 2.52, 1.35)); k.use(S.PAINT, S.OWN, Color(0.20, 0.32, 0.30)); k.block(p + Vector3(-0.45, 0.05, 1.2), p + Vector3(0.45, 2.05, 1.24), MuseKit.K); k.hard(p + Vector3(-1.1, 0, -1.2), p + Vector3(1.1, 2.52, 1.2))


## The ground between two houses.
func _gap(k: MuseKit, g: Dictionary) -> void:
	k.xf = MuseCityPlan.stand(g.side, g.x); var w: float = g.w; var d: float = g.depth; var x0 := -w * 0.5; var stuff: int = { "alley": S.SETTS, "bay": S.DIRT }.get(g.kind, S.SETTS_BIG); if plan.kind == "courtyard_low" and g.side == MuseCityPlan.SOUTH: d = MuseCityPlan.LINE.y + plan.deep * 0.22
	k.use(stuff, S.OWN, Color(0.30, 0.30, 0.31) if g.kind == "bay" else Color(0.40, 0.39, 0.38)); k.face(Vector3(x0, 0.0, 0.0), Vector3(w, 0, 0), Vector3(0, 0, -d))
	if g.kind == "bay":		# room for one car, painted on the ground, and a shutter behind it
		var back := MuseCityPlan.LINE.y - MuseTraffic.BAY + 2.3; k.use(S.PAINT, S.OWN, Color(0.80, 0.79, 0.74)); for x: float in [-1.32, 1.32]: k.face(Vector3(x - 0.06, 0.005, -0.1), Vector3(0.12, 0, 0), Vector3(0, 0, -back + 0.1))
		k.face(Vector3(-1.38, 0.005, -back), Vector3(2.76, 0, 0), Vector3(0, 0, -0.12))
		k.use(S.PAINT, S.OWN, Color(0.62, 0.50, 0.08)); k.block(Vector3(-0.95, 0.0, -back - 0.28), Vector3(0.95, 0.11, -back - 0.14)); k.hard(Vector3(-0.95, 0.0, -back - 0.28), Vector3(0.95, 0.11, -back - 0.14))
		if d - back > 0.05:
			k.use(S.SHUTTER, S.OWN, Color(0.33, 0.36, 0.38)); k.face(Vector3(-1.7, 0, -d + 0.05), Vector3(3.4, 0, 0), Vector3(0, 2.9, 0), 0.7, 1.0); k.use(S.METAL, S.OWN, Color(0.12, 0.125, 0.13));
			for x: float in [-1.78, 1.70]: k.block(Vector3(x, 0, -d), Vector3(x + 0.08, 3.0, -d + 0.12))
			k.block(Vector3(-1.78, 2.9, -d), Vector3(1.78, 3.25, -d + 0.22)); k.use(S.LAMP, S.OWN, Color(1.0, 0.82, 0.55), 1.2); k.block(Vector3(-0.35, 3.06, -d + 0.22), Vector3(0.35, 3.14, -d + 0.30))
	k.xf = Transform3D()


# ---- in the tree ---------------------------------------------------------------------------------------------------------
func _instance(mesh: Mesh, at: Transform3D, parent: Node3D) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = mesh; m.transform = at; m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; parent.add_child(m); return m


func stand(gen: Node3D) -> void:
	name = "Block" + String(plan.id).replace(",", "_").replace("-", "m"); position = Vector3(plan.at.x, STREET, plan.at.z); gen.add_child(self); solid = StaticBody3D.new(); solid.name = "Solid"; solid.collision_layer = 1; solid.collision_mask = 0; MuseKit.boxes(solid, ground.solid)
	for c in 4: var r := CylinderShape3D.new(); r.radius = ROUND; r.height = 0.6; var o := solid.create_shape_owner(solid); solid.shape_owner_set_transform(o, Transform3D(Basis(), _corner(c, plan.cut) + Vector3.DOWN * 0.30)); solid.shape_owner_add_shape(o, r)
	var under := _instance(ground.mesh(), Transform3D(), self); under.name = "Ground"; under.set_instance_shader_parameter("own", float(plan.idx) * 0.137)
	if plan.has("open"): _small(); add_child(solid); ground = null; plain = null; things = null; return
	var far := _instance(plain.mesh(), Transform3D(), self); far.name = "Far"; far.visibility_range_begin = FAR; far.visibility_range_begin_margin = 3.0; far.set_instance_shader_parameter("own", float(plan.idx) * 0.137)
	var high := _instance(MuseTowers.mesh(tower, walls), Transform3D(), self); high.name = "Tower"; high.set_instance_shader_parameter("own", float(plan.idx) * 0.137); MuseKit.boxes(solid, tower.solid); _hides()
	var near := Node3D.new(); near.name = "Fronts"; add_child(near); var cloth := StaticBody3D.new(); cloth.name = "Bouncy1"; cloth.collision_layer = 1 | CameraRig.EAVES; cloth.collision_mask = 0; cloth.set_meta("bounce", 1.0)
	var hoods := StaticBody3D.new(); hoods.name = "Hoods"; hoods.collision_layer = CameraRig.SCREENS | CameraRig.EAVES; hoods.collision_mask = 0
	for f in fronts():
		var h: Dictionary = f.house
		for part: String in ["shop", "upper"]:
			var q: Dictionary = _store[f[part]]; var m := _instance(q.mesh, f.at, near); m.visibility_parent = m.get_path_to(far); m.set_instance_shader_parameter("wall", h.wall); m.set_instance_shader_parameter("trim", h.trim); m.set_instance_shader_parameter("wood", h.wood if part == "shop" else h.sash); m.set_instance_shader_parameter("cloth", h.cloth); m.set_instance_shader_parameter("shop", float(h.trade)); m.set_instance_shader_parameter("own", h.own)
			var kit: MuseKit = q.kit; MuseKit.boxes(solid, kit.solid, f.at); MuseKit.boxes(cloth, kit.soft, f.at); MuseKit.boxes(hoods, kit.hoods, f.at)
			for s: Dictionary in kit.slots: slots.append({ "at": f.at * Transform3D(Basis(), s.at), "w": s.w, "d": s.d, "h": s.h, "trade": h.trade })
	for b: StaticBody3D in [cloth, hoods]:
		if b.get_shape_owners().size(): solid.add_child(b)
		else: b.free()
	_small()
	if goods.idx.size(): var show := _instance(goods.mesh(), Transform3D(), self); show.name = "Goods"; show.visibility_range_end = 64.0; show.visibility_range_end_margin = 4.0; show.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(solid); ground = null; plain = null; things = null; goods = null; tower = null; walls = null


## What stands on its pavement, and what comes from the packs.
func _small() -> void:
	if things.idx.size(): var small := _instance(things.mesh(), Transform3D(), self); small.name = "Things"; small.visibility_range_end = 105.0; small.visibility_range_end_margin = 8.0; MuseKit.boxes(solid, things.solid)
	for what: String in sets:
		var q := what.split("/"); var mesh := Packs.mesh(q[0], q[1]); if mesh == null: push_error("not in the packs: " + what); continue
		var at: Array[Transform3D] = sets[what]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = at.size(); for i in at.size(): mm.set_instance_transform(i, at[i])
		var mi := MultiMeshInstance3D.new(); mi.name = q[1]; mi.multimesh = mm; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; mi.visibility_range_end = REACH.get(q[1], 230.0 if q[0] == "trees" else 80.0); mi.visibility_range_end_margin = 10.0; add_child(mi)


## What is behind the houses and the tower need not be drawn: boxes a little smaller than they are, for the engine's own test.
## At the front they begin behind the deepest doorway, which is 1.35 m. The camera can get in there, and from inside a box one saw nothing but the sea: no street, no houses, not even the player.
## And they end below the roof, not below the wall round it: whoever stood up there and looked up had the camera in the box as well.
const BEHIND_DOORS := 1.55
func _hides() -> void:
	var v := PackedVector3Array(); var idx := PackedInt32Array(); var boxes: Array[AABB] = []
	for t: Dictionary in MuseTowers.tiers(plan):
		var w: float = t.r * 0.70 if t.has("r") else t.hw; var d: float = t.r * 0.70 if t.has("r") else t.hd
		if w > 1.0 and d > 1.0: boxes.append(AABB(Vector3(t.x - w + 0.2, t.y0 - 0.1, t.z - d + 0.2), Vector3(w * 2.0 - 0.4, t.y1 - t.y0 - 0.3, d * 2.0 - 0.4)))
	for h: Dictionary in ring.houses:
		var t := MuseCityPlan.stand(h.side, h.x); var a := t * Vector3(-h.w * 0.5 + 0.1, 0.0, -h.depth + 0.1); var b := t * Vector3(h.w * 0.5 - 0.1, minf(h.end - 0.3, h.roof - 0.1), -BEHIND_DOORS); boxes.append(AABB(a, Vector3.ZERO).expand(b))
	for q in boxes:
		var n := v.size(); for c in 8: v.append(q.get_endpoint(c))
		for f: Array in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]: idx.append_array([n + f[0], n + f[1], n + f[2], n + f[0], n + f[2], n + f[3]])
	var o := ArrayOccluder3D.new(); o.set_arrays(v, idx); var i := OccluderInstance3D.new(); i.name = "Hides"; i.occluder = o; add_child(i)
