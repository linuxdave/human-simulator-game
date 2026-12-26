class_name PetBeast extends Pet
## Company on four legs: a farm animal that has decided to come along. It runs after you instead of hopping.

var kind := ""
var k := {}
var ap: AnimationPlayer
var _speed := 0.0
var _word := 5.0
var _say: Label3D
var _said := 0.0
var _clip := ""


func _build() -> void:
	var d: Dictionary = Data.pets[id]; kind = d.beast; if Beast.kinds.is_empty(): Beast.kinds = Data.read("beasts").kinds
	k = Beast.kinds[kind]; model = Beast.body(kind, d.get("coat", 0)); add_child(model); ap = model.find_children("*", "AnimationPlayer", true, false)[0]; ap.playback_default_blend_time = 0.25
	_say = Beast.label(); add_child(_say); remove_from_group("usable")


func licked(_h: Human) -> bool: _wiggle = 1.0; say(k.say[randi() % k.say.size()]); Fx.hearts(get_parent(), global_position + Vector3.UP * (float(k.tall) + 0.2)); return false
func lick_point(_f: Vector3) -> Vector3: return global_position + Vector3.UP * float(k.tall) * 0.7
func say(t: String) -> void: _say.text = t; _said = 1.4


func _physics_process(dt: float) -> void:
	_wiggle = maxf(_wiggle - dt * 1.3, 0.0); var tilt := 0.0; var was := at
	if following and human:
		var h := human.global_position; var goal := _behind(h); var d := goal - at; d.y = 0.0; var far := d.length()
		if _carried(): tilt = _nod; _speed = 0.0
		elif far > 26.0 or absf(h.y - at.y) > 14.0: _catch_up(h); _speed = 0.0
		else:
			var want := clampf((far - 0.5) * 2.6, 0.0, maxf(float(k.run) * 1.2, human.velocity.length() * 1.15 + 1.0)); if want < 0.4 and _speed < 0.2: want = 0.0
			_speed = move_toward(_speed, want, dt * 18.0)
			if _speed > 0.05 and far > 0.02:
				var step := d.normalized() * minf(_speed * dt, far); at += Vector3(step.x, 0, step.z); _yaw = lerp_angle(_yaw, atan2(d.x, d.z), 1.0 - exp(-dt * 12.0))
			elif far < 3.0: _yaw = lerp_angle(_yaw, atan2(h.x - at.x, h.z - at.z), dt * 3.0)
			if _speed > 0.05 or Engine.get_physics_frames() % 20 == 0: var y := _ground(at).y; at.y = lerpf(at.y, y, 1.0 - exp(-dt * 16.0)) if absf(y - at.y) < 1.6 else y
	_word -= dt; if _word < 0.0: _word = randf_range(7.0, 20.0); if following: say(k.say[randi() % k.say.size()])
	var go := Vector2(at.x - was.x, at.z - was.z).length() / dt if _speed > 0.0 else 0.0; _move(go); global_position = at; rotation = Vector3(0, _yaw, 0); model.rotation = Vector3(tilt, 0, sin(_wiggle * 26.0) * 0.2 * _wiggle)


func _move(sp: float) -> void:
	var len: Dictionary = k.len; var c := "idle"; var rate: float = k.get("calm", 0.6)
	if sp > 0.15: c = "run" if (sp > float(k.gait) and len.has("run")) or not len.has("walk") else "walk"; rate = clampf(sp * float(len[c]) / float(k.stride[0 if c == "walk" else 1]), 0.4, 3.2)
	if c != _clip: _clip = c; ap.play(c, 0.25)
	ap.speed_scale = rate


func _process(dt: float) -> void: _said = maxf(_said - dt, 0.0); _say.modulate.a = minf(_said * 3.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _say.position = Vector3(0, float(k.tall) + 0.4 + (1.4 - _said) * 0.12, 0)
func _draught() -> float: return float(k.tall) * 0.55
