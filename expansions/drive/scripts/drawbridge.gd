class_name Drawbridge extends Node3D
## The span of the bridge to New Nibbling that goes up: for ships, and for whoever pulls the lever. Two leaves on big pins, with a weight on the tail of each; in front of them gates, two lamps that take turns, and a slow bell.
## Shut, it is solid in one piece like any other span (MuseBridge). Only for as long as it is open its leaves are solid themselves.
## Half open it is a ramp, and it stays like that for a while. A car does not roll up there on its box: how high it stands on a leaf, how it flies and where it lands is worked out here (ride, settle). Nobody is ever caught, crushed or dropped through the road: who falls in the gap gets wet.
## Its own frame: x to the right for whoever drives to the city, y up from the road, z back to the town; 0 is the middle of the channel.

signal opened(why: String)
signal shut
signal jumped(h: Human, metres: float)

static var now: Drawbridge			# the one there is. Cars and ships ask it
enum { SHUT, WARN, ARMS, CLEAR, RISE, HOLD, UP, SINK, LIFT }
const LEAF := MuseBridge.LEAF
const RAMP := deg_to_rad(20.0)		# as steep as a good ramp: the gap is 1.7 metres wide then, and the ends are 4.8 metres up
const WIDE := deg_to_rad(78.0)		# for ships
const SLIP := deg_to_rad(23.0)		# on anything steeper nothing stays, it slides back to the road; and it goes no further up than LEAN before the last one has got off
const LEAN := deg_to_rad(27.0)
const CLEARED := deg_to_rad(64.0)	# from here on masts fit through
const PACE := deg_to_rad(4.2)		# a second, for people,
const HASTE := deg_to_rad(8.5)		# and with a ship waiting
const TELL := 3.6					# seconds of bell and lamps before anything moves,
const ARM := 2.4					# for the gates,
const LEAVE := 8.0					# and for everybody to get off the leaves, at most. Whoever stays goes up with them
const STAY := 28.0					# so long it stays a ramp,
const LONGEST := 80.0				# and never longer than this, however many are just coming up to it
const STROKE := 1.65				# seconds from one stroke of the bell to the next
const GATE := LEAF + 8.5
const LINE := LEAF + 10.0			# where one stops
const DECK := 6.26					# half the road, from rail to rail
const NOSE := 1.36					# from the middle of a car to its axles
const HIND := 1.30
const G := 18.0
const SITS := -0.03				# a car's own zero, below its box, to the road
const SLOTS := 10.4					# half of the way through for ships, from fender to fender
const LEFT := 15.0					# seconds that a ship may lie below the leaves with nobody at the wheel
const STREAM := 2.0				# and then the current takes it along, so many metres a second

var main: Main
var city: MuseCityAdapter
var state := SHUT
var why := ""						# who it opens for: "lever", "ship" or "boat"
var tilt := 0.0					# how far the leaves are up
var rate := 0.0
var inv: Transform3D
var levers: Array[Lever] = []
var guests: Array = []				# those who want to pass below, besides the ship: each says whether it is coming and whether it is through (TallBoat)
var _for := 0.0					# seconds in this state
var _left := 0.0					# seconds it stays a ramp
var _held := 0.0
var _gone := 0.0					# since the ship was seen near for the last time
var _rest := 0.0
var _stream := 0.0					# where it takes it: 1 out to sea, -1 into the bay
var _carries := false
var _leaves: Array[AnimatableBody3D] = []
var _cogs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _knock := [0.0, 0.0]			# how far each gate has been pushed aside,
var _knock_v := [0.0, 0.0]
var _bells: Array[Node3D] = []
var _down := 0.0					# the gates: 0 up, 1 across the road
var _eyes: Array[StandardMaterial3D] = []		# the two lamps, left and right
var _shine: Array[OmniLight3D] = []
var _ships_eye: StandardMaterial3D	# what the ships see: red, or green
var _lamps: Array[OmniLight3D] = []
var _panes: StandardMaterial3D
var _ring := 0.0
var _swing := 0.0
var _hum: AudioStreamPlayer
var _hum_db := -80.0
var _trips := {}					# car -> Trip
var _feet := {}					# Human -> where they took off


func setup(m: Main, c: MuseCityAdapter) -> void:
	main = m; city = c; process_physics_priority = -20; var a := MuseBridge.PATH[MuseBridge.DRAW]; var b := MuseBridge.PATH[MuseBridge.DRAW + 1]; var back := (a - b).normalized()
	transform = Transform3D(Basis(Vector3.UP.cross(back), Vector3.UP, back), (a + b) * 0.5); inv = transform.affine_inverse()
	for k in 2:
		var at := _hinge(k); NibbleDrive.put(self, "pier", at); NibbleDrive.put(self, "cabin", at * Transform3D(Basis(), Vector3(10.2, -0.58, 3.25)))
		var l := AnimatableBody3D.new(); l.name = "Leaf%d" % k; l.sync_to_physics = false; l.collision_layer = 0; l.collision_mask = 0; l.transform = at; add_child(l); NibbleDrive.fill(l, "leaf"); var g := NibbleDrive.put(l, "leaf", Transform3D.IDENTITY, "leaf", false); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; _leaves.append(l)
		for s: float in [1.0, -1.0]: var cog := NibbleDrive.put(self, "pinion", at * Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(7.03 * s, -3.46, 1.84)), "leaf", false); _cogs.append(cog)
		_roadside(at, k)
	_ships_eye = NibbleDrive.glass(Color(1.0, 0.10, 0.06)); _ships_eye.emission_energy_multiplier = 1.6
	for l in _leaves: for s: float in [-1.0, 1.0]: var g := MeshInstance3D.new(); g.name = "ShipsLamp"; var q := SphereMesh.new(); q.radius = 0.075; q.height = 0.19; q.radial_segments = 16; q.rings = 8; g.mesh = q; g.material_override = _ships_eye; g.position = Vector3(s * 6.66, 1.345, -LEAF + 0.45); l.add_child(g)
	for car: MuseRoadCar in get_tree().get_nodes_in_group("city_cars"): meet(car)
	now = self


## What stands beside the road in front of each leaf: the gate, the mast with the lamps and the bell, and the lever.
func _roadside(at: Transform3D, k: int) -> void:
	var x := 6.94; NibbleDrive.put(self, "gate_post", at * Transform3D(Basis(), Vector3(x, 0, 8.5))); NibbleDrive.put(self, "mast", at * Transform3D(Basis(), Vector3(x, 0, 9.8)))
	var arm := NibbleDrive.put(self, "gate_arm", at * Transform3D(Basis(), Vector3(x, 1.22, 8.5)), "leaf", false); arm.set_meta("at", arm.transform); _arms.append(arm)
	var bell := NibbleDrive.put(self, "bell", at * Transform3D(Basis(), Vector3(x + 0.46, 3.755, 9.8)), "leaf", false); bell.set_meta("at", bell.transform); _bells.append(bell)
	if _eyes.is_empty(): for i in 2: _eyes.append(NibbleDrive.glass(Color(1.0, 0.13, 0.05)))
	for i in 2:
		var g := MeshInstance3D.new(); g.name = "Eye"; var q := SphereMesh.new(); q.radius = 0.132; q.height = 0.11; q.is_hemisphere = false; q.radial_segments = 28; q.rings = 10; g.mesh = q; g.material_override = _eyes[i]; g.transform = at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x + (-0.38 if i == 0 else 0.38), 3.02, 9.8 + 0.165)); add_child(g)
	var o := OmniLight3D.new(); o.position = at * Vector3(x - 0.2, 3.0, 10.5); o.omni_range = 7.0; o.light_color = Color(1.0, 0.20, 0.10); o.light_energy = 0.0; o.visible = false; o.distance_fade_enabled = true; o.distance_fade_begin = 90.0; add_child(o); _shine.append(o)
	NibbleDrive.put(self, "lever_post", at * Transform3D(Basis(), Vector3(x, 0, 10.9))); var l := Lever.new(); l.name = "Lever%d" % k; l.bridge = self; l.transform = at * Transform3D(Basis(), Vector3(x, 0.98, 10.9)); add_child(l); levers.append(l)
	# light in the cabin, and a lamp over the line where one stops
	if _panes == null: _panes = StandardMaterial3D.new(); _panes.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _panes.albedo_color = Color(0.62, 0.78, 0.82, 0.16); _panes.roughness = 0.06; _panes.metallic_specular = 0.9; _panes.emission_enabled = true; _panes.emission = Color(1.0, 0.72, 0.38); _panes.emission_energy_multiplier = 0.0
	var w := NibbleDrive.put(self, "cabin_glass", at * Transform3D(Basis(), Vector3(10.2, -0.58, 3.25)), "bridge", false); w.material_override = _panes; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q: Array in [[Vector3(10.2, 1.55, 3.25), 4.5, 1.1], [Vector3(-5.9, 4.6, 10.5), 15.0, 1.6]]: var n := OmniLight3D.new(); n.position = at * (q[0] as Vector3); n.omni_range = q[1]; n.light_color = Color(1.0, 0.78, 0.50); n.light_energy = 0.0; n.visible = false; n.set_meta("full", q[2]); n.distance_fade_enabled = true; n.distance_fade_begin = 110.0; n.distance_fade_length = 40.0; n.light_specular = 0.3; add_child(n); _lamps.append(n)
	var t := at * Transform3D(Basis(Vector3.UP, PI), Vector3(-6.95, 0, 10.5)); NibbleDrive.put(self, "lamp", t); var bulb := NibbleDrive.put(self, "lamp_glass", t, "bridge", false); bulb.material_override = (get_parent() as NibbleDrive)._bulbs


func _exit_tree() -> void: if now == self: now = null
func _hinge(k: int) -> Transform3D: return Transform3D(Basis(), Vector3(0, 0, LEAF)) if k == 0 else Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -LEAF))
func set_lamps(power: float) -> void:
	for l in _lamps: l.visible = power > 0.01; l.light_energy = power * float(l.get_meta("full"))
	_panes.emission_energy_multiplier = power * 0.35


# ---- what it does ------------------------------------------------------------------------------------------------------------------
func is_shut() -> bool: return tilt <= 0.0
func busy() -> bool: return state != SHUT
## Whoever comes by road has to wait at the line.
func stops() -> bool: return state != SHUT and not (state == LIFT and _down < 0.35)
## Somebody asks for it. False: not now.
func ask(who: String) -> bool:
	if state == SHUT and _rest <= 0.0:
		why = who; _go(WARN); opened.emit(who); if who == "ship" and main.playing and main.ship.helmsman: main.ui.tell(main.ship.helmsman.player, "They have seen you. The bridge is opening!", 5.0)
		return true
	if who == "ship" and state != LIFT or who == "boat" and state in [WARN, ARMS, CLEAR, UP]: why = who; if state in [HOLD, SINK]: _go(RISE)		# a small boat waits until those who jump have had enough
	return false
## The lever once more: down again.
func close() -> void: if state == HOLD: _go(SINK)


func _go(to: int) -> void: state = to; _for = 0.0
func _physics_process(dt: float) -> void:
	_for += dt; _rest = maxf(_rest - dt, 0.0); var want := 0.0
	if Engine.get_physics_frames() % 20 == 0 or state == UP: _look_for_ships(dt if state == UP else dt * 20.0)
	match state:
		SHUT: pass
		WARN: if _for > TELL: _go(ARMS); _play("bridge_gate", -6.0)
		ARMS: _down = minf(_down + dt / ARM, 1.0); if _down >= 1.0: _go(CLEAR)
		CLEAR:
			if (_for > 0.8 and not _anybody()) or _for > LEAVE: _swap(true); _held = 0.0; _left = STAY; _go(RISE); _play("bridge_start", -2.0)
		RISE:
			var to := RAMP if why == "lever" else WIDE; if to > RAMP and tilt > RAMP and tilt < LEAN + 0.002 and _anybody(): to = LEAN
			want = _pace(to, dt); if tilt >= RAMP - 0.0005 and why == "lever": _go(HOLD); _left = STAY; _play("bridge_stop", -4.0)
			elif tilt >= WIDE - 0.0005: _go(UP); _gone = 0.0; _play("bridge_stop", -4.0)
		HOLD:
			_held += dt; _left -= dt; if _held < LONGEST and _left < 4.0 and _run_up(): _left = 4.0
			if _left <= 0.0: _go(SINK); _play("bridge_start", -4.0)
		UP: if _for > 6.0 and _gone > 2.5 and not below(): _go(SINK); _play("bridge_start", -4.0)
		SINK:
			if why != "lever" and below(): want = 0.0
			elif why != "lever" and tilt > RAMP + 0.0005: want = -_pace(RAMP, dt)
			elif why != "lever":		# as steep as the ramp again: it waits there for a moment if somebody is near who might want to jump
				why = "lever"; if _close_by(): _left = 9.0; _held = 0.0; _go(HOLD)
			elif tilt < deg_to_rad(13.0) and _for < 40.0 and _between(): want = 0.0
			else: want = -_pace(0.0, dt); if tilt <= 0.0005: _land()
		LIFT: _down = maxf(_down - dt / ARM, 0.0); if _down <= 0.0: _rest = 2.5; why = ""; _go(SHUT); shut.emit()
	if _down < 1.0 and _down > 0.0 and state in [WARN, SHUT]: _down = maxf(_down - dt / ARM, 0.0)
	rate = move_toward(rate, want, dt * deg_to_rad(3.4)); if want == 0.0 and state in [HOLD, UP, SHUT, LIFT]: rate = 0.0
	if rate != 0.0: tilt = clampf(tilt + rate * dt, 0.0, WIDE); _pose()
	if tilt > SLIP: _slide()
	if tilt > 0.0 or not _feet.is_empty(): _leaps()
	if state != SHUT or _for < 9.0 or _down > 0.0: _gates(dt); _signals(dt)		# shut for a while: the gates stand still and the lamps are out


## How fast it turns to get there: gently off and gently in.
func _pace(to: float, _dt: float) -> float: var most := PACE if why == "lever" and tilt <= RAMP + 0.01 else HASTE; return minf(most, sqrt(2.0 * deg_to_rad(3.0) * absf(to - tilt)) + deg_to_rad(0.12)) * (1.0 if absf(to - tilt) > 0.0002 else 0.0)


func _pose() -> void:
	for k in 2: _leaves[k].transform = _hinge(k) * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3.ZERO)
	for i in _cogs.size(): var s := 1.0 if i % 2 == 0 else -1.0; _cogs[i].transform.basis = _hinge(i / 2).basis * Basis(Vector3.RIGHT, -tilt * 8.33) * Basis(Vector3.UP, 0.0 if s > 0.0 else PI)


## From one piece to the leaves, and back again: both lie in the same place at that moment, so nobody notices.
func _swap(open: bool) -> void:
	for b: StaticBody3D in MuseBridge.draw.shut: b.collision_layer = 0 if open else 1
	for b: StaticBody3D in MuseBridge.draw.open: b.collision_layer = 1 if open else 0
	for l in _leaves: l.collision_layer = 1 if open else 0


func _land() -> void:
	tilt = 0.0; rate = 0.0; _pose()
	for h in Human.all:		# somebody hanging just there comes up on to the road
		var q := inv * h.global_position; if absf(q.x) < DECK and absf(q.z) < LEAF and q.y < 0.02 and q.y > -1.75 and h.state in [Human.WALK, Human.FLOP]: h.global_position.y = transform.origin.y + 0.06; h.velocity = Vector3.ZERO
	_swap(false); _play("bridge_shut", 0.0); _go(LIFT)
	for h in Human.all: if h.camera and h.global_position.distance_to(global_position) < 30.0: h.camera.shake(0.12)


# ---- who is where --------------------------------------------------------------------------------------------------------------------
## How high the road is at z, or -INF over the gap.
func top(z: float) -> float:
	var s := absf(z); if s >= LEAF or tilt <= 0.0: return 0.0
	return (LEAF - s) * tan(tilt) if s >= LEAF * (1.0 - cos(tilt)) else -INF
func gap() -> float: return 2.0 * LEAF * (1.0 - cos(tilt))


## On a leaf, or just above one.
func _on_it(p: Vector3, more := 0.0) -> bool:
	var q := inv * p; if absf(q.x) > 7.0 or absf(q.z) > LEAF + more: return false
	var t := top(q.z); return q.y > (t if t > -INF else LEAF * sin(tilt)) - 1.0 and q.y < LEAF * sin(tilt) + 3.2
func _anybody() -> bool:
	for h in Human.all: if h.city_car == null and h.aboard == null and _on_it(h.global_position, 0.5): return true
	for car: MuseRoadCar in get_tree().get_nodes_in_group("city_cars"): if absf(car.global_position.x - global_position.x) < 24.0 and _on_it(car.global_position, 2.4): return true
	return get_tree().get_nodes_in_group("beasts").any(func(b: Node3D) -> bool: return _on_it(b.global_position))
## Somebody is about to fall through where the leaves meet: they wait for that.
func _between() -> bool:
	var edge := gap() * 0.5 + 0.7; var hit := func(p: Vector3) -> bool: var q := inv * p; return absf(q.x) < DECK and absf(q.z) < edge and q.y < LEAF * sin(tilt) + 0.3 and q.y > -3.4
	for h in Human.all: if h.city_car == null and not h.is_on_floor() and h.state != Human.HELICOPTER and hit.call(h.global_position): return true
	return _trips.keys().any(func(c: MuseRoadCar) -> bool: return is_instance_valid(c) and hit.call(c.global_position))
func _close_by() -> bool: return Human.all.any(func(h: Human) -> bool: var q := inv * h.global_position; return absf(q.x) < 8.0 and absf(q.z) < 70.0 and q.y > -1.0 and h.aboard == null)
## Somebody is coming to jump.
func _run_up() -> bool:
	for h in Human.all:
		var q := inv * h.global_position; if absf(q.x) > 7.0 or absf(q.z) > 75.0 or q.y < -1.0: continue
		var v: Vector3 = inv.basis * (h.city_car.velocity if h.city_car else h.velocity); if -v.z * signf(q.z) > 2.5 or (_trips.has(h.city_car) and absf(h.city_car.speed) > 0.5): return true
	return false


## Anything afloat below the leaves.
func below() -> bool:
	if main.ship and _afloat(Vector3(main.ship.at.x, 0, main.ship.at.y), 24.0): return true
	return guests.any(func(g: Object) -> bool: return is_instance_valid(g) and _afloat(g.global_position, 14.0))
func _afloat(p: Vector3, far: float) -> bool: var q := inv * p; return absf(q.x) < far and absf(q.z) < LEAF + 8.0


func _look_for_ships(dt: float) -> void:
	var near := ""; var s := main.ship
	if s and s.under_way():
		var q := inv * Vector3(s.at.x, 0, s.at.y); var v := inv.basis * (s.way() * s.speed); var meets := q.z - v.z * q.x / v.x if absf(v.x) > 0.4 else INF; var comes := v.x * q.x < 0.0 and absf(v.x) > 0.8
		if (comes and absf(q.x) < clampf(absf(v.x) * 24.0, 60.0, 330.0) and absf(meets) < 34.0) or (absf(q.x) < 62.0 and absf(q.z) < 44.0 and not (state == UP and v.x * q.x > 0.0 and absf(q.x) > 26.0)): near = "ship"
	if near == "": for g: Object in guests: if is_instance_valid(g) and g.wants(): near = "boat"
	if near == "": _gone += dt
	else: _gone = 0.0; if not (state in [RISE, UP] and why != "lever"): ask(near)


## Too steep to stay on: down to the road.
func _slide() -> void:
	for h in Human.all:
		if h.city_car or h.aboard or not h.state in [Human.WALK, Human.FLOP, Human.DRIVE, Human.SIT] or not _on_it(h.global_position): continue
		var q := inv * h.global_position; var out := transform.basis.z * (1.0 if q.z >= 0.0 else -1.0); if h.state == Human.SIT: h.stand_up()
		if h.is_on_floor() and h.velocity.dot(out) < 4.5: h.pull += out * Human.WEIGHT * 75.0
	for b: Node in get_tree().get_nodes_in_group("beasts"): if b is RigidBody3D and _on_it(b.global_position): var out := transform.basis.z * (1.0 if (inv * b.global_position).z >= 0.0 else -1.0); if b.linear_velocity.dot(out) < 4.0: b.apply_central_impulse(out * b.mass * 0.5)


## On foot or on a scooter: whoever runs off the end of a leaf goes on in the direction it points.
func _leaps() -> void:
	for h: Human in Human.all:
		if h.city_car or h.aboard or h.state not in [Human.WALK, Human.DRIVE, Human.FLOP]: _feet.erase(h); continue
		var q := inv * h.global_position; var side := 1.0 if q.z >= 0.0 else -1.0
		if h.is_on_floor():
			if _feet.has(h) and _feet[h].flying: _landed(h, _feet[h], q); _feet.erase(h)
			if absf(q.x) < 7.0 and absf(q.z) < LEAF and q.y > top(q.z) - 0.4 and tilt > deg_to_rad(6.0): _feet[h] = { "side": side, "flying": false, "from": q }
			else: _feet.erase(h)
		elif _feet.has(h):
			var f: Dictionary = _feet[h]; var v := inv.basis * h.velocity; var fast: float = -v.z * f.side
			if not f.flying and q.z * f.side < LEAF * (1.0 - cos(tilt)) + 0.45 and fast > 1.5: f.flying = true; f.from = q; h.velocity.y = maxf(h.velocity.y, 0.0) + fast * tan(tilt) * (1.15 if h.scooter else 1.0); h.floor_snap_length = 0.0
			elif q.y < -2.0: _feet.erase(h); if f.flying: _splash(h)
	for h: Variant in _feet.keys(): if not is_instance_valid(h): _feet.erase(h)


## Over it, or back where they came from.
func _landed(h: Human, f: Dictionary, q: Vector3) -> void: if q.z * float(f.side) < 0.0: _tell_jump(h, Vector2(q.x - f.from.x, q.z - f.from.z).length())
func _tell_jump(h: Human, far: float) -> void:
	var best := float(Save.state.stats.get("bridge_jump", 0.0)); var metres := snappedf(far, 0.1); var record := metres > best + 0.05; if record: Save.state.stats["bridge_jump"] = metres; Save.touch()
	jumped.emit(h, metres); var more := (get_parent() as NibbleDrive).counted(h); if main.playing: main.ui.tell(h.player, ("%.1f metres! %s\n%s" % [metres, "Nobody has ever jumped further!" if record and best > 0.0 else "Over the gap!" if record else "Your best is %.1f." % best, more]).strip_edges(), 4.5 if more == "" or more.begins_with("●") else 7.0)
	if record: Fx.confetti(main.world, h.global_position + Vector3.UP * 1.5)
func _splash(h: Human) -> void: if main.playing: main.ui.tell(h.player, "Splash! A longer run-up, and it will work.", 4.0)


# ---- cars ----------------------------------------------------------------------------------------------------------------------------
class Trip:
	var side := 1.0				# the leaf it is on: 1 the town's, -1 the city's
	var flying := false
	var up := 0.0				# metres a second, in the air
	var nose := 0.0
	var roll := 0.0
	var turn := 0.0				# how fast its nose drops
	var from := Vector3.ZERO
	var high := 0.0				# how high it stood the last time, in the bridge's frame
	var k := 1.0				# what of its speed is left on the level
	var back := 0.0				# how fast it slides back to the road
	var jump := false
	var off := 1.0				# from which leaf,
	var go := Vector3.ZERO		# and where to
	var caught := false			# its first wheels are on the other leaf already


## Leaves are not in the way of cars: what carries a car up there is ride().
func meet(car: MuseRoadCar) -> void: for l in _leaves: car.add_collision_exception_with(l); l.add_collision_exception_with(car)


## A car asks this before it moves. True: it is on a leaf that is up, or in the air over the gap, and its velocity is set; after it has moved it calls settle(). gas: -1 to 1, or NAN when nobody drives it.
func ride(car: MuseRoadCar, dt: float, gas := NAN) -> bool:
	if tilt <= 0.0 and _trips.is_empty(): return false
	var q := inv * car.global_position; var t: Trip = _trips.get(car); var f := inv.basis * car._front(); var h1 := q + f * NOSE; var h2 := q - f * HIND; var off := minf(absf(h1.z), absf(h2.z)) >= LEAF
	if is_nan(gas) or tilt > SLIP: off = absf(q.z) - 2.3 * absf(f.z) - absf(f.x) >= LEAF + 0.15		# whoever slides goes on until no bumper is over the edge
	if t == null:
		if tilt <= 0.0 or absf(q.x) > DECK or off or absf(q.z) > LEAF + 2.6 or q.y < -0.6 or q.y > LEAF * sin(tilt) + 1.6: return false
		t = Trip.new(); t.side = 1.0 if q.z >= 0.0 else -1.0; t.high = q.y; _trips[car] = t
	elif not is_finite(q.y) or absf(q.z) > LEAF + 14.0 or q.y < minf(LEAF * sin(tilt) - 3.2, -0.7) or (not t.flying and (tilt <= 0.0 or off)): _done(car, t, q); return false
	if t.flying:
		t.up -= G * dt; car.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; car.velocity = t.go + Vector3.UP * t.up; return true
	var hill := 1.0 if absf(q.z) < LEAF else 0.0; var lean := -f.z * t.side * hill		# 1: straight up the leaf
	t.k = cos(tilt * absf(lean))
	if not is_nan(gas) and absf(gas) < 0.1 and tilt > deg_to_rad(5.0): car.speed -= lean * sin(tilt) * 9.0 * dt * (0.0 if absf(car.speed) < 0.3 and tilt < SLIP and car.driver and (car.driver.held("flop") or car.driver.held("jump")) else 1.0)
	var out := 0.0; if is_nan(gas) and tilt > deg_to_rad(4.0): out = 2.6
	if tilt > SLIP: out = 5.5
	t.back = move_toward(t.back, out, dt * 5.0)
	var v := inv.basis * (car._front() * car.speed * t.k); v.z += t.back * t.side; if t.back > 0.3: _room(car, t.side, t.back * dt)
	# the leaf has railings of its own
	var half := 0.95 * absf(f.z) + 2.15 * absf(f.x); var room := maxf(DECK - 0.04 - half, 0.0); if q.x > room and v.x > 0.0 or q.x < -room and v.x < 0.0: v.x = -signf(q.x) * minf((absf(q.x) - room) * 6.0, 1.5)
	car.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; car.velocity = transform.basis * Vector3(v.x, 0.0, v.z); return true


## Whoever has got down before makes room for the next one.
func _room(car: MuseRoadCar, side: float, step: float, deep := 0) -> void:
	var q := inv * car.global_position
	for o: MuseRoadCar in get_tree().get_nodes_in_group("city_cars"):
		if o == car or _trips.has(o) or absf(o.global_position.y - global_position.y) > 1.0: continue
		var p := inv * o.global_position; var far := (p.z - q.z) * side; if far < 0.5 or far > 4.9 or absf(p.x - q.x) > 1.95: continue
		if deep < 4: _room(o, side, step, deep + 1)
		o.move_and_collide(transform.basis.z * side * step); if o.ai: o._strayed = true


## Where it stands now that it has moved, and whether that is still on something.
func settle(car: MuseRoadCar, dt: float) -> void:
	var t: Trip = _trips.get(car); car.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED; if t == null: return
	var q := inv * car.global_position; var f := inv.basis * car._front(); var h1 := q + f * NOSE; var h2 := q - f * HIND; var go := inv.basis * car.velocity
	if t.flying: _fly(car, t, q, h1, h2, dt); return
	car.velocity.y = 0.0; car.speed = 0.0 if absf(car.speed) < 0.03 else (car.speed - t.back * t.side * f.z) / maxf(t.k, 0.3)		# without what it slides
	var edge := LEAF * (1.0 - cos(tilt)); var tip := LEAF * sin(tilt); var fast := maxf(-go.z * t.side, 0.0); var s1 := h1.z * t.side; var s2 := h2.z * t.side; var ahead := minf(s1, s2)
	var y := [0.0, 0.0]; var held := [true, true]; var s := [s1, s2]
	for i in 2:
		if s[i] >= LEAF or s[i] <= -LEAF: y[i] = 0.0
		elif s[i] >= edge: y[i] = (LEAF - s[i]) * tan(tilt)
		else:		# past the end of its own leaf
			var over: float = edge - s[i]; var line: float = tip + over * tan(tilt) - 9.0 * pow(over / maxf(fast, 0.6), 2.0)
			if s[i] <= -edge:
				var there: float = (LEAF + s[i]) * tan(tilt); held[i] = t.caught or (line <= there + 0.02 and line >= there - 0.45) or tilt < deg_to_rad(4.0); y[i] = there if held[i] else line
			else: held[i] = edge < 0.12; y[i] = tip if held[i] else line
	var a := 0 if s1 <= s2 else 1; var b := 1 - a		# a goes first
	if not held[a] and s[b] < edge and s[b] > -edge or (not held[a] and y[a] < tip - 1.9 and q.z * t.side < edge): _take_off(car, t, q, go, fast, bool(held[a])); _stand(car, t, (y[0] * HIND + y[1] * NOSE) / (NOSE + HIND), dt); return
	t.caught = held[a] and s[a] <= -edge
	if t.caught and s[b] < edge:		# across, wheel by wheel
		if s[b] > -edge: y[b] = tip
		else: t.side = -t.side; t.caught = false
	var high: float = (y[0] * HIND + y[1] * NOSE) / (NOSE + HIND); var grade := tan(tilt) * -t.side if absf(q.z) < LEAF and absf(q.z) > edge else 0.0; var r := inv.basis * car.global_basis.x
	t.nose = lerpf(t.nose, atan2(y[0] - y[1], NOSE + HIND), 1.0 - exp(-dt * 26.0)); t.roll = lerpf(t.roll, atan(grade * r.z), 1.0 - exp(-dt * 20.0)); _stand(car, t, high, dt)


func _stand(car: MuseRoadCar, t: Trip, high: float, _dt: float) -> void: t.high = high; car.global_position.y = transform.origin.y + high + SITS; car.nose = t.nose; car.bank = t.roll


func _take_off(car: MuseRoadCar, t: Trip, q: Vector3, go: Vector3, fast: float, _half: bool) -> void:
	t.flying = true; t.caught = false; t.from = q; t.off = t.side; t.up = fast * tan(tilt); t.turn = clampf(1.0 - fast / 7.0, 0.0, 1.0) * 1.9; t.jump = fast > 2.0; t.go = transform.basis * Vector3(go.x, 0.0, go.z)
	if fast > 6.0: _play_at("bridge_jump", car.global_position, -4.0); for h in car._users(): if h.camera: h.camera.shake(0.1)


## In the air: until some wheel is on a leaf or on the road, or it is below them both.
func _fly(car: MuseRoadCar, t: Trip, q: Vector3, h1: Vector3, h2: Vector3, dt: float) -> void:
	var half := 1.1; if absf(q.z) < LEAF and q.y > top(q.z) - 0.5 and absf(q.x) > DECK - half: car.global_position = transform * Vector3(signf(q.x) * (DECK - half), q.y, q.z)
	var g1 := top(h1.z); var g2 := top(h2.z); var ground := -INF
	if g1 > -INF and g2 > -INF: ground = (g1 * HIND + g2 * NOSE) / (NOSE + HIND)
	elif g1 > -INF: ground = g1 - sin(t.nose) * NOSE
	elif g2 > -INF: ground = g2 + sin(t.nose) * HIND
	ground += SITS; var fell := t.up * dt; var level := atan2(t.up, maxf(Vector2(car.velocity.x, car.velocity.z).length(), 3.0)) * 0.72 - t.turn * 0.9; t.nose = lerpf(t.nose, clampf(level, -1.25, 0.5), 1.0 - exp(-dt * (2.4 + t.turn * 2.0))); t.roll = lerpf(t.roll, 0.0, 1.0 - exp(-dt * 4.0))
	if t.up <= 0.0 and q.y <= ground + 0.02 and q.y - fell >= ground - 0.75:
		var hard := -t.up; t.flying = false; t.side = 1.0 if q.z >= 0.0 else -1.0; car.speed = t.go.dot(car._front()); car.velocity.y = 0.0; _stand(car, t, ground - SITS, dt); car.squash = clampf(hard * 0.016, 0.0, 0.17)
		if hard > 3.0: Fx.dust(main.world, car.global_position); _play_at("bridge_land", car.global_position, -3.0); for h in car._users(): if h.camera: h.camera.shake(clampf(hard * 0.025, 0.1, 0.4))
		if hard > 5.0 and car.harm < 0.5: car.hurt(minf((hard - 4.0) * 0.007, 0.05), car.global_position, Vector3.UP, car.driver)		# (crash) its springs remember that
		var far := Vector2(q.x - t.from.x, q.z - t.from.z).length(); if t.jump and q.z * t.off < 0.0 and far > 2.0: for h in car._users(): _tell_jump(h, far)
		t.jump = false; return
	t.high = q.y; car.nose = t.nose; car.bank = t.roll


func _done(car: MuseRoadCar, t: Trip, q: Vector3) -> void:
	_trips.erase(car); car.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	if t.flying and q.y < 0.0:
		car.velocity.y = t.up; if t.jump: for h in car._users(): _splash(h)
	elif q.y > -0.6 and absf(q.y) < 0.5: car.velocity.y = 0.0


# ---- gates, lamps, bell ---------------------------------------------------------------------------------------------------------------
func _gates(dt: float) -> void:
	for k in 2:
		var sign_ := 1.0 if k == 0 else -1.0; var push := 0.0
		if _down > 0.2:
			for p: Array in _movers():
				var q: Vector3 = inv * (p[0] as Vector3); var x := q.x * sign_; var z := q.z * sign_ - GATE; if x < -0.9 or x > 6.6 or absf(q.y) > 2.0: continue
				var r: float = p[1]; if absf(z) < r + 0.25: var v := (inv.basis * (p[2] as Vector3)).z * sign_; push = -1.0 if (v if absf(v) > 0.3 else z) < 0.0 else 1.0; if _knock[k] * push < 0.25 and v * push > 2.0: _play_at("bridge_arm", p[0], -8.0)
		var to := push * 1.15; _knock_v[k] += ((to - _knock[k]) * (90.0 if push != 0.0 else 14.0) - _knock_v[k] * (12.0 if push != 0.0 else 3.4)) * dt; _knock[k] += _knock_v[k] * dt
		if absf(_knock[k]) < 0.0005 and absf(_knock_v[k]) < 0.0005: _knock[k] = 0.0; _knock_v[k] = 0.0
		var up := deg_to_rad(82.0) * (1.0 - smoothstep(0.0, 1.0, _down)); var at: Transform3D = _arms[k].get_meta("at"); _arms[k].transform = at * Transform3D(Basis(Vector3.UP, _knock[k] * smoothstep(0.2, 0.6, _down)) * Basis(Vector3.BACK, -up), Vector3.ZERO)


## Everybody who could run into a gate: where, how big, how fast.
func _movers() -> Array:
	var out := []; for h in Human.all: if h.city_car == null and h.global_position.distance_to(global_position) < 60.0: out.append([h.global_position, 0.8 if h.scooter else 0.35, h.velocity])
	for car: MuseRoadCar in get_tree().get_nodes_in_group("city_cars"): if (car.driver or car.passenger or absf(car.speed) > 0.3) and car.global_position.distance_to(global_position) < 60.0: out.append([car.global_position, 2.15, car.velocity])
	return out


func _signals(dt: float) -> void:
	var on := state != SHUT and not (state == LIFT and _for > 1.0); _swing = _swing + dt if on else 0.0
	for i in 2: _eyes[i].emission_energy_multiplier = move_toward(_eyes[i].emission_energy_multiplier, (0.5 - 0.5 * cos(TAU * (_swing / 3.0 + i * 0.5))) * 4.2 if on else 0.0, dt * 6.0)
	for l in _shine: l.light_energy = move_toward(l.light_energy, 0.55 if on else 0.0, dt * 0.5); l.visible = l.light_energy > 0.0
	var green := state == UP or (state == RISE and tilt > CLEARED); _ships_eye.emission = _ships_eye.emission.lerp(Color(0.10, 1.0, 0.30) if green else Color(1.0, 0.10, 0.06), 1.0 - exp(-dt * 3.0)); _ships_eye.albedo_color = _ships_eye.emission.darkened(0.3)
	var rings := state in [WARN, ARMS, CLEAR, RISE, SINK]; _ring -= dt
	if rings and _ring <= 0.0: _ring = STROKE; for b in _bells: _play_at("bridge_bell", b.global_position, -7.0)
	var a := sin((STROKE - _ring) * TAU / STROKE * 1.5) * 0.42 * exp(-(STROKE - _ring) * 1.1) if _ring > -2.0 else 0.0
	for b in _bells: b.transform = (b.get_meta("at") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO)


func _process(dt: float) -> void:
	if _hum == null and (DisplayServer.get_name() == "headless" or not ResourceLoader.exists("res://assets/sounds/bridge_motor.ogg")): set_process(false); return
	if _hum == null: var s := (load("res://assets/sounds/bridge_motor.ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis; s.loop = true; _hum = AudioStreamPlayer.new(); _hum.stream = s; _hum.bus = "SFX"; _hum.volume_db = -80.0; add_child(_hum)
	var turns := absf(rate) / PACE; var far := INF; for h in Human.all: far = minf(far, h.global_position.distance_to(global_position) - 10.0)
	var to := -80.0 if turns < 0.02 or far > 170.0 or not main.playing else -6.0 - 20.0 * log(maxf(far, 14.0) / 14.0) / log(10.0) - 12.0 * smoothstep(100.0, 170.0, far); _hum_db = move_toward(_hum_db, to, dt * (90.0 if to > _hum_db else 60.0)); _hum.volume_db = _hum_db; _hum.pitch_scale = clampf(0.72 + 0.28 * turns, 0.6, 1.25)
	if _hum_db > -60.0 and not _hum.playing: _hum.play()
	elif _hum_db <= -60.0 and _hum.playing: _hum.stop()


func _play(id: String, db: float) -> void: _play_at(id, global_position, db)
func _play_at(id: String, at: Vector3, db: float) -> void: Sfx.play(id, at, db)


# ---- ships ----------------------------------------------------------------------------------------------------------------------------
## For a point of a ship's hull (x, z of the world): which way out if it is under the bridge, as Ship.gd wants to know it. Through the open leaves it may go.
func fend(w: Vector2, from: Vector2) -> Vector2:
	var feet := (get_parent() as NibbleDrive).way.fend(w); if feet != Vector2.ZERO: return feet		# the boards that stand in the water
	for g: Object in guests: var o := w - Vector2(g.global_position.x, g.global_position.z); if o.length() < 7.0: return o.normalized() * clampf((7.0 - o.length()) * 0.6 + 0.1, 0.0, 1.5)
	var p := Vector3(w.x, 0, w.y); var c := MuseBridge.closest(p); var off := Vector2(w.x - c.x, w.y - c.z); if off.length() > 13.5: return Vector2.ZERO
	var q := inv * p
	if absf(q.z) < LEAF + 9.0:
		var free := SLOTS - 0.6 if tilt >= CLEARED else 0.0
		if absf(q.z) < free: return Vector2.ZERO
		if free > 0.0 and absf(q.x) < 13.0 and absf(q.z) < LEAF + 6.0: var side := transform.basis.z * -signf(q.z); return Vector2(side.x, side.z) * clampf((absf(q.z) - free) * 0.6 + 0.2, 0.0, 1.5)		# along the fenders, into the middle
		if absf(q.x) > 12.6: return Vector2.ZERO
		var s := inv * Vector3(from.x, 0, from.y); var out := transform.basis.x * (1.0 if s.x >= 0.0 else -1.0); return Vector2(out.x, out.z) * clampf((12.6 - absf(q.x)) * 0.5 + 0.1, 0.0, 1.5)
	if off.length() > 9.6: return Vector2.ZERO
	var c2 := MuseBridge.closest(Vector3(from.x, 0, from.y)); var away := (from - Vector2(c2.x, c2.z)).normalized(); return away * clampf((9.6 - off.length()) * 0.6 + 0.1, 0.0, 1.5)


## A ship that somebody has left below the leaves does not lie there for ever, or nobody could drive to the city any more: after a while the current takes it along, gently, and out of the channel to the side it was going to.
## It keeps the way of the small boat free as well. How fast it carries it, x and z of the world.
func current(s: Ship) -> Vector2:
	if s.idle <= 0.0: _carries = false; _stream = 0.0
	if s.idle < (LEFT if s.helmsman == null else Ship.DOZES): return Vector2.ZERO
	var q := inv * Vector3(s.at.x, 0, s.at.y); var go := Vector3.ZERO
	if absf(q.x) < 30.0 and absf(q.z) < LEAF + 8.0:
		if _stream == 0.0:
			var v := inv.basis * s.way(); _stream = signf(v.x) if absf(v.x) > 0.2 else 1.0 if q.x >= 0.0 else -1.0
			if guests.any(func(g: Object) -> bool: return is_instance_valid(g) and g.sails and (inv * g.global_position).x * _stream > 0.0): _stream = -_stream		# not where the other one comes from
		go = transform.basis * Vector3((_stream if absf(q.x) < 14.0 and tilt >= CLEARED else 1.0 if q.x >= 0.0 else -1.0) * STREAM, 0.0, clampf(-q.z * 0.2, -0.8, 0.8))
	else:
		_stream = 0.0; for g: Object in guests: if is_instance_valid(g): var o: Vector2 = g.aside(s.at); go += Vector3(o.x, 0, o.y) * STREAM * 0.8
	if go != Vector3.ZERO and not _carries:
		_carries = true; if main.playing: for h in Human.all: if h.global_position.distance_to(s.global_position) < 130.0: main.ui.tell(h.player, "Nobody at the wheel? The current takes the ship along.", 5.0)
	return Vector2(go.x, go.z)


## How fast a ship may come towards the leaves while they are not up yet: it waits in front of them by itself.
func patience(at: Vector2, way: Vector3) -> float:
	var q := inv * Vector3(at.x, 0, at.y); if tilt >= CLEARED or absf(q.z) > LEAF + 6.0 or (inv.basis * way).x * q.x >= 0.0: return INF
	return sqrt(maxf(absf(q.x) - 31.0, 0.0) * 5.0)


## The big lever beside the road, one on either side of the channel.
class Lever extends Node3D:
	var bridge: Drawbridge
	var _arm: MeshInstance3D
	func _ready() -> void: _arm = NibbleDrive.put(self, "lever_arm", Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3.ZERO), "leaf", false); add_to_group("usable")
	func can_use(h: Human) -> bool: return h.state == Human.WALK and h.is_on_floor() and h.global_position.distance_to(global_position - Vector3.UP * 0.98) < 2.5 and (bridge.state == Drawbridge.HOLD or bridge.state == Drawbridge.SHUT and bridge._rest <= 0.0)
	func use_text() -> String: return "Close the bridge" if bridge.state == Drawbridge.HOLD else "Open the bridge"
	func use(h: Human) -> void:
		if not can_use(h): return
		if bridge.state == Drawbridge.HOLD: bridge.close()
		else: bridge.ask("lever"); if bridge.main.playing: bridge.main.ui.tell(h.player, "The bridge is opening. It makes a good ramp!", 5.0)
		bridge._play_at("bridge_lever", global_position, -4.0)
	func _physics_process(dt: float) -> void: var to := -0.5 if bridge.state != Drawbridge.SHUT and bridge.state != Drawbridge.LIFT and bridge.state != Drawbridge.SINK else 0.5; if absf(_arm.rotation.x - to) > 0.001: _arm.rotation.x = lerpf(_arm.rotation.x, to, 1.0 - exp(-dt * 9.0))
