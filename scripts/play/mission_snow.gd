class_name MissionSnow extends Node3D
## Somebody Cold: snow that is licked up becomes a ball, and three balls become somebody. Only where snow lies.

signal finished(id: String)
const ID := "somebody_cold"
const BASE := 0.33				# from this size on it can be the bottom of somebody
const MANY := 12
var main: Main
var world: World
var balls: Array[Snowball] = []
var built: Array[Snowman] = []
var done := false
var _said := {}


func setup(m: Main) -> void: main = m; world = m.world; Human.snow = self; done = Save.state.missions.get(ID, {}).get("done", false); Winter.now.changed.connect(_season); _season(Winter.now.on)


## Without snow there are no balls, and Melvin is somewhere cold.
func _season(on: bool) -> void:
	if not on: clear()
	var p: Pet = main.pets.get("snowman"); if p: p.visible = on; p.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED; if on and p.following: p._catch_up(main.human.global_position)


## A new ball where the tongue has touched the snow.
func scoop(at: Vector3, h: Human) -> Snowball:
	balls = balls.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not b.is_queued_for_deletion())
	if balls.size() >= MANY:
		var old := balls[0]
		for b in balls: if b.idle > old.idle: old = b
		old.splat(); balls.erase(old)
	var n := Snowball.make(at + Vector3.UP * Snowball.LEAST); n.by = h; add_child(n); n.touched.connect(_meet); balls.append(n); Save.state.stats["snowballs"] = int(Save.state.stats.get("snowballs", 0)) + 1
	Fx.dust(self, at, Color(0.93, 0.96, 1.0)); if not _said.has("roll") and not done and int(Save.state.stats.snowballs) >= 3: _said["roll"] = true; Bus.toast.emit("Do not throw this one. Roll it, and it grows.", "")
	return n


func _physics_process(_dt: float) -> void:
	if Engine.get_physics_frames() % 20 != 0 or not Winter.now.on: return
	for b in balls:
		if not is_instance_valid(b) or b.is_queued_for_deletion(): continue
		if b.r >= BASE and not _said.has("base") and not done: _said["base"] = true; _count(1); Bus.toast.emit("That is a good bottom. Now a smaller one: roll it against this one.", "")
		for m in built: if is_instance_valid(m) and m.sizes.size() < 3 and b.global_position.distance_to(m.global_position + Vector3.UP * m.sizes[0]) < m.sizes[0] + b.r + 0.14 and m.takes(b): m.put(b); break
		if b.r < Snowball.THROWN and b.idle > 40.0: b.splat()


## Two balls that touch: the smaller one goes on top, if the other is big enough to be stood on.
func _meet(a: Snowball, b: Snowball) -> void:
	if not is_instance_valid(a) or not is_instance_valid(b) or a.is_queued_for_deletion() or b.is_queued_for_deletion(): return
	var big := a if a.r >= b.r else b; var small := b if big == a else a
	if big.r < BASE or small.r > big.r * 0.94 or small.r < 0.16 or small.flying >= 0.0: return
	for h: Human in Human.all: if h.tongue.body == big: return
	_stack.call_deferred(big, small)


func _stack(big: Snowball, small: Snowball) -> void:
	if not is_instance_valid(big) or not is_instance_valid(small) or big.is_queued_for_deletion() or small.is_queued_for_deletion(): return
	for h: Human in Human.all: if h.tongue.body == small: h.tongue.let_go()
	var m := Snowman.start(big); add_child(m); built.append(m); m.grown.connect(_grown); m.put(small); if built.size() > 6: var o := built.pop_front() as Snowman; if is_instance_valid(o): o.queue_free()


func _grown(m: Snowman) -> void:
	for h: Human in Human.all: if h.tongue.body is Snowball and h.tongue.body.is_queued_for_deletion(): h.tongue.let_go()
	Fx.dust(self, m.global_position + Vector3.UP * m.top() * 0.8, Color(0.93, 0.96, 1.0)); if not done: _count(m.sizes.size())
	if m.sizes.size() == 2 and not done and not _said.has("head"): _said["head"] = true; Bus.toast.emit("He has no head yet. He is taking it well.", "")
	if m.sizes.size() == 3: _alive(m)


func _count(n: int) -> void:
	var was := int(Save.state.missions.get(ID, {}).get("count", 0)); if n <= was: return
	if was == 0: Bus.toast.emit(Data.missions[ID].name, "mission")
	Save.state.missions[ID] = { "done": n >= 3, "count": mini(n, 3), "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID)


## A face, two arms and a carrot. The first one comes along; the others stand about and look pleased.
func _alive(m: Snowman) -> void:
	await get_tree().create_timer(0.6).timeout; if not is_instance_valid(m): return
	var near := Human.near(m.global_position); var d := near.global_position - m.global_position; var yaw := atan2(d.x, d.z); var at := m.global_position; var three := m.sizes.duplicate(); Fx.confetti(world, at + Vector3.UP * m.top())
	if not Save.state.pets.has("snowman"): built.erase(m); m.queue_free(); main.join_snowman(at, yaw, three)
	else:
		for q in m._parts: q.visible = false
		var f := Snowman.figure(three); m.add_child(f); f.rotation.y = yaw; var l := Beast.label(); m.add_child(l); l.position.y = m.top() + 0.35; l.text = ["Is Melvin about? He owes me a carrot.", "I can see the sea from here. I had better not.", "Lovely weather. Do not tell me about tomorrow."][randi() % 3]; l.modulate.a = 1.0; var t := l.create_tween(); t.tween_interval(6.0); t.tween_property(l, "modulate:a", 0.0, 1.0)
	if not done: done = true; await get_tree().create_timer(1.2).timeout; finished.emit(ID)


func clear() -> void:
	for b in balls: if is_instance_valid(b): b.queue_free()
	for m in built: if is_instance_valid(m): m.queue_free()
	balls.clear(); built.clear()
