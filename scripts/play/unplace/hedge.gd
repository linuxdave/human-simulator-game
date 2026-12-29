class_name UnHedge extends Node3D
## A ring of hedges, clipped into ears. They have been listening since before anybody said anything. Whatever is whispered into one of them comes out of another, only later, and better.

const HOME := Vector2(-66.0, 84.0)
const ROUND := 7
const SAID := ["You whisper hello. The hedge is moved.", "You whisper a secret. Four ears down, somebody giggles.", "You whisper: I am a bus. The hedge writes it down.", "You whisper nothing at all. That one goes round twice.", "You whisper your name. It comes back with a hat on."]
const BACK := ["...hello, says the hedge. Hello, hello, and a small one for later.", "...the secret has reached the end. It is bigger now.", "...a bus! says the hedge. We KNEW it.", "...", "...that is a good name, says the hedge. It fits all the way round."]
var life: UnLife
var ears: Array[Node3D] = []
var _t := 0.0
var _said := 0
var _tell := -1.0
var _whom: Human
var _pricked: Array[float] = []


func setup(l: UnLife) -> void:
	life = l; name = "Hedge"; var land := l.scenery.land; var dark := { "tile": 0.10, "deep": 1.3 }
	for i in ROUND:
		var a := TAU * (i + 0.5) / ROUND + 0.30; var at := HOME + Vector2(sin(a), cos(a)) * 11.5; if at.distance_to(Vector2(-55.3, 87.0)) < 4.5: a += 0.30; at = HOME + Vector2(sin(a), cos(a)) * 11.8
		var n := Node3D.new(); n.position = land.at(at.x, at.y, -0.35); n.rotation.y = a + PI; add_child(n); var k := 5.2 + 1.5 * fmod(i * 0.62, 1.0); var g := UnKit.cast("hedge_ear_a" if i % 2 == 0 else "hedge_ear_b", Vector3.ZERO, k, dark); g.scale.x = k * (1.0 if i % 3 else -1.0); g.add_child(UnKit.leafy("hedge_ear_a" if i % 2 == 0 else "hedge_ear_b", 8200, 0.025)); n.add_child(g); ears.append(n); _pricked.append(0.0)
		var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(0.50 * k, 1.0 * k, 0.26 * k); c.shape = s; c.position.y = 0.5 * k; b.add_child(c); b.set_meta("surface", "ground"); n.add_child(b)
		var e := HOME + Vector2(sin(a + PI / ROUND), cos(a + PI / ROUND)) * 13.2; if e.distance_to(Vector2(-54.0, 87.0)) > 4.0: var ball := l.scenery.put(UnKit.cast("hedge_ball", land.at(e.x, e.y, -0.15), 1.9 + 0.5 * fmod(i * 0.37, 1.0), { "tile": 0.24, "deep": 1.3 }), "ground", true); ball.add_child(UnKit.leafy("hedge_ball", 4200, 0.050))
	position = Vector3.ZERO; add_to_group("usable")


func middle() -> Vector3: return UnLife.origin(self) + life.scenery.land.at(HOME.x, HOME.y)
func can_use(h: Human) -> bool: return h.state == Human.WALK and h.global_position.distance_to(middle()) < 11.0 and _tell < 0.0
func use_text() -> String: return "Whisper something"
func use(h: Human) -> void: _whom = h; _tell = 0.0; Sfx.play("un_hush", h.global_position, 4.0); UnStory.tell(h, "", SAID[_said % SAID.size()], 3.4)


func _process(dt: float) -> void:
	_t += dt; var h := UnStory.nearest(middle(), 26.0) if life.main else null
	if _tell >= 0.0:
		var was := _tell; _tell += dt; for i in ears.size(): var at := 0.6 + i * 0.42; if was < at and _tell >= at: _pricked[i] = 1.0; Sfx.play("un_hedge", ears[i].global_position, -2.0, 0.9 + 0.05 * i)
		if was < 4.2 and _tell >= 4.2: UnStory.tell(_whom, "", BACK[_said % BACK.size()], 4.0); _said += 1
		if _tell > 5.2: _tell = -1.0
	for i in ears.size():
		_pricked[i] = maxf(_pricked[i] - dt * 0.8, 0.0); var n := ears[i]; var home := atan2(HOME.x - n.position.x, HOME.y - n.position.z); var want := home; if h: var d := h.global_position - n.global_position; want = home + clampf(wrapf(atan2(d.x, d.z) - home, -PI, PI), -0.55, 0.55)
		n.rotation.y = lerp_angle(n.rotation.y, want, 1.0 - exp(-dt * 1.2)); var w := sin(_pricked[i] * PI); n.rotation.z = 0.02 * sin(_t * 0.6 + i) + 0.10 * w * sin(_t * 14.0); n.scale = Vector3.ONE * (1.0 + 0.06 * w)
