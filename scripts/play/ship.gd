class_name Ship extends Deck
## The Reluctant Pudding, a Dutch ship four hundred years old. Take the wheel and push the stick where you want to go; it gets there when it is ready.
## Near a pier it ties itself up, bow out, so that leaving is only a matter of pushing forward. Anybody may walk about on deck while it sails.

signal arrived(id: String)
enum { MOORED, SAIL, HOME }
const TOP := 13.0
const TOP_FAST := 19.0
const BACK := 3.5
const SINK := 0.4				# how much lower it lies than the model does
const DEEP := 2.6				# metres of water it likes to have under it
const CALLED := 75.0			# this near to a berth it can be told to moor
const EDGE := 760.0				# how far out it will go, measured from the middle of the bay
const DOZES := 45.0				# seconds without a push at the stick, and whoever is at the wheel counts as asleep
static var spec := {}
var world: World
var human: Human
var helmsman: Human
var state := MOORED
var berths: Array = []
var berth := 0
var at := Vector2.ZERO
var yaw := 0.0
var speed := 0.0
var rudder := 0.0				# -1 right .. 1 left
var idle := 0.0					# seconds since somebody last steered it
var visited := {}
var wheel: MeshInstance3D
var lamp: OmniLight3D
var _heave := 0.0; var _pitch := 0.0; var _roll := 0.0
var _path: Array = []			# way home: [from, from yaw, tangent, out in front, berth, berth yaw, seconds, seconds]
var _t := 0.0
var _hop := -1.0				# somebody jumping aboard or ashore: 0..1
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO
var _hop_off := false
var _cool := 0.0
var _bump := 0.0
var _drift := Vector2.ZERO		# where the current takes it, metres a second (Drawbridge.current)
var _trail: Array = []			# where the stern has been: Vector4(x, z, seconds ago, how fast)
var _trail_in := 0.0
var _hull: PackedVector2Array
var _moaned := false
var _told := false


static func launch(w: World, h: Human, plan: Dictionary, where := 0) -> Ship:
	var s := Ship.new(); s.name = "Ship"; s.world = w; s.human = h; s.berths = plan.berths; s.berth = where; w.add_child(s); return s


func _ready() -> void:
	if spec.is_empty(): spec = Data.read("ship")
	sync_to_physics = false; collision_layer = 1; collision_mask = 0; process_physics_priority = -10; add_to_group("usable"); set_meta("surface", "deck")
	for n in ["ship_hull", "ship_rigging", "ship_sails"]: var g := MeshInstance3D.new(); g.mesh = Packs.mesh("ship", n); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; add_child(g)
	wheel = MeshInstance3D.new(); wheel.mesh = Packs.mesh("ship_wheel", "ship_wheel"); wheel.position = _v(spec.wheel) + Vector3.UP * 1.02; add_child(wheel); var wood := Packs.mesh("ship", "ship_hull").surface_get_material(0)
	_plank(Vector3(0, spec.wheel[1] + 0.52, spec.wheel[2] + 0.20), Vector3(0.20, 1.10, 0.16), wood, true)
	for i in 4: _plank(Vector3(0.62 + i * 0.34, 1.66 + (i + 1) * 0.145, 1.4), Vector3(0.35, 0.29 * (i + 1), 1.05), wood, false)		# steps up to the rail
	var ramp := CollisionShape3D.new(); var rs := ConvexPolygonShape3D.new(); var q := PackedVector3Array(); for z: float in [0.86, 1.94]: q.append_array([Vector3(0.30, 1.62, z), Vector3(1.62, 2.82, z), Vector3(2.25, 2.82, z), Vector3(2.25, 1.62, z)])
	rs.points = q; ramp.shape = rs; add_child(ramp)
	var f := PackedVector3Array(); var v: Array = spec.deck; f.resize(v.size() / 3); for i in f.size(): f[i] = Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2])
	var c := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(f); c.shape = sh; add_child(c)
	for m: Array in spec.masts + spec.yards: _pole(_v(m[0]), _v(m[1]), m[2])
	for t: Array in spec.tops: var p := CollisionShape3D.new(); var y := CylinderShape3D.new(); y.radius = t[1]; y.height = 0.14; p.shape = y; p.position = _v(t[0]) - Vector3.UP * 0.07; add_child(p)
	lamp = OmniLight3D.new(); lamp.position = Vector3(0, 5.6, -10.3); lamp.omni_range = 14.0; lamp.light_color = Color(1.0, 0.76, 0.46); lamp.light_energy = 0.0; lamp.visible = false; lamp.distance_fade_enabled = true; lamp.distance_fade_begin = 90.0; add_child(lamp)
	_hull = PackedVector2Array(); for p: Array in [[0, 11.6], [1.4, 8.0], [2.2, 5.0], [2.6, 1.5], [2.6, -2.0], [2.2, -5.5], [1.5, -8.5], [0, -10.2], [-1.5, -8.5], [-2.2, -5.5], [-2.6, -2.0], [-2.6, 1.5], [-2.2, 5.0], [-1.4, 8.0]]: _hull.append(Vector2(p[0], p[1]))
	at = _spot(berth); yaw = _turn(berth); _place(1.0, 0.0); reset_physics_interpolation()


static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _spot(b: int) -> Vector2: return Vector2(berths[b].at[0], berths[b].at[1])
func _turn(b: int) -> float: return deg_to_rad(berths[b].yaw)
func way() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func helm() -> Vector3: return global_transform * _v(spec.helm)
func focus() -> Vector3: return global_transform * Vector3(0, 6.0, -1.0)
func gangway(b: int) -> Vector3: var a := _spot(b); var t := Basis(Vector3.UP, _turn(b)); return Vector3(a.x, 0.0, a.y) + t * Vector3(4.1, 0.05, 1.4)		# the pier end of the plank
func _plank(p: Vector3, size: Vector3, m: Material, solid: bool) -> void:
	var g := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; g.mesh = b; g.position = p; var w := StandardMaterial3D.new(); w.albedo_color = Color(0.30, 0.21, 0.14); w.roughness = 0.8; w.albedo_texture = m.albedo_texture if m is StandardMaterial3D else null; w.uv1_scale = Vector3.ONE * 0.12; g.material_override = w; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; add_child(g)
	if solid: var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; c.position = p; add_child(c)
func _pole(a: Vector3, b: Vector3, r: float) -> void:
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = r; s.height = a.distance_to(b) + r * 2.0; c.shape = s; c.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5); add_child(c)


## Is this spot on board? The air above the decks counts, so that a jump at sea comes down where it began.
func holds(p: Vector3) -> bool: var q := global_transform.affine_inverse() * p; return absf(q.x) < 2.9 and q.z > -10.6 and q.z < 13.5 and q.y > 1.1 and q.y < 24.0
## Is somebody taking it somewhere? One that has been left alone, or whose helmsman is asleep, only lies there.
func under_way() -> bool: return state == SAIL and (absf(speed) > 1.0 or helmsman != null and idle < DOZES)
func berth_for(place: int) -> Vector3: return global_transform * (_v(spec.helm) + [Vector3(0.85, 0.0, 0.25), Vector3(-0.9, 0.0, 0.3), Vector3(0.1, 0.0, 1.2)][place % 3])


# ---- getting on and off ----------------------------------------------------------------------------------------------
func _pier(p: Vector3) -> int:
	for b in berths.size(): var g := gangway(b); if Vector2(p.x - g.x, p.z - g.z).length() < 3.2 and absf(p.y - g.y) < 1.6: return b
	return -1


func can_use(h: Human) -> bool:
	if helmsman or _hop >= 0.0 or _cool > 0.0 or state == HOME: return false
	if h.state == Human.SWIM: return Vector2(h.global_position.x - at.x, h.global_position.z - at.y).length() < 14.0
	return h.state == Human.WALK and (_pier(h.global_position) >= 0 or h.global_position.distance_to(helm()) < 1.9)


func use_text() -> String:
	var b := _pier(human.global_position)
	if human.state == Human.SWIM: return "Climb aboard"
	if b >= 0 and (b != berth or state != MOORED): return "Whistle for the ship"
	return "Set sail" if b >= 0 else "Take the wheel"


func use(h: Human) -> void:
	var b := _pier(h.global_position)
	if h.state != Human.SWIM and b >= 0 and (b != berth or state != MOORED): _whistle(b); return
	h.tongue.let_go(); h.aboard = self; h.ship = self; helmsman = h; h.state = Human.HELM; h.velocity = Vector3.ZERO; _hop = 0.0; _hop_from = h.global_position; _hop_off = false; _cool = 0.5
	if not _moaned: _moaned = true; Bus.toast.emit("Push forward to sail. It is four hundred years old, so be patient.", "")


## It is lying at another pier, or drifting about. It comes round the corner by itself.
func _whistle(b: int) -> void:
	berth = b; var out := Vector2(sin(_turn(b)), cos(_turn(b))); at = _spot(b) + out * 46.0; yaw = _turn(b); speed = 0.0; _trail.clear(); _place(1.0, 0.0); reset_physics_interpolation(); _home(b); Bus.toast.emit("The Reluctant Pudding sighs, and comes.", "")


func _leave_helm(ashore: bool) -> void:
	if ashore: _hop = 0.0; _hop_off = true; _hop_from = helm(); _hop_to = gangway(berth) + Vector3.UP * 0.05; _cool = 0.8; return
	var h := helmsman; helmsman = null; h.ship = null; h.state = Human.WALK; h.velocity = Vector3.ZERO; h.global_position = helm() + Vector3.UP * 0.04; h.aboard = self; _cool = 0.6


## Which berth it could tie up at from here, or -1.
func near_berth() -> int:
	if state != SAIL or absf(speed) > 15.0: return -1
	for b in berths.size(): if at.distance_to(_spot(b)) < CALLED: return b
	return -1


func prompt(who := 0) -> String:
	if _hop >= 0.0 or state == HOME: return ""
	var use_ := Controls.label("use", who)
	if state == MOORED: return "%s  Go ashore" % use_
	var b := near_berth(); return "%s  Moor at %s" % [use_, berths[b].name] if b >= 0 else "%s  Leave the wheel" % use_


## One tick at the wheel, called by the Human.
func carry(h: Human, dt: float) -> void:
	if _hop >= 0.0:
		_hop += dt / (1.15 if not _hop_off else 1.25); var to := _hop_to if _hop_off else helm(); var u := minf(_hop, 1.0); h.global_position = _hop_from.lerp(to, u) + Vector3.UP * sin(u * PI) * 4.6; var d := to - _hop_from; h.heading = lerp_angle(h.heading, atan2(d.x, d.z) if u < 0.7 or _hop_off else yaw, 1.0 - exp(-dt * 8.0)); h.velocity = Vector3(d.x, cos(u * PI) * 9.0, d.z)
		if _hop >= 1.0:
			_hop = -1.0; h.rig.land(6.0); h.velocity = Vector3.ZERO
			if _hop_off: helmsman = null; h.ship = null; h.aboard = null; h.state = Human.WALK; h.global_position = to
		return
	h.global_position = helm(); h.heading = yaw; h.velocity = velocity; h.air = 0.0; h._early = 0.0
	if h.pressed("use") and _cool <= 0.0 and state != HOME:
		_cool = 0.5
		var b := near_berth()
		if state == MOORED: _leave_helm(true)
		elif b >= 0: _home(b)
		else: _leave_helm(false)


func _home(b: int) -> void:
	var out := Vector2(sin(_turn(b)), cos(_turn(b))); var front := _spot(b) + out * 34.0; var far := at.distance_to(front); state = HOME; berth = b; _t = 0.0; idle = 0.0; _drift = Vector2.ZERO
	_path = [at, yaw, Vector2(sin(yaw), cos(yaw)) * clampf(speed, 0.0, 13.0), front, _spot(b), _turn(b), clampf(far / 9.0, 0.8, 6.5), 4.6]


# ---- sailing ---------------------------------------------------------------------------------------------------------
var _kept := 0.0
func _physics_process(dt: float) -> void:
	if Slumber.lazy(self, 220.0): _kept += dt; return
	dt += _kept; _kept = 0.0
	_cool = maxf(_cool - dt, 0.0); var was := at; var turned := yaw
	match state:
		MOORED:
			speed = 0.0; rudder = move_toward(rudder, 0.0, dt)
			if helmsman and _hop < 0.0 and helmsman.wish.dot(way()) > 0.35: state = SAIL
		HOME: _go_home(dt)
		SAIL: _sail(dt)
	velocity = Vector3(at.x - was.x, 0, at.y - was.y) / dt; spin = wrapf(yaw - turned, -PI, PI) / dt
	_place(dt, 0.25 if state == MOORED else 1.0); _wake(dt)


func _sail(dt: float) -> void:
	var gas := 0.0; var want := 0.0
	if helmsman and _hop < 0.0:
		var w := helmsman.wish; var n := w.length()
		if n > 0.12: var off := wrapf(atan2(w.x, w.z) - yaw, -PI, PI); gas = n * clampf(cos(off) * 1.4 + 0.45, -1.0, 1.0); want = clampf(off * 1.4, -1.0, 1.0) if gas > -0.3 else clampf(-wrapf(off - PI, -PI, PI) * 1.4, -1.0, 1.0)
	var out := at - Vector2(300, 0)
	if out.length() > EDGE:
		var home := atan2(-out.x, -out.y); want = clampf(wrapf(home - yaw, -PI, PI) * 1.6, -1.0, 1.0); gas = 0.8
		if not _told: _told = true; Bus.toast.emit("There is nothing out here yet. The ship has decided to turn round.", "")
	else: _told = false
	var top := TOP_FAST if helmsman and helmsman.running else TOP; rudder = move_toward(rudder, want, dt * 1.5)
	if gas > 0.05: speed = move_toward(speed, top * gas, dt * (2.8 if speed < top * gas else 1.6))
	elif gas < -0.05: speed = move_toward(speed, BACK * gas, dt * (4.5 if speed > 0.0 else 1.6))
	else: speed = move_toward(speed, 0.0, dt * (0.9 if helmsman else 2.6))
	if Drawbridge.now: speed = minf(speed, maxf(Drawbridge.now.patience(at, way()), speed - dt * 6.0))		# it waits for the leaves to go up
	idle = 0.0 if absf(speed) > 1.0 or (helmsman and (_hop >= 0.0 or helmsman.wish.length() > 0.12)) else idle + dt; _drift = _drift.move_toward(Drawbridge.now.current(self) if Drawbridge.now else Vector2.ZERO, dt * 0.6)		# nobody steers: below a bridge it does not lie for ever
	if _drift.length() > 0.3: var off := wrapf(atan2(_drift.x, _drift.y) - yaw, -PI, PI); yaw += clampf(off if absf(off) < PI * 0.5 else off - PI * signf(off), -0.3, 0.3) * 0.3 * dt		# bow or stern first, as it comes
	var rate := rudder * lerpf(0.16, 0.42, clampf(absf(speed) / 7.0, 0.0, 1.0)) * (1.0 if speed > -0.2 else -1.0); yaw = wrapf(yaw + rate * dt, -PI, PI); at += (Vector2(sin(yaw), cos(yaw)) * speed + _drift) * dt; _shallows(dt)


## It does not run aground: shallow water, piers and other people's islands push it gently away.
func _shallows(dt: float) -> void:
	var c := cos(yaw); var s := sin(yaw); var shove := Vector2.ZERO; var twist := 0.0; var worst := 0.0; var sea := world.terrain.sea
	for p in _hull:
		var w := at + Vector2(p.x * c + p.y * s, -p.x * s + p.y * c); var shallow := clampf((DEEP - (sea - world.terrain.height_at(w.x, w.y))) / 1.2, 0.0, 1.5); var push := (at - w).normalized() * shallow
		for b in berths.size(): var o := _off_pier(w, b); if o != Vector2.ZERO: push += o; shallow = maxf(shallow, o.length())
		if Drawbridge.now: var o := Drawbridge.now.fend(w, at); if o != Vector2.ZERO: push += o; shallow = maxf(shallow, o.length())		# the bridge to the city: only through the open leaves
		var on_land := MuseCityConfig.shore(Vector3(w.x, 0, w.y)) + 3.0; if on_land > 0.0: var o := MuseCityConfig.uphill(MuseCityConfig.SHORE, Vector3(w.x, 0, w.y)) * -clampf(on_land * 0.5 + 0.2, 0.0, 1.5); push += Vector2(o.x, o.z); shallow = maxf(shallow, o.length())		# nor into the quay of the city
		if shallow <= 0.0: continue
		shove += push; twist += (w - at).cross(push) * -0.02; worst = maxf(worst, shallow)
	if worst <= 0.0: _bump = maxf(_bump - dt, 0.0); return
	at += shove * dt * 3.4; yaw += clampf(twist, -0.5, 0.5) * dt; var ahead := -shove.normalized().dot(Vector2(s, c)) * signf(speed); if ahead > 0.0: speed = move_toward(speed, 0.0, dt * 26.0 * worst * ahead)
	if _bump <= 0.0 and helmsman and absf(speed) > 2.0: _bump = 6.0; if helmsman.camera: helmsman.camera.shake(0.5)


## The pier beside a berth, as a long box it may not go through: which way out, for a spot inside it.
func _off_pier(w: Vector2, b: int) -> Vector2:
	var a := _turn(b); var d := w - _spot(b); var x := d.x * cos(a) - d.y * sin(a); var z := d.x * sin(a) + d.y * cos(a); if x < 2.7 or x > 9.6 or z < -70.0 or z > 10.3: return Vector2.ZERO
	var gaps := [x - 2.7, 9.6 - x, 10.3 - z]; var k := gaps.find(gaps.min()); var o: Vector2 = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)][k] * minf(float(gaps[k]) + 0.2, 1.5); return Vector2(o.x * cos(a) + o.y * sin(a), -o.x * sin(a) + o.y * cos(a))


## By itself to a point in front of the berth, turning its bow out, and then backwards into place.
func _go_home(dt: float) -> void:
	_t += dt; var a: float = _path[6]; var b: float = _path[7]; var out := Vector2(sin(_path[5]), cos(_path[5]))
	if _t < a:
		var u := _t / a; var h := u * u * (3.0 - 2.0 * u); var p0: Vector2 = _path[0]; var p1: Vector2 = _path[3]; var m0: Vector2 = _path[2] * a * 0.6; var m1 := -out * 5.0 * a * 0.4; var u2 := u * u; var u3 := u2 * u
		at = p0 * (2.0 * u3 - 3.0 * u2 + 1.0) + m0 * (u3 - 2.0 * u2 + u) + p1 * (-2.0 * u3 + 3.0 * u2) + m1 * (u3 - u2); yaw = lerp_angle(_path[1], _path[5], h)
	else:
		var u := clampf((_t - a) / b, 0.0, 1.0); var e := 1.0 - pow(1.0 - u, 2.2); at = (_path[3] as Vector2).lerp(_path[4], e); yaw = _path[5]
		if u >= 1.0: state = MOORED; speed = 0.0; at = _path[4]; var id: String = berths[berth].id; arrived.emit(id); if helmsman: _cool = 0.3
	speed = 4.0 if state == HOME else 0.0


## Puts it on the water, with a slow nod and roll taken from the waves themselves.
func _place(dt: float, lively: float) -> void:
	var t := world.terrain; var c := cos(yaw); var s := sin(yaw); var on := func(x: float, z: float) -> float: return t.swell(at.x + x * c + z * s, at.y - x * s + z * c)
	var bow: float = on.call(0.0, 8.0); var stern: float = on.call(0.0, -8.0); var left: float = on.call(3.0, 0.0); var right: float = on.call(-3.0, 0.0); var k := 1.0 - exp(-dt * 2.2)
	_heave = lerpf(_heave, (bow + stern + left + right) * 0.40 * lively, k); _pitch = lerpf(_pitch, -((bow - stern) / 16.0 * 2.4 * lively + clampf(speed, 0.0, 19.0) * 0.0016), k); _roll = lerpf(_roll, (left - right) / 6.0 * 2.6 * lively + rudder * speed * 0.0062, 1.0 - exp(-dt * 1.4))
	global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.BACK, _roll), Vector3(at.x, t.sea - SINK + _heave, at.y))


func _process(dt: float) -> void:
	wheel.rotation.z = lerp_angle(wheel.rotation.z, rudder * 2.4, 1.0 - exp(-dt * 6.0)); var p: float = world.mood.lamp_power if world.mood else 0.0; lamp.visible = p > 0.01; lamp.light_energy = p * 1.3


## Where the hands go, in the Human's own space.
func grip(i: int) -> Vector3: var a := (0.62 if i == 0 else PI - 0.62) + clampf(rudder, -1.0, 1.0) * 0.45; return _v(spec.wheel) + Vector3(0, 1.02, 0) - _v(spec.helm) + Vector3(cos(a) * 0.50, sin(a) * 0.50, -0.06)


## A path of foam behind it, handed to the sea.
func _wake(dt: float) -> void:
	for i in _trail.size(): _trail[i].z += dt
	_trail_in -= dt; if _trail_in > 0.0: return
	_trail_in = 0.35; if absf(speed) > 0.6: var s := at - Vector2(sin(yaw), cos(yaw)) * 9.0; _trail.push_front(Vector4(s.x, s.y, 0.0, clampf(absf(speed) / TOP, 0.0, 1.3)))
	while _trail.size() > 24 or (_trail.size() and _trail[-1].z > 12.0): _trail.pop_back()
	var b := at + Vector2(sin(yaw), cos(yaw)) * 10.0; var list := PackedVector4Array(); list.resize(26); list[0] = Vector4(b.x, b.y, 0.0, clampf(absf(speed) / TOP, 0.0, 1.3)); var st := at - Vector2(sin(yaw), cos(yaw)) * 9.0; list[1] = Vector4(st.x, st.y, 0.0, list[0].w); for i in _trail.size(): list[i + 2] = _trail[i]
	var lo := b.min(st); var hi := b.max(st); for q: Vector4 in _trail: lo = lo.min(Vector2(q.x, q.y)); hi = hi.max(Vector2(q.x, q.y))
	var m := world.terrain.sea_mat; m.set_shader_parameter("wake", list); m.set_shader_parameter("wake_n", _trail.size() + 2 if _trail.size() or absf(speed) > 0.6 else 0); m.set_shader_parameter("wake_box", Vector4(lo.x - 14.0, lo.y - 14.0, hi.x + 14.0, hi.y + 14.0))
