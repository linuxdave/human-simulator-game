class_name MuseTowers extends RefCounted
## The towers in the middle of the blocks, as one sees them. What one stands on and bumps into is as ever that of MuseBuildingFactory: the same steps, the same roofs, the same parapets.
## A wall is one face; its bays, its floors, the depth of its windows and what is behind and in the glass are in shaders/city_tower.gdshader. Ledges, crowns, roofs and what stands on them are laid (MuseKit).
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
enum { GLASS, PIERS, GRID, WINDOWS, BANDS, BALCONIES }
const BAY := [1.55, 3.1, 3.5, 2.5, 1.8, 4.2]
const STOREY := [3.9, 3.9, 3.8, 3.4, 3.8, 3.3]
const DOWN := -0.14				# their feet are that much below the pavement
## By district: make, stuff and colour of the walls, which glass, colour of ledges and crown
const LOOKS := {
	"downtown": [[PIERS, S.BLOCKS, "d9ccb2", 3, "cdbfa2"], [GRID, S.SMOOTH, "b0a698", 5, "bdb3a4"], [PIERS, S.BRICK, "a2614a", 2, "cbbb9e"], [BANDS, S.PALE, "b9654a", 5, "d8cbb4"], [PIERS, S.SMOOTH, "7d746a", 2, "a5916a"]],
	"skyglass": [[GLASS, S.METAL, "8a9094", 0, "b9bfc2"], [BANDS, S.PALE, "e4e4df", 4, "e4e4df"], [GLASS, S.METAL, "6b5a45", 2, "a58d66"], [GRID, S.PALE, "dcdcd8", 3, "dcdcd8"], [GLASS, S.METAL, "7d8a86", 1, "aeb8b4"], [GLASS, S.METAL, "5a626c", 4, "8e979f"]],
	"midtown": [[WINDOWS, S.CLINKER, "8c6a58", 5, "cfc2aa"], [PIERS, S.BRICK, "c08a62", 5, "d8cbb2"]],
	"university": [[WINDOWS, S.COURSED, "c9b996", 5, "ddd0b4"], [WINDOWS, S.BRICK, "a5573f", 5, "ddd2ba"]],
	"arts": [[GRID, S.BRICK, "93543f", 5, "5a5148"], [WINDOWS, S.BRICK, "c9bfae", 5, "8c8377"], [GRID, S.CLINKER, "6f5a50", 5, "3c3a38"]],
	"market": [[WINDOWS, S.BRICK, "b06a48", 5, "ddcfb0"], [WINDOWS, S.STUCCO, "dcc08c", 5, "efe2c6"]],
	"garden": [[BALCONIES, S.STUCCO, "e6d8bd", 1, "f0e6d2"], [BALCONIES, S.BRICK, "b57a5c", 1, "e6dac2"]],
	"harbour": [[BANDS, S.COURSED, "a9a79e", 1, "c9c7bd"], [GRID, S.CLINKER, "7a5648", 5, "b5a894"]],
}
const LEDGE := [Vector2(0.0, -0.55), Vector2(0.10, -0.50), Vector2(0.10, -0.20), Vector2(0.26, -0.06), Vector2(0.30, 0.10), Vector2(0.30, 0.18), Vector2(0.0, 0.24)]
const SMALL := [Vector2(0.0, -0.20), Vector2(0.14, -0.14), Vector2(0.14, 0.06), Vector2(0.0, 0.12)]
const TOP := [Vector2(0.0, -1.25), Vector2(0.14, -1.15), Vector2(0.14, -0.70), Vector2(0.34, -0.45), Vector2(0.46, -0.25), Vector2(0.46, 0.92), Vector2(0.52, 0.94), Vector2(0.52, 1.02), Vector2(0.0, 1.02)]


## The walls: one surface of MuseSkin.tower().
class Walls extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var size := PackedFloat32Array()
	var idx := PackedInt32Array()

	## o: lower left corner. how: make, stuff, colour, glass. x0: how far along the front it begins; bay, storey: 0 for the usual ones, so many that they end at the corner.
	func face(o: Vector3, r: Vector3, u: Vector3, how: Array, seed: float, bay := 0.0, storey := 0.0, x0 := 0.0) -> void:
		var i := v.size(); var w := r.length(); var h := u.length(); if w < 0.05 or h < 0.05: return
		var b := bay if bay > 0.0 else w / maxf(roundf(w / float(BAY[how[0]])), 1.0); var s := storey if storey > 0.0 else h / maxf(roundf(h / float(STOREY[how[0]])), 1.0); var nn := r.cross(u).normalized(); var c := Color(String(how[2])); var code := float(int(how[0]) + 8 * int(how[1]) + 256 * int(how[3]))
		for q: Array in [[o, 0.0, 0.0], [o + r, w, 0.0], [o + r + u, w, h], [o + u, 0.0, h]]: v.append(q[0]); n.append(nn); uv.append(Vector2(x0 + float(q[1]), q[2])); uv2.append(Vector2(code, seed)); col.append(c); size.append(b); size.append(s); size.append(w); size.append(h)
		idx.append(i); idx.append(i + 3); idx.append(i + 2); idx.append(i); idx.append(i + 2); idx.append(i + 1)

	func mesh(into: ArrayMesh) -> void:
		if idx.is_empty(): return
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_CUSTOM0] = size; a[Mesh.ARRAY_INDEX] = idx
		into.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); into.surface_set_material(into.get_surface_count() - 1, MuseSkin.tower())


## The steps a tower is made of, from the ground up, as MuseBuildingFactory has them: { x, z, hw, hd, y0, y1 } or round: { x, z, r, y0, y1 }.
static func tiers(b: Dictionary) -> Array[Dictionary]:
	var w: float = b.wide * 0.5; var d: float = b.deep * 0.5; var h: float = b.h; var out: Array[Dictionary] = []
	match String(b.kind):
		"setback_tower": for q: Array in [[1.0, 0.0, 0.55], [0.74, 0.55, 0.85], [0.48, 0.85, 1.0]]: out.append({ "x": 0.0, "z": 0.0, "hw": w * float(q[0]), "hd": d * float(q[0]), "y0": h * float(q[1]), "y1": h * float(q[2]) })
		"stepped_terrace": for i in 4: var f := 1.0 - i * 0.16; out.append({ "x": 0.0, "z": 0.0, "hw": w * f, "hd": d * f, "y0": h * 0.25 * i, "y1": h * 0.25 * (i + 1) })
		"curved_corner": out.append({ "x": 0.0, "z": 0.0, "hw": w * 0.82, "hd": d, "y0": 0.0, "y1": h }); out.append({ "x": w * 0.76, "z": d * 0.64, "r": w * 0.56, "y0": 0.0, "y1": h })
		"landmark_crown": out.append({ "x": 0.0, "z": 0.0, "hw": w, "hd": d, "y0": 0.0, "y1": h * 0.86 })
		"courtyard_low": for q: Array in [[-0.72, 0.0, 0.28, 1.0], [0.72, 0.0, 0.28, 1.0], [0.0, -0.72, 0.44, 0.28]]: out.append({ "x": w * float(q[0]), "z": d * float(q[1]), "hw": w * float(q[2]), "hd": d * float(q[3]), "y0": 0.0, "y1": h })
		"glass_wedge": out.append({ "x": 0.0, "z": 0.0, "hw": w, "hd": d, "y0": 0.0, "y1": h * 0.7 }); out.append({ "x": -w * 0.24, "z": 0.0, "hw": w * 0.7, "hd": d * 0.7, "y0": h * 0.7, "y1": h })
		"slim_point": out.append({ "x": 0.0, "z": 0.0, "hw": w * 0.62, "hd": d * 0.62, "y0": 0.0, "y1": h })
		_: out.append({ "x": 0.0, "z": 0.0, "hw": w, "hd": d, "y0": 0.0, "y1": h })
	return out


static func look(b: Dictionary) -> Array: var all: Array = LOOKS[b.district]; return all[int(b.idx) % all.size()]


## What the towers mirror: how high it is every two metres, and what it is made of there.
static func skyline(plots: Array[MuseBlock]) -> ImageTexture:
	var w := 290; var h := 249; var map := PackedByteArray(); map.resize(w * h * 2); var from := MuseCityConfig.FROM
	var fill := func(p: PackedVector2Array, high: float, kind: float) -> void:
		var lo := p[0]; var hi := p[0]; for q in p: lo = lo.min(q); hi = hi.max(q)
		for j in range(maxi(floori((lo.y - from.y) * 0.5), 0), mini(ceili((hi.y - from.y) * 0.5), h - 1) + 1):
			for i in range(maxi(floori((lo.x - from.x) * 0.5), 0), mini(ceili((hi.x - from.x) * 0.5), w - 1) + 1):
				var at := (j * w + i) * 2; if high > map[at] and Geometry2D.is_point_in_polygon(from + Vector2(i + 0.5, j + 0.5) * 2.0, p): map[at] = clampi(roundi(high), 1, 255); map[at + 1] = roundi(kind * 255.0)
	for b in plots:
		var t := Transform2D(-float(b.plan.yaw), Vector2(b.plan.at.x, b.plan.at.z))
		for q: Dictionary in b.ring.houses: fill.call(t * (q.poly as PackedVector2Array), q.roof, 0.6 + 0.4 * float(q.own))
		if not b.plan.tower: continue
		var l := look(b.plan); var kind := 0.0 if l[0] == GLASS else 1.0 if l[1] in [S.BRICK, S.CLINKER] else 0.6
		for q in tiers(b.plan): var x: float = q.r if q.has("r") else q.hw; var z: float = q.r if q.has("r") else q.hd; fill.call(t * PackedVector2Array([Vector2(q.x - x, q.z - z), Vector2(q.x + x, q.z - z), Vector2(q.x + x, q.z + z), Vector2(q.x - x, q.z + z)]), q.y1, kind)
	return ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RG8, map))


# ---- laying --------------------------------------------------------------------------------------------------------------
## Lays the tower of this block into k and its walls into skin, in the frame of the block. sets: what comes from the packs.
static func lay(k: MuseKit, skin: Walls, b: Dictionary, sets: Dictionary) -> void:
	var how := look(b); var stone := Color(String(how[4])); var seed := fposmod(float(b.idx) * 0.377, 1.0); var list := tiers(b); var h: float = b.h; var dice := RandomNumberGenerator.new(); dice.seed = hash("tower " + String(b.id)); var dark := Color(0.055, 0.057, 0.062)
	for i in list.size():
		var t := list[i]; var y0: float = t.y0; var y1: float = t.y1; var foot := y0
		if t.has("r"): _drum(k, skin, t, how, seed, stone); continue
		var frame := Transform3D(Basis(), Vector3(t.x, DOWN, t.z))
		if y0 < 0.1 and h > 18.0:		# a hall at the foot of it, as high as a house has its shops
			foot = 5.0; k.xf = frame
			for s in 4: var g := _side(t, s); skin.face(g[0] + Vector3(0, DOWN + 0.5, 0), g[1], Vector3(0, 4.3, 0), [GLASS, S.METAL, "5a5a58", 3], seed + 0.21, 0.0, 4.3); k.use(S.SMOOTH, S.OWN, stone.darkened(0.35)); k.xf = Transform3D(Basis(), Vector3(0, DOWN, 0)); k.face(g[0], g[1], Vector3(0, 0.5, 0))
			_belt(k, t, 5.0, LEDGE, stone, b)
		var piers: bool = how[0] in [PIERS, GRID, WINDOWS, BANDS] and h > 18.0
		for s in 4: var g := _side(t, s); skin.face(g[0] + Vector3(0, foot + DOWN, 0), g[1], Vector3(0, y1 - foot, 0), how, seed)
		if piers and t.hw > 3.0:		# a post of stone at every corner, and a ledge every now and then
			k.xf = frame; k.use(how[1], S.OWN, Color(String(how[2])))
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: k.box(Vector3(q.x * (t.hw - 0.42), (foot + y1) * 0.5, q.y * (t.hd - 0.42)), Vector3(1.14, y1 - foot, 1.14), MuseKit.U | MuseKit.T)
			var each: float = STOREY[how[0]] * [6.0, 8.0, 5.0][int(b.idx) % 3]; var y := foot + each
			while y < y1 - each * 0.6: _belt(k, t, y, SMALL, stone, b); y += each
		elif how[0] == GLASS:			# a line of light on the corners, at night
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: k.xf = frame; k.use(S.METAL, S.OWN, Color(String(how[2]))); k.box(Vector3(q.x * t.hw, (foot + y1) * 0.5, q.y * t.hd), Vector3(0.23, y1 - foot, 0.23), MuseKit.U | MuseKit.T)
		if i + 1 < list.size() and float(list[i + 1].y0) >= y1 - 0.01: _terrace(k, t, list[i + 1], y1, stone, sets, dice)
	match String(b.kind):
		"landmark_crown": _crown(k, skin, b, how, stone, seed)
		"courtyard_low": _atrium(k, b, stone)
	var top := list[-1] if not list[-1].has("r") else list[0]
	if b.kind in ["setback_tower", "stepped_terrace", "glass_wedge", "slim_point"]: _flare(k, top, b, stone)
	_roof(k, b, stone, dice); k.xf = Transform3D(); k.use(S.METAL, S.OWN, dark)


## One side of a step, as seen from outside: lower left corner and how it goes on to the right.
static func _side(t: Dictionary, s: int) -> Array:
	var x: float = t.x; var z: float = t.z; var w: float = t.hw; var d: float = t.hd
	return [[Vector3(x - w, 0, z + d), Vector3(w * 2.0, 0, 0)], [Vector3(x + w, 0, z + d), Vector3(0, 0, -d * 2.0)], [Vector3(x + w, 0, z - d), Vector3(-w * 2.0, 0, 0)], [Vector3(x - w, 0, z - d), Vector3(0, 0, d * 2.0)]][s]


## A ledge all round a step. Not where it would run into the shaft of the lift.
static func _belt(k: MuseKit, t: Dictionary, y: float, p: Array, tone: Color, _b: Dictionary, glow := 0.0) -> void:
	k.use(S.SMOOTH, S.OWN, tone, glow)
	for s in 4: var long: float = t.hw if s % 2 == 0 else t.hd; var out: float = t.hd if s % 2 == 0 else t.hw; k.xf = Transform3D(Basis(), Vector3(t.x, DOWN, t.z)) * Transform3D(MuseCityPlan.turned(s), Vector3.ZERO); k.mould(PackedVector2Array(p), -long, long, y, out, 1.0, 1.0, false)


## The round corner: so many flat panes that they are as wide as a bay.
static func _drum(k: MuseKit, skin: Walls, t: Dictionary, how: Array, seed: float, stone: Color) -> void:
	var r: float = t.r; var n := maxi(roundi(TAU * r / float(BAY[how[0]])), 12); var w := 2.0 * r * sin(PI / n); var y0: float = t.y0 + DOWN; var high: float = t.y1 - t.y0; var foot := 5.0 if high > 18.0 else 0.0
	for i in n:
		var a := TAU * i / n; var e := TAU * (i + 1) / n; var p := Vector3(t.x + sin(a) * r, 0, t.z + cos(a) * r); var q := Vector3(t.x + sin(e) * r, 0, t.z + cos(e) * r)
		if foot > 0.0: skin.face(p + Vector3(0, y0 + 0.5, 0), q - p, Vector3(0, 4.3, 0), [GLASS, S.METAL, "5a5a58", 3], seed + 0.21, w, 4.3, w * i)
		skin.face(p + Vector3(0, y0 + foot, 0), q - p, Vector3(0, high - foot, 0), how, seed, w, 0.0, w * i)
	k.xf = Transform3D(Basis(), Vector3(t.x, y0, t.z)); k.use(S.SMOOTH, S.OWN, stone); if foot > 0.0: k.lathe(PackedVector2Array([Vector2(r, 0), Vector2(r, 0.5)]), Vector3.ZERO, n); _hoop(k, r, 5.0, LEDGE, n)
	_hoop(k, r, high + 0.012, TOP, n); k.lathe(PackedVector2Array([Vector2(r + 0.1, high + 0.30), Vector2(0.0, high + 0.30)]), Vector3.ZERO, n)


static func _hoop(k: MuseKit, r: float, y: float, p: Array, n: int) -> void:
	var ring := PackedVector2Array(); for q: Vector2 in p: ring.append(Vector2(r + q.x, y + q.y))
	k.lathe(ring, Vector3.ZERO, n)


## Where a tower steps back: slabs, a rail, and green.
static func _terrace(k: MuseKit, t: Dictionary, next: Dictionary, y: float, stone: Color, sets: Dictionary, dice: RandomNumberGenerator) -> void:
	_belt(k, t, y, LEDGE, stone, {}); k.xf = Transform3D(Basis(), Vector3(t.x, DOWN, t.z)); k.use(S.SETTS_BIG, S.OWN, Color(0.52, 0.50, 0.46)); k.face(Vector3(-t.hw, y + 0.02, t.hd), Vector3(t.hw * 2.0, 0, 0), Vector3(0, 0, -t.hd * 2.0))
	var nx: float = next.x - t.x
	for s in 4:
		var long: float = t.hw if s % 2 == 0 else t.hd; var out: float = t.hd if s % 2 == 0 else t.hw; var room: float = [t.hd - next.hd, t.hw - next.hw - nx, t.hd - next.hd, t.hw - next.hw + nx][s]; var at := Transform3D(MuseCityPlan.turned(s), Vector3.ZERO); var frame := Transform3D(Basis(), Vector3(t.x, DOWN + y, t.z)) * at; if room < 0.7: continue
		k.xf = frame; k.use(S.METAL, S.OWN, Color(0.075, 0.078, 0.082)); var n := maxi(roundi(long * 2.0 / 1.6), 2)
		for i in n + 1: k.box(Vector3(-long + 0.06 + (long * 2.0 - 0.12) * i / n, 0.55, out - 0.08), Vector3(0.05, 1.10, 0.05), MuseKit.U)
		k.bar(Vector3(-long, 1.10, out - 0.08), Vector3(long, 1.10, out - 0.08), 0.07, 0.05); k.bar(Vector3(-long, 0.62, out - 0.08), Vector3(long, 0.62, out - 0.08), 0.025); k.bar(Vector3(-long, 0.24, out - 0.08), Vector3(long, 0.24, out - 0.08), 0.025); k.hard(Vector3(-long, 0, out - 0.12), Vector3(long, 1.12, out - 0.04))
		if room > 1.3 and s != 0:		# hedges in long boxes; on the side of the lift there are none
			var x := -long + 2.0
			while x < long - 1.8:
				if dice.randf() < 0.75: k.use(S.PLANKS, S.OWN, Color(0.42, 0.29, 0.18)); k.block(Vector3(x - 1.25, 0.02, out - 0.95), Vector3(x + 1.25, 0.46, out - 0.30)); k.hard(Vector3(x - 1.25, 0, out - 0.95), Vector3(x + 1.25, 0.85, out - 0.30)); _stand(sets, "town/bux_hedge_box_long_low_1", frame * Transform3D(Basis().scaled(Vector3(0.60, 0.46, 0.52)) * Basis(Vector3.UP, DressCells.ASKEW), Vector3(x, 0.40, out - 0.62)))
				x += 3.1


static func _stand(sets: Dictionary, what: String, t: Transform3D) -> void:
	if not sets.has(what): sets[what] = [] as Array[Transform3D]
	sets[what].append(t)


## From a slim top step out to the wide roof: struts, and between them panels with lamps in them.
static func _flare(k: MuseKit, t: Dictionary, b: Dictionary, stone: Color) -> void:
	var w: float = b.wide * 0.5; var d: float = b.deep * 0.5; var h: float = b.h; var over: float = maxf(maxf(w + absf(t.x) - t.hw, d - t.hd), 0.0); if over < 0.4: return
	var low := h - clampf(over * 0.95, 1.6, minf(7.0, (t.y1 - t.y0) * 0.7)); var a: Array[Vector3] = []; var e: Array[Vector3] = []; k.xf = Transform3D(Basis(), Vector3(0, DOWN, 0))
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]: a.append(Vector3(t.x + q.x * t.hw, low, t.z + q.y * t.hd)); e.append(Vector3(q.x * (w + 0.12), h - 0.62, q.y * (d + 0.12)))
	for s in 4:
		var p := a[s]; var q := a[(s + 1) % 4]; var p2 := e[s]; var q2 := e[(s + 1) % 4]; var n := maxi(roundi(p2.distance_to(q2) / 2.6), 3)
		for i in n:
			var u := float(i) / n; var v := float(i + 1) / n; k.use(S.SMOOTH, S.OWN, stone.darkened(0.12), 0.10); k.quad(p.lerp(q, u), p.lerp(q, v), p2.lerp(q2, v), p2.lerp(q2, u), 0.62, 0.55); var out := (q - p).cross(p2 - p).normalized(); var m := p.lerp(q, (u + v) * 0.5).lerp(p2.lerp(q2, (u + v) * 0.5), 0.62) + out * 0.03; var along := (q - p).normalized() * 0.55; var up := (p2.lerp(q2, 0.5) - p.lerp(q, 0.5)).normalized() * 0.09; k.use(S.LAMP, S.OWN, Color(1.0, 0.78, 0.48), 0.12); k.quad(m - along - up, m + along - up, m + along + up, m - along + up)
		k.use(S.METAL, S.OWN, stone.darkened(0.45)); for i in n + 1: var u := float(i) / n; k.bar(p.lerp(q, u), p2.lerp(q2, u), 0.16, 0.24)
	k.use(S.SMOOTH, S.OWN, stone); _belt(k, t, low, SMALL, stone, b)


## The crown of a landmark: a lantern behind stone posts, right under its roof.
static func _crown(k: MuseKit, skin: Walls, b: Dictionary, _how: Array, stone: Color, seed: float) -> void:
	var w: float = b.wide * 0.5; var d: float = b.deep * 0.5; var h: float = b.h; var low: float = h * 0.86; var high := h - 0.6; var whole := { "x": 0.0, "z": 0.0, "hw": w, "hd": d }; _belt(k, whole, low, LEDGE, stone, b, 0.12)
	k.xf = Transform3D(Basis(), Vector3(0, DOWN, 0)); k.use(S.SETTS_BIG, S.OWN, Color(0.52, 0.50, 0.46)); k.face(Vector3(-w, low + 0.02, d), Vector3(w * 2.0, 0, 0), Vector3(0, 0, -d * 2.0)); var inner := { "x": 0.0, "z": 0.0, "hw": w * 0.74, "hd": d * 0.74 }
	for s in 4: var g := _side(inner, s); skin.face(g[0] + Vector3(0, low + DOWN, 0), g[1], Vector3(0, high - low, 0), [GRID, S.METAL, "4a3d2a", 2], seed + 0.4, 0.0, maxf(high - low, 0.5) / maxf(roundf((high - low) / 3.6), 1.0))
	k.hard(Vector3(-inner.hw, low, -inner.hd), Vector3(inner.hw, high, inner.hd))
	for s in 4:
		var long: float = w if s % 2 == 0 else d; var out: float = d if s % 2 == 0 else w; var n := maxi(roundi(long * 2.0 / 2.7), 3); k.xf = Transform3D(MuseCityPlan.turned(s), Vector3(0, DOWN, 0))
		for i in n:
			var x := -long + 0.35 + (long * 2.0 - 0.7) * i / n; k.use(S.SMOOTH, S.OWN, stone, 0.30); k.box(Vector3(x, (low + high) * 0.5, out - 0.35), Vector3(0.56, high - low, 0.56), MuseKit.U | MuseKit.T); k.box(Vector3(x, low + 0.35, out - 0.35), Vector3(0.74, 0.5, 0.74), MuseKit.U); k.box(Vector3(x, high - 0.25, out - 0.35), Vector3(0.80, 0.4, 0.80), 0); k.hard(Vector3(x - 0.28, low, out - 0.63), Vector3(x + 0.28, high, out - 0.07))
			k.use(S.LAMP, S.OWN, Color(1.0, 0.76, 0.42), 0.10); k.box(Vector3(x + (long - 0.35) / n, low + 0.10, out - 0.55), Vector3(0.7, 0.10, 0.18), MuseKit.U)
	k.xf = Transform3D(Basis(), Vector3(0, DOWN, 0)); k.use(S.SMOOTH, S.OWN, stone.darkened(0.2), 0.25); k.face(Vector3(-w, high, -d), Vector3(w * 2.0, 0, 0), Vector3(0, 0, d * 2.0), 0.6, 0.6)


## Between the wings of a courtyard house, high up under its roof: beams with lamps between them.
static func _atrium(k: MuseKit, b: Dictionary, stone: Color) -> void:
	var w: float = b.wide * 0.5; var d: float = b.deep * 0.5; var h: float = b.h; k.xf = Transform3D(Basis(), Vector3(0, DOWN, 0)); k.use(S.SMOOTH, S.OWN, stone.darkened(0.1), 0.10); k.face(Vector3(-w * 0.44, h - 0.02, -d * 0.44), Vector3(w * 0.88, 0, 0), Vector3(0, 0, d * 1.44), 0.6, 0.6)
	k.use(S.METAL, S.OWN, stone.darkened(0.5)); var n := 5; for i in n: k.box(Vector3(0, h - 0.30, lerpf(-d * 0.36, d * 0.92, float(i) / (n - 1))), Vector3(w * 0.88, 0.55, 0.22), MuseKit.L | MuseKit.R)
	for i in n - 1: k.use(S.LAMP, S.OWN, Color(1.0, 0.84, 0.60), 0.30); k.box(Vector3(0, h - 0.10, lerpf(-d * 0.36, d * 0.92, (i + 0.5) / (n - 1))), Vector3(w * 0.5, 0.06, 0.16), MuseKit.T)


## The roof: slabs, a parapet with a coping, machines, the house of the stairs, and a mast on whatever is really high.
static func _roof(k: MuseKit, b: Dictionary, stone: Color, dice: RandomNumberGenerator) -> void:
	var w: float = b.wide * 0.5; var d: float = b.deep * 0.5; var h: float = b.h; var plate := { "x": 0.0, "z": 0.0, "hw": w - 0.02, "hd": d - 0.02 }; _belt(k, plate, h, TOP if h > 14.0 else [Vector2(0.0, -0.4), Vector2(0.24, -0.3), Vector2(0.30, 0.0), Vector2(0.30, 0.92), Vector2(0.36, 0.94), Vector2(0.36, 1.02), Vector2(0.0, 1.02)], stone, b, 0.06)
	k.xf = Transform3D(Basis(), Vector3(0, DOWN, 0)); k.use(S.SMOOTH, S.OWN, stone); for s in 4: var g := _side({ "x": 0.0, "z": 0.0, "hw": w - 0.2, "hd": d - 0.2 }, s); var r: Vector3 = g[1]; k.face(g[0] + r + Vector3(0, h + 0.3, 0), -r, Vector3(0, 0.72, 0), 0.7, 1.0); var out := Vector3(r.z, 0, -r.x).normalized() * -0.18; k.quad(g[0] + out + Vector3(0, h + 1.02, 0), g[0] + r + out + Vector3(0, h + 1.02, 0), g[0] + r + Vector3(0, h + 1.02, 0), g[0] + Vector3(0, h + 1.02, 0))
	k.use(S.SETTS_BIG, S.OWN, Color(0.40, 0.39, 0.37)); k.face(Vector3(-w + 0.2, h + 0.305, d - 0.2), Vector3(w * 2.0 - 0.4, 0, 0), Vector3(0, 0, -d * 2.0 + 0.4)); var pad: bool = b.pad; var W: float = b.wide; var D: float = b.deep
	for q: Vector2 in MuseBuildingFactory.machines(W, D, pad, MuseBuildingFactory.court(b).x): _machine(k, Vector3(q.x, h + 0.3, q.y))
	var wide := 2.4 if pad else 3.2; var c := MuseBuildingFactory._lift_house(W, D, h, pad); var e := wide * 0.5; k.use(S.SMOOTH, S.OWN, stone.darkened(0.08)); k.block(c + Vector3(-e, -0.9, -e), c + Vector3(e, 1.2, e), MuseKit.U); k.use(S.TIN, S.OWN, Color(0.36, 0.37, 0.38)); k.block(c + Vector3(-e - 0.12, 1.2, -e - 0.12), c + Vector3(e + 0.12, 1.32, e + 0.12), MuseKit.U)
	k.use(S.PAINT, S.OWN, Color(0.36, 0.12, 0.09)); k.block(c + Vector3(-0.45, -0.9, e), c + Vector3(0.45, 1.05, e + 0.04), MuseKit.K); k.use(S.METAL, S.OWN, Color(0.55, 0.55, 0.55)); k.block(c + Vector3(0.28, 0.02, e + 0.04), c + Vector3(0.36, 0.10, e + 0.10)); k.use(S.LAMP, S.OWN, Color(1.0, 0.80, 0.50), 0.8); k.box(c + Vector3(0, 1.12, e + 0.09), Vector3(0.36, 0.08, 0.14))
	if h > 45.0:		# a mast with a red lamp that does not blink
		var m := c + Vector3(-e * 0.4, 1.3, -e * 0.4); var tall := clampf(h * 0.10, 5.0, 15.0); k.use(S.METAL, S.OWN, Color(0.42, 0.43, 0.44)); k.rod(m, 0.13, tall, 8, 0.05); for i in 3: k.box(m + Vector3(0, tall * (0.35 + i * 0.2), 0), Vector3(1.3 - i * 0.3, 0.05, 0.05))
		k.use(S.LAMP, S.OWN, Color(1.0, 0.10, 0.05), 0.6); k.ball(m + Vector3(0, tall + 0.08, 0), 0.14, 8); k.hard(m + Vector3(-0.13, 0, -0.13), m + Vector3(0.13, tall, 0.13))
	if not pad and W > 13.0 and h < 90.0 and dice.randf() < 0.8:		# a water tank of wood on four legs, in the corner where nobody passes
		var p := Vector3(W * 0.5 - 2.3, h + 0.3, -D * 0.5 + 2.3); k.use(S.METAL, S.OWN, Color(0.13, 0.12, 0.115)); for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: k.bar(p + Vector3(q.x * 0.95, 0, q.y * 0.95), p + Vector3(q.x * 0.8, 1.9, q.y * 0.8), 0.13)
		k.box(p + Vector3(0, 1.95, 0), Vector3(2.5, 0.12, 2.5)); k.use(S.PLANKS, S.OWN, Color(0.40, 0.27, 0.17), 0.0, true); k.lathe(PackedVector2Array([Vector2(1.18, 0), Vector2(1.18, 2.3)]), p + Vector3(0, 2.0, 0), 16); k.use(S.METAL, S.OWN, Color(0.10, 0.10, 0.10)); for y: float in [0.25, 0.9, 1.6, 2.15]: k.lathe(PackedVector2Array([Vector2(1.20, y - 0.025), Vector2(1.21, y), Vector2(1.20, y + 0.025)]), p + Vector3(0, 2.0, 0), 16)
		k.use(S.SLATE, S.OWN, Color(0.30, 0.28, 0.27)); k.lathe(PackedVector2Array([Vector2(1.34, 0), Vector2(0.0, 0.95)]), p + Vector3(0, 4.28, 0), 16); k.hard(p + Vector3(-1.2, 0, -1.2), p + Vector3(1.2, 4.7, 1.2))


## A cooler: a box with louvres and a fan on top. As large as the box one bumps into (MuseBuildingFactory).
static func _machine(k: MuseKit, p: Vector3) -> void:
	k.use(S.SHUTTER, S.OWN, Color(0.62, 0.64, 0.64)); k.box(p + Vector3(0, 0.50, 0), Vector3(2.2, 1.0, 1.6), MuseKit.U | MuseKit.T); k.use(S.METAL, S.OWN, Color(0.50, 0.52, 0.52)); k.face(p + Vector3(-1.1, 1.0, 0.8), Vector3(2.2, 0, 0), Vector3(0, 0, -1.6)); for x: float in [-0.52, 0.52]: k.use(S.METAL, S.OWN, Color(0.07, 0.07, 0.075)); k.lathe(PackedVector2Array([Vector2(0.44, 1.0), Vector2(0.44, 1.09), Vector2(0.38, 1.09), Vector2(0.38, 1.02), Vector2(0.0, 1.02)]), p + Vector3(x, 0, 0), 14); k.use(S.METAL, S.OWN, Color(0.35, 0.36, 0.36)); for a in 4: k.bar(p + Vector3(x - cos(a * PI * 0.25) * 0.42, 1.08, -sin(a * PI * 0.25) * 0.42), p + Vector3(x + cos(a * PI * 0.25) * 0.42, 1.08, sin(a * PI * 0.25) * 0.42), 0.02)


# ---- in the tree ---------------------------------------------------------------------------------------------------------
## Takes away what MuseBuildingFactory drew and leaves what it made solid. Landing pads stay.
static func bare(root: Node3D) -> void:
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var p := m.get_parent(); var pad := false; while p and p != root: pad = pad or String(p.name).begins_with("Helipad_"); p = p.get_parent()
		if not pad: m.free()


static func mesh(k: MuseKit, skin: Walls) -> ArrayMesh: var m := k.mesh(); skin.mesh(m); return m
