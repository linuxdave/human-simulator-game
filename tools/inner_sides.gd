extends Node3D
## Some models have only an outer side: from inside the jungle temple one looked through its roof into the sky, and the cloth of the stalls was not there for whoever stood under it.
## For every place one can get to in and around these models (lists of tests/world_polish/traps.gd) this looks for surfaces that turn their back to the eye, and gives just those a second side of
## their own, a finger's breadth further in, with its own light and shade.
##   godot --headless --path . res://tools/inner_sides.tscn -- --places <folder with sweltering.good and mooring.good>
const MODELS := { "sweltering": ["jungle/temple", "jungle/hut"], "mooring": ["farm/hayshed", "farm/farmhouse"] }
const DEEP := 0.015
const FAR := 22.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var folder := a[a.find("--places") + 1]; seed(3)
	for land: String in MODELS:
		var f := FileAccess.open(folder.path_join(land + ".good"), FileAccess.READ); var places: PackedVector3Array = f.get_var(); f.close(); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/%s.json" % land))
		for key: String in MODELS[land]:
			var m := Packs.mesh(key.get_slice("/", 0), key.get_slice("/", 1)); var box := m.get_aabb().grow(5.0); var eyes := PackedVector3Array()
			for it: Dictionary in d.items:
				if it.pack + "/" + it.asset != key: continue
				var x: Array = it.x; var back := Transform3D(Vector3(x[0], x[1], x[2]), Vector3(x[3], x[4], x[5]), Vector3(x[6], x[7], x[8]), Vector3(x[9], x[10], x[11])).affine_inverse()
				for p in places: if box.has_point(back * p): eyes.append(back * (p + Vector3.UP * 0.5))
			await _inside(key, m, eyes)
	get_tree().quit()


func _inside(key: String, m: Mesh, eyes: PackedVector3Array) -> void:
	var body := StaticBody3D.new(); add_child(body); var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(m.get_faces()); var c := CollisionShape3D.new(); c.shape = sh; body.add_child(c); await get_tree().physics_frame; await get_tree().physics_frame
	var space := get_world_3d().direct_space_state; var some := []		# the eyes: standing, and at the top of a jump, as far as there is room for the head
	for e in eyes: for up: float in [1.0, 2.7]: if space.intersect_ray(PhysicsRayQueryParameters3D.create(e, e + Vector3.UP * (up + 0.2))).is_empty(): some.append(e + Vector3.UP * up)
	var out := ArrayMesh.new(); var all := 0; var area := 0.0; var missing := []; var lean := {}		# which way every corner moves: the same for all that meet there, so no seam opens
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s) as BaseMaterial3D; if mat == null or mat.cull_mode == BaseMaterial3D.CULL_DISABLED or mat.transparency: continue
		var arr := m.surface_get_arrays(s); var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]; var nor: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]; var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]; var some_here := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var p := v[idx[t]]; var q := v[idx[t + 1]]; var r := v[idx[t + 2]]; var out_ := -(q - p).cross(r - p); if out_.length() < 0.0004: continue
			var size := out_.length() * 0.5; out_ = out_.normalized(); if not _seen(space, _spots(p, q, r), out_, some): continue
			some_here.append(t); area += size; for o: Vector3 in [p, q, r]: var w := Vector3i((o * 500.0).round()); lean[w] = lean.get(w, Vector3.ZERO) + out_ * size
		if not some_here.is_empty(): missing.append([mat.resource_name, some_here, v, uv, nor, idx]); all += some_here.size()
	for e: Array in missing:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t: int in e[1]:
			for k: int in [0, 2, 1]: var i: int = e[5][t + k]; var at: Vector3 = e[2][i]; st.set_uv(e[3][i]); st.set_normal(-(e[4][i] as Vector3)); st.add_vertex(at - (lean[Vector3i((at * 500.0).round())] as Vector3).normalized() * DEEP)
		st.index(); st.generate_tangents(); st.commit(out); out.surface_set_name(out.get_surface_count() - 1, e[0])
	body.queue_free(); out.resource_name = key.get_slice("/", 1) + "__wall"; var err := -1; if all: err = ResourceSaver.save(out, "res://assets/walls/%s.res" % key.get_slice("/", 1), ResourceSaver.FLAG_COMPRESS)
	print("%s: from %d of %d places %d triangles seem to be missing, %.1f m2, in %d materials, saved %d" % [key, some.size(), eyes.size(), all, area, out.get_surface_count(), err])


## Points all over a triangle, no more than a forearm apart.
func _spots(p: Vector3, q: Vector3, r: Vector3) -> Array:
	var out := []; var mid := (p + q + r) / 3.0; var n := clampi(ceili(maxf(p.distance_to(q), maxf(q.distance_to(r), r.distance_to(p))) / 0.35), 2, 16)
	for i in n + 1: for j in n + 1 - i: out.append((p + (q - p) * i / float(n) + (r - p) * j / float(n)).lerp(mid, 0.05))
	return out
## Does the back of a surface face any of the eyes, with nothing in between?
func _seen(space: PhysicsDirectSpaceState3D, points: Array, out: Vector3, eyes: Array) -> bool:
	for p: Vector3 in points:
		for e: Vector3 in eyes:
			var way := e - p; if way.dot(out) > -0.05 or way.length_squared() > FAR * FAR: continue
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(e, p + way.normalized() * 0.02)).is_empty(): return true
	return false
