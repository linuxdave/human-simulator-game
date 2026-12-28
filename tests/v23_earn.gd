extends "res://tests/landfill/jobs.gd"
## Plays a game of 0.22.0 until there is a prize from the landfill in it, so that tests/v23_save.gd has something real to carry over. It runs in a checkout of 0.22.0 whose save folder belongs to a test build, and refuses anywhere else.
## First tests/v22_save.tscn -- --part prepare (a game from 0.21.1 comes along), then this. What it leaves in saves/0.22.0/game.json is also the fixture tests/fixtures/saves/0.22.0.json.
##   Player 1 throws ten poops into the Muncher with the tongue, and wears the crown for it. Then they find one golden plunger.
##   Player 2 throws three things into the right skips, and finds nothing.
##   On the way the counters begin that no game has from the start: a ride, a snowball, a tug by the other one, somebody bowled over, somebody hit with snow, a parcel.
var bad := 0
var all := 0


func expect(ok: bool, label: String, detail: Variant = "") -> void: all += 1; bad += int(not ok); super(ok, label, detail)


func _ready() -> void:
	tag = "EARN"; var space := str(ProjectSettings.get_setting("application/config/custom_user_dir_name")); var mine := str(ProjectSettings.get_setting("application/config/version"))
	if not space.ends_with("QA") or flag("--test-save") or mine != "0.22.0": print("EARN refuses: this is %s in '%s'" % [mine, space]); get_tree().quit(2); return
	expect(Save.folder == "user://saves/0.22.0" and not DirAccess.dir_exists_absolute(Save.folder) and Save.has("hat_from_the_future") and not Save.state.has("landfill"), "0.22.0 goes on from 0.21.1, and nobody has been to the landfill")
	var s: Dictionary = Save.state.settings; var was := s.duplicate(); s.merge({ "fullscreen": false, "snow": "off", "deep": "asleep", "giant_ocean": "asleep", "giant_forest": "asleep", "mood": "morning" }, true); Quality.hold = true
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); add_child(main)
	while not main.ready_to_play: await get_tree().process_frame
	main.play(); await ticks(120); land = main.landfill; main.duo.start(); await ticks(30); main.duo.stay = true
	await _first(); await _second(); await _counters()
	await place(main.human, land.works.spot("hopper") * Vector3(0, 0.3, 7.0), 0.0); await ticks(720)		# the game writes down by itself where one stands
	s.merge(was, true); get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)		# and saves when the window is closed
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://saves/0.22.0/game.json"))
	expect(d.landfill["0"].won == ["feed"] and d.landfill["0"].have.plunge == ["gate"] and d.landfill["1"].won == [] and int(d.landfill["1"].have.sort) == 3 and d.items.count("hat_dookie") == 1 and d.home.given.count("dump_feed") == 1, "all of it is in the file", d.landfill)
	print("EARN_RESULT %d/%d" % [all - bad, all]); get_tree().quit(1 if bad else 0)


func _first() -> void:
	var h := main.human; var j := land.jobs; await place(h, Vector3(-414.4, 3.6, -156.4), -PI / 2.0); await press(h); expect(j.doing(0) == "feed", "player 1 starts to feed the Muncher"); var hop := land.works.spot("hopper"); var tries := 0
	while not j.won(0, "feed") and tries < 45:
		var best: Prop = null; for p in land.loose.all: if p.kind == "dookie" and not land.loose.out(p) and (best == null or p.global_position.distance_to(h.global_position) < best.global_position.distance_to(h.global_position)): best = p
		tries += 1; if best: await throw(h, best, hop.origin, hop * Vector3(0, 0.0, 3.6))
		else: await ticks(240)
	await ticks(60); expect(j.won(0, "feed") and Save.state.items.count("hat_dookie") == 1 and Save.state.outfit.hat == "hat_dookie" and Save.state.outfit2.hat == "hat_pilot", "ten poops, thrown with the tongue, and the crown is on player 1's head", "%d throws" % tries)
	expect(Save.state.home.given.count("dump_feed") == 1 and Save.state.missions.dump_feed.done, "and a present stands in front of the house")
	await place(h, Vector3(-394.0, 3.6, -217.0), PI / 2.0); await press(h); await to(h, land.works.spot("stand", 0).origin, 1.6); await ticks(20); expect(j.has(0, "gate") and j.count(0, "plunge") == 1, "player 1 finds one golden plunger")


func _second() -> void:
	var g := main.duo.guest; var j := land.jobs; await place(g, Vector3(-374.6, 3.6, -177.2), PI); await press(g); expect(j.doing(1) == "sort", "player 2 starts to sort"); var skip := {}; for q in land.toys._in_skip: skip[q.takes] = q.at
	var tries := 0
	for p in land.loose.all:
		var what := DumpLoose.sort(p); if what == "" or j.count(1, "sort") >= 3 or tries >= 24: continue
		var t: Transform3D = skip[what]; var had := j.count(1, "sort"); for i in 3: tries += 1; await throw(g, p, t.origin + Vector3(0, 1.0, 0.6), t.origin + Vector3(0, 0, 5.6)); if j.count(1, "sort") > had: break
	expect(j.count(1, "sort") == 3 and j.count(0, "sort") == 0 and j.count(1, "plunge") == 0 and j._won[1].is_empty(), "three things in the right skips, and only for player 2", "%d throws" % tries)


## Each by what the game itself does then. What the tongue and the button can do here is done with them.
func _counters() -> void:
	var h := main.human; var g := main.duo.guest; var st: Dictionary = Save.state.stats
	await place(h, Vector3(-400.0, 3.6, -212.0), 0.0); await place(g, Vector3(-400.0, 3.6, -208.6), PI); g.heading = PI; g.puppet = {"aim": h.lick_point(Vector3.ZERO), "tongue": 2}; await ticks(4); g.puppet = {"aim": h.lick_point(Vector3.ZERO), "tongue": 1}; await until(func() -> bool: return int(st.get("pulled", 0)) > 0, 90); still(g); await ticks(240); expect(int(st.get("pulled", 0)) == 1, "a tug by the other one", st.get("pulled", 0))
	var tame := get_tree().get_nodes_in_group("usable").filter(func(n: Node) -> bool: return n.has_method("mount") and n.has_method("can_use")); expect(tame.size() > 0, "there are animals to ride", tame.size())
	for b: Node3D in tame:
		await place(h, b.global_position + Vector3(1.5, 0.6, 0), PI / 2.0); await press(h); if h.mount: break
	expect(h.mount != null and int(st.get("riding", 0)) == 1, "a ride", st.get("riding", 0)); await ticks(120); if h.mount: await press(h)
	await ticks(60); Save.state.settings.snow = "on"; Bus.settings_changed.emit(); await ticks(10); await place(h, Vector3(72, main.world.terrain.height_at(72, 84) + 0.4, 84), 0.0); await ticks(30)
	for i in 4: h.puppet = {"move": Vector3.ZERO, "aim": h.mouth() + h.facing() * 2.0 + Vector3.DOWN * 1.2}; await ticks(4); h.puppet["tongue"] = 2; await ticks(3); h.puppet["tongue"] = 1; await ticks(40); h.puppet = {"move": Vector3.ZERO, "aim": h.mouth() + h.facing() * 6.0 + Vector3.UP}; await ticks(90)
	Save.state.settings.snow = "off"; Bus.settings_changed.emit(); await ticks(10); still(h); expect(int(st.get("snowballs", 0)) == 4, "four snowballs", st.get("snowballs", 0))
	var folk := main.find_children("*", "Person", true, false).filter(func(p: Person) -> bool: return p.visible and p.state not in [Person.FLY, Person.RISE, Person.ASLEEP]); expect(folk.size() > 3, "there are people about", folk.size())
	(folk[0] as Person).bowl(Vector3(6, 0, 0)); (folk[1] as Person).bowl(Vector3(0, 0, 6)); (folk[2] as Person).snowed(h); await ticks(60); expect(int(st.get("bowled", 0)) == 2 and int(st.get("snowed", 0)) == 1, "two bowled over, one hit with snow", [st.get("bowled", 0), st.get("snowed", 0)])
	st["post"] = int(st.get("post", 0)) + 1		# as _hand_over() of the parcel round does it
