class_name Beast extends RigidBody3D
## A farm animal: a cow, a sheep, a pig, a hen and so on, all from data/beasts.json. They graze, wander, stare, run away or come along, and object to being licked.
## The big ones can be ridden, each in its own way, and all of them may come aboard the ship.

enum { REST, GRAZE, WALK, WATCH, HELD, DOWN, FOLLOW, FLEE, RIDDEN }
static var kinds := {}
static var _docs := {}
static var _coats := {}
var human: Human
var world: World
var kind := ""
var k := {}							# what is true of its kind
var title := ""
var state := GRAZE
var yaw := 0.0
var middle := Vector3.ZERO
var roam := 7.0
var hurry := 1.0					# how much faster than a stroll it goes
var pen: Array = []					# [x0, z0, x1, z1]: it does not leave
var springy := false
var tame := false					# follows you of its own accord
var pet := ""						# can come along for good, as this pet
var model: Node3D
var ap: AnimationPlayer
var _want := Vector3.ZERO
var _goal := Vector3.ZERO
var _for := 2.0
var _stuck := 0.0
var _on := false
var _on_in := 0.0
var _say: Label3D
var _said := 0.0
var _word := 4.0
var _clip := ""
var _r := RandomNumberGenerator.new()
var _home := Vector3.ZERO
var _tilt := 0.0; var _fall := 0.0; var _held := 0.0; var _squash := 0.0; var _squash_v := 0.0
var _lickback := 0.0
var _wool: Array[MeshInstance3D] = []
var rider: Human
var aboard: Ship
var tilt := Basis()			# how the back leans, for the rider's limbs too
var lift := 0.0				# and how much higher it is than when standing still
var speed := 0.0
var _steer := Vector3.ZERO
var floats := false				# in water too deep to stand in
var dirt := 0.0					# how muddy it is, 1 to 0; licking helps
var _mud: ShaderMaterial
var _up := 0.0; var _spray := 0.0
var _cool := 0.0; var _mood := 6.0; var _sulk := 0.0; var _bolt := 0.0
var _bones: Skeleton3D; var _back := -1; var _back_at := Vector3.ZERO


## Everybody who lives in one district.
static func herd(where: String, w: World, h: Human) -> Array[Beast]:
	var out: Array[Beast] = []
	for d: Dictionary in Data.read("beasts").herd:
		if d["in"] != where or Save.state.pets.has(d.get("pet", "-")): continue
		var y := w.terrain.height_at(d.at[0], d.at[1]); var r := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(d.at[0], y + 1.2, d.at[1]), Vector3(d.at[0], y - 1.0, d.at[1]), 1)); var b := make(d, r.position if not r.is_empty() else Vector3(d.at[0], y, d.at[1]), w, h); w.props.add_child(b); out.append(b)
	return out


static func make(d: Dictionary, at: Vector3, w: World, h: Human) -> Beast:
	if kinds.is_empty(): kinds = Data.read("beasts").kinds
	var b := Beast.new(); b.kind = d.kind; b.k = kinds[d.kind]; b.title = d.get("name", ""); b.name = (b.title if b.title != "" else String(d.kind)).to_pascal_case(); b.world = w; b.human = h; b.yaw = deg_to_rad(d.get("yaw", 0.0)); b.roam = d.get("roam", 7.0); b.pen = d.get("pen", []); b._r.seed = hash(b.title + str(at)); b.springy = b.k.has("bounce"); b.tame = d.get("tame", false); b.pet = d.get("pet", "")
	b.mass = b.k.mass; b.lock_rotation = true; b.collision_layer = 4; b.collision_mask = 1 | 2 | 4; b.gravity_scale = 0.0; b.can_sleep = false; b.continuous_cd = b.mass < 6.0; var f := PhysicsMaterial.new(); f.friction = 0.0; f.bounce = 0.0; b.physics_material_override = f
	for z: float in b.k.legs: var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = b.k.r; s.height = b.k.tall; c.shape = s; c.position = Vector3(0, b.k.tall * 0.5, z); b.add_child(c)
	b.position = at + Vector3.UP * 0.03; b.basis = Basis(Vector3.UP, b.yaw); b._home = b.position; b.middle = at; b._for = b._r.randf_range(0.5, 6.0); b._word = b._r.randf_range(2.0, 14.0); b._dress(int(d.get("coat", 0))); b.add_to_group("beasts"); if b.k.get("scratch", true): b.add_to_group("usable")
	return b


func _dress(coat: int) -> void:
	model = Beast.body(kind, coat); add_child(model); ap = model.find_children("*", "AnimationPlayer", true, false)[0]; ap.playback_default_blend_time = 0.3; if k.has("wool"): for g: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): _fleece(g)
	_say = Beast.label(); add_child(_say)


## The animal as it is seen, in one of its coats, with its movements ready to play.
static func body(what: String, coat: int) -> Node3D:
	var q: Dictionary = kinds[what]
	if not _docs.has(what):
		_docs[what] = load("res://assets/animals/%s.gltf" % what)
		var s: Node = _docs[what].instantiate(); var p: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]; for n in p.get_animation_list(): p.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		s.free()
	var out: Node3D = _docs[what].instantiate(); var key := "%s%d" % [what, coat]
	if not _coats.has(key):
		var pic: String = q.coats[coat]; var m := StandardMaterial3D.new(); m.albedo_texture = picture(pic); m.roughness = 0.85; m.metallic_specular = 0.25; m.rim_enabled = true; m.rim = 0.25; m.rim_tint = 0.6; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; _coats[key] = m
		if q.get("cut", false): m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.4; m.rim_enabled = false
		if q.get("sea", false): m.roughness = 0.24; m.metallic_specular = 0.5; m.rim_enabled = false; m.albedo_color = Color(q.get("wet", "#ffffff"))		# always just out of the water
	for g: MeshInstance3D in out.find_children("*", "MeshInstance3D", true, false): g.material_override = _coats[key]; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.visibility_range_end = 60.0 + 60.0 * float(q.tall); g.custom_aabb = AABB(Vector3(-2.2, -0.6, -2.6), Vector3(4.4, maxf(3.6, float(q.tall) * 2.0 + 0.6), 5.2))
	return out


static func label() -> Label3D: var l := Label3D.new(); l.set_meta("for", "speech"); l.font = load("res://assets/ui/fredoka.woff2"); l.font_size = 64; l.outline_size = 18; l.pixel_size = 0.0042; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.outline_modulate = Color(0.05, 0.08, 0.15); l.visibility_range_end = 28.0; l.modulate.a = 0.0; return l


## Curly wool: thin layers over the back and sides, as the goats wear their hair.
## An animal's picture by its name, whichever way it is stored.
static func picture(n: String) -> Texture2D:
	for e: String in [".webp", ".jpg"]: if ResourceLoader.exists("res://assets/animals/textures/" + n + e): return load("res://assets/animals/textures/" + n + e)
	push_error("no picture for " + n); return null


func _fleece(g: MeshInstance3D) -> void:
	const LAYERS := 10
	if not _coats.has("wool"): var m := ShaderMaterial.new(); m.shader = preload("res://shaders/wool.gdshader"); m.set_shader_parameter("albedo_map", picture(k.coats[0])); _coats["wool"] = m
	for i in LAYERS: var l: MeshInstance3D = g.duplicate(); g.get_parent().add_child(l); l.material_override = _coats["wool"]; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; l.set_instance_shader_parameter("layer", float(i + 1) / LAYERS); l.visibility_range_end = 16.0 if i % 2 == 0 else 30.0; _wool.append(l)


func facing() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func lick_point(_from: Vector3) -> Vector3: return global_position + Vector3.UP * float(k.tall) * 0.72 + facing() * float(k.legs[0]) * 0.5
func lick_weight() -> float: return 0.35
func licked(h: Human) -> bool:
	Bus.beast_licked.emit(self)
	if dirt > 0.0: _wash(h); return false
	if not k.get("licks_back", false): return true
	say(_words()); _go(FOLLOW, 14.0); _lickback = 1.4; Fx.hearts(get_parent(), global_position + Vector3.UP * (float(k.tall) + 0.3)); yaw = lerp_angle(yaw, atan2(h.global_position.x - global_position.x, h.global_position.z - global_position.z), 0.2); return false
func can_use(h: Human) -> bool: return rider == null and _cool <= 0.0 and state not in [HELD, DOWN] and (state != FOLLOW or k.has("ride")) and (h.state == Human.WALK or (k.get("sea", false) and h.state == Human.SWIM)) and h.global_position.distance_to(global_position) < 1.5 + float(k.legs[0]) + (0.9 if k.get("sea", false) else 0.0)
func use_text() -> String:
	if pet != "": return "Take %s along" % title
	return "%s %s" % ["Ride" if k.has("ride") else k.get("use", "Scratch"), title if title != "" else "the " + kind]
func use(h: Human) -> void:
	if k.has("ride"): mount(h); return
	if pet != "": Bus.adopted.emit(self); return
	_go(FOLLOW, 40.0); say(_words()); Fx.hearts(get_parent(), global_position + Vector3.UP * (float(k.tall) + 0.3))
func grabbed() -> void: _go(HELD, 99.0); say(k.say[k.say.size() - 1])
func flung() -> void: _go(WATCH, 1.2); if linear_velocity.length() > 5.0: _go(DOWN, 1.3)
func say(t: String, secs := 1.4) -> void: _say.text = t; _said = secs
func _words() -> String: return k.say[_r.randi() % k.say.size()]
func _go(to: int, secs: float) -> void: state = to; _for = secs; _stuck = 0.0


## Somebody has landed on its back.
func bounced(_h: Human) -> void: Bus.bounced_on.emit.call_deferred(self); _squash_v = -9.0; say(["Baa!", "BAA!", "Baaa?", "Oof."][_r.randi() % 4]); if state == GRAZE: _go(WATCH, 1.5)


## Up you get.
func mount(h: Human) -> void:
	if rider or h.mount or h.scooter: return
	h.tongue.let_go(); rider = h; h.mount = self; h.state = Human.MOUNT; h.collision_layer = 0; h.collision_mask = 0; h.velocity = Vector3.ZERO; h.aboard = null; remove_from_group("usable"); _go(RIDDEN, 1e9); _cool = 0.4; _mood = _r.randf_range(5.0, 9.0); _sulk = 0.0; _squash_v = -3.0; say(_words())
	Save.state.stats["riding"] = int(Save.state.stats.get("riding", 0)) + 1; if not Save.state.ridden.has(kind): Save.state.ridden.append(kind); Bus.animal_ridden.emit(kind, self)
	Save.touch()


## And down again; thrown, if there is somewhere to throw to.
func throw_off(out := Vector3.ZERO) -> void:
	if rider == null: return
	var h := rider; rider = null; h.mount = null; h.state = Human.WALK; h.collision_layer = 2 | 8; h.collision_mask = 1 | 4 | 16; add_collision_exception_with(h); var side := Basis(Vector3.UP, yaw) * Vector3(float(k.r) + 0.55, 0, 0)
	if out == Vector3.ZERO: h.global_position = global_position + Vector3.UP * 0.12; if h.test_move(h.global_transform, side): side = -side
	if out == Vector3.ZERO: h.global_position += side; h.velocity = linear_velocity * 0.4 + Vector3.UP * 2.6
	else: h.global_position = global_position + Vector3.UP * float(k.ride.saddle[0]) * 0.8; h.flung(out); h.state = Human.FLOP; h.flop_left = 1.0
	h.reset_physics_interpolation(); get_tree().create_timer(0.7).timeout.connect(func() -> void: if is_instance_valid(h): remove_collision_exception_with(h)); middle = global_position; pen = []; _go(WATCH, 2.0); add_to_group("usable"); _cool = 0.6; lift = 0.0; tilt = Basis()


## One tick of being ridden, called by the Human. Pigs slide, sheep bounce, cows are cows, and donkeys have opinions.
func carry(h: Human, dt: float) -> void:
	if (h.pressed("use") or h.pressed("flop")) and _cool <= 0.0: throw_off(); return
	var q: Dictionary = k.ride; var w := h.wish; var top: float = q.fast if h.running else q.slow; _sulk = maxf(_sulk - dt, 0.0); _bolt = maxf(_bolt - dt, 0.0)
	if q.get("stubborn", false) and w.length() > 0.3:
		_mood -= dt
		if _mood <= 0.0 and _on: _mood = _r.randf_range(6.0, 11.0); _sulk = 1.5; say("No.")
	if _sulk > 0.0: w = Vector3.ZERO; if _sulk <= dt * 1.5: _bolt = 3.0; say("Fine.")
	if _bolt > 0.0: top *= 1.45
	if w.length() > 0.12: var off := wrapf(atan2(w.x, w.z) - yaw, -PI, PI); yaw += clampf(off * 6.0, -1.0, 1.0) * minf(float(q.turn) * dt, absf(off)); _steer = facing() * w.length() * top * clampf(cos(off) * 1.2 + 0.1, 0.1, 1.0)
	else: _steer = Vector3.ZERO
	_spray -= dt
	if floats and speed > 4.5 and _spray <= 0.0: _spray = 0.12; Fx.burst(get_parent(), Vector3(global_position.x, world.terrain.sea + 0.1, global_position.z) + facing() * float(k.legs[0]), 12, 0.8, Vector2(0.09, 0.09), 3.4, 55.0, [Color(0.85, 0.95, 1.0), Color(1, 1, 1)], -9.0, true)
	if q.has("stomp") and not floats: _up = _up + dt if not _on else 0.0 if _up < 0.22 else _stomp(q.stomp)
	if h._early > 0.0 and floats and q.has("leap"): h._early = 0.0; linear_velocity.y = q.leap; floats = false; _on_in = 0.3; say(_words())
	elif h._early > 0.0 and (_on or aboard): h._early = 0.0; linear_velocity.y = q.jump; _on = false; _on_in = 0.15; _squash_v = 2.0; say(_words()); Save.state.stats.jumps += 1
	elif q.has("boing") and _on and speed > 1.0: linear_velocity.y = q.boing; _on = false; _on_in = 0.12; _squash_v = -5.0
	if h.pull != Vector3.ZERO: linear_velocity += h.pull / (Human.WEIGHT + mass) * dt * (0.4 if _on else 1.0)
	h.global_position = global_position; h.velocity = linear_velocity; h.heading = yaw; h.air = 0.0; h.flapped = false
	if _on and Engine.get_physics_frames() % 60 == 0 and aboard == null and global_position.y > world.terrain.sea + 0.3: h.last_safe = global_position


## Something very heavy comes down: everything loose hops, and so does everybody.
func _stomp(far: float) -> float:
	var at := global_position; if rider and rider.camera: rider.camera.shake(0.7)
	_squash_v = -6.0; for i in 10: Fx.dust(get_parent(), at + Vector3(cos(i * TAU / 10.0), 0.05, sin(i * TAU / 10.0)) * far * 0.35)
	var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = far; q.shape = s; q.transform = Transform3D(Basis(), at); q.collision_mask = 4 | 16; q.exclude = [get_rid()]
	for r in get_world_3d().direct_space_state.intersect_shape(q, 40):
		var o: Node3D = r.collider; var d := o.global_position - at; d.y = 0.0; var near := 1.0 - clampf(d.length() / far, 0.0, 0.8)
		if o is Beast and o.rider == null: o.linear_velocity.y = 5.5 * near; o.say(o.k.say[o.k.say.size() - 1])
		elif o is RigidBody3D and not o.freeze: o.sleeping = false; o.apply_central_impulse((Vector3.UP * 9.0 + d.normalized() * 1.5) * o.mass * near)
		elif o is Person: o.bowl(d.normalized() * 3.0 * near)
	return 0.0


## Mud comes off a little at a time.
func muddy(on: bool) -> void:
	dirt = 1.0 if on else 0.0
	if on and _mud == null: _mud = ShaderMaterial.new(); _mud.shader = preload("res://shaders/mud.gdshader")
	for g: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): g.material_overlay = _mud if on else null
	if _mud: _mud.set_shader_parameter("dirt", dirt)


func _wash(h: Human) -> void:
	dirt = maxf(dirt - 0.2, 0.0); if dirt < 0.02: dirt = 0.0
	_mud.set_shader_parameter("dirt", dirt); _squash_v = -2.0; say(_words() if dirt > 0.0 else k.say[k.say.size() - 1], 1.8); Fx.burst(get_parent(), h.tongue.tip, 22, 0.9, Vector2(0.08, 0.08), 3.0, 65.0, [Color(0.36, 0.24, 0.13), Color(0.50, 0.36, 0.22), Color(0.85, 0.95, 1.0)], -7.0, true)
	if dirt <= 0.0: muddy(false); Fx.confetti(get_parent(), global_position + Vector3.UP * float(k.tall)); Bus.beast_washed.emit(self)


func seat() -> Vector3: return Vector3(0, float(k.ride.saddle[0]) - 0.045, float(k.ride.saddle[1]))
func rack() -> Vector3: return Vector3(0, float(k.ride.saddle[0]) - 0.02, float(k.ride.saddle[1]) - 0.42)
func grip(i: int) -> Vector3: return Vector3(0.13 if i == 0 else -0.13, float(k.ride.saddle[0]) + float(k.ride.hold[0]), float(k.ride.saddle[1]) + float(k.ride.hold[1]))
func foot(i: int) -> Vector3: return Vector3((float(k.ride.saddle[2]) + 0.09) * (1.0 if i == 0 else -1.0), maxf(float(k.ride.saddle[0]) - 0.54, 0.09), float(k.ride.saddle[1]) + 0.20)


func _physics_process(dt: float) -> void:
	human = Human.near(global_position); var at := global_position; var h := human.global_position; var to := h - at; to.y = 0.0; var far := to.length(); var near := far < 90.0
	if not near and state in [REST, GRAZE, WATCH] and _on and Engine.get_physics_frames() % 8 != 0: return		# far away it only needs a thought now and then
	_for -= dt; _want = Vector3.ZERO; var quick := 2.4; _lickback = maxf(_lickback - dt, 0.0); _on_in -= dt; _cool = maxf(_cool - dt, 0.0)
	if _on_in <= 0.0:
		_on_in = 0.0 if state in [HELD, DOWN, FLEE, FOLLOW, RIDDEN] or aboard else 0.05; var under := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.35, at + Vector3.DOWN * 0.14, 1, [get_rid()])); _on = not under.is_empty()
		if _on: aboard = under.collider as Ship
		elif aboard and not aboard.holds(at): aboard = null
	var deck := Vector3.ZERO; if aboard: deck = aboard.going(at); deck.y = 0.0; yaw += aboard.spin * dt
	_word -= dt; if _word < 0.0 and far < 16.0 and state != HELD: _word = _r.randf_range(6.0, 22.0); say(_words())
	match state:
		REST, GRAZE: if _for <= 0.0: _wander()
		WALK:
			var d := _goal - at; d.y = 0.0; _want = d.normalized() * float(k.walk) * hurry
			if d.length() < 0.45 or _for <= 0.0: _go(GRAZE if _r.randf() < 0.7 else REST, _r.randf_range(3.0, 10.0))
		WATCH: _face(to, dt * 3.0); if _for <= 0.0 or far > 11.0: _go(GRAZE, _r.randf_range(2.0, 6.0))
		HELD: _face(human.mouth() - at, dt * 3.0)
		DOWN: if _for <= 0.0 and _on: _go(WATCH, 1.6)
		FLEE:
			_want = (-to.normalized() + Vector3(sin(_for * 9.0), 0, cos(_for * 7.0)) * 0.6).normalized() * float(k.run); quick = 16.0; if _for <= 0.0: _go(WATCH, 1.0)
		FOLLOW:
			var gap := 1.35 + float(k.legs[0]) + float(k.r)
			if far > gap: _want = to.normalized() * clampf((far - gap) * 1.4 + 0.4, 0.5, float(k.run) * 1.15); quick = 10.0
			else: _face(to, dt * 4.0); if _lickback > 0.0 and _lickback < 0.7 and k.get("licks_back", false): _lick_back()
			if (_for <= 0.0 and not tame) or far > 32.0: _go(GRAZE, 3.0)
		RIDDEN: _want = _steer; quick = k.ride.grip
	if state in [REST, GRAZE, WALK, WATCH] and near:
		var fast := human.velocity.length(); var shy: float = k.get("shy", 0.0)
		if shy > 0.0 and far < shy and fast > 3.2:		# whoever stands there and stares runs as well
			_go(FLEE, _r.randf_range(0.9, 1.7)); say(k.say[k.say.size() - 1])
			if kind == "chicken": Fx.burst(get_parent(), at + Vector3.UP * 0.3, 10, 1.6, Vector2(0.05, 0.02), 2.0, 60.0, [Color(0.95, 0.9, 0.85), Color(0.62, 0.25, 0.12)], -1.2)
		elif state == WATCH: pass
		elif tame and far < 16.0 and far > 4.0: _go(FOLLOW, 20.0)
		elif far < 4.5 and _r.randf() < dt * 0.4: _go(WATCH, _r.randf_range(1.2, 3.5))
	if pen.size() == 4 and state != HELD and _want != Vector3.ZERO: _keep_in(at)
	if _want.length() > 0.1 and state != RIDDEN: _face(_want, dt * (8.0 if quick > 8.0 else 3.2))
	var v := linear_velocity; var flat := Vector3(v.x, 0, v.z) - deck
	if _on and state not in [HELD, DOWN]: flat = flat.move_toward(_want, dt * (quick * 4.0 if _want.length() < 0.1 else quick * 2.6))
	elif _on: flat = flat.move_toward(Vector3.ZERO, dt * (5.0 if state == HELD else 7.0))
	elif state == RIDDEN: flat = flat.move_toward(_want, dt * 7.0)
	speed = flat.length(); v.x = flat.x + deck.x; v.z = flat.z + deck.z; v.y -= 18.0 * dt; if _on and _want == Vector3.ZERO and state not in [HELD, DOWN] and v.y > -2.0: v.y = maxf(v.y, -0.6)
	linear_velocity = v.limit_length(26.0); _hop(flat, dt)
	floats = at.y < world.terrain.sea - float(k.tall) * 0.62 + (0.34 if floats else 0.0) and aboard == null and linear_velocity.y < 2.0; if floats: _paddle(dt)
	if at.y < -20.0 or not at.is_finite(): global_position = _home; linear_velocity = Vector3.ZERO; reset_physics_interpolation()


## They all swim, with their heads up and not very fast. Hippos and crocodiles are at home there.
func _paddle(dt: float) -> void:
	var want := world.terrain.sea - float(k.tall) * 0.60 + (world.terrain.swell(global_position.x, global_position.z) if k.get("water", false) else 0.0); linear_velocity.y = move_toward(linear_velocity.y, clampf((want - global_position.y) * 6.0, -1.5, 1.8), 34.0 * dt); if state == HELD: return
	var d := Vector3.ZERO; var fast := 2.6
	if state == RIDDEN:
		d = (_steer / float(k.ride.fast if rider.running else k.ride.slow)).limit_length(1.0)
		if k.ride.has("swim"): fast = float(k.ride.swim) * (1.0 if rider.running else 0.62)
		if k.get("sea", false): d = _off_the_beach(d)
	elif k.get("water", false): d = _want.normalized() if _want.length() > 0.1 else Vector3.ZERO; fast = float(k.walk) * hurry if k.get("sea", false) else 1.3
	else: d = middle - global_position; d.y = 0.0; d = d.normalized()
	linear_velocity.x = move_toward(linear_velocity.x, d.x * fast, (9.0 + fast) * dt); linear_velocity.z = move_toward(linear_velocity.z, d.z * fast, (9.0 + fast) * dt); speed = Vector2(linear_velocity.x, linear_velocity.z).length(); if state != RIDDEN and d != Vector3.ZERO: _face(d, dt * 3.0)


## A shark turns round where it gets shallow.
func _off_the_beach(d: Vector3) -> Vector3:
	var t := world.terrain; var p := global_position; var a := p + (linear_velocity * Vector3(1, 0, 1)).normalized() * 2.6
	if t.height_at(p.x, p.z) < t.sea - 1.25 and t.height_at(a.x, a.z) < t.sea - 1.25: return d
	var down := Vector3(t.height_at(p.x - 1.5, p.z) - t.height_at(p.x + 1.5, p.z), 0, t.height_at(p.x, p.z - 1.5) - t.height_at(p.x, p.z + 1.5)).normalized(); return d - down * minf(d.dot(down), 0.0) + down * 0.35


## Turning is a decision, not a result of bumping into things.
func _integrate_forces(s: PhysicsDirectBodyState3D) -> void: s.transform = Transform3D(Basis(Vector3.UP, yaw), s.transform.origin); s.angular_velocity = Vector3.ZERO


func _keep_in(at: Vector3) -> void:
	if at.x < pen[0] and _want.x < 0.0 or at.x > pen[2] and _want.x > 0.0: _want.x = -_want.x
	if at.z < pen[1] and _want.z < 0.0 or at.z > pen[3] and _want.z > 0.0: _want.z = -_want.z


func _hop(flat: Vector3, dt: float) -> void:
	if state in [WALK, FOLLOW, FLEE, RIDDEN] and _want.length() > 0.4 and flat.length() < 0.35 * _want.length(): _stuck += dt
	else: _stuck = maxf(_stuck - dt * 2.0, 0.0)
	if _stuck <= 0.35 or not _on: return
	_stuck = -0.5
	var wet := global_position.y < world.terrain.sea + 0.1
	if state == WALK and not wet: _wander()
	elif mass < 90.0 or state == RIDDEN or wet: linear_velocity += Vector3.UP * 4.2 + _want.normalized() * 1.4


func _face(d: Vector3, q: float) -> void: if Vector2(d.x, d.z).length() > 0.05: yaw = lerp_angle(yaw, atan2(d.x, d.z), minf(q, 1.0))


func _wander() -> void:
	var t := world.terrain; var y0 := t.height_at(global_position.x, global_position.z)
	if y0 < t.sea + 0.1 and not k.get("water", false) and aboard == null: _goal = _home; _go(WALK, 6.0); return
	for i in 6:
		var a := _r.randf() * TAU; var p := middle + Vector3(cos(a), 0, sin(a)) * sqrt(_r.randf()) * roam; if pen.size() == 4: p.x = clampf(p.x, pen[0], pen[2]); p.z = clampf(p.z, pen[1], pen[3])
		var d := Vector2(p.x - global_position.x, p.z - global_position.z).length(); var y := t.height_at(p.x, p.z); if d < 0.8: continue
		var wet: bool = k.get("water", false)
		var salt: bool = k.get("sea", false); if salt and y > t.sea - 1.7: continue
		if wet and not salt and (y > t.sea + 0.35 or y < t.sea - 3.2): continue
		if not wet and (y < t.sea + 0.5 or absf(y - y0) > d * 0.45 or not _dry(p, minf(y0, t.sea + 0.35))): continue
		var from := global_position + Vector3.UP * float(k.tall) * 0.6; if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, Vector3(p.x, maxf(y, y0) + float(k.tall) * 0.6, p.z), 1, [get_rid()])).is_empty(): continue
		_goal = p; _go(WALK, 3.0 + d / float(k.walk)); return
	_go(GRAZE, _r.randf_range(2.0, 5.0))


## No wading and no cliffs: the whole way there has to be dry, or at least drier than here, and not too steep.
func _dry(p: Vector3, low: float) -> bool:
	var last := world.terrain.height_at(global_position.x, global_position.z); var stride := Vector2(p.x - global_position.x, p.z - global_position.z).length() / 7.0
	for i in 7:
		var q := global_position.lerp(p, (i + 1) / 7.0); var y := world.terrain.height_at(q.x, q.z); if y < low - 0.02 or absf(y - last) > stride * 0.52 + 0.05: return false
		last = y
	return true


## A cow's tongue is no joke either.
func _lick_back() -> void:
	_lickback = 0.0; if human.state != Human.WALK or not human.playing(): return
	var way := (human.global_position - global_position); way.y = 0.0; human.flung(way.normalized() * 4.5 + Vector3.UP * 5.2); if human.camera: human.camera.shake(0.35)
	say(k.get("back_word", "Slurp.")); Fx.splash(get_parent(), human.global_position + Vector3.UP * 1.2); _go(WATCH, 2.0)


func _process(dt: float) -> void:
	var far := global_position.distance_to(human.global_position); if far > 130.0: ap.speed_scale = 0.0; return
	_said = maxf(_said - dt, 0.0); _say.modulate.a = minf(_said * 3.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _say.position = Vector3(0, float(k.tall) + 0.45 + (1.4 - minf(_said, 1.4)) * 0.12, 0)
	var v := linear_velocity; var sp := speed; var ease_ := 1.0 - exp(-dt * 8.0); var clip := "idle"; var rate := 1.0; var len: Dictionary = k.len
	if state == HELD: clip = "run" if len.has("run") else "walk"; rate = 1.7
	elif sp > 0.12: clip = "run" if sp > float(k.gait) and len.has("run") or not len.has("walk") else "walk"; rate = clampf(sp * float(len[clip]) / float(k.stride[0 if clip == "walk" else 1]), 0.35, 3.0)
	elif state == GRAZE and len.has("graze"): clip = "graze"; rate = k.get("munch", 1.0)
	elif state == REST and len.has("idle2"): clip = "idle2"; rate = 0.8
	else: rate = k.get("calm", 0.6)
	if clip != _clip: _clip = clip; ap.play(clip, 0.3); if clip in ["graze", "idle"]: ap.seek(_r.randf() * float(len[clip]), false)
	ap.speed_scale = rate; _fall = lerpf(_fall, 1.0 if state == DOWN else 0.0, 1.0 - exp(-dt * (12.0 if state == DOWN else 5.0))); _held = lerpf(_held, 1.0 if state == HELD else 0.0, ease_)
	var slope := 0.0; if _on and far < 60.0: var t := world.terrain; var f := facing() * 0.4; var p := global_position; if absf(p.y - t.height_at(p.x, p.z)) < 0.25: slope = -atan2(t.height_at(p.x + f.x, p.z + f.z) - t.height_at(p.x - f.x, p.z - f.z), 0.8)
	_tilt = lerpf(_tilt, clampf(slope, -0.5, 0.5) if _on else clampf(-v.y * 0.05, -0.5, 0.5), ease_); _squash_v += (-_squash * 300.0 - _squash_v * 11.0) * dt; _squash = clampf(_squash + _squash_v * dt, -0.45, 0.25); var q := 1.0 + _squash; var tick := Time.get_ticks_msec() * 0.001
	model.transform = Transform3D(Basis(Vector3.RIGHT, _tilt - _held * (0.15 + 0.10 * sin(tick * 9.0))) * Basis(Vector3.BACK, _fall * 1.45 + _held * sin(tick * 13.0) * 0.12) * Basis.from_scale(Vector3(1.0 / sqrt(q), q, 1.0 / sqrt(q))), Vector3(_fall * float(k.tall) * 0.3, _fall * float(k.r) * 0.5, 0))
	if rider:
		if _back < 0: _find_back()
		var p := _bones.get_bone_global_pose(_back).origin - _back_at; lift = lerpf(lift, clampf(p.y, -0.2, 0.25) + float(k.ride.saddle[0]) * _squash, 1.0 - exp(-dt * 25.0)); tilt = Basis(Vector3.RIGHT, _tilt)


## The bone nearest to where a rider sits: the rider goes up and down with it.
func _find_back() -> void:
	_bones = model.find_children("*", "Skeleton3D", true, false)[0]; var best := 9.0
	for i in _bones.get_bone_count(): var d := _bones.get_bone_global_rest(i).origin.distance_to(Vector3(0, float(k.ride.saddle[0]) - 0.2, float(k.ride.saddle[1]))); if d < best: best = d; _back = i
	_back_at = _bones.get_bone_global_pose(_back).origin
