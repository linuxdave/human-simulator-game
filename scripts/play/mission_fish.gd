class_name MissionFish extends Node3D
## Fish Out of Water: five fish have come ashore for a look round, and somebody has to send them home.
signal finished(id: String)
const ID := "fish_home"
var world: World
var left: Array[Prop] = []
var total := 5
var home := 0
var started := false
var done := false
var time := 0.0


func setup(w: World, spots: Array) -> void:
	world = w; total = spots.size(); var m: Dictionary = Save.state.missions.get(ID, {}); done = m.get("done", false)
	if not done: lay_out(spots, clampi(int(m.get("count", 0)), 0, total - 1))


## Fish that went home on another day stay home.
func lay_out(spots: Array, already := 0) -> void:
	home = already; started = false; time = 0.0; for f in left: if is_instance_valid(f): f.queue_free()
	left.clear()
	for s: Dictionary in spots.slice(already):
		var x: float = s.at[0]; var z: float = s.at[1]; var f := world.loose("fish", x, z, randf() * TAU, 0.35); f.splash.connect(_home); left.append(f)


func _physics_process(dt: float) -> void:
	if started and not done: time += dt


func start() -> void:
	if started or done: return
	started = true; Bus.mission_changed.emit(ID); Bus.toast.emit(Data.missions[ID].name, "mission")


func _home(f: Prop) -> void:
	if done: return
	start(); home += 1; left.erase(f); Fx.splash(world, f.global_position); var t := f.create_tween(); t.tween_interval(1.6); t.tween_callback(f.queue_free)
	Save.state.missions[ID] = { "done": home >= total, "count": home, "best": time }; Save.touch(); Bus.mission_changed.emit(ID)
	if home >= total: done = true; finished.emit(ID)
	else: Bus.toast.emit(["One fish home.", "Two fish home. Red fish still sulking.", "Three. They are telling the others.", "Four. One to go."][clampi(home - 1, 0, 3)], "")


func nearest(p: Vector3) -> Prop:
	var best: Prop = null; for f in left: if is_instance_valid(f) and (best == null or f.global_position.distance_to(p) < best.global_position.distance_to(p)): best = f
	return best
