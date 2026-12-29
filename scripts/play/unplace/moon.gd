class_name UnMoon extends Node3D
## The Understudy: a spare moon, in bed since before there was a sky. It knows its only line by heart. When everything is ready and somebody pulls the rope three times, it gets up,
## goes on, and it is evening for the first time. Afterwards the rope sends it back to bed, or up again.

const K := 7.0								# metres for one length of its head
const LIES := Vector3(0, 11.4, -14.9)		# the middle of its head on the pillows
const TILT := -0.50
const HANGS := Vector3(17.2, 124.0, -163.0)	# before the chalk ring on the canvas
const LARGE := 13.5
const LONG := 26.0							# seconds from the bed to the sky. Nobody hurries a moon
const ROPE := Vector3(-19.6, 0, 27.0)
# the stars on its blanket: where (in lengths of its head), how large, how far turned. The same list is in tools/unplace/folk.py, where each of them gets its cushion
const STARS := [[-0.95, 0.55, 0.15, 10], [-0.35, 0.95, 0.19, 40], [0.45, 0.62, 0.13, 5], [1.02, 1.05, 0.17, 25], [-1.15, 1.45, 0.12, 60], [0.10, 1.62, 0.21, 15], [0.80, 1.90, 0.13, 50], [-0.62, 2.05, 0.16, 33], [-1.22, 2.55, 0.18, 8], [0.30, 2.50, 0.14, 21], [1.15, 2.75, 0.19, 44], [-0.25, 3.05, 0.17, 2], [0.70, 3.35, 0.12, 30], [-0.95, 3.40, 0.13, 55], [1.45, 1.65, 0.11, 12], [-1.50, 2.0, 0.11, 70], [0.0, 0.42, 0.10, 0], [1.42, 0.50, 0.12, 18], [-1.48, 0.86, 0.11, 28]]
var scenery: UnScenery
var face: UnFace
var night: MeshInstance3D
var belly: AnimatableBody3D		# what one stands on when one stands on it
var lap: Node3D				# and what stands there too: a door, for instance. It goes up and down with every breath
var hands: Array[MeshInstance3D] = []
var rope: Node3D
var shine: OmniLight3D			# what makes it a moon
var high := 0.0				# 0 in bed, 1 in the sky
var to := 0.0
var pulls := 0
var _t := 0.0
var _breath := 0.0
var _pull := 0.0
var _awake := 0.0			# seconds it still has its eyes open
var _rest: Array[Transform3D] = []


func setup(s: UnScenery) -> void:
	scenery = s; name = "Moon"; var o := { "tile": 0.42, "swell": 0.055 }; var at := PackedVector4Array(); for q: Array in STARS: at.append(Vector4(q[0], q[1], float(q[2]) * 1.25, deg_to_rad(q[3])))
	at.resize(20); night = UnKit.cast("moon_night", UnScenery.MOON_BED + Vector3(0, -0.35, 0), K, { "tile": 0.42, "swell": 0.055, "star": at, "stars": STARS.size() }); s.add_child(night)
	face = UnFace.make("moon", K); s.add_child(face); face.lively = 0.30; face.lid = 1.0; var cap := UnKit.cast("moon_cap", Vector3.ZERO, 1.0, { "tile": 0.34 }); face.add_child(cap)
	for side: float in [1.0, -1.0]: var h := UnKit.cast("moon_hand_r" if side > 0.0 else "moon_hand_l", UnScenery.MOON_BED + Vector3(side * 5.6, 6.6, 0.2), K * 0.60, { "tile": 0.42 }); h.rotation = Vector3(0.42, side * 0.16, 0); s.add_child(h); hands.append(h); _rest.append(h.transform)
	shine = OmniLight3D.new(); shine.name = "Shine"; shine.light_color = Color(1.0, 0.93, 0.76); shine.layers = Unplace.OWN; shine.light_cull_mask = Unplace.OWN; shine.light_energy = 0.0; shine.visible = false; shine.light_volumetric_fog_energy = 0.0; shine.omni_attenuation = 0.6; s.add_child(shine)
	_rope(); _bed(); var out := UnStory.kept().up as bool; high = 1.0 if out else 0.0; to = high; pulls = 3 if out else 0; _place(); s.evening(high); add_to_group("usable")


## One can climb about on it, and jump. It is used to that.
func _bed() -> void:
	var b := UnKit.solid(night, "cloth"); var c := b.get_child(0); b.remove_child(c); belly = AnimatableBody3D.new(); belly.name = "Belly"; belly.sync_to_physics = false; belly.collision_layer = 1; belly.collision_mask = 0; belly.position = b.position; belly.set_meta("surface", "cloth"); belly.set_meta("bounce", 0.85); belly.add_child(c); scenery.solids.add_child(belly); b.free()
	lap = Node3D.new(); lap.name = "Lap"; lap.position = night.position; add_child(lap)
## How much of the blanket is still up when it has gone: nobody was under it.
func _flat() -> float: return lerpf(1.0, 0.42, smoothstep(0.0, 0.14, high))
func _physics_process(_dt: float) -> void:
	var k := _flat(); var up := 0.17 * (1.0 + sin(_breath)) if high == 0.0 else 0.0; belly.position.y = night.position.y + up; lap.position.y = night.position.y + up
	var c := belly.get_child(0) as Node3D; if c.scale.y != k: c.scale.y = k; for d: Node3D in lap.get_children(): if not d.has_meta("high"): d.set_meta("high", d.position.y)
	if k == _was: return
	if k > _was: _lift()
	_was = k; for d: Node3D in lap.get_children(): d.position.y = float(d.get_meta("high")) * k
var _was := 1.0
## It lies down again, and somebody is standing in its bed: they are taken along on top of the blanket.
func _lift() -> void:
	for h: Human in Human.all:
		var p := h.global_position; var d := p - scenery.global_position; if absf(d.x) > 13.0 or d.z < -13.0 or d.z > 19.0 or d.y < 0.0 or d.y > 14.0: continue
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, scenery.global_position.y + 16.0, p.z), Vector3(p.x, scenery.global_position.y - 1.0, p.z), 1)); if not hit.is_empty() and hit.collider == belly and hit.position.y > p.y - 0.04: h.global_position.y = hit.position.y + 0.05; h.velocity.y = maxf(h.velocity.y, 0.0)


func _rope() -> void:
	rope = Node3D.new(); rope.name = "Rope"; rope.position = Vector3(ROPE.x, scenery.land.height(ROPE.x, ROPE.z) + 3.3, ROPE.z); add_child(rope); rope.add_child(UnKit.cast("tassel", Vector3.ZERO, 2.3, { "tile": 0.5 }))
	for i in 7: rope.add_child(UnKit.cast("cord", Vector3(0, i * 5.88 * 2.3, 0), 2.3, { "tile": 0.5 }))
	var b := UnPull.new(); b.name = "Pull"; b.moon = self; b.collision_layer = 8; b.collision_mask = 0; var c := CollisionShape3D.new(); var q := CapsuleShape3D.new(); q.radius = 0.55; q.height = 2.8; c.shape = q; b.add_child(c); b.position = Vector3(0, -1.2, 0); rope.add_child(b)


## What one pulls it by: with a tongue, or by hand.
class UnPull extends AnimatableBody3D:
	var moon: UnMoon
	func _init() -> void: sync_to_physics = false
	func _ready() -> void: add_to_group("usable")
	func lick_point(_from: Vector3) -> Vector3: return global_position
	func lick_weight() -> float: return 0.45
	func licked(h: Human) -> bool: moon.pull(h); return false
	func can_use(h: Human) -> bool: return h.state == Human.WALK and Vector2(h.global_position.x - global_position.x, h.global_position.z - global_position.z).length() < 2.6 and absf(h.global_position.y - global_position.y) < 4.0
	func use_text() -> String: return "Pull the rope"
	func use(h: Human) -> void: moon.pull(h)


func busy() -> bool: return high != to
func pull(h: Human) -> void:
	if _pull > 0.05: return
	_pull = 1.0; Sfx.play("un_rope", rope.global_position, 2.0)
	if busy(): UnStory.tell(h, "The Moon", "I am on my way! One does not hurry a moon."); return
	if UnStory.done(UnStory.OPENING): Sfx.play("un_bell", rope.global_position, 0.0); _go(0.0 if to > 0.5 else 1.0); return
	if not UnStory.ready():
		Sfx.play("un_bell", rope.global_position, -4.0, 0.8); var left: Array = UnStory.FIRST.filter(func(j: String) -> bool: return not UnStory.done(j)); UnStory.tell(h, "Mr. Presently, from far away", "Not yet! There is still no %s." % String({ "un_cue": "Cue", "un_calves": "herd worth mentioning", "un_tea": "sugar in the tea" }[left[0]])); return
	pulls = UnStory.count(UnStory.OPENING) + 1; Sfx.play("un_bell", rope.global_position, 0.0, 0.9 + 0.12 * pulls); UnStory.add(UnStory.OPENING, "pull%d" % pulls, h)
	match pulls:
		1: _awake = 12.0; Sfx.play("un_moon_yawn", face.global_position, 6.0); _say(h, "Mmh? Was that... for me?", 3.0)
		2: _awake = 30.0; Sfx.play("un_moon_say_2", face.global_position, 6.0); _say(h, "My feet are cold. I have FEET! Has it begun?", 4.0)
		_: _awake = 60.0; _say(h, "Oh. Oh my. Here I go. How does one go?", 5.0); _go(1.0)


func _say(h: Human, t: String, secs: float) -> void: face.say(secs * 0.7); if h: UnStory.tell(h, "The Moon", t, secs + 1.5)
func _go(where: float) -> void:
	to = where; UnStory.kept().up = where > 0.5; Save.touch(); Sfx.play("un_moon_rise" if where > 0.5 else "un_moon_yawn", scenery.global_position + Vector3(0, 20, 0), 6.0)


func can_use(h: Human) -> bool: var d := h.global_position - scenery.global_position; return high == 0.0 and h.state == Human.WALK and absf(d.x) < 20.0 and d.z > -20.0 and d.z < 36.0
func use_text() -> String: return "Whisper to the moon"
func use(h: Human) -> void: _awake = maxf(_awake, 3.5) if UnStory.ready() else _awake; Sfx.play("un_moon_say_%d" % randi_range(1, 3), face.global_position, 5.0); _say(h, UnStory.moon(h), 4.5)


func _process(dt: float) -> void:
	_t += dt; _awake = maxf(_awake - dt, 0.0); _pull = maxf(_pull - dt * 0.75, 0.0); rope.position.y = scenery.land.height(ROPE.x, ROPE.z) + 3.3 - 1.15 * sin(clampf(_pull, 0.0, 1.0) * PI); rope.rotation.z = 0.012 * sin(_t * 0.7); rope.rotation.x = 0.010 * sin(_t * 0.53)
	if high != to: high = move_toward(high, to, dt / LONG); scenery.evening(smoothstep(0.10, 0.90, high)); if high == to: _arrived()
	var was := sin(_breath); _breath += dt * TAU / 7.5; var b := sin(_breath); night.set_instance_shader_parameter("breath", 0.5 + 0.5 * b)
	if high == 0.0 and _awake <= 0.0 and (was < -0.2) != (b < -0.2) and UnStory.nearest(scenery.global_position, 75.0): Sfx.play("un_moon_in" if b > was else "un_moon_out", face.global_position, 2.0)
	face.lid = lerpf(face.lid, 0.12 if high > 0.02 or pulls >= 3 else 0.42 if _awake > 0.0 else 1.0, 1.0 - exp(-dt * 1.3)); face.mouth = lerpf(face.mouth, 0.55 if high > 0.02 and high < 0.98 else 0.10 + 0.14 * maxf(b, 0.0) if high == 0.0 and _awake <= 0.0 else 0.06, 1.0 - exp(-dt * 1.5)); _look(); _place()


func _look() -> void:
	var h := UnStory.nearest(face.global_position, 400.0) if face.lid < 0.9 else null; face.gaze = h.global_position + Vector3.UP * 1.4 if h else Vector3.INF
func _arrived() -> void:
	if high > 0.5: Sfx.play("un_applause", scenery.global_position + Vector3(0, 16, 60), 6.0); UnStory.all("The Moon:  I am up! Is this up? I can see everybody!", 7.0); face.say(3.0)
	else: UnStory.all("The Moon:  That went well, I think. Good... night...", 6.0)


## From the pillow, up over the footboard so that everybody sees it go, and then away into the north.
func _place() -> void:
	var t := smoothstep(0.0, 1.0, high); var a := LIES; var b := Vector3(-7, 52, -8); var c := HANGS; face.position = a.lerp(b, t).lerp(b.lerp(c, t), t); var size := lerpf(K, LARGE, smoothstep(0.35, 1.0, high)); var eye := Vector3(0, 16.0, 40.0) - face.position; var q := Basis.looking_at(eye.normalized(), Vector3.UP, true) if high > 0.0 else Basis(); var lying := Basis(Vector3.RIGHT, TILT)
	var turn := lying if high == 0.0 else Basis(lying.get_rotation_quaternion().slerp(q.get_rotation_quaternion(), smoothstep(0.02, 0.45, high))); face.transform = Transform3D((turn * Basis(Vector3.BACK, 0.05 * sin(_t * 0.4))).scaled(Vector3.ONE * size), face.position + Vector3(0, 0.10 * sin(_breath) if high == 0.0 else 0.5 * sin(_t * 0.33) * high, 0))
	var lit := smoothstep(0.30, 1.0, high); shine.visible = lit > 0.0; shine.light_energy = 5.5 * lit; shine.position = face.position + (eye.normalized() * 2.1 + Vector3(0, 0.5, 0)) * size; shine.omni_range = size * 4.2
	# nobody was under the blanket: it sinks together, and the hands let go
	var gone := smoothstep(0.0, 0.14, high); night.scale = Vector3(K, K * lerpf(1.0, 0.42, gone), K)
	for i in 2: hands[i].visible = gone < 0.99; hands[i].transform = _rest[i].translated(Vector3(0, -9.0 * gone, 6.0 * gone) + Vector3(0, 0.06 * sin(_breath), 0))
