class_name CameraRig extends Node3D
## Third-person camera: free to look with the mouse or right stick, drifts round behind the Human when left alone, and never goes through walls.
## It sees what is about to come in between and draws in before it is there. Jumping when it is, it jumped up to three metres at every lamp, tree and awning that somebody ran past.

const FAR := 4.3
const HIGH := 1.42
const SCREENS := 32			# a collision layer that only stops cameras: for what is drawn, but can be walked through
const EAVES := 1 << 22		# and one that only the awnings of the city are on, so that it knows where they hang. Nothing else asks for it
const THINS := 1 << 23		# and one for slim things that thin out right in front of a lens: those may pass between, however close they come
const CLOSE := 3.4			# metres: beside them it stays this close,
const FLAT := -0.12			# and looks this flat, so that it is always below the cloth,
const HEM := 0.7				# never more than so much higher than where they last stood, unless they get up there themselves,
const STAY := 1.2			# until so many seconds after the last of them: otherwise it would go up and down again between two shops
const OVER := 1.5			# how far it goes up over the head where there is no room behind it
const ASIDE := 1.3			# radians: so far to the side of what is being shown one can still look
const ROOM := 0.55			# and the least it has to get up there to be worth it
const ROUND := 1.2			# so far from the shoulders it keeps on its way up
const PARTS := 6			# so many moments ahead it looks at what will be in the way then: whoever has just changed their mind can be round a corner long before the last of them.
const PART := 0.06			# They are so many seconds apart, and the arm begins to draw in for the last one already
const RUSH := 27.0			# metres a second: as fast as that at most, for something that is not there yet,
const GROW := 13.0			# so many times its own length a second at most, or whoever stands there grows too fast in the picture,
const SET_OFF := 400.0		# metres a second squared: and if there is time it sets off gently,
const SOON := 0.12			# that is, more than so many seconds,
const STEP := 0.6			# and no more than so many metres from one picture to the next, when there are few of them in a second
const MOMENT := 0.6			# seconds: so long a post, a trunk or a column may stand between
const BRUSH := 0.1			# and so long the corner of a house that somebody only brushes past
const WIDE := 1.1			# metres: whatever is wider than that is no post, but a wall
const JUMP := 10.0			# metres: farther than that nobody gets with one jump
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
var _body := SphereShape3D.new()
var _foot := SphereShape3D.new()
var _ask := PhysicsShapeQueryParameters3D.new()
var _was := 0.0
var _blend := 1.0
var _last := Transform3D()
var _yaw := 0.0
var _turn := 0.0			# how fast the view is turning
var _veer := 0.0			# and how fast the way they steer is: along with the view, unless they steer against that
var _steer := Vector3.ZERO	# where that went the last time
var _spots: Array[Vector3] = []	# where they will have got to at each of the moments ahead, if they are on foot,
var _ways: Array[Vector3] = []	# how far the view will have come,
var _bends: Array[float] = []	# and how much further round the view will be
var _rise := 0.0				# how much further up or down the head will be then: see _leap()
var _beat := 0.0				# how long a picture takes just now: the view goes after the head in steps of that
var _next := 0.0				# in how many seconds the first of these moments is,
var _far: Array[float] = []	# how far the arm would get at each of them, as it looked a picture ago,
var _close := INF			# and how far it will get in a moment, if that is because of a wall
var _post := false			# or whether it is only a post
var _eyes: Array[Vector3] = []	# from where the view will look at each of them,
var _sides: Array[float] = []	# and how much further round,
var _lids: Array[float] = []	# and how much of the way up over the head will be free then,
var _lid := 1.0				# as it is just now
var _head := Vector3.ZERO	# where the view would be if it were not a little ahead or behind
var _between := 0.0			# for how long something slim has been standing between,
var _brushed := 0.0			# or a corner,
var _veiled := 0.0			# and for how long something that thins out
var _own: Array[RID] = []	# what does not stop the arm: they themselves and what they drive,
var _but: Array[RID] = []	# and with these what thins out
var _had := FAR				# how far it got a picture ago
var _round := 0.0			# how much it keeps clear of the shoulders
var _shops := 0.0			# for how much longer it stays down below the awnings,
var _low := 0.0				# and how far it has come down there: 0 not at all, 1 all the way
var _stood := INF			# the height of the view when they last stood on something,
var _perch := 0.0			# and for how long they have been standing on something higher than that,
var _off := Vector3.ZERO	# from where they have jumped off,
var _tilt := Vector3.UP		# and how the ground slopes there
var _sill := 0.0			# and how far above that it is kept, over what they jump over,
var _crest := 0.0			# and how far above it soon will be
var _rest := 0.0			# for how much longer the arm stays as short as it is,
var _in := 0.0				# how fast it has just been drawn in,
var _out := 0.0				# and how fast it may grow just now, in metres a second: it sets off gently
var _face := Vector3.ZERO	# what is being shown to this player,
var _facing := 0.0			# and for how much longer
var _swing := 0.0			# how fast the view is turning towards it
var _hub := Vector3.ZERO	# the middle of the roundabout they stand on,
var _still := 0.0			# and how far the view keeps to that instead of to them
var _more := 0.0			# how much longer than usual the arm is, for what they sit in. Whoever is thrown out of it has it drawn in and let out evenly,
var _soft := 0.0			# for so much longer
var _wreck: CollisionObject3D	# what they were thrown out of. It does not stop the arm: that glides past it, however it stands,
var _past_it := INF			# and gets so far just now


func _ready() -> void:
	top_level = true; physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; cam = Camera3D.new(); cam.near = 0.06; cam.far = 3000.0; cam.current = not second; cam.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam)
	var eye := CameraAttributesPractical.new(); eye.auto_exposure_enabled = true; eye.auto_exposure_scale = 0.33; eye.auto_exposure_speed = Quality.ADAPT; eye.auto_exposure_min_sensitivity = 70.0; eye.auto_exposure_max_sensitivity = 170.0; cam.attributes = eye; Quality.eyes.append(eye)
	_probe = SphereShape3D.new(); _probe.radius = 0.2; _tall = CapsuleShape3D.new(); _tall.radius = 0.2; _body.radius = 0.255; _foot.radius = 0.18


func _exit_tree() -> void: Quality.eyes.erase(cam.attributes)


func _unhandled_input(e: InputEvent) -> void:
	if target == null or Controls.mouse() != target.player: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _mouse += e.relative
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(zoom - 0.12, 0.55)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(zoom + 0.12, 1.9)


func snap() -> void: _focus = target.global_position + Vector3.UP * HIGH; yaw = target.heading + PI; pitch = -0.16; _arm = FAR; _over = 0.0; _idle = 9.0; _round = 0.0; _yaw = yaw; _turn = 0.0; _veer = 0.0; _far.clear(); _close = INF; _shops = 0.0; _low = 0.0; _stood = INF; _sill = 0.0; _crest = 0.0; _rest = 0.0; _in = 0.0; _out = 0.0; _still = 0.0; _between = 0.0; _brushed = 0.0; _veiled = 0.0
## Somebody is hurled away from one moment to the next, but the view sets off evenly behind them. Otherwise a quarter of the picture is a different one three times in a row.
func gently() -> void: _pace = 0.0
## Into a seat or out of one: neither the place nor the distance jumps.
func softly() -> void: _pace = 0.0; _soft = 2.5
func shake(k: float) -> void: _shake = minf(_shake + k, 1.0) if Save.state.settings.shake else 0.0
## At once, instead of travelling there from wherever it was.
func cut() -> void: _blend = 1.0
## Something is going on over there. For as long as this is called, the view turns towards it as far as it has to, and does not turn away from it.
func face(at: Vector3) -> void: _face = at; _facing = 0.15
func view(s: Dictionary) -> void: _last = cam.global_transform; _blend = 0.0; shot = s


func _process(dt: float) -> void:
	if target == null: return
	if is_instance_valid(film): cam.global_transform = film.global_transform; cam.fov = film.fov; _mouse = Vector2.ZERO; _idle = 9.0; _far.clear(); _close = INF; return
	_ours(); dt = minf(dt, 0.05); var s: Dictionary = Save.state.settings; var k: float = s.sensitivity; var flip := -1.0 if s.invert_y else 1.0; var t := target.get_global_transform_interpolated().origin; var v := target.velocity
	if not target.asleep and shot.is_empty():
		var l := Input.get_vector(target.act("look_left"), target.act("look_right"), target.act("look_up"), target.act("look_down"), 0.14); l = l * l.length(); yaw -= l.x * 3.1 * k * dt + _mouse.x * 0.0024 * k; pitch = clampf(pitch - (l.y * 2.1 * k * dt + _mouse.y * 0.0021 * k) * flip, -1.25, 0.72); _idle = 0.0 if l.length() > 0.02 or _mouse.length() > 0.5 else _idle + dt
		if Input.is_action_just_pressed(target.act("camera")): yaw = target.heading + PI; pitch = -0.16
	_mouse = Vector2.ZERO; var flat := Vector2(v.x, v.z)
	if _facing > 0.0:
		_facing -= dt; _idle = 0.0; var there := atan2(t.x - _face.x, t.z - _face.z)
		if absf(wrapf(there - yaw, -PI, PI)) > ASIDE: yaw = _yaw
		var off := wrapf(there - yaw, -PI, PI); var more := maxf(absf(off) - ASIDE, 0.0); _swing = move_toward(_swing, minf(more * 3.0, 0.8), dt * 2.0); yaw += signf(off) * minf(_swing * dt, more)		# it sets off gently and arrives gently
	else: _swing = 0.0
	var goes := target.aboard if target.state != Human.HELM else null; var dizzy := goes != null and goes.dizzy
	if goes and not dizzy: yaw += goes.spin * dt		# on a turning ship, the view turns with it. On a roundabout, houses, trees and sky would then race past, five times a second light and dark
	if dizzy: _hub = goes.global_position
	_still = move_toward(_still, 1.0 if dizzy else 0.0, dt * 1.5)
	if target.state in [Human.DRIVE, Human.HELM, Human.MOUNT, Human.BEHIND, Human.CITY_CAR] and shot.is_empty() and _idle > 0.45 and flat.length() > 1.5: var off := wrapf(target.heading + PI - yaw, -PI, PI); yaw += clampf(off, -1.3, 1.3) * smoothstep(0.45, 1.2, _idle) * minf(flat.length() / 8.0, 1.0) * 2.1 * dt; pitch = lerpf(pitch, -0.17 + clampf(v.y, -8.0, 4.0) * 0.010, 1.2 * dt)
	elif target.state == Human.OUT: if _idle > 0.5 and shot.is_empty(): pitch = lerpf(pitch, -0.32, 1.0 - exp(-dt * 1.4))		# thrown clear: it does not turn with every bounce, but looks down at them a little
	elif _idle > 0.9 and flat.length() > 1.2 and shot.is_empty() and target.state != Human.RIDE: yaw += _follow(yaw, v) * dt; pitch = lerpf(pitch, -0.20 - clampf(v.y, -9.0, 4.0) * -0.012, 0.6 * dt)
	elif target.state == Human.RIDE and _idle > 0.5: var off := wrapf(atan2(-v.x, -v.z) - yaw, -PI, PI); yaw += off * minf(3.0 * dt, 1.0); pitch = lerpf(pitch, -0.10, 2.0 * dt)
	var head := t + Vector3.UP * (HIGH if target.mount == null and target.state != Human.BEHIND else HIGH - 0.78 + maxf(target.perch().seat().y, 0.78)); var want := head + Vector3(v.x, 0, v.z) * 0.07; if target.state == Human.HELM and target.ship: want = target.ship.focus(); if target.tongue.state == Tongue.STUCK: want += (target.tongue.tip - want).limit_length(5.0) * 0.16
	if _still > 0.0: var hub := smoothstep(0.0, 1.0, _still); want.x = lerpf(want.x, _hub.x, hub); want.z = lerpf(want.z, _hub.z, hub)
	if target.state == Human.OUT and target.flight: want.y -= (HIGH - 0.60) * smoothstep(0.0, 1.0, target.flight.sink); head.y = want.y
	var down := _awnings(head, v, dt); want.y -= down; head.y -= down; _head = head
	if target.state == Human.HELICOPTER and target.helicopter: want = target.helicopter.global_position + Vector3.UP*2.0
	if target.state == Human.CITY_CAR and target.city_car: want = target.city_car.global_position + Vector3.UP*1.4
	want += target.rig.still_to_go()		# whoever has just hopped out of a seat is looked at where one sees them, not where they are going to stand
	if target.city_lift: _focus.y += t.y - _was		# up and down with the lift, not after it
	_was = t.y
	var from := _focus; var fast := 1.0 - exp(-dt * 16.0); _focus.x = lerpf(_focus.x, want.x, fast); _focus.z = lerpf(_focus.z, want.z, fast); _focus.y = lerpf(_focus.y, want.y, 1.0 - exp(-dt * (8.0 if target.is_on_floor() else 11.0)))
	var gentle := _pace < INF
	if gentle:
		_pace = move_toward(maxf(_pace, 0.0), v.length() + 15.0, 60.0 * dt)		# and never very much faster than whoever it follows, however far they were hurled. If they stop dead somewhere, it does not
		if from.distance_to(_focus) > _pace * dt: _focus = from.move_toward(_focus, _pace * dt)
		else: _pace = INF		# it has caught up
	if _focus.distance_to(want) > (9.0 if target.state != Human.HELM and not gentle else 40.0): _focus = want
	var tilt := maxf(pitch, lerpf(pitch, FLAT, _low)); var b := Basis.from_euler(Vector3(tilt, yaw, 0)); var more := 0.35 if target.state == Human.RIDE else 0.16 + flat.length() * 0.012 if target.state in [Human.DRIVE, Human.MOUNT, Human.BEHIND] else 4.6 if target.state == Human.HELM else 2.6 if target.state == Human.HELICOPTER else 0.68 if target.state == Human.CITY_CAR else 0.0
	if target.state == Human.OUT and target.flight: more = 0.42 if target.flight.stage == ThrownClear.FLY and target.flight.sink < 0.6 else -0.20 if target.flight.stage in [ThrownClear.FLY, ThrownClear.LIE, ThrownClear.FLOAT] else 0.0; _soft = 2.5
	if _soft > 0.0: _soft -= dt; more = lerpf(_more, more, 1.0 - exp(-dt * 2.0 * smoothstep(0.0, 0.8, target.flight.age if target.state == Human.OUT and target.flight else 2.5 - _soft)))		# it sets out gently
	_more = more; var len := FAR * zoom * (1.0 + clampf(-pitch - 0.3, 0.0, 0.8) * 0.25 + more); len = minf(len, lerpf(len, CLOSE, _low)); var dir := b * Vector3(0.10, 0.0, 1.0).normalized(); tilt = maxf(lerpf(tilt, pitch, 0.4), tilt - 0.3); b = Basis.from_euler(Vector3(tilt, yaw, 0))
	# Whatever is in the way stops the arm. A lift, whose bars and panes one can see through, only does so gently.
	var lift := MuseElevator.beside(t, len + 2.0) if target.state in [Human.WALK, Human.FLOP, Human.CITY_LIFT] else null; var in_there := lift != null and maxf(absf(t.x - lift._ground.x), absf(t.z - lift._ground.z)) < 1.95; var own := lift == null and target.state in [Human.WALK, Human.FLOP, Human.SWIM, Human.HOP, Human.DRIVE, Human.MOUNT, Human.OUT]
	if own and _focus.distance_to(head) > 0.02: var lead := _focus - head; var can := _free(head, lead, null, 0.0, 0.0); if can < lead.length() - 0.001: _focus = head + lead.normalized() * maxf(can - 0.03, 0.0)		# it looks a little ahead, but not into the wall somebody runs into: from in there the arm would go right through it
	var got := _free(_focus, dir * len, lift, 0.0, 0.0); var bare := _past(_focus, dir * len, got); _between = _between + dt if bare > got else 0.0
	if bare > minf(_arm, len) - 0.05: _brushed = 0.0		# nothing is in the way of an arm that only gets shorter by itself
	elif _brushes(dir, dt): _brushed += dt; bare = _arm
	var nearest := 0.05 if not in_there and target.state in [Human.WALK, Human.FLOP, Human.SWIM, Human.HOP, Human.OUT] else 0.7		# whoever is on foot thins out so close to the lens, so there is no need to go into the wall behind them for a look at them
	var free := maxf(bare - 0.03 if bare < 0.33 else bare, nearest); var room := lift.arm(target, _focus, dir, free, _arm, func(through: bool, way: float) -> float: return _free(_focus, dir * len, lift if through else null, way, nearest)) if lift else free
	# With the back against a rock or a wall there is no room at all. Then it goes up over the head and looks down in front of the feet: from inside a rock one sees nothing but rock.
	# Under a low roof it stays where it is: that close above the head one would see nothing but the head.
	# It sets off for up there as soon as it knows, so that it arrives evenly.
	var close := minf(bare, _close); var tight := 0.0; var least := minf(close, _arm); var above := own and _low < 0.5 and least < 1.6 and _free(_focus, dir * maxf(least - 0.03, 0.05) + Vector3.UP * OVER, null, 0.0, 0.0) > ROOM and not _slim(_focus + dir * (bare + 0.03))
	if above: tight = 1.0 - smoothstep(0.7, 1.3, close); if bare < 0.7: free = maxf(bare - 0.03, 0.05); room = free
	_over = lerpf(_over, tight, 1.0 - exp(-dt * (5.0 if tight > _over else 3.0))); if _over < 0.002: _over = 0.0
	var cut := _arm - free > 0.3 and bare < _had - 0.3; _had = bare; _arm = minf(_arm, free); _turn = lerpf(_turn, clampf(wrapf(yaw - _yaw, -PI, PI) / maxf(dt, 0.001), -2.5, 2.5), 1.0 - exp(-dt * 20.0)); _yaw = yaw
	var to := target.wish; var by := _steer.signed_angle_to(to, Vector3.UP) if _steer.length() > 0.3 and to.length() > 0.3 else 0.0; _veer = lerpf(_veer, clampf(by / maxf(dt, 0.001), -2.5, 2.5) if absf(by) < 0.2 else 0.0, 1.0 - exp(-dt * 20.0)); _steer = to
	var veil := _veil(dir * len, dt); free = minf(free, veil); room = minf(room, veil)
	if _wreck: var glide := _beside_wreck(dir * len, dt); free = minf(free, glide); room = minf(room, glide)
	var short := _arm
	if in_there: _arm = lerpf(_arm, room, 1.0 - exp(-dt * (5.0 if room > _arm else 4.0))); _far.clear(); _eyes.clear(); _close = INF		# in there, or beside it, the arm goes its own way
	else: _look_ahead(dir * len, v, room, free, bare, 0.05 if above else nearest, lift, dt)
	var at := _focus + dir * _arm
	# On its way up it goes round the head, never through it: an awning beside somebody who jumps can take the whole arm away in one frame, and then there was nothing but shirt to see. It only looks down as slowly as ever.
	_round = 1.0 if cut and above else move_toward(_round, 1.0 if above else 0.0, dt * 6.0); var up := maxf(_over, _round * ROUND * (1.0 - smoothstep(0.1, 1.6, _arm)) / OVER)
	if up <= 0.0: _lids.clear(); _lid = 1.0
	else:
		var way := dir * _arm + Vector3.UP * OVER * up; if _arm > short and (_reach(way) < way.length() or not target.is_on_floor() and _shelf(way, up)): _arm = short; _out = 0.0; way = dir * _arm + Vector3.UP * OVER * up		# from up there it must not grow into a ledge, nor over the cornice of a shop that somebody is just jumping past: it would have to come down through that
		_lid = minf(_above(way, dt), _reach(way) / way.length())		# under a ledge it goes up less, but stays as far away: any closer it would be in the head
		way = dir * _arm + Vector3.UP * OVER * up * _lid; at = _focus + way.limit_length(_reach(way))
		b = Basis.from_euler(Vector3(clampf(tilt - 0.78 * _over, -1.35, 0.72), yaw, 0))
	var bow := at.y; var ground := target.world.terrain.height_at(at.x, at.z) + 0.25; at.y = maxf(at.y, ground); if Unplace.holds(target.global_position): at.y = maxf(at.y, target.world.bed(at) + 0.25)
	if target.global_position.y > Belly.LOW: at.y = maxf(at.y, target.world.surface(at) + 0.35)		# in there, even when somebody goes right under
	_shake = maxf(_shake - dt * 1.9, 0.0); var w := Time.get_ticks_msec() * 0.001; var j := Vector3(sin(w * 47.0), sin(w * 53.0 + 1.0), 0) * _shake * _shake * 0.05
	var now := Transform3D(b, at + b * j); if at.y > bow + 0.01 and _over < 0.3 and (target.global_position.y < Belly.LOW or Unplace.holds(target.global_position)): now.basis = now.looking_at(_focus, Vector3.UP).basis.slerp(b, _over / 0.3)
	var fov: float = s.fov + smoothstep(6.0, 17.0, v.length()) * 11.0
	if target.state == Human.SLIDE and target.slide: now = target.slide.eye(); fov = s.fov + 16.0; yaw = target.heading + PI; pitch = -0.16; _focus = want
	if not shot.is_empty(): now = Transform3D(Basis(), shot.from).looking_at(shot.to, Vector3.UP); fov = shot.fov
	if _blend < 1.0: _blend = minf(_blend + dt * 1.15, 1.0); var e := _blend * _blend * (3.0 - 2.0 * _blend); now = _last.interpolate_with(now, e)
	cam.global_transform = now; cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-dt * 5.0))


## The arm draws in evenly, so that it is short enough when the next thing comes in between, the way a sound desk catches a loud note: it knows a moment before.
## The moments it looks at stay where they are and come closer, however many pictures there are in a second. So each is looked at again with every picture, and only what two of them agree about counts: a single wrong guess took two metres off the arm.
func _look_ahead(move: Vector3, v: Vector3, room: float, free: float, bare: float, least: float, lift: MuseElevator, dt: float) -> void:
	_beat = dt; _next -= dt; if target.is_on_floor(): _off = target.global_position; _tilt = target.get_floor_normal()
	while _next < dt * 0.5:
		_next += PART; if _far.size(): _far.pop_front()
		if _lids.size(): _lids.pop_front()
	var jumping := target.state in [Human.WALK, Human.FLOP, Human.OUT] and not target.is_on_floor(); _walks(v); _eyes.clear(); _sides.clear()
	_close = INF; var plan := minf(room, free); var arm := minf(_arm, free); if room < arm: arm = lerpf(arm, room, 1.0 - exp(-dt * 4.0))		# whatever nobody saw coming, like a car that drives past, takes the arm away at once
	var clear := bare
	for k in PARTS:
		var to := _coming(move, v, k, lift, jumping); var before := _far[k] if k < _far.size() else to; if k < _far.size(): _far[k] = to
		else: _far.append(to)
		to = maxf(to, before); if k < 3 and not _post: _close = minf(_close, to)
		var early := 0.5
		if to < _arm - 0.3 and to < clear - 0.3 and _ways.size():		# it begins some time after the moment before, and here is when, to a hundredth of a second: two pictures too late were half a metre
			var a := 0.0; var b := 1.0
			for again in 3:
				if _amid(move, k, (a + b) * 0.5, lift) < (to + clear) * 0.5: b = (a + b) * 0.5
				else: a = (a + b) * 0.5
			early = 1.0 - (a + b) * 0.5
		clear = to; to = maxf(to, least); plan = minf(plan, to); if to >= _arm: continue
		var left := maxf(_next + PART * (k - early), dt); var root := lerpf(sqrt(_arm), sqrt(to), dt / left); var fast := minf(RUSH, _arm * GROW); if left > SOON: fast = minf(fast, _in + SET_OFF * dt)
		arm = minf(arm, maxf(root * root, _arm - minf(fast * dt, STEP)))		# just in time for each of them, and ever more slowly the closer it is to the body, which fills the picture there
	_in = maxf(_arm - arm, 0.0) / dt
	_rest = maxf(_rest - dt, 0.0)
	_out = minf(_out + 60.0 * dt, 13.0) if arm >= _arm and plan > _arm + 0.01 else 0.0
	if arm < _arm: _rest = (0.5 if arm > 1.2 else 0.15) if _arm - arm > 0.6 * dt else _rest; _arm = arm
	elif _low < 0.5: _arm += minf((plan - _arm) * (1.0 - exp(-dt * 10.0)), _out * dt)
	elif _rest <= 0.0: _arm = minf(_arm + (2.0 if _arm > 1.2 else 4.0) * dt, plan)		# from one post of a shop to the next it stays where it is, instead of going out and in again


## How far it gets on its way up there. Past something slim it gets all the way, and past a corner that somebody only brushes.
func _reach(way: Vector3) -> float: var got := _free(_focus, way, null, 0.0, 0.0); return way.length() if _past(_focus, way, got) > got or _brushed > 0.0 and got < way.length() and _open(_focus + way) else got


## How much of the way up over the head it may use. That is taken away as evenly as the arm, before somebody who falls comes under a ledge with it, and given back within a quarter of a second.
func _above(way: Vector3, dt: float) -> float:
	var lid := minf(_lid + 4.0 * dt, 1.0)
	for k in _eyes.size():
		var to := _free(_eyes[k], way.rotated(Vector3.UP, _sides[k]), null, 0.0, 0.0) / way.length(); var before := _lids[k] if k < _lids.size() else to; if k < _lids.size(): _lids[k] = to
		else: _lids.append(to)
		to = maxf(to, before); if to < _lid: lid = minf(lid, lerpf(_lid, to, minf(dt / maxf(_next + PART * (k - 1), PART), 1.0)))
	return lid


## Whether something is right underneath the raised view, further up than the feet of whoever it looks at.
func _shelf(way: Vector3, up: float) -> bool: var down := OVER * up + 0.5; return _free(_focus + way, Vector3.DOWN * down, null, 0.0, 0.0) < down - 0.01


## Beside the awnings of the city the view stays down, close and flat, and does not go up when somebody jumps. It used to, right into the cloth: that took the arm away and gave it back with every jump, and in between one looked into one's own head.
## Says how much lower than the head the view is to be now. It goes under nothing that somebody is just jumping over: above a car, or on top of an awning, it stays above that.
func _awnings(head: Vector3, v: Vector3, dt: float) -> float:
	var walks := target.state in [Human.WALK, Human.FLOP] and shot.is_empty(); var up := target.is_on_floor() and head.y > _stood + 0.4; _perch = _perch + dt if up else 0.0
	if target.is_on_floor() and (not up or _perch > 0.15) or _stood == INF or not walks: _stood = head.y		# whoever only bounces off somebody's head, or off the edge of an awning, does not stand up there
	if walks:
		_eaves.size = Vector3(7.0, 3.0, 7.0); _ask.shape = _eaves; _ask.motion = Vector3.ZERO; _ask.collision_mask = EAVES; _ask.exclude = []; _ask.transform = Transform3D(Basis(), Vector3(head.x + v.x * 0.35, minf(_stood, head.y) + 1.6, head.z + v.z * 0.35))
		if target.get_world_3d().direct_space_state.intersect_shape(_ask, 1).size(): _shops = STAY
	else: _shops = 0.0
	_shops = maxf(_shops - dt, 0.0); _low = move_toward(_low, 1.0 if _shops > 0.0 else 0.0, dt * 2.5); if _low <= 0.0 or not walks: _sill = 0.0; _crest = 0.0; return 0.0
	var to := maxf(minf(head.y, _stood), head.y - 2.8); if head.y - to < 0.02: _sill = 0.0; _crest = 0.0; return 0.0
	var over := 0.0; var on := _line(head, Vector3(head.x, to, head.z), _own); if not on.is_empty(): over = on.position.y + 0.3 - to
	for k in _spots.size():		# nor what they will be above in a moment, a car or a crate: so it is up there in time, and evenly. It goes no higher for that than the hems hang. Above the cloth it only gets with those who come down on it, for most of those who fly towards it bounce off
		var p := _spots[k]; var t := _next + PART * k; on = _line(Vector3(p.x, head.y, p.z), Vector3(p.x, to, p.z), _own); if on.is_empty() or (on.collider as CollisionObject3D).collision_layer & EAVES and target.global_position.y + v.y * t - target.gravity() * 0.5 * t * t < on.position.y - 0.05: continue
		over = maxf(over, minf(on.position.y + 0.3 - to, HEM))
	_crest = over; _sill = move_toward(_sill, over, dt * 6.0); return head.y - _below(head.y, 0.0)


## How high the view wants to be in so many seconds, when the head is up there by then.
func _below(head: float, t: float) -> float:
	var low := smoothstep(0.0, 1.0, move_toward(_low, 1.0 if _shops > t else 0.0, t * 2.5)); if low <= 0.0: return head
	var to := maxf(minf(head, _stood), head - 2.8); return lerpf(head, clampf(to + move_toward(_sill, _crest, t * 6.0), to, head), low)


## How fast the view comes round behind somebody who goes that way, if it is left alone.
func _follow(from: float, go: Vector3) -> float: return sin(atan2(-go.x, -go.z) - from) * (0.35 + 0.65 * smoothstep(0.9, 2.2, _idle)) * minf(Vector2(go.x, go.z).length() / 6.0, 1.4) * 1.25


## Where the view of somebody on foot will have got to at each of these moments: they turn to where they steer, slide along the wall they rub against, and are round its corner as soon as that ends.
## Their speed alone does not tell. Whoever slid along a shop up to its corner was round it before anybody had seen that coming, and the arm lost two metres and a half in one picture.
func _walks(v: Vector3) -> void:
	_spots.clear(); _ways.clear(); _bends.clear(); if target.state != Human.WALK or target.aboard: return
	var bend := 0.0; var at := target.global_position + Vector3.UP * 1.2; var go := Vector3(v.x, 0, v.z); var from := Vector3(_focus.x, 0, _focus.z); var view := from; var space := target.get_world_3d().direct_space_state
	var to := target.wish * (Human.SPEED_RUN if target.running else Human.SPEED_WALK); var grip := 46.0 if target.is_on_floor() else 13.0
	_ask.shape = _body; _ask.collision_mask = 1 | 16; _ask.exclude = [target.get_rid()]
	for i in PARTS:
		var h := PART if i > 0 else _next; var t := _next + PART * i - h * 0.5; go = go.move_toward(to.rotated(Vector3.UP, _veer * t), grip * h); var way := go * h
		for again in 2:
			_ask.transform = Transform3D(Basis(), at); _ask.motion = way; var r := space.cast_motion(_ask); if r.is_empty() or r[1] >= 1.0: at += way; break
			_ask.transform = Transform3D(Basis(), at + way * r[1]); _ask.motion = Vector3.ZERO; var hit := space.get_rest_info(_ask); at += way * r[0]; if hit.is_empty(): break
			var n := Vector3(hit.normal.x, 0, hit.normal.z).normalized(); go -= n * minf(go.dot(n), 0.0); way *= 1.0 - r[0]; way -= n * minf(way.dot(n), 0.0)
		view = view.lerp(Vector3(at.x, 0, at.z) + go * 0.07, 1.0 - exp(-h * 16.0)); _spots.append(at); _ways.append(view - from)
		bend += (_follow(yaw + bend, go) if _idle > 0.9 and go.length() > 1.2 else _turn) * h; _bends.append(bend)


## How far the arm will get at one of these moments, if everybody goes on as they do. The way bends as the view turns, for one runs and drives where one looks.
func _coming(move: Vector3, v: Vector3, part: int, lift: MuseElevator, jumping: bool) -> float:
	var t := _next + PART * part; var way := (v * t).rotated(Vector3.UP, _turn * t * 0.5) if _ways.is_empty() else _ways[part]; var body: CharacterBody3D = target.city_car if target.city_car else target.pillion.host if target.state == Human.BEHIND and is_instance_valid(target.pillion.host) else target
	var rise := 0.0
	if body.is_on_floor():		# up a ramp, and down again, and after them on to whatever they have just landed on
		var n := body.get_floor_normal(); rise = -(way.x * n.x + way.z * n.z) / maxf(n.y, 0.5)
		if _ways.size(): rise = _ground(_spots[part], maxf(rise, 0.0), absf(rise)) if n.y < 0.98 else 0.0; way.y = rise + (_head.y - _focus.y) * (1.0 - exp(-t * 8.0))
		else: way.y = rise
	else:		# whoever comes down ends up standing on the ground there, or on top of the water
		var there := _focus + Vector3(way.x, 0, way.z); var lands := target.world.surface(there) + 0.5; var down := there + Vector3.DOWN * (HIGH + maxf(-way.y, 0.0))
		if jumping: var more := maxf(v.y, 0.0); var spot := there if _spots.is_empty() else _spots[part]; var soil := _soil(spot); lands = maxf(lands, target.global_position.y + HIGH + _ground(spot, maxf(minf(more * more / (2.0 * target.gravity()) - 0.12, 0.0), maxf(_ramp(spot), soil)), maxf(target.gravity() * 0.5 * t * t - v.y * t, 0.0), soil))		# whatever ends higher than a hand above the feet, and they get no higher, is nothing to stand on, but something to slide down on
		else: var ground := _line(there, down, _own); if not ground.is_empty(): lands = maxf(lands, ground.position.y + HIGH)
		way.y = _leap(v.y, t, lands) if jumping else maxf(way.y, minf(lands - _focus.y, 0.0))
		rise = _rise if jumping else way.y
	var from := _focus + way.limit_length(maxf(_free(_focus, way, null, 0.0, 0.0) - 0.05, 0.0)) if _ways.is_empty() else _there(way, _spots[part], rise)
	var side := _turn * t if _ways.is_empty() else _bends[part]; _eyes.append(from); _sides.append(side); var turned := move.rotated(Vector3.UP, side); var got := _free(from, turned, lift, 0.0, 0.0); var far := _past(from, turned, got, t); _post = far < 1.3 and _slim(from + turned.normalized() * (got + 0.03)); return far - 0.03


## And how far somewhere between that and the moment before, from between the two places it has just looked from.
func _amid(move: Vector3, part: int, x: float, lift: MuseElevator) -> float:
	var from := _eyes[part - 1] if part > 0 else _focus; var side := lerpf(_sides[part - 1] if part > 0 else 0.0, _sides[part], x); return _free(from.lerp(_eyes[part], x), move.rotated(Vector3.UP, side), lift, 0.0, 0.0) - 0.03


## How much further up or down than now somebody on foot stands there, looking from so far up to so far down. On the edge of something they stand as long as it is well under them, from a ledge they only brush they slide off, and through the hoods of the shops they fall.
func _ground(at: Vector3, up: float, down: float, none := 0.0) -> float:
	var from := up + 0.4; var way := from + down + 0.1 - _foot.radius; _ask.shape = _foot; _ask.collision_mask = 1; _ask.exclude = _own; _ask.transform = Transform3D(Basis(), Vector3(at.x, target.global_position.y + from, at.z)); _ask.motion = Vector3.DOWN * way
	var r := target.get_world_3d().direct_space_state.cast_motion(_ask); return none if r.is_empty() or r[0] >= 1.0 or r[0] <= 0.0 else from - way * r[0] - _foot.radius


## How much higher than the feet of somebody in the air a hillside is over there, and how much higher the ramp they have just jumped off from, if it goes on like that. A look down from the height of their feet begins within it and finds nothing: they seemed to fall two metres into the hill, and with every other jump the arm was gone.
func _soil(at: Vector3) -> float: var feet := target.global_position; var land := target.world.terrain; return land.height_at(at.x, at.z) - feet.y if feet.y > land.height_at(feet.x, feet.z) - 0.5 else -INF


func _ramp(at: Vector3) -> float: var way := at - _off; return _off.y - (way.x * _tilt.x + way.z * _tilt.z) / maxf(_tilt.y, 0.5) - target.global_position.y if _tilt.y < 0.999 and way.length() < JUMP else -INF


## From where the view will look then: beside the head of somebody who has walked there, and not on the straight way from here, for that may lead through the corner they go round.
func _there(way: Vector3, spot: Vector3, rise: float) -> Vector3:
	var head := Vector3(spot.x, _head.y + rise, spot.z); var lead := _focus + way - head
	return head + lead.limit_length(maxf(_free(head, lead, null, 0.0, 0.0) - 0.03, 0.0)) if lead.length() > 0.02 else head


## How much further up or down the view is `t` seconds from now, when somebody is in the air. It follows the head a little late, and whoever hits an awning with it comes down again at once: as if they flew on through it,
## the arm drew in for something that never came in between. Beside the shops it only goes as high as _awnings() lets it, until they land.
func _leap(up: float, t: float, lands: float) -> float:
	var head := target.global_position + Vector3.UP * HIGH; var y := _was + HIGH; var most := head.y + (_free(head, Vector3.UP * up * t, null, 0.0, 0.0) if up > 0.0 else 0.0); var at := _focus.y; var want := _head.y; var d := t / 5.0; var late := clampf(0.5 + 0.5 * _beat / maxf(d, 0.001), 0.5, 1.0); lands = minf(lands, y)
	for i in 5:
		var before := want; var g := target.gravity(); var over := y + (up - g * d * 0.5) * d - most
		if over > 0.0 and up > 0.0: var falls := d - (up - sqrt(maxf(up * up - 2.0 * g * maxf(most - y, 0.0), 0.0))) / g; y = most - g * falls * falls * 0.5; up = -g * falls		# down again from the moment of the bump
		else: y += (up - g * d * 0.5) * d; up -= g * d
		y = maxf(y, lands); want = _below(y, d * (i + 1))
		at = lerpf(at, lerpf(before, want, late), 1.0 - exp(-d * 11.0))		# after where the head is in the middle of the step and half a picture later, as it really does: with these longer steps it would be up there too soon, and under a low roof there is no room for the arm
	_rise = want - _head.y; return at - _focus.y


## Something slim may stand between for a moment, as long as it covers only a small part of the picture: a lamp, a tree, a column that somebody runs past.
## The camera stays where it is, if there is really nothing else in between, and it does not touch anything itself. `got` is how far the arm gets in front of it.
## What is still to come has to keep farther from the lens than what is there. Otherwise it is let through, and a picture later it is not.
func _past(from: Vector3, move: Vector3, got: float, soon := 0.0) -> float:
	var len := move.length(); var eye := minf(_arm, len); if eye < got + 0.5 or _between > 0.0 and _between + soon > MOMENT: return got
	var way := move / len; var wide := _width(from + way * (got + 0.03)); if wide > WIDE or eye - got < wide * (2.5 if soon > 0.0 else 1.8) + 0.2: return got
	var a := _line(from, from + way * eye); var b := _line(from + way * eye, from); if a.is_empty() != b.is_empty() or not a.is_empty() and (a.rid != b.rid or a.shape != b.shape): return got
	var behind := maxf(got + wide, from.distance_to(b.position) if not b.is_empty() else 0.0) + 0.25; if behind >= eye: return got
	_at(from + way * behind); _ask.motion = way * (eye - behind); var r := target.get_world_3d().direct_space_state.cast_motion(_ask); return got if r.is_empty() or r[0] <= 0.0 else behind + (eye - behind) * r[0]		# and behind it up to whatever is next


## Whoever runs round a house has its corner between them and their camera for a picture or two, and then not. If it is gone again at the very next moment, and the camera stands free itself, it stays where it is.
## It used to jump forward by four metres for one single picture, and took half a second to get back.
func _brushes(dir: Vector3, dt: float) -> bool:
	var then := 1 if _next < dt * 1.5 else 0; if _far.size() <= then or _far[then] < _arm - 0.1 or _brushed + dt > BRUSH: return false		# the first of them that is still to come after this picture
	return _open(_focus + dir * _arm)
func _open(p: Vector3) -> bool: _at(p); return target.get_world_3d().direct_space_state.intersect_shape(_ask, 1).is_empty()


## How far the arm may reach out because of what thins out right in front of a lens: through it, for a moment. Nobody sees it that close, so it never has to jump over it.
## If somebody stays behind it, the view comes past it to them, at a run. And whoever is in front of it already stays there.
func _veil(move: Vector3, dt: float) -> float:
	_ask.shape = _probe; _ask.transform = Transform3D(Basis(), _focus); _ask.motion = move; _ask.collision_mask = THINS; _ask.exclude = []
	var r := target.get_world_3d().direct_space_state.cast_motion(_ask); var got := move.length() * r[0] if r.size() and r[0] < 1.0 else INF
	_veiled = _veiled + dt if got < _arm - 0.1 else 0.0; if _arm < got + 0.3: return maxf(got, 0.3)
	return maxf(got, _arm - 9.0 * dt) if _veiled > MOMENT else INF


## How wide it is what stops the arm there, if it stands by itself: a post, a trunk, a column.
func _width(at: Vector3) -> float:
	_at(at); var r := target.get_world_3d().direct_space_state.get_rest_info(_ask); if r.is_empty() or PhysicsServer3D.body_get_collision_layer(r.rid) & EAVES: return INF		# cloth is no post, however small the hood
	var s := PhysicsServer3D.body_get_shape(r.rid, r.shape); var d = PhysicsServer3D.shape_get_data(s); var size := Vector3.INF
	match PhysicsServer3D.shape_get_type(s):
		PhysicsServer3D.SHAPE_CYLINDER: return d.radius * 2.0
		PhysicsServer3D.SHAPE_BOX: size = d * 2.0
		PhysicsServer3D.SHAPE_CONVEX_POLYGON:
			var box := AABB(d[0], Vector3.ZERO); for p: Vector3 in d: box = box.expand(p)
			size = box.size
	return maxf(minf(size.x, size.y), minf(maxf(size.x, size.y), size.z))		# the middle one of the three


func _line(from: Vector3, to: Vector3, but := _but) -> Dictionary: return target.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1 | SCREENS, but))
func _at(p: Vector3) -> void: _ask.shape = _probe; _ask.transform = Transform3D(Basis(), p); _ask.motion = Vector3.ZERO; _ask.collision_mask = 1 | SCREENS; _ask.exclude = _but


## Found once for every picture.
func _ours() -> void:
	_own = [target.get_rid()]; if target.state == Human.HELM and target.ship: _own.append(target.ship.get_rid())
	if target.city_car: _own.append(target.city_car.get_rid())
	if target.state == Human.OUT and target.flight and is_instance_valid(target.flight.out_of) and _wreck != target.flight.out_of: _wreck = target.flight.out_of; _past_it = INF
	if _wreck and not is_instance_valid(_wreck): _wreck = null
	if _wreck: _own.append(_wreck.get_rid())
	_but = _own + DressCells.slims(target.global_position, 12.0)


## How far the arm may reach, for what they were thrown out of. It stood round the view a moment ago, so it cannot stop the arm all at once, as a wall does: if it is in between, the view comes past it at a run. Once it is not, it is a car like any other.
func _beside_wreck(move: Vector3, dt: float) -> float:
	var box := (AABB(Vector3(-1.15, 0.0, -2.6), Vector3(2.3, 1.75, 5.2)) if _wreck is MuseRoadCar else AABB(Vector3(-1.5, 0.0, -3.9), Vector3(3.0, 3.1, 7.8))).grow(0.25); var there := _wreck.global_transform.affine_inverse(); var from := there * _focus; var within := box.has_point(from)
	var hit: Variant = null if within else box.intersects_segment(from, there * (_focus + move))
	if hit == null: _past_it = INF; if target.state != Human.OUT and not within: _wreck = null
	if hit == null: return INF
	_past_it = move_toward(minf(_past_it, maxf(_arm, 0.5)), maxf(from.distance_to(hit) - 0.1, 0.5), dt * 7.0); return _past_it


## Whether it is only a tree or a post that stops the arm there. Those have no inside that one could see, and further up a tree has boughs.
func _slim(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = _probe; q.transform.origin = at; q.collision_mask = 1 | SCREENS; q.exclude = _but; var r := target.get_world_3d().direct_space_state.get_rest_info(q); if r.is_empty(): return false
	var s := PhysicsServer3D.body_get_shape(r.rid, r.shape); return PhysicsServer3D.shape_get_type(s) == PhysicsServer3D.SHAPE_CYLINDER and float(PhysicsServer3D.shape_get_data(s).radius) < 0.8


## How far the arm gets. Through a lift, if one is given, and at every height between here and `way` metres further up or down.
func _free(from: Vector3, move: Vector3, through: MuseElevator = null, way := 0.0, least := 0.7) -> float:
	_at(from); _ask.motion = move
	if absf(way) > 0.05: _tall.height = absf(way) + 0.4; _ask.shape = _tall; _ask.transform.origin.y += way * 0.5
	if through:
		var own := _but.duplicate(); own.append_array(through.solids); if way != 0.0: own.append(through.plates.get_rid())		# the cabin goes along
		_ask.exclude = own		# set in one go: "exclude" hands out a copy, so nothing appended to it ever counted
	var r := target.get_world_3d().direct_space_state.cast_motion(_ask)
	return maxf(move.length() * (r[0] if r.size() else 1.0), least)
