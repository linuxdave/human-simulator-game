class_name CameraRig extends Node3D
## Third-person camera: free to look with the mouse or right stick, drifts round behind the Human when left alone, and never goes through walls.

const FAR := 4.3
const HIGH := 1.42
const SCREENS := 32			# a collision layer that only stops cameras: for what is drawn, but can be walked through
const OVER := 1.5			# how far it goes up over the head where there is no room behind it
const ROOM := 0.55			# and the least it has to get up there to be worth it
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
var _probe: SphereShape3D
var _tall: CapsuleShape3D
var _was := 0.0
var _blend := 1.0
var _last := Transform3D()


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


func snap() -> void: _focus = target.global_position + Vector3.UP * HIGH; yaw = target.heading + PI; pitch = -0.16; _arm = FAR; _over = 0.0; _idle = 9.0
func shake(k: float) -> void: _shake = minf(_shake + k, 1.0) if Save.state.settings.shake else 0.0
## At once, instead of travelling there from wherever it was.
func cut() -> void: _blend = 1.0
func view(s: Dictionary) -> void: _last = cam.global_transform; _blend = 0.0; shot = s


func _process(dt: float) -> void:
	if target == null: return
	if is_instance_valid(film): cam.global_transform = film.global_transform; cam.fov = film.fov; _mouse = Vector2.ZERO; _idle = 9.0; return
	dt = minf(dt, 0.05); var s: Dictionary = Save.state.settings; var k: float = s.sensitivity; var flip := -1.0 if s.invert_y else 1.0; var t := target.get_global_transform_interpolated().origin; var v := target.velocity
	if not target.asleep and shot.is_empty():
		var l := Input.get_vector(target.act("look_left"), target.act("look_right"), target.act("look_up"), target.act("look_down"), 0.14); l = l * l.length(); yaw -= l.x * 3.1 * k * dt + _mouse.x * 0.0024 * k; pitch = clampf(pitch - (l.y * 2.1 * k * dt + _mouse.y * 0.0021 * k) * flip, -1.25, 0.72); _idle = 0.0 if l.length() > 0.02 or _mouse.length() > 0.5 else _idle + dt
		if Input.is_action_just_pressed(target.act("camera")): yaw = target.heading + PI; pitch = -0.16
	_mouse = Vector2.ZERO; var flat := Vector2(v.x, v.z)
	if target.aboard and target.state != Human.HELM: yaw += target.aboard.spin * dt		# on a turning ship, the view turns with it
	if target.state in [Human.DRIVE, Human.HELM, Human.MOUNT, Human.BEHIND, Human.CITY_CAR] and shot.is_empty() and _idle > 0.45 and flat.length() > 1.5: var off := wrapf(target.heading + PI - yaw, -PI, PI); yaw += clampf(off, -1.3, 1.3) * smoothstep(0.45, 1.2, _idle) * minf(flat.length() / 8.0, 1.0) * 2.1 * dt; pitch = lerpf(pitch, -0.17 + clampf(v.y, -8.0, 4.0) * 0.010, 1.2 * dt)
	elif _idle > 0.9 and flat.length() > 1.2 and shot.is_empty() and target.state != Human.RIDE: var off := wrapf(atan2(-v.x, -v.z) - yaw, -PI, PI); yaw += sin(off) * (0.35 + 0.65 * smoothstep(0.9, 2.2, _idle)) * minf(flat.length() / 6.0, 1.4) * 1.25 * dt; pitch = lerpf(pitch, -0.20 - clampf(v.y, -9.0, 4.0) * -0.012, 0.6 * dt)
	elif target.state == Human.RIDE and _idle > 0.5: var off := wrapf(atan2(-v.x, -v.z) - yaw, -PI, PI); yaw += off * minf(3.0 * dt, 1.0); pitch = lerpf(pitch, -0.10, 2.0 * dt)
	var head := t + Vector3.UP * (HIGH if target.mount == null and target.state != Human.BEHIND else HIGH - 0.78 + maxf(target.perch().seat().y, 0.78)); var want := head + Vector3(v.x, 0, v.z) * 0.07; if target.state == Human.HELM and target.ship: want = target.ship.focus(); if target.tongue.state == Tongue.STUCK: want += (target.tongue.tip - want).limit_length(5.0) * 0.16
	if target.state == Human.HELICOPTER and target.helicopter: want = target.helicopter.global_position + Vector3.UP*2.0
	if target.state == Human.CITY_CAR and target.city_car: want = target.city_car.global_position + Vector3.UP*1.4
	if target.city_lift: _focus.y += t.y - _was		# up and down with the lift, not after it
	_was = t.y
	var fast := 1.0 - exp(-dt * 16.0); _focus.x = lerpf(_focus.x, want.x, fast); _focus.z = lerpf(_focus.z, want.z, fast); _focus.y = lerpf(_focus.y, want.y, 1.0 - exp(-dt * (8.0 if target.is_on_floor() else 11.0)))
	if _focus.distance_to(want) > (9.0 if target.state != Human.HELM else 40.0): _focus = want
	var b := Basis.from_euler(Vector3(pitch, yaw, 0)); var len := FAR * zoom * (1.0 + clampf(-pitch - 0.3, 0.0, 0.8) * 0.25 + (0.35 if target.state == Human.RIDE else 0.16 + flat.length() * 0.012 if target.state in [Human.DRIVE, Human.MOUNT, Human.BEHIND] else 4.6 if target.state == Human.HELM else 2.6 if target.state == Human.HELICOPTER else 0.68 if target.state == Human.CITY_CAR else 0.0)); var dir := b * Vector3(0.10, 0.0, 1.0).normalized()
	# Whatever is in the way stops the arm at once. A lift, whose bars and panes one can see through, only does so gently.
	var lift := MuseElevator.beside(t, len + 2.0) if target.state in [Human.WALK, Human.FLOP, Human.CITY_LIFT] else null; var own := lift == null and target.state in [Human.WALK, Human.FLOP, Human.SWIM, Human.HOP, Human.DRIVE, Human.MOUNT]
	if own and _focus.distance_to(head) > 0.02: var lead := _focus - head; var can := _free(head, lead, null, 0.0, 0.0); if can < lead.length() - 0.001: _focus = head + lead.normalized() * maxf(can - 0.03, 0.0)		# it looks a little ahead, but not into the wall somebody runs into: from in there the arm would go right through it
	var bare := _free(_focus, dir * len, lift, 0.0, 0.0); var free := maxf(bare, 0.7); var room := lift.arm(target, _focus, dir, free, _arm, func(through: bool, way: float) -> float: return _free(_focus, dir * len, lift if through else null, way)) if lift else free
	# With the back against a rock or a wall there is no room at all. Then it goes up over the head and looks down in front of the feet: from inside a rock one sees nothing but rock.
	# Under a low roof it stays where it is: that close above the head one would see nothing but the head.
	var tight := 0.0
	if own and bare < 1.3 and _free(_focus, dir * maxf(bare - 0.03, 0.05) + Vector3.UP * OVER, null, 0.0, 0.0) > ROOM and not _slim(_focus + dir * (bare + 0.03)): tight = 1.0 - smoothstep(0.7, 1.3, bare); if bare < 0.7: free = maxf(bare - 0.03, 0.05); room = free
	_over = lerpf(_over, tight, 1.0 - exp(-dt * (5.0 if tight > _over else 3.0))); if _over < 0.002: _over = 0.0
	_arm = minf(_arm, free); _arm = lerpf(_arm, room, 1.0 - exp(-dt * (5.0 if room > _arm else 4.0))); var at := _focus + dir * _arm
	if _over > 0.0: var way := dir * _arm + Vector3.UP * OVER * _over; at = _focus + way.normalized() * _free(_focus, way, null, 0.0, 0.0); b = Basis.from_euler(Vector3(clampf(pitch - 0.78 * _over, -1.35, 0.72), yaw, 0))
	var bow := at.y; var ground := target.world.terrain.height_at(at.x, at.z) + 0.25; at.y = maxf(at.y, ground); if target.global_position.y > Belly.LOW: at.y = maxf(at.y, target.world.surface(at) + 0.35)		# in there, even when somebody goes right under
	_shake = maxf(_shake - dt * 1.9, 0.0); var w := Time.get_ticks_msec() * 0.001; var j := Vector3(sin(w * 47.0), sin(w * 53.0 + 1.0), 0) * _shake * _shake * 0.05
	var now := Transform3D(b, at + b * j); if at.y > bow + 0.01 and _over < 0.3 and target.global_position.y < Belly.LOW: now.basis = now.looking_at(_focus, Vector3.UP).basis.slerp(b, _over / 0.3)
	var fov: float = s.fov + smoothstep(6.0, 17.0, v.length()) * 11.0
	if target.state == Human.SLIDE and target.slide: now = target.slide.eye(); fov = s.fov + 16.0; yaw = target.heading + PI; pitch = -0.16; _focus = want
	if not shot.is_empty(): now = Transform3D(Basis(), shot.from).looking_at(shot.to, Vector3.UP); fov = shot.fov
	if _blend < 1.0: _blend = minf(_blend + dt * 1.15, 1.0); var e := _blend * _blend * (3.0 - 2.0 * _blend); now = _last.interpolate_with(now, e)
	cam.global_transform = now; cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-dt * 5.0))


## Whether it is only a tree or a post that stops the arm there. Those have no inside that one could see, and further up a tree has boughs.
func _slim(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = _probe; q.transform.origin = at; q.collision_mask = 1 | SCREENS; q.exclude = [target.get_rid()]; var r := target.get_world_3d().direct_space_state.get_rest_info(q); if r.is_empty(): return false
	var s := PhysicsServer3D.body_get_shape(r.rid, r.shape); return PhysicsServer3D.shape_get_type(s) == PhysicsServer3D.SHAPE_CYLINDER and float(PhysicsServer3D.shape_get_data(s).radius) < 0.8


## How far the arm gets. Through a lift, if one is given, and at every height between here and `way` metres further up or down.
func _free(from: Vector3, move: Vector3, through: MuseElevator = null, way := 0.0, least := 0.7) -> float:
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = _probe; q.transform = Transform3D(Basis(), from); q.motion = move; q.collision_mask = 1 | SCREENS
	if absf(way) > 0.05: _tall.height = absf(way) + 0.4; q.shape = _tall; q.transform.origin.y += way * 0.5
	var own: Array[RID] = [target.get_rid()]; if target.state == Human.HELM and target.ship: own.append(target.ship.get_rid())
	if target.city_car: own.append(target.city_car.get_rid())
	if through: own.append_array(through.solids); if way != 0.0: own.append(through.plates.get_rid())		# the cabin goes along
	q.exclude = own		# set in one go: "exclude" hands out a copy, so nothing appended to it ever counted
	var r := target.get_world_3d().direct_space_state.cast_motion(q)
	return maxf(move.length() * (r[0] if r.size() else 1.0), least)
