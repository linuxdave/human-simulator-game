extends "res://tests/v20_review/base.gd"
## What one sees is what stops one, everywhere one can get to. Every mesh that is drawn becomes a second, silent solid on a layer of its own, and from thousands of places (a list of traps.gd) the two are compared:
##   through   the first thing in some direction is the back of a surface that has only a front: one looks through a rock or a wall into nothing
##   hollow    the same, but the surface is drawn from both sides: one looks into the inside of a thing that has no inside. For cloth and paper that is as it should be
##   nothing   something stops one where nothing is drawn
##   ghost     something hard is drawn at the height of the chest, and nothing stops one there
##   floats    what one lands on lies above what is drawn        sinks    it lies below
##   --list <file.good> [--every 1] [--lane 0/4] [--out <file.json>] [--show 40] [--belly <how far the lake in there has come up>]
## It runs in a window, because without a graphics chip the engine forgets where plants and stones stand; the window stays grey.
const HARD := 1 << 19		# has only a front
const TWO := 1 << 20		# the same from both sides
const SOFT := 1 << 21		# leaves, glass, water: one sees through it, or it gives way
const GROUND := 1 << 22
const SOLID := 1 | 4 | 16
const NOT_THINGS := ["ground.gdshader", "sea.gdshader", "dump_goo.gdshader", "sky.gdshader", "halo.gdshader", "beam.gdshader", "ripples.gdshader", "firefly.gdshader", "butterfly.gdshader", "bird.gdshader", "flutter.gdshader", "shoal.gdshader", "grass.gdshader", "hole.gdshader", "belly_sky.gdshader"]
const NEAR := 0.45
var bodies := {}				# RID -> [sort, [name of every shape]]
var faces_ := {}				# mesh and sort -> shape
var sorts := {}					# what every material was taken for
var moving: Array[RID] = []
var lands: Array[RID] = []
var keep := []					# whatever has to stay alive
var found := {}					# kind | name -> { n, places, near, at }
var space: PhysicsDirectSpaceState3D
var ball := SphereShape3D.new()
var tris := 0


func _ready() -> void:
	_cover(); if DisplayServer.get_name() == "headless": print("This needs a graphics chip, but no eyes: run it in a window, which stays grey."); get_tree().quit(2); return
	await boot("SEEN"); _cover(); var f := FileAccess.open(arg("--list", ""), FileAccess.READ); var all: PackedVector3Array = f.get_var(); f.close()
	var every := int(arg("--every", "1")); var lane := arg("--lane", "0/1").split("/"); var places := PackedVector3Array(); for i in all.size(): if i % (every * int(lane[1])) == every * int(lane[0]): places.append(all[i])
	var box := AABB(places[0], Vector3.ZERO); for p in places: box = box.expand(p)
	if arg("--belly", "") != "": var b: Belly = main.world.deep.belly; b._open(true); b._tidy(); await ticks(30); b.level = Belly.AT.y + float(arg("--belly", "0"))
	main.human.put(places[places.size() / 2] + Vector3.UP * 0.1); still(main.human); await ticks(30); var t0 := Time.get_ticks_msec()
	_solids(); _drawn(box.grow(75.0)); await ticks(3); space = main.human.get_world_3d().direct_space_state; ball.radius = NEAR; await _check_myself()
	say("drawn things", "%d bodies, %d triangles, %.1f s" % [bodies.size(), tris, (Time.get_ticks_msec() - t0) / 1000.0]); t0 = Time.get_ticks_msec()
	seed(5); var n := 0
	for p in places:
		_through(p); _bump(p); _land(p); n += 1
		if n % 40 == 0: await get_tree().physics_frame
	say("places", "%d, %.1f s" % [n, (Time.get_ticks_msec() - t0) / 1000.0]); _report(n); done()


func _cover() -> void:
	get_tree().root.disable_3d = true
	if has_node("Cover"): return
	var l := CanvasLayer.new(); l.name = "Cover"; l.layer = 128; l.process_mode = PROCESS_MODE_ALWAYS; add_child(l); var c := ColorRect.new(); c.color = Color(0.35, 0.37, 0.40); c.set_anchors_preset(Control.PRESET_FULL_RECT); l.add_child(c)


# ---- the second world -----------------------------------------------------------------------------------------------------
static func _moves(n: Node) -> bool:
	while n:
		if n is CharacterBody3D or n is RigidBody3D or n is AnimatableBody3D or n is Skeleton3D or n is Camera3D: return true
		n = n.get_parent()
	return false


func _solids() -> void:
	for n in get_tree().root.find_children("*", "CollisionObject3D", true, false):
		if _moves(n): moving.append(n.get_rid())
		elif n is StaticBody3D:
			for c in n.find_children("*", "CollisionShape3D", false, false):
				if c.shape is HeightMapShape3D:
					lands.append(n.get_rid()); var b := PhysicsServer3D.body_create(); PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC); PhysicsServer3D.body_add_shape(b, c.shape.get_rid(), c.global_transform); _into(b, GROUND, ["the ground"])


func _into(b: RID, sort: int, names: Array) -> void:
	PhysicsServer3D.body_set_collision_layer(b, sort); PhysicsServer3D.body_set_collision_mask(b, 0); PhysicsServer3D.body_set_space(b, main.human.get_world_3d().space); bodies[b] = [sort, names]; keep.append(b)


func _exit_tree() -> void:
	for b: RID in keep: PhysicsServer3D.free_rid(b)
	for s: Variant in faces_.values(): if s is RID and s.is_valid(): PhysicsServer3D.free_rid(s)


func _sort(m: Material) -> int:
	if m == null: return HARD
	if sorts.has(m): return sorts[m]
	var s := HARD
	if m is BaseMaterial3D: s = SOFT if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else TWO if m.cull_mode == BaseMaterial3D.CULL_DISABLED else 0 if m.cull_mode == BaseMaterial3D.CULL_FRONT else HARD
	elif m is ShaderMaterial and m.shader:
		var file: String = m.shader.resource_path.get_file(); var code := RegEx.create_from_string("//[^\\n]*").sub(m.shader.code, "", true)
		if NOT_THINGS.has(file): s = 0
		elif code.contains("discard") or RegEx.create_from_string("\\bALPHA\\s*[*+]?=").search(code): s = SOFT
		elif code.contains("cull_disabled"): s = TWO
		elif code.contains("cull_front"): s = 0
	sorts[m] = s; return s


## Every drawn surface near the places, sorted by what it is made of. A mesh that is used often is one shape, used often.
func _drawn(box: AABB) -> void:
	var lots := {}
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or g.visibility_range_begin > 0.0 or _moves(g): continue
		var mesh: Mesh = null; var ats: Array[Transform3D] = []
		if g is MeshInstance3D: mesh = g.mesh; ats = [g.global_transform]
		elif g is MultiMeshInstance3D and g.multimesh:
			mesh = g.multimesh.mesh; var many: int = g.multimesh.instance_count if g.multimesh.visible_instance_count < 0 else g.multimesh.visible_instance_count
			for i in many: ats.append(g.global_transform * g.multimesh.get_instance_transform(i))
		if mesh == null: continue
		var its := mesh.get_aabb(); ats = ats.filter(func(t: Transform3D) -> bool: return absf(t.basis.determinant()) > 1e-9 and (t * its).intersects(box)); if ats.is_empty(): continue
		var by := {}
		for i in mesh.get_surface_count():
			var m := g.material_override; if m == null and g is MeshInstance3D: m = g.get_surface_override_material(i)
			if m == null: m = mesh.surface_get_material(i)
			var s := _sort(m); if s: (by.get_or_add(s, []) as Array).append(i)
		for s: int in by:
			var what := _name(g, mesh, by[s][0]); var even := true; for t in ats: even = even and t.basis.is_conformal()
			if even or ats.size() > 1:
				var shape := _shape(mesh, by[s], s); if shape.is_valid(): for t in ats: (lots.get_or_add(s, []) as Array).append([shape, t, what])
			else: var shape := _baked(_faces(mesh, by[s]), ats[0]); if shape.is_valid(): (lots.get_or_add(s, []) as Array).append([shape, Transform3D(), what])
	for s: int in lots:
		var list: Array = lots[s]
		for from in range(0, list.size(), 200):
			var b := PhysicsServer3D.body_create(); PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC); var names := []
			for q: Array in list.slice(from, from + 200): PhysicsServer3D.body_add_shape(b, q[0], q[1]); names.append(q[2])
			_into(b, s, names)


func _faces(mesh: Mesh, which: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i: int in which:
		if mesh is ArrayMesh and mesh.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES: continue
		var a := mesh.surface_get_arrays(i); if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null: continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; if a[Mesh.ARRAY_INDEX] != null and a[Mesh.ARRAY_INDEX].size() > 0: for j: int in a[Mesh.ARRAY_INDEX]: out.append(v[j])
		else: out.append_array(v)
	return out
func _shape(mesh: Mesh, which: Array, sort: int) -> RID:
	var key := "%d/%d/%s" % [mesh.get_instance_id(), sort, which]; if faces_.has(key): return faces_[key]
	faces_[key] = _baked(_faces(mesh, which), Transform3D()); keep_mesh.append(mesh); return faces_[key]
var keep_mesh := []
func _baked(f: PackedVector3Array, at: Transform3D) -> RID:
	if f.size() < 3: return RID()
	if at != Transform3D(): f = at * f; if at.basis.determinant() < 0.0: for i in range(0, f.size() - 2, 3): var q := f[i]; f[i] = f[i + 1]; f[i + 1] = q
	tris += f.size() / 3; var s := PhysicsServer3D.concave_polygon_shape_create(); PhysicsServer3D.shape_set_data(s, {"faces": f, "backface_collision": true}); if at != Transform3D(): faces_[s] = s
	return s


## What to call it: the thing it was made from, or else where it hangs and what it is made of.
func _name(g: Node, mesh: Mesh, surface: int) -> String:
	if g.has_meta("asset"): return str(g.get_meta("asset"))
	var out := PackedStringArray(); var n := g
	while n and n != main and out.size() < 3:
		if not String(n.name).begins_with("@") and not String(n.name).begins_with("_"): out.insert(0, String(n.name).rstrip("0123456789"))
		n = n.get_parent()
	var m := mesh.surface_get_material(surface); return "/".join(out) + " (%s)" % (mesh.resource_name if mesh.resource_name != "" else m.resource_name if m and m.resource_name != "" else mesh.get_class())


## A single sheet, seen from both sides: only then are the rest of the numbers worth anything.
func _check_myself() -> void:
	var up := main.human.global_position + Vector3.UP * 60.0; var m := QuadMesh.new(); m.size = Vector2(2, 2); var b := PhysicsServer3D.body_create(); PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(b, _shape(m, [0], HARD), Transform3D(Basis(), up)); PhysicsServer3D.body_add_shape(b, _shape(m, [0], HARD), Transform3D(Basis().scaled(Vector3(-1, 1, 1)), up + Vector3(5, 0, 0))); _into(b, HARD, ["sheet", "mirrored sheet"])
	await get_tree().physics_frame; await get_tree().physics_frame; await get_tree().physics_frame; var out := []
	for x: float in [0.0, 5.0]: for z: float in [2.0, -2.0]: var c := up + Vector3(x, 0, 0); out.append(_ray(c + Vector3(0.1, 0.1, z), c + Vector3(0.1, 0.1, -z), HARD, false).is_empty())
	expect(out == [false, true, false, true], "a sheet is there from in front and not from behind, mirrored or not", out); PhysicsServer3D.body_set_space(b, RID())


# ---- the three questions ---------------------------------------------------------------------------------------------------
func _ray(a: Vector3, b: Vector3, mask: int, back := true, without: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask, without); q.hit_back_faces = back; return space.intersect_ray(q)
func _by(p: Vector3, mask: int, without: Array[RID] = []) -> Array:
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = ball; q.transform.origin = p; q.collision_mask = mask; q.exclude = without; return space.intersect_shape(q, 4)
func _drawn_name(hit: Dictionary) -> String: return bodies[hit.rid][1][hit.shape]
func _solid_name(hit: Dictionary) -> String:
	var c: Node = hit.collider; if c == null: return "?"
	var o := c as CollisionObject3D; var s: Node = o.shape_owner_get_owner(o.shape_find_owner(hit.shape)); var out := PackedStringArray(); var n: Node = c
	while n and n != main and out.size() < 3: out.insert(0, String(n.name).rstrip("0123456789").trim_prefix("@")); n = n.get_parent()
	return "/".join(out) + " " + (s.shape.get_class().trim_suffix("Shape3D") if s is CollisionShape3D and s.shape else "")
func _note(kind: String, what: String, p: Vector3, at: Vector3, more := "") -> void:
	var d: Dictionary = found.get_or_add(kind + " | " + what, { "n": 0, "places": {}, "near": INF, "at": [] }); d.n += 1; d.places[p] = true; var far := p.distance_to(at)
	if far < d.near: d.near = far
	if d.at.size() < 400: d.at.append([far, p, at, more])


## Whether a direction ends at the back of something that has no back. Its neighbours must do so as well: a hair-thin gap is not a hole.
func _behind(eye: Vector3, to: Vector3) -> Dictionary:
	var any := _ray(eye, to, HARD | TWO | GROUND); if any.is_empty() or bodies[any.rid][0] == GROUND: return {}
	return any if _ray(eye, any.position + (to - eye).normalized() * 0.03, HARD | TWO, false).is_empty() else {}
func _through(p: Vector3) -> void:
	var eye := p + Vector3.UP * 1.35; var turn := randf() * 0.26
	for k in 24:
		for up: float in [-0.12, 0.05, 0.30, 0.75]:
			var a := turn + k * TAU / 24.0; var dir := Vector3(cos(a), up, sin(a)).normalized(); var h := _behind(eye, eye + dir * 60.0); if h.is_empty(): continue
			var side := dir.cross(Vector3.UP).normalized(); var top := side.cross(dir); var all := true
			for q: Vector3 in [side, -side, top, -top]: if _behind(eye, eye + (dir + q * 0.02).normalized() * 60.0).is_empty(): all = false; break
			if all: _note("through" if bodies[h.rid][0] == HARD else "hollow", _drawn_name(h), p, h.position)


func _bump(p: Vector3) -> void:
	var turn := randf() * 0.39
	for k in 16:
		var a := turn + k * TAU / 16.0; var dir := Vector3(cos(a), 0, sin(a))
		for up: float in [0.45, 1.1]:
			var from := p + Vector3.UP * up; var s := _ray(from, from + dir * 4.0, SOLID, true, moving); var way := 4.0 if s.is_empty() else from.distance_to(s.position)
			if not s.is_empty() and _by(s.position, HARD | TWO | SOFT | GROUND).is_empty(): _note("nothing", _solid_name(s), p, s.position)
			if up < 1.0: continue
			var d := _ray(from, from + dir * way, HARD | TWO); if d.is_empty() or from.distance_to(d.position) > way - 0.05: continue
			var without: Array[RID] = moving + lands; if _by(d.position, SOLID, without).is_empty(): _note("ghost", _drawn_name(d), p, d.position)


func _land(p: Vector3) -> void:
	for k in 8:
		var q := p + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5)); if not _ray(p + Vector3.UP * 3.0, q + Vector3.UP * 3.0, SOLID, true, moving).is_empty(): continue
		var s := _ray(q + Vector3.UP * 3.0, q + Vector3.DOWN * 0.6, SOLID, true, moving); var d := _ray(q + Vector3.UP * 3.0, q + Vector3.DOWN * 0.6, HARD | TWO | GROUND); if s.is_empty() or d.is_empty(): continue
		if s.position.y > d.position.y + 0.3 and _by(s.position, HARD | TWO | SOFT | GROUND).is_empty(): _note("floats", _solid_name(s), p, s.position, "%.1f m over it" % (s.position.y - d.position.y))
		elif d.position.y > s.position.y + 0.3: var without: Array[RID] = moving + lands; if _by(d.position, SOLID, without).is_empty(): _note("sinks", _drawn_name(d), p, d.position, "%.1f m into it" % (d.position.y - s.position.y))


func _report(n: int) -> void:
	var keys := found.keys(); keys.sort_custom(func(a: String, b: String) -> bool: return found[a].places.size() > found[b].places.size()); var out := []; var show := {}; var sum := {}
	for k: String in keys:
		var d: Dictionary = found[k]; var kind := k.get_slice(" | ", 0); d.at.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); sum[kind] = int(sum.get(kind, 0)) + d.n
		var some := []; for q: Array in d.at: if some.size() < 6 and some.all(func(w: Array) -> bool: return (w[2] as Vector3).distance_to(q[2]) > 3.0): some.append(q)
		out.append({ "kind": kind, "what": k.trim_prefix(kind + " | "), "n": d.n, "places": d.places.size(), "near": snappedf(d.near, 0.01), "at": some.map(func(q: Array) -> Array: return [snappedf(q[1].x, 0.01), snappedf(q[1].y, 0.01), snappedf(q[1].z, 0.01), snappedf(q[2].x, 0.01), snappedf(q[2].y, 0.01), snappedf(q[2].z, 0.01), q[3]]) })
		show[kind] = int(show.get(kind, 0)) + 1; if show[kind] <= int(arg("--show", "30")): print("SEEN | %-8s| %-60s| from %4d places, %5d times, nearest %5.2f m | %s" % [kind, k.trim_prefix(kind + " | "), d.places.size(), d.n, d.near, some.slice(0, 2).map(func(q: Array) -> String: return "%s > %s %s" % [q[1].snappedf(0.1), q[2].snappedf(0.1), q[3]])])
	say("all", "%d places: %s" % [n, sum]); if arg("--out", "") != "": var f := FileAccess.open(arg("--out", ""), FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close()
	var by := {}; for m: Material in sorts: var c := "%s %s" % [{ 0: "-", HARD: "HARD", TWO: "TWO", SOFT: "SOFT" }[sorts[m]], m.shader.resource_path.get_file() if m is ShaderMaterial and m.shader else "plain"]; by[c] = int(by.get(c, 0)) + 1
	say("materials", by)
