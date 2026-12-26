class_name MuseCityAdapter extends Node3D
## Actual V17 host integration. No browser, network, or save files opened here.
var main: Main
var gen: MuseCityGenerator
var missions: MuseCityMissions
var traffic: MuseTraffic
var host: MuseActorHost
var helis: Array[MuseHelicopter] = []
const MISSION_IDS := {"landing_school":"city_landing", "air_mail":"city_mail", "scavenger":"city_scout"}
const REWARDS := {"Cap - Rotor Rookie":"hat_city_rotor", "Jacket - Air Mail":"top_city_mail", "Cap - Skyline Scout":"hat_city_scout"}
const MAIN_PAD := Vector3(52.0, 0.22, -65.0)
var beacons: Array[Label3D] = []

static func register_data() -> void:
	for pair: Array in [["hat_city_rotor","hat_pilot","Rotor Rookie","A pilot's cap for learning to land.","Three marked landings in Muse City.", ["#1d3a56","#ffe493"]], ["hat_city_scout","hat_captain","Skyline Scout","Earned above the rooftops.","Find six skyline tokens.", ["#214c3e","#ffd16b"]], ["top_city_mail","top_sailor","Air Mail Jacket","Letters arrive with a rotor breeze.","Five marked air-mail deliveries.", []]]:
		if Data.items.has(pair[0]): continue
		var d: Dictionary = Data.items[pair[1]].duplicate(true); d.id = pair[0]; d.name = pair[2]; d.joke = pair[3]; d.hint = pair[4]
		if d.slot == "hat": d.wear.paint = pair[5]
		else: d.wear.cloth.base = [0.06, 0.16, 0.34]; d.wear.cloth.trim = [0.96, 0.69, 0.08]
		Data.items[d.id] = d; Data.item_order.append(d.id)
	for p: Array in [["landing_school","Landing School","Take off and land at three marked helipads.","hat_city_rotor",3],["air_mail","Skyline Air Mail","Deliver five letters to roof pads.","top_city_mail",5],["scavenger","Skyline Scavenger Hunt","Find six glowing rooftop tokens.","hat_city_scout",6]]:
		var id: String = MISSION_IDS[p[0]]
		Data.missions[id] = {"id":id,"name":p[1],"ask":p[2],"done":"You did it!","count":p[4],"reward":p[3],"kind":"city","place":"city","where":"Start at the marked boards in Muse City."}
	if not Data.areas.any(func(a: Dictionary) -> bool: return a.id == "muse_city"):
		Data.areas.push_front({"id":"muse_city","name":"Muse City","shape":"box","at":[-760.0,-690.0,-280.0,-290.0]})

func setup(m: Main) -> void:
	main = m
	MuseVehicleRegistry.clear_all()
	gen = MuseCityGenerator.new(); gen.name = "MuseCity"; add_child(gen)
	var batching: Dictionary = MuseCityVisualBatch.optimize(gen); gen.stats["material_batches"]=batching.batches;gen.stats["merged_visuals"]=batching.removed
	traffic = MuseTraffic.new(); traffic.name="CityTraffic";add_child(traffic)
	var detail := MuseCityDetail.new(); detail.name="CityStreetDetail";add_child(detail);detail.setup(main)
	# A starter helipad beside the old promenade, reachable by a wide platform from the new bridge.
	MuseMeshFactory.solid_box(self, Vector3(37.0,0.6,24.0), Vector3(44.0,-0.23,-65.0), MuseMaterialFactory.quay())
	var pad_holder := Node3D.new(); pad_holder.position = MAIN_PAD; add_child(pad_holder)
	MuseHelipad.make(pad_holder, Vector3.ZERO, "Old Town")
	gen.helipads.push_front({"pos":MAIN_PAD + Vector3.UP * 0.2,"name":"Old Town"})
	host = MuseActorHost.new()
	host.held_fn = func(a: Object, k: String) -> bool: return (a as Human).held(k)
	host.pressed_fn = func(a: Object, k: String) -> bool: return (a as Human).pressed(k)
	host.steer3_fn = func(a: Object) -> Vector3: return (a as Human).steer()
	host.state_fn = func(a: Object) -> String: return "WALK" if (a as Human).state == Human.WALK else "HELICOPTER" if (a as Human).state == Human.HELICOPTER else "OTHER"
	host.tongue_release_fn = func(a: Object) -> void: (a as Human).tongue.let_go()
	host.seat_fn = _seat
	host.unseat_fn = _unseat
	missions = MuseCityMissions.new(); add_child(missions); missions.setup(gen.helipads,gen.scavenger_spots,gen)
	missions.load_data(Save.state.get("muse_city",{}))
	missions.mission_completed.connect(_reward)
	missions.hud_updated.connect(_hud)
	for p in 2:
		var beacon:=Label3D.new(); beacon.name="CityMissionBeacon%d"%p;beacon.text="P%d · HERE"%[p+1];beacon.pixel_size=0.032;beacon.font_size=112;beacon.outline_size=14;beacon.billboard=BaseMaterial3D.BILLBOARD_ENABLED;beacon.no_depth_test=true;beacon.modulate=Color(1.0,0.88,0.23) if p==0 else Color(0.45,0.93,1.0);beacon.visible=false;add_child(beacon);beacons.append(beacon)
		_beacon(p)
	# The two ground pads make independent pilot seats reachable without a roof elevator.
	var pads: Array[Dictionary] = gen.helipads.filter(func(p: Dictionary) -> bool: return String(p.name) in ["Old Town", "Harbour", "East"])
	for p: Dictionary in pads:
		var heli := MuseHelicopter.new(); heli.host = host; heli.position = p.pos + Vector3.UP * 0.15; heli.home_pad = heli.position; heli.name = "Aircraft_" + String(p.name).replace(" ","_"); add_child(heli); helis.append(heli)
		missions.connect_helicopter(heli)
	# Three physical repeatable mission boards at plaza and old-town starter plane.
	for i in 3:
		var key: String = ["landing_school","air_mail","scavenger"][i]
		var pos := Vector3(-486.0 + 4.0 * i,4.2,-447.0)
		var board := MuseMissionBoard.new(); board.mission = key; board.owner_city = self; board.position = pos; add_child(board)
	var primer := MuseMissionBoard.new(); primer.mission = "landing_school"; primer.owner_city = self; primer.position = Vector3(35.0,0.25,-59.0); add_child(primer)

func _seat(actor: Object, t: Transform3D) -> void:
	var h := actor as Human
	if not is_instance_valid(h): return
	var craft: MuseHelicopter = MuseVehicleRegistry.vehicle_of(h)
	if craft == null: return
	var newly := h.helicopter != craft
	if newly:
		h.last_safe = h.global_position
		h.tongue.let_go()
		h.aboard = null
		h.helicopter = craft
	h.state = Human.HELICOPTER
	h.collision_layer = 0; h.collision_mask = 0
	h.global_position = t.origin - Vector3.UP * 0.60
	var face := -t.basis.z
	h.heading = atan2(face.x, face.z)
	h.velocity = craft.velocity
	if newly: h.reset_physics_interpolation(); h.camera.snap()

func _unseat(actor: Object, pos: Vector3) -> void:
	var h := actor as Human
	if not is_instance_valid(h): return
	h.helicopter = null; h.state = Human.WALK; h.collision_layer = 2 | 8; h.collision_mask = 1 | 4 | 16
	h.put(pos, h.heading)
	for pet: Pet in main.pets.values():
		if pet.following and pet.human == h: pet.home(pos - h.facing()* (1.2+pet.place*0.4), h.heading)

func _hud(who: int, line: String) -> void:
	if main.playing: main.ui.tell(who, line, 6.0)
	_beacon(who)
	var key: String = String(missions.active_mission.get(who,""))
	if MISSION_IDS.has(key):
		var id: String = MISSION_IDS[key]
		if not Save.state.missions.get(id,{}).get("done",false): Save.state.missions[id] = {"done":false,"count":int(missions.progress.get(who,{}).get(key,0)),"best":0.0}
	Save.state.muse_city = missions.save_data(); Save.touch()

func _beacon(who: int) -> void:
	if who<0 or who>=beacons.size():return
	var t: Dictionary = missions.current_target.get(who,{})
	var b:=beacons[who];b.visible=not t.is_empty()
	if b.visible:
		b.position=(t.pos as Vector3)+Vector3.UP*4.2
		b.text="P%d · %s"%[who+1,t.get("label","Target")]

func _reward(who: int, mid: String, reward: String) -> void:
	var id: String = MISSION_IDS.get(mid, "")
	var item: String = REWARDS.get(reward, "")
	var h := main.duo.human(who)
	if id != "":
		Save.state.missions[id] = {"done":true,"count":Data.missions[id].count,"best":0.0}; Save.touch()
	if h and item != "":
		if not Save.has(item): main.give(item,h)
		if main.house and id!="": main.house.deliver(id)
		Fx.confetti(main.world, h.global_position + Vector3.UP*2.0)
		main.ui.tell(who, "Completed: " + String(Data.missions[id].name), 5.0)

func start_for(h: Human, key: String) -> void:
	var id: String = MISSION_IDS[key]
	missions.start_mission(h.player, key)
	if not Save.state.missions.get(id,{}).get("done",false):
		Save.state.missions[id] = {"done":false,"count":0,"best":0.0}
	Save.touch()

func _process(_dt: float) -> void:
	if main == null or main.world == null: return
	var lamp: float = main.world.mood.lamp_power
	for l in gen.lamp_lights: if is_instance_valid(l): l.light_energy = clampf(lamp*1.5,0.0,1.5)

class MuseMissionBoard extends Node3D:
	var mission := ""
	var owner_city: MuseCityAdapter
	func _ready() -> void:
		add_to_group("usable")
		var mat := MuseMaterialFactory.metal(2)
		MuseMeshFactory.solid_box(self,Vector3(0.15,1.7,0.15),Vector3(0,0.65,0),mat)
		MuseMeshFactory.solid_box(self,Vector3(2.1,0.95,0.15),Vector3(0,1.7,0),MuseMaterialFactory.mat("city_board",Color(0.04,0.17,0.24),0.6))
		var label := Label3D.new(); label.text = {"landing_school":"LANDING SCHOOL","air_mail":"AIR MAIL","scavenger":"SKYLINE HUNT"}[mission]; label.pixel_size = 0.012; label.font_size = 64; label.position = Vector3(0,1.7,0.105); label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; add_child(label)
	func can_use(h: Human) -> bool: return h.state == Human.WALK and global_position.distance_to(h.global_position) < 3.0
	func use_text() -> String: return {"landing_school":"Start landing school","air_mail":"Start air mail","scavenger":"Start skyline hunt"}[mission]
	func use(h: Human) -> void: owner_city.start_for(h,mission)
