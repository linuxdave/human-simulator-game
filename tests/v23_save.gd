extends "res://tests/v22_save.gd"
## A game of 0.22.0 or 0.23.0 with a prize from the landfill goes on in the version after it, whichever that is, on the path the game itself takes: both players find what they had, and nothing of it twice. Like tests/v22_save.gd it uses the folder where the saves really are, so it refuses to run unless that belongs to a test build.
##   --from 0.23.0	which version they have been playing until now; without it 0.22.0. The same for every part
##   --part prepare	puts the games of 0.21.1 and 0.22.0 there, and that of 0.23.0 if they come from there. The second one has been earned by playing 0.22.0, see tests/v23_earn.gd; the third is what 0.23.0 made of it (this test with --part play, in 0.23.0)
##   --part note		instead of that, when tests/v23_earn.gd has just played in a checkout of 0.22.0 with the same folder: notes what is there now
##   --part play		the first start of this version
##   --part again		the second one: goes on from its own file. Player 2 finishes what they had begun, and doing a job once more gives nothing twice
##   --part back		in a checkout of the older version afterwards: it goes on with its own game and leaves the newer one alone
const NOTE := "user://v23-save-qa.json"
const SIX := ["bowled", "post", "pulled", "riding", "snowballs", "snowed"]		# counters that begin with the first time
var ours := str(ProjectSettings.get_setting("application/config/version"))
var older := _older()
static func _newer(a: String, b: String) -> bool: return Save.numbers(a) > Save.numbers(b)
func _older() -> String: var a := OS.get_cmdline_user_args(); return a[a.find("--from") + 1] if a.has("--from") else "0.22.0"


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var space := str(ProjectSettings.get_setting("application/config/custom_user_dir_name")); if not space.ends_with("QA") or a.has("--test-save"): print("V23_SAVE refuses: '%s' is not a test build, or --test-save is on" % space); get_tree().quit(2); return
	await call("part_" + (a[a.find("--part") + 1] if a.has("--part") else "prepare")); print("V23_SAVE_RESULT %d/%d" % [total - failed, total]); get_tree().quit(1 if failed else 0)


func check(ok: bool, label: String, detail: Variant = "") -> void:
	total += 1; if not ok: failed += 1
	print("V23_SAVE %s %s%s" % ["PASS" if ok else "FAIL", label, "  (%s)" % str(detail) if str(detail) != "" else ""])


func part_prepare() -> void:
	check(not DirAccess.dir_exists_absolute("user://saves"), "there are no saves in this folder yet"); if failed: return
	for v: String in ["0.21.1", "0.22.0", "0.23.0"]: if not _newer(v, older): write("user://saves/%s/game.json" % v, FileAccess.get_file_as_string("res://tests/fixtures/saves/%s.json" % v))
	part_note()
func part_note() -> void: var f := _files_of([]); write(NOTE, text(f)); check(f.has(older + "/game.json") and _newer(ours, older) and not f.keys().any(func(k: String) -> bool: return k.begins_with(ours)), "noted, before %s has ever run" % ours, f.keys())
## Every file in the folders of all versions but these: its bytes and its date.
func _files_of(but: Array) -> Dictionary:
	var d := {}; for v in DirAccess.get_directories_at("user://saves"): if not but.has(v): for f in DirAccess.get_files_at("user://saves/" + v): var p := "user://saves/%s/%s" % [v, f]; d["%s/%s" % [v, f]] = [FileAccess.get_sha256(p), float(FileAccess.get_modified_time(p))]
	return d
func _as_they_were(when: String) -> void: var now := _files_of([ours]); check(now == JSON.parse_string(FileAccess.get_file_as_string(NOTE)), "%s the files of the older versions are as they were: bytes, dates and names" % when, now.keys())
func _old() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("user://saves/%s/game.json" % older))
func _own() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("user://saves/%s/game.json" % ours))
## What one of them has and the other has not, both ways. Only the clock goes on by itself.
func _between(a: Dictionary, b: Dictionary) -> Array: return (missing(a, b) + missing(b, a)).filter(func(q: Array) -> bool: return q[0] != "/stats/seconds")
func _once(when: String, two: Array) -> void:
	var s: Dictionary = Save.state; var gifts := main.world.props.get_children().filter(func(p: Node) -> bool: return p is Prop and p.uid == "gift:dump_feed").size() if main else 1; var twice: Array = s.items.filter(func(i: String) -> bool: return s.items.count(i) > 1)
	check(s.items.count("hat_dookie") == 1 and twice.is_empty() and s.home.given.count("dump_feed") == 1 and gifts == 1 and s.missions.dump_feed.done and s.landfill["0"].won == ["feed"] and s.landfill["1"].won == two, "%s the crown is there once, the present is there once, and it says who has won what" % when, { "crowns": s.items.count("hat_dookie"), "presents": gifts, "P1": s.landfill["0"].won, "P2": s.landfill["1"].won })


func part_play() -> void:
	var was := _old(); var now := Save.state.duplicate(true)
	check(_newer(ours, older) and Save.folder == "user://saves/" + ours and Save.notice == "" and not DirAccess.dir_exists_absolute(Save.folder), "%s goes on from %s, and nothing is written while it loads" % [ours, older], Save.folder)
	var other := _between(was, now); check(other.is_empty(), "everything is there, and nothing that was not", other if other else "%d things" % was.size())
	check(SIX.all(func(k: String) -> bool: return float(was.stats.get(k, 0)) > 0.0 and now.stats.get(k) == was.stats[k]), "so are the counters that begin with the first time", SIX.map(func(k: String) -> String: return "%s %d of %d" % [k, int(now.stats.get(k, 0)), int(was.stats.get(k, 0))])); _once("after loading", [])
	await _start(); main.duo.start(); for i in 30: await get_tree().physics_frame
	var h := main.human; var j := main.landfill.jobs; var at := Vector3(was.at[0], was.at[1], was.at[2]); check(h.global_position.distance_to(at) < 4.0, "player 1 stands where they left off, on the landfill", "%.1f m away" % h.global_position.distance_to(at))
	check(Save.state.outfit.hat == "hat_dookie" and Save.state.outfit2.hat == "hat_pilot", "player 1 has the crown on, player 2 their own hat")
	check(j.won(0, "feed") and j.count(0, "feed") == 0 and j.has(0, "gate") and j.count(0, "plunge") == 1 and j.count(0, "sort") == 0, "player 1 has fed the Muncher and found one plunger"); check(not j.won(1, "feed") and j.count(1, "sort") == 3 and j.count(1, "plunge") == 0 and j.doing(1) == "sort", "player 2 has sorted three things and is still at it")
	var city: Dictionary = JSON.parse_string(JSON.stringify(main.muse_city.missions.save_data())); check(_between({ "c": was.muse_city }, { "c": city }).is_empty() and city.progress.size() > 0, "the city knows how far they are in its missions", city)
	for i in 600: await get_tree().physics_frame
	_once("after a while", []); check(Save.store(), "the first save of this version"); var gone := _lost(was, _own()); check(gone.is_empty() and Save._whole(_own(), true), "everything %s knew is in it" % older, gone if gone else "%d things" % was.size()); _as_they_were("after playing")


func part_again() -> void:
	var was := _old(); var file_ := _own(); check(Save.folder == "user://saves/" + ours and Save.notice == "" and _between(file_, Save.state).is_empty(), "the next start goes on from the file of %s, with everything in it" % ours); check(SIX.all(func(k: String) -> bool: return float(Save.state.stats.get(k, 0)) >= float(was.stats[k])), "the counters as well")
	await _start(); main.duo.start(); for i in 30: await get_tree().physics_frame
	main.duo.stay = true; var h := main.human; var g := main.duo.guest; var j := main.landfill.jobs; var tops := [Save.state.outfit.top, Save.state.items.size()]
	j.start(h, "feed"); j.add(h, "feed", 10); for i in 120: await get_tree().physics_frame
	_once("when player 1 feeds it all over again,", []); check(Save.state.items.size() == tops[1], "and nothing else has come")
	j.add(g, "sort", 5); for i in 120: await get_tree().physics_frame
	check(j.won(1, "sort") and Save.state.items.count("top_binman") == 1 and Save.state.outfit2.top == "top_binman" and Save.state.outfit.top == tops[0] and Save.state.home.given.count("dump_sort") == 1, "five more things, and player 2 has the jacket, once, and player 1 their own"); _once("then", ["sort"])
	j.add(g, "feed", 10); for i in 120: await get_tree().physics_frame
	_once("when player 2 feeds it as well,", ["sort", "feed"]); check(Save.store(), "it can be saved"); var gone := _lost(was, _own()).filter(func(q: Array) -> bool: return not q[0] in ["/outfit2/hat", "/outfit2/top"] and not String(q[0]).begins_with("/landfill/") and not String(q[0]).begins_with("/missions/dump_sort/")); check(gone.is_empty() and _own().missions.dump_sort.done and _own().landfill["1"].won == ["sort", "feed"] and _own().landfill["0"].have.plunge == ["gate"], "with everything 0.22.0 knew", gone); _as_they_were("after two starts")


func part_back() -> void:
	var newer := _files_of([older]); check(ours == older and Save.folder == "user://saves/" + older and Save.notice == "" and newer.keys().any(func(k: String) -> bool: return _newer(k.get_slice("/", 0), older)), "%s is started again after a newer one" % older); check(missing(_old(), Save.state).filter(func(q: Array) -> bool: return not String(q[0]).begins_with("/stats/")).is_empty(), "and goes on with its own game")
	await _start(); for i in 240: await get_tree().physics_frame
	check(Save.store() and _files_of([older]) == newer, "the newer game stays as it is", newer.keys())
