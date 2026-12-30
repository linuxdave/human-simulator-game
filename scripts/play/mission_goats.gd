class_name MissionGoats extends Node3D
## Goats at Large: three goats have let themselves out of the paddock, and somebody has to bring them back.
signal finished(id: String)
const ID := "goats_home"
var world: World
var human: Human
var goats: Array[Goat] = []
var strays: Array[Goat] = []
var pen: Dictionary
var started := false
var done := false
var home := 0
var time := 0.0
var _in := {}


func setup(w: World, h: Human) -> void:
	world = w; human = h; var data := Data.read("goats"); pen = data.pen; var s: Dictionary = Save.state.missions.get(ID, {}); done = s.get("done", false); var back: int = data.goats.size() if done else 0
	if OS.get_cmdline_user_args().has("--quiet"): return
	for d: Dictionary in data.goats:
		var stray: bool = d.get("stray", false) and back == 0; var at := pen_spot(goats.size()) if not stray else Vector3(d.at[0], 0, d.at[1]); at.y = w.terrain.height_at(at.x, at.z); if stray: at = _solid(at)
		var g := Goat.make(d, at, w, h); w.props.add_child(g); goats.append(g)
		if stray: strays.append(g)
		else: _keep(g)


func _solid(p: Vector3) -> Vector3: var r := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN, 1)); return r.position if not r.is_empty() else p
func pen_spot(i: int) -> Vector3: return Vector3(pen.at[0] + [-2.0, 1.0, -0.5, 2.4, 0.4][i % 5], 0, pen.at[1] + [0.5, -1.0, 2.0, -0.5, 1.2][i % 5])
func inside(p: Vector3) -> bool: return absf(p.x - pen.at[0]) < pen.size[0] * 0.5 - 0.1 and absf(p.z - pen.at[1]) < pen.size[1] * 0.5 - 0.1
func _keep(g: Goat) -> void: g.penned = true; g.middle_of_life = Vector3(pen.at[0], g.global_position.y if g.is_inside_tree() else g.position.y, pen.at[1]); g.roam = 2.6


func _physics_process(dt: float) -> void:
	if done or Engine.get_physics_frames() % 4: return
	dt *= 4.0
	if started: time += dt
	elif strays.any(func(g: Goat) -> bool: return g.state == Goat.HELD or g.state == Goat.FOLLOW or g.global_position.distance_to(human.global_position) < 4.0) and human.playing(): start()
	for g: Goat in strays.duplicate():
		_in[g] = _in.get(g, 0.0) + dt if inside(g.global_position) else 0.0
		if _in[g] > 0.4 and g.state != Goat.DOWN: _back(g)


func start() -> void:
	if started or done: return
	started = true; Bus.mission_changed.emit(ID); Bus.toast.emit(Data.missions[ID].name, "mission")


func _back(g: Goat) -> void:
	start(); strays.erase(g); home += 1; _keep(g); for h in Human.all: if h.tongue.body == g: h.tongue.let_go()
	g._go(Goat.PROUD, 1.6); g.say("Meh!"); Fx.hearts(world, g.global_position + Vector3.UP * 1.2); var total: int = Data.missions[ID].count; Save.state.missions[ID] = { "done": home >= total, "count": home, "best": time }; Save.touch(); Bus.mission_changed.emit(ID)
	if home >= total: done = true; finished.emit(ID)
	else: Bus.toast.emit("%s is home. %s" % [g.title, ["Two to go.", "One to go."][clampi(home - 1, 0, 1)]], "")
