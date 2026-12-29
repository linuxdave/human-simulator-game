class_name UnQueue extends Node3D
## A queue. It is not known what for, but it is a good one, and it moves: whoever stands at its end comes to its front, and gets something for it.

const FRONT := Vector2(34.0, 72.0)
const ALONG := Vector2(-0.93, 0.37)			# from the front to the end
const STEP := 2.6
# mesh, how large, which face, how large, where on it, how high it stands
const SET := [["clock", 1.25, "mask_a", 0.25, Vector3(0, 2.08, 0.27)], ["suitcase", 2.5, "mask_b", 0.38, Vector3(0, 0.80, 0.24)], ["vase", 3.8, "mask_a", 0.38, Vector3(0, 0.95, 0.46)], ["oil_lamp", 2.35, "mask_b", 0.25, Vector3(0, 0.50, 0.25)], ["television", 2.8, "mask_a", 0.40, Vector3(-0.16, 0.76, 0.38)]]
var life: UnLife
var ones: Array[Node3D] = []
var faces: Array[UnFace] = []
var _place := {}			# player -> which place they have, counted from the front; 5 is the end
var _wait := {}
var _hop := 0.0
var _t := 0.0


func setup(l: UnLife) -> void:
	life = l; name = "Queue"
	for i in SET.size():
		var q: Array = SET[i]; var n := Node3D.new(); n.name = String(UnStory.QUEUE[i][0]).replace("The ", ""); add_child(n); ones.append(n); var at := spot(i); n.position = at; n.rotation.y = _way() if i > 0 else _way() + PI
		var g := UnKit.scan(q[0], Vector3.ZERO, q[1], 0.0, { "bright": 0.20 } if q[0] in ["suitcase", "clock"] else {}); n.add_child(g); var f := UnFace.make(q[2], q[3], [Color(1, 0.96, 0.9), Color(0.92, 0.86, 0.78), Color(0.95, 0.95, 1.0), Color(1.0, 0.9, 0.8), Color(0.86, 0.92, 0.95)][i]); f.position = q[4] - Vector3(0, 0, 0.62 * float(q[3])); f.lid = 0.45; n.add_child(f); faces.append(f)
		var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); var box := g.mesh.get_aabb(); s.size = box.size * float(q[1]) * 0.94; c.shape = s; c.position = (box.position + box.size * 0.5) * float(q[1]); b.add_child(c); b.set_meta("surface", "wood"); n.add_child(b)
	_ropes(); add_to_group("usable")
## Brass posts and a velvet rope, on both sides, so that nobody leaves it by mistake. The rope can be walked under by anybody who has given up hope.
func _ropes() -> void:
	var side := Vector2(-ALONG.y, ALONG.x)
	for s: float in [1.0, -1.0]:
		var last := Vector3.INF
		for i in 7:
			var p := FRONT + ALONG * (STEP * i - 1.3) + side * s * 1.75; var at := life.scenery.land.at(p.x, p.y); var post := UnKit.cast("stanchion", at, 1.0, { "tile": 0.5 }); post.rotation.y = _way() + PI * 0.5; add_child(post)
			var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var q := CylinderShape3D.new(); q.radius = 0.07; q.height = 1.1; c.shape = q; c.position.y = 0.55; b.add_child(c); post.add_child(b)
			if last != Vector3.INF: var d := at - last; var r := UnKit.cast("velvet", (at + last) * 0.5 + Vector3.UP * 0.945, 1.0, { "tile": 0.4 }); r.basis = Basis(d.normalized(), Vector3.UP, d.normalized().cross(Vector3.UP)).orthonormalized().scaled_local(Vector3(d.length() / 2.30, 1.0, 1.0)); add_child(r)
			last = at
	# at the front there is a board, so that nobody asks
	var front := FRONT - ALONG * 2.5; var on := life.scenery.land.at(front.x, front.y); var turn := atan2(ALONG.x, ALONG.y); var board := UnKit.cast("sign_early", on + Vector3(ALONG.x * 0.12, 2.15, ALONG.y * 0.12), 1.35, { "tile": 0.5 }); board.rotation = Vector3(0.04, turn, -0.035); add_child(board)
	for s: float in [1.0, -1.0]:
		var p := front + side * s * 0.80; var pole := UnKit.cast("timber", life.scenery.land.at(p.x, p.y, 1.28), 0.70, { "tile": 0.5 }); pole.basis = (Basis(Vector3.UP, turn) * Basis(Vector3.BACK, PI * 0.5 + 0.02 * s)).scaled(Vector3.ONE * 0.70); add_child(pole)
		var b := StaticBody3D.new(); b.collision_layer = 1; b.set_meta("surface", "wood"); var c := CollisionShape3D.new(); var q := CylinderShape3D.new(); q.radius = 0.08; q.height = 2.8; c.shape = q; b.add_child(c); b.position = pole.position; add_child(b)
func _way() -> float: return atan2(-ALONG.x, -ALONG.y)
func spot(i: float) -> Vector3: var p := FRONT + ALONG * STEP * i; return life.scenery.land.at(p.x, p.y)


func can_use(h: Human) -> bool: return h.state == Human.WALK and _near(h) >= 0
func use_text() -> String: return "Ask what this queue is for"
func use(h: Human) -> void: var i := _near(h); if i >= 0: faces[i].say(2.4); UnStory.voice(self, "queue", ones[i].global_position); UnStory.tell(h, UnStory.QUEUE[i][0], UnStory.QUEUE[i][1], 4.0)
func _near(h: Human) -> int:
	var best := -1; var far := 2.4; for i in ones.size(): var d := h.global_position.distance_to(ones[i].global_position); if d < far: far = d; best = i
	return best


## Whoever stands where the queue ends is in it. Every few seconds it is somebody's turn, and everybody moves up by one.
func _process(dt: float) -> void:
	_t += dt; _hop = maxf(_hop - dt * 1.6, 0.0)
	for i in ones.size(): var n := ones[i]; n.position = spot(i) + Vector3(0, 0.16 * absf(sin(clampf(_hop * 1.0, 0.0, 1.0) * PI)) * (1.0 if i > 0 else 0.0), 0); n.rotation.z = 0.05 * sin(_t * 0.8 + i * 1.3) + 0.10 * sin(_hop * PI * 2.0) * (1.0 if i > 0 else 0.0); var h := UnStory.nearest(n.global_position, 12.0); faces[i].gaze = h.mouth() if h else Vector3.INF
	if life.main == null: return
	for h: Human in life.main.world.unplace.players():
		var who := h.player; var at := h.global_position - UnLife.origin(self); var p: float = _place.get(who, 5.0); var here := spot(p); var good := Vector2(at.x - here.x, at.z - here.z).length() < 1.5
		if not good:
			_wait[who] = maxf(float(_wait.get(who, 0.0)) - dt * 0.5, 0.0); if float(_wait[who]) <= 0.0: _place.erase(who)
		else:
			_wait[who] = float(_wait.get(who, 0.0)) + dt; if float(_wait[who]) > 2.6: _wait[who] = 1.2; _moves(h, p)
## There is somebody in front of them, so nobody can walk forward: those in front go round the back instead, one place at a time, and the front comes closer.
func _moves(h: Human, p: float) -> void:
	_hop = 1.0; Sfx.play("un_chair_step", h.global_position, 0.0, 1.2); _place[h.player] = p; var n: int = int(h.get_meta("queued", 0)) + 1; h.set_meta("queued", n)
	if n < 5: UnStory.tell(h, "", ["You are queueing. You are quite good at it.", "The queue moves. Nobody saw it do it.", "Somebody behind you says: at last. There is nobody behind you.", "Nearly."][n - 1], 2.6); return
	h.set_meta("queued", 0); _wait[h.player] = 0.0; faces[0].say(2.0); Sfx.play("un_bell", ones[0].global_position, 0.0, 1.2)
	if UnStory.has(UnStory.DAYS, "queue"): UnStory.tell(h, "The Clock", "NEXT. Oh, it is you. You have had yours. Lovely queueing, though.", 5.0); return
	UnStory.tell(h, "The Clock", "NEXT! Here is your Tuesday. Please use it before Wednesday.", 5.5); UnDay.found("queue", h, h.global_position + Vector3.UP * 1.6)
