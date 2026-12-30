class_name Wheat extends Node3D
## A square field of wheat that stays flat where somebody has been. It is drawn in patches: thick stalks with ears close by, simpler ones further off.

const RINGS := [{ "gap": 0.150, "cells": 36, "reach": 12.0, "inner": 0.0, "stalks": 2, "parts": 3, "wide": 1.0, "canopy": 0 }, { "gap": 0.27, "cells": 30, "reach": 32.0, "inner": 11.0, "stalks": 3, "parts": 2, "wide": 2.1, "canopy": 6 }, { "gap": 0.62, "cells": 24, "reach": 190.0, "inner": 30.0, "stalks": 5, "parts": 1, "wide": 5.0, "canopy": 26 }]
const DOTS := 320				# the picture of what is flat
var land: Terrain
var mat: ShaderMaterial
var middle := Vector2.ZERO
var side := 40.0
var yaw := 0.0
var flat: Image
var _tex: ImageTexture
var _patches: Array[Dictionary] = []		# {node, ring, middle}
var _new := false
var _wait := 0.0
var _low := 0.0; var _high := 0.0


func setup(t: Terrain, plan: Dictionary) -> void:
	land = t; middle = Vector2(plan.at[0], plan.at[1]); side = plan.size; yaw = deg_to_rad(plan.yaw); mat = ShaderMaterial.new(); mat.shader = preload("res://shaders/wheat.gdshader"); t.share(mat); flat = Image.create(DOTS, DOTS, false, Image.FORMAT_RGBA8); flat.fill(Color(0.5, 0.5, 0, 1)); _tex = ImageTexture.create_from_image(flat)
	mat.set_shader_parameter("middle", middle); mat.set_shader_parameter("turn", Vector2(cos(yaw), sin(yaw))); mat.set_shader_parameter("half_side", side * 0.5); mat.set_shader_parameter("trod", _tex); _low = INF; _high = -INF
	for j in 9: for i in 9: var p := out(Vector2(i - 4, j - 4) * side / 8.0); var y := t.height_at(p.x, p.y); _low = minf(_low, y); _high = maxf(_high, y)
	set_amount(1.0)


func out(l: Vector2) -> Vector2: return middle + Vector2(l.x * cos(yaw) + l.y * sin(yaw), -l.x * sin(yaw) + l.y * cos(yaw))		# from the field's own corner of the world to the real one
func within(x: float, z: float) -> Vector2: var d := Vector2(x, z) - middle; return Vector2(d.x * cos(yaw) - d.y * sin(yaw), d.x * sin(yaw) + d.y * cos(yaw))
func has(p: Vector3) -> bool: var l := within(p.x, p.z); return absf(l.x) < side * 0.5 and absf(l.y) < side * 0.5 and p.y < _high + 2.0


func set_amount(amount: float) -> void:
	for p in _patches: p.node.queue_free()
	_patches.clear(); if amount <= 0.0: return
	var few := 1.0 / sqrt(clampf(amount, 0.2, 1.6))
	for r in RINGS.size():
		var ring: Dictionary = RINGS[r]; var gap: float = ring.gap * few; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = Wheat.stalks(ring.stalks, ring.parts, ring.wide * clampf(few, 0.8, 1.5), gap, ring.canopy); m.instance_count = ring.cells * ring.cells; var n := int(ceil(side / (gap * ring.cells))); var s: float = gap * ring.cells
		for j in n: for i in n:
			var g := MultiMeshInstance3D.new(); g.multimesh = m; g.material_override = mat; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; g.visible = false; add_child(g)
			var c := out(Vector2(i + 0.5, j + 0.5) * s - Vector2.ONE * side * 0.5); var w := s * 0.75 + 0.6; g.custom_aabb = AABB(Vector3(c.x - w, _low - 0.3, c.y - w), Vector3(w * 2.0, _high - _low + 1.9, w * 2.0))
			g.set_instance_shader_parameter("gap", gap); g.set_instance_shader_parameter("side", float(ring.cells)); g.set_instance_shader_parameter("first", Vector2(i, j) * ring.cells); g.set_instance_shader_parameter("reach", ring.reach); g.set_instance_shader_parameter("inner", ring.inner); _patches.append({ "node": g, "ring": ring, "at": c, "half": s * 0.72 })


func _process(dt: float) -> void:
	_wait -= dt; if _new and _wait <= 0.0: _wait = 0.06; _new = false; _tex.update(flat)
	var c := get_viewport().get_camera_3d(); if c == null: return
	var e := c.global_position; var o := World.second_eye(e); var away := _away(e) and _away(o)
	if away: if not _gone: _gone = true; for p in _patches: p.node.visible = false
	if away: return
	_gone = false; mat.set_shader_parameter("eye", e); mat.set_shader_parameter("eye2", o); for p in _patches: p.node.visible = _seen(e, p) if e == o else (_seen(e, p) or _seen(o, p))


## From so far away none of it is to be seen, and then nothing has to be worked out for it either.
var _gone := false
func _away(e: Vector3) -> bool: return Vector2(e.x, e.z).distance_to(middle) > float(RINGS[-1].reach) + side
func _seen(e: Vector3, p: Dictionary) -> bool: var d := Vector2(e.x, e.z).distance_to(p.at); return Vector2(maxf(d - p.half, 0.0), maxf(e.y - _high, 0.0)).length() < p.ring.reach and Vector2(d + p.half, maxf(e.y - _low, 0.0)).length() > p.ring.inner


## Flattens a round spot; way is where the stalks fall towards.
func tread(p: Vector3, way: Vector2, radius: float) -> void:
	var l := within(p.x, p.z); if absf(l.x) > side * 0.5 + radius or absf(l.y) > side * 0.5 + radius: return
	var w := Vector2(way.x, way.y).normalized() if way.length() > 0.05 else Vector2(0.7, 0.7); var k := DOTS / side; var c := (l + Vector2.ONE * side * 0.5) * k; var r := radius * k; _new = true
	for y in range(maxi(int(c.y - r), 0), mini(int(c.y + r) + 2, DOTS)):
		for x in range(maxi(int(c.x - r), 0), mini(int(c.x + r) + 2, DOTS)):
			var f := clampf((r - Vector2(x + 0.5 - c.x, y + 0.5 - c.y).length()) / (r * 0.3) , 0.0, 1.0); if f <= 0.0: continue
			var o := flat.get_pixel(x, y); if f >= o.b * 0.9: flat.set_pixel(x, y, Color(w.x * 0.5 + 0.5, w.y * 0.5 + 0.5, maxf(f, o.b), 1.0))


func flat_at(p: Vector3) -> float: var l := (within(p.x, p.z) / side + Vector2.ONE * 0.5) * DOTS; return flat.get_pixel(clampi(int(l.x), 0, DOTS - 1), clampi(int(l.y), 0, DOTS - 1)).b


## A few stalks, each with an ear, a beard and a leaf. Those further off also have a roof of leaning ears and a dark floor under it, so that the field is closed when it is seen from above.
static func stalks(n: int, parts: int, wide: float, gap: float, canopy: int) -> ArrayMesh:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var nn := PackedVector3Array(); var idx := PackedInt32Array(); var r := RandomNumberGenerator.new(); r.seed = 11
	for b in n:
		var a := TAU * (b + r.randf() * 0.7) / n; var o := Vector3(r.randf() - 0.5, 0, r.randf() - 0.5) * gap * 0.9; var s := Vector3(cos(a), 0, sin(a)); var f := Vector3(-s.z, 0, s.x); var h := r.randf_range(0.88, 1.0); var lean := f * r.randf_range(0.02, 0.09); var w := 0.0045 * wide
		var at := func(t: float) -> Vector3: return o + Vector3.UP * h * t + lean * t * t
		var strip := func(rows: Array, across: Vector3, kind: float) -> void:
			var k := v.size()
			for q: Array in rows: v.append(q[0] - across * q[1]); v.append(q[0] + across * q[1]); uv.append(Vector2(kind, q[0].y)); uv.append(Vector2(kind, q[0].y)); nn.append(Vector3(-1, 0, 0)); nn.append(Vector3(1, 0, 0))
			for i in rows.size() - 1: var j := k + i * 2; idx.append_array([j, j + 1, j + 3, j, j + 3, j + 2])
		strip.call([[at.call(0.0), w], [at.call(0.88), w * 0.7]] if parts < 3 else [[at.call(0.0), w], [at.call(0.45), w * 0.9], [at.call(0.88), w * 0.7]], s, 0.0)
		var e := 0.0105 * lerpf(1.0, wide, 0.8); strip.call([[at.call(0.86), e * 0.4], [at.call(0.92), e], [at.call(1.03), e * 0.15]], s, 1.0)
		if parts >= 2: strip.call([[at.call(0.86), e * 0.4], [at.call(0.92), e], [at.call(1.03), e * 0.15]], f, 1.0)
		if parts >= 2: var l := r.randf_range(0.35, 0.6); var out_ := (f + s * r.randf_range(-0.8, 0.8)).normalized(); strip.call([[at.call(l), w * 1.6], [at.call(l + 0.14) + out_ * 0.09, w * 1.8], [at.call(l + 0.10) + out_ * 0.20, 0.0005]], out_.cross(Vector3.UP), 0.4)
		if parts >= 3: for i in 5: var t := 0.90 + 0.03 * i; var way: Vector3 = (s * float([-1.0, 1.0, 0.0, -0.6, 0.6][i]) + f * float([0.3, -0.3, 0.9, -0.8, 0.7][i])) * 0.045; strip.call([[at.call(t), 0.0016 * wide], [at.call(t) + way + Vector3.UP * 0.12, 0.0003]], s, 0.9)
	for c in canopy:
		var a := TAU * (c + r.randf() * 0.8) / canopy; var s := Vector3(cos(a), 0, sin(a)); var f := Vector3(-s.z, 0, s.x); var o := (s * (0.05 + 0.62 * sqrt(r.randf()))) * gap + Vector3.UP * r.randf_range(0.66, 0.88); var l := 0.10 + gap * r.randf_range(0.30, 0.48); var w := 0.012 + gap * r.randf_range(0.035, 0.06); var tip := o + (f * r.randf_range(0.7, 1.0) + s * r.randf_range(-0.6, 0.6)) * l + Vector3.UP * r.randf_range(0.05, 0.20); var k := v.size()
		for q: Vector3 in [o - s * w, o + s * w, tip]: v.append(q); uv.append(Vector2(1.0, q.y)); nn.append(Vector3(0, 1, 0))
		idx.append_array([k, k + 1, k + 2])
	if canopy > 0:
		var k := v.size(); var h := gap * 0.76
		for q: Vector2 in [Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]: v.append(Vector3(q.x, 0.34, q.y)); uv.append(Vector2(2.0, 0.34)); nn.append(Vector3(0, 1, 0))
		idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m
