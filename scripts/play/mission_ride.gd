class_name MissionRide extends Node3D
## Four Legs: ride one of everything on the farm that can be ridden.
signal finished(id: String)
const ID := "four_legs"
const FARM := ["cow", "pig", "sheep", "donkey"]
var done := false


func setup() -> void: done = Save.state.missions.get(ID, {}).get("done", false); Bus.animal_ridden.connect(_on)


func _on(_kind: String, b: Beast) -> void:
	if b.title != "": Bus.toast.emit("This is %s.  %s" % [b.title, b.k.ride.get("about", "")], "")
	if done or not FARM.has(b.kind): return
	var n: int = FARM.filter(func(q: String) -> bool: return Save.state.ridden.has(q)).size(); var all: int = Data.missions[ID].count; if n == 1: Bus.toast.emit(Data.missions[ID].name, "mission")
	Save.state.missions[ID] = { "done": n >= all, "count": mini(n, all), "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID);
	if n >= all: done = true; finished.emit(ID)
