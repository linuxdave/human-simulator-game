class_name UnFolk extends Node3D
## Somebody in The Unplace: a coat, a face, sometimes a hat, and something to say. They have all been waiting for a very long time and are not in the least impatient.
## Whoever comes near is looked at; whoever presses E is told something, one thing after the other. What is told depends on how far things have got (UnStory).

## body, neck height, head size, how far the head sits in front, dye of the head's skin
const LOOKS := {
	"usher": { "body": "usher", "head": "usher", "neck": 2.30, "k": 0.300, "ahead": 0.03, "hat": ["usher_hat", Vector3(0, 0.215, -0.03), 1.0, Vector3(-0.10, 0, 0.06)], "arms": [["usher_arm", Vector3(0.215, 1.69, 0.0), 1.0, Vector3(0, 0, 0.05)]], "voice": "usher", "tall": 2.75 },
	"tuffet": { "body": "tuffet", "head": "tuffet", "neck": 1.56, "k": 0.290, "ahead": 0.07, "hat": ["shade_hat", Vector3(0, 0.20, -0.02), 1.0, Vector3(-0.08, 0, -0.05)], "arms": [["tuffet_arm", Vector3(-0.30, 1.16, 0.10), 1.0, Vector3(-0.55, 0, -0.10)]], "voice": "tuffet", "tall": 2.0 },
	"paint": { "body": "paint", "head": "paint", "neck": 1.99, "k": 0.285, "ahead": 0.04, "hat": ["scarf", Vector3(0, 0.0, 0.0), 1.0, Vector3.ZERO], "arms": [["paint_arm", Vector3(0.21, 1.42, 0.0), 1.0, Vector3(-0.9, 0, 0.12)], ["paint_arm", Vector3(-0.21, 1.42, 0.0), -1.0, Vector3(-0.25, 0, -0.14)]], "voice": "paint", "tall": 2.2 } }
var id := ""
var who := ""					# what they are called
var face: UnFace
var body: Node3D
var arms: Array[Node3D] = []
var lines := Callable()			# (Human) -> String: what they say next
var reach := 2.8
var _t := randf() * 50.0
var _hail := 0.0
var _rest: Array[Basis] = []
var _to := 0.0
var home_yaw := 0.0


static func make(what: String, name_: String) -> UnFolk:
	var f := UnFolk.new(); var l: Dictionary = LOOKS[what]; f.id = what; f.who = name_; f.name = name_.validate_node_name(); f.body = Node3D.new(); f.add_child(f.body); var o := { "tile": 0.42 }
	f.body.add_child(UnKit.cast(l.body, Vector3.ZERO, 1.0, o)); f.face = UnFace.make(l.head, l.k); f.face.position = Vector3(0, l.neck, l.ahead); f.body.add_child(f.face); f.face.lid = 0.34
	var h: Array = l.hat; var g := UnKit.cast(h[0], h[1] / float(l.k), float(h[2]) / float(l.k), o); g.rotation = h[3]; f.face.add_child(g)
	for a: Array in l.arms: var arm := UnKit.cast(a[0], a[1], 1.0, o); arm.scale.x = signf(a[2]); arm.basis = Basis.from_euler(a[3]) * arm.basis; f.body.add_child(arm); f.arms.append(arm); f._rest.append(arm.basis)
	return f


func _ready() -> void:
	home_yaw = rotation.y; _to = home_yaw; add_to_group("usable"); var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.34; s.height = float(LOOKS[id].tall) * 0.92; c.shape = s; c.position.y = s.height * 0.5; b.add_child(c); add_child(b)


func _process(dt: float) -> void:
	_t += dt; var h := UnStory.nearest(global_position, 14.0); face.gaze = h.mouth() if h else Vector3.INF
	if h: var d := h.global_position - global_position; var want := atan2(d.x, d.z); _to = lerp_angle(home_yaw, want, 0.85) if d.length() < 7.0 else home_yaw
	else: _to = home_yaw
	rotation.y = lerp_angle(rotation.y, _to, 1.0 - exp(-dt * 1.6)); _hail = maxf(_hail - dt, 0.0); var w := smoothstep(0.0, 0.4, _hail)
	body.rotation = Vector3(0.018 * sin(_t * 0.9), 0, 0.022 * sin(_t * 0.63)); face.rotation = Vector3(0.05 * sin(_t * 0.7) + 0.05 * w * sin(_t * 6.0), 0.06 * sin(_t * 0.41), 0.09 * sin(_t * 0.5 + 1.0))
	for i in arms.size(): arms[i].basis = Basis.from_euler(Vector3(-0.30 * w * (0.7 + 0.3 * sin(_t * 4.0 + i)) + 0.03 * sin(_t * 0.8 + i), 0, 0.03 * sin(_t * 0.6 + i * 2.0))) * _rest[i]


func can_use(h: Human) -> bool: return h.state in [Human.WALK, Human.SWIM] and h.global_position.distance_to(global_position) < reach
func use_text() -> String: return "Ask " + who
func use(h: Human) -> void: tell(h, lines.call(h) if lines.is_valid() else "...")
func tell(h: Human, text: String) -> void:
	if text == "": return
	var long := clampf(1.2 + text.length() * 0.045, 2.0, 7.5); face.say(minf(long * 0.6, 3.6)); _hail = 1.6; UnStory.voice(self, str(LOOKS[id].voice), global_position + Vector3.UP * 1.8); UnStory.tell(h, who, text, long)
