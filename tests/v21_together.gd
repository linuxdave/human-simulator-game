extends "res://tests/adaptive_music.gd"
## City and soundtrack together, by playing: over the bridge, up and down in a lift, on the roofs, in cars and helicopters, one at home and one in the city, and starting again from a save up there.
## It listens with the tools of the music's own test and moves about with those of the city's own test. No picture and no loudspeaker is needed, and the real save is never touched.
##   Godot --headless --fixed-fps 60 --path . res://tests/v21_together.tscn -- --test-save [--part again,map,road,lift,air,two]
## Without --part all of them run, one after the other. Two of these at the same time need two different HOME folders.

class City extends "res://tests/v21_city.gd":
	func _ready() -> void: pass
const Town := preload("res://tests/city_v24/town.gd")
var city: City
var trail: Array[float] = []		# how much of the arrangement has been asked for since begin_trail(), one after the other
var _following := false


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if not a.has("--test-save"): print("Run with --test-save, so that the real save is left alone."); get_tree().quit(2); return
	process_mode = PROCESS_MODE_ALWAYS; Save.state = Save.fresh(); var s: Dictionary = Save.state.settings; s.mood = "morning"; s.snow = "off"; s.giant_ocean = "asleep"; s.giant_forest = "asleep"; Save.state.stats.seconds = 100.0; Quality.hold = true
	for part: String in (a[a.find("--part") + 1] if a.has("--part") else "again,map,road,lift,air,two").split(","):
		await call("part_" + part); Controls.pretend = []; main.queue_free(); city.queue_free(); main = null; await ticks(6)
	print("V21_TOGETHER_RESULT %d/%d %s" % [checks - failures.size(), checks, failures]); get_tree().quit(0 if failures.is_empty() else 1)


func _process(dt: float) -> void:
	super(dt); if _following and (trail.is_empty() or not is_equal_approx(trail[-1], Music._asked.arrangement)): trail.append(Music._asked.arrangement)
func arrive(start := true) -> void: await world(start); it = Music.a; tune = it.stream; city = City.new(); add_child(city); city.main = main
func begin_trail() -> void: begin_look(); trail = []; _following = true
func area(p: Vector3) -> String: return main.area_at(p).get("id", "")
func mix(id: String) -> float: return Data.music.mix.areas.get(id, -1.0)
func like(id: String) -> bool: return mix(id) > 0.0 and sounds(mix(id), 0.0)


# ---- starting again from up there --------------------------------------------------------------------------------------------
## The game is closed on a roof of the city and started again; and once more for somebody who had stopped in the water.
func part_again() -> void:
	Save.state.at = [-640.0, 90.0, -520.0, 1.0]; await arrive(false); var e: MuseElevator = main.muse_city.gen.elevators[11]; var roof := e.roof_pos + Vector3.UP * 0.35; main.queue_free(); city.queue_free(); await ticks(6)
	Save.state.at = [roof.x, roof.y, roof.z, 0.0]; seek(0.0); await arrive(false); await until(full, 6.0)		# this test has wound it back to the beginning by hand, so it may still be on its way there
	check(main.conductor != null and main.conductor.main == main and main.muse_city != null, "the city and the conductor are both there"); check(not main.playing and same() and full() and it.get_playback_position() < 17.0, "title: the opening is sung as it was recorded (%s)" % now())
	look(); seek(17.2); await secs(4.6); check(sounds(mix("headland"), 0.0) and same(), "title: then she goes, " + now()); main.play(); h.puppet = { "move": Vector3.ZERO }; await secs(5.0)
	check(h.global_position.distance_to(roof) < 1.0 and h.is_on_floor() and area(h.global_position) == "muse_city", "goes on where they stood, on the roof (%.0f m up)" % h.global_position.y); check(like("muse_city"), "and hears what belongs to the city: " + now()); smooth("from the title on to a roof")
	Save.state.at = [-580.0, -2.4, -286.0, 0.0]; main.queue_free(); city.queue_free(); await ticks(6); await arrive(); await secs(5.0)
	check(city.dry(h) and h.state == Human.WALK and area(h.global_position) == "muse_city" and like("muse_city"), "who stopped in the water beside the quay starts on dry land: " + now()); check(same() and Music.starts == 1, "and all this was one song"); Save.state.at = []


# ---- the map -----------------------------------------------------------------------------------------------------------------
func part_map() -> void:
	await arrive(); var gen := main.muse_city.gen; var ids: Array = Data.areas.map(func(x: Dictionary) -> String: return x.id); var list: Dictionary = Data.music.mix.areas
	var plain := ["sewage", "landfill"]		# since 0.22.0. The music was to stay as it is, so nothing was written into data/music.json for them: they sound like any place that is not in the list
	check(ids.all(func(id: String) -> bool: return list.has(id) != plain.has(id)) and list.keys().all(func(id: String) -> bool: return ids.has(id)) and plain.all(func(id: String) -> bool: return ids.has(id) and Music.everyday(id) == float(Data.music.mix.elsewhere)), "every place on the map but the two on the landfill has a mix of its own, and every mix a place (%d)" % ids.size())
	check(mix("seafront") < mix("city_bridge") and mix("city_bridge") < mix("muse_city"), "seafront %.2f, bridge %.2f, city %.2f: a little more from one to the next" % [mix("seafront"), mix("city_bridge"), mix("muse_city")])
	for side: float in [-1.0, 0.0, 1.0]:
		var way: Array[String] = []
		for i in MuseBridge.PATH.size() - 1: for k in 24:
			var a := MuseBridge.edge(i, signf(side), 3.0) if side else (MuseBridge.edge(i, -1.0) + MuseBridge.edge(i, 1.0)) * 0.5; var b := MuseBridge.edge(i + 1, signf(side), 3.0) if side else (MuseBridge.edge(i + 1, -1.0) + MuseBridge.edge(i + 1, 1.0)) * 0.5
			var id := area(a.lerp(b, k / 24.0) + Vector3.UP); if way.is_empty() or way[-1] != id: way.append(id)
		if side < 0.0 and way[0] == "hills": way.remove_at(0); check(area(MuseBridge.edge(0, -1.0, 3.0) + Vector3(0, 1, -2.0)) == "city_bridge", "on the left the woods end where the roadway begins")
		check(way == (["city_bridge", "muse_city"] if side < 0.0 else ["seafront", "city_bridge", "muse_city"] as Array[String]), "along the bridge, %s: %s" % ["in the middle" if side == 0.0 else "on the left" if side < 0.0 else "on the right", ", ".join(way)])
	var odd := []
	for e: MuseElevator in gen.elevators: for p: Vector3 in [e._street_exit, e._ground.lerp(e._top, 0.5), e._roof_exit, e.roof_pos + Vector3.UP * 0.3, e.roof_pos + Vector3.UP * 12.0]: if area(p) != "muse_city": odd.append([e.building_name, p])
	check(odd.is_empty() and gen.elevators.size() == 16, "all sixteen lifts from the street to the roof, and a hop above it, are in the city %s" % str(odd)); odd = []; var high := 0.0
	for pad: Dictionary in gen.helipads: high = maxf(high, pad.pos.y); if area(pad.pos + Vector3.UP) != ("seafront" if pad.name == "Old Town" else "muse_city"): odd.append(pad.name)
	check(odd.is_empty(), "so are its %d landing pads, the highest %.0f m up; the one in the old town belongs to the seafront %s" % [gen.helipads.size() - 1, high, str(odd)])
	var c := MuseCityConfig.CENTER; check(area(Vector3(c.x, 30.0, MuseCityConfig.FROM.y - 60.0)) != "muse_city" and area(Vector3(560, 3, 60)) == "mooring" and area(Vector3(96.8, 14.0, 50.6)) == "headland" and area(Vector3(700, 1, -300)) == "sea", "and nothing else has moved into it")


# ---- the bridge --------------------------------------------------------------------------------------------------------------
func part_road() -> void:
	await arrive(); var c := MuseCityConfig.CENTER; var n := MuseBridge.PATH.size(); await stand(h, (MuseBridge.edge(5, -1.0) + MuseBridge.edge(5, 1.0)) * 0.5 + Vector3.UP * 0.3); await secs(7.2); check(area(h.global_position) == "city_bridge" and h.is_on_floor() and like("city_bridge"), "on foot in the middle of the bridge: " + now())
	await city.quiet_bridge(); var car: MuseRoadCar = city.car_at(MuseBridge.PATH[-1]); await city.sit(h, car); await city.set_down(car, Vector3(28.4, 0.5, -57.0), 0.0); await secs(7.2); check(h.city_car == car and like("seafront"), "at the wheel, where the promenade ends: " + now())
	var out: Array[Vector2] = [Vector2(28.4, -57.0)]; for i in n - 1: var e := MuseBridge.edge(i, 1.0, 3.0); out.append(Vector2(e.x, e.z))
	out.append_array(Town.into_town(60.0)); begin_trail(); var r := await city.drive(h, car, out); await secs(5.0); check(r.there and like("muse_city"), "drives over into the city: " + now())
	check(trail == ([mix("seafront"), mix("city_bridge"), mix("muse_city")] as Array[float]), "one step on the bridge and one in the city, nothing in between %s" % str(trail)); smooth("driving over the bridge")
	var home: Array[Vector2] = Town.out_of_town(40.0); var d := (home[1] - home[0]).normalized(); for i in range(n - 2, -1, -1): var e := MuseBridge.edge(i, -1.0, 3.0); home.append(Vector2(e.x, e.z))
	home.append(Vector2(26.0, -57.0)); await city.set_down(car, Vector3(home[0].x, 3.45, home[0].y), atan2(-d.x, -d.y)); await secs(3.0); begin_trail(); r = await city.drive(h, car, home); await secs(7.2)		# two and a half seconds until a place counts, and four for the change
	check(r.there and trail == ([mix("muse_city"), mix("city_bridge"), mix("seafront")] as Array[float]) and like("seafront"), "and back the same way %s" % str(trail)); smooth("driving home")
	# over the rail and into the water beside the bridge, and up again by the steps
	begin_trail(); await city.place(h, (MuseBridge.edge(5, -1.0) + MuseBridge.edge(5, 1.0)) * 0.5 + Vector3.UP * 0.3); await secs(7.0); var from := MuseBridge.edge(6, 1.0) + (MuseBridge.edge(6, 1.0) - MuseBridge.edge(6, -1.0)).normalized() * 7.0; h.put(Vector3(from.x, 1.0, from.z), 0.0); h.puppet = { "move": Vector3.ZERO }
	check(await until(func() -> bool: return h.state == Human.SWIM, 6.0), "in the water beside the bridge"); var way := await city.ashore(h, h.global_position); await secs(7.2); check(way == "" and city.dry(h) and like(area(h.global_position)), "up the steps again%s: %s" % [" (" + way + ")" if way else "", now()]); smooth("a swim beside the bridge")


# ---- a lift and a roof -------------------------------------------------------------------------------------------------------
func part_lift() -> void:
	await arrive(); var e: MuseElevator = main.muse_city.gen.elevators[4]; await city.lift_at(e, false); await city.place(h, e._street_exit + Vector3.UP * 0.2, PI); await secs(7.2); check(like("muse_city"), "in the street: " + now())
	begin_trail(); var up := await city.board(h, e, false); await until(func() -> bool: return h.city_lift == null, 40.0); var gap := await city.walk(h, e.roof_pos, 900); await secs(6.0)
	check(up and gap < 0.6 and city.dry(h) and h.global_position.y > 60.0 and like("muse_city"), "up in a lift and out on the roof, %.0f m above the street: %s" % [h.global_position.y - e._ground.y, now()]); check(trail.size() == 1 and steps.arrangement == 0.0 and steps.opera == 0.0, "nothing stirs on the way: a roof is as much the city as the street"); smooth("up in a lift")
	begin_look(); await city.walk(h, e._roof_exit, 900); var down := await city.board(h, e, true); await until(func() -> bool: return h.city_lift == null, 40.0); await secs(4.0); check(down and h.global_position.y < e._ground.y + 1.0 and like("muse_city") and steps.arrangement == 0.0, "nor on the way down"); smooth("down again")


# ---- in the air --------------------------------------------------------------------------------------------------------------
func part_air() -> void:
	await arrive(); var craft: MuseHelicopter = main.muse_city.helis[2]; await city.place(h, craft.global_position + Vector3(-2.6, 0.5, 0)); await secs(7.2); check(like("muse_city"), "beside the helicopter in the east: " + now())
	begin_trail(); check(use(h, craft) and h.helicopter == craft, "gets in"); var t := await until_so(full, 9.0); check(t > 3.0 and t < 5.6, "the whole band and the singer, %.1f s later" % t); var pad: Dictionary = main.muse_city.gen.helipads.filter(func(d: Dictionary) -> bool: return d.name == "Tower4")[0]
	var there := await city.fly(h, craft, pad.pos); check(there and full(), "all the way to the roof of Tower4: " + now()); await secs(0.5); city.press(h); await secs(9.0)
	check(h.helicopter == null and h.is_on_floor() and h.global_position.y > pad.pos.y - 1.0 and area(h.global_position) == "muse_city" and like("muse_city"), "out on the roof she stops, and it is the city's again: " + now()); check(trail == ([mix("muse_city"), 1.0, mix("muse_city")] as Array[float]), "and nothing else in between %s" % str(trail)); smooth("from the pier on to a roof"); craft.respawn()


# ---- two players -------------------------------------------------------------------------------------------------------------
func part_two() -> void:
	await arrive(); var c := MuseCityConfig.CENTER; main.duo.start(); g = main.duo.guest; await city.place(h, Vector3(c.x + 50, 3.8, c.z + 30)); await city.place(g, Vector3(c.x + 44, 3.8, c.z + 34)); await secs(7.2); check(main.conductor.minds.size() == 2 and like("muse_city"), "both in the city: " + now())
	begin_trail(); await city.goes_home("Blue"); await secs(8.0); check(city.at_home(h) and area(g.global_position) == "muse_city" and like("muse_city") and trail.size() == 1, "the first one goes home, the second one stays: the city still counts, and nothing stirs"); smooth("one goes home")
	var e: MuseElevator = main.muse_city.gen.elevators[2]; await city.lift_at(e, false); await city.place(g, e._street_exit + Vector3.UP * 0.2, PI); await secs(3.0); begin_trail(); var lift := await city.board(g, e, false); await until(func() -> bool: return e.phase == MuseElevator.Phase.TRAVEL, 10.0); var s := main.ship; await stand(h, s.gangway(0)); check(use(h, s) and h.ship == s and lift and g.city_lift == e, "one takes the wheel of the ship while the other one is in a lift")
	await until(func() -> bool: return g.city_lift == null, 40.0); await secs(5.0); check(full() and city.dry(g) and g.global_position.y > e.roof_pos.y - 1.0, "the singer is there for both, on the roof too"); s._leave_helm(true); await until(func() -> bool: return h.ship == null, 4.0); await secs(8.0); check(like("muse_city") and trail == ([mix("muse_city"), 1.0, mix("muse_city")] as Array[float]), "off the ship: the city's again %s" % str(trail)); smooth("ship and lift")
	begin_trail(); await city.goes_home("Orange"); await secs(8.0); check(city.at_home(g) and trail[-1] <= mix("seafront") + 0.001 and still(), "the second one goes home as well: only now it gets quieter %s" % str(trail)); smooth("both have left the city")
	# a gamepad drops out in the city: the game waits, the song does not
	Controls.pretend = [0, 1]; main.duo.stop(); main.duo.start(); g = main.duo.guest; await ticks(10); h.puppet = {}; g.puppet = {}; await city.pad_press(0, JOY_BUTTON_RIGHT_STICK); await city.pad_press(1, JOY_BUTTON_RIGHT_STICK); begin_look(); var p := it.get_playback_position(); await city.plug(1, false); var paused := get_tree().paused; await real(0.6)
	check(paused and get_tree().paused and it.playing and it.get_playback_position() > p + 0.3, "a gamepad drops out: the game waits, the song goes on"); await city.plug(1, true); await city.ready_button(); main.ui.close(); await secs(1.0); check(not get_tree().paused and same(), "and on it goes"); smooth("a gamepad that drops out"); Controls.pretend = []
