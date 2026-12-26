class_name MissionNotes extends Node3D
## Field Notes: the Professor has been here since 1987 and still does not know what anything tastes like.
signal finished(id: String)
const ID := "field_notes"
var human: Human
var done := false
var time := 0.0


func setup(j: Jungle) -> void: human = j.human; done = Save.state.missions.get(ID, {}).get("done", false); Bus.beast_licked.connect(_on)
func _process(dt: float) -> void: if not done and Save.state.tasted.size(): time += dt


func start() -> void:
	if done or Save.state.missions.has(ID): return
	Save.state.missions[ID] = { "done": false, "count": 0, "best": 0.0 }; Bus.toast.emit(Data.missions[ID].name, "mission"); Bus.mission_changed.emit(ID)


func _on(b: Beast) -> void:
	var met: Array = Save.state.tasted; if not b.k.has("note") or met.has(b.kind): return
	met.append(b.kind); Bus.toast.emit("%s.  %s" % [b.kind.capitalize(), b.k.note], ""); Save.touch()
	if done: return
	start(); var all: int = Data.missions[ID].count; Save.state.missions[ID] = { "done": met.size() >= all, "count": mini(met.size(), all), "best": time }; Bus.mission_changed.emit(ID)
	if met.size() >= all: done = true; finished.emit(ID)
