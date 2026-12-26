class_name GoatRig extends Node3D
## How a goat holds itself. Every pose is worked out from what it is doing, like the Human's. Close by, it wears a coat of hair made of twelve thin layers.

const LAYERS := 12
static var _doc: PackedScene
var goat: Goat
var sk: Skeleton3D
var b := {}
var pale := Color(0.88, 0.84, 0.76)
var dark := Color(0.34, 0.19, 0.10)
var phase := 0.0
var _t := 0.0
var _down := 0.0; var _low := 0.0; var _fall := 0.0; var _held := 0.0; var _run := 0.0; var _paw := 0.0; var _look := Vector2.ZERO; var _bob := 0.0; var _tip := Vector3.UP; var _yaw := 0.0


func _ready() -> void:
	if _doc == null: _doc = load("res://assets/goat/goat.gltf")
	var s := _doc.instantiate(); add_child(s); sk = s.find_children("*", "Skeleton3D", true, false)[0]; for i in sk.get_bone_count(): b[sk.get_bone_name(i)] = i
	var coat := ShaderMaterial.new(); coat.shader = preload("res://shaders/goat.gdshader"); var hair := ShaderMaterial.new(); hair.shader = preload("res://shaders/fur.gdshader")
	for m: ShaderMaterial in [coat, hair]: m.set_shader_parameter("pale", pale); m.set_shader_parameter("dark", dark)
	var horn := StandardMaterial3D.new(); horn.albedo_color = Color(0.36, 0.30, 0.23); horn.roughness = 0.55; var hoof := StandardMaterial3D.new(); hoof.albedo_color = Color(0.09, 0.08, 0.07); hoof.roughness = 0.5; var eye := ShaderMaterial.new(); eye.shader = preload("res://shaders/goat_eye.gdshader"); var wear := { "coat": coat, "horns": horn, "hooves": hoof, "eyes": eye }
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name).trim_prefix("m_"); m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; m.custom_aabb = AABB(Vector3(-1.2, -0.8, -1.2), Vector3(2.4, 2.6, 2.4))
		if n == "fur":
			for i in LAYERS:
				var l: MeshInstance3D = m if i == LAYERS - 1 else m.duplicate(); if l != m: m.get_parent().add_child(l)
				l.material_override = hair; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; l.set_instance_shader_parameter("layer", float(i + 1) / LAYERS); l.visibility_range_end = 15.0 if i % 2 == 0 else 26.0
		else: m.material_override = wear[n]; m.visibility_range_end = 110.0 if n == "coat" else 45.0
	_yaw = goat.yaw


func _process(dt: float) -> void: animate(minf(dt, 0.05))
func _bend(n: String, x: float, y := 0.0, z := 0.0) -> void: sk.set_bone_pose_rotation(b[n], Quaternion(Basis.from_euler(Vector3(x, y, z))))


func animate(dt: float) -> void:
	_t += dt; var st := goat.state; var v := goat.linear_velocity; var sp := Vector2(v.x, v.z).length(); var k := 1.0 - exp(-dt * 8.0); var on := goat._on; var near := goat.global_position.distance_to(goat.human.global_position) < 40.0; if not near and Engine.get_process_frames() % 4 != 0: return
	_down = lerpf(_down, 1.0 if st == Goat.GRAZE else 0.0, 1.0 - exp(-dt * 3.0)); _low = lerpf(_low, 1.0 if st in [Goat.PAW, Goat.CHARGE] else 0.0, k); _fall = lerpf(_fall, 1.0 if st == Goat.DOWN else 0.0, 1.0 - exp(-dt * (13.0 if st == Goat.DOWN else 5.0))); _held = lerpf(_held, 1.0 if st == Goat.HELD else 0.0, k); _run = lerpf(_run, smoothstep(2.6, 6.0, sp), k); _paw = lerpf(_paw, 1.0 if st == Goat.PAW else 0.0, k)
	_yaw = lerp_angle(_yaw, goat.yaw, 1.0 - exp(-dt * 14.0)); var terrain := goat.world.terrain; var p := goat.global_position; var f := goat.facing() * 0.28; var nose := 0.0; if on and _fall < 0.2: nose = -atan2(terrain.height_at(p.x + f.x, p.z + f.z) - terrain.height_at(p.x - f.x, p.z - f.z), 0.56) if absf(p.y - terrain.height_at(p.x, p.z)) < 0.12 else 0.0
	_tip.x = lerpf(_tip.x, clampf(nose, -0.5, 0.5) if on else clampf(-v.y * 0.05, -0.5, 0.5), k); var stride := lerpf(0.72, 1.9, _run); phase = fposmod(phase + sp * dt / stride, 1.0); var go := smoothstep(0.08, 0.6, sp) * (1.0 - _held) * (1.0 - _fall) * (1.0 if on else 0.3); var gallop := sin(phase * TAU) * _run * go
	basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _tip.x + gallop * 0.16 - _held * (0.12 + 0.10 * sin(_t * 9.0))) * Basis(Vector3.BACK, _fall * 1.45 + _held * sin(_t * 13.0) * 0.10); position = Vector3(0, absf(gallop) * 0.05 + _fall * 0.10, 0) + Basis(Vector3.UP, _yaw) * Vector3(_fall * 0.30, 0, 0)
	var hop := absf(sin(_t * 9.0)) * 0.10 if st == Goat.PROUD else 0.0; position.y += hop
	# head: down to eat, low to charge, otherwise looking at you
	var to := goat.human.global_position + Vector3.UP * 1.2 - (goat.global_position + Vector3.UP * 0.95); var loc := Basis(Vector3.UP, -_yaw) * to; var want := Vector2.ZERO; if to.length() < 9.0 and st in [Goat.WATCH, Goat.PROUD, Goat.FOLLOW, Goat.PAW]: want = Vector2(clampf(atan2(loc.x, loc.z), -1.0, 1.0), clampf(-atan2(loc.y, Vector2(loc.x, loc.z).length()), -0.5, 0.4))
	_look = _look.lerp(want, 1.0 - exp(-dt * 5.0)); var tilt := sin(_t * 0.7) * 0.16 if st == Goat.WATCH else 0.0; var chew := (sin(_t * 9.0) * 0.5 + 0.5) * 0.20 if st in [Goat.GRAZE, Goat.WATCH] and sin(_t * 0.9 + goat.mass) > -0.3 else (0.42 if goat._said > 0.75 else 0.0); var nod := sin(phase * TAU * 2.0) * 0.05 * go
	_bend("chest", _down * 0.18 + _low * 0.12); _bend("neck", _down * 1.02 + _low * 0.62 + nod - _held * 0.35, _look.x * 0.45); _bend("head", _down * 0.36 + _low * 0.55 + _look.y - _held * 0.30, _look.x * 0.55, tilt); _bend("jaw", chew, 0.10 * sin(_t * 9.0) * float(st == Goat.GRAZE)); _bend("tail", -0.25 - _low * 0.5 - _held * 0.4, sin(_t * (16.0 if st in [Goat.FOLLOW, Goat.PROUD] else 3.0)) * (0.7 if st in [Goat.FOLLOW, Goat.PROUD] else 0.15))
	for s: String in ["L", "R"]: var x := 1.0 if s == "L" else -1.0; _bend("ear" + s, _low * 0.5, x * (-0.15 - 0.5 * _low) + sin(_t * 1.7 + x) * 0.06, x * (-0.10 + 0.55 * maxf(sin(_t * 0.61 + x * 2.0) - 0.93, 0.0) * 9.0))
	# legs: diagonal pairs at a walk, front then back at a run
	for q: Array in [["FL", 0.0, 0.0], ["BR", 0.0, 0.5], ["FR", 0.5, 0.08], ["BL", 0.5, 0.58]]:
		var front: bool = q[0][0] == "F"; var u := fposmod(phase + lerpf(q[1], q[2], _run), 1.0); var duty := lerpf(0.62, 0.42, _run); var reach := lerpf(0.36, 0.78, _run); var a := 0.0; var bend := 0.0
		if u < duty: a = lerpf(-reach, reach, u / duty)
		else: var w := (u - duty) / (1.0 - duty); a = lerpf(reach, -reach, w * w * (3.0 - 2.0 * w)); bend = sin(w * PI) * lerpf(0.75, 1.25, _run)
		a *= go; bend *= go; var wild := sin(_t * 17.0 + q[1] * 9.0 + (2.0 if front else 0.0)); a = lerpf(a, wild * 0.75, _held); bend = lerpf(bend, 0.5 + 0.4 * cos(_t * 17.0 + q[1] * 9.0), _held); a = lerpf(a, -0.12 if front else 0.12, _fall); bend = lerpf(bend, 0.0, _fall)
		if q[0] == "FL" and _paw > 0.05: var s := fposmod(_t * 2.6, 1.0); a = lerpf(a, lerpf(-0.75, 0.45, s), _paw); bend = lerpf(bend, 0.9 * (1.0 - s), _paw)
		if _down > 0.02 and front: a += (0.16 if q[0] == "FL" else -0.12) * _down
		_bend("leg" + q[0], a - _tip.x * 0.8); _bend("shin" + q[0], bend if front else -bend); _bend("hoof" + q[0], (0.5 if front else 0.6) * bend - a * 0.35 * go)
