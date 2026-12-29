class_name UnChoir extends Node3D
## Five mouths in a cliff that know one note each, and had fallen asleep over it. Whoever licks one on the tongue wakes it. When all five are awake they remember the Cue,
## and after that they can be played like an organ, by anybody with a tongue.

# the kind of mouth, where on the circle round the choir's hollow (degrees, 0 is east, 90 south), how far from its middle, how high, how large
const SET := [["mouth_round", -64.0, 27.0, 3.4, 7.0], ["mouth_wide", -34.0, 29.0, 5.2, 7.2], ["mouth_glad", -2.0, 29.5, 3.6, 8.2], ["mouth_wide", 30.0, 28.5, 5.4, 6.8], ["mouth_round", 61.0, 27.0, 4.0, 8.0]]
const TUNE := [1, 3, 0, 2, 4]		# who sings after whom, when they remember it
var mouths: Array[UnMouth] = []
var _cue := -1.0


func setup(l: UnLife) -> void:
	name = "Choir"; var land := l.scenery.land
	for i in SET.size():
		var q: Array = SET[i]; var a := deg_to_rad(q[1]); var at := Vector3(UnScenery.CHOIR.x + cos(a) * float(q[2]), 0, UnScenery.CHOIR.z + sin(a) * float(q[2])); at.y = land.height(at.x, at.z) + float(q[3])
		var m := UnMouth.new(); m.choir = self; m.which = i; add_child(m); m.setup(q[0], float(q[4])); m.position = at; m.rotation = Vector3(0.13, -a - PI * 0.5, [0.06, -0.05, 0.02, 0.07, -0.08][i]); m.awake = UnStory.has(UnStory.CUE, UnStory.MOUTHS[i][0]) or UnStory.done(UnStory.CUE); mouths.append(m)


func woken(m: UnMouth, h: Human) -> void:
	var was := UnStory.done(UnStory.CUE); UnStory.add(UnStory.CUE, UnStory.MOUTHS[m.which][0], h)
	if UnStory.done(UnStory.CUE) and not was: _cue = 0.0
## They have it! One after the other, and then all together.
func _process(dt: float) -> void:
	if _cue < 0.0: return
	var was := _cue; _cue += dt
	for i in TUNE.size(): var at := 2.2 + i * 0.85; if was < at and _cue >= at: mouths[TUNE[i]].sing(2.6)
	if was < 7.0 and _cue >= 7.0: Sfx.play("un_cue", UnScenery.CHOIR + UnLife.origin(self) + Vector3.UP * 6.0, 6.0); for m in mouths: m.sing(4.5, false)
	if _cue > 12.0: _cue = -1.0


## One of them. It is as solid as the rock it came with, and its tongue is the part to lick.
class UnMouth extends StaticBody3D:
	var choir: UnChoir
	var which := 0
	var k := 6.0
	var awake := false
	var _sung := 0.0
	var _long := 1.0
	var _open := 0.0
	var _t := randf() * 30.0
	var _parts: Array[MeshInstance3D] = []
	var _said := 0

	func setup(id: String, size: float) -> void:
		k = size; name = String(UnStory.MOUTHS[which][1]).to_pascal_case(); collision_layer = 1 | 8; collision_mask = 0; add_to_group("usable"); var o := { "tile": 0.62, "deep": 0.8, "hinge": Vector3(0, -0.21, -0.10), "jaw": 0.36, "latex": 1.0 }
		for q: String in ["", "_teeth", "_tongue"]: var g := UnKit.cast(id + q, Vector3(0, 0.43 * k, 0), k, o); add_child(g); _parts.append(g)
		var b := UnKit.solid(_parts[0], "stone"); var c := b.get_child(0); b.remove_child(c); c.transform = b.transform; add_child(c); b.free(); set_meta("surface", "stone")
	func lick_point(_from: Vector3) -> Vector3: return global_transform * Vector3(0, -0.02 * k, 0.86 * k)
	func lick_weight() -> float: return 0.40
	func licked(h: Human) -> bool:
		var first := not awake; awake = true; sing(3.2); if not first and _jar: _spit(h)
		Fx.hearts(get_parent().get_parent(), lick_point(Vector3.ZERO)) if first else Fx.burst(get_parent().get_parent(), lick_point(Vector3.ZERO), 14, 0.8, Vector2(0.10, 0.10), 2.2, 45.0, [Color(0.86, 0.94, 1.0), Color(1, 1, 1)], -8.0, true)
		if first: choir.woken(self, h)
		if first or randf() < 0.25: speak(h)
		return false
	## There is a Tuesday in there. One can see it shine. It only comes out when she lets go of a proper note.
	var _jar: UnDay
	func swallow() -> void:
		_jar = UnDay.jar("choir", Vector3(0, -0.02 * k, 0.56 * k)); add_child(_jar); _jar.monitoring = false; _jar.collision_layer = 0; _jar.scale = Vector3.ONE * 1.2
	func _spit(h: Human) -> void:
		var j := _jar; _jar = null; var from := j.global_position; var to := global_transform * Vector3(0.10 * k, 0, 1.75 * k); to.y = get_parent().get_parent().scenery.land.height(position.x + to.x - global_position.x, position.z + to.z - global_position.z) + global_position.y - position.y + 0.25; await get_tree().create_timer(0.7).timeout
		var t := j.create_tween(); t.tween_method(func(q: float) -> void: j.global_position = from.lerp(to, q) + Vector3.UP * 3.4 * sin(q * PI), 0.0, 1.0, 1.1); t.tween_callback(func() -> void: j.monitoring = true; j.collision_layer = 8; UnStory.tell(h, d_name(), "Pardon me. That was a Tuesday.", 3.5))
	func d_name() -> String: return UnStory.MOUTHS[which][1]
	func speak(h: Human) -> void: var d: Array = UnStory.MOUTHS[which]; UnStory.tell(h, d[1], d[2][_said % 2], 3.0); _said += 1
	func can_use(h: Human) -> bool: var d := h.global_position - global_position; return h.state == Human.WALK and Vector2(d.x, d.z).length() < 0.86 * k + 5.0 and absf(d.y) < 13.0
	func use_text() -> String: return ("Ask %s to sing" if awake else "Say aah to %s") % UnStory.MOUTHS[which][1]
	func use(h: Human) -> void:
		if awake:
			sing(3.2); if _jar: _spit(h)
		else: speak(h); _sung = maxf(_sung, 0.9); _long = 0.9
	func sing(secs: float, heard := true) -> void: _sung = secs; _long = secs; if heard: Sfx.play("un_sing_%d" % (which + 1), global_position, 7.0)

	func _process(dt: float) -> void:
		_t += dt; _sung = maxf(_sung - dt, 0.0); var on := _sung > 0.0; var want := 0.86 + 0.05 * sin(_t * 31.0) if on else 0.10 + 0.05 * sin(_t * 1.1) if awake else 0.30 * pow(maxf(sin(_t * 0.62), 0.0), 3.0)		# asleep it only yawns, now and then, and one can see its tongue
		_open = lerpf(_open, want, 1.0 - exp(-dt * (7.0 if on else 1.6))); for g in _parts: g.set_instance_shader_parameter("open", _open)
