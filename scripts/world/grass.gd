class_name Grass extends Node3D
## Grass, in square patches round the player. A patch exists only where grass grows, and the engine skips patches that are out of sight. The shader places every blade by itself.

const RINGS := [{ "gap": 0.150, "cells": 48, "reach": 15.0, "inner": 0.0, "size": 1.0, "blade": [4, 4, 0.020, 0.36] }, { "gap": 0.33, "cells": 40, "reach": 38.0, "inner": 14.0, "size": 1.12, "blade": [4, 2, 0.040, 0.36] }, { "gap": 0.85, "cells": 32, "reach": 95.0, "inner": 36.0, "size": 1.3, "blade": [3, 1, 0.16, 0.34] }]
const MARGIN := 2.0		# metres the player may move before the patches are looked at again
var land: Terrain
var mat: ShaderMaterial
var _clump: Array[MultiMesh] = []
var _gap: Array[float] = []
var _up: Array[Dictionary] = []		# for each ring: patch -> its node
var _spare: Array[Node] = []
var _known := {}		# patches already looked up: Vector3i(ring, x, z) -> AABB, or an empty one where nothing grows
var _last := Vector2.INF
var _last2 := Vector2.INF


func setup(t: Terrain) -> void:
	land = t; mat = ShaderMaterial.new(); mat.shader = preload("res://shaders/grass.gdshader"); t.share(mat)
	set_amount(1.0)


## How thick the grass is: 0 none, 1 normal, 1.5 lush.
func set_amount(amount: float) -> void:
	for r in _up: for k: Vector2i in r: r[k].queue_free()
	for s in _spare: s.queue_free()
	_up.clear(); _spare.clear(); _known.clear(); _clump.clear(); _gap.clear(); _last = Vector2.INF
	if amount <= 0.0: return
	for r: Dictionary in RINGS: var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = Grass.blade(r.blade[0], r.blade[1], r.blade[2], r.blade[3]); m.instance_count = r.cells * r.cells; _clump.append(m); _gap.append(r.gap / sqrt(amount)); _up.append({})


## Round one pair of eyes, or two.
func follow(one: Vector2, two: Vector2) -> void:
	mat.set_shader_parameter("eye", one); mat.set_shader_parameter("eye2", two)
	if one.distance_to(_last) < MARGIN * 0.8 and two.distance_to(_last2) < MARGIN * 0.8: return
	_last = one; _last2 = two; var both: Array[Vector2] = [one]; if two.distance_to(one) > 0.5: both.append(two)
	for r in _up.size():
		var ring: Dictionary = RINGS[r]; var s: float = _gap[r] * ring.cells; var far: float = ring.reach + MARGIN; var want := {}
		for e in both:
			var lo := ((e - Vector2.ONE * far) / s).floor(); var hi := ((e + Vector2.ONE * far) / s).floor()
			for j in range(int(lo.y), int(hi.y) + 1):
				for i in range(int(lo.x), int(hi.x) + 1):
					var a := Vector2(i, j) * s; var near_ := e.distance_to(e.clamp(a, a + Vector2.ONE * s)); if near_ > far or _covered(both, a, s, ring.inner - 1.5 - MARGIN): continue
					var k := Vector2i(i, j); if _box(r, k, s).size.x > 0.0: want[k] = true
		for k: Vector2i in _up[r].keys(): if not want.has(k): _up[r][k].visible = false; _spare.append(_up[r][k]); _up[r].erase(k)
		for k: Vector2i in want: if not _up[r].has(k): _up[r][k] = _patch(r, k, s)


## True if the whole patch lies where a finer ring already is.
func _covered(eyes: Array[Vector2], a: Vector2, s: float, inner: float) -> bool:
	for e in eyes: if ((e - a - Vector2.ONE * s * 0.5).abs() + Vector2.ONE * s * 0.5).length() < inner: return true
	return false


func _patch(r: int, k: Vector2i, s: float) -> MultiMeshInstance3D:
	var g: MultiMeshInstance3D
	if _spare.size(): g = _spare.pop_back()
	else: g = MultiMeshInstance3D.new(); g.material_override = mat; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(g)
	var ring: Dictionary = RINGS[r]; g.multimesh = _clump[r]; g.custom_aabb = _box(r, k, s); g.visible = true
	g.set_instance_shader_parameter("gap", _gap[r]); g.set_instance_shader_parameter("side", float(ring.cells)); g.set_instance_shader_parameter("first", Vector2(k) * ring.cells); g.set_instance_shader_parameter("reach", ring.reach); g.set_instance_shader_parameter("inner", ring.inner); g.set_instance_shader_parameter("size", ring.size); return g


## The space a patch takes up, or nothing at all where no grass grows.
func _box(r: int, k: Vector2i, s: float) -> AABB:
	var key := Vector3i(r, k.x, k.y); if _known.has(key): return _known[key]
	var a := Vector2(k) * s; var grows := false; var lo := INF; var hi := -INF; var l := land.land_at(a.x + s * 0.5, a.y + s * 0.5); var q := (a - l.origin) / (l.spacing * 8.0); var w := s / (l.spacing * 8.0); var n := l.small.get_width()
	for y in range(maxi(int(q.y), 0), mini(int(q.y + w) + 1, n)): for x in range(maxi(int(q.x), 0), mini(int(q.x + w) + 1, n)): grows = grows or l.small.get_pixel(x, y).r > 0.0
	if grows: for j in 9: for i in 9: var h := land.height_at(a.x + s * i / 8.0, a.y + s * j / 8.0); lo = minf(lo, h); hi = maxf(hi, h)
	_known[key] = AABB(Vector3(a.x - 0.5, lo - 1.0, a.y - 0.5), Vector3(s + 1.0, hi - lo + 2.6, s + 1.0)) if grows else AABB(); return _known[key]


static func blade(blades: int, parts: int, width: float, height: float) -> ArrayMesh:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var n := PackedVector3Array(); var idx := PackedInt32Array(); var r := RandomNumberGenerator.new(); r.seed = 5
	for b in blades:
		var a := TAU * b / blades + r.randf() * 0.8; var o := Vector3(cos(a), 0, sin(a)) * (0.0 if blades == 1 else 0.055); var side := Vector3(-sin(a), 0, cos(a)); var lean := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.05, 0.22); var h := height * r.randf_range(0.7, 1.1); var k := v.size()
		for i in parts + 1:
			var t := float(i) / parts; var w := width * (1.0 - t * t) * 0.5; var p := o + lean * t * t + Vector3.UP * h * t
			if i == parts: v.append(p); uv.append(Vector2(0.5, 1)); n.append(Vector3(0, 1, 0))
			else: v.append(p - side * w); v.append(p + side * w); uv.append(Vector2(0, t)); uv.append(Vector2(1, t)); n.append(Vector3(-1, 0, 0)); n.append(Vector3(1, 0, 0))
			if i > 0 and i < parts: idx.append_array([k + i * 2 - 2, k + i * 2 - 1, k + i * 2 + 1, k + i * 2 - 2, k + i * 2 + 1, k + i * 2])
			if i == parts: idx.append_array([k + i * 2 - 2, k + i * 2 - 1, k + i * 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m
