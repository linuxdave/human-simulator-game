class_name MuseHeliWreck extends RigidBody3D
## What is left of a helicopter that has come down: the cabin with whatever is still on it. It bounces, rolls and slides as it likes until it lies there. If it came down hard, it goes whoomp a moment later (MuseBurst); if not, it only smokes a little. In the water it goes under, slowly and with bubbles.
## Nobody sits in it any more. It is gone once nobody looks, or fades away after a while.
const FUSE := 1.15						# seconds from the ground to the whoomp
const KEEP := 24.0						# so long it lies there at least,
const LONGEST := 70.0					# and no longer than that
var city: MuseCityAdapter
var out: Array[Human] = []				# whoever has just been thrown out of it
var burnt := false
var t: float:
	get: return (Engine.get_physics_frames() - _since) / float(Engine.physics_ticks_per_second)
var _since := Engine.get_physics_frames()
var _bursts := false
var _wet := false
var _by: Human
var _was := Vector3.ZERO
var _hush := 0
var _look: Node3D
var _soot: ShaderMaterial
var _smoke: GPUParticles3D


## This one, that came down that fast on something that faces that way.
static func of(craft: MuseHelicopter, before: Vector3, n: Vector3, by: Human, wet: bool) -> MuseHeliWreck:
	var w := MuseHeliWreck.new(); w.name = "HeliWreck"; w.city = craft.get_parent() as MuseCityAdapter; w._by = by; w._wet = wet; w._bursts = before.length() > 8.0 and not wet; w._look = craft.look; w._soot = craft._soot; w._smoke = craft._smoke; craft._smoke = null; w.mass = 900.0; w.collision_layer = 4; w.collision_mask = 1 | 4 if not wet else 1; w.continuous_cd = true
	w.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; w.center_of_mass = Vector3(0, 1.05, 0.1); w.inertia = Vector3(1500, 1500, 700); w.angular_damp = 0.7; w.linear_damp = 0.05; var stuff := PhysicsMaterial.new(); stuff.friction = 0.5; stuff.bounce = 0.12; w.physics_material_override = stuff
	var egg := CapsuleShape3D.new(); egg.radius = 1.08; egg.height = 3.9; w._part(egg, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 1.45, 0.1))); var belly := BoxShape3D.new(); belly.size = Vector3(1.8, 0.5, 3.0); w._part(belly, Transform3D(Basis(), Vector3(0, 0.74, 0.1)))
	craft.get_parent().add_child(w); w.global_transform = Transform3D(craft._tilt.global_transform.basis.orthonormalized(), craft._tilt.global_position + n * 0.05); w._look.reparent(w); w.reset_physics_interpolation(); var flat := Vector3(before.x, 0, before.z)
	w.linear_velocity = (before - n * before.dot(n) * 1.28) * Vector3(0.85, 1.0, 0.85); w.angular_velocity = Vector3.UP.cross(flat) * 0.075 + Vector3.UP * craft._spin * 0.7 + w.global_basis.z * randf_range(0.8, 1.6) * (1.0 if randf() < 0.5 else -1.0); w._was = w.linear_velocity; w._clock(); return w
func _part(s: Shape3D, at: Transform3D) -> void: var c := CollisionShape3D.new(); c.shape = s; c.transform = at; add_child(c)


func _physics_process(dt: float) -> void:
	var v := linear_velocity; var jolt := (v - _was).length(); _was = v; var now := Engine.get_physics_frames()
	if _wet or global_position.y < MuseCityConfig.SEA_LEVEL - 0.6:		# under it goes
		if not _wet: _wet = true; Fx.splash(get_parent(), Vector3(global_position.x, MuseCityConfig.SEA_LEVEL, global_position.z))
		var deep := MuseCityConfig.SEA_LEVEL - global_position.y; gravity_scale = 0.10 if t > 1.6 else -0.10 if deep > 0.9 else 0.12; linear_velocity *= 1.0 - minf(dt * 1.9, 1.0); angular_velocity *= 1.0 - minf(dt * 1.6, 1.0); if deep > 5.0 or t > 16.0: queue_free()
		return
	if jolt > 2.6 and now > _hush: _hush = now + 26; var at := global_position; Sfx.play("crash_mid" if jolt > 5.0 else "crash_soft", at, clampf(jolt * 1.4 - 14.0, -14.0, 0.0), randf_range(0.75, 0.95)); Fx.dust(get_parent(), at); MuseBurst.sparks(get_parent(), at, Vector3.UP)
	elif v.length() > 2.5 and absf(v.y) < 1.0 and now % 14 == 0: MuseBurst.sparks(get_parent(), global_position, -v.normalized()); if now > _hush: _hush = now + 60; Sfx.play("car_scrape", global_position, -7.0, randf_range(0.75, 0.9))
	if now % 8 == 0 and v.length() > 2.0:		# whatever and whoever is in its way
		if Rumble.now: Rumble.now.wake(global_position, 4.0, _by)
		MuseBurst.run_over(city, global_position + Vector3.UP * 0.8, 2.6, v, out)
	if _bursts and t > FUSE and MuseBurst.going() < MuseBurst.MOST: _bursts = false; _whoomp()
	if not _bursts and v.length() < 0.05 and angular_velocity.length() < 0.05 and t > 2.0: freeze = true; set_physics_process(false)		# there it lies, and does nothing more


## A car drives into it: it gives way, and costs the car a good part of its speed.
func hit_by(_car: MuseRoadCar, before: Vector3, _at: Vector3, normal: Vector3) -> float:
	var into := -before.dot(normal); if into < 0.5: return 0.0
	freeze = false; set_physics_process(true); if linear_velocity.dot(before.normalized()) < before.length() * 0.7: linear_velocity = before * 0.74 + Vector3.UP * minf(into * 0.08, 0.9); _was = linear_velocity
	return clampf(0.35 + into * 0.015, 0.35, 0.55)


func _whoomp() -> void:
	var at := global_transform * Vector3(0, 1.3, 0.6); MuseBurst.go(get_parent(), at, 1.15, _by, linear_velocity); MuseBurst.around(city, at, self, out, _by); burnt = true; linear_velocity += Vector3(randf_range(-1.5, 1.5), 5.0, randf_range(-1.5, 1.5)); angular_velocity += Vector3(randf_range(-1.4, 1.4), randf_range(-1, 1), randf_range(-1.4, 1.4))
	get_tree().create_timer(0.13, false).timeout.connect(func() -> void: if _soot: _soot.set_shader_parameter("burnt", 1.0))


## Twice a second: does it still smoke, and does anybody still look?
func _clock() -> void:
	if not is_inside_tree(): return
	if _smoke == null and not _wet: _smoke = MuseCarHarm.cloud("smoke"); _smoke.position = Vector3(0, 2.0, 0.8); _look.add_child(_smoke)
	if is_instance_valid(_smoke): _smoke.emitting = not _wet and t < 48.0; _smoke.amount_ratio = clampf(1.0 - t / 48.0, 0.1, 0.9)
	var near := Human.all.any(func(h: Human) -> bool: return h.global_position.distance_to(global_position) < 7.0)
	if t > KEEP and (not near and not Rumble.seen(global_position, 150.0) or t > LONGEST):
		if near or Rumble.seen(global_position, 150.0): fade(_look, 0.0, 1.0, 1.6); collision_layer = 0; get_tree().create_timer(1.7, false).timeout.connect(queue_free)
		else: queue_free()
		return
	get_tree().create_timer(0.5, false).timeout.connect(_clock)


## Everything below that node becomes transparent, or comes out of thin air.
static func fade(what: Node3D, from: float, to: float, secs: float) -> void:
	var all := what.find_children("*", "GeometryInstance3D", true, false); var tw := what.create_tween(); for g: GeometryInstance3D in all: g.transparency = from
	tw.tween_method(func(k: float) -> void: for g: Variant in all: if is_instance_valid(g): g.transparency = k, from, to, secs)
