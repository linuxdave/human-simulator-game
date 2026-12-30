class_name Rumble extends Node3D
## Whatever in New Nibbling can be knocked over, and whatever flies about afterwards. There is one of it, and it can be asked from anywhere: Rumble.now.
## Things stand in the street as pictures with a solid shape (DressCells). A moment before something heavy gets there they come loose: the picture goes, and in the very same place stand the parts it was made of (RumbleParts), each of them a real body with a weight, asleep.
## If nothing touches them, the picture comes back and nobody has noticed. If something does, they fall as they like, lie about for a while, and when nobody is there to see it the street is whole again.
const MOST := 90				# pieces that others have tossed (toss). The oldest one that nobody sees goes first
const BITS := 420				# loose parts and rubbish there can be at once, moving and lying
const MOVING := 150				# so many of them may be on the move at once: beyond that nothing new is poured out, or knocked over by a bang or by what flies about
const FALLEN := 90				# things that lie about at once
const LATER := 45000			# milliseconds until somebody has put a thing up again, if nobody looks
const LITTER := 60000			# and until somebody has swept up what came out of it
const FAR := 190.0				# metres: whoever is further away than this has left
const AHEAD := 0.36				# seconds a car looks ahead
const CAR := 1150.0				# kilograms
const CHILD := 42.0				# and whoever comes on foot, at a run
const FOOT := 7.0				# or only with the foot that is in front
const PRESS := 40				# ticks a car has to push against something light before it gives way at a walk
const LOUD := 14				# sounds in a second
const SEA := MuseCityConfig.SEA_LEVEL
const SWIMS := ["wood", "crate", "barrel", "card", "paper", "sheet", "plant", "soft", "rubber", "ball", "duck", "fruit", "bottle", "board", "bag", "cone", "sail", "pizza", "book", "cheese"]
const PRIZES := ["can", "tin", "boot", "bone", "bananas", "fish", "pants", "teapot", "duck", "trumpet", "clock", "sausage"]	# one thing in a bin is worth taking home
const SCRAPS := [Color(0.93, 0.91, 0.84), Color(0.80, 0.16, 0.10), Color(0.95, 0.75, 0.15), Color(0.86, 0.84, 0.78), Color(0.15, 0.42, 0.62), Color(0.62, 0.48, 0.30)]
const STRAW := [Color(0.90, 0.74, 0.36), Color(0.80, 0.62, 0.26), Color(0.95, 0.84, 0.52), Color(0.70, 0.54, 0.24)]
static var now: Rumble
## Something that stood in the street has been knocked over: what kind of thing, by whom (null: by nobody in particular), and where.
signal knocked(kind: String, who: Human, at: Vector3)

## A thing that has come loose.
class Fallen extends RefCounted:
	var thing: DressCells.Thing; var kind: RumbleParts.Kind; var bits: Array[RumbleBit] = []
	var ready := false			# its parts stand there, and the picture is gone
	var touched := false; var who: Human; var since := 0; var calm := 0		# hit, by whom, when (milliseconds); until when it waits for that (ticks)
	var pour := 0; var next := 0; var seats: Array[Dictionary] = []; var talk: Array = []
	var with: Array[Fallen] = []	# what hangs on it: the names of the streets
	var guest := ""				# who lives in there and has not come out yet
	var push: Array = []		# what happens to it as soon as it stands there: [from where, how far, how fast, who]

## What is known about a car with somebody at the wheel.
class Ride extends RefCounted:
	var yaw := 0.0; var turn := 0.0; var half := Vector3(0.93, 0.5, 2.1); var mid := Vector3(0, 0.5, 0); var box := BoxShape3D.new(); var was := 0.0

var city: MuseCityAdapter
var cells: DressCells
var bits: Array[RigidBody3D] = []
var fallen: Array[Fallen] = []
var litter: Array[RumbleBit] = []			# what came out of something, the oldest first
var heap: Array[RumbleBit] = []
var spare: Array[RumbleBit] = []
var moving := 0
var _awake: Array[int] = [0, 0, 0]
var _extra := 0					# what has begun to move in this moment and is not in that count yet
var spent := {}					# microseconds: what the last search, the last hit and the last swap have cost, for the checks
var _of := {}					# thing -> Fallen
var _rides := {}				# car -> Ride
var _wait: Array[Fallen] = []	# those whose parts are being laid out
var _owed := 0					# and how many bodies they still need
var _tick := 0
var _r := RandomNumberGenerator.new()
var _feet_box := CapsuleShape3D.new()
var _touch := PhysicsShapeQueryParameters3D.new()
var folk: RumbleFolk
var waters: Array[RumbleWater] = []
var _noise: Array[int] = []		# when the last sounds were (ticks)
var _fell := 0					# when something was last knocked over by something else (tick)
var _splash := 0
var _lucky := 0
var _hour := -1.0
var _whole := 0					# how many players there were


func setup(c: MuseCityAdapter) -> void:
	var t0 := Time.get_ticks_msec(); city = c; now = self; cells = c.gen.cells; _r.seed = 26; _feet_box.radius = 0.42; _feet_box.height = 1.5
	for i in BITS: var b := RumbleBit.new(); b.name = "Bit%d" % i; add_child(b); heap.append(b); spare.append(b)
	RumbleParts.ready_(); RumbleWater.ready_(); folk = RumbleFolk.new(); folk.name = "Folk"; add_child(folk); folk.setup(self); _meet(); spent.setup = Time.get_ticks_msec() - t0


## Whatever a loose thing can be painted with is there once behind the loading screen, below the ground: the first bin is hit in the middle of a drive, and that is no moment to mix paint.
func _meet() -> void:
	var n := Node3D.new(); n.name = "Meet"; n.position = Vector3(0, -60, 0); add_child(n); var met := {}; var water := RumbleWater.new(); water.process_mode = Node.PROCESS_MODE_DISABLED; n.add_child(water); water.show_only()
	for k: String in RumbleParts.facts(): for p in RumbleParts.kind(k).parts: for i in p.looks.size():
		var key := [p.looks[i], (p.mesh as ArrayMesh).surface_get_format(i) if p.mesh is ArrayMesh else 0]; if met.has(key): continue
		met[key] = true; var g := MeshInstance3D.new(); g.mesh = p.mesh; g.layers = 1; for s in p.looks.size(): g.set_surface_override_material(s, p.looks[s])
		n.add_child(g)
	spent.met = met.size(); get_tree().create_timer(3.0).timeout.connect(func() -> void: if is_instance_valid(n): n.queue_free())


func _exit_tree() -> void:
	if now == self: now = null
	for f in fallen: f.bits.clear(); f.thing = null
	fallen.clear(); _of.clear(); _wait.clear(); litter.clear(); _owed = 0


# ---- what others may ask -------------------------------------------------------------------------------------------------
## Somebody heavy is about to arrive there: everything within that many metres of it comes loose. Gives back how many things that were.
func wake(at: Vector3, reach: float, who: Human = null) -> int:
	if cells == null: return 0
	var n := 0; for th in _nearest(cells.around(at, reach + 1.5), at):
		if th.gone or Vector2(th.mid.x - at.x, th.mid.z - at.z).length() > reach + minf(minf(th.half.x, th.half.z), 0.6) or n >= 12: continue
		var f := _loosen(th, who); if f: _lay_out(f, 999); n += 1
	return n


## Something has burst there: what stands or lies about within that many metres flies away from it, the faster the nearer it was (metres a second, right beside it). What is further away gets it a moment later.
func blast(at: Vector3, reach: float, speed: float, who: Human = null) -> void:
	if cells:
		var n := 0; for th in _nearest(cells.around(at, reach + 1.0), at):
			var far := th.mid.distance_to(at); if far > reach + 0.5 or speed * (1.0 - far / (reach + 1.0)) < th.speed * 1.4: continue
			var f: Fallen = _of.get(th); if f == null: if moving + _extra + RumbleParts.kind(th.kind).parts.size() > MOVING: continue
			if f == null: f = _loosen(th, who)
			if f == null: continue
			if f.touched: continue
			_extra += f.kind.parts.size()
			f.push = [at, reach, speed, who]; f.calm = _tick + 60; n += 1
			if f.ready: _pushed(f)
			elif n <= 4: _lay_out(f, 999)
	for b in heap:
		if not b.used or not b.visible or b.part.sort == "stay": continue
		if b.sleeping and b.global_position.distance_to(at) < reach:		# what lies there gets up again, as long as there are not too many of them
			if moving + _extra >= MOVING: continue
			_extra += 1
		_blow(b, at, reach, speed)
	var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = reach; q.shape = s; q.transform.origin = at; q.collision_mask = 4
	for r: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 64):
		var b := r.collider as RigidBody3D; if b == null or b.freeze or FriendRoster.safe(b): continue
		var off := b.global_position - at; var k := 1.0 - clampf(off.length() / reach, 0.0, 1.0); b.sleeping = false; b.linear_velocity += (off.normalized() + Vector3.UP * 0.7) * speed * k * clampf(60.0 / (60.0 + b.mass), 0.15, 1.0); b.angular_velocity += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 9.0 * k


func _blow(b: RumbleBit, at: Vector3, reach: float, speed: float) -> void:
	var off := b.global_position - at; var k := 1.0 - off.length() / reach; if k <= 0.0: return
	if b.of and not (b.of as Fallen).touched: _hit(b.of, null, b.global_position)
	b.wake_up(); b.linear_velocity += (off.normalized() + Vector3.UP * 0.7).normalized() * speed * k * clampf(60.0 / (60.0 + b.mass), 0.12, 1.0) * _r.randf_range(0.85, 1.15); b.angular_velocity += _any() * 9.0 * k


## A piece of something flies off: this mesh, from there, with that speed and that spin. It is a body with that weight and lies about for so many seconds; after that it goes as soon as nobody looks.
## box: half its size, if the mesh does not say it well by itself. dress: is called with its MeshInstance3D, for materials and instance parameters.
func toss(mesh: Mesh, at: Transform3D, v: Vector3, spin := Vector3.ZERO, weight := 6.0, secs := 25.0, box := Vector3.ZERO, dress := Callable()) -> RigidBody3D:
	if bits.size() >= MOST: _still_there()
	while bits.size() >= MOST: _away(bits[0])
	var b := RigidBody3D.new(); b.mass = weight; b.collision_layer = 4; b.collision_mask = 1 | 4 | RumbleFolk.DOORS; b.continuous_cd = true; b.set_meta("till", Time.get_ticks_msec() + int(secs * 1000.0)); var g := MeshInstance3D.new(); g.mesh = mesh; b.add_child(g); if dress.is_valid(): dress.call(g)
	var a := mesh.get_aabb(); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = (box * 2.0 if box != Vector3.ZERO else a.size).max(Vector3.ONE * 0.06); s.margin = 0.01; c.shape = s; c.position = a.get_center(); b.add_child(c)
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; b.center_of_mass = a.get_center(); add_child(b); b.global_transform = at; b.linear_velocity = v; b.angular_velocity = spin; b.reset_physics_interpolation(); bits.append(b); return b
func _away(b: RigidBody3D) -> void: bits.erase(b); b.queue_free()
func _still_there() -> void: bits.assign(bits.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not b.is_queued_for_deletion()))


## Is somebody looking there? wide: how large it is.
static func seen(p: Vector3, far := 90.0, wide := 0.0) -> bool:
	for h in Human.all:
		var eye: Camera3D = h.camera.cam if h.camera else null; if eye == null or eye.global_position.distance_to(p) > far: continue
		if wide <= 0.0:
			if eye.is_position_in_frustum(p): return true
		elif eye.get_frustum().all(func(q: Plane) -> bool: return q.distance_to(p) < wide): return true
	return false


## Everything stands again, at once: the city is left, somebody has come or gone, or it is another day.
func whole() -> void:
	for f in fallen.duplicate(): _restore(f)
	for b in litter: _put_away(b)
	litter.clear(); _still_there(); for b in bits.duplicate(): _away(b)
	for w: Variant in waters: if is_instance_valid(w): w.queue_free()
	waters.clear(); folk.everybody_home()


# ---- every tick ----------------------------------------------------------------------------------------------------------
func _physics_process(dt: float) -> void:
	_tick += 1; var rides := 0
	if Human.all.size() != _whole:
		if _whole > 0: whole()
		_whole = Human.all.size()
	for h: Human in Human.all:
		if h.asleep: continue
		var car: MuseRoadCar = h.city_car if is_instance_valid(h.city_car) else null
		if car:
			if car.driver == h: rides += 1; _drive(car, h, dt)
		elif h.state == Human.FLOP or h.state == Human.WALK: _on_foot(h)
	if rides == 0 and _rides.size(): _rides.clear()
	if _tick % 60 == 0: _night_over()
	if _tick % 60 == 0 and (rides or fallen.size() or litter.size()): folk.look_round(dt * 60.0)
	if _wait.size(): _lay_out(_wait[0], 10)
	if fallen.size() or litter.size(): _mind(dt)
	elif moving or _extra: moving = 0; _extra = 0; _awake.fill(0)
	if bits.size() and _tick % 30 == 0: _still_there(); for b: RigidBody3D in bits.duplicate(): if b.global_position.y < -40.0 or Time.get_ticks_msec() > int(b.get_meta("till")) and not seen(b.global_position): _away(b)


## A car: what stands on the way it takes comes loose; what is loose and in its way is hit.
func _drive(car: MuseRoadCar, h: Human, dt: float) -> void:
	var ride: Ride = _rides.get(car)
	if ride == null: ride = Ride.new(); var b := MuseCars.boxes(car.make); ride.mid = b[0][0]; ride.half = (b[0][1] as Vector3) * 0.5; ride.box.size = (b[0][1] as Vector3) + Vector3(0.10, 0.0, 0.16); ride.yaw = car.rotation.y; _rides[car] = ride
	ride.turn = lerpf(ride.turn, wrapf(car.rotation.y - ride.yaw, -PI, PI) / dt, 0.3); ride.yaw = car.rotation.y; var press := car._against > PRESS
	if _tick % 4 == 0 and (absf(car.speed) > 0.55 or press): _look_ahead(car, ride, h, press)
	if absf(car.speed) > 0.3 and (fallen.size() or litter.size()): _run_into(car, ride, h, dt)
	if absf(car.speed) > 5.0 and _tick % 5 == 0 and litter.size(): _whirl(car)


## Somebody has slept until morning: whoever looks after the street has been here long since, as soon as nobody looks.
func _night_over() -> void:
	var now_: float = city.main.world.mood.hour if city.main and city.main.world.mood else 0.0; var jump := absf(wrapf(now_ - _hour, -12.0, 12.0)); if _hour >= 0.0 and jump > 1.0: for f in fallen: f.since -= LATER
	if _hour >= 0.0 and jump > 1.0: for b in litter: b.till -= LITTER
	_hour = now_


func _look_ahead(car: MuseRoadCar, ride: Ride, h: Human, press: bool) -> void:
	var t0 := Time.get_ticks_usec(); var fast := absf(car.speed); var way := signf(car.speed) if fast > 0.3 else 1.0; if press: fast = maxf(fast, 2.6)
	var far := fast * AHEAD + 0.25; var at := car.global_position; var list := cells.around(at + Basis(Vector3.UP, ride.yaw + ride.turn * AHEAD * 0.5) * Vector3(0, 0, -way * far * 0.5), ride.half.z + far * 0.5 + 1.8); if list.is_empty(): spent.look = Time.get_ticks_usec() - t0; return
	var in_way: Array[DressCells.Thing] = []
	for th in list:
		if th.speed > fast or absf(th.mid.y - at.y - 0.6) > th.half.y + 1.0: continue
		var f: Fallen = _of.get(th); if f and f.touched: continue
		var hit := false
		for k: float in [0.1, 0.45, 0.8]:		# three places along the bend, each of them long enough to reach the next
			var yaw := ride.yaw + ride.turn * AHEAD * k; var o := at + Basis(Vector3.UP, ride.yaw + ride.turn * AHEAD * k * 0.5) * Vector3(0, 0, -way * far * k); var z := Vector3(-sin(yaw), 0, -cos(yaw)); var x := Vector3(cos(yaw), 0, -sin(yaw)); var d := th.mid - o; var ax := th.at.basis.x.normalized(); var az := th.at.basis.z.normalized()
			if absf(d.dot(x)) < ride.half.x + 0.12 + absf(ax.dot(x)) * th.half.x + absf(az.dot(x)) * th.half.z and absf(d.dot(z)) < ride.half.z + far * 0.2 + 0.1 + absf(ax.dot(z)) * th.half.x + absf(az.dot(z)) * th.half.z: hit = true; break
		if not hit: continue
		if f: f.calm = _tick + 40
		else: in_way.append(th)
	var n := 0; for th in _nearest(in_way, at): if n < 3 and _loosen(th, h): n += 1
	spent.look = Time.get_ticks_usec() - t0


func _nearest(list: Array[DressCells.Thing], at: Vector3) -> Array[DressCells.Thing]:
	if list.size() > 1: list.sort_custom(func(a: DressCells.Thing, b: DressCells.Thing) -> bool: return a.mid.distance_squared_to(at) < b.mid.distance_squared_to(at))
	return list


## What the car touches in the next moment gets its share of the push, by weight, by where it is hit and by how it can turn; and the car pays for it.
func _run_into(car: MuseRoadCar, ride: Ride, h: Human, dt: float) -> void:
	var v := car.velocity; v.y = 0.0; var fast := v.length(); if fast < 0.3: return
	var t0 := Time.get_ticks_usec(); var t := car.global_transform; var q := _touch; q.shape = ride.box; q.transform = Transform3D(t.basis, t * ride.mid + v * dt * 2.0); q.collision_mask = RumbleBit.BIG | RumbleBit.LITTLE; var back := t.affine_inverse(); var lost := 0.0; var hits := 0
	for r: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 64):		# a market stall alone has more than forty parts
		var b := r.collider as RumbleBit; if b == null or b.cool > _tick: continue
		var sort: Array = RumbleParts.SORTS[b.part.sort]; var l := back * b.to_global(b.middle()); var half := ride.half; var way := -signf(l.z) if absf(l.z) > half.z - 0.55 else 0.0; var side := clampf(l.x / half.x, -1.0, 1.0)
		var n := t.basis * (Vector3(side * 0.34, float(sort[6]) * clampf(fast / 7.0, 0.25, 1.0), -way) if way != 0.0 else Vector3(signf(side), 0.22, 0.0)); n = n.normalized()
		var p := t * Vector3(clampf(l.x, -half.x, half.x), clampf(l.y, 0.22, 0.62), clampf(l.z, -half.z, half.z)); var u := v + Vector3(0, ride.turn, 0).cross(p - t.origin); var f: Fallen = b.of
		if f and not f.touched:
			if u.dot(n) < 0.25: continue
			_hit(f, h, p); if not b.visible: continue
		var j := b.shove(u * (_r.randf_range(0.45, 0.9) if b.part.small else 1.0), p, n, CAR, 0.22); if j <= 0.0: continue
		if f and f.with.size(): _along(f, b)
		b.cool = _tick + 14; b.angular_velocity += _any() * float(sort[7]) * clampf(fast / 12.0, 0.0, 1.2) * 0.6; lost += j / CAR + (b.part.kg * 0.028 if b.part.kg > 25.0 else 0.0); hits += 1; _sound(b, clampf(fast * 0.8, 1.0, 14.0), true)
	if lost > 0.0:
		lost = minf(lost, fast * 0.45); car.speed = move_toward(car.speed, 0.0, lost); if lost > 0.25: car._jolt(clampf(lost * 0.16, 0.05, 0.5))
		if lost > 0.8 and car.has_method("hurt"): car.call("hurt", clampf(lost * 0.018, 0.0, 0.12), t * Vector3(0, 0.45, -ride.half.z * signf(car.speed)), t.basis.z * signf(car.speed), null)
	if hits: spent.hit = Time.get_ticks_usec() - t0


## What hangs on it goes the way it goes, until it comes off.
func _along(f: Fallen, b: RumbleBit) -> void:
	var v: Vector3 = PhysicsServer3D.body_get_state(b.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); var w: Vector3 = PhysicsServer3D.body_get_state(b.get_rid(), PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY); var m := b.to_global(b.middle())
	for g in f.with: for q in g.bits: q.linear_velocity = v + w.cross(q.global_position - m) + Vector3.UP * 0.6; q.angular_velocity = w + _any() * 1.5
	f.with.clear()


## Paper that lies about gets up when a car goes past.
func _whirl(car: MuseRoadCar) -> void:
	var v := car.velocity * Vector3(1, 0, 1); var tail := car.global_position + car.global_basis.z * signf(car.speed) * 2.2
	for b in litter:
		if not b.part.sort in RumbleParts.FLAT or b.cool > _tick: continue
		var d := b.global_position - tail; if d.length_squared() > 5.0 or absf(d.y) > 1.0: continue
		b.cool = _tick + 70; b.sleeping = false; b.age = 0.0; b.linear_velocity = v * _r.randf_range(0.18, 0.42) + Vector3.UP * _r.randf_range(1.6, 3.4) + _any() * 0.9; b.angular_velocity = _any() * 8.0


## Whoever comes running, or on their belly: a chair and a bin go over, a bench does not. At a walk one only kicks what lies there: a tin a long way, a table hardly.
func _on_foot(h: Human) -> void:
	var v := h.velocity; v.y = 0.0; var fast := v.length(); if fast < 0.9 or cells == null: return
	var at := h.global_position; var way := v / fast; var runs := fast > 4.8
	if runs and _tick % 6 == 0:
		for th in _nearest(cells.around(at + way * fast * 0.1, 2.2), at):
			if th.gone or th.speed > fast * 0.33 or absf(th.mid.y - at.y - 0.5) > th.half.y + 0.7: continue
			var d := th.mid - at; var along := d.dot(way); var beside := absf(d.dot(way.cross(Vector3.UP))); var r := minf(th.half.x, th.half.z)
			if along > 0.0 and along < fast * 0.16 + r + 0.4 and beside < r + 0.3: _loosen(th, h); break
	if fallen.is_empty() and litter.is_empty() or not runs and _tick % 3: return
	var q := _touch; q.shape = _feet_box; q.transform = Transform3D(Basis(), at + Vector3.UP * 0.78 + way * 0.12); q.collision_mask = RumbleBit.BIG | RumbleBit.LITTLE
	for r: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 8):
		var b := r.collider as RumbleBit; if b == null or b.cool > _tick: continue
		var f: Fallen = b.of; if f and not f.touched and not runs: continue
		var p := b.to_global(b.middle()); var n := p - at; n.y = 0.0; n = (n.normalized() * 0.6 + way + Vector3.UP * float(RumbleParts.SORTS[b.part.sort][6]) * (0.7 if runs else 0.45)).normalized(); if f and not f.touched: _hit(f, h, p)
		if not b.visible: continue
		b.age = 0.0; b.shove(v * (1.0 if runs else 2.3 if b.part.small else 1.35), Vector3(p.x, clampf(p.y, at.y + 0.2, at.y + 0.8), p.z), n, CHILD if runs else FOOT, 0.15); b.cool = _tick + (20 if runs else 34); _sound(b, fast * (0.6 if runs else 0.9), true)


# ---- coming loose --------------------------------------------------------------------------------------------------------
## Its parts are laid out in the next few ticks, unseen; then they take its place.
func _loosen(th: DressCells.Thing, who: Human) -> Fallen:
	if th.gone or _of.has(th) or fallen.size() >= FALLEN and not _make_room(0): return null
	if folk.minds(th): return null
	var k := RumbleParts.kind(th.kind); if _left() < k.parts.size() and not _make_room(k.parts.size()): return null
	var f := Fallen.new(); f.thing = th; f.kind = k; f.who = who; f.calm = _tick + 60; _of[th] = f; fallen.append(f); _wait.append(f); _owed += k.parts.size()
	if th.kind == "sign_post": for o in cells.around(th.mid, 1.6): if (o.kind.begins_with("blade_") or o.kind.begins_with("arm_")) and Vector2(o.at.origin.x - th.at.origin.x, o.at.origin.z - th.at.origin.z).length() < 0.4: var g := _loosen(o, who); if g: f.with.append(g)
	return f


func _lay_out(f: Fallen, most: int) -> void:
	var t0 := Time.get_ticks_usec(); var n := 0
	while f.bits.size() < f.kind.parts.size() and n < most:
		var b: RumbleBit = spare.pop_back(); b.take(f.kind.parts[f.bits.size()], f.thing.at); b.of = f; f.bits.append(b); n += 1; _owed -= 1
	if f.bits.size() == f.kind.parts.size(): _wait.erase(f); _swap(f)
	spent.swap = maxi(int(spent.get("swap", 0)), Time.get_ticks_usec() - t0)


func _swap(f: Fallen) -> void:
	cells.go(f.thing); f.ready = true; f.calm = maxi(f.calm, _tick + 30); for b in f.bits: b.show_up(true)
	folk.rise(f)
	if f.push.size(): _pushed(f)
func _pushed(f: Fallen) -> void: var q := f.push; _hit(f, q[3], q[0]); for b in f.bits: _blow(b, q[0], q[1], q[2])


## The first touch: from now on it is really down.
func _hit(f: Fallen, who: Human, at: Vector3) -> void:
	if f.touched or not f.ready: return
	f.touched = true; f.who = who; f.since = Time.get_ticks_msec(); for b in f.bits: if b.part.sort != "stay": b.wake_up()
	if f.kind.out.size(): f.pour = int(f.kind.out[1])
	f.next = _tick + 3; for g in f.with: _hit(g, who, at)
	if f.kind.points > 0: folk.hit(f, at); knocked.emit(f.kind.name, who, at)
	for b in f.bits: if b.part.sort == "runs": folk.come_out("cat" if b.part.name.begins_with("cat") else "rat", b.home.origin, _aside(b.home.origin, who, at), who, Transform3D(b.home.basis * b.size, b.home.origin + b.home.basis.y * b.part.box.position.y * b.size), b.part); b.hide_away()


## Back again, exactly as it was.
func _restore(f: Fallen) -> void:
	if _wait.has(f): _owed -= f.kind.parts.size() - f.bits.size(); _wait.erase(f)
	for b in f.bits: b.put_away(); spare.append(b)
	f.bits.clear(); fallen.erase(f); _of.erase(f.thing); if f.ready: cells.come(f.thing)
	folk.settle(f); f.thing = null


func _put_away(b: RumbleBit) -> void: b.put_away(); spare.append(b)
## So many bodies nobody has a claim to.
func _left() -> int: return spare.size() - _owed


## The heap is empty, or too much lies about: what nobody has touched goes back first, then the oldest rubbish, then the oldest thing nobody sees.
func _make_room(n: int) -> bool:
	for f in fallen.duplicate(): if f.ready and not f.touched and f.calm < _tick: _restore(f)
	for pass_ in 2:
		for b: RumbleBit in litter.duplicate():
			if _left() >= n: break
			if pass_ == 1 or not seen(b.global_position, 90.0, b.part.r): litter.erase(b); _put_away(b)
		for f in fallen.duplicate():
			if _left() >= n and fallen.size() < FALLEN: return true
			if f.touched and pass_ == 0 and _nobody(f, 9.0): _restore(f)
	return _left() >= n and fallen.size() < FALLEN


# ---- lying about ---------------------------------------------------------------------------------------------------------
## Every part gets a look every third tick. Whether something may be tidied up is asked of one thing and one piece of rubbish in each tick: there is no hurry.
func _mind(dt: float) -> void:
	var third := _tick % 3; var awake := 0; var i := 0
	for f in fallen:
		if not f.ready: continue
		if f.pour > 0 and _tick >= f.next: _pour(f)
		if f.touched: for b in f.bits: i += 1; if i % 3 == third: awake += _look_after(b, dt * 3.0)
	for b in litter: i += 1; if i % 3 == third: awake += _look_after(b, dt * 3.0)
	_awake[third] = awake + _extra; _extra = 0; moving = _awake[0] + _awake[1] + _awake[2]
	if fallen.size(): _tidy(fallen[_tick % fallen.size()])
	if litter.size(): var b := litter[_tick % litter.size()]; var ms := Time.get_ticks_msec(); if b.global_position.y < -40.0 or (ms > b.till or ms > b.till - LITTER + RumbleFolk.SOON and folk.at_door(b.global_position)) and not seen(b.global_position, 90.0, b.part.r): litter.erase(b); _put_away(b)
func _tidy(f: Fallen) -> void:
	if not f.ready: return
	if not f.touched:
		if _tick > f.calm: _restore(f)
		return
	var old := Time.get_ticks_msec() - f.since; if _all_far(f.thing.mid): _restore(f); return
	if old > LATER: if _nobody(f, 12.0) and _is_free(f): _restore(f); return
	if old > RumbleFolk.SOON: for b in f.bits: if b.visible and b.part.sort != "stay" and b.linear_velocity.length_squared() < 0.04 and folk.at_door(b.global_position) and not seen(b.global_position, 90.0, b.part.r): b.hide_away()


## One loose part: does it make a noise, does the air carry it, is it lying still. Gives back 1 if it is on the move.
func _look_after(b: RumbleBit, dt: float) -> int:
	if b.sleeping or not b.visible or b.part.sort == "stay": return 0
	var v := b.linear_velocity; var jerk := (v - b.was).length(); var was := b.was; b.was = v; b.age += dt
	if jerk > 1.1: _sound(b, jerk, false); if jerk > 3.4 and b.mass > 2.0 and was.y > -9.0: _domino(b, was)
	if b.age > (30.0 if b.part.sort == "cheese" else 9.0) and b.linear_damp < 1.0: b.linear_damp = 1.0; b.angular_damp = maxf(b.angular_damp, 2.5)
	if b.global_position.y < -40.0: b.hide_away(); return 0
	if b.global_position.y < SEA + 0.05: _swim(b, v, dt); return 1
	if folk.friends.size(): folk.keep_off(b)
	match b.part.sort:
		"sail": var up := b.global_basis.y; b.apply_torque_impulse(up.cross(Vector3.UP) * b.mass * 1.6 * dt * clampf(v.length(), 0.3, 3.0)); b.apply_central_impulse(Vector3(sin(b.age * 0.9), 0.0, cos(b.age * 0.7)) * b.mass * 1.4 * dt)
		"paper", "sheet": if v.length_squared() > 0.6: b.apply_central_impulse(Vector3(sin(b.age * 5.1 + b.get_index()), 0.35, cos(b.age * 4.3 + b.get_index())) * b.mass * 5.0 * dt); b.apply_torque_impulse(_any() * b.mass * 0.05)
	return 1


## Everybody has left: the city, or at least this part of it.
func _all_far(p: Vector3) -> bool:
	for h: Human in Human.all: if h.global_position.distance_squared_to(p) < FAR * FAR: return false
	return true


## What flies into something that still stands there takes it along, if it is heavy enough and fast enough. One at a time, or there would be no end to it.
func _domino(b: RumbleBit, was: Vector3) -> void:
	if _fell == _tick or moving > 70 or cells == null: return
	var way := was.normalized(); var p := b.global_position
	for th in cells.around(p, 1.6):
		var f: Fallen = _of.get(th); if f and (f.touched or not f.ready) or f == null and th.gone or th.speed * 1.7 > was.length(): continue
		var k := RumbleParts.kind(th.kind); if k.heavy > b.mass * 2.6: continue
		var d := th.at.affine_inverse() * p - th.at.affine_inverse() * th.mid; var s := th.at.basis.get_scale().x; if absf(d.x) * s > th.half.x + b.part.r + 0.1 or absf(d.z) * s > th.half.z + b.part.r + 0.1 or absf(d.y) * s > th.half.y + 0.4 or (th.mid - p).dot(way) < 0.0: continue
		var by: Human = (b.of as Fallen).who if b.of else null; if by and not is_instance_valid(by): by = null
		if f == null: f = _loosen(th, by)
		if f == null: continue
		_fell = _tick; f.push = [p - way * 0.6, 1.6 + maxf(th.half.x, th.half.z), was.length() * clampf(b.mass / (b.mass + k.heavy) * 1.5, 0.3, 0.9), by]; f.calm = _tick + 60; if f.ready: _pushed(f)
		else: _lay_out(f, 999)
		return


## Over the edge of the quay: what is light swims, the rest is found by divers.
func _swim(b: RumbleBit, v: Vector3, dt: float) -> void:
	if not b.wet: b.wet = true; if absf(v.y) > 1.5 and _tick - _splash > 12: _splash = _tick; Fx.splash(self, Vector3(b.global_position.x, SEA + 0.05, b.global_position.z)); Sfx.play("splashdown", b.global_position, clampf(-16.0 + b.mass * 0.3, -16.0, -4.0), 1.25)
	var deep := SEA - b.global_position.y; if b.part.sort in SWIMS: b.apply_central_impulse(Vector3(0, b.mass * (9.8 * b.gravity_scale * clampf(deep / (b.part.r * 0.5) + 0.35, 0.0, 2.2) - v.y * 2.4), 0) * dt + Vector3(-v.x, 0, -v.z) * b.mass * 0.8 * dt); b.apply_torque_impulse(-b.angular_velocity * b.mass * 0.02 * dt); return
	b.linear_velocity = v * exp(-dt * 2.5) + Vector3.DOWN * 0.4 * dt; if deep > 2.6: b.hide_away()


## Nobody sees the place or any of the parts, and nobody is near.
func _nobody(f: Fallen, near: float) -> bool:
	var m := f.thing.mid; for h: Human in Human.all: if h.global_position.distance_to(m) < near: return false
	if seen(m, 130.0, f.thing.half.length() + 0.4): return false
	for b in f.bits: if b.visible and seen(b.global_position, 100.0, b.part.r + 0.2): return false
	return true


## Nothing stands where it belongs: a car that somebody has left there, say.
func _is_free(f: Fallen) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var s := BoxShape3D.new(); s.size = f.thing.half * 2.0 + Vector3(0.3, 0.0, 0.3); q.shape = s; q.transform = Transform3D(f.thing.at.basis.orthonormalized(), f.thing.mid + Vector3.UP * 0.1); q.collision_mask = 2 | 4 | 16
	for r: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 8): if not r.collider is StaticBody3D: return false
	return true


## To which side somebody gets out of the way of what comes there.
func _aside(p: Vector3, h: Human, at: Vector3) -> Vector3:
	var way := h.city_car.velocity * Vector3(1, 0, 1) if h and is_instance_valid(h.city_car) else Vector3.ZERO; var off := (p - (h.global_position if h else at)) * Vector3(1, 0, 1); if way.length() < 0.5: return off.normalized() if off.length() > 0.05 else _any() * Vector3(1, 0, 1)
	way = way.normalized(); var side := off - way * off.dot(way); return (side.normalized() if side.length() > 0.06 else way.cross(Vector3.UP) * (1.0 if _r.randf() < 0.5 else -1.0)) + way * 0.35


func _any() -> Vector3: return Vector3(_r.randf_range(-1, 1), _r.randf_range(-1, 1), _r.randf_range(-1, 1))

# ---- what comes out ------------------------------------------------------------------------------------------------------
## A good part of it comes out at once, the rest tumbles after it, one piece after the other, out of the mouth of the bin, wherever that is flying just now.
func _pour(f: Fallen) -> void:
	f.next = _tick + 2; if f.kind.out[0] == "water": f.pour = 0; _burst(f); return
	if f.kind.out[0] == "straw": f.pour = 0; Fx.burst(self, f.thing.mid + Vector3.UP * 0.4, 60, 2.6, Vector2(0.10, 0.018), 4.2, 70.0, STRAW, -2.2); return
	var first := f.pour == int(f.kind.out[1]); var n := ceili(f.pour * 0.45) if first else 1; if first and f.kind.out[0] == "rubbish": Fx.burst(self, f.thing.mid + Vector3.UP * f.thing.half.y * 0.6, 26, 1.7, Vector2(0.06, 0.045), 4.6, 52.0, SCRAPS, -4.5)
	if first and f.kind.out[0] == "rubbish" and city.fun and city.fun.loose: var b0 := f.bits[0]; _lucky = (_lucky + 1 + _r.randi() % 4) % PRIZES.size(); city.fun.loose.pop(PRIZES[_lucky], b0.global_position + Vector3.UP * 0.5, b0.linear_velocity * 0.45 + Vector3.UP * 3.2 + _any())
	if f.guest != "" and f.pour <= 9: var p := f.bits[0].global_position + Vector3.UP * 0.5; folk.come_out(f.guest, p, _aside(p, f.who, f.thing.mid), f.who); f.guest = ""
	f.pour -= n; if moving + _extra + n > MOVING or _left() < n and not _make_room(n): return
	_extra += n
	var from: RumbleBit = null; var bins: Array = f.bits.filter(func(b: RumbleBit) -> bool: return b.part.sort in ["bin", "box"]); if bins.size(): from = bins[f.pour % bins.size()]
	for i in n:
		var p := RumbleParts.paper(_r) if f.kind.out[0] == "news" else RumbleParts.post(_r) if f.kind.out[0] == "post" else RumbleParts.rubbish(_r); var up := from.global_basis.y if from else Vector3.UP; var half := from.part.box.size.y * 0.5 * from.size if from else 0.3; var at := (from.global_position if from else f.thing.mid) + up * half * _r.randf_range(0.4, 1.05) + _any() * Vector3(0.14, 0.05, 0.14)
		spill(p, Transform3D(Basis.from_euler(_any() * PI), at), (from.linear_velocity * _r.randf_range(0.08, 0.62) if first and from else from.linear_velocity * _r.randf_range(0.35, 0.9) if from else Vector3.ZERO) + (up * 0.6 + Vector3.UP * 0.8 + _any() * 0.75) * _r.randf_range(1.4, 3.9), _any() * 9.0)


## The hydrant is off its foot. Three at a time are enough for the waterworks.
func _burst(f: Fallen) -> void:
	waters.assign(waters.filter(func(w: Variant) -> bool: return is_instance_valid(w) and not w.is_queued_for_deletion())); var on := waters.filter(func(w: RumbleWater) -> bool: return w.t < w.end); if on.size() >= RumbleWater.MANY: (on[0] as RumbleWater).stop()
	var m := f.thing.at.origin; var w := RumbleWater.new(); add_child(w); w.start(self, Vector3(m.x, f.thing.mid.y - f.thing.half.y + 0.02, m.z)); waters.append(w)


## Something small lies in the street now: this, from there, with that speed.
func spill(p: RumbleParts.Part, at: Transform3D, v: Vector3, spin := Vector3.ZERO) -> RumbleBit:
	if _left() <= 0: return null
	var b: RumbleBit = spare.pop_back(); b.take(p, Transform3D(at.basis * p.k, at.origin - at.basis * p.at * p.k)); b.show_up(false); b.global_transform = at; b.reset_physics_interpolation(); b.linear_velocity = v; b.angular_velocity = spin; b.was = v; b.till = Time.get_ticks_msec() + LITTER + _r.randi() % 9000; litter.append(b); return b


# ---- noise ---------------------------------------------------------------------------------------------------------------
func _sound(b: RumbleBit, hard: float, struck: bool) -> void:
	var id: String = RumbleParts.SORTS[b.part.sort][0]; if id == "" or b.quiet > _tick: return
	while _noise.size() and _tick - _noise[0] > 120: _noise.remove_at(0)
	if _noise.size() >= LOUD: return
	b.quiet = _tick + (30 if struck else 22); _noise.append(_tick); Sfx.play("loose_" + id, b.global_position, clampf(-17.0 + hard * 2.0 + log(maxf(b.mass, 0.1)) * 1.6, -26.0, 2.0), _r.randf_range(0.9, 1.12))
