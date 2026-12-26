class_name Scooter extends Prop
## A scooter to ride. Parked, it is one more heavy loose thing. Ridden, the Human's own body does the moving, so kerbs, stairs, walls and water work as they do on foot; the scooter is what it sits on.
## Push the stick where you want to go, and it turns that way.

const TOP := 12.0
const TOP_FAST := 18.5
const HOP := 7.0
const CRASH := 10.0			# metres a second into a wall that throws the Human off
static var spec := {}
var rider: Human
var look: Node3D			# everything that is seen
var bars: Node3D
var stand: MeshInstance3D
var lamp: SpotLight3D
var front: Node3D
var rear: Node3D
var speed := 0.0
var steer := 0.0			# -1 right .. 1 left
var tilt := Basis()			# how the whole thing leans, for the Human's limbs too
var lift := 0.0
var best := 0.0				# fastest on this ride
var _spin := 0.0
var _nose := 0.0
var _lean := 0.0
var _cool := 0.0
var _dust := 0.0
var _stuck := 0.0
var _back := 0.0
var _mark := Vector3.ZERO
var _slide := 0.0
var _under := [0.0, 0.0]	# how much higher the ground is under each wheel
var _probes: Array[CollisionShape3D] = []


static func park(at: Vector3, yaw: float, up := Vector3.UP) -> Scooter:
	if spec.is_empty(): spec = Data.read("scooter")
	var s := Scooter.new(); s.kind = "scooter"; s.mass = 85.0; s.collision_layer = 4; s.collision_mask = 1 | 2 | 4; s.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; s.center_of_mass = Vector3(0, 0.12, 0); s.linear_damp = 0.4; s.angular_damp = 1.4; var f := PhysicsMaterial.new(); f.friction = 1.0; f.bounce = 0.05; s.physics_material_override = f
	for q: Array in [[Vector3(0.42, 0.66, 1.60), Vector3(0, 0.36, 0)], [Vector3(0.62, 0.34, 0.30), Vector3(0, 0.98, 0.20)]]: var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = q[0]; c.shape = b; c.position = q[1]; s.add_child(c)
	s.middle = Vector3(0, 0.5, 0); s.look = Node3D.new(); s.add_child(s.look); var axis := Vector3(spec.axis[0], spec.axis[1], spec.axis[2]); var pivot := Vector3(spec.pivot[0], spec.pivot[1], spec.pivot[2])
	s._part("scooter_body", s.look, Vector3.ZERO); s.stand = s._part("scooter_stand", s.look, Vector3.ZERO); s.rear = s._part("scooter_wheel_r", s.look, Vector3(spec.rear[0], spec.rear[1], spec.rear[2])); s.bars = Node3D.new(); s.bars.position = pivot; s.bars.set_meta("axis", axis); s.look.add_child(s.bars); s._part("scooter_steer", s.bars, Vector3.ZERO); s.front = s._part("scooter_wheel_f", s.bars, Vector3(spec.front[0], spec.front[1], spec.front[2]) - pivot)
	s.lamp = SpotLight3D.new(); s.lamp.position = Vector3(0, 0.03, 0.22); s.lamp.rotation = Vector3(deg_to_rad(-6), PI, 0); s.lamp.spot_range = 24.0; s.lamp.spot_angle = 34.0; s.lamp.spot_attenuation = 0.8; s.lamp.light_color = Color(1.0, 0.90, 0.72); s.lamp.light_energy = 0.0; s.lamp.visible = false; s.bars.add_child(s.lamp)
	s.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, yaw), at); s.home = s.transform; s.sleeping = true; s.add_to_group("usable"); s.add_to_group("scooters"); return s


func _part(n: String, to: Node3D, at: Vector3) -> MeshInstance3D: var g := MeshInstance3D.new(); g.mesh = Packs.mesh("vehicles", n); g.position = at; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; to.add_child(g); return g
func lick_point(_from: Vector3) -> Vector3: return global_transform * Vector3(0, 0.72, 0.0)
func can_use(h: Human) -> bool: return rider == null and _cool <= 0.0 and h.state == Human.WALK and h.is_on_floor() and h.global_position.distance_to(global_position) < 1.9
func use_text() -> String: return "Ride the scooter"
func use(h: Human) -> void: mount(h)
func back() -> void: if rider == null: super.back()


func mount(h: Human) -> void:
	if rider or h.scooter: return
	h.tongue.let_go(); rider = h; h.scooter = self; h.state = Human.DRIVE; freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; freeze = true; collision_layer = 0; collision_mask = 0; stand.visible = false; remove_from_group("usable"); _cool = 0.4; speed = 0.0; steer = 0.0; best = 0.0; _stuck = 0.0; _back = 0.0; _nose = 0.0; _lean = 0.0; tilt = Basis(); lift = 0.0; _under = [0.0, 0.0]
	h.global_position = Vector3(global_position.x, maxf(global_position.y, h.global_position.y) + 0.03, global_position.z); h.velocity = Vector3.ZERO; h.heading = global_rotation.y if global_basis.y.y > 0.3 else h.heading; h.reset_physics_interpolation(); look.reparent(h.rig, false); look.transform = Transform3D(); look.reset_physics_interpolation()
	for z in [0.62, -0.62]: var c := CollisionShape3D.new(); var b := SphereShape3D.new(); b.radius = 0.25; c.shape = b; h.add_child(c); _probes.append(c)
	_reach(h); Save.state.stats.rides = int(Save.state.stats.get("rides", 0)) + 1; Save.touch(); Bus.rode.emit(self, true)


## The nose and the tail must not go through walls either. They ride above the ground that is under them, so kerbs and stairs do not stop them.
func _reach(h: Human) -> void: for i in _probes.size(): _probes[i].position = h.facing() * (0.62 if i == 0 else -0.62) + Vector3.UP * (0.66 + clampf(_under[i], -0.2, 0.72))


func leave(out := Vector3.ZERO) -> void:
	if rider == null: return
	var h := rider; rider = null; h.scooter = null; h.state = Human.WALK; for c in _probes: c.queue_free()
	_probes.clear(); look.reparent(self, false); look.transform = Transform3D(); bars.transform.basis = Basis(); stand.visible = true; lamp.visible = false; add_to_group("usable"); _cool = 0.5
	var at := h.global_position; var turn := Basis(Vector3.UP, h.heading); var went := h.velocity; global_transform = Transform3D(turn, at + Vector3.UP * 0.05); reset_physics_interpolation(); freeze = false; collision_layer = 4; collision_mask = 1 | 2 | 4; sleeping = false; _slide = 1.2 if out != Vector3.ZERO else 0.0
	var side := turn * Vector3(0.75, 0, 0); if out == Vector3.ZERO and h.test_move(h.global_transform, side): side = -side
	if out != Vector3.ZERO: h.global_position = at + Vector3.UP * 0.9; h.flung(out); h.state = Human.FLOP; h.flop_left = 1.2; linear_velocity = -went * 0.12; angular_velocity = Vector3(0, randf_range(-1.5, 1.5), 0)
	else: h.global_position = at + side + Vector3.UP * 0.06; h.velocity = went * 0.3; linear_velocity = went * 0.25
	h.reset_physics_interpolation(); add_collision_exception_with(h); get_tree().create_timer(0.7).timeout.connect(func() -> void: if is_instance_valid(h): remove_collision_exception_with(h)); Bus.rode.emit(self, false)


func _physics_process(dt: float) -> void:
	_cool = maxf(_cool - dt, 0.0)
	if rider == null:
		super._physics_process(dt); if sleeping: return
		if _held: _slide = 0.6
		_slide = maxf(_slide - dt, 0.0); physics_material_override.friction = 0.4 if _slide > 0.0 else 1.0		# the brake goes on when nobody pulls it: it does not slide away down a hill


## One tick of riding, called by the Human.
func carry(h: Human, dt: float) -> void:
	if (h.pressed("use") or h.pressed("flop")) and _cool <= 0.0: leave(); return
	var on := h.is_on_floor(); var fwd := h.facing(); var flat := Vector3(h.velocity.x, 0, h.velocity.z); speed = flat.dot(fwd); var slip := flat - fwd * speed; var top := TOP_FAST if h.running else TOP; var want := 0.0; var gas := 0.0; var off := 0.0; var push := h.wish.length()
	if push > 0.12: off = wrapf(atan2(h.wish.x, h.wish.z) - h.heading, -PI, PI); want = clampf(off * 1.8, -1.0, 1.0); gas = push * clampf(cos(off) * 1.25 + 0.30, -1.0, 1.0)
	steer = move_toward(steer, want, dt * (6.0 if signf(want) == signf(steer) or absf(steer) < 0.1 else 9.0)); var rate := lerpf(3.3, 1.45, clampf(absf(speed) / TOP_FAST, 0.0, 1.0)) * clampf(absf(speed) / 2.0, 0.0, 1.0); if absf(off) > 0.9 and absf(speed) < 3.5 and push > 0.12: rate = 4.4; gas = maxf(gas, 0.25)		# at walking pace it turns round on the spot
	h.heading += steer * rate * dt * (1.0 if on else 0.35); fwd = h.facing()
	if on:
		if gas > 0.0: speed = move_toward(speed, top * gas, dt * (lerpf(12.0, 3.0, clampf(speed / top, 0.0, 1.0)) if speed < top * gas else 5.0))
		elif gas < 0.0: speed = move_toward(speed, 0.0, dt * 22.0)
		else: speed = move_toward(speed, 0.0, dt * 4.0)
		var drift := h.running and absf(steer) > 0.75 and speed > 9.0; slip = slip.move_toward(Vector3.ZERO, dt * (9.0 if drift else 24.0)); var g := h.get_floor_normal(); speed += g.dot(fwd) * 6.0 * dt; _dust -= dt
		if slip.length() > 2.2 and _dust <= 0.0: _dust = 0.09; Fx.dust(h.get_parent(), h.global_position - fwd * 0.6 + Vector3.UP * 0.05)
		h.velocity.x = fwd.x * speed + slip.x; h.velocity.z = fwd.z * speed + slip.z; h.velocity.y = minf(h.velocity.y, 0.0); h.air = 0.0; h.flapped = false; h.floor_snap_length = 0.14 if speed > 9.0 else 0.32
	else: h.air += dt; h.velocity.y = maxf(h.velocity.y - h.gravity() * (1.0 if h.velocity.y > 0.0 else 1.25) * dt, -34.0)
	if h._early > 0.0 and h.air < 0.12: h._early = 0.0; h.velocity.y = HOP; h.floor_snap_length = 0.0; h.air = 0.2; _nose -= 0.12; Save.state.stats.jumps += 1
	if h.pull != Vector3.ZERO: h.velocity += h.pull / (Human.WEIGHT + mass) * dt * (0.35 if on and h.pull.length() < 1300.0 else 1.0)
	_reach(h); var before := h.velocity; flat = Vector3(before.x, 0, before.z); if on and before.y <= 0.0 and (flat.length() > 0.5 or push > 0.2) and h._step_up((flat if flat.length() > 1.5 else fwd * 1.5) * dt, 0.22) and speed < 3.0: before = fwd * 3.0; h.velocity = before; h.global_position += fwd * 0.05		# over the edge and not back down it
	h.move_and_slide(); h._touch(before, dt); best = maxf(best, speed); _plough(h, before); _free_up(h, push, dt); if h._bounce > 0.0: h.velocity.y = maxf(h.velocity.y, 8.0)
	for i in h.get_slide_collision_count():
		var c := h.get_slide_collision(i); var n := c.get_normal(); if n.y > 0.5 or c.get_collider() is RigidBody3D or c.get_position().y < h.global_position.y + 0.36: continue		# kerbs are not walls
		n.y = 0.0; n = n.normalized(); var hit := -before.dot(n)
		if hit > CRASH: h.camera.shake(0.8) if h.camera else null; Fx.dust(h.get_parent(), c.get_position()); Save.state.stats.crashes = int(Save.state.stats.get("crashes", 0)) + 1; h.velocity = before * 0.2; leave(Vector3(before.x, 0, before.z) * 0.25 + n * hit * 0.35 + Vector3.UP * 8.0); return
		if hit > 4.5 and h.camera: h.camera.shake(0.2)
		if fwd.dot(n) < -0.05 and push > 0.12:		# along the wall, the way you are leaning, instead of into it
			var side := Vector3(-n.z, 0, n.x); var lean := h.wish.dot(side) + fwd.dot(side) * 0.6; side *= signf(lean) if absf(lean) > 0.04 else 1.0; h.heading = lerp_angle(h.heading, atan2(side.x, side.z), minf(dt * 7.0, 1.0)); var go := maxf(maxf(before.dot(side), 0.0), minf(absf(lean) * 3.0, 2.4)); h.velocity.x = side.x * go + n.x * 0.15; h.velocity.z = side.z * go + n.z * 0.15
	var wet := h.world.terrain.sea - h.world.terrain.height_at(h.global_position.x, h.global_position.z)
	if wet > 0.75 and h.global_position.y < h.world.terrain.sea - 0.45: Fx.splash(h.get_parent(), h.global_position + Vector3.UP); leave(Vector3(before.x, 0, before.z) * 0.4 + Vector3.UP * 6.0); super.back(); Bus.toast.emit("Scooters cannot swim. It has gone home to dry.", ""); return
	if h.is_on_floor() and Engine.get_physics_frames() % 60 == 0 and h.global_position.y > h.world.terrain.sea + 0.2: h.last_safe = h.global_position
	_sit(h, dt); global_position = h.global_position


## Chairs, cones and fish do not stop a scooter: they fly, and it loses only a little speed.
func _plough(h: Human, before: Vector3) -> void:
	var share := 0.0
	for i in h.get_slide_collision_count():
		var o := h.get_slide_collision(i).get_collider() as RigidBody3D; if o == null or o.freeze or before.dot(-h.get_slide_collision(i).get_normal()) < 0.5: continue
		var go := before * 1.12 - o.linear_velocity; go.y = clampf(before.length() * 0.16, 0.5, 3.0); o.apply_central_impulse(go * o.mass * clampf(110.0 / (110.0 + o.mass), 0.2, 1.0)); o.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * o.mass * 0.25); share = maxf(share, o.mass / (o.mass + 220.0))
	if share > 0.0: h.velocity.x = before.x * (1.0 - share); h.velocity.z = before.z * (1.0 - share); if before.length() > 5.0 and h.camera: h.camera.shake(0.12)


## Wedged between two things and still being pushed: first the nose and tail stop mattering, and if that is not enough it backs out by itself.
func _free_up(h: Human, push: float, dt: float) -> void:
	_stuck += dt; if push < 0.3 or h.global_position.distance_to(_mark) > 0.45: _mark = h.global_position; _stuck = 0.0
	if _stuck > 1.2: _stuck = 0.0; _back = 0.6
	_back = maxf(_back - dt, 0.0); if _back > 0.0: h.velocity.x = -h.facing().x * 3.6; h.velocity.z = -h.facing().z * 3.6
	for c in _probes: c.disabled = _stuck > 0.6 or _back > 0.0


## Tips the scooter to match the ground under its two wheels, and leans it into the turn.
func _sit(h: Human, dt: float) -> void:
	var space := h.get_world_3d().direct_space_state; var y := [0.0, 0.0]; var got := 0
	for i in 2:
		var p := h.global_position + h.facing() * (float(spec.front[2]) if i == 0 else float(spec.rear[2])); var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.75, p + Vector3.DOWN * 0.55, 1, [h.get_rid()])); if not r.is_empty(): y[i] = r.position.y - h.global_position.y; got += 1
	var tip := h.global_position + h.facing() * 0.98; var t := space.intersect_ray(PhysicsRayQueryParameters3D.create(tip + Vector3.UP * 1.1, tip + Vector3.DOWN * 0.3, 1, [h.get_rid()])); var ahead: float = t.position.y - h.global_position.y if not t.is_empty() and t.normal.y > 0.5 else 0.0
	_under = [move_toward(_under[0], maxf(y[0], ahead), dt * 14.0), move_toward(_under[1], y[1], dt * 9.0)]
	var nose := atan2(y[0] - y[1], float(spec.front[2]) - float(spec.rear[2])) if got == 2 and h.is_on_floor() else clampf(h.velocity.y * 0.035, -0.45, 0.35); _nose = lerpf(_nose, -nose, 1.0 - exp(-dt * (16.0 if h.is_on_floor() else 5.0))); _lean = lerpf(_lean, -steer * clampf(absf(speed) / 11.0, 0.0, 1.0) * 0.52, 1.0 - exp(-dt * 8.0))
	tilt = Basis(Vector3.RIGHT, _nose) * Basis(Vector3.BACK, _lean); lift = lerpf(lift, ((y[0] + y[1]) * 0.5 if got == 2 and h.is_on_floor() else 0.0), 1.0 - exp(-dt * 18.0)); _spin = fposmod(_spin + speed / float(spec.wheel) * dt, TAU)


func _process(_dt: float) -> void:
	if rider == null: return
	front.basis = Basis(Vector3.RIGHT, _spin); rear.basis = Basis(Vector3.RIGHT, _spin); bars.basis = Basis(bars.get_meta("axis"), steer * lerpf(0.55, 0.16, clampf(absf(speed) / 12.0, 0.0, 1.0))); var night: bool = rider.world.mood != null and rider.world.mood.lamp_power > 0.0; lamp.visible = night; lamp.light_energy = 7.0 if night else 0.0


## Where a hand goes, in the scooter's own space.
func grip(i: int) -> Vector3: var g: Array = spec.grips[i]; return bars.position + bars.basis * Vector3(g[0], g[1] + 0.02, g[2])
func seat() -> Vector3: return Vector3(0, spec.seat[1], spec.seat[2])
func rack() -> Vector3: return Vector3(0, 0.70, -0.74)
func foot(i: int) -> Vector3: return Vector3(0.155 if i == 0 else -0.155, float(spec.floor) + 0.085, 0.10)
