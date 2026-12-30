class_name MuseCarHarm extends Node3D
## What blows have done to one car: dents, scratches, loose bumpers and doors, steam, smoke, and in the end a kettle that whistles, flames as in a good cartoon, a burst, and a black wreck.
## A car that has met nothing has none of this and costs nothing. When nobody looks it stands at its own place again, as good as new (MuseRoadCar.mend).
enum { HURT, DOOMED, WRECK }
const STEAM := 0.42						# from so much harm on there is steam,
const SMOKE := 0.68						# then dark smoke, and the engine coughs
const KETTLE := 2.6						# seconds from the first whistle to the burst: time to get out
const MANY := 10
static var _smoke_stuff := {}
static var _tongue: ArrayMesh
var car: MuseRoadCar
var stage := HURT
var t: float:							# seconds in this stage
	get: return (Engine.get_physics_frames() - _since) / float(Engine.physics_ticks_per_second)
var _since := Engine.get_physics_frames()
var gone := 0							# what has come off, as the shader counts it
var shove := Vector3.ZERO				# a wreck slides when it is pushed
var twirl := 0.0
var _dent := PackedVector4Array()
var _push := PackedVector4Array()
var _skin := ShaderMaterial.new()		# the body
var _rest := ShaderMaterial.new()		# and the wheels and doors,
var _bare: Array[ShaderMaterial] = []	# and the wheels that have lost their hub cap
var _swing := {}						# doors that hang open: side -> [angle, how fast]
var _hang := Vector4.ZERO				# bumpers that hang by one end
var _hang_to := Vector4.ZERO
var _lamps := Vector2.ONE
var _steam: GPUParticles3D
var _dark: GPUParticles3D
var _fire: MultiMeshInstance3D
var _glow: OmniLight3D
var _cough := 2.0
var _choke := 0.0
var _burnt := 0.0
var _by: Human							# who began it
var _shown := -1.0


static func forget() -> void: _smoke_stuff.clear(); _tongue = null
static func of(c: MuseRoadCar) -> MuseCarHarm:
	var w := MuseCarHarm.new(); w.name = "Harm"; w.car = c; c.wounds = w; c.add_child(w); return w


func _ready() -> void:
	set_process(false); set_physics_process(false); _skin.shader = preload("res://shaders/city_car_hurt.gdshader"); _rest.shader = _skin.shader; for m: ShaderMaterial in [_skin, _rest]: m.set_shader_parameter("boards", MuseCars.material().get_shader_parameter("boards"))
	_dent.resize(MANY); _push.resize(MANY); var l := car.visual; l.skin(MuseCarSkin.of(car.make, car.trade)); l.body.material_override = _skin; for g: MeshInstance3D in l.wheels: g.material_override = _rest; g.mesh = MuseCarSkin.wheel(car.make)
	for side: int in l.doors: (l.doors[side].get_child(0) as GeometryInstance3D).material_override = _rest
	_skin.set_shader_parameter("door", Vector2(MuseCars.HINGE.z, MuseCars.HINGE.z + 1.16)); var a: Array = MuseCars.AXLES[car.make]; _skin.set_shader_parameter("axles", Vector3(a[0], a[1], a[2])); _skin.set_shader_parameter("lamp", MuseCars.lamp(car.make)); _tell(); _clock()


func _tell() -> void:
	if absf(car.harm - _shown) < 0.002 and _burnt == 0.0: return
	_shown = car.harm; for m: ShaderMaterial in ([_skin, _rest] as Array[ShaderMaterial]) + _bare: m.set_shader_parameter("harm", car.harm); m.set_shader_parameter("burnt", _burnt)


# ---- blows ---------------------------------------------------------------------------------------------------------------
## Something hit it there (in the world), and it was pushed that way. much: as in MuseRoadCar.hurt. wide: how much of its side was hit, in metres; 0: found out.
func blow(much: float, at: Vector3, n: Vector3, wide := 0.0) -> void:
	var back := car.global_transform.affine_inverse(); var p := back * at; var way := back.basis * n; way.y = 0.0; if way.length() < 0.25 or much < 0.004: _tell(); return
	way = way.normalized(); var b: Array = MuseCars.BODY[MuseCars.like(car.make)]; var lies := absf(way.z) > 0.6; var half: float = b[4][1]; var end := 0; var depth: float
	if lies: end = 1 if way.z > 0.0 else 2; p.z = float(b[0][0]) - 0.05 if end == 1 else float(b[-1][0]) + 0.05; p.x = clampf(p.x, -half * 0.86, half * 0.86); p.y = 0.56; depth = clampf(much * 1.20, 0.03, 0.34)
	else: p.x = -signf(way.x) * (half + 0.02); p.z = clampf(p.z, float(b[0][0]) + 0.1, float(b[-1][0]) - 0.1); p.y = 0.58; depth = clampf(much * 0.75, 0.02, 0.17)
	if lies: way = Vector3(way.x * 0.6, 0.0, way.z).normalized()
	_add(p, way, depth, wide if wide > 0.0 else 0.62 if lies else 0.55, 0.50 if end == 1 else 0.40 if end == 2 else 0.20); _loosen(much, p, end); _tell()


func _add(p: Vector3, way: Vector3, depth: float, wide: float, most: float) -> void:
	var n: int = 0; var into := -1; var least := 0; for i in MANY:
		if _dent[i].w <= 0.0: continue
		n = maxi(n, i + 1); if _dent[i].w < _dent[least].w: least = i
		if Vector3(_push[i].x, _push[i].y, _push[i].z).dot(way) > 0.75 and Vector3(_dent[i].x, _dent[i].y, _dent[i].z).distance_to(p) < 0.42: into = i
	if into >= 0:		# in the same place once more: deeper, and wider
		var o := Vector3(_dent[into].x, _dent[into].y, _dent[into].z).lerp(p, 0.35); _dent[into] = Vector4(o.x, o.y, o.z, minf(_dent[into].w + depth * 0.75, most)); _push[into].w = maxf(_push[into].w, wide) + 0.03
	else: into = n if n < MANY else least; _dent[into] = Vector4(p.x, p.y, p.z, minf(depth, most)); _push[into] = Vector4(way.x, way.y, way.z, wide); n = maxi(n, into + 1)
	_skin.set_shader_parameter("dent", _dent); _skin.set_shader_parameter("push", _push); _skin.set_shader_parameter("dents", n)


## What comes off, or nearly: a bumper hangs by one end and flies off the next time, a lamp goes out, a door springs open, a hub cap rolls away, a wheel stands crooked.
func _loosen(much: float, p: Vector3, end: int) -> void:
	var l := car.visual; var v := car.velocity
	if end and not gone & end and (much > 0.10 or car.harm > 0.35 and much > 0.04):
		var side := (1.0 if p.x < 0.0 else -1.0) if absf(p.x) > 0.2 else 1.0 if randf() < 0.5 else -1.0; var hung := _hang_to.x if end == 1 else _hang_to.z
		if hung != 0.0 or car.harm > 0.85: off(end)
		elif end == 1: _hang_to.x = 0.17; _hang_to.y = side
		else: _hang_to.z = 0.17; _hang_to.w = side
		set_physics_process(true)
	if end == 1 and car.harm > 0.2 and much > 0.06:
		var lit := _lamps; if p.x < 0.35: _lamps.x = 0.0
		if p.x > -0.35 and car.harm > 0.34: _lamps.y = 0.0
		if lit != _lamps: Sfx.play("car_tinkle", car.global_transform * p, -4.0, randf_range(0.95, 1.06))
		_skin.set_shader_parameter("lamps", _lamps); shine(car._beam)
	if end == 0 and much > 0.07 and p.z > -1.3 and p.z < 1.0:
		var side := -1 if p.x < 0.0 else 1
		if _swing.has(side): off(4, side)
		elif not gone & (8 if side < 0 else 16): _swing[side] = [0.5, 3.5]; _open(side); set_physics_process(true)
	if much > 0.09:
		var near := 0; var far := INF; for i in 4: var d := l.wheels[i].position.distance_to(p); if d < far: far = d; near = i
		if far < 1.5 and not l.bent.has(near):
			l.bent[near] = Basis(Vector3.BACK, signf(l.wheels[near].position.x) * randf_range(0.10, 0.19)) * Basis(Vector3.UP, randf_range(-0.16, 0.16)); l.roll(0.0, car._steer)
			if randf() < 0.75 or car.harm > 0.5: _cap(near, v)


## With one lamp there is less light on the road, and it comes from that side.
func shine(b: SpotLight3D) -> void: if b: var both := _lamps.x + _lamps.y; b.light_energy = 5.0 if both > 1.5 else 3.0 * both; b.position.x = 0.58 * (_lamps.y - _lamps.x)
func _open(side: int) -> void: gone |= 8 if side < 0 else 16; _skin.set_shader_parameter("gone", gone & 27)
func _cap(i: int, v: Vector3) -> void:
	var w := car.visual.wheels[i]; var s := signf(w.position.x); var one: ShaderMaterial = _rest.duplicate(); one.set_shader_parameter("gone", 4); w.material_override = one; _bare.append(one); MuseHubCap.roll(car.get_parent(), w.global_position + car.global_basis.x * s * 0.35, v * 0.5 + car.global_basis.x * s * randf_range(2.0, 4.0) + car._front() * randf_range(1.0, 4.0))


## It flies off. what: 1 the front bumper, 2 the one behind, 4 a door.
func off(what: int, side := 0, hard := 1.0) -> void:
	if Rumble.now == null: return
	var q: Array = MuseCarSkin.part(car.make, what); var mirror := Basis.from_scale(Vector3(-1, 1, 1)) if what == 4 and side > 0 else Basis(); var at := car.visual.global_transform; var mid: Vector3 = mirror * q[1]; var out := car.global_basis * Vector3(signf(mid.x) * 2.6 if what == 4 else randf_range(-1.4, 1.4), 0, -3.0 if what == 1 else 2.6 if what == 2 else randf_range(-1, 1))
	if what == 4:
		gone |= 8 if side < 0 else 16; _swing.erase(side); car.visual.swing(side, 0.0)
		if mirror != Basis(): mirror = Basis(Vector3.UP, PI)		# (a body must not be turned inside out: the door on the right is the left one the other way round)
	elif what == 1: gone |= 1; _hang.x = 0.0; _hang_to.x = 0.0
	else: gone |= 2; _hang.z = 0.0; _hang_to.z = 0.0
	_skin.set_shader_parameter("gone", gone & 27); _skin.set_shader_parameter("hang", _hang); var paint: Variant = car.visual.body.get_instance_shader_parameter("paint"); var stuff := _rest
	var bit := Rumble.now.toss(q[0], Transform3D(at.basis.orthonormalized() * mirror, at * mid), out * hard + Vector3.UP * randf_range(2.6, 4.4) * hard + car.velocity * 0.35, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 6.0 * hard, 14.0, 35.0, Vector3.ZERO, func(g: MeshInstance3D) -> void: g.set_instance_shader_parameter("paint", paint); if car.harm > 0.99: g.material_override = stuff)
	bit.add_collision_exception_with(car); Sfx.play("car_part", at * mid, -5.0, randf_range(0.9, 1.1))


# ---- at the wheel --------------------------------------------------------------------------------------------------------
## What the engine still makes of what somebody wants: a tenth less, and nothing for a moment when it coughs. In the end nothing at all.
func drives(want: Vector2, dt: float) -> Vector2:
	if stage != HURT: return Vector2(want.x, 0.0)
	if car.harm < SMOKE: return want
	_choke -= dt; _cough -= dt * (1.0 if absf(want.y) > 0.2 else 0.25)
	if _cough <= 0.0:
		_cough = randf_range(2.6, 5.0) * lerpf(1.3, 0.6, (car.harm - SMOKE) / (1.0 - SMOKE)); _choke = 0.28; Sfx.play("car_cough", car.global_position, -3.0, randf_range(0.9, 1.1)); car._jolt(0.10)
		if _dark: _dark.speed_scale = 2.4
	return Vector2(want.x, 0.0 if _choke > 0.0 else clampf(want.y, -0.9, 0.9))


## The kettle boils. From now on it cannot be stopped.
func doom(by: Human) -> void:
	if stage != HURT: return
	stage = DOOMED; _since = Engine.get_physics_frames(); _thin = 0.0; _by = by; Sfx.play("car_kettle", car.global_position, -1.0); _flames(); MuseBurst.soon(car.get_parent()); set_process(true); set_physics_process(true); for h in car._users(): car.said.emit(h, ["It whistles. That is not a good sign. Out!", "Tea is ready. Better get out!", "That is not the radio. Out!"].pick_random())
	if car.ai: car.ai = false; get_tree().create_timer(0.8, false).timeout.connect(_driver_out)


## Whoever drives a car of the traffic gets out in time, too: somebody from behind the houses, whom nobody sees just now, has been sitting in it. A hop, a run to the pavement, and a shake of the head.
var ran: MuseCitizen
func _driver_out() -> void:
	var city := car.traffic.get_parent() as MuseCityAdapter if car and car.traffic else null; if stage != DOOMED or city == null or not is_instance_valid(city.people) or not city.people.on: return
	var side := 0; for s: int in [-1, 1]: if city.people.room(car.global_transform * Vector3(s * 2.0, 0, 0.1)): side = s; break
	var far := 14.0; for q: MuseCitizen in city.people.people:
		if side == 0 or q.lost: ran = q if side else null; break
		if not q.calm() or q.place.has("keep") or q.with != null: continue
		var d := city.people.gap(q.global_position); if d > far and not city.people.seen(q.global_position): far = d; ran = q
	if ran == null: return
	car._who(0.0); if not gone & (8 if side < 0 else 16): _swing[side] = [0.2, 7.0]; _open(side)
	ran.vanish(); ran.bail_out(car.global_transform * Vector3(side * 0.42, 0, 0.1), car.global_basis.x * side, ["Out! It makes the tea noise!", "I only wanted to buy a lemon!", "It was like that when I borrowed it!", "Not the good car!"].pick_random())


func _physics_process(dt: float) -> void:
	if stage == DOOMED and t >= KETTLE and MuseBurst.going() < MuseBurst.MOST: _burst()
	if stage == WRECK and _burnt == 0.0 and t > 0.13:		# black, and no flames on it any more, as soon as the cloud is all round it, and not before
		_burnt = 1.0; _tell()
		for n: Node3D in [_fire, _glow]: if n: n.queue_free()
		_fire = null; _glow = null
	if _swing.size(): _flap(dt)
	if stage == HURT and _hang == _hang_to and (_swing.is_empty() or car._at_rest and car.velocity.length() < 0.01 and _still > 1.0) or stage == WRECK and _burnt > 0.0 and _swing.is_empty(): set_physics_process(false)		# nothing moves any more
	if _hang != _hang_to: _hang = Vector4(move_toward(_hang.x, _hang_to.x, dt * 0.9), _hang_to.y, move_toward(_hang.z, _hang_to.z, dt * 0.9), _hang_to.w); _skin.set_shader_parameter("hang", _hang)


## A door that no longer shuts: it flies open in the bends and claps to again.
func _flap(dt: float) -> void:
	var push := car.global_basis.inverse() * (car.velocity - _was) / maxf(dt, 0.001); _was = car.velocity; _still += dt
	for side: int in _swing:
		var q: Array = _swing[side]; q[1] += (-(q[0] - 0.42) * 26.0 - q[1] * 2.6 + clampf(push.z * 0.45 + push.x * side * 0.3, -14.0, 14.0)) * dt; q[0] += q[1] * dt
		if q[0] < 0.05: q[0] = 0.05; q[1] = absf(q[1]) * 0.4
		elif q[0] > 1.15: q[0] = 1.15; q[1] *= -0.4
		car.visual.swing(side, side * float(q[0])); if absf(q[1]) > 0.02 or car.velocity.length() > 0.05: _still = 0.0
var _was := Vector3.ZERO
var _still := 0.0


# ---- the burst -------------------------------------------------------------------------------------------------------------
func _burst() -> void:
	stage = WRECK; _since = Engine.get_physics_frames(); _thin = 0.0; set_physics_process(true); var v := car.velocity; var engine := car.global_transform * Vector3(0, 0.55, -0.55); var users := car._users(); MuseBurst.go(car.get_parent(), engine, 1.0, _by, v)
	_throw(users, v); car.harm = 1.0; car.ai = false; car._who(0.0); car._light(false); _lamps = Vector2.ZERO; _tell()
	for e: int in [1, 2]: if not gone & e: off(e, 0, 1.7)
	var side: int = [-1, 1].pick_random(); if not gone & (8 if side < 0 else 16) or _swing.has(side): off(4, side, 2.0)
	for i in 4:
		if car.visual.bent.has(i): continue
		car.visual.bent[i] = Basis(Vector3.BACK, signf(car.visual.wheels[i].position.x) * randf_range(-0.12, 0.22)) * Basis(Vector3.UP, randf_range(-0.2, 0.2))
		if i % 2 == 0: _cap(i, Vector3.ZERO)
	_add(Vector3(randf_range(-0.2, 0.2), 0.62, float(MuseCars.BODY[MuseCars.like(car.make)][0][0])), Vector3(0, 0, 1), 0.16, 0.8, 0.5); shove = Vector3(v.x, 0, v.z) * 0.4; car.velocity.y = 6.4; twirl = randf_range(1.5, 2.6) * (1.0 if randf() < 0.5 else -1.0); car.nose = 0.0; car.bank = 0.0; car.squash = 0.0; _squash = 0.12; _flat = Vector2(randf_range(0.012, 0.03) * [-1.0, 1.0].pick_random(), randf_range(0.03, 0.05) * [-1.0, 1.0].pick_random()); car.speed = 0.0; _up()
	MuseBurst.around(car.traffic.get_parent() as MuseCityAdapter if car.traffic else null, engine, car, users, _by)


## Whoever sits in it is thrown clear: up and away, that way where there is most room, and each of them a little differently.
func _throw(users: Array[Human], v: Vector3) -> void:
	if users.is_empty(): return
	var from := car.global_position + Vector3.UP * 3.2; var way := Vector3(v.x, 0, v.z).normalized() if Vector2(v.x, v.z).length() > 3.0 else car.global_basis.z; var best := way; var most := -1.0
	for a: float in [0.0, 0.5, -0.5, 1.1, -1.1, 1.8, -1.8, PI]:
		var d := way.rotated(Vector3.UP, a); var r := car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 16.0, 1, [car.get_rid()])); var room := (16.0 if r.is_empty() else from.distance_to(r.position)) - absf(a) * 2.4
		if room > most: most = room; best = d
	for h in users: var side := -1.0 if h == car.driver else 1.0; h.thrown(best.rotated(Vector3.UP, side * randf_range(0.10, 0.22)) * randf_range(6.6, 8.6) + Vector3(v.x, 0, v.z) * 0.25 + Vector3.UP * randf_range(13.0, 15.2), randf_range(1.3, 1.9))


# ---- the wreck -------------------------------------------------------------------------------------------------------------
func pushed(v: Vector3) -> void: shove = Vector3(v.x, 0, v.z); _up()
func _up() -> void: car._at_rest = false; car._idle = 0.0; car.set_physics_process(true)
## Somebody on foot leans against it.
func _feet(dt: float) -> bool:
	var any := false
	for h: Human in Human.all:
		if h.state != Human.WALK or h.wish.length() < 0.3: continue
		var l := car.global_transform.affine_inverse() * h.global_position; if absf(l.x) > 1.42 or absf(l.z) > 2.72 or l.y > 0.7 or l.y < -0.8: continue
		var to := car.global_position - h.global_position; to.y = 0.0; var way := h.wish.normalized()
		if way.dot(to.normalized()) > 0.25: shove = shove.move_toward(way * 1.15, dt * 5.0); any = true
	return any


## It lies there. If something pushes it, it slides, and it hops when it bursts.
func lie(dt: float) -> void:
	var feet := _feet(dt); if feet: car._idle = 0.0
	var bridge := Drawbridge.now; if bridge and bridge.ride(car, dt): car.move_and_slide(); car.speed = Vector3(car.velocity.x, 0, car.velocity.z).dot(car._front()); bridge.settle(car, dt); car._idle += dt; return
	var fell := -car.velocity.y; car.velocity.y = maxf(car.velocity.y - 18.0 * dt, -24.0) if car._wet <= 0.0 else move_toward(car.velocity.y, -0.7, dt * 36.0)
	car.velocity.x = shove.x; car.velocity.z = shove.z; car.rotation.y += twirl * dt; var up := car.is_on_floor(); car._off = 0 if up else car._off + 1; car.move_and_slide()
	var before := shove
	for i in car.get_slide_collision_count():
		var hit := car.get_slide_collision(i); var n := hit.get_normal(); n.y = 0.0; if n.length() <= 0.7 or before.dot(n) >= 0.0: continue
		var o := hit.get_collider() as RigidBody3D
		if o and not o.freeze and o.mass < 400.0:		# a door, a bumper, a chair: that goes along, and costs it next to nothing. It used to stand still in front of its own hub cap
			var go := before * 1.15 - o.linear_velocity; go.y = minf(before.length() * 0.12, 1.2); o.apply_central_impulse(go * o.mass); shove *= 1.0 - o.mass / (o.mass + 900.0) * 0.5; continue
		n = n.normalized(); shove -= n * minf(shove.dot(n), 0.0) * 1.15
	if car.is_on_floor() and not up and fell > 1.5:
		Sfx.play("crash_mid", car.global_position, clampf(fell * 2.0 - 14.0, -14.0, 0.0), 0.85); _squash = clampf(fell * 0.03, 0.0, 0.2); car.velocity.y = fell * 0.24 if fell > 3.0 else 0.0; Fx.dust(car.get_parent(), car.global_position); car._jolt(0.2)
	if car.is_on_floor(): shove = shove.move_toward(Vector3.ZERO, dt * (5.5 if not feet else 0.8)); twirl = move_toward(twirl, 0.0, dt * 6.0); _sag = _sag.lerp(_flat, 1.0 - exp(-dt * 12.0))
	_squash = move_toward(_squash, 0.0, dt * 0.55); car.visual.transform = Transform3D(Basis(Vector3.RIGHT, _sag.x) * Basis(Vector3.BACK, _sag.y) * Basis.from_scale(Vector3(1.0 + _squash * 0.3, 1.0 - _squash, 1.0 + _squash * 0.12)), Vector3(0, -absf(_sag.x) * 0.5 - absf(_sag.y) * 0.35, 0))
	car._idle += dt; car._at_rest = car.is_on_floor() and shove.length() < 0.02 and absf(twirl) < 0.02 and car.velocity.y < 0.1 and _squash == 0.0 and _sag.distance_to(_flat) < 0.001
	if car._at_rest: car.velocity = Vector3.ZERO; var q := bridge.inv * car.global_position if bridge else Vector3.INF; car.set_physics_process(absf(q.x) < Drawbridge.DECK + 2.0 and absf(q.z) < Drawbridge.LEAF + 4.0)		# from now on it costs nothing, except on the bridge, which may want to go up
var _flat := Vector2.ZERO				# two of its tyres are: it stands crooked
var _sag := Vector2.ZERO
var _squash := 0.0


# ---- steam, smoke and flames ------------------------------------------------------------------------------------------------
## Only while it burns.
func _process(dt: float) -> void:
	if _fire: _fire.set_instance_shader_parameter("fire", smoothstep(0.0, 1.3, t))
	if _glow: _glow.light_energy = 1.7 * smoothstep(0.0, 1.3, t) * (0.90 + 0.10 * sin(t * 7.0))
	if stage != DOOMED: set_process(false)


## Ten times a second, for whatever is wrong with it: how much it smokes, whether somebody pushes the wreck, and whether nobody looks.
func _clock() -> void:
	if car == null or not is_inside_tree(): return
	const dt := 0.1; get_tree().create_timer(dt, false).timeout.connect(_clock)
	if stage == WRECK and not car.is_physics_processing(): car._idle += dt; if _feet(dt): _up()
	if stage == HURT and not car.is_physics_processing(): car._idle += dt
	if car.driver == null and car.passenger == null and not car.ai and car._idle > MuseRoadCar.HELD_UP: car._tidy_up(true); if car == null or car.wounds != self: return
	var on := car.is_visible_in_tree(); var steam := on and stage == HURT and car.harm >= STEAM and car.harm < SMOKE + 0.08 or stage == DOOMED; var dark := on and (car.harm >= SMOKE and stage != WRECK or stage == WRECK and t < 46.0)
	if steam and _steam == null: _steam = _put(cloud("steam")); Sfx.play("car_steam", car.global_position, -5.0)
	if dark and _dark == null: _dark = _put(cloud("smoke"))
	if _steam: _steam.emitting = steam; _steam.speed_scale = 1.0 if stage == HURT else 1.9
	if _steam and not steam and t - _thin > 3.0: _steam.queue_free(); _steam = null
	if _dark and not dark and t - _thin > 6.0: _dark.queue_free(); _dark = null
	if steam or dark: _thin = t
	if _dark: _dark.emitting = dark; _dark.speed_scale = move_toward(_dark.speed_scale, 1.0, dt * 2.0); _dark.amount_ratio = clampf(inverse_lerp(SMOKE - 0.25, 1.0, car.harm), 0.3, 1.0) if stage != WRECK else clampf(1.0 - t / 46.0, 0.08, 0.8)


## Something that steams ("steam") or smokes ("smoke"). Whoever wants it puts it where it comes from.
static func cloud(kind: String) -> GPUParticles3D:
	if not _smoke_stuff.has(kind):
		var m := ParticleProcessMaterial.new(); var steamy := kind == "steam"; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(0.42, 0.02, 0.25); m.direction = Vector3.UP; m.spread = 14.0; m.initial_velocity_min = 1.3 if steamy else 0.9; m.initial_velocity_max = 2.3 if steamy else 1.5; m.gravity = Vector3(0.25, 0.55 if steamy else 0.7, 0.1); m.damping_min = 0.35; m.damping_max = 0.7; m.angle_max = 360.0; m.anim_offset_max = 1.0; m.scale_min = 0.8; m.scale_max = 1.3; m.inherit_velocity_ratio = 0.12
		var grow := Curve.new(); grow.max_value = 4.0; grow.add_point(Vector2(0, 0.55)); grow.add_point(Vector2(0.4, 1.7)); grow.add_point(Vector2(1, 2.6 if steamy else 3.6)); var gt := CurveTexture.new(); gt.curve = grow; m.scale_curve = gt; m.turbulence_enabled = true; m.turbulence_noise_strength = 0.7; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = 0.03; m.turbulence_influence_max = 0.08
		var s := ShaderMaterial.new(); s.shader = preload("res://shaders/smoke.gdshader"); s.set_shader_parameter("young", Color(0.95, 0.96, 0.98) if steamy else Color(0.055, 0.05, 0.05)); s.set_shader_parameter("old", Color(0.92, 0.94, 0.97) if steamy else Color(0.20, 0.19, 0.185)); s.set_shader_parameter("thick", 0.44 if steamy else 0.66); s.set_shader_parameter("glow", 0.0 if steamy else 0.06); _smoke_stuff[kind] = [m, s]
	var p := GPUParticles3D.new(); p.name = kind.capitalize(); p.process_material = _smoke_stuff[kind][0]; var g := SphereMesh.new(); g.radius = 0.21; g.height = 0.42; g.radial_segments = 40; g.rings = 20; g.material = _smoke_stuff[kind][1]; p.draw_pass_1 = g; p.amount = 26 if kind == "steam" else 34; p.lifetime = 1.7 if kind == "steam" else 3.0; p.randomness = 0.4; p.local_coords = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH; p.visibility_aabb = AABB(Vector3(-8, -2, -12), Vector3(16, 14, 24)); return p
func _put(p: GPUParticles3D) -> GPUParticles3D: p.position = _bonnet() + Vector3(0, 0.05, 0); add_child(p); return p
var _thin := 0.0
## The middle of the bonnet, above the engine.
func _bonnet() -> Vector3: var z: float = lerpf(MuseCars.BODY[MuseCars.like(car.make)][1][0], MuseCars.CAB[MuseCars.like(car.make)][0], 0.55); return Vector3(0, MuseCars._at(car.make, z)[0], z)


static func tongue() -> ArrayMesh:
	if _tongue: return _tongue
	const N := 18; const M := 22; var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_smooth_group(0); var at := func(i: int, j: int) -> Array: var u := float(j) / N; var r := 0.155 * pow(sin(PI * pow(clampf(u, 0.0, 1.0), 0.52)), 0.85) * (1.0 - u * 0.25) + 0.002; var a := TAU * i / M; var slope := (0.155 * pow(sin(PI * pow(clampf(u + 0.02, 0.0, 1.0), 0.52)), 0.85) - 0.155 * pow(sin(PI * pow(clampf(u - 0.02, 0.0, 1.0), 0.52)), 0.85)) / 0.04; return [Vector3(cos(a) * r, u * 0.78, sin(a) * r), Vector3(cos(a), -slope / 0.78, sin(a)).normalized(), Vector2(float(i) / M, u)]
	for j in N: for i in M: for k: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]: var q: Array = at.call(k.x, k.y); s.set_normal(q[1]); s.set_uv(q[2]); s.add_vertex(q[0])
	s.index(); _tongue = s.commit(); return _tongue


## Eleven flames, as in a good cartoon, round a place on a bonnet.
static func fire(mid: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = tongue(); mm.instance_count = 11; var wide := 0.62
	for i in 11: var x := lerpf(-wide, wide, (i + 0.5) / 11.0) if i < 7 else randf_range(-0.4, 0.4); var z := randf_range(-0.42, 0.30) if i < 7 else randf_range(-0.2, 0.2); var size := randf_range(0.62, 1.05) if i < 7 else randf_range(1.15, 1.5); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size, size * randf_range(0.9, 1.25), size)), mid + Vector3(x * (1.0 if i < 7 else 0.8), -0.10, z))); mm.set_instance_custom_data(i, Color(randf(), randf(), 0, 0))
	var g := MultiMeshInstance3D.new(); g.name = "Flames"; g.multimesh = mm; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/car_flame.gdshader"); g.material_override = m; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3(-1.5, 0, -3), Vector3(3, 3.5, 4)); return g
func _flames() -> void:
	var mid := _bonnet(); _fire = fire(mid); add_child(_fire); _fire.set_instance_shader_parameter("fire", 0.0)
	_glow = OmniLight3D.new(); _glow.light_color = Color(1.0, 0.55, 0.20); _glow.omni_range = 7.0; _glow.light_energy = 0.0; _glow.position = mid + Vector3(0, 0.7, 0); _glow.shadow_enabled = false; add_child(_glow)


## As good as new.
func heal() -> void:
	var l := car.visual; l.skin(null, MuseCars.made(car.make, car.trade).body); l.body.material_override = null; l.transform = Transform3D(); for w: MeshInstance3D in l.wheels: w.material_override = null; w.mesh = MuseCars.made(car.make, car.trade).wheel
	for side: int in l.doors: (l.doors[side].get_child(0) as GeometryInstance3D).material_override = null; l.swing(side, 0.0)
	if car._beam: car._beam.light_energy = 5.0; car._beam.position.x = 0.0
	l.bent.clear(); l.roll(0.0); car.wounds = null; car.set_physics_process(true); queue_free()
