class_name MissionFlush extends Node3D
## The Big Flush: down the long pipe and out to sea, with as many gold rings as one can carry on the way.
signal finished(id: String)
const ID := "big_flush"
var slide: Slide
var done := false


func setup(d: Drains) -> void:
	slide = d.slide; done = Save.state.missions.get(ID, {}).get("done", false); for s: Slide in [d.slide, d.slide2]: s.took.connect(_on); s.out.connect(_out)
	if not done: for i: String in Save.state.rings: if int(i) < slide.bits.size(): slide.bits[int(i)].got = true


func start() -> void:
	if done or Save.state.missions.has(ID): return
	Save.state.missions[ID] = { "done": false, "count": Save.state.rings.size(), "best": 0.0 }; Bus.toast.emit(Data.missions[ID].name, "mission"); Bus.mission_changed.emit(ID)


func _on(_n: int) -> void:
	if done: return
	start(); for i in slide.bits.size(): if slide.bits[i].got and not Save.state.rings.has(str(i)): Save.state.rings.append(str(i))
	var n: int = Save.state.rings.size(); var all: int = Data.missions[ID].count; Save.state.missions[ID] = { "done": n >= all, "count": mini(n, all), "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID); if n >= all: done = true


## The prize comes when there is a hand free to hold it.
func _out(_v: Vector3) -> void:
	if done:
		for b in slide.bits: b.got = false
		if not Save.has(Data.missions[ID].reward): await get_tree().create_timer(2.2).timeout; finished.emit(ID)
