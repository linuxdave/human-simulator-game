class_name MissionWash extends Node3D
## Elephant Wash: three elephants have been in the mud. There is no sponge. There is a tongue.
signal finished(id: String)
const ID := "elephant_wash"
var human: Human
var dirty: Array[Beast] = []
var done := false
var time := 0.0


func setup(j: Jungle) -> void:
	human = j.human; done = Save.state.missions.get(ID, {}).get("done", false); if not done: _muddy(j.beasts)
	Bus.beast_washed.connect(_on); Bus.beast_licked.connect(func(b: Beast) -> void: if dirty.has(b): start())


## Whoever has been washed before is still clean.
func _muddy(all: Array[Beast]) -> void: for b in all: if b.kind == "elephant" and not Save.state.washed.has(b.title): b.muddy(true); dirty.append(b)
func _process(dt: float) -> void: if not done and Save.state.missions.has(ID): time += dt


func start() -> void:
	if done or Save.state.missions.has(ID): return
	Save.state.missions[ID] = { "done": false, "count": 0, "best": 0.0 }; Bus.toast.emit(Data.missions[ID].name, "mission"); Bus.mission_changed.emit(ID)


func _on(b: Beast) -> void:
	if not dirty.has(b): return
	start(); dirty.erase(b); Save.state.washed.append(b.title); var clean: int = Save.state.washed.size(); var all: int = Data.missions[ID].count; Save.state.missions[ID] = { "done": clean >= all, "count": clean, "best": time }; Save.touch(); Bus.mission_changed.emit(ID)
	if clean >= all: done = true; finished.emit(ID)
	else: Bus.toast.emit("%s is grey again. %s" % [b.title, ["", "Two to go.", "One to go."][mini(clean, 2)]], "")
