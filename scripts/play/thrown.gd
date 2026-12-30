class_name ThrownClear extends RigidBody3D
## Somebody who has been thrown clear of a car, of a helicopter, or of whatever else went bang. Nobody puts them anywhere: from the seat on they are a body like any other, which flies,
## turns over, bounces off walls, slides, rolls down a slope and comes to rest as it likes. Then they see stars for a moment, and get up in that very place, by themselves. Nobody is ever hurt.
## As long as this is there, Human.state is OUT. This body carries the Human along, HumanRig._as_thrown() draws them the way it lies, and the camera follows.

signal over(who: Human)					# they stand (or swim) again
enum { FLY, LIE, RISE, FLOAT, WAKE, LOST }
const MIDDLE := HumanRig.MIDDLE			# how far above their feet the middle of this body is
const UP_SECS := 1.35					# to get up: over on the front, on the hands, on one knee, on the feet
const WAKE_SECS := 0.95					# to come round in the water
const LONGEST := 7.0					# seconds after the first touch: whoever still slides by then, slides more and more slowly
const FASTEST := 27.0					# metres a second. From very high up nobody falls faster than that
const SPRINGS := 3						# so often something springy throws them up again
var h: Human
var stage := FLY
var t := 0.0							# seconds in this stage,
var age := 0.0							# and altogether
var secs := 1.6							# how long they lie there
var sink := 0.0							# for the camera: 0 it looks at their head as if they stood there, 1 it looks down at them lying there
var under := Vector3.DOWN * 1000.0		# the floor below them, and which way it faces
var slope := Vector3.UP
var kicked := false
var roll := 0.0							# how they lay when they began to get up: 0 on the front, PI on the back
var flat := 1.0							# 1: they lay there. 0: they leant upright against something
var out_of: CollisionObject3D			# what they came out of,
var from: CollisionObject3D				# and the same as long as it does not hold them back, until they are clear of it
var start := Vector3.ZERO				# for the tests, and for whoever is proud of it:
var highest := 0.0						# how high above the ground they got,
var farthest := 0.0						# how far from where it began,
var thuds := 0							# and how often they came down on something
var _lift := MIDDLE						# how far below the middle of this body the Human is said to be
var _since := -1.0						# seconds since the first touch
var _touch := 9.0						# seconds since the last one
var _calm := 0.0
var _went := Vector3.ZERO				# how fast it was before this tick
var _hush := 0.0						# until the next thud can be heard
var _springs := 0
var _base: Node3D						# what they get up on, if that can move: a ship, a bridge, the roof of a car
var _base_at := Transform3D()			# where that was when they began to
var _goal := Vector3.ZERO				# where they will stand,
var _set_out := Vector3.ZERO			# and where they come from; both as seen from there, if there is one
var skip := 0.0							# whoever leant upright somewhere does not begin on the floor
var _u := 0.0
var _u_was := 0.0
var _late := 0.0						# seconds outside the world
var _deck := Vector3.ZERO				# how fast that floor moves
var _dazed: Dazed


static func begin(who: Human, v: Vector3, long: float, out_of: CollisionObject3D) -> ThrownClear:
	var b := ThrownClear.new(); b.name = "Thrown%d" % who.player; b.h = who; b.secs = long; b.out_of = out_of; b.from = out_of; b.mass = Human.WEIGHT
	b.collision_layer = 2; b.collision_mask = 1 | 4 | 16 if out_of == null else 1 | 16; b.continuous_cd = true; b.can_sleep = false; b.contact_monitor = true; b.max_contacts_reported = 8
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; b.inertia = Vector3(10.5, 2.6, 11.5); b.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE; b.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE; b.linear_damp = 0.03; b.angular_damp = 0.25
	var stuff := PhysicsMaterial.new(); stuff.friction = 0.55; stuff.bounce = 0.34; b.physics_material_override = stuff
	# As they are: a round head, a trunk, two legs, and a pair of shoulders, so that they do not roll like a barrel but come to lie on the front or on the back.
	b._part(_ball(0.245), Vector3(0, 0.555, 0)); b._part(_pill(0.17, 0.62), Vector3(0, -0.02, 0)); for x: float in [-0.09, 0.09]: b._part(_pill(0.085, 0.80), Vector3(x, -0.545, 0))
	b._part(_pill(0.075, 0.74), Vector3(0, 0.13, 0), Basis(Vector3.BACK, PI / 2.0)); return b
static func _ball(r: float) -> SphereShape3D: var s := SphereShape3D.new(); s.radius = r; return s
static func _pill(r: float, long: float) -> CapsuleShape3D: var s := CapsuleShape3D.new(); s.radius = r; s.height = long; return s
func _part(s: Shape3D, at: Vector3, turn := Basis()) -> void: var c := CollisionShape3D.new(); c.shape = s; c.transform = Transform3D(turn, at); add_child(c)


## Off they go, from exactly where and how they are seen at this moment. They turn over the way they fly, and a little round their own axis.
func set_off(v: Vector3, root: Transform3D) -> void:
	global_transform = Transform3D(root.basis.orthonormalized(), root * Vector3(0, MIDDLE, 0)); reset_physics_interpolation(); start = global_position; _lift = MIDDLE
	linear_velocity = v.limit_length(FASTEST); _went = linear_velocity; var way := Vector3(v.x, 0, v.z); var over := Vector3.UP.cross(way.normalized()) if way.length() > 0.5 else global_basis.x
	angular_velocity = over * clampf(1.6 + v.length() * 0.24, 2.0, 6.0) + global_basis.y * randf_range(-1.6, 1.6); if from: add_collision_exception_with(from)


## Hit once more, while they fly or lie there.
func again(v: Vector3, long := 0.8) -> void:
	if stage == LOST or stage == WAKE or stage == FLOAT: return
	if stage == RISE: var at := h.rig.seen_root(); freeze = false; global_transform = Transform3D(at.basis.orthonormalized(), at * Vector3(0, MIDDLE, 0)); reset_physics_interpolation(); _lift = MIDDLE; h.rig.limp_again()
	_go(FLY); secs = minf(secs, long); _since = -1.0; _calm = 0.0; linear_velocity = v.limit_length(FASTEST); var way := Vector3(v.x, 0, v.z); angular_velocity += Vector3.UP.cross(way.normalized()) * 3.0


func _go(to: int) -> void:
	stage = to; t = 0.0
	if to == LIE and _dazed == null: _dazed = Dazed.new(); _dazed.rig = h.rig; get_parent().add_child(_dazed); Sfx.play("daze_birds", global_position, -6.0, randf_range(0.95, 1.06))
	elif to != LIE and _dazed: _dazed.leave(); _dazed = null


func _exit_tree() -> void: if is_instance_valid(_dazed): _dazed.leave(); _dazed = null


# ---- what the body meets on its way --------------------------------------------------------------------------------------
func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	if stage == RISE or stage == WAKE: return
	var v := s.linear_velocity; var hit := false; var worst := 0.0; var where := Vector3.ZERO; var facing := Vector3.UP
	for i in s.get_contact_count():
		var o := s.get_contact_collider_object(i); if o == null or o == from and age < 0.3: continue
		var n := s.get_contact_local_normal(i); var hard := maxf((s.get_contact_collider_velocity_at_position(i) - _went).dot(n), 0.0)
		if o is Person: _bump(o as Person, s, hard); continue
		hit = true; if hard > worst: worst = hard; where = s.get_contact_collider_position(i); facing = n
		if n.y > 0.45 and _went.y < -3.0 and _springs < SPRINGS and (o as Object).has_meta("bounce"): _springs += 1; v.y = clampf(-_went.y * 0.62 + 3.2, 5.5, 11.0); s.linear_velocity = v; s.angular_velocity *= 0.8
	if hit:
		_touch = 0.0; if _since < 0.0: _since = 0.0
		if worst > 2.2 and _hush <= 0.0: _hush = 0.16; thuds += 1; _thud.call_deferred(worst, where, facing)
	if stage == FLOAT: _bob(s)
	elif s.linear_velocity.length() > FASTEST: s.linear_velocity = s.linear_velocity.limit_length(FASTEST)
	_went = s.linear_velocity


## People are bowled over and complain; it does not stop them who fly into them. Otto's friends stay where they are: one bounces off them, and that is all.
func _bump(p: Person, s: PhysicsDirectBodyState3D, hard: float) -> void:
	if FriendRoster.safe(p) or p.state in [Person.FLY, Person.RISE] or hard < 2.0: return
	p.bowl.call_deferred(_went * 0.55); s.linear_velocity = _went * 0.8


## Down on something: one hears it, and it raises dust. Nobody breaks.
func _thud(hard: float, at: Vector3, n: Vector3) -> void:
	if not is_instance_valid(h): return
	if n.y > 0.4 and hard > 3.5: Fx.dust(get_parent(), at + Vector3.UP * 0.08)
	Sfx.play("thud_soft", at, lerpf(-14.0, 0.0, clampf(hard / 14.0, 0.0, 1.0)), randf_range(0.9, 1.12)); if h.camera: h.camera.shake(clampf(hard * 0.022, 0.0, 0.32))
	h.rig.jolt(hard)


## In the water: up it comes, and lies on its back.
func _bob(s: PhysicsDirectBodyState3D) -> void:
	var at := s.transform.origin; var top := h.world.surface(at) - 0.10 + 0.05 * sin(age * 2.6); var v := s.linear_velocity; var deep := top - at.y
	v.y += (18.0 + clampf(deep, -0.4, 0.9) * 34.0 - v.y * 6.5) * s.step; var drag := exp(-s.step * 2.4); v.x *= drag; v.z *= drag; s.linear_velocity = v
	var lie := s.transform.basis.z.cross(Vector3.UP) * 16.0 + s.transform.basis.y.cross(Vector3(s.transform.basis.y.x, 0, s.transform.basis.y.z).normalized()) * 9.0; s.angular_velocity = (s.angular_velocity + lie * s.step) * exp(-s.step * 5.0)


# ---- one tick --------------------------------------------------------------------------------------------------------------
func _physics_process(dt: float) -> void:
	if not is_instance_valid(h) or h.flight != self: queue_free(); return
	t += dt; age += dt; _touch += dt; _hush = maxf(_hush - dt, 0.0); if _since >= 0.0: _since += dt
	match stage:
		FLY: _fly(dt)
		LIE: _lie(dt)
		RISE, WAKE: _rise(dt)
		FLOAT: if t > secs * 0.75 + 0.5: _wake()
		LOST: _lost()
	if h.flight == self: _carry(dt)


func _fly(dt: float) -> void:
	var p := global_position; _feel(); if is_instance_valid(from): _clear()
	elif collision_mask & 4 == 0 and age > 0.25: collision_mask |= 4
	highest = maxf(highest, p.y - maxf(under.y, start.y - 40.0) - 0.17); farthest = maxf(farthest, Vector2(p.x - start.x, p.z - start.z).length())
	if _wet(p): _splash(p); _go(FLOAT); return
	if _gone(p, dt): _go(LOST); return
	var late := maxf(_since, 0.0); var on := _touch < 0.06; linear_damp = lerpf(0.03, 3.5, smoothstep(LONGEST * 0.35, LONGEST, late)) if on else 0.03; angular_damp = lerpf(1.2, 5.0, smoothstep(0.5, 2.6, late)) if on else 0.25
	_calm = _calm + dt if on and linear_velocity.distance_to(_deck) < 0.5 and angular_velocity.length() < 1.0 else 0.0
	if _calm > 0.16 or late > LONGEST and linear_velocity.length() < 2.5 or late > LONGEST * 1.6 or age > 30.0: _go(LIE)


func _lie(dt: float) -> void:
	_feel(); linear_damp = 1.5; angular_damp = 4.0; if _wet(global_position): _go(FLOAT); return
	if _gone(global_position, dt): _go(LOST); return
	if linear_velocity.distance_to(_deck) > 4.0: _since = 0.0; _calm = 0.0; _go(FLY); return		# a car has pushed them, or what they lay on has tipped them off
	if t > secs: _get_up()


## Somebody presses a button for them. One kick, and no more: they will be up in a moment anyway.
func fidget() -> void: if stage == LIE and not kicked and t > 0.2: kicked = true; h.rig.kick_out(); apply_central_impulse(Vector3.UP * 34.0); Sfx.play("thud_soft", global_position, -13.0, 1.5)


## The floor below, for the arms and legs that slap on it, and how fast it moves.
func _feel() -> void:
	var but: Array[RID] = [get_rid()]; if is_instance_valid(from) and age < 0.6: but.append(from.get_rid())
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.1, global_position + Vector3.DOWN * 14.0, 1 | 4, but)); _deck = Vector3.ZERO
	if r.is_empty() or r.normal.y < 0.5: under = global_position + Vector3.DOWN * (1000.0 if _touch > 0.1 else 0.17); slope = Vector3.UP; return
	under = r.position; slope = r.normal; if global_position.y - under.y < 0.6: _deck = _speed(r.collider, under)
static func _speed(o: Object, at: Vector3) -> Vector3: return (o as Deck).going(at) if o is Deck else (o as RigidBody3D).linear_velocity if o is RigidBody3D else (o as CharacterBody3D).velocity if o is CharacterBody3D else Vector3.ZERO


## Once they are well away from what they came out of, that is as solid for them as anything else, and so are its doors and whatever else flew off it together with them.
func _clear() -> void:
	if age < 0.25 or (from.to_local(global_position)).length() < 3.4 and age < 3.0: return
	remove_collision_exception_with(from); from = null; collision_mask |= 4


func _wet(p: Vector3) -> bool: var top := h.world.surface(p); return p.y < top - 0.05 and top - h.world.bed(p) > 0.55
func _splash(p: Vector3) -> void:
	var at := Vector3(p.x, h.world.surface(p), p.z); var hard := clampf(-_went.y / 12.0, 0.0, 1.0); Fx.splash(get_parent(), at); if hard > 0.4: Fx.splash(get_parent(), at + Vector3.UP * 0.3)
	Sfx.play("splashdown", at, lerpf(-12.0, -2.0, hard), randf_range(0.95, 1.1)); linear_velocity *= 0.45; if h.camera: h.camera.shake(0.12 + hard * 0.2)


## Outside the world, or below the ground: there is nothing down there. It has to be so for a moment, for the ground is rough and a fast body may dip into it.
func _gone(p: Vector3, dt: float) -> bool:
	if not p.is_finite() or p.y < h.world.terrain.sea - 14.0: return true
	var ground := h.world.terrain.height_at(p.x, p.z) - 1.4; if DressPark.inside(p.x, p.z) > 1.0: ground = DressPark.height(p.x, p.z) - 0.9
	_late = _late + dt if p.y < ground else 0.0; return _late > 0.7


# ---- up again --------------------------------------------------------------------------------------------------------------
## Where they lie is where they get up: beneath the hips, or a step beside that if something is in the way there.
func _get_up() -> void:
	var hips := global_transform * Vector3(0, -0.15, 0); _feel(); var best := Vector3.INF
	for r: float in [0.0, 0.35, 0.7, 1.05, 1.4, 1.9]:
		for k in (8 if r > 0.0 else 1):
			var q := hips + Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * r; q.y = maxf(under.y, hips.y - 0.45) + 0.05; q = h.way_out.stand(q); if q.is_finite() and absf(q.y - hips.y) < 1.1 and (r == 0.0 or _sees(q)): best = q; break
		if best.is_finite(): break
	if not best.is_finite(): _go(LOST); return		# wedged in somewhere: that is no place to stand
	_begin(best, false)


func _sees(q: Vector3) -> bool: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.12, q + Vector3.UP * 0.5, 1, [get_rid()])).is_empty()


func _wake() -> void:
	var p := global_position; var top := h.world.surface(p); var bed := h.world.bed(p)
	_begin(Vector3(p.x, top - 1.02 if top - bed > 1.15 else maxf(bed, top - 1.15), p.z), true)


## From now on nothing is left to chance: this body stands still, and the picture goes over from how they lay to how they stand.
func _begin(at: Vector3, swims: bool) -> void:
	var b := global_basis.orthonormalized(); var up := b.y; var head := Vector3(up.x, 0, up.z); flat = clampf(head.length() * 1.6 - 0.25, 0.0, 1.0); if up.y < -0.6: flat = 1.0
	if head.length() < 0.3: head = Vector3(b.z.x, 0, b.z.z) * (1.0 if up.y > 0.0 else -1.0)
	h.heading = atan2(head.x, head.z); var f := Basis(Vector3.UP, h.heading).inverse() * b.z; roll = atan2(f.x, -f.y) if flat > 0.4 else 0.0
	_base = null; var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 0.8, 1, [get_rid()])); if not swims and not r.is_empty() and not r.collider is StaticBody3D or r.get("collider") is AnimatableBody3D: _base = r.collider; _base_at = _base.global_transform
	if not swims and not r.is_empty(): slope = r.normal
	_goal = at; _set_out = h.global_position; skip = 0.0 if swims else 0.46 * (1.0 - flat); _u = skip; _u_was = skip; freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; freeze = true; _go(WAKE if swims else RISE); h.rig.gather()


## What they get up on may have moved meanwhile.
func drift() -> Transform3D: return _base.global_transform * _base_at.affine_inverse() if is_instance_valid(_base) else Transform3D()


func _rise(dt: float) -> void:
	_u_was = _u; _u = minf(_u + dt / (WAKE_SECS if stage == WAKE else UP_SECS) * (lerpf(1.0, 0.42, absf(roll) / PI) if stage == RISE and _u < 0.3 else 1.0), 1.0); if _u >= 1.0: h.stand_again(stage == WAKE, _speed(_base, h.global_position) if is_instance_valid(_base) else Vector3.ZERO)


## How far along they are with it, between two ticks.
func along() -> float: return lerpf(_u_was, _u, Engine.get_physics_interpolation_fraction())


# ---- there is no way to stay there ----------------------------------------------------------------------------------------
## Out of the world, or stuck fast in something. Only now, when all is quiet, their picture closes softly, and opens again where they last stood safely; there they still lie, and get up like everybody else.
func _lost() -> void:
	var ui := Rumble.now.city.main.ui if Rumble.now else null; if ui: ui.draw_curtain(h.player, 1.0 - smoothstep(0.0, 0.55, t))
	linear_velocity = linear_velocity.limit_length(3.0); gravity_scale = 0.1; if t < 0.62: return
	var to := h.way_out.good(h.last_safe if h.last_safe.is_finite() and h.last_safe != Vector3.ZERO else WayOut.HOME); gravity_scale = 1.0; from = null; _late = 0.0; _since = 0.0; _calm = 0.0; secs = minf(secs, 0.8)
	global_transform = Transform3D(Basis(Vector3.UP, h.heading) * Basis(Vector3.RIGHT, -PI / 2.0), to + Vector3.UP * 0.24); linear_velocity = Vector3.ZERO; angular_velocity = Vector3.ZERO; reset_physics_interpolation(); _lift = 0.24; h.global_position = to; h.reset_physics_interpolation(); h.rig.limp_again(); sink = 1.0
	if h.camera: h.camera.snap()
	if ui: ui.open_curtain(h.player)
	_go(LIE)


# ---- the Human goes along ---------------------------------------------------------------------------------------------------
## Everything else in the game asks where the Human is: below the middle of this body, and on the floor once it lies there. That goes over evenly, so nothing that follows them ever jumps.
func _carry(dt: float) -> void:
	var down := stage in [LIE, FLOAT] or stage == FLY and _touch < 0.5; sink = move_toward(sink, 1.0 if down else 0.0 if stage in [RISE, WAKE] else 0.25, dt * (1.6 if down else 1.05 / (WAKE_SECS if stage == WAKE else UP_SECS)))
	if stage == RISE or stage == WAKE:
		var k := smoothstep(0.0, 0.8, _u); var at := _set_out.lerp(_goal, k); if stage == WAKE: at.y = lerpf(_set_out.y, h.world.surface(_goal) - 1.02 if h.world.surface(_goal) - h.world.bed(_goal) > 1.15 else _goal.y, k)
		h.global_position = drift() * at; h.velocity = _speed(_base, at) if is_instance_valid(_base) else Vector3.ZERO; global_transform = Transform3D(Basis(Vector3.UP, h.heading), h.global_position + Vector3.UP * MIDDLE); return
	var high := clampf(global_position.y - under.y, 0.12, 0.6) if stage != FLOAT else 0.35; _lift = lerpf(_lift, high, 1.0 - exp(-dt * 6.0)); h.global_position = global_position + Vector3.DOWN * _lift; h.velocity = linear_velocity


## Out of the way at once: they are put somewhere else, leave the game, or the game is loaded anew.
func stop() -> void:
	h.flight = null; if is_instance_valid(_dazed): _dazed.leave(); _dazed = null
	queue_free()
