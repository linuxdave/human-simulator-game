class_name CameraRig extends Node3D
## Third-person camera: free to look with the mouse or right stick, drifts round behind the Human when left alone, and never goes through walls.
## It sees what is about to come in between and draws in before it is there. Jumping when it is, it jumped up to three metres at every lamp, tree and awning that somebody ran past.

const FAR := 4.3
const HIGH := 1.42
const SCREENS := 32			# a collision layer that only stops cameras: for what is drawn, but can be walked through
const EAVES := 1 << 22		# and one that only the awnings of the city are on, so that it knows where they hang. Nothing else asks for it
const CLOSE := 3.4			# metres: beside them it stays this close,
const FLAT := -0.12			# and looks this flat, so that it is always below the cloth,
const STAY := 1.2			# until so many seconds after the last of them: otherwise it would go up and down again between two shops
const OVER := 1.5			# how far it goes up over the head where there is no room behind it
const ASIDE := 1.3			# radians: so far to the side of what is being shown one can still look
const ROOM := 0.55			# and the least it has to get up there to be worth it
const ROUND := 1.2			# so far from the shoulders it keeps on its way up
const AHEAD := 0.25			# seconds: so long before something gets in the way, the arm begins to draw in
const MOMENT := 0.6			# seconds: so long a post, a trunk or a column may stand between
const WIDE := 1.1			# metres: whatever is wider than that is no post, but a wall
var target: Human
var second := false			# the guest's: its picture is drawn in the right half by somebody else
var cam: Camera3D
var yaw := 0.0
var pitch := -0.16
var zoom := 1.0
var shot := {}				# a set view for the title and the wardrobe: {from, to, fov}
var film: Camera3D			# while something is being shown to this player: the picture is taken from there
var _focus := Vector3.ZERO
var _arm := FAR
var _over := 0.0			# how much of the way up it has gone
var _idle := 9.0
var _mouse := Vector2.ZERO
var _shake := 0.0
var _pace := INF				# how fast the view may follow just now, see gently()
var _probe: SphereShape3D
var _tall: CapsuleShape3D
var _eaves := BoxShape3D.new()
var _ask := PhysicsShapeQueryParameters3D.new()
var _was := 0.0
var _blend := 1.0
var _last := Transform3D()
var _yaw := 0.0
var _turn := 0.0			# how fast the view is turning
var _soon: Array[float] = []	# how far the arm will get, AHEAD from now, for every picture since then: the shortest of them is where it has to be
var _plan: Array[float] = []	# and that again for every picture since then: their average gets there evenly, and just in time
var _hurry := 0				# for so many more pictures the average takes in only
var _few := 0				# so many of them, because something is closer than AHEAD
var _between := 0.0			# for how long something slim has been standing between
var _round := 0.0			# how much it keeps clear of the shoulders
var _shops := 0.0			# for how much longer it stays down below the awnings,
var _low := 0.0				# and how far it has come down there: 0 not at all, 1 all the way
var _stood := INF			# the height of the view when they last stood on something
var _rest := 0.0			# for how much longer the arm stays as short as it is
var _face := Vector3.ZERO	# what is being shown to this player,
var _facing := 0.0			# and for how much longer
var _swing := 0.0			# how fast the view is turning towards it


func _ready() -> void:
	top_level = true; physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; cam = Camera3D.new(); cam.near = 0.06; cam.far = 3000.0; cam.current = not second; cam.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam)
	var eye := CameraAttributesPractical.new(); eye.auto_exposure_enabled = true; eye.auto_exposure_scale = 0.33; eye.auto_exposure_speed = Quality.ADAPT; eye.auto_exposure_min_sensitivity = 70.0; eye.auto_exposure_max_sensitivity = 170.0; cam.attributes = eye; Quality.eyes.append(eye)
	_probe = SphereShape3D.new(); _probe.radius = 0.2; _tall = CapsuleShape3D.new(); _tall.radius = 0.2


func _exit_tree() -> void: Quality.eyes.erase(cam.attributes)


func _unhandled_input(e: InputEvent) -> void:
	if target == null or Controls.mouse() != target.player: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _mouse += e.relative
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(zoom - 0.12, 0.55)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(zoom + 0.12, 1.9)


func snap() -> void: _focus = target.global_position + Vector3.UP * HIGH; yaw = target.heading + PI; pitch = -0.16; _arm = FAR; _over = 0.0; _idle = 9.0; _round = 0.0; _yaw = yaw; _turn = 0.0; _soon.clear(); _plan.clear(); _shops = 0.0; _low = 0.0; _stood = INF; _rest = 0.0
## Somebody is hurled away from one moment to the next, but the view sets off evenly behind them. Otherwise a quarter of the picture is a different one three times in a row.
func gently() -> void: _pace = 0.0
func shake(k: float) -> void: _shake = minf(_shake + k, 1.0) if Save.state.settings.shake else 0.0
## At once, instead of travelling there from wherever it was.
func cut() -> void: _blend = 1.0
## Something is going on over there. For as long as this is called, the view turns towards it as far as it has to, and does not turn away from it.
func face(at: Vector3) -> void: _face = at; _facing = 0.15
func view(s: Dictionary) -> void: _last = cam.global_transform; _blend = 0.0; shot = s


func _process(dt: float) -> void:
	if target == null: return
	if is_instance_valid(film): cam.global_transform = film.global_transform; cam.fov = film.fov; _mouse = Vector2.ZERO; _idle = 9.0; _soon.clear(); _plan.clear(); return
	dt = minf(dt, 0.05); var s: Dictionary = Save.state.settings; var k: float = s.sensitivity; var flip := -1.0 if s.invert_y else 1.0; var t := target.get_global_transform_interpolated().origin; var v := target.velocity
	if not target.asleep and shot.is_empty():
		var l := Input.get_vector(target.act("look_left"), target.act("look_right"), target.act("look_up"), target.act("look_down"), 0.14); l = l * l.length(); yaw -= l.x * 3.1 * k * dt + _mouse.x * 0.0024 * k; pitch = clampf(pitch - (l.y * 2.1 * k * dt + _mouse.y * 0.0021 * k) * flip, -1.25, 0.72); _idle = 0.0 if l.length() > 0.02 or _mouse.length() > 0.5 else _idle + dt
		if Input.is_action_just_pressed(target.act("camera")): yaw = target.heading + PI; pitch = -0.16
	_mouse = Vector2.ZERO; var flat := Vector2(v.x, v.z)
	if _facing > 0.0:
		_facing -= dt; _idle = 0.0; var there := atan2(t.x - _face.x, t.z - _face.z)
		if absf(wrapf(there - yaw, -PI, PI)) > ASIDE: yaw = _yaw
		var off := wrapf(there - yaw, -PI, PI); var more := maxf(absf(off) - ASIDE, 0.0); _swing = move_toward(_swing, minf(more * 3.0, 0.8), dt * 2.0); yaw += signf(off) * minf(_swing * dt, more)		# it sets off gently and arrives gently
	else: _swing = 0.0
	if target.aboard and target.state != Human.HELM: yaw += target.aboard.spin * dt		# on a turning ship, the view turns with it
	if target.state in [Human.DRIVE, Human.HELM, Human.MOUNT, Human.BEHIND, Human.CITY_CAR] and shot.is_empty() and _idle > 0.45 and flat.length() > 1.5: var off := wrapf(target.heading + PI - yaw, -PI, PI); yaw += clampf(off, -1.3, 1.3) * smoothstep(0.45, 1.2, _idle) * minf(flat.length() / 8.0, 1.0) * 2.1 * dt; pitch = lerpf(pitch, -0.17 + clampf(v.y, -8.0, 4.0) * 0.010, 1.2 * dt)
	elif _idle > 0.9 and flat.length() > 1.2 and shot.is_empty() and target.state != Human.RIDE: var off := wrapf(atan2(-v.x, -v.z) - yaw, -PI, PI); yaw += sin(off) * (0.35 + 0.65 * smoothstep(0.9, 2.2, _idle)) * minf(flat.length() / 6.0, 1.4) * 1.25 * dt; pitch = lerpf(pitch, -0.20 - clampf(v.y, -9.0, 4.0) * -0.012, 0.6 * dt)
	elif target.state == Human.RIDE and _idle > 0.5: var off := wrapf(atan2(-v.x, -v.z) - yaw, -PI, PI); yaw += off * minf(3.0 * dt, 1.0); pitch = lerpf(pitch, -0.10, 2.0 * dt)
	var head := t + Vector3.UP * (HIGH if target.mount == null and target.state != Human.BEHIND else HIGH - 0.78 + maxf(target.perch().seat().y, 0.78)); var want := head + Vector3(v.x, 0, v.z) * 0.07; if target.state == Human.HELM and target.ship: want = target.ship.focus(); if target.tongue.state == Tongue.STUCK: want += (target.tongue.tip - want).limit_length(5.0) * 0.16
	var down := _awnings(head, v, dt); want.y -= down; head.y -= down
	if target.state == Human.HELICOPTER and target.helicopter: want = target.helicopter.global_position + Vector3.UP*2.0
	if target.state == Human.CITY_CAR and target.city_car: want = target.city_car.global_position + Vector3.UP*1.4
	if target.city_lift: _focus.y += t.y - _was		# up and down with the lift, not after it
	_was = t.y
	var from := _focus; var fast := 1.0 - exp(-dt * 16.0); _focus.x = lerpf(_focus.x, want.x, fast); _focus.z = lerpf(_focus.z, want.z, fast); _focus.y = lerpf(_focus.y, want.y, 1.0 - exp(-dt * (8.0 if target.is_on_floor() else 11.0)))
	var gentle := _pace < INF
	if gentle:
		_pace += 60.0 * dt
		if from.distance_to(_focus) > _pace * dt: _focus = from.move_toward(_focus, _pace * dt)
		else: _pace = INF		# it has caught up
	if _focus.distance_to(want) > (9.0 if target.state != Human.HELM and not gentle else 40.0): _focus = want
	var tilt := maxf(pitch, lerpf(pitch, FLAT, _low)); var b := Basis.from_euler(Vector3(tilt, yaw, 0)); var len := FAR * zoom * (1.0 + clampf(-pitch - 0.3, 0.0, 0.8) * 0.25 + (0.35 if target.state == Human.RIDE else 0.16 + flat.length() * 0.012 if target.state in [Human.DRIVE, Human.MOUNT, Human.BEHIND] else 4.6 if target.state == Human.HELM else 2.6 if target.state == Human.HELICOPTER else 0.68 if target.state == Human.CITY_CAR else 0.0)); len = minf(len, lerpf(len, CLOSE, _low)); var dir := b * Vector3(0.10, 0.0, 1.0).normalized(); tilt = maxf(lerpf(tilt, pitch, 0.4), tilt - 0.3); b = Basis.from_euler(Vector3(tilt, yaw, 0))
	# Whatever is in the way stops the arm. A lift, whose bars and panes one can see through, only does so gently.
	var lift := MuseElevator.beside(t, len + 2.0) if target.state in [Human.WALK, Human.FLOP, Human.CITY_LIFT] else null; var own := lift == null and target.state in [Human.WALK, Human.FLOP, Human.SWIM, Human.HOP, Human.DRIVE, Human.MOUNT]
	if own and _focus.distance_to(head) > 0.02: var lead := _focus - head; var can := _free(head, lead, null, 0.0, 0.0); if can < lead.length() - 0.001: _focus = head + lead.normalized() * maxf(can - 0.03, 0.0)		# it looks a little ahead, but not into the wall somebody runs into: from in there the arm would go right through it
	var got := _free(_focus, dir * len, lift, 0.0, 0.0); var bare := _past(_focus, dir * len, got); _between = _between + dt if bare > got else 0.0; if _between > MOMENT: bare = got
	var nearest := lerpf(0.7, 0.3, _low); var free := maxf(bare, nearest); var room := lift.arm(target, _focus, dir, free, _arm, func(through: bool, way: float) -> float: return _free(_focus, dir * len, lift if through else null, way)) if lift else free
	# With the back against a rock or a wall there is no room at all. Then it goes up over the head and looks down in front of the feet: from inside a rock one sees nothing but rock.
	# Under a low roof it stays where it is: that close above the head one would see nothing but the head.
	var tight := 0.0; var least := minf(bare, _arm); var above := own and _low < 0.5 and least < 1.6 and _free(_focus, dir * maxf(least - 0.03, 0.05) + Vector3.UP * OVER, null, 0.0, 0.0) > ROOM and not _slim(_focus + dir * (bare + 0.03))
	if above: tight = 1.0 - smoothstep(0.7, 1.3, bare); if bare < 0.7: free = maxf(bare - 0.03, 0.05); room = free
	_over = lerpf(_over, tight, 1.0 - exp(-dt * (5.0 if tight > _over else 3.0))); if _over < 0.002: _over = 0.0
	var cut := _arm - free > 0.3; _arm = minf(_arm, free); _turn = lerpf(_turn, clampf(wrapf(yaw - _yaw, -PI, PI) / maxf(dt, 0.001), -2.5, 2.5), 1.0 - exp(-dt * 20.0)); _yaw = yaw
	if lift and maxf(absf(t.x - lift._ground.x), absf(t.z - lift._ground.z)) < 1.95: _arm = lerpf(_arm, room, 1.0 - exp(-dt * (5.0 if room > _arm else 4.0))); _steady(dt)
	else: _look_ahead(dir * len, v, room, free, 0.05 if above else nearest, lift, dt)
	var at := _focus + dir * _arm
	# On its way up it goes round the head, never through it: an awning beside somebody who jumps can take the whole arm away in one frame, and then there was nothing but shirt to see. It only looks down as slowly as ever.
	_round = 1.0 if cut and above else move_toward(_round, 1.0 if above else 0.0, dt * 6.0); var up := maxf(_over, _round * ROUND * (1.0 - smoothstep(0.1, 1.6, _arm)) / OVER)
	if up > 0.0:
		var way := dir * _arm + Vector3.UP * OVER * up; var reach := _free(_focus, way, null, 0.0, 0.0); if _past(_focus, way, reach) > reach: reach = way.length()
		at = _focus + way.normalized() * reach; b = Basis.from_euler(Vector3(clampf(tilt - 0.78 * _over, -1.35, 0.72), yaw, 0))
	var bow := at.y; var ground := target.world.terrain.height_at(at.x, at.z) + 0.25; at.y = maxf(at.y, ground); if target.global_position.y > Belly.LOW: at.y = maxf(at.y, target.world.surface(at) + 0.35)		# in there, even when somebody goes right under
	_shake = maxf(_shake - dt * 1.9, 0.0); var w := Time.get_ticks_msec() * 0.001; var j := Vector3(sin(w * 47.0), sin(w * 53.0 + 1.0), 0) * _shake * _shake * 0.05
	var now := Transform3D(b, at + b * j); if at.y > bow + 0.01 and _over < 0.3 and target.global_position.y < Belly.LOW: now.basis = now.looking_at(_focus, Vector3.UP).basis.slerp(b, _over / 0.3)
	var fov: float = s.fov + smoothstep(6.0, 17.0, v.length()) * 11.0
	if target.state == Human.SLIDE and target.slide: now = target.slide.eye(); fov = s.fov + 16.0; yaw = target.heading + PI; pitch = -0.16; _focus = want
	if not shot.is_empty(): now = Transform3D(Basis(), shot.from).looking_at(shot.to, Vector3.UP); fov = shot.fov
	if _blend < 1.0: _blend = minf(_blend + dt * 1.15, 1.0); var e := _blend * _blend * (3.0 - 2.0 * _blend); now = _last.interpolate_with(now, e)
	cam.global_transform = now; cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-dt * 5.0))


## The arm draws in evenly, so that it is short enough when the next thing comes in between, the way a sound desk catches a loud note: it knows a moment before.
func _look_ahead(move: Vector3, v: Vector3, room: float, free: float, least: float, lift: MuseElevator, dt: float) -> void:
	var n := ceili(AHEAD / clampf(dt, 0.004, 0.05)); var jumping := target.state in [Human.WALK, Human.FLOP] and not target.is_on_floor() and _low < 1.0
	for i in _soon.size(): _soon[i] = maxf(_soon[i], least)		# a moment ago it could still have gone up over the head, and an awning is there now: what was planned then would take it right into the head
	var next := _coming(move, v, AHEAD, least, lift, jumping); var known: float = minf(_soon.min(), _arm) if _soon.size() else next
	if next < known - 0.3 or jumping:		# something new, or somebody jumps up beside an awning. Is there even less time?
		for part: float in [0.4, 0.7]:
			var sooner := _coming(move, v, AHEAD * part, least, lift, jumping); if sooner > known - 0.3: continue
			next = minf(next, sooner); _few = ceili(n * part); _hurry = _few
			break
	_soon.append(next); while _soon.size() > n: _soon.pop_front()
	_plan.append(minf(room, _soon.min())); while _plan.size() > (_few if _hurry > 0 else n): _plan.pop_front()
	_hurry = maxi(_hurry - 1, 0)
	var plan := 0.0; for i in _plan.size(): _plan[i] = clampf(_plan[i], least, free); plan += _plan[i]		# whatever nobody saw coming, like a car that drives past, makes the plan void: not further than there is room, and not out and back again a moment later
	plan /= _plan.size(); _rest = maxf(_rest - dt, 0.0)
	if plan < _arm: _rest = (0.5 if plan > 1.2 else 0.15) if _arm - plan > 0.01 else _rest; _arm = plan
	elif _low < 0.5: _arm = lerpf(_arm, plan, 1.0 - exp(-dt * 10.0))
	elif _rest <= 0.0: _arm = minf(_arm + (2.0 if _arm > 1.2 else 4.0) * dt, plan)		# from one post of a shop to the next it stays where it is, instead of going out and in again


## Beside the awnings of the city the view stays down, close and flat, and does not go up when somebody jumps. It used to, right into the cloth: that took the arm away and gave it back with every jump, and in between one looked into one's own head.
## Says how much lower than the head the view is to be now. It goes under nothing that somebody is just jumping over: above a car, or on top of an awning, it stays above that.
func _awnings(head: Vector3, v: Vector3, dt: float) -> float:
	var walks := target.state in [Human.WALK, Human.FLOP] and shot.is_empty(); if target.is_on_floor() or _stood == INF or not walks: _stood = head.y
	if walks:
		_eaves.size = Vector3(7.0, 3.0, 7.0); _ask.shape = _eaves; _ask.motion = Vector3.ZERO; _ask.collision_mask = EAVES; _ask.exclude = []; _ask.transform = Transform3D(Basis(), Vector3(head.x + v.x * 0.35, minf(_stood, head.y) + 1.6, head.z + v.z * 0.35))
		if target.get_world_3d().direct_space_state.intersect_shape(_ask, 1).size(): _shops = STAY
	else: _shops = 0.0
	_shops = maxf(_shops - dt, 0.0); _low = move_toward(_low, 1.0 if _shops > 0.0 else 0.0, dt * 2.5); if _low <= 0.0 or not walks: return 0.0
	var to := maxf(minf(head.y, _stood), head.y - 2.8); if head.y - to < 0.02: return 0.0
	var on := _line(head, Vector3(head.x, to, head.z)); if not on.is_empty(): to = clampf(on.position.y + 0.3, to, head.y)
	return (head.y - to) * smoothstep(0.0, 1.0, _low)


## In a lift, or beside one, the arm goes its own way. From there the plan goes on where the arm is, and not from the start.
func _steady(dt: float) -> void: var n := ceili(AHEAD / clampf(dt, 0.004, 0.05)); _soon.resize(n); _soon.fill(_arm); _plan.resize(n); _plan.fill(_arm)


## How far the arm will get `t` seconds from now, if everybody goes on as they do. The way bends as the view turns, for one runs and drives where one looks.
func _coming(move: Vector3, v: Vector3, t: float, least: float, lift: MuseElevator, jumping: bool) -> float:
	var way := (v * t).rotated(Vector3.UP, _turn * t * 0.5); var body: CharacterBody3D = target.city_car if target.city_car else target.pillion.host if target.state == Human.BEHIND and is_instance_valid(target.pillion.host) else target
	if body.is_on_floor(): var n := body.get_floor_normal(); way.y = -(way.x * n.x + way.z * n.z) / maxf(n.y, 0.5)		# up a ramp, and down again
	else:		# whoever comes down ends up standing on the ground there, or on top of the water
		if jumping: way.y -= target.gravity() * 0.5 * t * t
		var there := _focus + Vector3(way.x, 0, way.z); var lands := target.world.surface(there) + 0.5; var ground := _line(there, there + Vector3.DOWN * (HIGH + maxf(-way.y, 0.0))); if not ground.is_empty(): lands = maxf(lands, ground.position.y + HIGH)
		way.y = _leap(v.y, t, lands) if jumping else maxf(way.y, minf(lands - _focus.y, 0.0))
		if target.state in [Human.WALK, Human.FLOP]: way.y *= 1.0 - _low
	var from := _focus + way.limit_length(maxf(_free(_focus, way, null, 0.0, 0.0) - 0.05, 0.0)); var turned := move.rotated(Vector3.UP, _turn * t); return maxf(_past(from, turned, _free(from, turned, lift, 0.0, 0.0)) - 0.03, least)


## How much further up or down the view is `t` seconds from now, when somebody jumps. It follows the head a little late, and whoever hits an awning with it comes down again at once: as if they flew on through it,
## the arm drew in for something that never came in between.
func _leap(up: float, t: float, lands: float) -> float:
	var head := target.global_position + Vector3.UP * HIGH; var y := head.y; var most := y + (_free(head, Vector3.UP * up * t, null, 0.0, 0.0) if up > 0.0 else 0.0); var at := _focus.y; var d := t / 5.0
	for i in 5:
		y += up * d; up -= target.gravity() * d; if y > most: y = most; up = minf(up, 0.0)
		y = maxf(y, minf(lands, head.y)); at = lerpf(at, y, 1.0 - exp(-d * 11.0))
	return at - _focus.y


## Something slim may stand between for a moment, as long as it covers only a small part of the picture: a lamp, a tree, a column that somebody runs past.
## The camera stays where it is, if there is really nothing else in between and it is not in anything itself. `got` is how far the arm gets in front of it.
func _past(from: Vector3, move: Vector3, got: float) -> float:
	var len := move.length(); var eye := minf(_arm, len); if eye < got + 0.5: return got
	var way := move / len; var wide := _width(from + way * (got + 0.03)); if wide > WIDE or eye - got < wide * 2.5 + 0.2: return got
	var a := _line(from, from + way * eye); var b := _line(from + way * eye, from); if a.is_empty() != b.is_empty() or not a.is_empty() and (a.rid != b.rid or a.shape != b.shape): return got
	_at(from + way * eye); return got if target.get_world_3d().direct_space_state.intersect_shape(_ask, 1).size() else eye


## How wide it is what stops the arm there, if it stands by itself: a post, a trunk, a column.
func _width(at: Vector3) -> float:
	_at(at); var r := target.get_world_3d().direct_space_state.get_rest_info(_ask); if r.is_empty(): return INF
	var s := PhysicsServer3D.body_get_shape(r.rid, r.shape); var d = PhysicsServer3D.shape_get_data(s); var size := Vector3.INF
	match PhysicsServer3D.shape_get_type(s):
		PhysicsServer3D.SHAPE_CYLINDER: return d.radius * 2.0
		PhysicsServer3D.SHAPE_BOX: size = d * 2.0
		PhysicsServer3D.SHAPE_CONVEX_POLYGON:
			var box := AABB(d[0], Vector3.ZERO); for p: Vector3 in d: box = box.expand(p)
			size = box.size
	return maxf(minf(size.x, size.y), minf(maxf(size.x, size.y), size.z))		# the middle one of the three


func _line(from: Vector3, to: Vector3) -> Dictionary: return target.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1 | SCREENS, _mine()))
func _at(p: Vector3) -> void: _ask.shape = _probe; _ask.transform = Transform3D(Basis(), p); _ask.motion = Vector3.ZERO; _ask.collision_mask = 1 | SCREENS; _ask.exclude = _mine()
func _mine() -> Array[RID]:
	var own: Array[RID] = [target.get_rid()]; if target.state == Human.HELM and target.ship: own.append(target.ship.get_rid())
	if target.city_car: own.append(target.city_car.get_rid())
	return own


## Whether it is only a tree or a post that stops the arm there. Those have no inside that one could see, and further up a tree has boughs.
func _slim(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = _probe; q.transform.origin = at; q.collision_mask = 1 | SCREENS; q.exclude = [target.get_rid()]; var r := target.get_world_3d().direct_space_state.get_rest_info(q); if r.is_empty(): return false
	var s := PhysicsServer3D.body_get_shape(r.rid, r.shape); return PhysicsServer3D.shape_get_type(s) == PhysicsServer3D.SHAPE_CYLINDER and float(PhysicsServer3D.shape_get_data(s).radius) < 0.8


## How far the arm gets. Through a lift, if one is given, and at every height between here and `way` metres further up or down.
func _free(from: Vector3, move: Vector3, through: MuseElevator = null, way := 0.0, least := 0.7) -> float:
	_at(from); _ask.motion = move
	if absf(way) > 0.05: _tall.height = absf(way) + 0.4; _ask.shape = _tall; _ask.transform.origin.y += way * 0.5
	if through:
		var own := _mine(); own.append_array(through.solids); if way != 0.0: own.append(through.plates.get_rid())		# the cabin goes along
		_ask.exclude = own		# set in one go: "exclude" hands out a copy, so nothing appended to it ever counted
	var r := target.get_world_3d().direct_space_state.cast_motion(_ask)
	return maxf(move.length() * (r[0] if r.size() else 1.0), least)
