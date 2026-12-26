class_name MissionGlow extends Node3D
## Fireflies, after dark. Swallowed ones go on shining, and ten of them do not stay down.

signal finished(id: String)
const ID := "night_light"
var world: World
var flies: Array[Glowfly] = []
var done := false
var count := 0
var _said := {}


func setup(w: World, floor_: Callable) -> void:
	world = w; var s: Dictionary = Save.state.missions.get(ID, {}); done = s.get("done", false); count = 0 if done else int(s.get("count", 0)); var n := 0
	for q: Array in Data.read("glow").spots: var at: Vector3 = floor_.call(q[0], q[1]); var f := Glowfly.make(at + Vector3.UP * (1.45 + 0.35 * (n % 3)), n); f.gulped.connect(_gulp); add_child(f); flies.append(f); n += 1
	_dark()


func _dark() -> void: for f in flies: f.wake(world.mood.night and f.back_in <= 0.0)
func _physics_process(dt: float) -> void:
	for f in flies: f.back_in = maxf(f.back_in - dt, 0.0)
	if Engine.get_physics_frames() % 40 == 0: _dark()


func _gulp(_f: Glowfly, h: Human) -> void:
	h.rig.tummy += 1.0; Bus.swallowed.emit(h); var all: int = Data.missions[ID].count; count += 1
	if not done: if not Save.state.missions.has(ID): Bus.toast.emit(Data.missions[ID].name, "mission")
	var words := { 1: "Gulp. That one was still on.", 4: "You are beginning to glow.", 7: "People could read by you." }; if words.has(count) and not _said.has(count): _said[count] = true; Bus.toast.emit(words[count], "")
	if not done: Save.state.missions[ID] = { "done": count >= all, "count": mini(count, all), "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID)
	if count >= all: count = 0; _burp(h)


## They all come out again at once.
func _burp(h: Human) -> void:
	var first := not done; done = true; await get_tree().create_timer(1.1).timeout
	if not is_instance_valid(h): return
	h.rig.gape = 1.2; h.camera.shake(0.45); Bus.toast.emit("Burp.", ""); Fx.sparks(world, h.mouth() + h.facing() * 0.1, 70, 5.0, 3.6, 55.0, [Color(0.70, 1.0, 0.24), Color(1.0, 0.88, 0.32), Color(0.5, 1.0, 0.45)])
	for o in Human.all: o.rig.tummy = 0.0
	if first: await get_tree().create_timer(1.3).timeout; finished.emit(ID)
