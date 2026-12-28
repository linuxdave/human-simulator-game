class_name DressCells extends Node3D
## Everything that stands and lies about in New Nibbling: trees, lamps, benches, stalls, bins, litter. Where each piece goes was worked out by tools/city_dress/furnish.py so that nothing stands in anybody's way;
## here the pieces are gathered in crowds, one MultiMesh for each kind in each square of ground, with what one bumps into in one body for each square.
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
const AT := "res://assets/city_dress/pieces/"
const HEAP := 40.0				# metres of ground whose solid things share a body
const NEAR := 60.0				# beyond this only what is as tall as a house still casts a shadow of its own
const WOOD := { "far": 60.0, "near": 30.0, "from": 90.0, "coarse": 0.3 }		# trees: metres of ground to a crowd far away and near by, from where on the far one is seen, and how much coarser the copies are that only cast shadows
## kind of thing -> how far away one still sees it
const ASKEW := 0.775				# how far the old town's box hedge is turned in its own frame, from x towards z
const REACH := { "trees": 460.0, "town/paris_streetlight_01b_1": 230.0, "town/streetlight_flowers_group_1": 90.0, "town": 110.0, "kit": 95.0, "farm": 70.0, "nature": 60.0 }
static var _pieces := {}
static var _own := {}			# what is known about the pieces of our own (assets/city_dress/pieces.json)
static var _mats := {}
static var _slims := {}		# square of ground -> the body of the slim things there that thin out right in front of a lens
var seats: Array = []			# where one can sit: the place, the way one looks, and where one stands before
var trees := PackedVector3Array()		# for the map
var stands := {}				# kind -> where, for the checks
var lens: DressLens			# what thins out right in front of a camera
var _bodies := {}


static func forget() -> void: _pieces.clear(); _own.clear(); _mats.clear(); _slims.clear(); DressLens.forget()


## For the camera (CameraRig): what need not stop it round there.
static func slims(at: Vector3, r: float) -> Array[RID]:
	var out: Array[RID] = []
	for x in range(floori((at.x - r) / HEAP), floori((at.x + r) / HEAP) + 1): for z in range(floori((at.z - r) / HEAP), floori((at.z + r) / HEAP) + 1): if _slims.has(Vector2i(x, z)): out.append(_slims[Vector2i(x, z)])
	return out


static func build(gen: Node3D) -> DressCells:
	# Nothing in here ever moves, so nothing is blended between two ticks: whatever steps out in front of a lens, or back, would be missing in one picture.
	var c := DressCells.new(); c.name = "Dress"; c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; gen.add_child(c); c.lens = DressLens.new(); c.lens.name = "Lens"; c.add_child(c.lens); var d := Data.read("city_dress/things"); for k: String in d.sets: c._crowd(k, d.sets[k])
	c.lens.meet(); return c


func count(what: String) -> int:
	var n := 0; for k: String in stands: if k.begins_with(what) or (what == "lamps" and k.contains("streetlight_01b")): n += (stands[k] as PackedVector3Array).size()
	return n


## list: x, y, z, turn, size, one after another.
func _crowd(kind: String, list: Array) -> void:
	var p := piece(kind); if p.is_empty(): push_error("no such piece: " + kind); return
	var where := PackedVector3Array(); var tree := kind.begins_with("trees/"); var slim: bool = p.solid.all(func(s: Array) -> bool: return _slim(s[1])) and DressLens.goes(p); var stand: Array[Transform3D] = []
	for i in range(0, list.size(), 5):
		var at := Vector3(list[i], list[i + 1], list[i + 2]); var t := Transform3D(Basis(Vector3.UP, float(list[i + 3])).scaled(Vector3.ONE * float(list[i + 4])), at); stand.append(t); where.append(at)
		_solid(p, t, slim); for s: Array in p.seats: seats.append([t * (s[0] as Vector3), (t.basis * (s[1] as Vector3)).normalized(), t * (s[2] as Vector3)])
	stands[kind] = where; if tree: trees.append_array(where)
	if tree and p.reach > 200.0: _wood(kind, p, stand); return
	for q: Array in _heaps(p, stand, p.cell):
		if not tree: lens.know(p, q[1], q[2], q[3])
		for far in 2:
			if far == 1 and p.shade >= p.reach or far == 0 and p.shade <= 0.0: continue
			_stand(kind, q, "f" if far else "", p.shade * far, p.reach if far or p.shade >= p.reach else p.shade, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


## Trees. A crowd is drawn as finely as its nearest tree needs. So they stand in small crowds near by and in large ones far away, where a large one hides its small ones, and shadows come from copies that are not seen themselves and may be coarser.
func _wood(kind: String, p: Dictionary, stand: Array[Transform3D]) -> void:
	var large := {}; var off := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q: Array in _heaps(p, stand, WOOD.far):
		large[q[0]] = _stand(kind, q, "f", WOOD.from, p.reach, off); var s := _stand(kind, q, "s", 0.0, p.shade, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY); s.lod_bias = WOOD.coarse
	for q: Array in _heaps(p, stand, WOOD.near): lens.know(p, q[1], q[2], q[3]); var g := _stand(kind, q, "", 0.0, 0.0, off); g.visibility_parent = g.get_path_to(large[Vector2i(floori(q[0].x * WOOD.near / WOOD.far), floori(q[0].y * WOOD.near / WOOD.far))])


## Gathered by squares of ground: [square, crowd, its middle, who stands there].
func _heaps(p: Dictionary, stand: Array[Transform3D], cell: float) -> Array:
	var cells := {}; var r := []; for t in stand: (cells.get_or_add(Vector2i(floori(t.origin.x / cell), floori(t.origin.z / cell)), []) as Array).append(t)
	for c: Vector2i in cells:
		var all: Array = cells[c]; var mid := Vector3((c.x + 0.5) * cell, float((all[0] as Transform3D).origin.y), (c.y + 0.5) * cell); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = p.mesh; mm.instance_count = all.size()
		for i in all.size(): var t: Transform3D = all[i]; mm.set_instance_transform(i, Transform3D(t.basis, t.origin - mid))
		r.append([c, mm, mid, all])
	return r


func _stand(kind: String, q: Array, what: String, from: float, to: float, shadow: GeometryInstance3D.ShadowCastingSetting) -> MultiMeshInstance3D:
	var g := MultiMeshInstance3D.new(); g.name = "%s_%d_%d%s" % [kind.replace("/", "_"), q[0].x, q[0].y, what]; g.multimesh = q[1]; g.position = q[2]; g.gi_mode = GeometryInstance3D.GI_MODE_STATIC; g.set_meta("asset", kind); if _pieces[kind].has("look"): g.material_override = _pieces[kind].look
	g.visibility_range_begin = from; g.visibility_range_end = to; g.cast_shadow = shadow; add_child(g); return g


## Slim ones that thin out right in front of a lens get a body of their own, so that the camera knows they need not stop it.
func _solid(p: Dictionary, t: Transform3D, slim: bool) -> void:
	if p.solid.is_empty(): return
	var c := Vector3i(floori(t.origin.x / HEAP), floori(t.origin.z / HEAP), int(slim)); if not _bodies.has(c): var b := StaticBody3D.new(); b.name = "Things_%d_%d%s" % [c.x, c.y, "_slim" if slim else ""]; b.collision_layer = 1 | CameraRig.THINS if slim else 1; b.collision_mask = 0; add_child(b); _bodies[c] = b; if slim: _slims[Vector2i(c.x, c.y)] = b.get_rid()
	var body: StaticBody3D = _bodies[c]; var k := t.basis.get_scale().x; var stand := Transform3D(t.basis.orthonormalized(), t.origin)
	for s: Array in p.solid:
		var shape: Shape3D = s[1]; if absf(k - 1.0) > 0.01: shape = _sized(shape, k)
		var own: Transform3D = s[0]; var o := body.create_shape_owner(body); body.shape_owner_set_transform(o, stand * Transform3D(own.basis, own.origin * k)); body.shape_owner_add_shape(o, shape)


## No wider than what may stand between a player and the camera for a moment (CameraRig._width measures it the same way).
static func _slim(s: Shape3D) -> bool:
	if s is CylinderShape3D: return (s as CylinderShape3D).radius * 2.0 <= CameraRig.WIDE
	var z := Vector3.INF
	if s is BoxShape3D: z = (s as BoxShape3D).size
	elif s is ConvexPolygonShape3D:
		var box := AABB((s as ConvexPolygonShape3D).points[0], Vector3.ZERO); for q in (s as ConvexPolygonShape3D).points: box = box.expand(q)
		z = box.size
	return maxf(minf(z.x, z.y), minf(maxf(z.x, z.y), z.z)) <= CameraRig.WIDE


static func _sized(s: Shape3D, k: float) -> Shape3D:
	if s is BoxShape3D: var b := BoxShape3D.new(); b.size = (s as BoxShape3D).size * k; return b
	if s is CylinderShape3D: var c := CylinderShape3D.new(); c.radius = (s as CylinderShape3D).radius * k; c.height = (s as CylinderShape3D).height * k; return c
	if s is ConvexPolygonShape3D: var h := ConvexPolygonShape3D.new(); h.points = (s as ConvexPolygonShape3D).points * Transform3D(Basis().scaled(Vector3.ONE / k), Vector3.ZERO); return h
	return s


# ---- the pieces ----------------------------------------------------------------------------------------------------------
## mesh, solid [[Transform3D, Shape3D]], seats, reach, shade (how far away it casts a shadow), cell (metres of ground to a crowd)
static func piece(kind: String) -> Dictionary:
	if _pieces.has(kind): return _pieces[kind]
	var q := kind.split("/"); var p := { "solid": [], "seats": [], "shade": NEAR, "reach": REACH.get(kind, REACH.get(q[0], 80.0)) }
	match q[0]:
		"trees":
			p.mesh = Packs.mesh("trees", q[1]); p.shade = 130.0; var r: float = { "oak_a": 0.34, "ash_a": 0.34, "pine_a": 0.32, "oak_b": 0.24, "oak_c": 0.21, "ash_b": 0.24, "pine_b": 0.22, "aspen_a": 0.18, "aspen_b": 0.15, "pine_c": 0.12 }.get(q[1], 0.0)
			if r > 0.0: p.solid.append(_post(r, 5.0)); p.trunk = r
			else: p.reach = 130.0; p.shade = 40.0
		"town", "farm", "nature":
			p.mesh = Packs.mesh(q[0], q[1])
			match q[1]:
				"paris_streetlight_01b_1": p.solid.append(_post(0.12, 4.5))
				"paris_trashcan_01a_1": p.solid.append(_post(0.34, 1.1))
				"bux_hedge_box_long_low_1":		# lies aslant in its own frame, and by itself its leaves are nearly black
					var s := _box(Vector3(-1.95, 0, -0.5), Vector3(1.95, 1.24, 0.5)); s[0] = Transform3D(Basis(Vector3.UP, -ASKEW), s[0].origin); p.solid.append(s)
					p.look = p.mesh.surface_get_material(0).duplicate(); (p.look as ShaderMaterial).set_shader_parameter("tint", Color(2.1, 2.3, 1.6))
		"kit": _by_hand(q[1], p)
		_: _of_ours(kind, p)
	if p.get("mesh") == null: return {}
	p.cell = 64.0 if p.reach > 200.0 else 40.0 if p.reach > 80.0 else 26.0; p.shade = minf(p.shade, p.reach); _pieces[kind] = p; return p


## book: what is solid; leaf: what is cut out along its edge; print: posters and boards. indoors: behind a pane, in the light of a shop.
static func material(part: String, indoors := false) -> ShaderMaterial:
	var key := part + (" indoors" if indoors else "")
	if not _mats.has(key):
		var m := ShaderMaterial.new(); m.resource_name = "city " + part; m.shader = load({ "book": "res://shaders/dress.gdshader", "leaf": "res://shaders/dress_leaf.gdshader", "print": "res://shaders/dress_print.gdshader" }[part]); m.set_shader_parameter("book_color", load("res://assets/city_dress/%s_color.webp" % part)); m.set_shader_parameter("lamp_map", load("res://assets/city_dress/lamps.png"))
		if part != "print": m.set_shader_parameter("book_surface", load("res://assets/city_dress/%s_surface.webp" % part))
		if indoors: m.set_shader_parameter("indoors", 1.0)
		_mats[key] = m
	return _mats[key]


static func _post(r: float, h: float) -> Array: var c := CylinderShape3D.new(); c.radius = r; c.height = h; return [Transform3D(Basis(), Vector3(0, h * 0.5, 0)), c]
static func _box(a: Vector3, b: Vector3) -> Array: var s := BoxShape3D.new(); s.size = b - a; return [Transform3D(Basis(), (a + b) * 0.5), s]


## Laid by MuseKit, once for each kind: name, and which of its variants.
static func _by_hand(what: String, p: Dictionary) -> void:
	var k := MuseKit.new(); var dice := RandomNumberGenerator.new(); var i := what.rfind("_"); var n := int(what.substr(i + 1)); dice.seed = hash(what)
	match what.left(i):
		"bench": MuseStreet.bench(k); for s: float in [-0.45, 0.45]: p.seats.append([Vector3(s, 0, -0.10), Vector3(0, 0, -1), Vector3(s, 0, -0.80)])
		"grate": MuseStreet.grate(k)
		"hydrant": MuseStreet.hydrant(k)
		"post_box": MuseStreet.post_box(k)
		"news": MuseStreet.news(k, dice)
		"rack": MuseStreet.rack(k, dice)
		"bicycle": MuseStreet.bicycle(k, Color.from_hsv(fposmod(n * 0.37, 1.0), 0.75, 0.55))
		"planter": MuseStreet.planter(k, dice)
		"pot": MuseStreet.pot(k, dice)
		"board": MuseStreet.a_board(k, n)
		"column": MuseStreet.column_(k, dice)
		"dumpster": MuseStreet.dumpster(k, dice)
		"telescope": MuseSquare.telescope(k)
		"light": MuseSquare.light(k, Vector3.ZERO)
		"bollard": MuseSquare.bollard(k, Vector3.ZERO)
		_: push_error("nobody has laid this by hand: " + what)
	p.mesh = k.mesh(); for s: Array in k.solid: var b := BoxShape3D.new(); var t: Transform3D = s[0]; b.size = (s[1] as Vector3) * t.basis.get_scale(); p.solid.append([t.orthonormalized(), b])


## From the workbench (tools/city_dress/pieces.py): photographed things, put together.
static func _of_ours(kind: String, p: Dictionary) -> void:
	if _own.is_empty(): _own = JSON.parse_string(FileAccess.get_file_as_string("res://assets/city_dress/pieces.json")) if FileAccess.file_exists("res://assets/city_dress/pieces.json") else {}
	if not _own.has(kind): return
	var d: Dictionary = _own[kind]; var m: ArrayMesh = load(AT + kind + ".res"); for i in m.get_surface_count(): m.surface_set_material(i, material(m.surface_get_name(i), kind.begins_with("win_") or kind.begins_with("in_")))
	p.mesh = m; p.reach = float(d.reach); p.shade = float(d.shade); _facts(d, p)
## What is solid of a piece, where one sits on it, and what else is known about it, without the piece itself.
static func facts(kind: String) -> Dictionary:
	if _own.is_empty(): _own = JSON.parse_string(FileAccess.get_file_as_string("res://assets/city_dress/pieces.json"))
	var p := { "solid": [], "seats": [], "spots": _own[kind].get("spots", []), "posts": _own[kind].get("posts", []), "size": _own[kind].size }; _facts(_own[kind], p); return p
static func _facts(d: Dictionary, p: Dictionary) -> void:
	for s: Array in d.solid:
		match s[0]:
			"box": var b := BoxShape3D.new(); b.size = Vector3(s[13], s[14], s[15]); p.solid.append([Transform3D(Basis(Vector3(s[1], s[2], s[3]), Vector3(s[4], s[5], s[6]), Vector3(s[7], s[8], s[9])), Vector3(s[10], s[11], s[12])), b])
			"pole":
				var y := Vector3(s[4], s[5], s[6]).normalized(); var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized(); var c := CylinderShape3D.new(); c.height = s[7]; c.radius = s[8]; p.solid.append([Transform3D(Basis(x, y, x.cross(y)), Vector3(s[1], s[2], s[3])), c])
			"hull":
				var h := ConvexPolygonShape3D.new(); var v := PackedVector3Array(); var a: Array = s[1]; for i in range(0, a.size(), 3): v.append(Vector3(a[i], a[i + 1], a[i + 2]))
				h.points = v; p.solid.append([Transform3D(), h])
	for s: Array in d.get("seats", []): p.seats.append([Vector3(s[0], float(s[1]) - (Seat.HIGH if float(s[1]) > 0.3 else 0.0), s[2]), Vector3(sin(float(s[3])), 0, cos(float(s[3]))), Vector3(s[4], 0, s[5])])
