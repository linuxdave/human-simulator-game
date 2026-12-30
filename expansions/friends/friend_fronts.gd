class_name FriendFronts extends Node3D
## What the shops of Otto's six friends look like from the street: over the door a sign with whoever keeps the shop sawn out of plywood at one end of it, a round sign on an iron arm, the same from both sides, and a poster on each pillar.
## The sheets come from the painter (tools/ads/shops.py), the steel from tools/city_dress/pieces_fronts.py. The front itself and its awning get their colours where the houses are planned (MuseCityPlan._open_up asks for `colours`).
const LOW := 3.47				# metres over the pavement: the lower edge of the sign, just above the awning
const FRONT := 0.42				# from the wall to the middle of its board
const PILLAR := 0.20			# from the side of the house to the middle of its pillar
const ARM := 5.46				# how high the iron arm is
const OUT := 0.83				# from the wall to the middle of the round sign
const HANGS := 0.525			# and how far that is below the arm
const TIN := 0.036				# how thick it is
const EYES := 1.68				# the middle of a poster
const FAR := 320.0
## Round the corner from GAME ON, on the wall of the alley, hangs something that has nothing to do with any of them: the last travel poster of the Unplace. (In 0.25.0 it was on two of the big boards.) It is a hint, so it is small, and one has to look: others have been pasted over a bit of it, and from the street the post of the arch stands in front.
const HOLIDAY := Vector3(3.5, 1.44, -1.09)
static var _mesh := {}


## Of a house that one of them keeps: the paint of its front, and that of its awning.
static func colours(house: int) -> Array[Color]:
	for q: Dictionary in FriendAds.fronts().values(): if int(q.house) == house: return [Color(String(q.wood)), Color(String(q.cloth))]
	return []


func setup(fun: NibbleFun) -> void:
	for id: String in FriendRoster.all():
		var r := fun.shops.shop(FriendRoster.all()[id].trade); if r == null: continue
		_front(id, r.global_transform, r.wide); if id == "dax": _holiday(r.global_transform)
func _exit_tree() -> void: _mesh.clear()


func _front(id: String, at: Transform3D, wide: float) -> void:
	var n := Node3D.new(); n.name = "Front" + id.to_pascal_case(); n.set_meta("holds", "battens"); n.set_meta("friend", id); add_child(n); n.global_transform = at
	# over the door
	var key := "shop_" + id; var s := Signs.size(key); var mid := Vector3(0, LOW + s.y * 0.5, FRONT); _steel(n, "fr_case_" + id, Vector3(0, mid.y, 0), FAR)
	var b := Signs.board(key, false, 0.03); b.position = mid; b.set_meta("held", "battens"); b.set_meta("battens", s.x * 0.3); b.visibility_range_end = FAR; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(b)
	var g := FriendAds.figures(key); g.position = mid; g.visibility_range_end = FAR; n.add_child(g)
	var body := StaticBody3D.new(); body.name = "Solid"; body.collision_layer = 1; body.collision_mask = 0; n.add_child(body); var c := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(s.x + 0.1, s.y + 0.1, FRONT + 0.04); c.shape = box; c.position = Vector3(0, mid.y, FRONT * 0.5); body.add_child(c)
	# on the arm
	var x := wide * 0.5 - PILLAR; _steel(n, "fr_arm", Vector3(x, ARM, 0), 170.0); var h := Node3D.new(); h.name = "Round"; h.position = Vector3(x, ARM - HANGS, OUT); n.add_child(h)
	h.add_child(_shown(_rim(), 170.0)); for turn: float in [90.0, -90.0]:
		var side := Node3D.new(); side.rotation_degrees.y = turn; h.add_child(side); var face := _shown(_round(id), 170.0); face.name = "Face"; face.set_meta("face", "hang_" + id); face.set_meta("friends", [id]); side.add_child(face); var who := FriendAds.figures("hang_" + id); who.visibility_range_end = 170.0; side.add_child(who)
	# beside the door
	for side: float in [-1.0, 1.0]:
		var p := Vector3(side * x, EYES, 0.153); _steel(n, "fr_frame", p, 70.0); var q := _shown(_poster(id), 70.0); q.name = "Poster"; q.position = p + Vector3(0, 0, 0.0195); q.set_meta("face", "poster_" + id); q.set_meta("friends", [id]); n.add_child(q)


func _steel(n: Node3D, called: String, at: Vector3, far: float) -> void: var g := _shown(NibbleFun.mesh(called), far); g.name = called.to_pascal_case(); g.position = at; n.add_child(g)
static func _shown(m: Mesh, far: float) -> MeshInstance3D: var g := MeshInstance3D.new(); g.mesh = m; g.visibility_range_end = far; return g


## The round sign: a disc with a plate across it, and the same picture on both sides. How they lie on the drawing says the painter (tools/ads/shops.py).
static func _outline() -> PackedVector2Array:
	var f: Array = FriendAds.facts("hang_otto").size; var k: float = float(f[1]) / 3.0; var q: Array = FriendAds.plate(); var disc := PackedVector2Array(); var bar := PackedVector2Array(); for i in 72: var a := TAU * i / 72.0; disc.append(Vector2(cos(a), sin(a)) * 1.5 * k)
	var c := Vector2(float(q[0]) + float(q[2]) * 0.5 - 1.7, 1.5 - float(q[1]) - float(q[3]) * 0.5); var r: float = q[4]; for i in 24: var a := TAU * (i + 0.5) / 24.0; bar.append((c + Vector2(signf(cos(a)) * (float(q[2]) * 0.5 - r), signf(sin(a)) * (float(q[3]) * 0.5 - r)) + Vector2(cos(a), sin(a)) * r) * k)
	return Geometry2D.merge_polygons(disc, bar)[0]
static func _round(id: String) -> ArrayMesh:
	if not _mesh.has(id):
		var f: Array = FriendAds.facts("hang_" + id).size; var p := _outline(); var b := FriendAds._bag(); for q in p: FriendAds._put(b, Vector3(q.x, q.y, TIN * 0.5), Vector3.BACK, Vector2(q.x / float(f[0]) + 0.5, 0.5 - q.y / float(f[1])), Color.BLACK, Vector3.RIGHT)
		b.i = FriendAds._facing(Geometry2D.triangulate_polygon(p), p); _mesh[id] = ArrayMesh.new(); FriendAds._lay(_mesh[id], b, FriendAds.sheet("hang_" + id, 0.42, 1.0))
	return _mesh[id]
## Its edge, a hair higher than its faces.
static func _rim() -> ArrayMesh:
	if not _mesh.has("rim"):
		var p := _outline(); var out := Geometry2D.offset_polygon(p, 0.004, Geometry2D.JOIN_ROUND)[0]; var into := Geometry2D.offset_polygon(p, -0.006, Geometry2D.JOIN_ROUND)[0]; var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var z := TIN * 0.5 + 0.004
		var spin := Basis(Vector3.UP, PI * 0.5); var wall := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n0: Vector3, n1: Vector3) -> void: for v: Array in [[a, n0], [b, n1], [c, n1], [a, n0], [c, n1], [d, n0]]: t.set_normal(spin * (v[1] as Vector3)); t.add_vertex(spin * (v[0] as Vector3))
		var n := out.size(); var ccw := not Geometry2D.is_polygon_clockwise(out); for i in n:
			var j := (i + 1) % n; var a := out[i]; var b := out[j]; var l := out[(i + n - 1) % n]; var r := out[(j + 1) % n]; var na := (a - l).normalized() + (b - a).normalized(); var nb := (b - a).normalized() + (r - b).normalized(); var s := 1.0 if ccw else -1.0; var oa := Vector3(na.y * s, -na.x * s, 0).normalized(); var ob := Vector3(nb.y * s, -nb.x * s, 0).normalized()
			if s > 0.0: wall.call(Vector3(a.x, a.y, z), Vector3(a.x, a.y, -z), Vector3(b.x, b.y, -z), Vector3(b.x, b.y, z), oa, oa.lerp(ob, 0.5).normalized())
			else: wall.call(Vector3(b.x, b.y, z), Vector3(b.x, b.y, -z), Vector3(a.x, a.y, -z), Vector3(a.x, a.y, z), ob, oa.lerp(ob, 0.5).normalized())
		for side: float in [1.0, -1.0]:		# the lip that holds the picture
			for tri: PackedInt32Array in [Geometry2D.triangulate_polygon(_ring(out, into))]: var q := _ring(out, into); for i in range(0, tri.size(), 3):
				var c := [q[tri[i]], q[tri[i + 1]], q[tri[i + 2]]]; if ((c[1] - c[0]) as Vector2).cross(c[2] - c[0]) * side > 0.0: c = [c[0], c[2], c[1]]
				for v: Vector2 in c: t.set_normal(spin * Vector3(0, 0, side)); t.add_vertex(spin * Vector3(v.x, v.y, z * side))
		t.set_material(Signs.stuff("steel")); _mesh["rim"] = t.commit()
	return _mesh["rim"]
## A ring as one outline: once round outside, across, and back inside.
static func _ring(out: PackedVector2Array, into: PackedVector2Array) -> PackedVector2Array:
	var best := 0; for i in into.size(): if into[i].distance_to(out[0]) < into[best].distance_to(out[0]): best = i
	var q := out.duplicate(); q.append(out[0]); for i in into.size() + 1: q.append(into[posmod(best - i, into.size())])
	return q


static func _poster(id: String) -> ArrayMesh:
	var key := "p_" + id; if not _mesh.has(key):
		var f: Array = FriendAds.facts("poster_" + id).size; var q := QuadMesh.new(); q.size = Vector2(f[0], f[1]); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q.surface_get_arrays(0)); m.surface_set_material(0, FriendAds.sheet("poster_" + id, 0.55, 0.62)); _mesh[key] = m
	return _mesh[key]


## Paper, glued to a wall some years ago: it has let go at one corner, and below it hang the strips that nobody has taken along yet, each as it likes.
func _holiday(at: Transform3D) -> void:
	var f: Array = FriendAds.facts("poster_unplace").size; var w: float = f[0]; var h: float = f[1]; const STRIPS := 7; const OF := 2.52 / 2.9		# where the strips begin (tools/ads/shops.py, holiday)
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var put_ := func(u: float, v: float, z: float) -> void: t.set_uv(Vector2(u, v)); t.add_vertex(Vector3((u - 0.5) * w, (0.5 - v) * h, z))
	var bow := func(u: float, v: float) -> float: return 0.004 + 0.0035 * sin(u * 5.0 + v * 3.0) * sin(v * 7.0) + 0.040 * pow(clampf((u - v * 0.9 - 0.42) / 0.58, 0.0, 1.0), 2.0) + 0.012 * pow(clampf((0.16 - u) / 0.16, 0.0, 1.0), 2.0) * smoothstep(0.55, 0.85, v)
	for part in STRIPS + 1:		# the sheet itself, and then strip by strip
		var u0 := 0.0 if part == 0 else (part - 1) / float(STRIPS); var u1 := 1.0 if part == 0 else part / float(STRIPS); var v0 := 0.0 if part == 0 else OF; var v1 := OF if part == 0 else 1.0; var nx := 14 if part == 0 else 3; var ny := 18 if part == 0 else 6; var lift: float = [0.0, 0.030, 0.0, 0.0, 0.012, 0.046, 0.0, 0.022][part]; var turn: float = [0.0, 0.010, 0.0, 0.0, -0.008, 0.016, 0.0, -0.014][part]
		var z := func(i: int, j: int) -> float: var u := lerpf(u0, u1, i / float(nx)); var v := lerpf(v0, v1, j / float(ny)); var k := 0.0 if part == 0 else j / float(ny); return float(bow.call(u, minf(v, OF))) + lift * k * k + turn * k * (i / float(nx) - 0.5) * 2.0 * (1.0 if lift > 0.0 else 0.0) + (absf(turn) * k if lift > 0.0 else 0.0)
		for i in nx: for j in ny: for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: put_.call(lerpf(u0, u1, (i + int(c[0])) / float(nx)), lerpf(v0, v1, (j + int(c[1])) / float(ny)), z.call(i + int(c[0]), j + int(c[1])))
	t.index(); t.generate_normals(); t.generate_tangents(); var m := ShaderMaterial.new(); m.resource_name = "holiday"; m.shader = preload("res://shaders/street_paper.gdshader"); m.set_shader_parameter("face", load(FriendAds.AT + "poster_unplace.webp")); m.set_shader_parameter("relief", load(FriendAds.AT + "poster_unplace_n.webp")); m.set_shader_parameter("lamp_map", MuseSkin.lamps()); t.set_material(m)
	var g := _shown(t.commit(), 60.0); g.name = "Holiday"; g.set_meta("face", "poster_unplace"); g.set_meta("friends", []); add_child(g); g.global_transform = at * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, deg_to_rad(-1.8)), HOLIDAY)
