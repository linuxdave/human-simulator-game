extends "res://tests/v25/save.gd"
## A game that 0.25.0 has written itself goes on in this version, on the path the game itself takes: nothing is missing, then the two of them visit some of Otto's friends in New Nibbling. Like the ones before it this runs in a test build only, and without --test-save.
## First, in a checkout of 0.25.0 with a save folder that ends with QA: tests/v25/save.tscn -- --part note, then --part play and --part again. Then here, with the same folder:
##   --part note		what is there before this version has ever run
##   --part play		the first start, and the first stamps
##   --part again		the second one: the stamps are there, and the last of them bring the cap, once
## Afterwards in 0.25.0 once more: tests/v23_save.tscn -- --from 0.25.0 --part back
const FIRST := ["otto", "dax"]


func _older() -> String: return "0.25.0"
func check(ok: bool, label: String, detail: Variant = "") -> void:
	total += 1; if not ok: failed += 1
	print("V26_SAVE %s %s%s" % ["PASS" if ok else "FAIL", label, "  (%s)" % str(detail).left(600) if str(detail) != "" else ""])
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var space := str(ProjectSettings.get_setting("application/config/custom_user_dir_name")); if not space.ends_with("QA") or a.has("--test-save"): print("V26_SAVE refuses: '%s' is not a test build, or --test-save is on" % space); get_tree().quit(2); return
	await call("part_" + (a[a.find("--part") + 1] if a.has("--part") else "note")); print("V26_SAVE_RESULT %d/%d" % [total - failed, total]); get_tree().quit(1 if failed else 0)


## What they have done behind the door in the woods, as 0.25.0 left it.
func _unplace(when: String) -> void:
	var was: Dictionary = _old().unplace; var gone := []; for k: String in UnStory.JOBS: for q: String in was.get(k, []): if not UnStory.has(k, q): gone.append([k, q])
	check(gone.is_empty() and was.un_cue.size() == UnStory.count("un_cue") and Save.state.items.count("hat_horn") == 1, "%s everything they did in The Unplace is known, and the horn is there once" % when, gone if gone else was)
## Goes to one of the friends the way one does: in front of the counter, and then the button.
func _visit(h: Human, id: String) -> void:
	var s := FriendShops.now; var r: NibbleShops.Room = s.rooms[id]; h.put(r.global_transform * Vector3(0, 0.1, 1.6), r.global_rotation.y + PI); h.puppet = { "move": Vector3.ZERO }
	for i in 600:
		await get_tree().physics_frame; if r.look and s.keepers[id].visible and i > 90: break
	var k: Node3D = s.keepers[id]; var way := (k.global_position - h.global_position).slide(Vector3.UP); if way.length() > 1.7: h.put(k.global_position - way.normalized() * 1.5 - Vector3.UP * (k.global_position.y - r.global_position.y - 0.05), atan2(-way.x, -way.z)); for i in 30: await get_tree().physics_frame
	check(s.offer(h, id) != "", "player %d can talk to %s" % [h.player + 1, FriendRoster.called(id)], s.offer(h, id)); s.use(h, id); for i in 60: await get_tree().physics_frame


func part_play() -> void:
	var was := _old(); var now := Save.state.duplicate(true)
	check(Save.folder == "user://saves/" + ours and _newer(ours, older) and Save.notice == "" and not DirAccess.dir_exists_absolute(Save.folder), "%s goes on from %s, and nothing is written while it loads" % [ours, older], Save.folder)
	var other := _between(was, now); check(other.is_empty() and not now.has("friend_shops"), "everything is there, and nothing that was not", other if other else "%d things" % was.size())
	await _start(); main.duo.start(); for i in 30: await get_tree().physics_frame
	main.duo.stay = true; var h := main.human; var g := main.duo.guest; var u := main.unplace; var at := Vector3(was.at[0], was.at[1], was.at[2])
	check(h.is_on_floor() and h.state == Human.WALK and h.global_position.distance_to(at) < 4.0 and not u.inside(h), "player 1 stands where they left off, beside the door in the woods", "%.1f m away" % h.global_position.distance_to(at)); _all_there("after loading"); _unplace("after loading")
	check(FriendShops.now.met.is_empty() and not Save.state.missions.has(FriendShops.JOB) and not Save.has(FriendShops.PRIZE), "nobody has been to the friends' shops yet")
	await _visit(h, FIRST[0]); await _visit(g, FIRST[1]); for i in 600: await get_tree().physics_frame		# so the game saves by itself as well
	check(Save.store(), "it can be saved"); var own := _own(); check(own.get("friend_shops", {}).get("met") == FIRST and int(own.missions[FriendShops.JOB].count) == 2 and not own.missions[FriendShops.JOB].done, "the file knows whom they have visited", own.get("friend_shops"))
	var lost := _lost(was, own); check(lost.is_empty() and Save._whole(own, true), "and everything 0.25.0 knew", lost if lost else "%d things" % was.size()); _as_they_were("after playing")


func part_again() -> void:
	var file_ := _own(); check(Save.folder == "user://saves/" + ours and Save.notice == "" and _between(file_, Save.state).is_empty(), "the next start goes on from the file of %s, with everything in it" % ours)
	await _start(); main.duo.start(); for i in 30: await get_tree().physics_frame
	main.duo.stay = true; var h := main.human; var s := FriendShops.now; check(s.met == Array(FIRST, TYPE_STRING, "", null) and int(Save.state.missions[FriendShops.JOB].count) == 2, "with the stamps they have", s.met); _all_there("after loading again"); _unplace("after loading again")
	for id: String in s.roles: s.stamp(id, h if id != "roland" else main.duo.guest)
	for i in 1800:		# the last coin has to land first
		if Save.has(FriendShops.PRIZE) and Save.state.home.given.has(FriendShops.JOB): break
		await get_tree().physics_frame
	for id: String in s.roles: s.stamp(id, h)
	for i in 600: await get_tree().physics_frame
	check(s.met.size() == 6 and Save.state.missions[FriendShops.JOB].done and Save.state.items.count(FriendShops.PRIZE) == 1 and Save.state.home.given.count(FriendShops.JOB) == 1, "the other four, and there is Otto's cap and a present, once"); check(Save.store(), "saved")
	var lost := _lost(_old(), _own()).filter(func(q: Array) -> bool: return not q[0] in ["/outfit/hat", "/outfit2/hat"]); check(lost.is_empty(), "and nothing of 0.25.0 is lost", lost); _as_they_were("after two starts")
