class_name UnAunts extends Node3D
## Three aunts as tall as houses, up to their aprons in a sea of milk, and a tea table that nobody has ever got up from. One gets there over the saucers. The sugar has to be caught.

const K := 4.5
# who, where, which way she looks (degrees), dye of the skin, how wide she is, and which cup is hers
const SET := [["hem", Vector3(-23.5, 12.2, -140.0), 82.0, Color(1.0, 0.95, 0.92), 0.92, Vector3(-7.8, 0, -3.2)], ["haw", Vector3(0.5, 12.8, -165.5), 2.0, Color(1.0, 0.93, 0.88), 1.10, Vector3(0.4, 0, -8.8)], ["um", Vector3(23.5, 12.2, -143.5), -80.0, Color(0.95, 0.95, 1.0), 1.02, Vector3(8.3, 0, -2.6)]]
const STEPS := 6
var faces: Array[UnFace] = []
var bodies: Array[Node3D] = []
var arms: Array[Node3D] = []
var life: UnLife
var _t := 0.0
var _turn: Array[float] = [0.0, 0.0, 0.0]


func setup(l: UnLife) -> void:
	life = l; name = "Aunts"
	for q: Array in SET:
		var b := Node3D.new(); b.name = "Aunt" + String(q[0]).capitalize(); b.position = q[1]; b.rotation.y = deg_to_rad(q[2]); add_child(b); bodies.append(b); var o := { "tile": 0.36, "swell": 0.02 }; b.add_child(UnKit.cast("aunt_" + q[0], Vector3.ZERO, K, o))
		var f := UnFace.make(q[0], K, q[3]); f.lid = 0.38; b.add_child(f); f.add_child(UnKit.cast("hair_" + q[0], Vector3.ZERO, 1.0, { "tile": 0.36 })); faces.append(f)
		for side: float in [1.0, -1.0]: var a := UnKit.cast("aunt_arm", Vector3(side * 1.90 * float(q[4]), -3.42, 0.20) * K, K, o); a.scale.x = side * K; a.rotation = Vector3(-0.10, -side * 0.30, 0); b.add_child(a); arms.append(a)
	for i in STEPS: var s := UnSaucer.new(); s.which = i; add_child(s); s.setup(); s.position = Vector3(1.5 * sin(i * 2.1), -3.82, -91.8 - i * 6.55)
	var feet := PackedVector4Array([Vector4(UnScenery.TABLE.x, UnScenery.TABLE.z, 13.6, 0)]); for q: Array in SET: feet.append(Vector4(q[1].x, q[1].z, 6.6, 0))
	for i in STEPS: feet.append(Vector4(1.5 * sin(i * 2.1), -91.8 - i * 6.55, 2.5, 0))
	feet.resize(12); l.scenery.land.milk.set_shader_parameter("foot", feet)
	for i in 3: var s := UnSugar.new(); s.which = i; s.aunts = self; add_child(s); s.setup(UnStory.has(UnStory.TEA, "lump%d" % i))
	var talk := Spot.at(UnScenery.TABLE + Vector3(0, 2.4, 0), "Talk to the Aunts", Callable(), 15.5); talk.set_script(preload("res://scripts/play/unplace/tea_talk.gd")); talk.aunts = self; add_child(talk)


func say(h: Human) -> void:
	var q: Array = UnStory.aunts(); var i: int = q[0]; faces[i].say(2.6); _turn[i] = 1.0; UnStory.voice(self, "aunt", faces[i].global_position); UnStory.tell(h, q[1], q[2], 4.0)


## The cup that this lump belongs in, from the middle of the bed.
func cup(i: int) -> Vector3: return UnScenery.TABLE + Vector3(0, 3.2, 0) + (SET[i][5] as Vector3)


func _process(dt: float) -> void:
	_t += dt; var h := UnStory.nearest(global_position + UnScenery.TABLE, 90.0)
	for i in 3:
		_turn[i] = maxf(_turn[i] - dt * 0.4, 0.0); faces[i].gaze = h.mouth() if h else faces[(i + 1) % 3].global_position; faces[i].rotation = Vector3(0.20 + 0.05 * sin(_t * 0.5 + i) + 0.08 * _turn[i] * sin(_t * 3.0), 0.12 * sin(_t * 0.27 + i * 2.0), 0.07 * sin(_t * 0.33 + i)); bodies[i].position.y = float((SET[i][1] as Vector3).y) + 0.16 * sin(_t * 0.6 + i * 1.7)
		for s in 2: arms[i * 2 + s].rotation.x = -0.10 + 0.04 * sin(_t * 0.6 + i * 1.7 + s) - 0.10 * _turn[i] * absf(sin(_t * 2.6))


## A saucer to step on. It dips a little, and rings.
class UnSaucer extends AnimatableBody3D:
	var which := 0
	var _down := 0.0
	var _on := false
	var _y := INF
	func setup() -> void:
		sync_to_physics = false; collision_layer = 1; collision_mask = 0; set_meta("surface", "stone"); var g := UnKit.scan("saucer", Vector3.ZERO, 40.0, 40.0 * which, { "dull": 0.8 }); add_child(g); var b := UnKit.solid(g, "stone"); var c := b.get_child(0); b.remove_child(c); c.transform = b.transform; add_child(c); b.free()
	func _physics_process(dt: float) -> void:
		if _y == INF: _y = position.y
		var on := false; for h: Human in Human.all: var d := h.global_position - global_position; if Vector2(d.x, d.z).length() < 2.7 and d.y > -0.4 and d.y < 1.2 and h.is_on_floor(): on = true
		if on and not _on: Sfx.play("un_saucer_%d" % (which % 3 + 1), global_position, 0.0, 0.9 + 0.06 * which); Fx.burst(get_parent(), position + Vector3(0, 0.05, 0), 26, 0.9, Vector2(0.10, 0.10), 2.6, 70.0, [Color(0.96, 0.93, 0.90), Color(1, 1, 1)], -9.0, true)
		_on = on; _down = lerpf(_down, 0.16 if on else 0.0, 1.0 - exp(-dt * 4.0)); position.y = _y - _down + 0.05 * sin(Time.get_ticks_msec() * 0.0009 + which)


## A lump of sugar that has seen the birds do it. Every seven seconds it forgets how, and hangs in the air for a moment: that is when to catch it.
class UnSugar extends AnimatableBody3D:
	enum { FLY, CAUGHT, SUNK }
	var aunts: UnAunts
	var which := 0
	var state := FLY
	var _t := randf() * 9.0
	var _from := Vector3.ZERO
	var _far := 0.0
	var _wings: Array[MeshInstance3D] = []
	var _hum: AudioStreamPlayer3D
	func setup(caught: bool) -> void:
		sync_to_physics = false; collision_layer = 8; collision_mask = 0; name = "Lump%d" % which; var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.62; c.shape = s; add_child(c); add_child(UnKit.cast("lump", Vector3.ZERO, 3.4, { "tile": 0.30 }))
		for side: float in [1.0, -1.0]: for back: float in [0.0, 1.0]: var w := UnKit.cast("wing", Vector3(side * 0.30, 0.20, -0.06 - 0.22 * back), 2.5 - 0.7 * back, { "tile": 0.5, "latex": 1.0 }); w.scale.x *= side; w.set_meta("side", side); w.set_meta("back", back); add_child(w); _wings.append(w)
		if caught: state = SUNK; visible = false; collision_layer = 0
		if ResourceLoader.exists("res://assets/sounds/un_sugar_buzz.ogg"): _hum = AudioStreamPlayer3D.new(); var n: AudioStream = load("res://assets/sounds/un_sugar_buzz.ogg").duplicate(); n.set("loop", true); _hum.stream = n; _hum.bus = "SFX"; _hum.unit_size = 5.0; _hum.max_distance = 45.0; _hum.volume_db = 2.0; _hum.autoplay = state == FLY; _hum.pitch_scale = 0.9 + 0.12 * which; add_child(_hum)
	func lick_point(_from_: Vector3) -> Vector3: return global_position
	func lick_weight() -> float: return 0.75
	func licked(h: Human) -> bool:
		if state != FLY: return false
		state = CAUGHT; collision_layer = 0; _from = position; _far = 0.0; Sfx.play("un_sugar_catch", global_position, 3.0); UnStory.tell(h, "", ["Got it! It says: fine. FINE.", "Got it! It was only showing off.", "Got it! Sweet."][which], 2.6); _who = h; return false
	var _who: Human
	func _physics_process(dt: float) -> void:
		if state == SUNK: return
		_t += dt; var flap := sin(_t * 26.0); for w in _wings: var side: float = w.get_meta("side"); var back: float = w.get_meta("back"); w.rotation = Vector3(0.12 + 0.2 * back, side * (0.25 + 0.5 * back), side * (0.25 + 0.62 * flap * (1.0 - 0.25 * back)))
		if state == FLY:
			var w := 0.36 + 0.04 * which; var a := w * (_t + sin(_t * 0.9) / 0.9) + which * TAU / 3.0; var r := 9.2 + 1.6 * sin(_t * 0.37 + which * 2.0); var at := UnScenery.TABLE + Vector3(cos(a) * r, 4.7 + 0.8 * sin(_t * 0.9 + which) + 0.25 * sin(_t * 3.1), sin(a) * r); var d := at - position; position = at
			if d.length() > 0.001 and d.length() < 2.0: rotation = Vector3(0.12 * sin(_t * 2.3), atan2(d.x, d.z), 0.25 * sin(_t * 1.7))
			return
		_far += dt / 1.15; var goal := aunts.cup(which); position = _from.lerp(goal, smoothstep(0.0, 1.0, _far)) + Vector3.UP * 4.0 * sin(clampf(_far, 0.0, 1.0) * PI); rotation += Vector3(3.0, 2.2, 0) * dt
		if _far >= 1.0:
			state = SUNK; visible = false; if _hum: _hum.stop()
			Sfx.play("un_milk", global_position, 4.0, 1.2); Fx.burst(aunts, goal, 60, 1.1, Vector2(0.16, 0.16), 5.5, 32.0, [Color(0.62, 0.36, 0.18), Color(0.80, 0.55, 0.32), Color(0.95, 0.85, 0.7)], -9.0, true); UnStory.add(UnStory.TEA, "lump%d" % which, _who)
