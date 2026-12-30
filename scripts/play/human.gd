class_name Human extends CharacterBody3D
## The Human: how it runs, jumps, flaps, flops, floats and is pulled about by its own tongue.

signal landed(speed: float)
enum { WALK, RIDE, SWIM, FLOP, DRIVE, HELM, MOUNT, SLIDE, BEHIND, NAP, PREY, HELICOPTER, CITY_CAR, CITY_LIFT, HOP, SIT, OUT }
const SPEED_WALK := 4.4
const SPEED_RUN := 8.4
const JUMP := 8.9				# about 2.2 m
const JUMP_FLAP := 6.6			# one more, in the air, by flapping the arms
const EARLY := 0.15				# a jump pressed this long before landing still counts
const LATE := 0.13				# and this long after running off an edge
const WEIGHT := 62.0

static var all: Array[Human] = []		# everybody who is being played, the first player first
var player := 0					# 1 is the guest
var world: World
var camera: CameraRig
var rig: HumanRig
var tongue: Tongue
var ride: Zipline
var scooter: Scooter
var mount: Beast				# the animal it is sitting on
var slide: Slide				# the pipe it is in
var pillion: Pillion			# the place behind the other one
var giant_locked := false
var helicopter: MuseHelicopter
var city_car: MuseRoadCar
var city_lift: MuseElevator
var ship: Ship					# whose wheel it holds
var aboard: Deck				# whose deck it is on, or was before it jumped
var state := WALK
var heading := 0.0				# radians; 0 faces +z
var wish := Vector3.ZERO		# where the player is steering, 0..1 long
var running := false
var asleep := false				# no control: title, menus, cut scenes
var pull := Vector3.ZERO		# newtons from the tongue, this tick
var last_safe := Vector3.ZERO
var flapped := false
var flop_left := 0.0
var air := 0.0
var puppet: Dictionary = {}		# tests and scripted moments steer through this instead of the gamepad
var _early := 0.0
var _late := 0.0
var _fall := 0.0
var _bounce := 0.0
var _hopped := false
var tumble := Basis()			# which way up it is while something very large has hold of it
var under := Vector3.DOWN * 1000.0		# the floor below while it is being thrown about, and which way that faces
var slope := Vector3.UP
var _deck := Vector3.ZERO		# how fast the deck was going a moment ago
var _shape: CapsuleShape3D
var _paddle := 0.0				# until the next splash, wading
var _going := 0.0				# how long it has been going at full tilt: whoever has no key for it runs by itself
var hung := 0.0					# how long it has been caught between two walls, too steep to stand on and too close to fall
var _peg := Vector3.INF			# where it was a moment ago, and how long it has not got a hand's breadth away from there
var _pegged := 0.0
var way_out := WayOut.new(self)
var flight: ThrownClear			# while they fly out of something, lie there and get up again
var _shut := {}					# what was held down when they were thrown: that does nothing until it has been let go once
var _leap := {}					# the one great hop it is in: from, to, how high, how far along, and what it did before


func _ready() -> void:
	add_to_group("human"); all.append(self); all.sort_custom(func(a: Human, b: Human) -> bool: return a.player < b.player); collision_layer = 2 | 8; collision_mask = 1 | 4 | 16; platform_on_leave = PLATFORM_ON_LEAVE_DO_NOTHING; floor_max_angle = deg_to_rad(52); floor_snap_length = 0.32; floor_constant_speed = true; safe_margin = 0.015; max_slides = 5
	_shape = CapsuleShape3D.new(); _shape.radius = 0.27; _shape.height = 1.62; var c := CollisionShape3D.new(); c.shape = _shape; c.position.y = 0.82; add_child(c)
	rig = HumanRig.new(); rig.name = "Rig"; rig.human = self; add_child(rig); tongue = Tongue.new(); tongue.name = "Tongue"; tongue.human = self; add_child(tongue)


func _exit_tree() -> void: all.erase(self); if is_instance_valid(flight): flight.stop()


## Whoever is nearest to a spot. Animals and people mind whoever that is.
static func near(p: Vector3) -> Human:
	var best: Human = null; var far := INF
	for h in all: var d := h.global_position.distance_squared_to(p); if d < far: far = d; best = h
	return best


## Being licked by the other one: a good strong tug.
func lick_point(_f: Vector3) -> Vector3: return global_position + Vector3.UP * 1.05
func lick_weight() -> float: return 0.05
func licked(by: Human) -> bool:
	if state not in [WALK, FLOP, SWIM]: return false
	var d := by.global_position - global_position; var far := d.length(); d.y = 0.0; tongue.let_go(); flung(d.normalized() * clampf(far * 0.80, 2.5, 8.0) + Vector3.UP * 5.2); state = FLOP; flop_left = 0.8; rig.flap(); if camera: camera.shake(0.35)
	Fx.hearts(get_parent(), global_position + Vector3.UP * 1.9); Save.state.stats["pulled"] = int(Save.state.stats.get("pulled", 0)) + 1; return false


func gravity() -> float: return 18.0
func playing() -> bool: return not asleep or not puppet.is_empty()
func mouth() -> Vector3:
	if (state == MOUNT and mount) or (state == BEHIND and pillion): return global_position + Basis(Vector3.UP, heading) * (perch().seat() + Vector3(0, 0.70, 0.24))
	return global_position + Basis(Vector3.UP, heading) * (Vector3(0, 1.44, 0.24) if state != DRIVE else Vector3(0, 1.62, 0.02))
func perch() -> Node3D: return chair if state == SIT and is_instance_valid(chair) else slide if state == SLIDE else pillion if state == BEHIND else scooter if scooter else mount		# what it is sitting on
func facing() -> Vector3: return Vector3(sin(heading), 0, cos(heading))


## The name of an action for this player's own keys or gamepad.
func act(a: String) -> String: return a if player == 0 else "2_" + a
func outfit() -> Dictionary: return Save.state.outfit if player == 0 else Save.state.outfit2


func pressed(a: String) -> bool: return _heeds(a) and (puppet.get(a, 0) == 2 if not puppet.is_empty() else (not asleep and Input.is_action_just_pressed(act(a))))
func held(a: String) -> bool: return _down(a) and _heeds(a)
func _down(a: String) -> bool: return puppet.get(a, 0) >= 1 if not puppet.is_empty() else (not asleep and Input.is_action_pressed(act(a)))


## While somebody is out of it no button counts, and one that is still held down from before not until it has been let go.
func _heeds(a: String) -> bool:
	if state == OUT: return false
	if _shut.is_empty() or not _shut.has(a): return true
	if _down(a): return false
	_shut.erase(a); return true


func steer() -> Vector3:
	if state == OUT: return Vector3.ZERO
	if not puppet.is_empty(): return puppet.get("move", Vector3.ZERO)
	if asleep: return Vector3.ZERO
	var v := Input.get_vector(act("left"), act("right"), act("forward"), act("back"), 0.18); var yaw := camera.yaw if camera else 0.0
	return Basis(Vector3.UP, yaw) * Vector3(v.x, 0, v.y)


func _physics_process(dt: float) -> void:
	if giant_locked: pull = Vector3.ZERO; return
	if (state == CITY_CAR and is_instance_valid(city_car)) or (state == CITY_LIFT and is_instance_valid(city_lift)) or (state == HELICOPTER and is_instance_valid(helicopter)):
		pull=Vector3.ZERO; return
	set_collision_mask_value(5, state == WALK); platform_floor_layers = 5 if state == WALK else 1		# a scooter is not carried off by whatever it is running over
	wish = steer(); _going = _going + dt if wish.length() > 0.9 and puppet.is_empty() else 0.0; running = held("run") or wish.length() > 1.5 or (_going > 0.7 and Controls.two and Controls.hands[player].keys == "right"); wish = wish.limit_length(1.0)
	if pressed("jump"): _early = EARLY
	_early = maxf(_early - dt, 0.0); _late = maxf(_late - dt, 0.0)
	tongue.tick(dt)
	match state:
		RIDE: if ride: ride.carry(self, dt)
		SWIM: _swim(dt)
		DRIVE: if scooter: scooter.carry(self, dt)
		HELM: if ship: ship.carry(self, dt)
		MOUNT: if mount: mount.carry(self, dt)
		SLIDE: if slide: slide.carry(self, dt)
		BEHIND: _along()
		NAP: _doze()
		SIT: _rest()
		HOP: _over(dt)
		PREY: under = global_position + Vector3.DOWN * 1000.0		# whatever has it moves it: see Hunt
		OUT: _out_of_it()
		_: _walk(dt)
	pull = Vector3.ZERO
	if state != WALK: hung = 0.0
	way_out.tick(dt)
	for k in puppet: if puppet[k] is int and puppet[k] == 2: puppet[k] = 1
	if state != PREY and state != OUT and (global_position.y < world.terrain.sea - 12.0 or not global_position.is_finite() or (world.drains and world.drains.astray(global_position)) or (world.deep and world.deep.astray(global_position)) or (world.unplace and world.unplace.astray(global_position))): rescue()


## Up behind the other one, who is riding something.
func hop_on(o: Human) -> void:
	if o == null or o.perch() == null or o.state not in [DRIVE, MOUNT] or state != WALK: return
	tongue.let_go(); aboard = null; if pillion == null: pillion = Pillion.new(); add_child(pillion)
	pillion.host = o; state = BEHIND; collision_layer = 0; collision_mask = 0; velocity = Vector3.ZERO; rig.land(3.0)


func _along() -> void:
	var o := pillion.host if pillion else null; if o == null or o.perch() == null or o.state not in [DRIVE, MOUNT] or pressed("jump"): hop_off(); return
	global_position = o.global_position; heading = o.heading; velocity = o.velocity


func hop_off() -> void:
	if state != BEHIND: return
	var side := Basis(Vector3.UP, heading) * Vector3(-0.85, 0, -0.5); var up := pillion.seat().y if pillion.host and pillion.host.perch() else 0.6; state = WALK; collision_layer = 2 | 8; collision_mask = 1 | 4 | 16; global_position += side + Vector3.UP * maxf(up - 0.4, 0.15); flung(velocity * 0.6 + side * 1.4 + Vector3.UP * 3.0); reset_physics_interpolation()


## On the sofa.
var bed: Sofa
func lie_down(on: Sofa) -> void: tongue.let_go(); aboard = null; bed = on; state = NAP; collision_layer = 0; collision_mask = 0; velocity = Vector3.ZERO; _doze()


func _doze() -> void:
	if not is_instance_valid(bed) or bed._held or pressed("jump") or (wish.length() > 0.7 and _going > 0.35): get_up(); return
	var b := bed.bed(); global_position = b.origin; velocity = Vector3.ZERO


func get_up() -> void:
	if state != NAP: return
	state = WALK; collision_layer = 2 | 8; collision_mask = 1 | 4 | 16; if is_instance_valid(bed): global_position = bed.beside(); heading = atan2(bed.global_basis.z.x, bed.global_basis.z.z)
	bed = null; velocity = Vector3.UP * 2.0; reset_physics_interpolation()


# ---- sitting down --------------------------------------------------------------------------------------------------------
var chair: Seat
var _stood := Vector3.INF			# where they stood before they sat down
func sit_down(on: Seat) -> void: _stood = global_position; tongue.let_go(); aboard = null; chair = on; state = SIT; collision_layer = 0; collision_mask = 0; heading = on.global_rotation.y; velocity = Vector3.ZERO; _rest(); reset_physics_interpolation()
func _rest() -> void:
	if not is_instance_valid(chair) or pressed("jump") or (wish.length() > 0.7 and _going > 0.35): stand_up(); return
	global_position = chair.global_position; velocity = Vector3.ZERO; pull = Vector3.ZERO
func stand_up() -> void:
	if state != SIT: return
	state = WALK; collision_layer = 2 | 8; collision_mask = 1 | 4 | 16; if is_instance_valid(chair): global_position = _beside(chair) + Vector3.UP * 0.06; chair.leave()
	chair = null; velocity = Vector3.UP * 1.6; reset_physics_interpolation()
## Where one gets up to: before the seat, if a body has room there. At a café table there is the table: then it is the place one came from, or one to the side.
func _beside(s: Seat) -> Vector3:
	var at := s.global_position; var r := s.global_basis.x * 0.8
	for q: Vector3 in [s.before, _stood, at + r, at - r]:
		var p := way_out.stand(q) if q.distance_to(at) < 3.0 else Vector3.INF; if p.is_finite(): return p
	return _stood if _stood.distance_to(at) < 3.0 else s.before


func _walk(dt: float) -> void:
	var on := is_on_floor(); var flat := Vector3(velocity.x, 0, velocity.z); var top := SPEED_RUN if running else SPEED_WALK; var flop := state == FLOP
	if flop:
		flop_left -= dt
		if flop_left <= 0.0 and (on or air > 2.5) or (_early > 0.0 and flop_left < 0.55): state = WALK; if on: velocity.y = 4.2
	var deck := Vector3.ZERO; platform_on_leave = PLATFORM_ON_LEAVE_ADD_VELOCITY if aboard and on else PLATFORM_ON_LEAVE_DO_NOTHING
	if aboard: deck = aboard.going(global_position); deck.y = 0.0; heading += aboard.spin * dt; if not on: flat -= _deck		# in the air over a moving deck, speed is measured from the deck
	var want := wish * top * (0.12 if flop else 1.0); var grip := 46.0 if on else 13.0
	if on and wish.length() < 0.05: grip = 40.0
	if flop: grip = 5.0 if on else 1.5
	if tongue.swinging() and not on: grip = 7.0; want = wish * maxf(top, flat.length())
	if not on and flat.length() > top and wish.length() < 0.1: grip = 1.6
	flat = flat.move_toward(want, grip * dt); velocity.x = flat.x; velocity.z = flat.z; if aboard and not on: velocity += deck
	_deck = deck
	if on:
		_late = LATE; air = 0.0; flapped = false
		if _bounce <= 0.0: velocity.y = minf(velocity.y, 0.0)
	else: air += dt; var g := gravity() * (1.0 if velocity.y > 0.0 else 1.32); velocity.y = maxf(velocity.y - g * dt, -34.0); if velocity.y > 3.2 and not held("jump") and _bounce <= 0.0 and not tongue.swinging(): velocity.y -= g * 1.1 * dt
	_bounce = maxf(_bounce - dt, 0.0)
	if _early > 0.0 and not flop:
		if _late > 0.0: velocity.y = JUMP; _early = 0.0; _late = 0.0; hung = 0.0; Save.state.stats.jumps += 1; rig.kick(-0.5); floor_snap_length = 0.0
		elif not flapped and air > 0.12 and state == WALK: velocity.y = maxf(velocity.y, 0.0) * 0.35 + JUMP_FLAP; flapped = true; _early = 0.0; rig.flap()
	elif on: floor_snap_length = 0.32
	if pressed("flop") and not flop: state = FLOP; flop_left = 1.1; Save.state.stats.flops += 1; velocity += facing() * (3.4 if on else 2.0) + Vector3.UP * (3.6 if on else 0.8)
	if pull != Vector3.ZERO:
		var p := pull / WEIGHT
		if on and pull.length() < 1100.0: p *= 0.10
		velocity += p * dt
	if wish.length() > 0.08 and not flop: heading = lerp_angle(heading, atan2(wish.x, wish.z), 1.0 - exp(-dt * (13.0 if on else 6.0)))
	elif tongue.busy() and on: var t := tongue.target_point() - global_position; if Vector2(t.x, t.z).length() > 0.4: heading = lerp_angle(heading, atan2(t.x, t.z), 1.0 - exp(-dt * 10.0))
	var before := velocity; _fall = minf(_fall, velocity.y) if not on else 0.0
	if on and velocity.y <= 0.0 and flat.length() > 0.5: _step_up(flat * dt)
	move_and_slide(); _touch(before, dt); _which_deck(on); if state == FLOP or rig.loose > 0.0: _feel_ground()
	if global_position.distance_to(_peg) > 0.1: _peg = global_position; _pegged = 0.0
	else: _pegged += dt
	var caught := not is_on_floor() and get_slide_collision_count() > 0 and velocity.y < 0.5 and (get_real_velocity().length() < 0.6 or _pegged > 0.25) and not tongue.swinging()		# pressed into a notch it may shake fast and still get nowhere
	hung = minf(hung + dt, 0.5) if caught else 0.0 if is_on_floor() else maxf(hung - dt * 3.0, 0.0)		# a body between three walls trembles a little, that does not count as getting away
	if caught and hung > 0.15: _late = LATE; air = 0.0; flapped = false; velocity.y = maxf(velocity.y, -1.0)		# from there one can push off as well as from a floor
	if is_on_floor() and not on:
		landed.emit(-_fall); rig.land(-_fall)
		if state == FLOP and rig.tossed():		# once more, not so high, and then it stays down for a moment
			if _fall < -5.0 and not _hopped: _hopped = true; velocity.y = minf(-_fall * 0.36, 3.4); floor_snap_length = 0.0; _bounce = 0.2; rig.bump(); flop_left = maxf(flop_left, 0.9)
			else: flop_left = maxf(flop_left, 0.6)
	if is_on_floor() and state == WALK and Engine.get_physics_frames() % 60 == 0 and global_position.y > world.terrain.sea + 0.2 and aboard == null: last_safe = global_position
	var top_ := world.surface(global_position); var wet := top_ - world.bed(global_position)
	if wet > 1.15 and global_position.y < top_ - 0.95:
		state = SWIM
		if velocity.y < -5.0: Fx.splash(get_parent(), Vector3(global_position.x, top_, global_position.z)); Fx.splash(get_parent(), Vector3(global_position.x, top_ + 0.3, global_position.z))
	elif on and flat.length() > 1.5 and global_position.y < top_ - 0.04:		# wading
		_paddle -= dt
		if _paddle <= 0.0: _paddle = 1.1 / flat.length(); var goo := DumpGoo.drops(global_position); Fx.burst(get_parent(), Vector3(global_position.x, top_ + 0.03, global_position.z) + flat.normalized() * 0.25, 7, 0.45, Vector2(0.05, 0.05), 1.9, 45.0, goo if goo.size() else Unplace.DROPS if Unplace.holds(global_position) else [Color(0.80, 0.94, 0.95), Color(1, 1, 1)], -9.0, true)


## Hit by a snowball: a small hat of snow, and a step back.
func snowed() -> void: Snowball.cap(rig.sk, "head", Vector3(0, 0.36, 0.0), 0.19, 9.0); rig.land(5.0); if camera: camera.shake(0.18)
static var snow: MissionSnow
func main_snow() -> MissionSnow: return snow if is_instance_valid(snow) else null


func _feel_ground() -> void:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.6, global_position + Vector3.DOWN * 4.0, 1, [get_rid()]))
	if hit.is_empty() or hit.normal.y < 0.5: under = global_position + Vector3.DOWN * (0.0 if is_on_floor() else 1000.0); slope = Vector3.UP
	else: under = hit.position; slope = hit.normal


## Notices when the floor is a ship. In the air it stays aboard as long as it is above the decks; coming down, it stops moving with them twice over.
func _which_deck(was_on: bool) -> void:
	if not is_on_floor():
		if aboard and not aboard.holds(global_position): aboard = null
	else:
		var s: Deck = null; for i in get_slide_collision_count(): var c := get_slide_collision(i); if c.get_collider() is Deck and c.get_normal().y > 0.5: s = c.get_collider()
		if s == null and aboard and aboard.holds(global_position): s = aboard
		if s and not was_on: var v := s.going(global_position); velocity -= Vector3(v.x, 0, v.z)
		aboard = s


## Kerbs, doorsteps and stairs up to knee height are walked up, not bumped into.
func _step_up(move: Vector3, reach := 0.10) -> bool:
	const HIGH := 0.40
	var hit := KinematicCollision3D.new(); var probe := move.normalized() * maxf(move.length(), 0.06)
	if not test_move(global_transform, probe, hit) or hit.get_collider() is RigidBody3D: return false
	if hit.get_normal().y > 0.60 and hit.get_normal().dot(get_floor_normal()) > 0.985: return false		# only the slope it is already on
	var up := global_transform; var lift := Vector3.UP * HIGH; if test_move(up, lift, hit): lift = Vector3.UP * maxf(hit.get_travel().y - 0.01, 0.0)
	if lift.y < 0.04: return false
	up.origin += lift; probe = move.normalized() * maxf(move.length(), reach); if test_move(up, probe): return false
	up.origin += probe; if not test_move(up, Vector3.DOWN * (lift.y + 0.05), hit) or hit.get_normal().y < 0.6: return false
	var rise := lift.y + hit.get_travel().y; if rise <= 0.015: return false
	global_position.y += rise + 0.004; rig.step(rise if state != DRIVE else rise * 0.3); return true


## Shoves what it walks into, and is thrown up by anything springy.
func _touch(before: Vector3, dt: float) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i); var o := c.get_collider(); var n := c.get_normal()
		if o is Beast and o.springy and n.y > 0.45 and before.y < -2.0:
			velocity.y = clampf(-before.y * 0.62 + 4.4, 9.0, 13.5); _bounce = 0.35; flapped = false; Save.state.stats.bounces += 1; rig.land(8.0); o.bounced(self)
		elif o is RigidBody3D and not o.freeze:
			if "met" in o: o.met = true
			var into := -n * maxf(before.dot(-n), 0.0); var share := clampf(WEIGHT / (WEIGHT + o.mass), 0.1, 0.9); (o as RigidBody3D).apply_impulse((into * share * 0.55 + wish * 0.4) * minf(o.mass, 60.0) * minf(dt * 30.0, 1.0), c.get_position() - o.global_position)
		elif o and o.has_meta("bounce") and n.y > 0.45 and before.y < -2.0:
			velocity.y = clampf(-before.y * 0.72 + 4.6, 9.5, 15.5); _bounce = 0.35; flapped = false; Save.state.stats.bounces += 1; rig.land(10.0)
			if o.get_meta("bounce") == 2.0: Fx.burst(get_parent(), global_position + Vector3.UP * 0.2, 46, 1.3, Vector2(0.09, 0.012), 4.6, 55.0, [Color(0.86, 0.72, 0.38), Color(0.72, 0.58, 0.28), Color(0.93, 0.82, 0.52)], -5.0)


func _swim(dt: float) -> void:
	var s := world.surface(global_position); var bed := world.bed(global_position); var float_at := s - 1.02 + sin(Time.get_ticks_msec() * 0.0021) * 0.05
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(wish * (3.6 if running else 2.6), 9.0 * dt); velocity.x = flat.x; velocity.z = flat.z; velocity.y += ((float_at - global_position.y) * 22.0 - velocity.y * 5.0) * dt
	aboard = null; var astray := Deep.out_of(global_position)
	if astray.length() > maxf(world.deep.leeway(self) if world.deep else 0.0, 0.1) and global_position.y < 100.0: velocity -= Vector3(astray.x, 0, astray.y).normalized() * 14.0 * dt		# far from any shore, the sea carries it back to the nearest one
	if pull != Vector3.ZERO: velocity += pull / WEIGHT * dt
	if wish.length() > 0.08: heading = lerp_angle(heading, atan2(wish.x, wish.z), 1.0 - exp(-dt * 5.0))
	if _early > 0.0: velocity.y = 6.4; _early = 0.0; state = WALK; move_and_slide(); return
	move_and_slide()
	if is_on_wall() and wish.length() > 0.1: _step_up(Vector3(wish.x, 0, wish.z) * 2.6 * dt)		# out of the water by the stairs
	if s - bed < 1.0 or is_on_floor() and s - global_position.y < 0.98: state = WALK


func flung(v: Vector3) -> void: velocity = v; rig.toss(v); _hopped = false; state = WALK; floor_snap_length = 0.0; _bounce = 0.25


# ---- thrown clear --------------------------------------------------------------------------------------------------------
## Out of it: from the moment they are thrown until they stand by themselves again. Whoever wants something of a player asks this first.
func out() -> bool: return state == OUT


## Hurled out of whatever they sit in, or off their feet, that way and that fast. They fly, tumble, lie there for so many seconds and get up, where they lie: nobody puts them anywhere. See ThrownClear.
## out_of: what does not hold them back on the way out. If it is not said, it is the car or the helicopter they are in.
func thrown(v: Vector3, secs := 1.6, out_of: CollisionObject3D = null) -> void:
	if giant_locked or state in [PREY, CITY_LIFT, SLIDE] or not v.is_finite(): return
	if state == OUT: if is_instance_valid(flight): flight.again(v, secs)
	if state == OUT: return
	if state == HOP: _set_down()
	var root := rig.seen_root(); var seen := rig.visible; tongue.stow()
	if is_instance_valid(city_car): out_of = city_car; city_car.detach(self)
	if is_instance_valid(helicopter): var craft := helicopter; out_of = craft.wreck if craft.phase == MuseHelicopter.Phase.CRASHED and is_instance_valid(craft.wreck) else craft; helicopter = null; craft.let_go(self)
	if state == BEHIND: hop_off()
	if state == NAP: get_up()
	if state == SIT: stand_up()
	if ride: ride.drop(self)
	if scooter: out_of = out_of if out_of else scooter; scooter.leave(v)
	if mount: out_of = out_of if out_of else mount; mount.throw_off(v)
	if ship: ship._leave_helm(false)
	aboard = null; state = OUT; collision_layer = 0; collision_mask = 0; hung = 0.0; air = 0.0; flapped = false; pull = Vector3.ZERO; wish = Vector3.ZERO; _early = 0.0; _bounce = 0.0; floor_snap_length = 0.0; velocity = Vector3.ZERO; move_and_slide()		# in the air: whoever asks is_on_floor() hears it
	rig.visible = true; rig.let_loose(seen); flight = ThrownClear.begin(self, v, secs, out_of); get_parent().add_child(flight); flight.set_off(v, root); flight._carry(0.0)
	if camera: camera.gently(); camera.shake(0.45)


## Their own body carries them (ThrownClear). Any button, while they lie there: they kick with their legs once, and that is all it does.
func _out_of_it() -> void:
	if not is_instance_valid(flight): stand_again(); return
	if puppet.values().any(func(k: Variant) -> bool: return k is int and k == 2) if not puppet.is_empty() else not asleep and ["jump", "use", "tongue", "flop"].any(func(a: String) -> bool: return Input.is_action_just_pressed(act(a))): flight.fidget()


## On their own feet, or swimming. Steering counts from now on; a button that is still held down does not until it has been let go.
func stand_again(swims := false, deck := Vector3.ZERO) -> void:
	state = SWIM if swims and world.surface(global_position) - world.bed(global_position) > 1.15 else WALK; collision_layer = 2 | 8; collision_mask = 1 | 4 | 16; floor_snap_length = 0.32; velocity = Vector3(deck.x, 0.0, deck.z); wish = Vector3.ZERO; _going = 0.0; _fall = 0.0; _peg = global_position; _pegged = 0.0; _hopped = false
	_shut.clear(); for a: String in Controls.TABLE: if _down(a): _shut[a] = true
	var f := flight; flight = null; rig.found_feet()
	if is_instance_valid(f): f.over.emit(self); f.stop()


## Whatever they were in the middle of, it is over at once: they are about to be put somewhere else.
func _come_to() -> void: if is_instance_valid(flight): flight.stop()
func _wide_awake() -> void: _come_to(); flight = null; if state == OUT: state = WALK; collision_layer = 2 | 8; collision_mask = 1 | 4 | 16; floor_snap_length = 0.32; rig.found_feet(); rig.woozy = 0.0


## One great hop, over whatever is in the way and as high as it has to be, at the world's own gravity: out of a hole that nobody can climb out of. Whoever sits on a scooter takes it along.
func leap(to: Vector3) -> bool:
	if state not in [WALK, FLOP, SWIM, DRIVE]: return false
	tongue.let_go(); aboard = null; _leap = {"from": global_position, "to": to, "high": way_out.height(global_position, to), "t": 0.0, "then": DRIVE if state == DRIVE else WALK, "layer": collision_layer, "mask": collision_mask}
	state = HOP; collision_layer = 0; collision_mask = 0; var d := to - global_position; if Vector2(d.x, d.z).length() > 0.3: heading = atan2(d.x, d.z)
	rig.flap(); Fx.dust(get_parent(), global_position + Vector3.UP * 0.1); return true


func _over(dt: float) -> void:
	var high: float = _leap.high; var t := minf(float(_leap.t) + dt / (2.0 * sqrt(2.0 * high / gravity())), 1.0); _leap.t = t; air += dt; hung = 0.0
	velocity = ((_leap.from as Vector3).lerp(_leap.to, t) + Vector3.UP * (4.0 * high * t * (1.0 - t) + 0.02) - global_position) / dt; move_and_slide()
	if t >= 1.0: _set_down(); velocity = Vector3.DOWN * 3.0; last_safe = global_position; rig.land(9.0); Fx.dust(get_parent(), global_position + Vector3.UP * 0.1); if camera: camera.shake(0.15)


## Solid again, and doing what it did before.
func _set_down() -> void: state = _leap.get("then", WALK); collision_layer = _leap.get("layer", 2 | 8); collision_mask = _leap.get("mask", 1 | 4 | 16); _leap = {}; floor_snap_length = 0.32; air = 0.0; flapped = false


func put(at: Vector3, turn := heading) -> void:
	if state == HOP: _set_down()
	if state == OUT or flight: _wide_awake()
	if giant_locked and world.giants: world.giants.cancel_player(self, "player_relocated")
	if is_instance_valid(city_car): city_car.detach(self)
	if is_instance_valid(city_lift): city_lift.detach(self)
	if is_instance_valid(helicopter): var craft := helicopter; helicopter = null; craft.release_actor(self)
	if world.deep: world.deep.put_elsewhere(self, at)
	if state == BEHIND: hop_off()
	if state == NAP: get_up()
	if state == SIT: stand_up()
	if ride: ride.drop(self)
	if scooter: scooter.leave()
	if mount: mount.throw_off()
	if slide: slide.stop()
	if ship: ship._leave_helm(false)
	aboard = null; global_position = at; velocity = Vector3.ZERO; heading = turn; state = WALK; tongue.let_go(); last_safe = at; reset_physics_interpolation(); if world.unplace: world.unplace.moved(self)
	if camera: camera.snap()


## Out of a seat and onto their feet right beside it. It is only a hop, and the view comes along softly.
func step_out(at: Vector3) -> void:
	rig.hop_out(); aboard = null; global_position = at; velocity = Vector3.ZERO; state = WALK; collision_layer = 2 | 8; collision_mask = 1 | 4 | 16; tongue.let_go(); last_safe = at; reset_physics_interpolation(); if world.unplace: world.unplace.moved(self)
	if camera: camera.softly()


func rescue(says := "Back on dry land.") -> void: put(way_out.good(last_safe if last_safe.is_finite() and last_safe != Vector3.ZERO else WayOut.HOME) + Vector3.UP * 0.6); Bus.toast.emit(says, "")
