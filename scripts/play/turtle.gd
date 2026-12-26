class_name Turtle extends RigidBody3D
## Somebody who lives in the drains. Slow, polite, and easily startled: then there is only a shell, which slides very well.

enum { STAND, WALK, SHELL, SLEEP }
const GOLDEN := 1.62
static var hushed := false
var d: Dictionary
var title := ""
var world: World
var human: Human
var body: TurtleBody
var state := STAND
var yaw := 0.0
var home := Vector3.ZERO
var path: Array[Vector3] = []
var _leg := 0
var _for := 2.0
var _say: Label3D
var _said := 0.0
var _quiet := 0.0
var _lie := 0.0
var _held := false
var _line := 0
var _tall := 1.4
var _rings: MeshInstance3D


static func make(data: Dictionary, at: Vector3, w: World, h: Human) -> Turtle:
	var o := Turtle.new(); o.d = data; o.title = data.name; o.name = String(data.id).to_pascal_case(); o.world = w; o.human = h; o.home = at; o.position = at; o.yaw = deg_to_rad(data.yaw); var k: float = data.get("k", 1.0); o._tall = 1.42 * k
	o.collision_layer = 4 | 8; o.collision_mask = 1 | 2 | 4; o.mass = 40.0 * k * k * k; o.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; o.freeze = true; o.linear_damp = 0.12; o.angular_damp = 0.5; o.continuous_cd = true; var f := PhysicsMaterial.new(); f.friction = 0.06; f.bounce = 0.45; o.physics_material_override = f
	var s := CylinderShape3D.new(); s.radius = 0.40 * k; s.height = 1.30 * k; var c := CollisionShape3D.new(); c.name = "Standing"; c.shape = s; c.position.y = 0.66 * k; o.add_child(c)
	var p := CylinderShape3D.new(); p.radius = 0.46 * k; p.height = 0.36 * k; var q := CollisionShape3D.new(); q.name = "Shell"; q.shape = p; q.position.y = 0.18 * k; q.disabled = true; o.add_child(q)
	o.body = TurtleBody.make(data); o.add_child(o.body); o._say = Beast.label(); o.add_child(o._say); o.add_to_group("usable"); o.add_to_group("turtles"); if data.get("asleep", false): o.state = SLEEP; o.body.doze = 1.0
	for w2: Array in data.get("path", []): o.path.append(Vector3(w2[0], w2[1], w2[2]))
	return o


func facing() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func lick_point(_f: Vector3) -> Vector3: return global_position + Vector3.UP * (_tall * 0.62 if state != SHELL else 0.25)
func lick_weight() -> float: return 0.15
func can_use(h: Human) -> bool: return state in [STAND, WALK, SLEEP] and _quiet <= 0.0 and h.state == Human.WALK and h.global_position.distance_to(global_position) < 2.3
func use_text() -> String: return "Say hello to %s" % title if state != SLEEP else "Listen to %s" % title
func use(_h: Human) -> void: _quiet = 1.4; body.wave = 1.6; Bus.met_turtle.emit(self); if state != SLEEP: _face_now(); say_next()
var _told := false
func say_next() -> void:
	if d.id == "clive" and not _told and Save.state.pets.has("olive"): _told = true; say("Olive has seen the sea? OLIVE? Before ME?", 5.0); return
	var l: Array = d.lines; say(l[_line % l.size()], 4.2); _line += 1
func say(t: String, secs := 3.0) -> void: _say.text = t; _said = secs; body.say_for(secs * 0.55)
func _face_now() -> void: state = STAND; _for = 6.0


## Licked: straight into the shell. The tongue may keep hold of it.
func licked(_h: Human) -> bool:
	if state != SHELL: _tuck()
	return true
func grabbed() -> void: _held = true
func flung() -> void: _held = false; say(["Wheeeee.", "Oh dear.", "I say!", "Not again."][randi() % 4], 2.0)


func _tuck() -> void:
	state = SHELL; _for = 3.4; body.tucked = true; body.doze = 0.0; freeze = false; sleeping = false; $Standing.disabled = true; $Shell.disabled = false; axis_lock_angular_x = true; axis_lock_angular_z = true; rotation = Vector3(0, yaw, 0); say(["!", "Oh!", "Nobody home."][randi() % 3], 1.4); remove_from_group("usable")


func _untuck() -> void:
	state = STAND; _for = 5.0; body.tucked = false; yaw = rotation.y; freeze = true; $Standing.disabled = false; $Shell.disabled = true; say(d.get("after", ["Where was I?", "That was brisk.", "Again, please.", "I had an appointment."])[randi() % 4], 3.0); add_to_group("usable")


func _physics_process(dt: float) -> void:
	human = Human.near(global_position); _quiet = maxf(_quiet - dt, 0.0); _for -= dt; var at := global_position; var far := at.distance_to(human.global_position)
	match state:
		SHELL:
			if _held or linear_velocity.length() > 0.5: _for = maxf(_for, 1.6)
			if _for <= 0.0 and at.y > world.surface(at) - 0.75: _untuck()
			elif _for <= -6.0: global_position = home; linear_velocity = Vector3.ZERO; reset_physics_interpolation(); _untuck()
			if at.y < float(world.drains.plan.at[1]) - 12.0: global_position = home + Vector3.UP; linear_velocity = Vector3.ZERO; reset_physics_interpolation()
		WALK:
			var to := path[_leg] - at; to.y = 0.0; var there := to.length()
			if there < 0.25: _leg = (_leg + 1) % path.size()
			if there < 0.25 or (far < 1.5 and (human.global_position - at).dot(to) > 0.0): state = STAND; _for = randf_range(3.0, 8.0)
			else: yaw = rotate_toward(yaw, atan2(to.x, to.z), dt * 1.1); var step := facing() * float(d.get("pace", 0.42)) * dt * clampf(facing().dot(to.normalized()), 0.0, 1.0); at += step; at.y = _floor(at); global_position = at
		STAND:
			if far < 7.0 and human.playing(): yaw = rotate_toward(yaw, atan2(human.global_position.x - at.x, human.global_position.z - at.z), dt * 0.8) if d.get("turns", true) else yaw
			if _for <= 0.0 and path.size() > 0: state = WALK
			elif _for <= 0.0: _for = randf_range(5.0, 12.0); if far < 9.0 and _said <= 0.0 and not hushed: say(d.idle[randi() % d.idle.size()], 3.2)
		SLEEP: if _for <= 0.0: _for = randf_range(3.0, 6.0); if far < 14.0: say(d.idle[randi() % d.idle.size()], 2.6)
	if state != SHELL: rotation = Vector3(0, yaw, 0)


func _floor(p: Vector3) -> float: var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.7, p + Vector3.DOWN * 0.9, 1, [get_rid()])); return r.position.y if not r.is_empty() else p.y


func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	var under := world.surface(s.transform.origin) + 0.02 - s.transform.origin.y - 0.10
	if under > 0.0: s.linear_velocity += Vector3.UP * minf(under * 4.0, 1.4) * 18.0 * s.step; s.linear_velocity *= 1.0 - 0.9 * s.step
	if s.linear_velocity.length() > 24.0: s.linear_velocity = s.linear_velocity.limit_length(24.0)


func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_said = maxf(_said - dt, 0.0); _say.modulate.a = minf(_said * 3.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _lie = move_toward(_lie, 1.0 if state == SHELL else 0.0, dt * (4.5 if state == SHELL else 1.2)); var e := smoothstep(0.0, 1.0, _lie); var k := body.scale.x; _say.position = Vector3(0, lerpf(_tall + 0.28, 0.85, e), 0)
	body.transform = Transform3D(Basis(Vector3.RIGHT, e * 1.571).scaled(Vector3.ONE * k), Vector3(0, e * 0.24 * k, -e * 0.70 * k)); if state == SLEEP and d.get("floats", false): body.transform = Transform3D(Basis(Vector3.RIGHT, -1.45).scaled(Vector3.ONE * k), Vector3(0, 0.22 * k + sin(Time.get_ticks_msec() * 0.0011) * 0.05, 0.6 * k))
	if d.get("floats", false):
		if _rings == null: _rings = Fx.rings(self, 3.4)
		_rings.global_position = Vector3(global_position.x, world.surface(global_position) + 0.012, global_position.z); _rings.visible = global_position.y < _rings.global_position.y + 0.1; _rings.set_instance_shader_parameter("power", 0.75 if state == SLEEP else 1.6)
	body.speed = float(d.get("pace", 0.42)) if state == WALK else 0.0; body.target = human.mouth() if global_position.distance_to(human.global_position) < 8.0 else Vector3.INF; body.animate(dt)
