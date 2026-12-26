class_name PetFloat extends Pet
## Nibble. He swims through the air, because nobody has told him that one cannot. He carries his own lamp.

const SIZE := 0.040
var _off := Vector3(-0.8, 1.5, -1.0)		# where he is, as seen from whoever he follows
var _go := Vector3.ZERO
var _pitch := 0.0
var _word := 6.0
var _label: Label3D
var _said := 0.0
var _last := Vector3.ZERO


func _build() -> void: model = Node3D.new(); add_child(model); var b := Baby.make(SIZE); b.rotation.y = PI; model.add_child(b); set_meta("body", b); _label = Beast.label(); add_child(_label); remove_from_group("usable")
func body() -> Node3D: return get_meta("body")
func lick_point(_f: Vector3) -> Vector3: return global_position
func licked(_h: Human) -> bool: _wiggle = 1.0; _say(); Fx.hearts(get_parent(), global_position + Vector3.UP * 0.4); return false
func _say() -> void: var a: Array = Data.pets[id].say; _label.text = a[randi() % a.size()]; _said = 2.6
func home(p: Vector3, yaw: float) -> void: super(p, yaw); _last = p; if human: _off = (p + Vector3.UP * 1.2 - human.global_position).limit_length(4.0)
func _draught() -> float: return 0.2


func _physics_process(dt: float) -> void:
	_wiggle = maxf(_wiggle - dt * 1.3, 0.0); _word -= dt; if _word < 0.0: _word = randf_range(11.0, 26.0); if following and visible: _say()
	if not following or human == null: global_position = at + Vector3.UP * (1.1 + 0.08 * sin(Time.get_ticks_msec() * 0.0013)); rotation.y = _yaw; return
	var t := Time.get_ticks_msec() * 0.001; var h := human.global_position; var tilt := 0.0
	if human.state == Human.SLIDE and _carried(): _off = at - h; tilt = _nod
	else:
		var f := human.facing(); var side := Vector3(f.z, 0, -f.x) * (1.0 if place % 2 else -1.0); var want := side * (0.95 + 0.12 * sin(t * 0.7)) - f * (0.75 + 0.2 * sin(t * 0.43)) + Vector3.UP * (1.55 + 0.16 * sin(t * 1.1) + 0.25 * (place / 2)) - human.velocity.limit_length(12.0) * 0.045; if human.state == Human.SWIM: want.y = 1.35
		_go += ((want - _off) * 26.0 - _go * 8.5) * dt; _off += _go * dt; _off = _off.limit_length(6.0)
		if Engine.get_physics_frames() % 6 == place % 6:		# not through walls
			var from := h + Vector3.UP * 1.3; var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, h + _off, 1)); if not hit.is_empty(): _off = (hit.position + (from - hit.position).normalized() * 0.35) - h; _go *= 0.3
	at = h + _off; var v := (at - _last) / maxf(dt, 0.0001); _last = at; if v.length() > 60.0: v = Vector3.ZERO
	var flat := Vector2(v.x, v.z).length(); _yaw = lerp_angle(_yaw, atan2(v.x, v.z) if flat > 0.9 else human.heading + 0.5 * sin(t * 0.5), 1.0 - exp(-dt * (6.0 if flat > 0.9 else 1.6))); _pitch = lerpf(_pitch, clampf(-v.y * 0.10, -0.6, 0.6) + tilt, 1.0 - exp(-dt * 5.0)); global_position = at; rotation = Vector3(0, _yaw, 0); model.rotation = Vector3(_pitch, 0, sin(_wiggle * 26.0) * 0.25 * _wiggle)


func _process(dt: float) -> void:
	_said = maxf(_said - dt, 0.0); _label.modulate.a = minf(_said * 3.0, 1.0); _label.outline_modulate.a = _label.modulate.a; _label.position = Vector3(0, 0.62, 0); var b := body(); var t := Time.get_ticks_msec() * 0.001; var dark: bool = human != null and (global_position.y > 200.0 or (human.world.mood and human.world.mood.lamp_power > 0.0))
	b.lantern = lerpf(b.lantern, 0.22 if dark else 0.05, 1.0 - exp(-dt)); b.swim = 1.0; b.swim_speed = 1.0 + minf(_go.length() * 0.35, 2.2); b.jaw = maxf(0.05 + 0.05 * sin(t * 1.7), 0.5 * _wiggle); b.flippers = 18.0 * sin(t * 2.6); b.brow = Vector2.ONE * 0.4; b.pupil = 1.25; if human: b.gaze = human.mouth(); b.gaze_weight = 0.7
	b.pose(dt)
