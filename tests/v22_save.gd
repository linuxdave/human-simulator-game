extends "res://tests/v21_save.gd"
## A game from 0.21.1 goes on in 0.22.0 and in every version after it, on the path the game itself takes: three starts one after the other, in the folder where the saves really are. It refuses to run unless that folder belongs to a test build.
##   --part prepare	puts the games of 0.21.0 and 0.21.1 there, as those versions have written them
##   --part play		the first start of this version: everything is there, nothing is written until something happens, and the first job on the landfill makes the new entry
##   --part sea		old games that were left anywhere above or in the water where the landfill is now: everybody begins on open, dry ground. --slice 0/4 does every fourth place
##   --part again		the second start: goes on from this version's own file, landfill and all, and finishes a job
const NOTES := "user://v22-save-qa.json"
const OLD := ["0.21.0/game.json", "0.21.1/game.json", "0.21.1/game.json.bak"]
var main: Main
var mine := str(ProjectSettings.get_setting("application/config/version"))


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var space := str(ProjectSettings.get_setting("application/config/custom_user_dir_name")); if not space.ends_with("QA") or a.has("--test-save"): print("V22_SAVE refuses: '%s' is not a test build, or --test-save is on" % space); get_tree().quit(2); return
	await call("part_" + (a[a.find("--part") + 1] if a.has("--part") else "prepare")); print("V22_SAVE_RESULT %d/%d" % [total - failed, total]); get_tree().quit(1 if failed else 0)


func check(ok: bool, label: String, detail: Variant = "") -> void:
	total += 1; if not ok: failed += 1
	print("V22_SAVE %s %s%s" % ["PASS" if ok else "FAIL", label, "  (%s)" % str(detail) if str(detail) != "" else ""])


func part_prepare() -> void:
	check(not DirAccess.dir_exists_absolute("user://saves"), "there are no saves in this folder yet"); if failed: return
	var words := FileAccess.get_file_as_string("res://tests/fixtures/saves/0.21.1.json"); var before: Dictionary = JSON.parse_string(words); before.stats.rides -= 1.0
	write("user://saves/" + OLD[0], FileAccess.get_file_as_string("res://tests/fixtures/saves/0.21.0.json")); write("user://saves/" + OLD[1], words); write("user://saves/" + OLD[2], text(before))
	write(NOTES, text(_facts())); check(_facts().size() == 3, "the games of 0.21.0 and 0.21.1 are there")
func _facts() -> Dictionary:
	var d := {}; for v: String in ["0.21.0", "0.21.1"]: for f in DirAccess.get_files_at("user://saves/" + v): var p := "user://saves/%s/%s" % [v, f]; d["%s/%s" % [v, f]] = [FileAccess.get_sha256(p), FileAccess.get_modified_time(p)]
	return d
func _untouched(when: String) -> void: check(str(JSON.parse_string(text(_facts()))) == str(JSON.parse_string(FileAccess.get_file_as_string(NOTES))), "%s the files of 0.21.0 and 0.21.1 are as they were: bytes, dates and names" % when, _facts().keys())


## What the old game has that the new one has not. Playing moves on the clock, the place and the counters, so those may be further on: the time played already is, by a tick or two, when a QA build comes here by way of its start scene.
func _lost(was: Dictionary, now: Dictionary) -> Array: return missing(was, now).filter(func(q: Array) -> bool: return not (q[0] in ["/at", "/hour"] or String(q[0]).begins_with("/stats/") and Save._real(q[2]) and float(q[2]) >= float(q[1])))
func _was() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("user://saves/0.21.1/game.json"))
func _start() -> void:
	Save.state.settings.fullscreen = false; Quality.hold = true; main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); add_child(main); while not main.ready_to_play: await get_tree().process_frame
	Save.state.settings.fullscreen = true; main.play(); for i in 60: await get_tree().physics_frame		# only this test wants a window


func part_play() -> void:
	check(Save.numbers(mine) >= [0, 22, 0] and Save.folder == "user://saves/" + mine, "this is %s and has a folder of its own" % mine, Save.folder); var was := _was()
	var gone := _lost(was, Save.state); check(gone.is_empty() and Save.notice == "", "the game goes on from 0.21.1 with everything in it", gone if gone else "%d things" % was.size()); check(not Save.state.has("landfill"), "nothing about the landfill yet"); check(not DirAccess.dir_exists_absolute(Save.folder), "and nothing is written while it loads")
	await _start(); var h := main.human; var at := Vector3(was.at[0], was.at[1], was.at[2]); check(h.global_position.distance_to(at) < 4.0, "one stands where one left off", "%.1f m away" % h.global_position.distance_to(at)); check(main.pets.has("gnome") and main.pets.has("dog"), "the pets are there"); check(Save.has("hat_from_the_future") and Save.state.items.has("hat_city_rotor") and Save.state.outfit.hat == "hat_cone", "and the clothes, on one's head as well")
	main.duo.start(); for i in 30: await get_tree().physics_frame
	var j := main.landfill.jobs; check([0, 1].all(func(who: int) -> bool: return j.count(who, "feed") + j.count(who, "sort") + j.count(who, "plunge") == 0), "both of them begin the landfill at nothing"); j.start(h, "feed"); j.add(h, "feed", 3); j.add(h, "plunge", 1, "gate"); j.add(main.duo.guest, "sort", 2); check(Save.store(), "the first save of this version")
	var now: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://saves/%s/game.json" % mine)); var new: Dictionary = now.get("landfill", {}); check(int(new.get("0", {}).have.feed) == 3 and new["0"].have.plunge == ["gate"] and int(new["1"].have.sort) == 2, "it has the new entry for the landfill, for each of the two", new); var lost := _lost(was, now); check(lost.is_empty() and now.v == was.v, "and everything 0.21.1 knew", lost if lost else "%d things and the landfill" % was.size())
	_untouched("after playing")


func part_again() -> void:
	var was := _was(); check(Save.folder == "user://saves/" + mine and Save.notice == "" and int(Save.state.get("landfill", {}).get("0", {}).get("have", {}).get("feed", 0)) == 3, "the next start goes on from the file of %s" % mine)
	await _start(); var h := main.human; var j := main.landfill.jobs; check(j.count(0, "feed") == 3 and j.has(0, "gate") and j.count(1, "sort") == 2, "with what both of them had on the landfill")
	j.add(h, "feed", 7); for i in 90: await get_tree().physics_frame
	check(j.won(0, "feed") and Save.has("hat_dookie") and Save.state.missions.dump_feed.done, "seven more poops, and the job is done and the prize is theirs"); check(Save.store(), "it can be saved"); var now: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://saves/%s/game.json" % mine)); var lost := _lost(was, now).filter(func(q: Array) -> bool: return q[0] != "/outfit/hat"); check(lost.is_empty() and now.items.has("hat_dookie") and now.items.has("hat_cone") and now.outfit.hat == "hat_dookie", "the prize is in the file and on one's head, as with every prize, and everything from 0.21.1 is still there", lost)
	_untouched("after two starts")


## What used to be sea is hills, tanks and a bridge now. Nobody may begin inside the ground or in a hole, whatever an older game has written down: at the height of a swimmer, on a deck, or in the air.
func part_sea() -> void:
	var a := OS.get_cmdline_user_args(); var s: PackedStringArray = (a[a.find("--slice") + 1] if a.has("--slice") else "0/1").split("/"); await _start(); var h := main.human; h.puppet = { "move": Vector3.ZERO }; var w := main.world; var bad := []; var n := 0; var i := 0; var far := 0.0; var home := 0; var goo := 0
	for x in range(-555, -199, 32): for z in range(-296, 262, 32): for y: float in [-3.6, 0.4, 14.0, 40.0]:
		i += 1; if i % int(s[1]) != int(s[0]): continue
		var p := Vector3(x, y, z); if MuseCityAdapter.outside(p) < 0.0: continue
		n += 1; var b := await _begin(p); var there := Vector2(b.x - x, b.z - z).length()
		if there > 200.0: home += 1		# out in open water: they begin at home, as they did in 0.21.1
		else: far = maxf(far, there)
		var swims := h.state == Human.SWIM and w.goo.bounds.has_point(b); if swims: goo += 1		# in one of the tanks, out of which one can climb
		if not (swims or h.is_on_floor() and h.state == Human.WALK and b.y > w.surface(b) - 0.6) or b.y < w.terrain.height_at(b.x, b.z) - 0.3 or not h.way_out.has_one(b, swims): bad.append([p, b.snapped(Vector3.ONE * 0.1), h.state])
	check(bad.is_empty() and n > 40, "%d old places: %d begin right there or at most %.0f m to the side, %d of them in a tank with a way out, and %d in open water begin at home as before" % [n, n - home, far, goo, home], bad if bad else "")
	var q := await _begin(Vector3(-400.0, 3.62, -287.87)); check(h.is_on_floor() and h.state == Human.WALK and absf(q.y - 3.26) < 0.1 and Vector2(q.x + 400.0, q.z + 287.87).length() < 0.1, "where 0.20.0 put people after a plunge there is the truck bridge now, and one stands on it", q)
func _begin(p: Vector3) -> Vector3:
	var h := main.human; h.put(h.way_out.good(main.muse_city.safe_start(p)) + Vector3.UP * 0.05)
	for k in 600: await get_tree().physics_frame; if k > 40 and (h.is_on_floor() and h.state == Human.WALK or h.state == Human.SWIM and k > 200): break
	return h.global_position
