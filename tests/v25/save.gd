extends "res://tests/v24_save.gd"
## A game that 0.24.0 has written itself goes on in this version, on the path the game itself takes: nothing is missing, then player 1 goes through the door in the woods, and the game is closed in there. Like the ones before it this runs in a test build only, and without --test-save.
## First, in a checkout of 0.24.0 with a save folder that ends with QA: tests/v24_save.tscn -- --part prepare, then --part play and --part again. Then here, with the same folder:
##   --part note		what is there before this version has ever run
##   --part play		the first start, and into The Unplace
##   --part again		the second one: beside the door, with everything they had
## Afterwards in 0.24.0 once more: tests/v23_save.tscn -- --from 0.24.0 --part back

func _older() -> String: return "0.24.0"
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var space := str(ProjectSettings.get_setting("application/config/custom_user_dir_name")); if not space.ends_with("QA") or a.has("--test-save"): print("V25_SAVE refuses: '%s' is not a test build, or --test-save is on" % space); get_tree().quit(2); return
	await call("part_" + (a[a.find("--part") + 1] if a.has("--part") else "note")); print("V25_SAVE_RESULT %d/%d" % [total - failed, total]); get_tree().quit(1 if failed else 0)
func check(ok: bool, label: String, detail: Variant = "") -> void:
	total += 1; if not ok: failed += 1
	print("V25_SAVE %s %s%s" % ["PASS" if ok else "FAIL", label, "  (%s)" % str(detail).left(600) if str(detail) != "" else ""])


## What both of them wear, own and have done, as 0.24.0 left it.
func _all_there(when: String) -> void:
	var was := _old(); var h := main.human; var g := main.duo.guest; _heads(was.outfit.hat, was.outfit2.hat, when); _each_once(when, [], [])
	check(_between({ "c": was.muse_city }, { "c": JSON.parse_string(JSON.stringify(main.muse_city.missions.save_data())) }).is_empty(), "%s the city's missions are where they were, for both" % when)
	var n := main.muse_city.fun.jobs; var j := main.landfill.jobs; check([0, 1].all(func(who: int) -> bool: return NibbleJobs.NEED.keys().all(func(k: String) -> bool: var had: Variant = was.nibbling[str(who)].have.get(k, 0); return n.count(who, k) == (had.size() if had is Array else int(had)) and n.won(who, k) == was.nibbling[str(who)].won.has(k))), "%s so are New Nibbling's own jobs" % when, was.nibbling)
	check(j.won(0, "feed") and j.count(1, "sort") == 3, "%s and those of the landfill" % when)
	var gone := []; for uid: String in was.home.things: var a: Array = was.home.things[uid]; if not main.world.props.get_children().any(func(q: Node) -> bool: return q is Prop and q.uid == uid and q.kind == a[0]): gone.append(uid)
	check(gone.is_empty() and Save.state.home.wall == was.home.wall, "%s the house is furnished as they left it" % when, gone); check(main.pets.keys().size() == was.pets.size() and h.state == Human.WALK and g.visible, "%s and the pets are with them" % when, main.pets.keys())


func part_play() -> void:
	var was := _old(); var now := Save.state.duplicate(true)
	check(Save.folder == "user://saves/" + ours and _newer(ours, older) and Save.notice == "" and not DirAccess.dir_exists_absolute(Save.folder), "%s goes on from %s, and nothing is written while it loads" % [ours, older], Save.folder)
	var other := _between(was, now); check(other.is_empty() and not now.has("unplace"), "everything is there, and nothing that was not", other if other else "%d things" % was.size())
	await _start(); main.duo.start(); for i in 30: await get_tree().physics_frame
	main.duo.stay = true; var h := main.human; var g := main.duo.guest; var at := Vector3(was.at[0], was.at[1], was.at[2]); var off := h.global_position.distance_to(at); var houses := MuseCityConfig.wall(at) > 3.0
	check(h.is_on_floor() and h.state == Human.WALK and (off < 4.0 or houses and off < 65.0 and MuseCityConfig.wall(h.global_position) < 0.35), "player 1 stands where they left off" if not houses else "where player 1 left off there have been houses since 0.24.0, and they stand in the street nearby, as they did there", "%.1f m away" % off); _all_there("after loading")
	check(UnStory.JOBS.keys().all(func(k: String) -> bool: return UnStory.count(k) == 0) and not Save.state.areas.has("unplace"), "nobody has been to The Unplace yet")
	var u := main.unplace; var door := u.woods.door; var z := door.global_basis.z; h.put(door.global_position + z * 2.4 + Vector3.UP * 0.2, atan2(-z.x, -z.z)); h.puppet = { "move": Vector3.ZERO }; for i in 60: await get_tree().physics_frame
	door.use(h); for i in 200: await get_tree().physics_frame
	h.puppet = { "move": -z }; for i in 900: await get_tree().physics_frame; if u.inside(h): break
	h.puppet = { "move": Vector3.ZERO }; for i in 200: await get_tree().physics_frame
	check(u.inside(h) and not u.inside(g), "player 1 goes through the door, player 2 stays"); UnStory.add("un_cue", "doh", h); UnStory.add("un_tuesdays", "head", h); for i in 800: await get_tree().physics_frame		# so the game saves by itself as well
	check(Save.store(), "it can be saved in there"); var own := _own(); check(own.get("unplace", {}).get("un_cue") == ["doh"] and own.unplace.un_tuesdays == ["head"] and own.areas.has("unplace"), "the file has an entry for The Unplace", own.get("unplace"))
	var lost := _lost(was, own); check(lost.is_empty() and Save._whole(own, true), "and everything 0.24.0 knew", lost if lost else "%d things" % was.size()); check(Vector3(own.at[0], own.at[1], own.at[2]).distance_to(u.woods.doorstep()) < 1.0, "and says that one is beside the door in the woods", own.at); _as_they_were("after playing")


func part_again() -> void:
	var file_ := _own(); check(Save.folder == "user://saves/" + ours and Save.notice == "" and _between(file_, Save.state).is_empty(), "the next start goes on from the file of %s, with everything in it" % ours)
	await _start(); main.duo.start(); for i in 30: await get_tree().physics_frame
	main.duo.stay = true; var h := main.human; var u := main.unplace; check(not u.inside(h) and h.global_position.distance_to(u.woods.door.global_position) < 5.0 and h.is_on_floor() and h.camera.cam.environment == null, "player 1 begins beside the door, in the bay's own light", "%.1f m from it" % h.global_position.distance_to(u.woods.door.global_position))
	check(UnStory.has("un_cue", "doh") and UnStory.has("un_tuesdays", "head") and UnStory.count("un_calves") == 0, "with what they have done in there"); _all_there("after loading again")
	for q: String in ["ray", "me", "far", "gladys"]: UnStory.add("un_cue", q, h)
	for i in 300: await get_tree().physics_frame
	check(UnStory.done("un_cue") and Save.has("hat_horn") and Save.state.home.given.has("un_cue") and Save.state.items.count("hat_horn") == 1, "the other four mouths, and there is a hat and a present"); check(Save.store(), "saved"); var lost := _lost(_old(), _own()).filter(func(q: Array) -> bool: return q[0] != "/outfit/hat"); check(lost.is_empty(), "and nothing of 0.24.0 is lost", lost); _as_they_were("after two starts")
