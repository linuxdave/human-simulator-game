class_name FriendVisitors extends Node3D
## The Neighborhood Hello quest. Uses existing data and mission UI; only a shared picnic prop for the home,
## never inventory rewards,
## player character unlocks, pets, physics bodies, or modifications to wardrobe.
const ID := "neighborhood_hello"
const PREFIX := "friend_hello:"
const PROFILES := [
	{"id":"kieran","name":"Kieran","district":"seafront","x":39.8,"z":14.4,"yaw":18.0,"color":"#317bd8","trim":"#ffce49","cap":true,"hello":"Hey! Let’s explore the town. See if Dax is near the farm path!","again":"Hi again! Have you found the farm island yet?"},
	{"id":"dax","name":"Dax","district":"mooring","x":559.0,"z":18.0,"yaw":-50.0,"color":"#d85b54","trim":"#3dceb2","cap":false,"hello":"You found me! Great to see you. The cows are so silly!","again":"Hello again! I’ll be right here when you come back."}
]
var main: Main
var visitors: Array[FriendVisit] = []

func setup(m: Main) -> void:
	main = m
	Data.missions[ID] = {"id":ID,"name":"Neighborhood Hello","kind":"collect","place":"bay","count":PROFILES.size(),"ask":"Say hello to your friends","where":"Look along the seafront and near the farm path.","reward":"","after":"You said hello to everyone! Come back anytime.","done":"Everyone says hello!"}
	for p: Dictionary in PROFILES:
		if not main.world.districts.has(p.district): continue
		var f := FriendVisit.new()
		# Position above the actual pavement, rather than a guessed terrain height.
		add_child(f)
		f.global_position = main._floor(float(p.x),float(p.z)) + Vector3.UP*0.02
		f.setup(p)
		f.visited = Save.state.areas.has(PREFIX + String(p.id))
		f.greeted.connect(_on_greeted)
		visitors.append(f)

func _count() -> int:
	var n := 0
	for p in PROFILES:
		if Save.state.areas.has(PREFIX + String(p.id)): n += 1
	return n

func _on_greeted(id: String, who: Human) -> void:
	if not PROFILES.any(func(p: Dictionary) -> bool: return p.id == id) or not is_instance_valid(who): return
	var key := PREFIX + id
	if Save.state.areas.has(key): return
	Save.state.areas.append(key)
	var n := _count()
	Save.state.missions[ID] = {"done":n == PROFILES.size(),"count":n,"best":0.0}
	Save.touch()
	Bus.mission_changed.emit(ID)
	if n == PROFILES.size():
		if main.house: main.house.deliver(ID)
		Bus.toast.emit("You said hello to all your friends!", "mission")
		Fx.confetti(self, who.global_position + Vector3.UP * 1.4)
	else:
		Bus.toast.emit("Neighborhood Hello  %d of %d" % [n, PROFILES.size()], "mission")
