class_name TallBoat extends AnimatableBody3D
## The Tall Story: a small boat with a giraffe in it who does not fit under the bridge. Every few minutes, if there is somebody who could see it, it sails from the bay out to sea, or home again. Before the bridge it toots, and then it waits until there is room for a neck.
## What floats comes from tools/drive/boat.py.

## From its place in the bay to its place at sea, in the frame of the drawbridge: metres north of the road, metres towards the old town.
const WAY: Array[Vector2] = [Vector2(-66, 36), Vector2(-57, 19), Vector2(-42, 5), Vector2(-26, 0), Vector2(0, 0), Vector2(28, 0), Vector2(62, 5), Vector2(104, 20), Vector2(146, 44)]
const FAST := 3.4				# metres a second
const ASK := 80.0				# so far from the bridge it toots,
const HALT := 21.0				# and so far from it it waits
const PAST := -17.0				# and when it is so far beyond, the bridge may close
const SEEN := 270.0				# with nobody nearer to the bridge than that it does not bother
const PAUSE := [230.0, 340.0]	# seconds from one trip to the next
const PATIENCE := 75.0			# seconds that it waits for a ship that nobody steers. The current is faster (aside); if not, it shoulders its way past
const SAYS := { "ask": ["Excuse me! Long neck.", "Coming through! Well. Not under.", "Could somebody lift that, please?"], "thanks": ["Thank you! Lovely bridge.", "Much obliged. Up here.", "I could have ducked. I did not want to."], "wait": ["No hurry. I can see everything.", "Hm. Nice lamps.", "I am eating my lunch, then."] }

var bridge: Drawbridge
var main: Main
var sails := false
var out := true					# to sea, the next time; otherwise home
var d := 0.0					# how far along its way, from the bay
var speed := 0.0
var trips := 0
var _curve := Curve2D.new()
var _pause := 16.0
var _yaw := 0.0
var _heave := 0.0
var _pitch := 0.0
var _roll := 0.0
var _asked := false
var _thanked := false
var _waits := 0.0
var _label: Label3D
var _said := 0.0
var _lamp: OmniLight3D


func setup(b: Drawbridge) -> void:
	bridge = b; main = b.main; name = "TallStory"; sync_to_physics = false; collision_layer = 1; collision_mask = 0; NibbleDrive.fill(self, "boat_tall")
	for i in WAY.size():
		var p := b.transform * Vector3(WAY[i].x, 0, WAY[i].y); var q := (WAY[mini(i + 1, WAY.size() - 1)] - WAY[maxi(i - 1, 0)]) / 6.0; var h := b.transform.basis * Vector3(q.x, 0, q.y); _curve.add_point(Vector2(p.x, p.z), -Vector2(h.x, h.z), Vector2(h.x, h.z))
	var g := NibbleDrive.put(self, "boat_tall", Transform3D.IDENTITY, "bridge", false); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; var l := NibbleDrive.put(self, "boat_glass", Transform3D.IDENTITY, "bridge", false); l.material_override = (b.get_parent() as NibbleDrive)._bulbs; l.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_lamp = OmniLight3D.new(); _lamp.position = Vector3(-0.6, 2.5, -3.2); _lamp.omni_range = 9.0; _lamp.light_color = Color(1.0, 0.78, 0.50); _lamp.visible = false; _lamp.distance_fade_enabled = true; _lamp.distance_fade_begin = 90.0; add_child(_lamp)
	_passenger(); _yaw = _heading(); _place(0.0)


## The giraffe, with a ring round its neck in case of the worst, and a cap that nobody checked.
func _passenger() -> void:
	if Beast.kinds.is_empty(): Beast.kinds = Data.read("beasts").kinds
	var m := Beast.body("giraffe", 0); m.position = Vector3(0, 0.55, 0.42); add_child(m); var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]; ap.play("idle"); ap.speed_scale = 0.8; var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]; var up := m.global_transform.affine_inverse() * sk.global_transform if m.is_inside_tree() else sk.transform
	for q: Array in [["neck_02", NibbleDrive.mesh("boat_ring"), Transform3D(Basis(Vector3.RIGHT, 0.50), Vector3(0, 3.42, 0.32))], ["head", Packs.mesh("farm_hats", "sea_cap"), Transform3D((Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.05)).scaled(Vector3.ONE * 1.2), Vector3(0, 4.86, 1.08))]]:
		var a := BoneAttachment3D.new(); a.bone_name = q[0]; sk.add_child(a); var o := MeshInstance3D.new(); o.mesh = q[1]; o.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; o.visibility_range_end = 240.0; o.transform = (up * sk.get_bone_global_rest(sk.find_bone(q[0]))).affine_inverse() * (q[2] as Transform3D); a.add_child(o)
	_label = Beast.label(); _label.position = Vector3(0, 6.3, 1.6); _label.visibility_range_end = 75.0; _label.pixel_size = 0.0075; add_child(_label)


func _heading() -> float: var a := _curve.sample_baked(maxf(d - 0.8, 0.0)); var b := _curve.sample_baked(minf(d + 0.8, _curve.get_baked_length())); var v := (b - a) * (1.0 if out else -1.0); return atan2(v.x, v.y)
## Metres to the bridge; less than nothing: past it.
func to_go() -> float: var x := (bridge.inv * global_position).x; return -x if out else x
## Whether the bridge has to go up for it.
func wants() -> bool: return sails and to_go() < ASK and to_go() > PAST
func start() -> void: if not sails: sails = true; _asked = false; _thanked = false; _waits = 0.0; trips += 1


## Somebody has left the big ship lying about: is it across the way that is still to go?
func _meets(s: Ship) -> bool:
	if s == null or s.state != Ship.SAIL or s.under_way(): return false
	var o := _curve.get_closest_offset(s.at); var ahead := (o - d) * (1.0 if out else -1.0); return ahead > -6.0 and ahead < 64.0 and s.at.distance_to(_curve.sample_baked(o)) < 17.0
## Which way such a ship has to go to be out of its way (x and z of the world, 1 long). Nothing: it may lie where it is.
func aside(at: Vector2) -> Vector2:
	if not sails: return Vector2.ZERO
	var o := _curve.get_closest_offset(at); var c := _curve.sample_baked(o); var off := at - c; if off.length() > 26.0 or (o - d) * (1.0 if out else -1.0) < -12.0: return Vector2.ZERO
	var along := (_curve.sample_baked(minf(o + 1.0, _curve.get_baked_length())) - _curve.sample_baked(maxf(o - 1.0, 0.0))).normalized(); var side := Vector2(-along.y, along.x); var city := bridge.transform.basis * Vector3(0, 0, -1)
	return side * (signf(side.dot(off)) if absf(side.dot(off)) > 5.0 else signf(side.dot(Vector2(city.x, city.z))))


var _kept := 0.0
var _look_in := 0.0
func _physics_process(dt: float) -> void:
	if Slumber.lazy(self, 220.0): _kept += dt; return
	dt += _kept; _kept = 0.0
	var s := main.ship; var far := INF; if s and s.under_way(): far = s.at.distance_to(Vector2(global_position.x, global_position.z))
	if not sails:
		speed = 0.0; _yaw = rotate_toward(_yaw, _heading(), dt * 0.16)		# it swings round at its buoy
		_look_in -= dt; var look := _look_in <= 0.0; if look: _look_in += 0.25
		if main.playing and look and bridge.is_shut() and far > 170.0 and Human.all.any(func(h: Human) -> bool: return h.global_position.distance_to(bridge.global_position) < SEEN): _pause -= 0.25; if _pause <= 0.0: start()
	else:
		var end := _curve.get_baked_length(); var left := end - d if out else d; var to := to_go(); var want := minf(FAST, sqrt(0.7 * left) + 0.12)
		if to > 0.0 and bridge.tilt < Drawbridge.CLEARED: want = minf(want, sqrt(maxf(to - HALT, 0.0) * 0.9))
		if absf(to) > 16.0:
			if far < 45.0: want = 0.0		# after you, captain
			elif _waits < PATIENCE and _meets(s): want = 0.0; _waits += dt
		speed = move_toward(speed, want, dt * 0.7); d = clampf(d + speed * dt * (1.0 if out else -1.0), 0.0, end); _yaw = lerp_angle(_yaw, _heading(), 1.0 - exp(-dt * 1.5))
		if not _asked and to < ASK: _asked = true; _say("ask"); Sfx.play("bridge_toot", global_position, 2.0)
		elif _asked and not _thanked and to < 4.0: _thanked = true; _say("thanks")
		elif _asked and not _thanked and speed < 0.05 and _said <= 0.0 and to < HALT + 2.0: _say("wait")
		if left < 0.25: sails = false; out = not out; _pause = randf_range(PAUSE[0], PAUSE[1])
	_place(dt)


func _place(dt: float) -> void:
	var at := _curve.sample_baked(d); var t := main.world.terrain; var c := cos(_yaw); var s := sin(_yaw); var on := func(x: float, z: float) -> float: return t.swell(at.x + x * c + z * s, at.y - x * s + z * c)
	var bow: float = on.call(0.0, 3.6); var stern: float = on.call(0.0, -3.6); var left: float = on.call(1.4, 0.0); var right: float = on.call(-1.4, 0.0); var k := 1.0 - exp(-dt * 3.0) if dt > 0.0 else 1.0
	_heave = lerpf(_heave, (bow + stern + left + right) * 0.23, k); _pitch = lerpf(_pitch, clampf(-(bow - stern) / 7.2, -0.12, 0.12) - speed * 0.006, k); _roll = lerpf(_roll, clampf((left - right) / 2.8, -0.12, 0.12), k)
	global_transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.BACK, _roll), Vector3(at.x, t.sea + _heave, at.y))


func _process(dt: float) -> void: _said = maxf(_said - dt, 0.0); _label.modulate.a = minf(_said * 2.0, 1.0); _label.outline_modulate.a = _label.modulate.a
func _say(what: String) -> void: var l: Array = SAYS[what]; _label.text = l[randi() % l.size()]; _said = 5.0 if what != "wait" else 9.0
func set_lamps(power: float) -> void: _lamp.visible = power > 0.01; _lamp.light_energy = power * 0.5
