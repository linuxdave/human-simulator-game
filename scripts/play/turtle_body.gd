class_name TurtleBody extends Node3D
## How a turtle looks and moves: a wide old walk, slow blinks, and everything tucked in when it is startled.

static var _doc: PackedScene
var sk: Skeleton3D
var b := {}
var rest := {}
var speed := 0.0
var tucked := false			# at home
var target := Vector3.INF	# what it is looking at
var wave := 0.0
var talk := 0.0				# seconds of talking left
var doze := 0.0				# 1: asleep
var beat := 0.0				# so that they do not all blink at once
var _t := 0.0
var _phase := 0.0
var _in := 0.0
var _blink := 2.0
var _look := Vector2.ZERO
var _eyes: ShaderMaterial


static func make(d: Dictionary) -> TurtleBody:
	var o := TurtleBody.new(); if _doc == null: _doc = load("res://assets/turtle/turtle.gltf")
	var s := _doc.instantiate(); o.add_child(s); o.sk = s.find_children("*", "Skeleton3D", true, false)[0]; o.beat = randf() * 9.0; o._t = o.beat
	for i in o.sk.get_bone_count(): o.b[o.sk.get_bone_name(i)] = i; o.rest[o.sk.get_bone_name(i)] = o.sk.get_bone_rest(i).origin
	var skin := ShaderMaterial.new(); skin.shader = preload("res://shaders/turtle_skin.gdshader"); var shell := ShaderMaterial.new(); shell.shader = preload("res://shaders/turtle_shell.gdshader"); var plate := StandardMaterial3D.new(); plate.albedo_color = Color(0.80, 0.68, 0.40); plate.roughness = 0.45; o._eyes = ShaderMaterial.new(); o._eyes.shader = preload("res://shaders/turtle_eye.gdshader")
	if d.has("tone"): skin.set_shader_parameter("tone", Color(d.tone))
	if d.has("shell"): shell.set_shader_parameter("dark", Color(d.shell[0])); shell.set_shader_parameter("light", Color(d.shell[1]))
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): var n := String(m.name).trim_prefix("m_"); m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; m.custom_aabb = AABB(Vector3(-1, -0.8, -1), Vector3(2, 2.8, 2)); m.material_override = { "skin": skin, "lids": skin, "shell": shell, "plate": plate, "eyes": o._eyes }[n]; if n in ["eyes", "lids"]: m.visibility_range_end = 40.0
	for w: Dictionary in d.get("wear", []):
		var a := BoneAttachment3D.new(); a.bone_name = w.get("bone", "head"); o.sk.add_child(a); var g := MeshInstance3D.new(); g.mesh = Packs.mesh(w.pack, w.mesh); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; var at: Array = w.get("at", []); var home := o.sk.get_bone_global_rest(o.b[a.bone_name]).origin; var r: Array = w.get("turn", [0, 0, 0])
		g.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(r[0]), deg_to_rad(r[1]), deg_to_rad(r[2]))).scaled(Vector3.ONE * float(w.get("k", 1.0))), (Vector3(at[0], at[1], at[2]) if at.size() == 3 else Vector3.ZERO) - home); a.add_child(g)
	o.scale = Vector3.ONE * float(d.get("k", 1.0)); return o


func _bend(n: String, r: Vector3, move := Vector3.ZERO, k := 1.0) -> void: var i: int = b[n]; sk.set_bone_pose_rotation(i, Quaternion.from_euler(r)); sk.set_bone_pose_position(i, rest[n] + move); sk.set_bone_pose_scale(i, Vector3.ONE * maxf(k, 0.05))
func say_for(secs: float) -> void: talk = secs


func animate(dt: float) -> void:
	_t += dt; talk = maxf(talk - dt, 0.0); wave = maxf(wave - dt, 0.0); _in = move_toward(_in, 1.0 if tucked else 0.0, dt * (5.5 if tucked else 1.1)); var e := smoothstep(0.0, 1.0, _in); var out := 1.0 - e
	var go := smoothstep(0.02, 0.25, speed) * out; _phase = fposmod(_phase + speed * dt / 0.62, 1.0); var s := sin(_phase * TAU); var breath := sin(_t * 1.3) * 0.012
	var want := Vector2(sin(_t * 0.23) * 0.35, sin(_t * 0.31) * 0.06)
	if target.is_finite() and doze < 0.5: var l := global_transform.affine_inverse() * target - Vector3(0, 1.25, 0.2); want = Vector2(clampf(atan2(l.x, maxf(l.z, 0.05)), -1.15, 1.15), clampf(-atan2(l.y, Vector2(l.x, l.z).length()), -0.55, 0.45))
	if doze > 0.5: want = Vector2(0.12, 0.42 + breath * 3.0)
	_look = _look.lerp(want, 1.0 - exp(-dt * 2.4)); var nod := sin(_t * 9.0) * 0.05 * minf(talk, 1.0) + absf(s) * 0.05 * go
	_bend("body", Vector3(0.04 * go + breath, s * 0.07 * go, s * 0.085 * go), Vector3(0, absf(cos(_phase * TAU)) * 0.022 * go, 0))
	_bend("neck", Vector3(_look.y * 0.45 + nod, _look.x * 0.42, 0), Vector3(0, -0.30 * e, -0.16 * e), lerpf(1.0, 0.75, e)); _bend("head", Vector3(_look.y * 0.55 - nod * 0.5, _look.x * 0.52, sin(_t * 0.5) * 0.05 - s * 0.05 * go), Vector3(0, -0.14 * e, -0.12 * e), lerpf(1.0, 0.62, e))
	_blink -= dt; if _blink < -0.28: _blink = randf_range(2.2, 6.0)
	var shut := 0.0 if _blink > 0.0 else sin(clampf(-_blink / 0.28, 0.0, 1.0) * PI); shut = maxf(shut, doze); _bend("lids", Vector3(lerpf(-0.62, 1.10, shut), 0, 0)); _bend("jaw", Vector3((0.10 + 0.16 * sin(_t * 15.0) + 0.08 * sin(_t * 23.0)) * minf(talk * 3.0, 1.0) + (0.05 + 0.05 * sin(_t * 1.3)) * doze, 0, 0)); _bend("tail", Vector3(0, sin(_t * 2.1) * 0.35, 0), Vector3(0, 0.05, 0.18) * e, lerpf(1.0, 0.4, e)); _eyes.set_shader_parameter("look", Vector2(_look.x, -_look.y) * 0.16)
	for i in 2:
		var n := "L" if i == 0 else "R"; var x := 1.0 if i == 0 else -1.0; var c := s * x; var up := smoothstep(0.0, 0.4, wave) if i == 1 else 0.0
		_bend("arm" + n, Vector3(-c * 0.38 * go - 0.10 - up * 0.3, 0, x * (0.05 + 0.03 * sin(_t * 1.1 + i)) + x * up * 1.9), Vector3(-x * 0.16, -0.12, -0.10) * e, lerpf(1.0, 0.30, e)); _bend("fore" + n, Vector3(-0.25 - 0.20 * go - 0.10 * sin(_t * 0.9 + i * 2.0), 0, x * up * (0.5 + 0.45 * sin(_t * 9.0)))); _bend("hand" + n, Vector3(-0.1, 0, 0))
		_bend("leg" + n, Vector3(c * 0.50 * go, 0, 0), Vector3(-x * 0.04, 0.16, -0.05) * e + Vector3(0, maxf(-cos(_phase * TAU) * x, 0.0) * 0.05 * go, 0), lerpf(1.0, 0.34, e)); _bend("foot" + n, Vector3(-c * 0.34 * go, x * 0.16, 0))
