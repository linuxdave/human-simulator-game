class_name Glowfly extends StaticBody3D
## A firefly the size of a plum. It is out at night, drifts about over its own patch of grass, and glows on when it has been swallowed.

signal gulped(f: Glowfly, h: Human)
enum { ASLEEP, OUT, CAUGHT }
var state := ASLEEP
var home := Vector3.ZERO
var back_in := 0.0			# seconds until another one has moved in
var _t := 0.0
var _own := 0.0
var _by: Human
var _on := 0.0
var _halo: MeshInstance3D
var _light: OmniLight3D
var _wings: Array[MeshInstance3D] = []
static var _parts := {}


static func halo(size: float, nearer := 0.0) -> MeshInstance3D:
	var key := "halo%.2f" % nearer; if not _parts.has(key): var m := ShaderMaterial.new(); m.shader = preload("res://shaders/halo.gdshader"); m.set_shader_parameter("nearer", nearer); var q := QuadMesh.new(); q.size = Vector2.ONE; q.material = m; _parts[key] = q
	var g := MeshInstance3D.new(); g.mesh = _parts[key]; g.scale = Vector3.ONE * size; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; return g


static func make(at: Vector3, n: int) -> Glowfly:
	var f := Glowfly.new(); f.home = at; f._own = n * 2.399; f._t = n * 7.3; f.collision_layer = 0; f.collision_mask = 0; var s := SphereShape3D.new(); s.radius = 0.36; var c := CollisionShape3D.new(); c.shape = s; f.add_child(c)
	if not _parts.has("body"):
		var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.10, 0.07, 0.05); dark.roughness = 0.4; var b := CapsuleMesh.new(); b.radius = 0.030; b.height = 0.125; b.radial_segments = 12; b.rings = 4; b.material = dark; _parts.body = b
		var tail := StandardMaterial3D.new(); tail.albedo_color = Color(0.5, 0.7, 0.2); tail.emission_enabled = true; tail.emission = Color(0.70, 1.0, 0.24); tail.emission_energy_multiplier = 5.0; var t := SphereMesh.new(); t.radius = 0.040; t.height = 0.095; t.radial_segments = 14; t.rings = 8; t.material = tail; _parts.tail = t
		var thin := StandardMaterial3D.new(); thin.albedo_color = Color(0.85, 0.92, 1.0, 0.30); thin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; thin.cull_mode = BaseMaterial3D.CULL_DISABLED; thin.roughness = 0.2; var w := PlaneMesh.new(); w.size = Vector2(0.13, 0.055); w.center_offset = Vector3(0.065, 0, 0); w.material = thin; _parts.wing = w
	var body := MeshInstance3D.new(); body.mesh = _parts.body; body.rotation.x = PI / 2.0; f.add_child(body); var tail := MeshInstance3D.new(); tail.mesh = _parts.tail; tail.rotation.x = PI / 2.0; tail.position = Vector3(0, -0.006, -0.065); f.add_child(tail)
	for side: float in [1.0, -1.0]: var w := MeshInstance3D.new(); w.mesh = _parts.wing; w.position = Vector3(0.018 * side, 0.026, 0.012); w.rotation.y = 0.0 if side > 0.0 else PI; f.add_child(w); f._wings.append(w)
	f._halo = halo(1.25); f._halo.position = Vector3(0, 0, -0.06); f.add_child(f._halo); f._light = OmniLight3D.new(); f._light.light_color = Color(0.74, 1.0, 0.34); f._light.omni_range = 4.2; f._light.distance_fade_enabled = true; f._light.distance_fade_begin = 45.0; f.add_child(f._light)
	f.position = at; f.visible = false; f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; return f


func lick_point(_from: Vector3) -> Vector3: return global_position
func lick_weight() -> float: return 0.7
func licked(h: Human) -> bool:
	if state == OUT: state = CAUGHT; _by = h; _t = 0.0; collision_layer = 0
	return false


func wake(on: bool) -> void:
	if on and state == ASLEEP: state = OUT; collision_layer = 8; visible = true; _on = 0.0
	elif not on and state == OUT: state = ASLEEP; collision_layer = 0


func _process(dt: float) -> void:
	if state == ASLEEP:
		_on = move_toward(_on, 0.0, dt * 0.5); if visible: _shine(); visible = _on > 0.0
		return
	_t += dt; var blink := 0.62 + 0.38 * smoothstep(-0.55, 0.4, sin(_t * 1.7 + _own)); _on = move_toward(_on, 1.0, dt * 0.7)
	if state == CAUGHT:		# along with the tongue, all the way in
		global_position = _by.tongue.tip if is_instance_valid(_by) and _by.tongue.busy() else (_by.mouth() if is_instance_valid(_by) else global_position)
		if not is_instance_valid(_by) or not _by.tongue.busy() or _t > 1.2: state = ASLEEP; _on = 0.0; visible = false; back_in = 45.0; if is_instance_valid(_by): gulped.emit(self, _by)
		return
	var p := home + Vector3(sin(_t * 0.41 + _own) + 0.45 * sin(_t * 0.93 + _own * 2.0), 0.55 * sin(_t * 0.67 + _own * 3.0) + 0.10 * sin(_t * 3.1), cos(_t * 0.37 + _own * 1.7) + 0.45 * cos(_t * 1.07 + _own)) * Vector3(1.25, 0.55, 1.25)
	var way := p - global_position; if way.length() > 0.001: rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), 1.0 - exp(-dt * 4.0))
	global_position = p; for i in 2: _wings[i].rotation.z = 0.25 + 0.85 * sin(_t * 70.0)
	_shine(blink)


func _shine(blink := 1.0) -> void: _halo.set_instance_shader_parameter("power", _on * blink); _light.light_energy = 1.5 * _on * blink
