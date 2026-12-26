class_name MissionAnimals extends Node3D
## Town Full of Animals: whoever you lick believes, for a while, that they are an animal. There are sixteen kinds; ten will do.
signal finished(id: String)
const ID := "animals"
var world: World
var human: Human
var done := false
var time := 0.0


func setup(w: World, h: Human) -> void: world = w; human = h; done = Save.state.missions.get(ID, {}).get("done", false); Bus.animal.connect(_met)
func _process(dt: float) -> void: if not done and Save.state.missions.has(ID): time += dt


func _met(_clip: String, n: String, p: Person, fresh: bool) -> void:
	if not fresh: return
	var met: int = Save.state.animals.size(); var total: int = Data.missions[ID].count; Fx.confetti(world, p.global_position + Vector3.UP * p.tall)
	if done: Bus.toast.emit("%s thinks they are a %s.  %d of %d animals" % [p.title, n.to_lower(), met, p.crowd.animals.size()], "mission"); return
	if met == 1: Bus.toast.emit(Data.missions[ID].name, "mission")
	Save.state.missions[ID] = { "done": met >= total, "count": mini(met, total), "best": time }; Save.touch(); Bus.mission_changed.emit(ID); Bus.toast.emit("%s:  %s" % [p.title, n], "")
	if met >= total: done = true; finished.emit(ID)
