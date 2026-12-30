class_name FriendVisitors extends Node3D
## Two of Otto's friends are on a visit in the old town: one on the promenade, one beside the path on the farm island. Saying hello to both is a job; it brings a picnic to the lawn at home, and nothing else.
## They are the same who keep shops in New Nibbling (FriendShops), at the same time, and they know it. What they say and where they stand: "visit" in data/friends/shops.json.
const ID := "neighborhood_hello"
const PREFIX := "friend_hello:"			# in Save.state.areas, with the "save" of whoever it is: V25 called one of them something else, and what was done then stays done
const REACH := 2.35
const AGAIN := 2.0						# seconds until one can say hello again
const FAR := 165.0						# metres: beyond that they sleep
var main: Main
var visitors: Array[FriendKeeper] = []
var profiles := {}						# id -> where they stand and what they say
var _quiet := {}						# id + player -> when they were last spoken to
var _t := 0.0


func setup(m: Main) -> void:
	main = m; profiles = Data.read("friends/shops").visit
	Data.missions[ID] = { "id": ID, "name": "Neighborhood Hello", "kind": "collect", "place": "bay", "count": profiles.size(), "ask": "Say hello to your friends", "where": "Look along the seafront and near the farm path.", "reward": "", "after": "You said hello to everyone! Come back anytime.", "done": "Everyone says hello!" }
	for id: String in profiles:
		var p: Dictionary = profiles[id]; if not main.world.districts.has(p.district): continue
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(float(p.yaw))), main._floor(float(p.x), float(p.z)) + Vector3.UP * 0.012); var high := float(Data.read("friends/shops").friends[id].stand[3]); var box := FriendShops.stand_of(id, high); box.transform = at; add_child(box); box.add_child(FriendFronts._shown(NibbleFun.mesh("fr_box_" + id), 140.0))		# what they stand on in their shop; nobody is hidden behind whoever talks to them
		var k := FriendKeeper.new(); add_child(k); k.stand(main.crowd, id, at.translated_local(Vector3.UP * high), p); k.offers = _offer.bind(id); k.asked = _hello.bind(id); k.tag(); k.add_to_group("friend_visitors"); k.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE; visitors.append(k)		# asleep they stay as solid as they are
	_sleepy.call_deferred()
func _sleepy() -> void: if Slumber.now: for k in visitors: Slumber.now.rest(k, FAR)
func _process(dt: float) -> void: _t += dt


func visited(id: String) -> bool: return Save.state.areas.has(PREFIX + String(profiles[id].save))
func _count() -> int: return profiles.keys().filter(visited).size()
func _offer(h: Human, id: String) -> String:
	var k: FriendKeeper = visitors[visitors.find_custom(func(v: FriendKeeper) -> bool: return v.id == id)]
	return "Say hello to " + FriendRoster.called(id) if h.state == Human.WALK and h.playing() and h.global_position.distance_to(k.global_position) < REACH and _t - float(_quiet.get(id + str(h.player), -99.0)) > AGAIN else ""
func _hello(h: Human, id: String) -> void:
	if _offer(h, id) == "": return
	_quiet[id + str(h.player)] = _t; var k: FriendKeeper = visitors[visitors.find_custom(func(v: FriendKeeper) -> bool: return v.id == id)]; k.tell("again" if visited(id) else "hello", 5.0); k.perform("wave", 2.4); k.mood("happy", 2.6); if visited(id): return
	Save.state.areas.append(PREFIX + String(profiles[id].save)); var n := _count(); var done := n == profiles.size(); Save.state.missions[ID] = { "done": done, "count": n, "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID)
	if not done: Bus.toast.emit("Neighborhood Hello  %d of %d" % [n, profiles.size()], "mission"); return
	if main.house: main.house.deliver(ID)
	Bus.toast.emit("You said hello to all your friends!", "mission"); Fx.confetti(self, h.global_position + Vector3.UP * 1.4)
