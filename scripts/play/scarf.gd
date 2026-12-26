class_name Scarf extends Node3D
## An extremely long scarf. A string of points that remember where they were, pulled along by the neck, blown about by moving.

const N := 17
const GAP := 0.105
const WIDE := 0.085
var rig: HumanRig
var at := PackedVector3Array()
var was := PackedVector3Array()
var mesh := ArrayMesh.new()
var wrap: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	top_level = true; physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; global_transform = Transform3D(); var g := MeshInstance3D.new(); g.mesh = mesh; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.custom_aabb = AABB(Vector3(-600, -40, -900), Vector3(1200, 160, 1800)); g.ignore_occlusion_culling = true; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/scarf.gdshader"); g.material_override = m; add_child(g)
	wrap = MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.052; t.outer_radius = 0.122; t.rings = 28; t.ring_segments = 12; wrap.mesh = t; wrap.material_override = m; wrap.set_instance_shader_parameter("round_neck", 1.0); wrap.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; add_child(wrap); at.resize(N); was.resize(N); var a := _knot(); for i in N: at[i] = a + Vector3.DOWN * GAP * i * 0.3; was[i] = at[i]


func _knot() -> Vector3: return rig.sk.global_transform * (rig.pose[rig.b.neck] * Vector3(0.03, 0.045, -0.085))


func _process(dt: float) -> void:
	dt = clampf(dt, 0.004, 0.034); _t += dt; var h := rig.human; var a := _knot(); if a.distance_to(at[0]) > 3.0: for i in N: at[i] = a + Vector3.DOWN * GAP * i * 0.3; was[i] = at[i]
	wrap.global_transform = rig.sk.global_transform * rig.pose[rig.b.neck] * Transform3D(Basis(), Vector3(0, 0.055, 0)); var back := -h.facing(); var ground := h.global_position.y + 0.04; var axis := h.global_position; var keep := exp(-dt * 1.9)
	for i in range(1, N):
		var v := (at[i] - was[i]) * keep; was[i] = at[i]; var flutter := Vector3(sin(_t * 7.0 + i * 0.9), 0.6 * sin(_t * 9.0 + i * 1.3), cos(_t * 6.0 + i * 1.1)) * minf(h.velocity.length() * 0.5, 7.0) * float(i) / N; at[i] += v + (Vector3.DOWN * 7.0 + back * 0.6 + flutter) * dt * dt
	at[0] = a; was[0] = a
	for k in 7:
		for i in range(1, N):
			var d := at[i] - at[i - 1]; var l := maxf(d.length(), 0.0001); var c := d * ((l - GAP) / l); at[i] -= c * (1.0 if i == 1 else 0.5); if i > 1: at[i - 1] += c * 0.5
	for i in range(2, N):		# round the back, not through it
		var p := at[i]; var r := Vector2(p.x - axis.x, p.z - axis.z); if p.y < a.y + 0.05 and p.y > axis.y + 0.4 and r.length() < 0.185: r = (r if r.length() > 0.01 else Vector2(back.x, back.z)).normalized() * 0.185; at[i].x = axis.x + r.x; at[i].z = axis.z + r.y
		at[i].y = maxf(at[i].y, ground)
	_draw_it(back)


func _draw_it(back: Vector3) -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array(); var side := Vector3(-back.z, 0, back.x)
	for i in N:
		var d := (at[mini(i + 1, N - 1)] - at[maxi(i - 1, 0)]).normalized(); side = (side - d * side.dot(d)).normalized() if absf(side.dot(d)) < 0.98 else side; var up := side.cross(d).normalized(); var w := WIDE * (0.6 + 0.4 * smoothstep(0.0, 3.0, i)); for s in 2: v.append(at[i] + side * w * (1.0 if s == 0 else -1.0)); n.append(up); uv.append(Vector2(s, i * GAP))
		if i: var k := i * 2; idx.append_array([k - 2, k, k - 1, k, k + 1, k - 1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = idx; mesh.clear_surfaces(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
