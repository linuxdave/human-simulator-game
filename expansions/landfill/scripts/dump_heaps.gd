class_name DumpHeaps extends Node3D
## The rubbish itself: heaps in crowds, one MultiMesh for each kind in each square of ground, and under every heap a skin of heights that one walks on.
## Where they lie comes from tools/landfill/layout.py, what they are made of from tools/landfill/heaps.py.

const CELL := 16.0
const NEAR := 95.0				# how far the flat litter is drawn
const SHADE := 46.0				# beyond this a heap casts no shadow of its own; it keeps the one that was baked into it
const FAR := 330.0				# and the heaps
var skins := {}
var count := 0


func setup(d: Dictionary) -> void:
	var look: Material = load("res://assets/landfill/things.tres"); var solid := {}
	for k: String in d.skins: skins[k] = _skin(d.skins[k])
	for k: String in d.heaps:
		var mesh: Mesh = load("res://assets/landfill/mesh/heap_%s.res" % k); var cells := {}; var flat := k.begins_with("spill"); var cell := CELL * (1.5 if flat else 1.0); mesh.surface_set_material(0, look)
		for h: Array in d.heaps[k]: (cells.get_or_add(Vector2i(floori(h[0] / cell), floori(h[2] / cell)), []) as Array).append(h)
		for c: Vector2i in cells:
			var list: Array = cells[c]; var mid := Vector3((c.x + 0.5) * cell, float(list[0][1]), (c.y + 0.5) * cell); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = list.size()
			for i in list.size():
				var t := place(list[i]); mm.set_instance_transform(i, Transform3D(t.basis, t.origin - mid)); count += 1
				if flat: continue
				var q := Vector2i(floori(t.origin.x / 48.0), floori(t.origin.z / 48.0))
				if not solid.has(q): var b := StaticBody3D.new(); b.name = "Heaps_%d_%d" % [q.x, q.y]; b.collision_layer = 1; b.collision_mask = 0; b.set_meta("rubbish", true); solid[q] = b
				var s := CollisionShape3D.new(); s.shape = skins[k]; s.transform = t; solid[q].add_child(s)
			for far in 2:
				var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.position = mid; g.visibility_range_begin = SHADE * far; g.visibility_range_end = SHADE if not far else NEAR if flat else FAR; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; g.set_meta("asset", "heap_" + k); add_child(g)
	for q: Vector2i in solid: add_child(solid[q])


## x, y, z, turn, size, and which way the ground leans there.
static func place(h: Array) -> Transform3D:
	var n := Vector3(h[5], 1.0, h[6]); n.y = sqrt(maxf(1.0 - n.x * n.x - n.z * n.z, 0.1)); n = n.normalized(); var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, deg_to_rad(h[3]))
	return Transform3D(b.scaled(Vector3.ONE * float(h[4])), Vector3(h[0], h[1], h[2]))


static func _skin(d: Dictionary) -> ConcavePolygonShape3D:
	var n := int(d.n); var step := float(d.step); var h: Array = d.h; var f := PackedVector3Array(); var at := func(i: int, j: int) -> Vector3: return Vector3((i - (n - 1) * 0.5) * step, h[i * n + j], (j - (n - 1) * 0.5) * step)
	for i in n - 1:
		for j in n - 1:
			if maxf(maxf(h[i * n + j], h[(i + 1) * n + j]), maxf(h[i * n + j + 1], h[(i + 1) * n + j + 1])) < -0.12: continue
			var a: Vector3 = at.call(i, j); var b: Vector3 = at.call(i + 1, j); var c: Vector3 = at.call(i + 1, j + 1); var e: Vector3 = at.call(i, j + 1); f.append_array([a, b, c, a, c, e])
	var s := ConcavePolygonShape3D.new(); s.backface_collision = false; s.set_faces(f); return s
