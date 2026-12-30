class_name Main extends Node3D
## Starts everything, and holds together the world, the Human, the camera, the pet, the parcels, the mission and the screens.

var world: World
var human: Human
var camera: CameraRig
var pet: Pet
var birds: Birds
var zip: Zipline
var zip2: Zipline			# the second player's, on the same cable
var fish: MissionFish
var goats: MissionGoats
var race: MissionRace
var ui: GameUI
var crates: Array[Crate] = []
var usable: Node3D
var area := ""
var playing := false
var ready_to_play := false
var _area_new := ""
var _area_for := 0.0
var crowd: Crowd
var animals: MissionAnimals
var ship: Ship
var farm: Farm
var jungle: Jungle
var drains: Drains
var duo: Duo					# the second player, and the picture for two
var shove: Shove			# a game for them
var house: House
var glow: MissionGlow
var olive: Olive
var whale: Whale
var sea: Sea
var winter: Winter
var post: MissionPost
var snow: MissionSnow
var muse_city: MuseCityAdapter
var landfill: Landfill
var giants: GiantsHost
var deep: Deep					# what lives out where the bay gets deep, and what it is like inside
var unplace: Unplace			# what is behind the door in the woods
var conductor: Conductor		# how the music is played, wherever everybody is
var slumber: Slumber			# who may sleep because nobody is near
var first: FirstSight			# one of everything that only turns up later, so that nothing has to be worked out in the middle of the game
var _save_in := 5.0
const START_AT := Vector3(96.8, 0, 50.6)


func _ready() -> void:
	ui = GameUI.new(); ui.main = self; add_child(ui); Quality.pick()
	if Save.state.settings.fullscreen and not OS.has_feature("editor") and not Engine.is_embedded_in_editor() and DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has("--window"): get_window().mode = Window.MODE_FULLSCREEN
	await get_tree().process_frame; if DisplayServer.get_name() != "headless": await Quality.warm(self); first = FirstSight.new(); first.name = "FirstSight"; add_child(first)
	await build(DisplayServer.get_name() != "headless")


func build(gently := true) -> void:
	MuseCityAdapter.register_data(); NibbleFun.register_data(); Landfill.register_data(); Unplace.register_data()
	world = World.new(); world.name = "World"; add_child(world); world.setup(false); Quality.world = world; var n := 0
	for d: Dictionary in world.index:
		ui.loading("Building %s" % d.name, float(n) / world.index.size()); n += 1
		if gently: await world.raise(d.id, 24.0)
		else: world.raise(d.id)
	ui.loading("Waking the gnome", 1.0); if gently: await get_tree().process_frame
	camera = CameraRig.new(); camera.name = "Camera"; add_child(camera); human = Human.new(); human.name = "Human"; human.world = world; human.camera = camera; human.asleep = true; add_child(human); camera.target = human
	duo = Duo.new(); duo.name = "Duo"; add_child(duo); duo.setup(self)
	muse_city = MuseCityAdapter.new(); muse_city.name = "CityExpansion"; world.add_child(muse_city); muse_city.setup(self)
	landfill = Landfill.new(); landfill.name = "Landfill"; world.add_child(landfill); landfill.setup(self)
	_furnish(); _zipline(); _sail(); _pet(); _crates(); _scooters(); crowd = Crowd.new(); crowd.name = "Crowd"; world.add_child(crowd); crowd.setup(world, human, pet); animals = MissionAnimals.new(); animals.name = "Animals"; world.add_child(animals); animals.setup(world, human); animals.finished.connect(_mission_done); Bus.nap.connect(_nap); Bus.hat.connect(func(p: Person, id: String) -> void: give(id, p.human)); birds = Birds.new(); birds.name = "Birds"; world.add_child(birds); birds.setup(world, human); fish = MissionFish.new(); fish.name = "Fish"; world.add_child(fish); fish.setup(world, _loose.fish); fish.finished.connect(_mission_done); goats = MissionGoats.new(); goats.name = "Goats"; world.add_child(goats); goats.setup(world, human); goats.finished.connect(_mission_done); race = MissionRace.new(); race.name = "Race"; world.add_child(race); race.setup(world, human, _floor); race.finished.connect(_mission_done)
	if world.districts.has("seafront"): whale = Whale.new(); whale.name = "Mildred"; world.add_child(whale); whale.setup(self); whale.finished.connect(_mission_done); sea = Sea.new(); sea.name = "Sea"; world.add_child(sea); sea.setup(self)
	winter = Winter.new(); winter.name = "Winter"; world.add_child(winter); winter.setup(self)
	if world.districts.has("seafront"): post = MissionPost.new(); post.name = "Post"; world.add_child(post); post.setup(self); post.finished.connect(_mission_done)
	deep = Deep.new(); deep.name = "Deep"; world.add_child(deep); deep.setup(self)
	unplace = Unplace.new(); unplace.name = "Unplace"; world.add_child(unplace); unplace.setup(self)
	giants = GiantsHost.new(); giants.name = "Giants"; world.add_child(giants); world.giants = giants; giants.setup(self)
	snow = MissionSnow.new(); snow.name = "Snow"; world.add_child(snow); snow.setup(self); snow.finished.connect(_mission_done)
	if world.districts.has("headland"): house = House.new(); house.name = "House"; world.add_child(house); house.setup(self); house.finished.connect(_mission_done); glow = MissionGlow.new(); glow.name = "Glow"; world.add_child(glow); glow.setup(world, _floor); glow.finished.connect(_mission_done)
	shove = Shove.new(); shove.name = "Shove"; world.add_child(shove); shove.setup(self)
	if world.districts.has("mooring"): farm = Farm.new(); farm.name = "Farm"; world.add_child(farm); farm.setup(world, human); farm.missions(crowd, _mission_done)
	if world.districts.has("sweltering"): jungle = Jungle.new(); jungle.name = "Jungle"; world.add_child(jungle); jungle.setup(world, human); jungle.missions(_mission_done)
	if world.districts.has("drains"): drains = Drains.new(); drains.name = "Drains"; world.add_child(drains); drains.setup(self); drains.missions(_mission_done); if world.districts.has("old_town") and not Save.state.pets.has("olive"): olive = Olive.new(); olive.name = "Olive"; world.add_child(olive); olive.setup(self); olive.finished.connect(_mission_done)
	var friends := FriendVisitors.new(); friends.name = "FriendVisitors"; world.add_child(friends); friends.setup(self)
	slumber = Slumber.new(); slumber.name = "Slumber"; add_child(slumber); slumber.setup(self)
	conductor = Conductor.new(); conductor.name = "Conductor"; add_child(conductor); conductor.setup(self)
	var at: Array = Save.state.at; var spawn := human.way_out.good(muse_city.safe_start(Vector3(at[0], at[1], at[2]))) if at.size() == 4 else _on_ground(START_AT.x, START_AT.z); _set_clock(); human.put(spawn + Vector3.UP * 0.05, at[3] if at.size() == 4 else deg_to_rad(222.0)); Quality.apply(); if first: await first.rest(camera.cam)
	ready_to_play = true; ui.title()
	if FlickerCheck.wanted(): var c := FlickerCheck.new(); add_child(c); c.start(self)


## The clock goes on where it was, unless it is one of those that stand still.
func _set_clock() -> void: var m: String = Save.state.settings.mood; world.mood.hour = Save.state.hour; world.mood.apply(m if world.mood.list.has(m) else "passes")


func _on_ground(x: float, z: float) -> Vector3: return Vector3(x, world.terrain.height_at(x, z), z)


var _loose: Dictionary
func _furnish() -> void:
	_loose = Data.read("loose")
	for d: Dictionary in world.index:
		var data: Dictionary = world.districts[d.id].data
		var n := 0
		for p: Dictionary in data.get("props", []):
			var t := Transform3D(); n += 1
			if p.has("x"): var x: Array = p.x; t = Transform3D(Vector3(x[0], x[1], x[2]), Vector3(x[3], x[4], x[5]), Vector3(x[6], x[7], x[8]), Vector3(x[9], x[10], x[11]))
			else: t = Transform3D(Basis(Vector3.UP, deg_to_rad(p.yaw)), Vector3(p.at[0], p.at[1], p.at[2]))
			t.origin.y += 0.03; var q := Prop.make(p.kind, t); q.uid = "%s:%d" % [d.id, n]; world.props.add_child(q)
	for i in _loose.props.size(): var p: Dictionary = _loose.props[i]; if world.here(p.at[0], p.at[1]): world.loose(p.kind, p.at[0], p.at[1], deg_to_rad(p.yaw), 0.03 + p.get("up", 0.0)).uid = "loose:%d" % i
	var m := 0
	for i: Dictionary in Data.read("home").inside:
		m += 1; var plan: Dictionary = world.plan.home; var b := Basis(Vector3.UP, deg_to_rad(plan.yaw)); var t := Transform3D(b * Basis(Vector3.UP, deg_to_rad(i.get("yaw", 0.0))).scaled(Vector3.ONE * float(i.get("k", 1.0))), Vector3(plan.at[0], plan.at[1], plan.at[2]) + b * Vector3(i.at[0], i.at[1], i.at[2])); if i.has("loose"): var q := Prop.make(i.loose, t); q.uid = "home:%d" % m; world.props.add_child(q); continue
		var g := MeshInstance3D.new(); g.mesh = Packs.mesh(i.pack, i.mesh); g.transform = t; world.add_child(g)
		if i.get("solid", false): var s := StaticBody3D.new(); var c := CollisionShape3D.new(); var q := BoxShape3D.new(); var a := g.mesh.get_aabb(); q.size = a.size * float(i.get("k", 1.0)); c.shape = q; c.position = a.get_center() * float(i.get("k", 1.0)); s.add_child(c); s.transform = t.orthonormalized(); world.add_child(s)
		if i.has("light"): var l := OmniLight3D.new(); l.position = t.origin + Vector3(0, i.light, 0); l.omni_range = 7.0; l.light_color = Color(1.0, 0.80, 0.55); l.light_energy = 1.6; l.shadow_enabled = false; world.add_child(l)
	for r: Dictionary in Data.read("home").cafe_lights: var l := OmniLight3D.new(); l.position = Vector3(r.at[0], r.at[1], r.at[2]); l.omni_range = r.range; l.light_color = Color(1.0, 0.76, 0.48); l.light_energy = r.energy; l.distance_fade_enabled = true; l.distance_fade_begin = 45.0; world.add_child(l)


func _zipline() -> void:
	zip = Zipline.new(); zip.name = "Zipline"; world.add_child(zip); zip.setup(world.plan.zipline); zip2 = Zipline.new(); zip2.name = "Zipline2"; zip2.spare = true; world.add_child(zip2); zip2.setup(world.plan.zipline)


func _sail() -> void:
	if world.plan.has("berths"): ship = Ship.launch(world, human, world.plan); ship.arrived.connect(_arrived)


func _arrived(id: String) -> void:
	if ship.helmsman == null: return
	if id != "town" and not Save.state.areas.has("sailed"): Save.state.areas.append("sailed"); give("hat_captain")
	if id != "town" and not Save.state.areas.has("landed_" + id): Save.state.areas.append("landed_" + id); Save.touch(); Fx.confetti(world, human.global_position + Vector3.UP * 2.0); Bus.toast.emit({ "farm": "Mooring. Population: mostly cows.", "jungle": "Sweltering. Please do not feed the crocodiles anything you need." }[id], "mission")


var pets := {}			# id -> Pet, for everybody who has joined, and the gnome from the start
func _pet() -> void:
	pet = Pet.new(); pet.name = "Gnorman"; pet.human = human; world.add_child(pet); pets["gnome"] = pet; var h: Dictionary = Data.read("home").gnome; var at := _on_ground(h.at[0], h.at[1]); pet.home(at, deg_to_rad(h.yaw)); pet.joined.connect(_joined); Bus.adopted.connect(_adopt)
	for id: String in Save.state.pets:
		if not Data.pets.has(id): continue
		if id != "gnome": _bring(id, _on_ground(START_AT.x + 1.4, START_AT.z + 1.8))
		if Save.state.company.has(id): pets[id].home(_on_ground(START_AT.x + 1.0 + pets[id].place * 0.8, START_AT.z + 1.0), 0.0); pets[id].follow(true)
		else: pets[id].follow(true); pets[id].following = false


func _bring(id: String, at: Vector3, yaw := 0.0) -> void: var p: Pet = PetTurtle.new() if Data.pets[id].get("turtle", false) else PetFloat.new() if Data.pets[id].get("float", false) else PetSnow.new() if Data.pets[id].get("snow", false) else PetBeast.new(); p.id = id; p.human = human; p.name = String(Data.pets[id].name); p.place = pets.size(); world.add_child(p); p.home(at, yaw); pets[id] = p


## Somebody who was three snowballs a moment ago.
func join_snowman(at: Vector3, yaw: float, three: Array) -> void:
	if pets.has("snowman"): return
	_bring("snowman", at, yaw); var p: PetSnow = pets.snowman; p.size = clampf(float(three[0]) / PetSnow.THREE[0], 1.0, 1.7); p.follow(true); p._wiggle = 1.0; _joined("snowman")


## An animal from the farm that comes along for good.
func _adopt(b: Beast) -> void:
	var id := b.pet; var at := b.global_position; var yaw := b.yaw; for g in [farm, jungle]: if g: g.beasts.erase(b)
	b.queue_free(); _bring(id, at, yaw); pets[id].follow(true); Fx.confetti(world, at + Vector3.UP * 0.6); _joined(id)


func _scooters() -> void:
	for d: Dictionary in Data.read("vehicles").scooters:
		var yaw := deg_to_rad(d.yaw); var x: float = d.at[0]; var z: float = d.at[1]; var along := Vector3(sin(yaw), 0, cos(yaw)) * 0.6; var over := Vector3(along.z, 0, -along.x) * 0.4
		var up := (_floor(x + along.x, z + along.z) - _floor(x - along.x, z - along.z)).cross(_floor(x - over.x, z - over.z) - _floor(x + over.x, z + over.z)).normalized(); up = up if up.y > 0.0 else -up; if up.y < 0.6: up = Vector3.UP
		var s := Scooter.park(_floor(x, z) + up * 0.02, yaw, up); s.name = String(d.id); world.props.add_child(s)


func _joined(id: String) -> void:
	if not Save.state.pets.has(id): Save.state.pets.append(id)
	if not Save.state.company.has(id): Save.state.company.append(id)
	Save.state.pet = id; Save.touch(); Bus.pet_changed.emit(id); Bus.toast.emit(Data.pets[id].joins, "pet"); give(Data.pets[id].gift)


func _crates() -> void:
	for d: Dictionary in Data.crates:
		var at := Vector3.ZERO; if d.get("on", "") == "drains" and not world.districts.has("drains") or d.get("on", "") != "drains" and not world.here(d.at[0] if d.has("at") else 0.0, d.at[1] if d.has("at") else 0.0): continue
		match d.get("on", ""):
			"ship", "drains": at = Vector3(d.at[0], d.at[1], d.at[2])
			"landing": var z: Dictionary = world.plan.zipline; var q := Basis(Vector3.UP, deg_to_rad(z.yaw)) * Vector3(1.7, 0, 1.6); at = Vector3(z.b[0], zip.deck_b, z.b[2]) + q - Basis(Vector3.UP, deg_to_rad(z.yaw)) * Vector3(0, 0, 2.0)
			"cafe": at = Vector3(d.at[0], 0.50, d.at[1])
			_: at = _floor(d.at[0], d.at[1])
		var c := Crate.make(d, at); (ship if d.get("on", "") == "ship" else world).add_child(c); crates.append(c); c.opened.connect(_opened)
		if Save.state.crates.has(d.id): c.already()


## The highest solid thing under the open sky at a spot, so that nothing ends up under the paving.
func _floor(x: float, z: float) -> Vector3:
	var y := world.bed(Vector3(x,0,z)) if MuseCityConfig.is_city_solid(x,z) else world.terrain.height_at(x,z); var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 3.0, z), Vector3(x, y - 1.0, z), 1); var r := get_world_3d().direct_space_state.intersect_ray(q); return r.position if not r.is_empty() else Vector3(x, y, z)


func _opened(c: Crate) -> void:
	if not Save.state.crates.has(c.id): Save.state.crates.append(c.id)
	Save.touch(); give(c.item, Human.near(c.global_position))


## Something new to wear goes straight on, on whoever found it.
func give(id: String, who: Human = null) -> void:
	if id == "" or not Data.items.has(id): return
	if who == null: who = human
	var fresh := Save.unlock(id); Save.wear(Data.items[id].slot, id, who.player); who.camera.shake(0.25); if fresh: ui.new_item(id)


func _mission_done(id: String) -> void: var m: Dictionary = Data.missions[id]; Fx.confetti(world, human.global_position + Vector3.UP * 2.0); Bus.toast.emit(m.done, "mission"); give(m.reward); if house: house.deliver(id)


## Somebody has lain down. A moment later it is evening, or morning.
var _dreaming := false
func _nap(h: Human) -> void:
	if _dreaming: return
	_dreaming = true; await get_tree().create_timer(2.2).timeout
	if h.state != Human.NAP: _dreaming = false; return
	ui.cut(_sleep, Color(0.02, 0.03, 0.08), 0.9); await get_tree().create_timer(2.0).timeout; _dreaming = false


func _sleep() -> void:
	var m := world.mood; var late := m.hour > 16.4 or m.hour < 7.0; var to := 8.0 if late else 21.4
	if m.passing: m.show_hour(to, true)
	else: Save.state.settings.mood = "morning" if late else "night"; Quality.apply()
	Save.state.hour = to; Save.touch(); Bus.toast.emit("Good morning. You snored." if late else "Good evening. You have slept all day.", "")


## Everything goes back to how it was on the first day. Only the settings stay.
func start_over() -> void:
	if giants:
		for h: Human in Human.all: giants.cancel_player(h, "start_over")
	if duo.on(): duo.stop()
	ready_to_play = false; playing = false; get_tree().paused = false; process_mode = Node.PROCESS_MODE_DISABLED; get_tree().process_frame.connect(_afresh.bind(self), CONNECT_ONE_SHOT)


static func _afresh(old: Main) -> void:
	var tree := old.get_tree(); var up := old.get_parent(); var current := tree.current_scene == old; Quality.world = null; old.free(); Save.reset()
	var fresh: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); up.add_child(fresh); if current: tree.current_scene = fresh


func play() -> void:
	if playing or not ready_to_play: return
	playing = true; for h in Human.all: h.asleep = false
	camera.view({}); ui.playing(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if DisplayServer.get_name() != "headless" else Input.MOUSE_MODE_VISIBLE


func _process(dt: float) -> void:
	if not playing: return
	_find_use(); _find_area(dt); _save_in -= dt
	if _save_in <= 0.0: _save_in = 5.0; var p := deep.shore_for(human) if deep.away(human) else unplace.doorstep() if unplace.inside(human) else human.last_safe if drains == null or not drains.inside else drains._beside(); Save.state.at = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(human.heading, 0.01)]; Save.state.hour = snappedf(world.mood.hour, 0.01); Save.touch()
	for h: Human in Human.all.duplicate():
		if h.asleep or not h.puppet.is_empty() or h.state == Human.PREY or h.out(): continue		# (crash) thrown clear: no button counts until they stand
		if Input.is_action_just_pressed(h.act("use")): use(h)
		if Input.is_action_just_pressed(h.act("wardrobe")):
			if h.city_car or h.city_lift or h.helicopter: ui.tell(h.player, "No room to dress up in here."); continue
			ui.wardrobe(h.player); break
	if not human.asleep and human.puppet.is_empty():
		if Input.is_action_just_pressed("pause") and ui.menu == null: ui.pause()
		elif Input.is_action_just_pressed("join") and ui.menu == null and not duo.on(): duo.start()
		elif Input.is_action_just_pressed("alone") and ui.menu == null and duo.on(): duo.stop()
		if Input.is_action_just_pressed("pet") and Save.state.pets.size(): toggle_pet()
	if duo.on() and Input.is_action_just_pressed("2_pet"): duo.lend_pets()
	if not fish.started and not fish.done: var f := fish.nearest(human.global_position); if f and f.global_position.distance_to(human.global_position) < 6.5: fish.start()


## One pet comes along, or stays where it is.
func company(id: String, on: bool) -> void:
	if not pets.has(id) or not Save.state.pets.has(id): return
	if on and not Save.state.company.has(id): Save.state.company.append(id)
	elif not on: Save.state.company.erase(id)
	var p: Pet = pets[id]; p.follow(on); if on: p.home(human.global_position - human.facing() * (1.6 + 0.5 * p.place), human.heading); p.follow(true)
	Save.state.pet = Save.state.company[0] if Save.state.company.size() else ""; Save.touch(); Bus.pet_changed.emit(Save.state.pet)


## Everybody at once.
func toggle_pet() -> void:
	var on: bool = Save.state.company.is_empty(); for id: String in Save.state.pets: company(id, on)
	var n: Array = Save.state.pets.filter(func(i: String) -> bool: return Data.pets.has(i)).map(func(i: String) -> String: return Data.pets[i].name); Bus.toast.emit("%s %s" % [" and ".join(n), ("is coming along." if n.size() == 1 else "are coming along.") if on else ("is having a rest." if n.size() == 1 else "are having a rest.")], "pet")


func _find_use() -> void:
	for h in Human.all: var o := _offer(h); _usable[h.player] = o[0]; (Bus.prompt if h.player == 0 else Bus.prompt2).emit(o[1])
	usable = _usable.get(0)


## What somebody's button would do just now: the thing, and the words for it.
var _usable := {}
func _offer(human: Human) -> Array:
	var who := human.player; var line := zip if who == 0 else zip2; var usable: Node3D = null; var text := ""; var end := line.near(human.global_position); var key := Controls.label("use", who); var other := duo.human(1 - who) if duo.on() else null
	if human.state == Human.PREY or human.out(): return [null, ""]		# (crash)
	if human.state == Human.CITY_CAR:
		var car := human.city_car
		if car and car.passenger==human:
			if car.can_use(human):return [car,"%s  %s" % [key,"Take the wheel" if car.can_take_over(human) else "Get out · Passenger"]]
			return [null,"Passenger · wait for car to stop"]
		var controls := "%s drive · %s brake" % [Controls.drive_keys(who),Controls.label("flop",who)]
		if car and car.can_use(human):return [car,"%s  Get out · %s" % [key,controls]]
		return [null,controls]
	if human.state == Human.CITY_LIFT and human.city_lift: return human.city_lift.offer(human,key)
	if human.state == Human.HELICOPTER:
		var craft := human.helicopter
		if craft and craft.phase in [MuseHelicopter.Phase.PARKED,MuseHelicopter.Phase.TOUCHDOWN,MuseHelicopter.Phase.SPOOL]: return [craft,"%s  Get out · %s  Lift off" % [key,Controls.label("jump",who)]]
		if craft and craft.phase == MuseHelicopter.Phase.FALLING: return [null, "Hold on tight!"]		# (crash)
		return [null,"Hold %s to climb · %s to descend" % [Controls.label("jump",who),Controls.label("flop",who)]]
	if human.state == Human.RIDE: text = "%s  Let go" % Controls.label("jump", who)
	elif human.state == Human.DRIVE: text = "%s  Get off" % key if human.scooter.speed < 2.5 else ""
	elif human.state == Human.MOUNT: text = "%s  Get off" % key if human.mount.speed < 2.0 else ""
	elif human.state == Human.BEHIND: text = "%s  Hop off" % key; usable = human
	elif human.state == Human.NAP: text = "%s  Get up" % key if not _dreaming else ""; usable = human
	elif other and human.state == Human.WALK and other.state in [Human.DRIVE, Human.MOUNT] and other.global_position.distance_to(human.global_position) < 2.6 and other.velocity.length() < 4.0: usable = other; text = "%s  Hop on behind" % key
	elif human.state == Human.HELM: text = human.ship.prompt(who) if human.ship else ""
	elif end != 0: usable = line; text = "%s  %s" % [key, "Zip!" if end > 0 else "Ride back up"]
	else:
		var near := 99.0
		if ship: ship.human = human		# it words its question by where one stands
		for n in _about(human):
			if not is_instance_valid(n): continue
			var d: float = n.global_position.distance_to(human.global_position); if d < near and n.can_use(human): near = d; usable = n; text = "%s  %s" % [key, n.use_text()]
		if usable == null and mirror != Vector3.ZERO and human.global_position.distance_to(mirror) < 1.7: usable = self; text = "%s  Dress up" % key
	return [usable, text]
var mirror := Vector3.ZERO


## Whatever could be of use to somebody is somewhere around them. The long list of everything in the world is only gone through now and then: when there is more or less of it, when they have gone a few steps, and a few times a second anyway.
var _round := {}
func _about(h: Human) -> Array:
	var q: Dictionary = _round.get(h.player, {}); var p := h.global_position; var many := get_tree().get_node_count_in_group("usable"); var now := Engine.get_process_frames()
	if q.is_empty() or q.many != many or now >= int(q.until) or p.distance_squared_to(q.at) > 4.0:
		var l := []
		for n: Node3D in get_tree().get_nodes_in_group("usable"): if n.global_position.distance_squared_to(p) < (196.0 if n is Person else 10609.0): l.append(n)		# nobody can be spoken to from further away than that, and there are many of them
		q = { "many": many, "at": p, "until": now + 8, "list": l }; _round[h.player] = q
	return q.list


func use(h: Human = null) -> void:
	if h == null: h = human
	var it: Node3D = _usable.get(h.player); if it is Zipline: it.board(h)
	elif it is MuseHelicopter:
		if h.helicopter == it:
			if it.phase in [MuseHelicopter.Phase.PARKED,MuseHelicopter.Phase.TOUCHDOWN,MuseHelicopter.Phase.SPOOL]: it.release_actor(h)
		else: it.use(h)
	elif it is Human and it == h and _dreaming: pass
	elif it is Human and it == h and h.state == Human.NAP: h.get_up()
	elif it is Human and it == h: h.hop_off()
	elif it is Human: h.hop_on(it)
	elif it == self: ui.wardrobe(h.player)
	elif is_instance_valid(it): it.use(h)


func area_at(p: Vector3) -> Dictionary:
	if drains and drains.holds(p): return { "id": "drains", "name": "Lower Nibbling" }
	if deep and deep.holds(p) or Unplace.holds(p): return {}			# whoever is in there is told in their own part of the picture
	for a: Dictionary in Data.areas:
		var d: Array = a.at
		match a.shape:
			"box": if p.x > d[0] and p.x < d[2] and p.z > d[1] and p.z < d[3] and p.y < float(a.get("top", 4.0)): return a
			"circle": if Vector2(p.x - d[0], p.z - d[1]).length() < d[2]: return a
			"poly": if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), PackedVector2Array(d.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1])))): return a
	return {}


func _find_area(dt: float) -> void:
	if human.state == Human.PREY: return		# flying past is not a visit
	var a := area_at(human.global_position); if a.is_empty() or a.id == area: _area_new = ""; return
	if a.id != _area_new: _area_new = a.id; _area_for = 0.0
	_area_for += dt
	if _area_for > 0.6: area = a.id; if not Save.state.areas.has(area): Save.state.areas.append(area); Save.touch()
	if area == a.id: Bus.area_entered.emit(a.id, a.name)
