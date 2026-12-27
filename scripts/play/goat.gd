class_name Goat extends RigidBody3D
## A goat. It eats, wanders off, stares at you, and now and then, when your back is turned, it butts you. It can be licked, dragged, scratched and, briefly, reasoned with.

enum { GRAZE, WALK, WATCH, PAW, CHARGE, PROUD, HELD, DOWN, FOLLOW }
const PACE := 1.25
const TROT := 4.6
const RUSH := 8.2
static var polite := false			# from the settings, and in tests: nobody is butted
static var last_butt := -99.0
var human: Human
var world: World
var title := "Goat"
var rig: GoatRig
var state := GRAZE
var yaw := 0.0
var middle_of_life := Vector3.ZERO	# it stays round here
var roam := 7.0
var penned := false
var cross := 0.0					# seconds it stays annoyed with you
var _want := Vector3.ZERO
var _goal := Vector3.ZERO
var _for := 2.0						# seconds left in this state
var _stuck := 0.0
var _on := false
var _r := RandomNumberGenerator.new()
var _say: Label3D
var _said := 0.0
var _meh := 3.0
var _home := Transform3D()
const WORDS := ["Meh.", "Meh.", "Meh.", "Mehhh.", "Meh?", "MEH.", "Hm."]


static func make(d: Dictionary, at: Vector3, w: World, h: Human) -> Goat:
	var g := Goat.new(); g.title = d.name; g.name = String(d.name).to_pascal_case(); g.world = w; g.human = h; g.yaw = deg_to_rad(d.get("yaw", 0.0)); g.roam = d.get("roam", 7.0); g._r.seed = hash(d.name); g.mass = 34.0; g.lock_rotation = true; g.collision_layer = 4; g.collision_mask = 1 | 2 | 4; g.can_sleep = false; g.gravity_scale = 0.0; g.continuous_cd = true
	var f := PhysicsMaterial.new(); f.friction = 0.0; f.bounce = 0.0; g.physics_material_override = f; var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.27; s.height = 0.92; c.shape = s; c.position.y = 0.47; g.add_child(c)
	g.rig = GoatRig.new(); g.rig.goat = g; g.rig.pale = Color(d.coat[0]); g.rig.dark = Color(d.coat[1]); g.add_child(g.rig); g._say = Label3D.new(); g._say.set_meta("for", "speech"); g._say.text = ""; g._say.font = load("res://assets/ui/fredoka.woff2"); g._say.font_size = 64; g._say.outline_size = 18; g._say.pixel_size = 0.0042; g._say.billboard = BaseMaterial3D.BILLBOARD_ENABLED; g._say.modulate = Color.WHITE; g._say.outline_modulate = Color(0.05, 0.08, 0.15); g._say.position.y = 1.55; g._say.visibility_range_end = 26.0; g.add_child(g._say)
	g.position = at + Vector3.UP * 0.02; g._home = Transform3D(Basis(), g.position); g.middle_of_life = at; g._for = g._r.randf_range(1.0, 6.0); g.add_to_group("goats"); g.add_to_group("usable"); return g


func facing() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func lick_point(_from: Vector3) -> Vector3: return global_position + Vector3.UP * 0.72 + facing() * 0.18
func lick_weight() -> float: return 0.35
func can_use(h: Human) -> bool: return state != HELD and state != DOWN and state != CHARGE and state != FOLLOW and h.state == Human.WALK and h.global_position.distance_to(global_position) < 1.7
func use_text() -> String: return "Scratch %s" % title
func use(_h: Human) -> void: cross = 0.0; _go(FOLLOW, 45.0); say("Mehhh!"); Fx.hearts(get_parent(), global_position + Vector3.UP * 1.2)
func grabbed() -> void: _go(HELD, 99.0); say("MEH!")
func flung() -> void:
	cross = 30.0; _go(WATCH, 1.2)
	if linear_velocity.length() > 5.0: topple(1.6)
func say(t: String) -> void: _say.text = t; _said = 1.3


## Goes stiff and falls over, as some goats do. It is fine.
func topple(secs := 2.0) -> void: _go(DOWN, secs)


func _go(to: int, secs: float) -> void: state = to; _for = secs; _stuck = 0.0


func _physics_process(dt: float) -> void:
	_said = maxf(_said - dt, 0.0); _say.modulate.a = minf(_said * 3.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _say.position.y = 1.55 + (1.3 - _said) * 0.14; cross = maxf(cross - dt, 0.0); _for -= dt; _meh -= dt; _want = Vector3.ZERO
	human = Human.near(global_position); var at := global_position; var h := human.global_position; var to := h - at; to.y = 0.0; var far := to.length(); var fast := 2.4
	_on = not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 0.12, 1, [get_rid()])).is_empty()
	if _meh < 0.0 and far < 14.0 and state in [GRAZE, WALK, WATCH, PROUD, FOLLOW]: _meh = _r.randf_range(5.0, 16.0); say(WORDS[_r.randi() % WORDS.size()])
	match state:
		GRAZE: if _for <= 0.0: _wander()
		WALK:
			var d := _goal - at; d.y = 0.0; _want = d.normalized() * PACE * (1.0 if d.length() > 1.5 else 0.6)
			if d.length() < 0.4 or _for <= 0.0: _go(GRAZE, _r.randf_range(3.0, 9.0))
		WATCH:
			_face(to, dt * 4.0); if _for <= 0.0 or far > 9.0: _go(GRAZE, _r.randf_range(2.0, 5.0))
		PAW: _face(to, dt * 6.0); if _for <= 0.0: _go(CHARGE, 2.6); _goal = h; say("!")
		CHARGE:
			if far > 1.6 and _for > 1.2: _goal = h
			var d := _goal - at; d.y = 0.0; _want = (d.normalized() if d.length() > 0.5 else facing()) * RUSH; fast = 26.0
			if far < 1.05 and absf(h.y - at.y) < 1.1: _butt(to.normalized() if far > 0.05 else facing())
			elif _for <= 0.0 or d.length() < 0.5: _go(WATCH, 1.5); say("Hm.")
		PROUD: _face(to, dt * 3.0); if _for <= 0.0: _go(WATCH, 1.5)
		HELD: _face(human.mouth() - at, dt * 3.0)
		DOWN: if _for <= 0.0 and _on: _go(WATCH, 2.2)
		FOLLOW:
			if far > 2.0: _want = to.normalized() * clampf(far * 1.3, PACE, TROT * 1.35); fast = 12.0
			else: _face(to, dt * 4.0)
			if _for <= 0.0 or far > 28.0: _go(GRAZE, 3.0); say("Hm.")
	if state in [GRAZE, WALK] and far < 5.5 and _r.randf() < dt * 0.5: _go(WATCH, _r.randf_range(1.2, 3.0))
	if state in [GRAZE, WALK, WATCH] and _fancies(to, far): _go(PAW, 0.9); say("Meh...")
	if _want.length() > 0.1: _face(_want, dt * (9.0 if state == CHARGE else 5.0))
	var v := linear_velocity; var flat := Vector3(v.x, 0, v.z)
	if _on and state != HELD and state != DOWN: flat = flat.move_toward(_want, dt * (fast * 4.0 if _want.length() < 0.1 else fast * 3.0))
	elif _on: flat = flat.move_toward(Vector3.ZERO, dt * (5.0 if state == HELD else 7.0))
	v.x = flat.x; v.z = flat.z; v.y -= 18.0 * dt; linear_velocity = v.limit_length(26.0)
	_hop(flat, dt)
	if at.y < world.terrain.sea - 0.35: linear_velocity = Vector3(0, 2.0, 0); if state != HELD: _swim_home(dt)
	if at.y < -20.0 or not at.is_finite(): global_transform = _home; linear_velocity = Vector3.ZERO


## Goats get over things. When something low is in the way, it hops.
func _hop(flat: Vector3, dt: float) -> void:
	if state in [WALK, FOLLOW, CHARGE] and _want.length() > 0.6 and flat.length() < 0.35 * _want.length(): _stuck += dt
	else: _stuck = maxf(_stuck - dt * 2.0, 0.0)
	if _stuck > 0.30 and _on: linear_velocity += Vector3.UP * 4.6 + _want.normalized() * 1.6; _stuck = -0.5; if state == WALK and _r.randf() < 0.5: _wander()


func _face(d: Vector3, k: float) -> void: if Vector2(d.x, d.z).length() > 0.05: yaw = lerp_angle(yaw, atan2(d.x, d.z), minf(k, 1.0))


func _wander() -> void:
	for i in 8:
		var a := _r.randf() * TAU; var p := middle_of_life + Vector3(cos(a), 0, sin(a)) * sqrt(_r.randf()) * roam; var y := world.terrain.height_at(p.x, p.z); var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
		if y < world.terrain.sea + 0.5 or absf(y - world.terrain.height_at(global_position.x, global_position.z)) > d * 0.55: continue
		var from := global_position + Vector3.UP * 0.5; if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, Vector3(p.x, maxf(y, global_position.y) + 0.6, p.z), 1, [get_rid()])).is_empty(): continue
		_goal = p; _go(WALK, 3.0 + d / PACE); return
	_go(GRAZE, _r.randf_range(2.0, 4.0))


## Would now be a good moment? Your back is turned, or you are lying down, or it is cross; and nobody has been butted for a while.
func _fancies(to: Vector3, far: float) -> bool:
	if polite or penned or human.asleep or far < 2.4 or far > 10.0 or absf(human.global_position.y - global_position.y) > 1.0: return false
	var now := Engine.get_physics_frames() / float(Engine.physics_ticks_per_second); if now - last_butt < (7.0 if cross > 0.0 else 24.0): return false
	if human.state != Human.WALK and human.state != Human.FLOP: return false
	var back := human.facing().dot(-to.normalized()) < -0.25; if not (back or cross > 0.0): return false
	return _r.randf() < get_physics_process_delta_time() * (0.8 if cross > 0.0 else 0.10)


func _butt(way: Vector3) -> void:
	last_butt = Engine.get_physics_frames() / float(Engine.physics_ticks_per_second); cross = 0.0
	if human.scooter: human.scooter.leave(way * 6.0 + Vector3.UP * 6.0)
	elif human.mount: human.mount.throw_off(way * 6.0 + Vector3.UP * 6.0)
	else: human.flung(way * 7.5 + Vector3.UP * 6.2); human.state = Human.FLOP; human.flop_left = 1.0
	Save.state.stats.butted = int(Save.state.stats.get("butted", 0)) + 1; Save.touch(); if human.camera: human.camera.shake(0.7)
	Fx.dust(get_parent(), human.global_position + Vector3.UP * 0.2); linear_velocity = -way * 1.5 + Vector3.UP * 2.0; _go(PROUD, 1.8); say("MEH!")


func _swim_home(dt: float) -> void:
	var d := middle_of_life - global_position; d.y = 0.0; linear_velocity.x = d.normalized().x * 2.4; linear_velocity.z = d.normalized().z * 2.4; _face(d, dt * 3.0); if state != WALK: _goal = middle_of_life; _go(WALK, 20.0)
