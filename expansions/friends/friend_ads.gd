class_name FriendAds extends RefCounted
## Otto's friends have rented every board along the road to New Nibbling (but one, and he is watching), and those on its roofs. The lettering is on the paper; whoever it is about stands in front of it, sawn out of plywood, as thick as plywood is,
## and looks over the edge of the board. Steel holds them from behind. What is on the paper, and who stands where, comes from the painter (tools/ads/paint.py, data/friends/ads.json), and where the saw went from data/friends/cutouts.json.
const AT := "res://assets/signs/"
const BACK := 0.125				# metres from the paper to the back of the wood, which has to pass in front of the frame
const THICK := 0.05
const SHOWN := 1100.0
const DAY := 0.22				# so much of their light is on at the shops all day long
const FAR_UP := 650.0			# metres: a board on a roof, as its steel
## Whose face hangs on which of the eighteen boards on the roofs of New Nibbling (data/city_dress/things.json, "billboard", in that order): three each, one of them near their own shop, and never two of the same side by side.
const ROOFS := ["dax", "turtle", "roland", "otto", "turtle", "ciaran", "otto", "ottobot", "ciaran", "roland", "dax", "roland", "ottobot", "turtle", "otto", "dax", "ciaran", "ottobot"]
static var _said := {}
static var _facts := {}
static var _cuts := {}
static var _mats := {}
static var _mesh := {}


static func forget() -> void: _said.clear(); _facts.clear(); _cuts.clear(); _mats.clear(); _mesh.clear()


## What the painter has written down about a sheet: size, worn, street, lines (where something is written), figures (who, x and y of the middle of the face, metres to a point of their outline, mirrored, how far down the wood goes).
static func facts(id: String) -> Dictionary:
	if _facts.is_empty(): _said = Data.read("friends/ads"); _facts = _said.sheets
	return _facts.get(id, {})
static func sheets() -> Dictionary: facts(""); return _facts
## The colours of the six shops, and where the plate lies on their round signs.
static func fronts() -> Dictionary: facts(""); return _said.fronts
static func plate() -> Array: facts(""); return _said.plate
static func outline(who: String) -> Dictionary:
	if _cuts.is_empty(): _cuts = Data.read("friends/cutouts")
	return _cuts[who]


static func _coat(key: String, face: String, relief: String, full: Vector2, rough: float) -> ShaderMaterial:
	if not _mats.has(key):
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/friend_board.gdshader"); m.resource_name = key; m.set_shader_parameter("face", load(AT + face + ".webp")); if relief != "": m.set_shader_parameter("relief", load(AT + relief + ".webp"))
		m.set_shader_parameter("full", full); m.set_shader_parameter("rough", rough); _mats[key] = m
	return _mats[key]
static func paper(id: String) -> ShaderMaterial:
	var m := _coat("ad_" + id, id, id + "_n", Signs.size(id), 0.82); if id.begins_with("shop_"): m.set_shader_parameter("day", DAY)
	return m
## A sheet that is no advertisement: a sign or a poster at one of the shops. `even`: how evenly it is lit (1: from all sides).
static func sheet(id: String, rough: float, flood: float, even := 1.0) -> ShaderMaterial: var m := _coat("ad_" + id, id, id + "_n", Vector2(facts(id).size[0], facts(id).size[1]), rough); m.set_shader_parameter("flood", flood); m.set_shader_parameter("even", even); m.set_shader_parameter("day", DAY); return m
static func paint(who: String, full: Vector2) -> ShaderMaterial:
	var m := _coat("cut_%s_%.1f" % [who, full.x], "cut_" + who, "", full, 0.62); if full.x < 6.0: m.set_shader_parameter("day", DAY)
	return m
static func wood() -> ShaderMaterial:
	if not _mats.has("wood"): var m := ShaderMaterial.new(); m.shader = preload("res://shaders/plywood.gdshader"); m.resource_name = "plywood"; _mats.wood = m
	return _mats.wood


## Everybody who stands in front of that sheet, in one piece. 0 is the middle of the paper.
static func figures(id: String) -> MeshInstance3D:
	if not _mesh.has(id): var f := facts(id); var full := Vector2(f.size[0], f.size[1]); var k := full.y / 5.0; var hangs := id.begins_with("hang_"); var near := lerpf(1.0, k, 0.5); _mesh[id] = sawn(f.figures, full, 0.028 if hangs else BACK * near, 0.020 if hangs else THICK * near, 9.0 if hangs else full.y * 0.5 + 0.24 * k)
	var g := MeshInstance3D.new(); g.mesh = _mesh[id]; g.name = "Friends"; g.set_meta("friends", facts(id).friends); g.visibility_range_end = SHOWN; g.visibility_range_end_margin = 12.0; return g


## list: where the steel stands: x, y, z, turn, size, one after another. The middle of the paper is 3.1 metres above its feet (tools/city_dress/pieces_street.py).
static func on_roofs(parent: Node3D, list: Array) -> void:
	for i in list.size() / 5:
		var id := "roof_" + String(ROOFS[i % ROOFS.size()]); var n := Node3D.new(); n.name = "Roof_%d" % i; n.set_meta("holds", "battens"); n.transform = Transform3D(Basis(Vector3.UP, float(list[i * 5 + 3])), Vector3(list[i * 5], list[i * 5 + 1], list[i * 5 + 2])); parent.add_child(n)
		var b := Signs.board(id, false, 0.03); b.position = Vector3(0, 3.1, 0.075); b.set_meta("held", "battens"); b.set_meta("battens", 1.0); b.visibility_range_end = FAR_UP; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(b); var g := figures(id); g.position = b.position; g.visibility_range_end = FAR_UP; n.add_child(g)


## Plywood friends for a board of that size; `top`: how high above its middle the steel begins that holds them.
static func sawn(all: Array, full: Vector2, back: float, thick: float, top: float) -> ArrayMesh:
	var m := ArrayMesh.new(); var raw := _bag(); var steel := SurfaceTool.new(); steel.begin(Mesh.PRIMITIVE_TRIANGLES); var held := false; var i := 0
	for f: Array in all:
		var p := shape(f, full); var tri := Geometry2D.triangulate_polygon(p); if tri.is_empty(): push_error("nobody can saw this: " + String(f[0])); continue
		var s: Array = outline(f[0]).sheet; var k: float = f[3]; var side := -1.0 if f[4] else 1.0; var z := back + thick + i * 0.012 * full.y / 5.0; i += 1; var front := _bag()
		for q in p: _put(front, Vector3(q.x, q.y, z), Vector3.BACK, Vector2(((q.x + full.x * 0.5 - float(f[1])) * side / k - float(s[0])) / float(s[2]), ((full.y * 0.5 - q.y - float(f[2])) / k - float(s[1])) / float(s[3])), Color.BLACK, Vector3(side, 0, 0))
		front.i = _facing(tri, p); _lay(m, front, paint(f[0], full))
		# the back, and the edge all round: smooth where the saw went round a bend, sharp where it turned
		var b: int = raw.v.size(); var turn := _facing(tri, p); for q in p: _put(raw, Vector3(q.x, q.y, z - thick), Vector3.FORWARD, q, Color.RED, Vector3.LEFT)
		for j in range(0, turn.size(), 3): raw.i.append_array([b + turn[j], b + turn[j + 2], b + turn[j + 1]])
		var n := p.size(); var way := -1.0 if Geometry2D.is_polygon_clockwise(p) else 1.0; var out: Array[Vector2] = []; var far := 0.0; for j in n: var d := (p[(j + 1) % n] - p[j]).normalized(); out.append(Vector2(d.y, -d.x) * way)
		for j in n:
			var l := (j + n - 1) % n; var r := (j + 1) % n; var a := out[j] if out[j].dot(out[l]) < 0.72 else (out[j] + out[l]).normalized(); var c := out[j] if out[j].dot(out[r]) < 0.72 else (out[j] + out[r]).normalized(); var long := p[j].distance_to(p[r]); b = raw.v.size()
			for e: Array in [[p[j], a, 0.0], [p[r], c, long]]: for d: float in [0.0, 1.0]: _put(raw, Vector3(e[0].x, e[0].y, z - thick * d), Vector3(e[1].x, e[1].y, 0), Vector2(far + float(e[2]), d), Color.BLACK, Vector3(-e[1].y, e[1].x, 0))
			raw.i.append_array([b, b + 1, b + 2, b + 2, b + 1, b + 3] if way < 0.0 else [b, b + 2, b + 1, b + 2, b + 3, b + 1]); far += long
		held = _brace(steel, p, top, z - thick, full.y / 5.0) or held
	_lay(m, raw, wood()); if held: steel.commit(m); m.surface_set_material(m.get_surface_count() - 1, Signs.stuff("steel"))
	return m


## The outline of one of them on a board of that size: metres from its middle, y upwards, cut off level where the wood ends.
static func shape(f: Array, full: Vector2) -> PackedVector2Array:
	var a: Array = outline(f[0]).outline; var p := PackedVector2Array(); var side := -1.0 if f[4] else 1.0; var low := full.y * 0.5 - float(f[5]); for i in range(0, a.size(), 2): p.append(Vector2(float(f[1]) - full.x * 0.5 + float(a[i]) * side * float(f[3]), full.y * 0.5 - float(f[2]) - float(a[i + 1]) * float(f[3])))
	var best := PackedVector2Array(); for q in Geometry2D.intersect_polygons(p, PackedVector2Array([Vector2(-99, low), Vector2(99, low), Vector2(99, 99), Vector2(-99, 99)])): if q.size() > best.size() and not Geometry2D.is_polygon_clockwise(q) or best.is_empty(): best = q
	return best


## Two flat irons behind whoever looks over the edge, as high as nobody sees them from the front, a third one across, and struts back to the frame.
static func _brace(t: SurfaceTool, p: PackedVector2Array, top: float, z: float, k: float) -> bool:
	var inner := PackedVector2Array(); for q in Geometry2D.offset_polygon(p, -0.13 * k): if q.size() > inner.size(): inner = q
	if inner.is_empty(): return false
	var best := []; var x0 := INF; var x1 := -INF; for q in inner: x0 = minf(x0, q.x); x1 = maxf(x1, q.x)
	for i in 41:
		var x := lerpf(x0, x1, i / 40.0); var y := top - 0.35 * k; if not Geometry2D.is_point_in_polygon(Vector2(x, y), inner): continue
		while Geometry2D.is_point_in_polygon(Vector2(x, y + 0.05 * k), inner): y += 0.05 * k
		best.append(Vector2(x, y))
	best.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y > b.y); if best.is_empty() or best[0].y < top + 0.12 * k: return false
	var one: Vector2 = best[0]; var two := one; for q: Vector2 in best: if q.y > top + 0.10 * k and absf(q.x - one.x) > absf(two.x - one.x) and absf(q.x - one.x) < 1.7 * k: two = q
	var w := 0.07 * k; var d := 0.016; for q: Vector2 in [one, two]:
		_bar(t, Vector3(q.x, (q.y + top - 0.75 * k) * 0.5, z - d * 0.5), Vector3(w, q.y - top + 0.75 * k, d)); var far := (q.y - top) * 0.72; var from := Vector3(q.x, top + far, z - d); var to := Vector3(q.x, top - 0.02, minf(-0.10 * k, from.z - far * 0.55)); _strut(t, from, to, 0.018 * k + 0.004)
		if two == one: return true
	var y := minf(one.y, two.y) - 0.10 * k; _bar(t, Vector3((one.x + two.x) * 0.5, y, z - d * 1.5), Vector3(absf(one.x - two.x) + w, w, d)); return true


static func _bar(t: SurfaceTool, at: Vector3, s: Vector3) -> void: var b := BoxMesh.new(); b.size = s; t.append_from(b, 0, Transform3D(Basis(), at))
static func _strut(t: SurfaceTool, a: Vector3, b: Vector3, r: float) -> void:
	var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = a.distance_to(b); c.radial_segments = 14; c.rings = 1; var y := (b - a).normalized(); var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized(); t.append_from(c, 0, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5))


## Points of a mesh that is being put together: where, which way they look, where on the picture, colour, and which way the picture runs there.
static func _bag() -> Dictionary: return { "v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "c": PackedColorArray(), "t": PackedFloat32Array(), "i": PackedInt32Array() }
static func _put(b: Dictionary, v: Vector3, n: Vector3, u: Vector2, c: Color, t: Vector3) -> void: b.v.append(v); b.n.append(n); b.u.append(u); b.c.append(c); b.t.append_array([t.x, t.y, t.z, 1.0 if n.cross(t).y >= 0.0 else -1.0])
static func _lay(m: ArrayMesh, b: Dictionary, coat: Material) -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = b.v; a[Mesh.ARRAY_NORMAL] = b.n; a[Mesh.ARRAY_TEX_UV] = b.u; a[Mesh.ARRAY_COLOR] = b.c; a[Mesh.ARRAY_TANGENT] = b.t; a[Mesh.ARRAY_INDEX] = b.i; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(m.get_surface_count() - 1, coat)
## Triangles turned so that one sees them from the front (clockwise, as Godot has it).
static func _facing(tri: PackedInt32Array, p: PackedVector2Array) -> PackedInt32Array:
	var o := PackedInt32Array()
	for j in range(0, tri.size(), 3): var a := p[tri[j]]; var b := p[tri[j + 1]]; var c := p[tri[j + 2]]; var turned := (b - a).cross(c - a) > 0.0; o.append_array([tri[j], tri[j + 2 if turned else j + 1], tri[j + 1 if turned else j + 2]])
	return o
