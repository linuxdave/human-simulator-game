class_name MissionLost extends Node3D
## Lost and Found: somebody flushed, and six things floated off the shelves. They belong on the counter.
signal finished(id: String)
const ID := "lost_and_found"
const REACH := 1.9
var drains: Drains
var human: Human
var done := false
var time := 0.0
var things: Array[Prop] = []
var clerk: Turtle
var _ring: MeshInstance3D
var _t := 0.0


func setup(d: Drains) -> void:
	drains = d; human = d.human; done = Save.state.missions.get(ID, {}).get("done", false); var n := 0; var at := Vector3(d.plan.counter[0], d.plan.counter[1], d.plan.counter[2])
	for q: Dictionary in Data.read("turtles").lost:
		if done or Save.state.found.has(q.kind): _shelve(q.kind, n)
		else: var p := Prop.make(q.kind, Transform3D(Basis(Vector3.UP, n * 1.3), Vector3(q.at[0], q.at[1], q.at[2]))); p.set_meta("lost", q); d.world.props.add_child(p); things.append(p)
		n += 1
	var m := TorusMesh.new(); m.inner_radius = 0.86; m.outer_radius = 0.94; m.rings = 48; m.ring_segments = 6; var g := StandardMaterial3D.new(); g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; g.albedo_color = Color(1.0, 0.80, 0.35); m.material = g; _ring = MeshInstance3D.new(); _ring.mesh = m; _ring.scale = Vector3(1, 0.25, 1); _ring.position = at + Vector3.UP * 0.03; _ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_ring); _ring.visible = false


func start() -> void:
	if done or Save.state.missions.has(ID): return
	Save.state.missions[ID] = { "done": false, "count": Save.state.found.size(), "best": 0.0 }; Bus.toast.emit(Data.missions[ID].name, "mission"); Bus.mission_changed.emit(ID); _ring.visible = true


func _process(dt: float) -> void: _t += dt; if _ring.visible: _ring.scale = Vector3(1.0 + 0.05 * sin(_t * 3.0), 0.25, 1.0 + 0.05 * sin(_t * 3.0))


func _physics_process(dt: float) -> void:
	if done or not drains.inside: return
	time += dt; _ring.visible = Save.state.missions.has(ID); if Engine.get_physics_frames() % 10 != 0: return
	for p: Node in drains.world.props.get_children():
		if not p is Prop or p.is_queued_for_deletion() or not drains.holds(p.global_position): continue
		var d: Vector3 = p.global_position - _ring.position; if Vector2(d.x, d.z).length() > REACH or d.y < -0.35 or d.y > 1.7: continue
		if p.has_meta("lost"): _take(p)
		elif not p.has_meta("seen"): p.set_meta("seen", true); if clerk: clerk.say(["Not ours. But thank you.", "Somebody will miss that.", "We have a lot of those already.", "I shall write it down."][randi() % 4], 3.5)


func _take(p: Prop) -> void:
	var q: Dictionary = p.get_meta("lost"); start(); for h in Human.all: if h.tongue.body == p: h.tongue.let_go()
	things.erase(p); Save.state.found.append(q.kind); Fx.confetti(drains, p.global_position + Vector3.UP * 0.5); var n: int = Save.state.found.size(); _shelve(q.kind, n - 1); p.queue_free(); if clerk: clerk.say(q.say, 5.0); clerk.body.wave = 1.2
	var all: int = Data.missions[ID].count; Save.state.missions[ID] = { "done": n >= all, "count": n, "best": time }; Save.touch(); Bus.mission_changed.emit(ID); if n >= all: done = true; _ring.visible = false; finished.emit(ID)


## What has been handed in stands in a row behind the counter, with a label.
func _shelve(kind: String, n: int) -> void:
	var k: Dictionary = Prop.kinds.get(kind, {}); if k.is_empty(): Prop.kinds = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json")).kinds; k = Prop.kinds[kind]
	var g := MeshInstance3D.new(); g.mesh = Packs.mesh(k.pack, k.mesh); var size := g.mesh.get_aabb().get_longest_axis_size(); g.scale = Vector3.ONE * minf(0.62 / size, 1.0) * float(k.get("k", 1.0)); g.position = Vector3(drains.plan.office[0], float(drains.plan.office[1]) + 1.12, float(drains.plan.office[2])) + Vector3(0.0, 0, -0.95 + 0.62 * n if n < 3 else 0.35 + 0.62 * (n - 2) - 0.2); add_child(g)
