class_name Shove extends Node3D
## Shove! A round patch of sand behind the house, for two. Whoever leaves it first has lost the round, and three rounds make a winner.
## Flop into each other, run into each other, or lick the other one over and step aside. After a while the ring gets smaller.

const ID := "shove"
const AT := Vector2(114.0, 66.0)
const WIDE := 4.8
const WINS := 3
const BEADS := 48
const NAMES := ["BLUE", "ORANGE"]
const TINTS: Array[Color] = [Color(0.45, 0.76, 1.0), Color(1.0, 0.68, 0.26)]
const PLAIN := Color(1.0, 0.95, 0.84)
const OUTSIDE := 6.4			# metres from the middle to the boards
enum { IDLE, READY, FIGHT, PAUSE }
var main: Main
var state := IDLE
var score: Array[int] = [0, 0]
var r := WIDE
var clock := 0.0
var middle := Vector3.ZERO
var _sign: Label3D
var _boards: Array[MeshInstance3D] = []
var _beads := MultiMesh.new()
var _waited := 0.0
var _went := true			# both have to leave before it starts again
var _tick := 0


func setup(m: Main) -> void:
	main = m; middle = m._on_ground(AT.x, AT.y)
	var s := SphereMesh.new(); s.radius = 0.13; s.height = 0.26; s.radial_segments = 16; s.rings = 8; var k := StandardMaterial3D.new(); k.vertex_color_use_as_albedo = true; k.roughness = 0.35; k.clearcoat_enabled = true; k.clearcoat = 0.4; s.material = k
	_beads.transform_format = MultiMesh.TRANSFORM_3D; _beads.use_colors = true; _beads.mesh = s; _beads.instance_count = BEADS; for i in BEADS: _beads.set_instance_color(i, Color(0.72, 0.05, 0.04) if i % 2 == 0 else Color(0.92, 0.92, 0.90))
	var g := MultiMeshInstance3D.new(); g.multimesh = _beads; g.visibility_range_end = 120.0; g.custom_aabb = AABB(middle - Vector3(6, 1, 6), Vector3(12, 3, 12)); add_child(g); _lay()
	# Two boards outside the ring, one behind each of them, so that both can read the score past the other one.
	for side: float in [-1.0, 1.0]: _boards.append(Signs.on_posts(self, "shove", m._on_ground(AT.x + side * OUTSIDE, AT.y), -side * PI * 0.5, 1.25, 0.5))
	_sign = Label3D.new(); _sign.set_meta("for", "prompt"); var f := FontVariation.new(); f.base_font = load("res://assets/ui/fredoka.woff2"); f.variation_opentype = { GameUI._tag("wght"): 700 }; _sign.font = f; _sign.font_size = 88; _sign.outline_size = 26; _sign.pixel_size = 0.006; _sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; _sign.outline_modulate = Color(0.05, 0.08, 0.15); _sign.position = middle + Vector3.UP * 3.0; _sign.visibility_range_end = 17.0; _sign.visibility_range_end_margin = 2.0; _sign.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF; add_child(_sign); _idle()


func _lay() -> void: for i in BEADS: var a := TAU * i / BEADS; var p := AT + Vector2(cos(a), sin(a)) * r; _beads.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, main.world.terrain.height_at(p.x, p.y) + 0.09, p.y)))
## What is called out in the middle, for a moment: the count, and who has won.
func _say(t: String) -> void: _sign.text = t; _sign.font_size = 96 if t.length() > 6 else 150
func _write(row: Array) -> void: for b in _boards: Signs.say(b, [row])
func _idle() -> void: _say(""); _write([["Stand in the ring, both of you." if main.duo.on() else "It takes two. Press 2.", PLAIN]])
func _off(h: Human) -> float: return Vector2(h.global_position.x, h.global_position.z).distance_to(AT)
func _in(h: Human) -> bool: return h.state == Human.WALK and _off(h) < WIDE - 0.25 and absf(h.global_position.y - middle.y) < 1.2


func _physics_process(dt: float) -> void:
	clock += dt; _tick += 1
	if not main.duo.on():
		if state != IDLE or _tick % 60 == 0: stop()
		return
	var both: Array[Human] = [main.human, main.duo.guest]
	match state:
		IDLE:
			if _tick % 60 == 0 and clock > 5.0: _idle()
			if not _in(both[0]) or not _in(both[1]): _went = true; _waited = 0.0
			elif _went: _waited += dt; if _waited > 0.7: score = [0, 0]; _ready_(both)
		READY:
			for h in both: h.asleep = true
			var n := 3 - int(clock / 0.75)
			if n > 0: _say(str(n))
			else: state = FIGHT; clock = 0.0; _say("SHOVE!"); for h in both: h.asleep = false
		FIGHT:
			if clock > 1.2 and clock - dt <= 1.2: _tell()
			if clock > 20.0 and _tick % 6 == 0: r = maxf(WIDE - (clock - 20.0) * 0.12, 1.3); _lay()
			for i in 2:
				var d := _off(both[i]); if d > 24.0: stop(); return
				if (d > r + 0.12 and both[i].is_on_floor()) or d > r + 1.5: _point(1 - i, both); return
		PAUSE:
			if clock > 2.2:
				if maxi(score[0], score[1]) >= WINS: _won(0 if score[0] > score[1] else 1, both)
				else: _ready_(both)


func _tell() -> void: _say(""); _write([["BLUE", TINTS[0]], [str(score[0]), PLAIN], [":", PLAIN, 0.3], [str(score[1]), PLAIN, 0.3], ["ORANGE", TINTS[1]]])


## Both to their places, face to face.
func _ready_(both: Array[Human]) -> void:
	state = READY; clock = 0.0; r = WIDE; _lay()
	for i in 2: var side := -1.0 if i == 0 else 1.0; var p := AT + Vector2(1.6 * side, 0); both[i].put(Vector3(p.x, main.world.terrain.height_at(p.x, p.y) + 0.05, p.y), -side * PI / 2.0)


func _point(who: int, both: Array[Human]) -> void:
	state = PAUSE; clock = 0.0; score[who] += 1; _tell(); Fx.confetti(main.world, both[who].global_position + Vector3.UP * 1.8); Bus.toast.emit("A point for the %s one." % String(NAMES[who]).to_lower(), "")


## The wreath goes to whoever won last, off the other one's head if need be.
func _won(who: int, both: Array[Human]) -> void:
	state = IDLE; clock = 0.0; _went = false; _waited = 0.0; _say("%s WINS!" % NAMES[who]); _write([["%s WINS!" % NAMES[who], TINTS[who]]]); var first: bool = not Save.state.missions.get(ID, {}).get("done", false); Save.state.missions[ID] = { "done": true, "count": WINS, "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID)
	if both[1 - who].outfit().hat == "hat_laurel": Save.wear("hat", "", 1 - who)
	for i in 3: Fx.confetti(main.world, both[who].global_position + Vector3(0.6 * (i - 1), 2.0, 0.0))
	main.give("hat_laurel", both[who]); if first: Bus.toast.emit(Data.missions[ID].done, "mission"); if main.house: main.house.deliver(ID)


func stop() -> void:
	if state == READY: for h in Human.all: h.asleep = false
	if state != IDLE: r = WIDE; _lay()
	state = IDLE; clock = 0.0; _waited = 0.0; _went = true; score = [0, 0]; _idle()
