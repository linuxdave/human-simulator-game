class_name MissionSheep extends Node3D
## Counting Sheep: Colin cannot sleep, because he loses count. Bounce on each of the eight sheep once, and he counts along.
signal finished(id: String)
const ID := "counting_sheep"
const COUNT := ["One!", "Two.", "Three. This is where I usually go wrong.", "Four...", "Fiiive...", "Ssssix...", "Sev... en...", "Zzzzzz."]
var farm: Farm
var human: Human
var colin: Person
var met: Array[Beast] = []
var done := false
var time := 0.0


func setup(f: Farm, crowd: Crowd) -> void:
	farm = f; human = f.human; done = Save.state.missions.get(ID, {}).get("done", false); if not done: Save.state.missions.erase(ID)
	for p in crowd.people: if p.title == "Colin": colin = p
	if done and colin: colin.nod_off(true)
	Bus.bounced_on.connect(_on)


func _process(dt: float) -> void: if not done and met.size(): time += dt


func start() -> void:
	if done or Save.state.missions.has(ID): return
	Save.state.missions[ID] = { "done": false, "count": 0, "best": 0.0 }; Bus.toast.emit(Data.missions[ID].name, "mission"); Bus.mission_changed.emit(ID)


func _on(b: Beast) -> void:
	if done or b.kind != "sheep": return
	if met.has(b): if colin: colin.say(["You had that one already.", "That is %s again." % b.title, "No, no. A new one."][randi() % 3], 2.6); return
	start(); met.append(b); var n := met.size(); b.say(str(n), 2.6); if colin: colin.say(COUNT[n - 1], 3.2)
	Fx.burst(farm.world, b.global_position + Vector3.UP, 18, 1.2, Vector2(0.08, 0.08), 2.6, 60.0, [Color(1, 1, 0.97), Color(0.93, 0.90, 0.84)], -1.2); Save.state.missions[ID] = { "done": n >= 8, "count": n, "best": time }; Save.touch(); Bus.mission_changed.emit(ID)
	if n >= 8: done = true; if colin: colin.nod_off()
	if n >= 8: finished.emit(ID)
