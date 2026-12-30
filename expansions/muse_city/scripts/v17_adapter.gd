class_name MuseCityAdapter extends Node3D
## Actual V17 host integration. No browser, network, or save files opened here.
var main: Main
var fun: NibbleFun
var gen: MuseCityGenerator
var missions: MuseCityMissions
var traffic: MuseTraffic
var people: MuseCrowd
var drive: NibbleDrive			# the bridge as one sees it, and what stands along the way
var rumble: Rumble				# what can be knocked over, and what flies about
var host: MuseActorHost
var helis: Array[MuseHelicopter] = []
const BOARDS := Vector2(-486.0, -431.6)		# the first of the three on Fountain Square: at its lower end, beside the way that the people take from the crossing
const MISSION_IDS := {"landing_school":"city_landing", "air_mail":"city_mail", "scavenger":"city_scout"}
const REWARDS := {"Cap - Rotor Rookie":"hat_city_rotor", "Jacket - Air Mail":"top_city_mail", "Cap - Skyline Scout":"hat_city_scout"}
const MAIN_PAD := Vector3(52.0, 0.14, -65.0)
const Quay := preload("res://expansions/muse_city/scripts/quay.gd")
var beacons: Array[Label3D] = []
var boards: Array[MuseMissionBoard] = []
var _hint := {}					# player -> seconds until they may be told again where the steps are

static func register_data() -> void:
	NibbleDrive.register_data()
	for pair: Array in [["hat_city_rotor","hat_pilot","Rotor Rookie","A pilot's cap for learning to land.","Three marked landings in New Nibbling.", ["#1d3a56","#ffe493"]], ["hat_city_scout","hat_captain","Skyline Scout","Earned above the rooftops.","Find six golden stars above the city.", ["#214c3e","#ffd16b"]], ["top_city_mail","top_sailor","Air Mail Jacket","Letters arrive with a rotor breeze.","Five marked air-mail deliveries.", []]]:
		if Data.items.has(pair[0]): continue
		var d: Dictionary = Data.items[pair[1]].duplicate(true); d.id = pair[0]; d.name = pair[2]; d.joke = pair[3]; d.hint = pair[4]
		if d.slot == "hat": d.wear.paint = pair[5]
		else: d.wear.cloth.base = [0.06, 0.16, 0.34]; d.wear.cloth.trim = [0.96, 0.69, 0.08]
		Data.items[d.id] = d; Data.item_order.append(d.id)
	for p: Array in [["landing_school","Landing School","Take off and land at three marked helipads.","hat_city_rotor",3],["air_mail","Skyline Air Mail","Deliver five letters to roof pads.","top_city_mail",5],["scavenger","Skyline Scavenger Hunt","Find six golden stars on the roofs.","hat_city_scout",6]]:
		var id: String = MISSION_IDS[p[0]]
		Data.missions[id] = {"id":id,"name":p[1],"ask":p[2],"done":"You did it!","count":p[4],"reward":p[3],"kind":"city","place":"city","where":"Start at the boards by the plaza in New Nibbling." if p[0]!="landing_school" else "Start at a board: by the plaza in New Nibbling, or at the landing pad where the city bridge begins."}
	if not Data.areas.any(func(a: Dictionary) -> bool: return a.id == "muse_city"):
		# The bridge from where the seafront ends (on the left, where the seafront does not reach, from where the roadway begins), and the city with its roofs, the air above them and the pier in the east.
		var left: Array = []; var right: Array = []
		for i in MuseBridge.PATH.size(): for side: float in [-1.0, 1.0]: var e := MuseBridge.edge(i, side); (left if side < 0.0 else right).append([e.x, e.z])
		right[0] = [lerpf(right[0][0], right[1][0], 0.17), lerpf(right[0][1], right[1][1], 0.17)]
		right.reverse()
		Data.areas.push_front({"id":"city_bridge","name":"New Nibbling Bridge","shape":"poly","at":left + right})
		Data.areas.push_front({"id":"muse_city","name":"New Nibbling","shape":"poly","at":_around()})

## The outline of the city's area: its coast with its islets and jetties, and some water round them.
static func _around() -> Array:
	var plan := MuseCityPlan.read(); var out := PackedVector2Array(); for q: Array in plan.shore: out.append(Vector2(q[0], q[1]))
	out = _widest(Geometry2D.offset_polygon(MuseSquare.thin(out, 1.0), 16.0))
	for q: Dictionary in plan.piers: out = _with(out, Vector2(q.at[0], q.at[1]), float(q.r) + 14.0)
	for q: Array in plan.isles:
		var mid := Vector2.ZERO; for v: Array in q: mid += Vector2(v[0], v[1]) / q.size()
		out = _with(out, mid, mid.distance_to(Vector2(q[0][0], q[0][1])) + 22.0)
	var list := []; for v in MuseSquare.thin(out, 2.0): list.append([v.x, v.y])
	return list
static func _with(p: PackedVector2Array, at: Vector2, r: float) -> PackedVector2Array:
	var c := PackedVector2Array(); for i in 14: c.append(at + Vector2.from_angle(TAU * i / 14.0) * r)
	return _widest(Geometry2D.merge_polygons(p, c))
static func _widest(all: Array[PackedVector2Array]) -> PackedVector2Array:
	var best := PackedVector2Array(); var far := 0.0
	for p in all:
		var a := 0.0; for i in p.size(): a += p[i].cross(p[(i + 1) % p.size()])
		if absf(a) > far: far = absf(a); best = p
	return best

func setup(m: Main) -> void:
	main = m
	MuseVehicleRegistry.clear_all()
	gen = MuseCityGenerator.new(); gen.name = "MuseCity"; add_child(gen)
	var batching: Dictionary = MuseCityVisualBatch.optimize(gen); gen.stats["material_batches"]=batching.batches;gen.stats["merged_visuals"]=batching.removed
	traffic = MuseTraffic.new(); traffic.name="CityTraffic";add_child(traffic)
	for car in traffic.cars: car.said.connect(say)
	drive = NibbleDrive.new(); drive.name = "Drive"; add_child(drive); drive.setup(main, self)
	people = MuseCrowd.new(); people.name = "CityCrowd"; add_child(people); people.setup_city(main,gen,traffic)
	for lift in gen.elevators: lift.said.connect(say)
	var detail := MuseCityDetail.new(); detail.name="CityStreetDetail";add_child(detail);detail.setup(main,gen);fun=detail.fun
	rumble = Rumble.new(); rumble.name = "Rumble"; add_child(rumble); rumble.setup(self)
	# A starter helipad beside the old promenade, reachable by a wide platform from the new bridge.
	MuseMeshFactory.solid_box(self, Vector3(37.0,0.6,24.0), Vector3(44.0,-0.23,-65.0), MuseMaterialFactory.quay())
	var pad_holder := Node3D.new(); pad_holder.position = MAIN_PAD; add_child(pad_holder)
	MuseHelipad.make(pad_holder, Vector3.ZERO, "Old Town")
	gen.helipads.push_front({"pos":MAIN_PAD + Vector3.UP * 0.3,"name":"Old Town"})
	MuseCityConfig.landings.clear(); for lift in gen.elevators: MuseCityConfig.landings.append(lift.roof_pos)
	for pad: Dictionary in gen.helipads: MuseCityConfig.landings.append(pad.pos)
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
		var beacon:=Label3D.new(); beacon.set_meta("for","mission"); beacon.name="CityMissionBeacon%d"%p;beacon.text="P%d · HERE"%[p+1];beacon.pixel_size=0.032;beacon.font_size=112;beacon.outline_size=14;beacon.billboard=BaseMaterial3D.BILLBOARD_ENABLED;beacon.no_depth_test=true;beacon.modulate=Color(1.0,0.88,0.23) if p==0 else Color(0.45,0.93,1.0);beacon.visible=false;add_child(beacon);beacons.append(beacon)
		_beacon(p)
	# The two ground pads make independent pilot seats reachable without a roof elevator.
	var pads: Array[Dictionary] = gen.helipads.filter(func(p: Dictionary) -> bool: return String(p.name) in ["Old Town", "Harbour", "East"])
	for p: Dictionary in pads:
		var heli := MuseHelicopter.new(); heli.host = host; heli.position = p.pos + Vector3.UP * (0.06 - 0.3 - MuseHelicopter.SKID); heli.home_pad = heli.position; heli.name = "Aircraft_" + String(p.name).replace(" ","_"); heli.livery = maxi(["Old Town", "Harbour", "East"].find(String(p.name)), 0); add_child(heli); helis.append(heli); heli.said.connect(say)
		missions.connect_helicopter(heli)
	# Three physical repeatable mission boards at plaza and old-town starter plane.
	for i in 3:
		var key: String = ["landing_school","air_mail","scavenger"][i]
		var pos := Vector3(BOARDS.x + 4.0 * i, MuseCityConfig.WALK_Y + 0.20, BOARDS.y)
		var board := MuseMissionBoard.new(); board.mission = key; board.owner_city = self; board.position = pos; add_child(board); boards.append(board)
	var primer := MuseMissionBoard.new(); primer.mission = "landing_school"; primer.owner_city = self; primer.position = Vector3(35.0,0.25,-59.0); add_child(primer); boards.append(primer)

## A line for one player, in their own part of the picture.
func say(h: Human, line: String) -> void:
	if main.playing and is_instance_valid(h): main.ui.tell(h.player, line, 4.5)

## How far a spot is outside the city's edge. Less than nothing: inside.
static func outside(p: Vector3) -> float: return -MuseCityConfig.shore(p)

## Where a saved game goes on: at the saved spot, but never over the water, in a lift shaft, or inside something that has been built there since: in 0.24 the whole city was laid out anew, and where a street was may stand a row of houses.
func safe_start(p: Vector3) -> Vector3:
	for e in gen.elevators:
		var l := e._in(p - e.lobby_pos); if absf(l.x) < 2.0 and absf(l.z) < 1.9: var gate := Vector3.INF if _room(e._street_exit) else _pavement(e._street_exit); return gate if gate != Vector3.INF else e._street_exit
	var ground := MuseCityConfig.ground(p.x, p.z); if ground > MuseCityConfig.WALK_Y + 0.02: p.y = maxf(p.y, ground)		# where a street was, a hill of the park or a lawn may lie over it now
	var space := get_world_3d().direct_space_state; var far := outside(p); var low := p.y < ground + 2.2
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.7, p + Vector3.DOWN * 3.0, 1))
	if not r.is_empty() and DressPark.water(p.x, p.z) > 0.1 and r.position.y < float(DressPark.plan().water) + 0.45: var dry := _pavement(p); if dry != Vector3.INF: return dry		# or its pond
	if not r.is_empty() and r.position.y > MuseCityConfig.SEA_LEVEL - 0.4:
		var at := Vector3(p.x, r.position.y if p.y - r.position.y > 0.45 else maxf(p.y, r.position.y), p.z)
		if far > 40.0: return at
		if far > 0.0:		# the bridges, the jetties and the beach; or the promenade was wider once, and there are only stones in the water now
			var sand := Quay.sand(p.x, p.z) > at.y - 0.3; var next := _pavement(p) if not _room(at + Vector3.UP * (0.25 if sand else 0.0)) or (p.y > 2.6 and at.y < 2.6 and not sand) else Vector3.INF; return next if next != Vector3.INF else at
		if not MuseCityConfig.landing(at) if not low else MuseCityConfig.wall(p) > 0.3: var next := _pavement(p); if next != Vector3.INF: return next		# in a yard behind the houses, or in one of them; or on somebody's roof
		for q: Vector3 in [at, r.position]: if _room(q): return q
		if low: var next := _pavement(p); if next != Vector3.INF: return next
		for ring: float in [1.5, 3.0, 5.0, 8.0]:
			for i in 12:
				var q := at + Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * ring
				var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.7, q + Vector3.DOWN * 1.2, 1))
				if not g.is_empty() and g.normal.y > 0.8 and outside(g.position) < -1.0 and _room(g.position): return g.position
	elif far > 60.0: return p if main.world.bed(p) > MuseCityConfig.SEA_LEVEL - 1.0 else main._on_ground(Main.START_AT.x, Main.START_AT.z)
	var below := _pavement(p) if far < -6.0 and p.y > 0.0 else Vector3.INF		# up in the air, where there was a roof or a ledge
	if below != Vector3.INF: return below
	var top: Vector3 = Quay.nearest(p).top; below = Vector3.INF if _room(top) else _pavement(top); return below if below != Vector3.INF else top

func _pavement(p: Vector3) -> Vector3: return MuseCrowd.spot(p, get_world_3d().direct_space_state)
func _room(p: Vector3) -> bool: return MuseCrowd.fits(p, get_world_3d().direct_space_state)

func _help_swimmers(dt: float) -> void:
	for h in Human.all:
		_hint[h.player] = maxf(float(_hint.get(h.player, 0.0)) - dt, 0.0)
		if h.state != Human.SWIM or h.asleep or _hint[h.player] > 0.0: continue
		var ring: Vector3 = Quay.nearest(h.global_position).ring
		if Vector2(ring.x - h.global_position.x, ring.z - h.global_position.z).length() > 70.0: continue
		_hint[h.player] = 40.0; say(h, "Swim to a red and white ring: there are steps up.")

func _seat(actor: Object, t: Transform3D) -> void:
	var h := actor as Human
	if not is_instance_valid(h): return
	var craft: MuseHelicopter = MuseVehicleRegistry.vehicle_of(h)
	if craft == null: return
	var newly := h.helicopter != craft
	if newly:
		h.last_safe = h.global_position
		h.tongue.stow()
		h.aboard = null
		h.helicopter = craft
	h.state = Human.HELICOPTER
	h.collision_layer = 0; h.collision_mask = 0
	h.global_position = t.origin - Vector3.UP * 0.60
	var face := -t.basis.z
	h.heading = atan2(face.x, face.z)
	h.velocity = craft.velocity
	if newly: h.camera.softly()		# (crash) they climb in from where they stand (MuseHelicopter._on_the_way), so the view need not jump either

func _unseat(actor: Object, pos: Vector3) -> void:
	var h := actor as Human
	if not is_instance_valid(h): return
	var beside := h.state == Human.HELICOPTER and h.helicopter != null and pos.distance_to(h.global_position) < 8.0
	h.helicopter = null; h.state = Human.WALK; h.collision_layer = 2 | 8; h.collision_mask = 1 | 4 | 16
	if beside: h.step_out(pos)
	else: h.put(pos, h.heading)
	for pet: Pet in main.pets.values():
		if pet.following and pet.human == h: pet.home(pos - h.facing()* (1.2+pet.place*0.4), h.heading)

func _hud(who: int, line: String) -> void:
	if main.playing: main.ui.tell(who, line, 6.0)
	_beacon(who)
	Save.state.muse_city = missions.save_data(); _note(String(missions.active_mission.get(who,""))); Save.touch()
	for b in boards: b.refresh()

## What the list of things to do and the card in the corner say about one of them: how far whoever is further has got.
func _note(key: String) -> void:
	if not MISSION_IDS.has(key): return
	var id: String = MISSION_IDS[key]
	if not Save.state.missions.get(id,{}).get("done",false): Save.state.missions[id] = {"done":false,"count":maxi(missions.done_so_far(0,key),missions.done_so_far(1,key)),"best":0.0}
	Bus.mission_changed.emit(id)

func _beacon(who: int) -> void:
	if who<0 or who>=beacons.size():return
	var t: Dictionary = missions.current_target.get(who,{})
	var b:=beacons[who];b.visible=not t.is_empty() and (who==0 or (main.duo!=null and main.duo.on()))
	if not t.is_empty():
		b.position=(t.pos as Vector3)+Vector3.UP*4.2
		b.text="P%d · %s"%[who+1,t.get("label","Target")]

func _reward(who: int, mid: String, reward: String) -> void:
	var id: String = MISSION_IDS.get(mid, "")
	var item: String = REWARDS.get(reward, "")
	var h := main.duo.human(who)
	if id != "":
		Save.state.missions[id] = {"done":true,"count":Data.missions[id].count,"best":0.0}; Save.touch(); Bus.mission_changed.emit(id)
	if h and item != "":
		if not Save.has(item): main.give(item,h)
		if main.house and id!="": main.house.deliver(id)
		Fx.confetti(main.world, h.global_position + Vector3.UP*2.0)
		main.ui.tell(who, "Completed: " + String(Data.missions[id].name), 5.0)

func start_for(h: Human, key: String) -> void:
	missions.start_mission(h.player, key)

func _process(dt: float) -> void:
	if main == null or main.world == null: return
	_help_swimmers(dt)
	if beacons[1].visible != (main.duo.on() and missions.current_target.has(1)): _beacon(1)
	var lamp: float = main.world.mood.lamp_power
	for l in gen.lamp_lights: if is_instance_valid(l): l.light_energy = clampf(lamp*1.5,0.0,1.5)

## A board on two posts, painted on both sides: what it is, what to do and how to get there. On its strip a star for everything the two of them have done, and an empty one for what is left.
class MuseMissionBoard extends Node3D:
	const PAINTED := { "landing_school": "school", "air_mail": "letters", "scavenger": "skyline" }
	const ONE := Color(1.0, 0.88, 0.23)			# the colours of their beacons
	const TWO := Color(0.45, 0.93, 1.0)
	var mission := ""
	var owner_city: MuseCityAdapter
	var board: MeshInstance3D
	var _reader := 0
	func _ready() -> void: add_to_group("usable"); board = Signs.on_posts(self,PAINTED[mission],Vector3.ZERO,0.0,1.02); refresh()
	func refresh() -> void:
		var ms := owner_city.missions; var all: int = MuseCityMissions.NEED[mission]; var out := []
		for who in 2:
			var n := ms.done_so_far(who,mission); if n == 0 and ms.active_mission.get(who,"") != mission: continue
			var tint := ONE if who == 0 else TWO; out.append(["P%d" % (who + 1),tint,1.1])
			for i in all: out.append(["star_on" if i < n else "star_off",tint,0.30 if i == 0 else 0.14])
		var done: bool = Save.state.missions.get(MISSION_IDS[mission],{}).get("done",false)
		Signs.say(board,[out if out.size() else [["Done! Play it again?" if done else "Press the button to start",Color(1.0,0.84,0.45)]]])
	func can_use(h: Human) -> bool: _reader = h.player; return h.state == Human.WALK and global_position.distance_to(h.global_position) < 3.0
	## Asked right after can_use, so it is worded for that player.
	func use_text() -> String:
		var ms := owner_city.missions; var n := ms.done_so_far(_reader,mission); var title: String = String(MuseCityMissions.TITLE[mission]).to_lower()
		if ms.active_mission.get(_reader,"") == mission: return "Where to? · %d of %d done" % [n,MuseCityMissions.NEED[mission]]
		return "Go on with %s" % title if n > 0 else "Start %s" % title
	func use(h: Human) -> void: owner_city.start_for(h,mission)
