extends RefCounted
## The staging of one encounter, from the point of no return to the wave goodbye. It only paints and carries;
## ocean_encounter.gd took the player and gives everything back, so a show may be dropped at any moment.

const IRIS := preload("res://expansions/ocean/shaders/iris.gdshader")
const BUBBLES := preload("res://expansions/ocean/assets/fx/bubble_atlas.png")
const FULL := [["hush", 0.95], ["rise", 1.35], ["hang", 1.05], ["shut", 0.36], ["stuck", 1.05], ["slurp", 0.32], ["gulp", 0.95], ["hmm", 0.95], ["sink", 0.95]]
const QUICK := [["hush", 0.55], ["rise", 1.10], ["hang", 0.50], ["shut", 0.32], ["stuck", 0.50], ["slurp", 0.26], ["gulp", 0.55], ["hmm", 0.40], ["sink", 0.75]]
const SHORE_FULL := [["open", 0.55], ["aim", 0.40], ["fly", 1.35], ["slide", 0.80]]
const SHORE_QUICK := [["open", 0.40], ["aim", 0.30], ["fly", 1.15], ["slide", 0.65]]
const GOODBYE := 3.6
## How far the animal turns from the beach, so that whoever stands there sees an eye and the side of the mouth.
const PROFILE := deg_to_rad(58.0)
const HANDOVER := 0.65
const LONGEST := 45.0

var e: Node3D
var taken: Dictionary
var quick := false
var stage: StringName = &"sea"
var t := 0.0
var total := 0.0
var cam: Camera3D
var host_cam: Camera3D
var layer: CanvasLayer
var iris: ShaderMaterial
var _start := {}
var _length := {}
var _end := 0.0
var _fired := {}
var _site := Vector3.ZERO
var _level := 0.0
var _float := 0.0
var _toward := Vector3.BACK
var _cam_from := Transform3D.IDENTITY
var _cam_fov := 60.0
var _was_nose := -99.0
var _ready_shore := false
var _covered := 0.0
var _skipping := false
var _sea_dir := Vector3.FORWARD
var _far := Vector3.ZERO
var _has_far := false
var _land := Vector3.ZERO
var _spots: Array[Vector3] = []
var _shore_level := 0.0
var _shore_cam := Vector3.ZERO
var _shot_from := Vector3.ZERO
var _handed := false
var _shake := 0.0
var _seed := 0.0


func begin(encounter: Node3D, things: Dictionary, short: bool) -> void:
	e = encounter
	taken = things
	quick = short
	_seed = randf() * 100.0
	var p: Node3D = e.player
	_level = float(e.sample(taken.at).level)
	_site = Vector3((taken.at as Vector3).x, _level, (taken.at as Vector3).z)
	_float = clampf((taken.at as Vector3).y - _level, -1.7, 0.5)
	_beats(QUICK if quick else FULL)
	host_cam = _host_camera(p)
	_toward = _pick_side()
	if e.use_own_camera and (host_cam or DisplayServer.get_name() == "headless"):
		_make_camera(p)
	_make_iris(p)
	e.fx.place(_site, _level)
	e.fx.wake(_site, Vector3.FORWARD, 0.0)
	e.creature.visible = true
	e.creature.settle()
	_pose_player(&"startled")
	_cue(&"rise", _site, 1.0)


func _beats(list: Array) -> void:
	_start.clear()
	_length.clear()
	_fired.clear()
	t = 0.0
	_end = 0.0
	for b: Array in list:
		_start[b[0]] = _end
		_length[b[0]] = float(b[1])
		_end += float(b[1])


## Progress of one beat, 0 before it, 1 after it.
func k(beat: String) -> float:
	return clampf((t - float(_start[beat])) / float(_length[beat]), 0.0, 1.0)


static func ease_io(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


static func ease_out(x: float) -> float:
	return 1.0 - (1.0 - x) * (1.0 - x)


## Value along a list of [beat, progress, value], eased between the points.
func along(keys: Array) -> float:
	var last: Array = keys[0]
	var last_t := float(_start[last[0]]) + float(_length[last[0]]) * float(last[1])
	if t <= last_t:
		return last[2]
	for q: Array in keys.slice(1):
		var qt := float(_start[q[0]]) + float(_length[q[0]]) * float(q[1])
		if t <= qt:
			return lerpf(last[2], q[2], ease_io((t - last_t) / maxf(qt - last_t, 0.0001)))
		last = q
		last_t = qt
	return last[2]


func _once(id: String, when: bool) -> bool:
	if when and not _fired.has(id):
		_fired[id] = true
		return true
	return false


func _cue(id: String, at: Vector3, strength: float) -> void:
	e.cue.emit(StringName("ocean.cue." + id), at, strength)


func _pose_player(id: StringName) -> void:
	e._tell("pose", [id])


func skip() -> void:
	if _handed:
		return
	_skipping = true


## Physics side: time limit, and everything that has to ask the physics world.
func guard(delta: float) -> void:
	total += delta
	if total > LONGEST + e.destination_timeout:
		e._give_back(&"aborted", &"timeout")
	elif stage == &"dark" and not _ready_shore:
		_covered += delta
		if not _fired.has("moved"):
			_fired["moved"] = true
			_carry(e.player, taken.safe)
		var ok := true
		var ready: Callable = e._host.get("prepare_destination", Callable())
		if ready.is_valid():
			ok = bool(ready.call(taken.safe))
		if (ok and _covered > 0.28) or _covered > e.destination_timeout:
			_prepare_shore()
			_ready_shore = true


## Returns false when there is nothing left to show.
func advance(delta: float) -> bool:
	_shake = maxf(0.0, _shake - delta * 1.3)
	if iris:
		iris.set_shader_parameter("time", total)
	if _handed:
		return _goodbye(delta)
	if not is_instance_valid(e.player) or not e.player.is_inside_tree():
		return true
	match stage:
		&"sea":
			t += delta
			_paint_sea()
			if _skipping:
				_covered += delta
				_set_iris(1.0 - clampf(_covered / 0.25, 0.0, 1.0))
			if t >= _end or (_skipping and _covered >= 0.25):
				_go_dark()
		&"dark":
			_set_iris(0.0)
			if _ready_shore:
				stage = &"shore"
				_beats(SHORE_QUICK if quick or _skipping else SHORE_FULL)
				if _skipping:
					t = float(_start["slide"]) + float(_length["slide"]) * 0.45
					_fired["spat"] = true
					_fired["landed"] = true
				e._set_phase(&"spit")
				e.creature.settle()
				_paint_shore()
		&"shore":
			t += delta
			if _skipping and t < float(_start["slide"]):
				t = float(_start["slide"])
			_paint_shore()
			if t >= _end:
				e._give_back(&"skipped" if _skipping else &"washed_ashore")
	return true


# ------------------------------------------------------------------------------------------------------------------ the sea

func _paint_sea() -> void:
	var c: Node3D = e.creature
	var s: float = e.creature_scale
	var level := _level
	var turn := deg_to_rad(along([["hush", 0.0, 60.0], ["hang", 1.0, 70.0], ["slurp", 1.0, 82.0], ["gulp", 0.8, 100.0], ["sink", 1.0, 108.0]]))
	var belly := _toward.rotated(Vector3.UP, turn)
	var lean := deg_to_rad(along([["hush", 0.0, 0.0], ["rise", 0.7, -5.0], ["hang", 0.5, -13.0], ["shut", 1.0, 2.0], ["gulp", 0.5, 9.0], ["hmm", 1.0, 3.0], ["sink", 1.0, -8.0]]))
	var nose := (Vector3.UP * cos(lean) - belly * sin(lean)).normalized()
	# hinge of the jaw above the water
	var up := along([["hush", 0.0, -30.0], ["hush", 1.0, -15.5], ["rise", 0.80, 5.6], ["rise", 1.0, 4.9], ["hang", 0.6, 4.5], ["stuck", 1.0, 4.4], ["slurp", 1.0, 4.9], ["gulp", 0.5, 4.2], ["hmm", 1.0, 4.4], ["sink", 0.18, 4.9], ["sink", 0.95, -24.0]]) * s
	up += sin(total * 1.7) * 0.12
	# the handles of the puppet
	c.jaw = along([["hush", 0.6, 0.05], ["rise", 0.35, 0.85], ["rise", 0.7, 1.0], ["hang", 0.9, 0.95], ["shut", 1.0, 0.085], ["stuck", 1.0, 0.085], ["slurp", 0.7, 0.0]])
	if k("stuck") > 0.0 and k("slurp") < 0.4:
		c.jaw += 0.020 * sin(t * 17.0)
	c.throat = along([["rise", 0.0, 0.0], ["rise", 0.7, 1.0], ["shut", 1.0, 0.75], ["gulp", 0.5, 0.0]])
	c.tongue = along([["rise", 0.4, 0.0], ["hang", 0.3, 11.0], ["shut", 0.6, 0.0]])
	c.tongue_curl = along([["hang", 0.0, 0.0], ["hang", 0.4, 16.0], ["hang", 0.9, 26.0], ["shut", 0.7, 0.0]]) * (0.7 + 0.3 * sin(t * 6.0))
	c.cheeks = along([["shut", 0.3, 0.0], ["shut", 1.0, 0.45], ["stuck", 1.0, 0.45], ["slurp", 1.0, 0.95], ["gulp", 0.35, 0.0], ["hmm", 0.1, 0.0], ["hmm", 0.55, 1.05], ["sink", 1.0, 1.05]])
	c.gulp_at = lerpf(0.10, 0.60, k("gulp"))
	c.gulp_size = 1.35 * sin(PI * k("gulp"))
	var top := along([["hush", 0.0, 0.42], ["hang", 0.0, 0.34], ["hang", 0.5, 0.08], ["shut", 1.0, 0.45], ["stuck", 1.0, 0.36], ["slurp", 1.0, 0.62], ["gulp", 0.4, 0.88], ["gulp", 1.0, 0.88], ["hmm", 0.10, 0.0], ["sink", 1.0, 0.10]])
	var low := along([["hush", 0.0, 0.25], ["shut", 1.0, 0.45], ["gulp", 0.4, 0.92], ["gulp", 1.0, 0.92], ["hmm", 0.10, 0.0]])
	var blink := maxf(0.0, 1.0 - absf(k("hang") - 0.72) / 0.09)
	c.lid_top = Vector2.ONE * maxf(top, blink)
	c.lid_low = Vector2.ONE * maxf(low, blink * 0.8)
	c.brow = Vector2.ONE * along([["hush", 0.0, -1.0], ["rise", 1.0, -1.0], ["hang", 0.5, 0.35], ["shut", 1.0, -0.5], ["stuck", 1.0, -0.2], ["gulp", 0.5, 0.25], ["hmm", 0.12, 1.0]])
	c.pupil = along([["hush", 0.0, 0.9], ["hang", 0.5, 1.35], ["gulp", 1.0, 1.1], ["hmm", 0.12, 0.36], ["sink", 1.0, 0.45]])
	c.look = Vector2(along([["hush", 0.0, 10.0], ["hang", 0.3, 30.0], ["slurp", 1.0, 26.0], ["gulp", 0.6, 0.0], ["hmm", 0.3, 6.0]]), along([["hush", 0.0, 0.0], ["hang", 0.3, -10.0], ["gulp", 0.6, 8.0], ["hmm", 0.3, 0.0]]))
	# it watches its catch, and later looks straight at whoever is looking
	var catch: Vector3 = e.player.global_position + Vector3.UP * 0.8
	c.gaze = catch.lerp(cam.global_position if cam else _site + _toward * 20.0 + Vector3.UP * 5.0, smoothstep(0.0, 0.4, k("gulp")))
	c.gaze_weight = along([["rise", 0.7, 0.0], ["hang", 0.3, 1.0]])
	c.pop = along([["hmm", 0.05, 0.0], ["hmm", 0.16, 1.0], ["sink", 0.6, 0.6]])
	c.queasy = along([["hmm", 0.15, 0.0], ["hmm", 0.8, 1.0]])
	c.shade = along([["hush", 0.0, 0.9], ["rise", 0.25, 0.0]])
	c.wet = 1.0
	c.water_level = _level
	c.eye_glow = along([["hush", 0.0, 0.8], ["rise", 0.8, 0.0]])
	c.lantern = 1.0
	c.lure_fold = along([["rise", 0.1, 1.0], ["rise", 0.9, 0.0], ["sink", 0.2, 0.0], ["sink", 0.8, 0.7]])
	var quake := k("hmm") * (1.0 - k("sink")) * sin(t * 41.0)
	c.arch = along([["hush", 0.0, -10.0], ["hang", 0.3, 10.0], ["shut", 1.0, -6.0], ["gulp", 0.5, 8.0], ["hmm", 0.5, -2.0], ["sink", 1.0, 14.0]]) + quake * 1.6
	c.curve = quake * 1.2
	c.tail_lift = 0.0
	c.flippers = along([["hush", 0.0, 0.0], ["rise", 0.8, 70.0], ["hang", 1.0, 40.0], ["gulp", 0.5, 10.0], ["hmm", 0.5, 85.0], ["sink", 1.0, 100.0]])
	c.wave = 0.0
	c.swim = 0.35
	c.swim_speed = 1.1
	_stand(c, _site, belly, nose, up, s, 3.2)
	c.pose(0.0)

	# the water
	var axis: Vector3 = c.global_position + nose * ((level - c.global_position.y) / maxf(nose.y, 0.2))
	var out := smoothstep(-6.5, -1.0, up / s)
	var dome := along([["hush", 0.15, 0.0], ["hush", 1.0, 1.5], ["rise", 0.22, 3.0], ["rise", 0.55, 0.0]]) * s
	e.fx.dome(_site.lerp(axis, out), dome, lerpf(9.0, 7.0, k("rise")) * s)
	e.fx.collar(3.7 * s, 1.5 * s, 0.98 * out)
	var fade := 1.0 - k("hush")
	e.fx.noose(6.0 - 1.5 * k("hush"), 0.95 * fade)
	var was: Array = e._omen.get("last", [_site, 0.0, s, 0.0, 2.0])
	e.fx.shape(was[0], was[1], float(was[2]) * lerpf(1.0, 0.8, k("hush")), float(was[3]) * (1.0 - ease_io(k("hush"))), lerpf(was[4], 4.0, k("hush")))
	e.fx.glow(_site, 2.6, 0.40 * (1.0 - smoothstep(0.1, 0.4, k("rise"))) * smoothstep(0.0, 0.3, k("hush")))
	e.fx.boil(_site, 5.0, 0.9 * k("hush") * (1.0 - k("rise")))
	e.fx.stream("bubbles", _site + Vector3.UP * (0.05 + dome * 0.7), 5.0, 0.9 * k("hush") * (1.0 - smoothstep(0.1, 0.3, k("rise"))))
	var tip: float = c.anchor("nose").y
	if _once("pierce", tip > level and _was_nose <= level and stage == &"sea" and k("sink") <= 0.0):
		e.fx.splash(_site, 0.55)
		_shake = maxf(_shake, 0.5)
		_cue(&"breach", _site, 0.8)
	if _once("breach", up > -2.2 * s and k("sink") <= 0.0):
		e.fx.splash(axis, 1.0)
		_shake = 1.0
	if _once("dive", k("sink") > 0.2 and tip < level + 3.0):
		e.fx.splash(axis, 0.75)
		_shake = maxf(_shake, 0.8)
		_cue(&"dive", axis, 0.9)
	_was_nose = tip
	var pour := along([["rise", 0.2, 0.0], ["rise", 0.5, 1.0], ["hang", 0.8, 0.45], ["stuck", 1.0, 0.18], ["hmm", 1.0, 0.10], ["sink", 0.3, 0.8], ["sink", 0.6, 0.0]])
	e.fx.stream("drips", (c.anchor("chin") as Vector3).lerp(c.anchor("nose"), 0.5) + Vector3.DOWN * 0.6 * s, 2.7 * s * lerpf(0.55, 1.0, c.jaw), pour)

	_carry_sea(c, nose, belly, dome, s)
	_camera_sea(c, nose, s, axis)

	if _once("hang", k("hang") > 0.05):
		_pose_player(&"ride")
		_cue(&"hello", c.global_position, 0.4)
	if _once("shut", k("shut") > 0.75):
		_pose_player(&"stuck")
		_cue(&"chomp", c.anchor("nose"), 0.8)
		e.fx.plume(c.anchor("nose"), nose, 0.06)
	if _once("slurp", k("slurp") > 0.1):
		_cue(&"slurp", c.anchor("nose"), 0.6)
	if _once("gulp", k("gulp") > 0.02):
		e._set_phase(&"gulp")
		_cue(&"gulp", c.anchor("blowhole"), 0.8)
	if _once("hmm", k("hmm") > 0.12):
		_cue(&"queasy", c.anchor("eye_l"), 0.6)
	if not _skipping:
		_set_iris(1.0 - ease_io(clampf((k("sink") - 0.56) / 0.40, 0.0, 1.0)))


## Puts the animal so that the hinge of its jaw is over the spot and its mouth opens towards the camera.
func _stand(c: Node3D, spot: Vector3, belly: Vector3, nose: Vector3, up: float, s: float, reach := 0.0) -> void:
	var back := (-belly - nose * (-belly).dot(nose)).normalized()
	var b := Basis(back.cross(-nose), back, -nose)
	var hinge := Vector3(0, -0.32, -8.68) * s
	var place := Vector3(spot.x, spot.y + up, spot.z) - belly * reach * s
	c.global_transform = Transform3D(b.scaled(Vector3.ONE * s), place - b * hinge)


func _carry_sea(c: Node3D, nose: Vector3, belly: Vector3, dome: float, s: float) -> void:
	var p: Node3D = e.player
	var h: float = e.player_height
	var start: Transform3D = taken.player.transform
	var water := Vector3(_site.x, _level + _float + dome * 0.92 + sin(total * 3.1) * 0.05, _site.z)
	var seat: Vector3 = c.anchor("tongue") + Vector3.UP * (0.25 * s)
	var lift := smoothstep(-1.5, 1.2, seat.y - water.y)
	var at := water.lerp(seat, lift)
	at.y = maxf(water.y, seat.y) if lift > 0.0 else water.y
	var face := _toward if e.player_faces == 1 else -_toward
	var q0 := start.basis.orthonormalized().get_rotation_quaternion()
	var glance := sin(k("hang") * TAU * 1.25) * 0.7 * smoothstep(0.0, 0.2, k("hang"))
	var q1 := Basis(Vector3.UP, atan2(face.x, face.z) + glance).get_rotation_quaternion()
	var q := q0.slerp(q1, ease_io(clampf(k("hush") * 0.3 + k("rise"), 0.0, 1.0)))
	var middle := at + Vector3.UP * h * 0.5
	if k("shut") > 0.0:
		# head first between the lips, legs in the air
		var lips: Vector3 = (c.anchor("nose") as Vector3).lerp(c.anchor("chin"), 0.36) + nose * 0.30 * s
		var j := ease_io(k("shut"))
		var side := belly.cross(nose).normalized()
		var over := Quaternion(side, PI * j)
		q = over * q
		middle = middle.lerp(lips, j) + nose * sin(PI * j) * 0.8
		var kick := k("stuck") * (1.0 - k("slurp"))
		if k("stuck") > 0.0:
			var w := minf(1.0, kick * 6.0)
			q = Quaternion(side, 0.30 * w * sin(t * 13.0)) * Quaternion(belly, 0.24 * w * sin(t * 9.7 + 1.0)) * q
			middle += nose * (0.10 * sin(t * 11.0) * w)
		middle -= nose * (2.9 * s * k("slurp") * k("slurp"))
	p.visible = bool(taken.player.visible) and k("slurp") < 0.86
	var b := Basis(q)
	_carry(p, Transform3D(b, middle - b.y * h * 0.5))
	if _once("gone", k("slurp") >= 0.86):
		e.swallowed.emit(p)
	# companions share the ride: small ones round the feet, gone with the slurp
	var n := 0
	for f: Dictionary in taken.friends:
		if is_instance_valid(f.node):
			var a := TAU * (0.15 + 0.31 * n)
			var spot := at + Vector3(cos(a), 0, sin(a)) * 1.15
			spot.y = at.y if lift > 0.4 else water.y + 0.4
			spot = spot.lerp(middle - nose * 1.4, ease_io(k("shut")))
			var fq := Quaternion(Vector3.UP, atan2(face.x, face.z) + sin(t * 5.0 + n) * 0.5)
			(f.node as Node3D).visible = bool(f.visible) and k("shut") < 0.9 and lift + k("hush") > 0.05
			_carry(f.node, Transform3D(Basis(fq), spot))
			n += 1
	if taken.prop and is_instance_valid(taken.prop.node) and e.wash_prop_ashore:
		(taken.prop.node as Node3D).visible = k("rise") < 0.3 and bool(taken.prop.visible)


## Moves a node without touching its own scale.
func _carry(n: Node3D, to: Transform3D) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	var size := n.global_basis.get_scale()
	n.global_transform = Transform3D(to.basis.scaled_local(size) if size.is_finite() and size.length() > 0.01 else to.basis, to.origin)


func _go_dark() -> void:
	stage = &"dark"
	_covered = 0.0
	_ready_shore = false
	_set_iris(0.0)
	e.player.visible = false
	for f: Dictionary in taken.friends:
		if is_instance_valid(f.node):
			(f.node as Node3D).visible = false
	e.fx.clear()
	e.creature.visible = false
	e._set_phase(&"dark")
	_cue(&"inside", _site, 0.4)


# ---------------------------------------------------------------------------------------------------------------- the shore

func _prepare_shore() -> void:
	var safe: Transform3D = taken.safe
	var s := safe.origin
	_shore_level = float(e.sample(s).level)
	var want := _site - s
	want.y = 0.0
	want = want.normalized() if want.length() > 1.0 else -safe.basis.z
	_sea_dir = want
	_has_far = false
	var space: PhysicsDirectSpaceState3D = e.get_world_3d().direct_space_state
	for a: float in [0.0, 25.0, -25.0, 50.0, -50.0, 80.0, -80.0, 110.0, -110.0, 145.0, -145.0, 180.0]:
		var dir := want.rotated(Vector3.UP, deg_to_rad(a))
		for d: float in [44.0, 52.0, 62.0, 36.0, 76.0, 92.0]:
			var w: Dictionary = e.sample(s + dir * d)
			if w.zone == &"deep" and float(w.depth) >= e.min_depth * 0.7:
				var ray := PhysicsRayQueryParameters3D.create(s + Vector3.UP * 2.2, Vector3(s.x + dir.x * d, _shore_level + 6.0, s.z + dir.z * d), e.obstacle_mask, e._own_rids())
				if space.intersect_ray(ray).is_empty():
					_sea_dir = dir
					_far = Vector3(s.x + dir.x * d, float(w.level), s.z + dir.z * d)
					_has_far = true
					break
		if _has_far:
			break
	# where the landing is: a few steps down the beach if there is a beach, otherwise the safe place itself
	_land = s
	var probe := s + _sea_dir * 3.4
	var down := PhysicsRayQueryParameters3D.create(probe + Vector3.UP * 2.5, probe + Vector3.DOWN * 2.5, e.obstacle_mask, e._own_rids())
	var hit := space.intersect_ray(down)
	if hit and absf((hit.position as Vector3).y - s.y) < 1.3 and e.sample(hit.position).zone != &"deep":
		_land = hit.position
	_spots.clear()
	for i in (taken.friends as Array).size() + 1:
		_spots.append(e._beside(safe, i))
	var side := _sea_dir.cross(Vector3.UP)
	var eye := s + Vector3.UP * 1.3
	_shore_cam = s - _sea_dir * 6.6 + side * 2.7 + Vector3.UP * 2.5
	var back := PhysicsRayQueryParameters3D.create(eye, _shore_cam, e.obstacle_mask, e._own_rids())
	var wall := space.intersect_ray(back)
	if wall:
		var room: float = eye.distance_to(wall.position)
		_shore_cam = eye.lerp(_shore_cam, clampf((room - 0.5) / eye.distance_to(_shore_cam), 0.0, 1.0)) if room > 2.6 else s + Vector3.UP * 4.2 - _sea_dir * 1.6
	e.fx.place((_far + _land) * 0.5 if _has_far else _land, _shore_level, 0.06)
	_shot_from = (_far + Vector3.UP * 10.0) if _has_far else _land + _sea_dir * 26.0 + Vector3.UP * 14.0


func _paint_shore() -> void:
	var s: float = e.creature_scale
	var c: Node3D = e.creature
	_set_iris(ease_io(clampf(k("open") / 0.8, 0.0, 1.0)))
	if _has_far:
		c.visible = true
		var up := along([["open", 0.0, -9.0], ["open", 1.0, 4.4], ["aim", 1.0, 4.7], ["fly", 0.10, 3.4], ["fly", 0.5, 3.9]]) * s
		c.jaw = along([["aim", 0.55, 0.0], ["aim", 1.0, 0.42], ["fly", 0.25, 0.42], ["fly", 0.6, 0.20]])
		c.cheeks = along([["open", 0.0, 1.0], ["aim", 0.5, 1.25], ["fly", 0.0, 0.0]])
		c.queasy = along([["aim", 0.8, 1.0], ["fly", 0.8, 0.0]])
		c.throat = 0.0
		c.gulp_size = 0.0
		c.tongue = along([["fly", 0.0, 0.0], ["fly", 0.4, 16.0]])
		c.tongue_curl = along([["fly", 0.0, 0.0], ["fly", 0.4, -34.0]])
		var squeeze := along([["aim", 0.2, 0.05], ["aim", 0.9, 1.0], ["fly", 0.25, 1.0], ["fly", 0.5, 0.35]])
		c.lid_top = Vector2.ONE * squeeze
		c.lid_low = Vector2.ONE * squeeze * 0.8
		c.brow = Vector2.ONE * along([["open", 0.0, 1.0], ["aim", 1.0, -0.8], ["fly", 0.6, 0.2]])
		c.pupil = 0.8
		c.look = Vector2(18.0, 0.0)
		c.gaze = taken.safe.origin + Vector3.UP
		c.gaze_weight = 1.0
		c.pop = along([["open", 1.0, 0.8], ["aim", 0.8, 0.0]])
		c.shade = 0.0
		c.water_level = _far.y
		c.eye_glow = 0.0
		c.lure_fold = along([["open", 0.2, 0.8], ["open", 1.0, 0.0]])
		c.arch = along([["open", 1.0, 0.0], ["aim", 0.7, -14.0], ["fly", 0.12, 14.0], ["fly", 0.7, 0.0]])
		c.curve = 0.0
		c.flippers = along([["open", 0.0, 60.0], ["aim", 1.0, 20.0], ["fly", 0.2, 80.0], ["slide", 1.0, 40.0]])
		c.wave = 0.0
		var belly := (-_sea_dir).rotated(Vector3.UP, PROFILE)
		# it winds up away from the land and throws itself towards it
		var lean := deg_to_rad(along([["aim", 0.3, 0.0], ["aim", 0.8, 16.0], ["fly", 0.12, -20.0], ["fly", 0.7, 4.0]]))
		var nose := (Vector3.UP * cos(lean) + _sea_dir * sin(lean)).normalized()
		_stand(c, _far, belly, nose, up, s)
		c.pose(0.0)
		var axis: Vector3 = c.global_position + nose * ((_far.y - c.global_position.y) / maxf(nose.y, 0.2))
		e.fx.dome(axis, 0.0, 8.0)
		e.fx.collar(3.7 * s, 1.5 * s, 0.95 * smoothstep(-4.0, 1.0, up / s))
		if _once("surface", up > -3.0 * s):
			e.fx.level = _far.y
			e.fx.splash(axis, 0.7)
			_cue(&"surface", axis, 0.5)
		if not _fired.has("spat"):
			_shot_from = (c.anchor("nose") as Vector3).lerp(c.anchor("chin"), 0.5)
	if _once("spat", k("fly") > 0.0):
		var dir := (_land - _shot_from).normalized() + Vector3.UP * 0.75
		e.fx.plume(_shot_from, dir, 0.9)
		_shake = maxf(_shake, 0.35)
		_pose_player(&"fly")
		_cue(&"spit", _shot_from, 1.0)
	_fly()
	_camera_shore()


func _arc(from: Vector3, to: Vector3, x: float, high: float) -> Vector3:
	return from.lerp(to, x) + Vector3.UP * high * 4.0 * x * (1.0 - x)


func _fly() -> void:
	var p: Node3D = e.player
	var h: float = e.player_height
	var safe: Transform3D = taken.safe
	var x := k("fly")
	var high := clampf(_shot_from.distance_to(_land) * 0.20, 4.0, 13.0)
	var slide := ease_out(k("slide"))
	p.visible = bool(taken.player.visible) and x > 0.0
	var side := _sea_dir.cross(Vector3.UP).normalized()
	var stand := safe.basis.get_rotation_quaternion()
	# lying on the back, head towards the land
	var lying := Quaternion(side, deg_to_rad(82.0)) * stand if absf(stand.dot(stand)) > 0.0 else stand
	if x < 1.0:
		var at := _arc(_shot_from, _land + Vector3.UP * h * 0.25, x, high)
		var spin := Quaternion(side, TAU * 2.25 * (1.0 - x) * (1.0 if x > 0.0 else 0.0)) * lying
		var b := Basis(spin)
		_carry(p, Transform3D(b, at - b.y * h * 0.5))
		e.fx.stream("trail", at, 0.35, 0.9 if x > 0.0 else 0.0)
	else:
		if _once("landed", true):
			e.fx.stream("trail", _land, 0.3, 0.0)
			e.fx.level = minf(_shore_level, _land.y)
			e.fx.splash(_land, 0.13)
			e.fx.level = _shore_level
			_shake = maxf(_shake, 0.45)
			_pose_player(&"flop")
			e._set_phase(&"ashore")
			_cue(&"splashdown", _land, 0.8)
		var rise := ease_io(clampf((k("slide") - 0.52) / 0.48, 0.0, 1.0))
		var q := lying.slerp(stand, rise)
		var foot := _land.lerp(safe.origin, slide)
		var b := Basis(q)
		var middle := foot + Vector3.UP * lerpf(h * 0.16, h * 0.5, rise)
		_carry(p, Transform3D(b, middle - b.y * h * 0.5))
	# the others follow, one plop after the other
	var n := 0
	var others: Array = (taken.friends as Array).duplicate()
	if taken.prop and e.wash_prop_ashore:
		others.append(taken.prop)
	for f: Dictionary in others:
		if is_instance_valid(f.node):
			var begin := 0.16 + 0.12 * n
			var own := clampf((t - float(_start["fly"]) - begin) / float(_length["fly"]), 0.0, 1.0)
			var to: Vector3 = _spots[n]
			(f.node as Node3D).visible = bool(f.visible) and own > 0.0
			var turn := Quaternion(side, TAU * 2.0 * (1.0 - own)) * stand
			_carry(f.node, Transform3D(Basis(turn), _arc(_shot_from, to, own, high * 0.8)))
			if _once("plop%d" % n, own >= 1.0):
				_cue(&"plop", to, 0.4)
		n += 1


# ------------------------------------------------------------------------------------------------------- giving back, goodbye

## Called by the encounter right after the player has been returned. False: nothing more to show.
func hand_over(politely: bool) -> bool:
	_handed = true
	stage = &"bye"
	t = 0.0
	if not politely:
		drop()
		return false
	_drop_iris()
	if cam:
		_cam_from = cam.global_transform
		_cam_fov = cam.fov
	_cue(&"goodbye", _far, 0.4)
	return true


func _goodbye(delta: float) -> bool:
	t += delta
	if cam:
		if not is_instance_valid(host_cam) or not cam.is_current():
			_drop_camera()
		else:
			var x := ease_io(clampf(t / HANDOVER, 0.0, 1.0))
			cam.global_transform = _cam_from.interpolate_with(host_cam.global_transform, x)
			cam.fov = lerpf(_cam_fov, host_cam.fov, x)
			if t >= HANDOVER:
				_drop_camera()
	if _has_far:
		var c: Node3D = e.creature
		var s: float = e.creature_scale
		var x := clampf(t / GOODBYE, 0.0, 1.0)
		var tall := smoothstep(0.02, 0.24, x)
		var dive := smoothstep(0.62, 1.0, x)
		c.jaw = lerpf(0.20, 0.0, smoothstep(0.0, 0.18, x))
		c.tongue = lerpf(16.0, 0.0, smoothstep(0.0, 0.15, x))
		c.tongue_curl = lerpf(-34.0, 0.0, smoothstep(0.0, 0.15, x))
		c.flippers = 20.0
		c.wave = tall * (1.0 - smoothstep(0.70, 0.85, x)) * (58.0 + 30.0 * sin(t * 9.5))
		c.queasy = 0.0
		c.cheeks = 0.0
		c.pop = 0.0
		c.brow = Vector2.ONE * 0.5
		c.gaze = (e.player.global_position if is_instance_valid(e.player) and e.player.is_inside_tree() else _land) + Vector3.UP
		c.gaze_weight = 1.0
		# a wink with the eye that can be seen from the beach
		var wink := maxf(0.0, 1.0 - absf(x - 0.46) / 0.07)
		c.lid_top = Vector2(0.25, maxf(0.25, wink))
		c.lid_low = Vector2(0.35, maxf(0.35, wink * 0.9))
		_stand(c, _far, (-_sea_dir).rotated(Vector3.UP, PROFILE), Vector3.UP, (lerpf(3.9, 8.6, tall) + 0.25 * sin(t * 4.0) * tall - 34.0 * dive * dive) * s, s)
		c.pose(0.0)
		e.fx.dome(_far, 0.0, 8.0)
		e.fx.collar(3.7 * s, 1.5 * s, 0.95 * (1.0 - smoothstep(0.6, 0.85, dive)))
		if _once("plunge", dive > 0.42):
			e.fx.level = _far.y
			e.fx.splash(_far, 0.6)
	if t >= GOODBYE + (2.4 if e.fx._churn > 0.0 else 0.0):
		drop()
		return false
	if t >= GOODBYE:
		e.creature.visible = false
		e.fx.collar(3.7, 1.5, 0.0)
	return true


## Takes the camera and the iris away, whatever is going on.
func drop() -> void:
	_drop_camera()
	_drop_iris()


func _drop_iris() -> void:
	if is_instance_valid(layer):
		layer.queue_free()
	layer = null
	iris = null


func _drop_camera() -> void:
	if not is_instance_valid(cam):
		cam = null
		return
	if cam.is_inside_tree() and cam.is_current() and is_instance_valid(host_cam) and host_cam.is_inside_tree():
		host_cam.make_current()
	cam.queue_free()
	cam = null


# ------------------------------------------------------------------------------------------------------------------ camera

func _host_camera(p: Node3D) -> Camera3D:
	var c: Variant = e._ask("camera", null)
	if is_instance_valid(c) and c is Camera3D:
		return c
	return p.get_viewport().get_camera_3d() if p.is_inside_tree() else null


## The side to watch from: as close as possible to where the host's camera already is, over open water, nothing in between.
func _pick_side() -> Vector3:
	var dir := Vector3.BACK
	if host_cam and host_cam.is_inside_tree():
		dir = host_cam.global_position - _site
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.BACK
	var s: float = e.creature_scale
	var space: PhysicsDirectSpaceState3D = e.get_world_3d().direct_space_state
	for a: float in [0.0, 35.0, -35.0, 70.0, -70.0, 105.0, -105.0, 140.0, -140.0, 180.0]:
		var d := dir.rotated(Vector3.UP, deg_to_rad(a))
		var at := _site + d * 27.0 * s
		if e.sample(at).zone == &"land":
			continue
		var ray := PhysicsRayQueryParameters3D.create(_site + Vector3.UP * 3.0, at + Vector3.UP * 6.0, e.obstacle_mask, e._own_rids())
		if space.intersect_ray(ray).is_empty():
			return d
	return dir


func _make_camera(p: Node3D) -> void:
	cam = Camera3D.new()
	cam.name = "OceanEncounterCamera"
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if host_cam:
		cam.near = host_cam.near
		cam.far = host_cam.far
		cam.keep_aspect = host_cam.keep_aspect
		cam.cull_mask = host_cam.cull_mask
		cam.environment = host_cam.environment
		cam.attributes = host_cam.attributes
		cam.compositor = host_cam.compositor
		_cam_from = host_cam.global_transform.orthonormalized()
		_cam_fov = host_cam.fov
	else:
		_cam_from = Transform3D(Basis(), taken.at + Vector3(0, 3, 6))
	p.get_viewport().add_child(cam)
	cam.global_transform = _cam_from
	cam.fov = _cam_fov
	cam.make_current()


func _make_iris(p: Node3D) -> void:
	layer = CanvasLayer.new()
	layer.name = "OceanEncounterIris"
	layer.layer = 90
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	iris = ShaderMaterial.new()
	iris.shader = IRIS
	iris.set_shader_parameter("bubble_map", BUBBLES)
	r.material = iris
	layer.add_child(r)
	layer.visible = false
	p.get_viewport().add_child(layer)


func _set_iris(open: float) -> void:
	if layer == null:
		return
	layer.visible = open < 0.999
	iris.set_shader_parameter("open", open)
	var size := layer.get_viewport().get_visible_rect().size if layer.is_inside_tree() else Vector2(16, 9)
	iris.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))


func _wobble() -> Vector3:
	var w: float = _shake * _shake * e.camera_shake
	return Vector3(sin(total * 31.0 + _seed), sin(total * 37.0 + 1.7 + _seed), 0.0) * 0.16 * w


func _camera_sea(c: Node3D, nose: Vector3, s: float, axis: Vector3) -> void:
	if cam == null:
		return
	var around := deg_to_rad(along([["hush", 0.0, -5.0], ["sink", 1.0, 9.0]]))
	var dist := along([["hush", 0.0, 21.0], ["hush", 1.0, 25.0], ["rise", 0.6, 28.0], ["hang", 1.0, 20.5], ["stuck", 0.3, 13.5], ["stuck", 1.0, 12.5], ["slurp", 1.0, 14.0], ["gulp", 0.6, 21.0], ["hmm", 0.4, 18.5], ["hmm", 1.0, 17.5], ["sink", 0.6, 26.0]]) * s
	var high := along([["hush", 0.0, 2.8], ["hush", 1.0, 3.4], ["rise", 0.8, 9.5], ["hang", 0.6, 12.5], ["stuck", 0.3, 13.6], ["slurp", 1.0, 13.0], ["gulp", 0.6, 8.0], ["hmm", 0.5, 6.6], ["sink", 0.7, 6.0]]) * s
	var target := along([["hush", 0.0, 0.8], ["hush", 1.0, 1.2], ["rise", 0.7, 6.0], ["hang", 0.5, 8.2], ["shut", 1.0, 10.6], ["stuck", 0.3, 11.2], ["slurp", 1.0, 10.6], ["gulp", 0.6, 6.4], ["hmm", 0.4, 5.8], ["sink", 0.5, 3.4], ["sink", 1.0, 1.4]]) * s
	var fov := along([["hush", 0.0, 44.0], ["rise", 0.8, 42.0], ["hang", 1.0, 38.0], ["stuck", 1.0, 34.0], ["hmm", 1.0, 36.0], ["sink", 0.7, 42.0]])
	var pan := along([["slurp", 1.0, 0.0], ["gulp", 0.8, 1.0], ["sink", 0.4, 0.0]])
	var dir := _toward.rotated(Vector3.UP, around)
	var at := _site + dir * dist + Vector3.UP * high
	at.y = maxf(at.y, _level + 1.4)
	var aim := Vector3(_site.x, _level + target, _site.z)
	# the swimmer is in the mouth, the rest of the animal behind: frame both
	aim += Vector3(axis.x - _site.x, 0.0, axis.z - _site.z).limit_length(4.0 * s) * along([["rise", 0.1, 0.0], ["rise", 0.7, 0.62], ["hang", 1.0, 0.50], ["shut", 1.0, 0.0]])
	if pan > 0.0:
		var eye: Vector3 = c.anchor("eye_r") if (c.anchor("eye_r") as Vector3).distance_squared_to(at) < (c.anchor("eye_l") as Vector3).distance_squared_to(at) else c.anchor("eye_l")
		aim = aim.lerp(eye + nose * 2.6 * s, pan * 0.55)
	var close := along([["hang", 0.7, 0.0], ["shut", 1.0, 1.0], ["slurp", 1.0, 0.85], ["gulp", 0.35, 0.0]])
	if close > 0.0:
		aim = aim.lerp((c.anchor("nose") as Vector3).lerp(c.anchor("chin"), 0.4) + Vector3.DOWN * 0.8 * s, close * 0.85)
	var look := Transform3D(Basis(), at).looking_at(aim, Vector3.UP)
	var x := ease_io(clampf(t / 0.9, 0.0, 1.0))
	var shot := _cam_from.interpolate_with(look, x)
	cam.global_transform = shot.translated_local(_wobble())
	cam.fov = lerpf(_cam_fov, fov, x)


func _camera_shore() -> void:
	if cam == null:
		return
	var p: Node3D = e.player
	var safe: Transform3D = taken.safe
	var x := k("fly")
	var body := p.global_position + p.global_basis.y.normalized() * float(e.player_height) * 0.5
	var far := (_far + Vector3.UP * 6.0) if _has_far else _shot_from
	var near := safe.origin + Vector3.UP * 1.0
	var aim := far.lerp(body, smoothstep(0.0, 0.35, x))
	aim = aim.lerp(near + (body - near) * 0.6, smoothstep(0.0, 1.0, k("slide")))
	var look := Transform3D(Basis(), _shore_cam).looking_at(aim, Vector3.UP)
	cam.global_transform = look.translated_local(_wobble())
	cam.fov = along([["open", 0.0, 34.0], ["aim", 1.0, 32.0], ["fly", 0.7, 52.0], ["slide", 1.0, 54.0]])
