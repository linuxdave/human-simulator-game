extends "res://tests/v23_save.gd"
## A game of 0.23.0 goes on in New Nibbling. The city is another one, and what the two of them have done in it is not. On the path the game itself takes, so like the two before it this runs in a test build only, and without --test-save:
##   --part prepare	puts the games of 0.22.0 and 0.23.0 there. The second is what 0.23.0 has written itself, with more of the city in it, see _more()
##   --part play		the first start: everything is there and nothing that was not, nobody stands in a wall, and the first jobs of New Nibbling make their own entry
##   --part again		the second one: goes on from its own file. Both finish what they had begun in 0.23.0, and a job of New Nibbling, and get each thing once
## Afterwards, in a checkout of 0.23.0 with the same folder: tests/v23_save.tscn -- --from 0.23.0 --part back
const Town := preload("res://tests/city_v24/town.gd")


func _older() -> String: return "0.23.0"
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var space := str(ProjectSettings.get_setting("application/config/custom_user_dir_name")); if not space.ends_with("QA") or a.has("--test-save"): print("V24_SAVE refuses: '%s' is not a test build, or --test-save is on" % space); get_tree().quit(2); return
	await call("part_" + (a[a.find("--part") + 1] if a.has("--part") else "prepare")); print("V24_SAVE_RESULT %d/%d" % [total - failed, total]); get_tree().quit(1 if failed else 0)
func check(ok: bool, label: String, detail: Variant = "") -> void:
	total += 1; if not ok: failed += 1
	print("V24_SAVE %s %s%s" % ["PASS" if ok else "FAIL", label, "  (%s)" % str(detail).left(900) if str(detail) != "" else ""])


func part_prepare() -> void:
	check(not DirAccess.dir_exists_absolute("user://saves"), "there are no saves in this folder yet"); if failed: return
	write("user://saves/0.22.0/game.json", FileAccess.get_file_as_string("res://tests/fixtures/saves/0.22.0.json")); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/0.23.0.json")); _more(d)
	write("user://saves/0.23.0/game.json", text(d)); check(not d.has("nibbling") and d.has("landfill") and d.size() >= 27, "0.23.0 knew nothing of New Nibbling's jobs", "%d things" % d.size()); part_note()
## What the two of them have done in the city by now: player 1 has the pilot's cap and four of the six stars, player 2 the scout's cap and three of the five letters, and each wears what they have won there. Both presents stand on the lawn.
## And player 1 stopped playing in the middle of a street that is not there any more: the spot of the old city that lies furthest behind the house fronts of the new one.
func _more(d: Dictionary) -> void:
	d.muse_city = { "progress": { "0": { "landing_school": 0.0, "scavenger": 4.0 }, "1": { "air_mail": 3.0, "scavenger": 0.0 } }, "unlocks": { "0": ["Cap - Rotor Rookie"], "1": ["Cap - Skyline Scout"] }, "active": { "0": "scavenger", "1": "air_mail" } }
	for id: String in ["hat_city_rotor", "hat_city_scout"]: if not d.items.has(id): d.items.append(id)
	var full := { "city_landing": 3.0, "city_scout": 6.0 }
	for id: String in full:
		d.missions[id] = { "done": true, "count": full[id], "best": 0.0 }; if not d.home.given.has(id): d.home.given.append(id)
	d.missions["city_mail"] = { "done": false, "count": 3.0, "best": 0.0 }; d.outfit.hat = "hat_city_rotor"; d.outfit2.hat = "hat_city_scout"
	var best := Vector3.ZERO; for p in Town.old_spots(): if p.y < 4.0 and MuseCityConfig.shore(p) > 0.0 and DressPark.inside(p.x, p.z) < 0.45 and (best == Vector3.ZERO or MuseCityConfig.wall(p) > MuseCityConfig.wall(best)): best = p
	check(MuseCityConfig.wall(best) > 3.0, "player 1 left off in the middle of a street of the old city, where there are houses now", "%s, %.1f m behind their fronts" % [Town.round_(best), MuseCityConfig.wall(best)]); d.at = [best.x, best.y, best.z, 1.0]


func _presents() -> Dictionary:
	var n := {}; for p in main.world.props.get_children(): if p is Prop and String(p.uid).begins_with("gift:"): var id := String(p.uid).trim_prefix("gift:"); n[id] = int(n.get(id, 0)) + 1
	return n
## Everything once: things in the wardrobe, presents on the lawn. And who has won what in the city.
func _each_once(when: String, more_items: Array, more_gifts: Array) -> void:
	var s: Dictionary = Save.state; var was := _old(); var want: Array = was.home.given + more_gifts; var lawn := _presents()
	var twice: Array = s.items.filter(func(i: String) -> bool: return s.items.count(i) > 1) + s.home.given.filter(func(i: String) -> bool: return s.home.given.count(i) > 1); var new: Array = s.items.filter(func(i: String) -> bool: return not was.items.has(i)); new.sort(); var due := more_items.duplicate(); due.sort()
	check(twice.is_empty() and new == due and missing(was.items, s.items).is_empty(), "%s everything they had is in the wardrobe once%s" % [when, "" if due.is_empty() else ", and so is what they have just won"], twice if twice else new)
	check(want.all(func(id: String) -> bool: return s.home.given.has(id) and lawn.get(id, 0) == 1) and s.home.given.size() == want.size() and lawn.size() == want.size(), "%s and every present is there once" % when, lawn)
func _heads(one: String, two: String, when: String) -> void:
	var on := func(h: Human, id: String) -> bool: return h.outfit().hat == id and h.rig.worn.get("hat", []).size() > 0
	check(on.call(main.human, one) and on.call(main.duo.guest, two), "%s player 1 wears %s and player 2 %s" % [when, Data.items[one].name, Data.items[two].name], [main.human.outfit().hat, main.duo.guest.outfit().hat])


func part_play() -> void:
	var was := _old(); var now := Save.state.duplicate(true)
	check(Save.folder == "user://saves/" + ours and _newer(ours, older) and Save.notice == "" and not DirAccess.dir_exists_absolute(Save.folder), "%s goes on from %s, and nothing is written while it loads" % [ours, older], Save.folder)
	var other := _between(was, now); check(other.is_empty() and not now.has("nibbling"), "everything is there, and nothing that was not", other if other else "%d things" % was.size())
	await _start(); main.duo.start(); for i in 30: await get_tree().physics_frame
	main.duo.stay = true; var h := main.human; var g := main.duo.guest; var at := Vector3(was.at[0], was.at[1], was.at[2]); var p := h.global_position; var off := Vector2(p.x - at.x, p.z - at.z).length()
	check(MuseCityConfig.wall(at) > 3.0 and MuseCityConfig.wall(p) < 0.35 and MuseCityConfig.shore(p) > 0.0 and h.is_on_floor() and h.state == Human.WALK and off < 65.0, "where player 1 left off there are houses now, and they stand in the street nearby", "%s -> %s, %.0f m" % [Town.round_(at), Town.round_(p), off])
	check(h.way_out.has_one(p) and g.way_out.has_one(g.global_position) and MuseCityConfig.wall(g.global_position) < 0.35, "from there both of them can go wherever they like", "player 2 at %s" % Town.round_(g.global_position)); _heads("hat_city_rotor", "hat_city_scout", "after loading"); _each_once("after loading", [], [])
	var m := main.muse_city.missions; var city: Dictionary = JSON.parse_string(JSON.stringify(m.save_data())); check(_between({ "c": was.muse_city }, { "c": city }).is_empty(), "the city knows how far each of them is, and which mission they are at", city)
	for who in 2:
		var t: Dictionary = m.current_target.get(who, {}); var pos: Vector3 = t.get("pos", Vector3.INF); check(pos.is_finite() and MuseCityConfig.shore(pos) > -1.0 and not Town.floor_at(main.get_world_3d().direct_space_state, pos, 1.5, 6.0).is_empty(), "player %d is shown a place in the new city that is really there" % (who + 1), t)
	var j := main.landfill.jobs; check(j.won(0, "feed") and j.has(0, "gate") and j.count(0, "plunge") == 1 and not j.won(1, "feed") and j.count(1, "sort") == 3 and j.doing(1) == "sort", "the landfill knows what each of them has done as well", was.landfill)
	var gone := []; for uid: String in was.home.things: var a: Array = was.home.things[uid]; if not main.world.props.get_children().any(func(q: Node) -> bool: return q is Prop and q.uid == uid and q.kind == a[0] and q.global_position.distance_to(Vector3(a[1], a[2], a[3])) < 0.6): gone.append([uid, a])
	check(gone.is_empty() and was.home.things.size() > 0 and Save.state.home.wall == was.home.wall and Save.state.home.get("palette") == was.home.get("palette"), "the house is furnished as they left it, in its colours", gone if gone else was.home.things.keys())
	var n := main.muse_city.fun.jobs; check(NibbleJobs.NEED.keys().all(func(k: String) -> bool: return n.count(0, k) == 0 and n.count(1, k) == 0 and not n.won(0, k) and not n.won(1, k)), "all of New Nibbling's own jobs begin at nothing")
	var tales: Array = main.muse_city.fun.plan.spots.keys().filter(func(k: String) -> bool: return k.begins_with("tale_")); n.start(h, "tales"); n.tale(h, tales[0], "A story"); n.start(g, "cheese"); n.cheese(g); n.cheese(g); for i in 300: await get_tree().physics_frame
	check(Save.store(), "the first save of this version"); var own := _own(); check(own.get("nibbling", {}).get("0", {}).get("have", {}).get("tales") == [tales[0]] and int(own.nibbling["1"].have.cheese) == 2 and own.nibbling["0"].won.is_empty(), "it has an entry for them, for each of the two", own.get("nibbling"))
	var lost := _lost(was, own); check(lost.is_empty() and Save._whole(own, true), "and everything 0.23.0 knew", lost if lost else "%d things" % was.size()); _as_they_were("after playing")


func part_again() -> void:
	var was := _old(); var file_ := _own(); check(Save.folder == "user://saves/" + ours and Save.notice == "" and _between(file_, Save.state).is_empty(), "the next start goes on from the file of %s, with everything in it" % ours)
	await _start(); main.duo.start(); for i in 30: await get_tree().physics_frame
	main.duo.stay = true; var h := main.human; var g := main.duo.guest; var fun := main.muse_city.fun; var n := fun.jobs; var m := main.muse_city.missions; check(n.count(0, "tales") == 1 and n.count(1, "cheese") == 2 and n.doing(0) == "tales" and n.doing(1) == "cheese" and n.count(1, "tales") == 0, "with what both of them had begun in New Nibbling"); _each_once("after loading again", [], [])
	for i in 2: m._advance(0)
	for i in 60: await get_tree().physics_frame
	check(m.unlocks[0] == ["Cap - Rotor Rookie", "Cap - Skyline Scout"] and m.done_so_far(0, "scavenger") == 0 and not m.active_mission.has(0), "two more stars, and player 1 has all six"); _heads("hat_city_rotor", "hat_city_scout", "since the scout's cap was there already,"); _each_once("then", [], [])
	for i in 2: m._advance(1)
	for i in 60: await get_tree().physics_frame
	check(m.unlocks[1] == ["Cap - Skyline Scout", "Jacket - Air Mail"] and Save.state.missions.city_mail.done and Save.state.outfit2.top == "top_city_mail" and Save.state.outfit.top == was.outfit.top, "two more letters, and player 2 has the jacket on, and player 1 their own"); _each_once("then", ["top_city_mail"], ["city_mail"])
	for i in 6: n.cheese(g)
	for i in 60: await get_tree().physics_frame
	check(n.won(1, "cheese") and not n.won(0, "cheese"), "six more cheeses, and player 2 has won the big slice"); _heads("hat_city_rotor", "hat_cheese", "then")
	for k: String in fun.plan.spots: if k.begins_with("tale_") and n.count(0, "tales") < NibbleJobs.NEED.tales: n.tale(h, k, "A story")
	for i in 60: await get_tree().physics_frame
	check(n.won(0, "tales") and not n.won(1, "tales") and n.count(0, "tales") == 12, "eleven more stories, and player 1 has won the bright idea"); _heads("hat_story", "hat_cheese", "then"); _each_once("then", ["top_city_mail", "hat_cheese", "hat_story"], ["city_mail", "nib_cheese", "nib_tales"])
	check(Save.store(), "it can be saved"); var own := _own(); var lost := _lost(was, own).filter(func(q: Array) -> bool: return not q[0] in ["/outfit/hat", "/outfit2/hat", "/outfit2/top"] and not String(q[0]).begins_with("/muse_city/active") and not String(q[0]).begins_with("/muse_city/progress") and not String(q[0]).begins_with("/missions/city_mail/"))
	check(lost.is_empty() and own.missions.city_mail.done and own.nibbling["0"].won == ["tales"] and own.nibbling["1"].won == ["cheese"] and _between({ "l": was.landfill }, { "l": own.landfill }).is_empty(), "with everything 0.23.0 knew, and the landfill as it was", lost); _as_they_were("after two starts")
