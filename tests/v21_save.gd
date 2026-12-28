extends Node
## Progress must survive every later release, a damaged file and a full disk, and the files of other versions must stay exactly as they are.
## Uses Save itself on throwaway folders inside user://. Run with --test-save.
## "--part write" saves without a pause until somebody stops the program, and "--part read" says what is left then: that is how to find out what a power cut does.
var total := 0
var failed := 0
var base := ""


func check(ok: bool, label: String, detail: Variant = "") -> void:
	total += 1; if not ok: failed += 1
	print("V21_SAVE %s %s%s" % ["PASS" if ok else "FAIL", label, "  (%s)" % str(detail) if str(detail) != "" else ""])


## A new empty set of version folders, seen by a game with this version number.
func world(tag: String, mine: String) -> void: Save.root = base.path_join(tag); Save.folder = Save.root.path_join(mine)
func file(version: String, end := "") -> String: return Save.root.path_join(version).path_join("game.json" + end)
func write(p: String, text: String) -> String: DirAccess.make_dir_recursive_absolute(p.get_base_dir()); var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(text); f.close(); return FileAccess.get_sha256(p)
func played(rides: int) -> Dictionary: var d := Save.fresh(); d.items.append("hat_cone"); d.pets = ["gnome"]; d.company = ["gnome"]; d.pet = "gnome"; d.stats.rides = rides; d.missions["city_landing"] = { "done": true, "count": 3, "best": 0.0 }; d.at = [-482.0, 3.4, -454.0, 1.0]; d.settings.map_zoom_0 = 2; return d
func text(d: Dictionary) -> String: return JSON.stringify(d, "\t")
func rides() -> int: return int(Save.state.stats.rides)
func whole() -> bool: return Save.has("hat_cone") and Save.state.pets.has("gnome") and Save.state.missions.get("city_landing", {}).get("done", false) and Save.state.at == [-482.0, 3.4, -454.0, 1.0] and int(Save.state.settings.map_zoom_0) == 2


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if not a.has("--test-save"): get_tree().quit(2); return
	if a.has("--part"): call("part_" + a[a.find("--part") + 1]); return
	base = "user://v21-save-qa-%d" % Time.get_ticks_usec(); later_versions(); real_files(); order(); damaged(); counters(); own_file(); cut_off(); interrupted(); locked(); odd_things(); full_disk(); trial_builds()
	print("V21_SAVE_RESULT %d/%d" % [total - failed, total]); get_tree().quit(1 if failed else 0)


## Whatever the next numbers are, they start with everything from 0.20.0.
func later_versions() -> void:
	for mine: String in ["0.20.1", "0.21.0", "0.21.7", "0.22.0", "0.24.0", "0.100.0", "1.0.0", "12.3.4"]:
		world("later-" + mine, mine); var old := file("0.20.0"); var sha := write(old, text(played(20))); var sha_bak := write(old + ".bak", text(played(19)))
		Save.load_game(); check(whole() and rides() == 20 and Save.notice == "", "%s goes on from 0.20.0" % mine)
		check(not DirAccess.dir_exists_absolute(Save.folder), "%s writes nothing while it loads" % mine)
		Save.state.stats.rides = 21; Save.store(); Save.load_game(); check(rides() == 21 and whole(), "%s then goes on from its own file" % mine)
		check(FileAccess.get_sha256(old) == sha and FileAccess.get_sha256(old + ".bak") == sha_bak and DirAccess.get_files_at(old.get_base_dir()).size() == 2, "%s leaves the files of 0.20.0 as they are" % mine)


## By number and not by name or date: 0.20.10 comes after 0.20.9, and what is newer than this version or older than 0.17.0 is left alone.
func order() -> void:
	world("order", "0.21.0"); for q: Array in [["0.20.10", 210], ["0.20.9", 209], ["0.17.0", 170], ["0.16.0", 160], ["0.21.1", 911], ["1.0.0", 999], ["0.20.10-copy", 888], ["old stuff", 777]]: write(file(q[0]), text(played(q[1])))
	Save.load_game(); check(rides() == 210, "0.20.10 is newer than 0.20.9", rides())
	DirAccess.remove_absolute(file("0.20.10")); Save.load_game(); check(rides() == 209, "then 0.20.9", rides())
	DirAccess.remove_absolute(file("0.20.9")); Save.load_game(); check(rides() == 170, "then 0.17.0, past every gap", rides())
	DirAccess.remove_absolute(file("0.17.0")); Save.load_game(); check(rides() == 0 and not Save.has("hat_cone") and int(Save.state.settings.map_zoom_0) == 2, "from before 0.17.0 only the settings, as ever")


func damaged() -> void:
	# The save alone is damaged: the copy from just before it, and that copy must outlive the next saves.
	world("main", "0.21.0"); write(file("0.20.0"), text(played(20))); var torn := write(file("0.21.0"), "{ \"space\": \"human-sim"); var good := write(file("0.21.0", ".bak"), text(played(30)))
	Save.load_game(); check(whole() and rides() == 30 and Save.notice.contains("just before"), "a damaged save falls back to its copy, and says so")
	Save.state.stats.rides = 31; Save.store(); check(FileAccess.get_sha256(file("0.21.0", ".bak")) == good and FileAccess.get_sha256(file("0.21.0", ".damaged")) == torn, "the first save after that does not overwrite the good copy with the damaged file")
	Save.load_game(); check(rides() == 31 and Save.notice == "", "and the game goes on as usual")
	# Both are damaged: the newest older game that is whole, never zero.
	world("both", "0.21.0"); var a := write(file("0.21.0"), "{ torn"); var b := write(file("0.21.0", ".bak"), "[1, 2, 3]"); var old := write(file("0.20.0"), text(played(20))); write(file("0.19.0"), text(played(19)))
	Save.load_game(); check(whole() and rides() == 20 and Save.notice.contains("0.21.0") and Save.notice.contains("0.20.0"), "save and copy damaged: goes on from 0.20.0, and says so", Save.notice)
	Save.store(); Save.store(); check(FileAccess.get_sha256(file("0.21.0", ".damaged")) == a and FileAccess.get_sha256(file("0.21.0", ".bak.damaged")) == b, "both damaged files are kept, byte for byte")
	check(FileAccess.get_sha256(file("0.20.0")) == old, "and 0.20.0 is untouched"); Save.load_game(); check(rides() == 20 and Save.notice == "", "the next start is an ordinary one")
	write(file("0.21.0"), "torn again"); Save.load_game(); Save.store(); check(FileAccess.file_exists(file("0.21.0", ".damaged")) and FileAccess.file_exists(file("0.21.0", ".damaged2")), "a second damaged file gets a name of its own")
	# The version before is damaged: its copy, and then the version before that.
	world("older", "0.21.0"); write(file("0.20.0"), "{ torn"); write(file("0.20.0", ".bak"), text(played(200))); write(file("0.19.0"), text(played(19)))
	Save.load_game(); check(rides() == 200 and Save.notice.contains("0.20.0") and Save.notice.contains("just before"), "0.20.0 damaged: its copy, and says so", Save.notice)
	write(file("0.20.0", ".bak"), text({ "space": Save.SPACE, "v": Save.VERSION, "items": [] })); Save.load_game(); check(rides() == 19 and Save.notice.contains("0.20.0") and Save.notice.contains("0.19.0"), "0.20.0 and its copy damaged: 0.19.0, and says so", Save.notice)
	var newer := played(5); newer.v = 99; write(file("0.20.0"), text(newer)); Save.load_game(); check(rides() == 19, "a shape this version does not know is not taken over", rides())
	# Nothing left at all.
	world("nothing", "0.21.0"); var last := write(file("0.21.0"), "{ torn"); Save.load_game(); check(rides() == 0 and Save.notice.contains("could not be read"), "nothing readable anywhere: a new game, and says so"); Save.store(); check(FileAccess.get_sha256(file("0.21.0", ".damaged")) == last, "with the damaged file kept")
	# The power goes between putting the old save aside and putting the new one in its place.
	world("power", "0.21.0"); write(file("0.21.0", ".new"), text(played(41))); write(file("0.21.0", ".bak"), text(played(40))); Save.load_game(); check(rides() == 41 and Save.notice == "", "a save that was written but not yet in its place is used", rides())
	write(file("0.21.0", ".new"), text(played(42)).left(900)); Save.load_game(); check(rides() == 40, "unless it is only half there", rides())


## Files that those versions have written themselves, with their own code and with progress of every kind in them. They must stay readable for good, whatever is added to a save later on.
func real_files() -> void:
	for v: String in ["0.17.0", "0.17.1", "0.18.0", "0.19.0", "0.20.0", "0.21.0", "0.21.1", "0.22.0", "0.23.0"]:
		var words := FileAccess.get_file_as_string("res://tests/fixtures/saves/%s.json" % v); var was: Dictionary = JSON.parse_string(words); world("real-" + v, "0.21.0" if v < "0.21.0" else "0.21.1" if v < "0.21.1" else "0.22.0" if v < "0.22.0" else "0.23.0" if v < "0.23.0" else "0.24.0"); var sha := write(file(v), words); Save.load_game(); var gone := missing(was, Save.state)
		check(was.size() >= 26 and gone.is_empty() and Save.notice == "", "a game that %s has written comes along with everything in it" % v, gone if gone else "%d things" % was.size())
		Save.store(); Save.load_game(); check(missing(was, Save.state).is_empty() and Save.notice == "" and FileAccess.get_sha256(file(v)) == sha, "and is still all there after the first save of this version")
## Whatever is in a and not in b.
func missing(a: Variant, b: Variant, at := "") -> Array:
	var out := []
	if typeof(a) != typeof(b) and not (Save._real(a) and Save._real(b)): return [[at, a, b]]
	if a is Dictionary:
		for k: String in a: out.append_array(missing(a[k], b.get(k), at + "/" + k))
	elif a is Array and at != "/at" and not at.begins_with("/home/things"):		# a list of names: the order does not matter, and there may be more
		for v: Variant in a:
			if not b.has(v): out.append([at, v])
	elif a != b: out.append([at, a, b])
	return out


const KINDS := [null, true, 7.0, "x", [], {}]
## Every single thing in the file of this very version: once it is not there, and once it is something of every other kind. It reads perfectly well, but it is not what the game has written, so it is not a save.
## Some counters begin with the first time, so no new game has them. Whoever has them keeps them, from an older version and from one start to the next; what is no number there stays out.
func counters() -> void:
	var six := ["bowled", "post", "pulled", "riding", "snowballs", "snowed"]; var there := func() -> bool: return six.all(func(k: String) -> bool: return int(Save.state.stats.get(k, 0)) == 3 + six.find(k))
	for q: Array in [["0.22.0", "0.23.0"], ["0.23.0", "0.24.0"]]:
		var was: String = q[0]; var way := "from %s to %s: " % q; world("counters-" + was, q[1]); var d := played(5); for i in six.size(): d.stats[six[i]] = 3 + i
		d.stats.merge({ "odd1": "many", "odd2": [1], "odd3": null, "odd4": true }); var sha := write(file(was), text(d)); Save.load_game(); check(there.call() and whole() and rides() == 5 and Save.notice == "", way + "counters that begin with the first time come along", Save.state.stats); check(not Save.state.stats.keys().any(func(k: String) -> bool: return k.begins_with("odd")), way + "and what is no number does not")
		for i in 3: Save.store(); Save.load_game()
		check(there.call() and whole(), way + "three starts later they are still there"); check(FileAccess.get_sha256(file(was)) == sha, way + "and the older file is as it was")
		world("counters2-" + was, q[1]); write(file(was), text(played(6))); Save.load_game(); check(rides() == 6 and whole() and Save.notice == "" and not six.any(func(k: String) -> bool: return Save.state.stats.has(k)), way + "a game without them is whole as well, and gets none")


func own_file() -> void:
	world("own", "0.21.0"); write(file("0.21.0", ".bak"), text(played(30))); var n := 0; var taken := []; var model := played(77)
	for part: String in ["", "outfit", "outfit2", "settings", "stats", "home"]:
		for k: String in (model[part] if part else model):
			for kind: Variant in [&"away"] + KINDS:
				if not kind is StringName and Save._like(kind, (model[part] if part else model)[k]): continue
				var d := played(77); var q: Dictionary = d[part] if part else d
				if kind is StringName: q.erase(k)
				else: q[k] = kind
				write(file("0.21.0"), text(d)); Save.load_game(); n += 1; if not (whole() and rides() == 30 and Save.notice.contains("just before")): taken.append([part, k, kind])
	check(taken.is_empty() and n > 500, "one thing missing or of the wrong kind: not taken for a save, the copy counts, and the player is told", taken if taken else "%d files" % n)
	for q: Array in [["only the name", { "space": Save.SPACE, "v": Save.VERSION }], ["empty parts", { "space": Save.SPACE, "v": Save.VERSION, "items": [], "outfit": {}, "outfit2": {}, "settings": {}, "missions": {}, "stats": {} }], ["another shape", played(77).merged({ "v": 2 }, true)], ["the number as text", played(77).merged({ "v": "1" }, true)], ["the browser game", played(77).merged({ "space": "human-simulator" }, true)]]:
		for f in DirAccess.get_files_at(Save.folder): if f.contains("damaged"): DirAccess.remove_absolute(Save.folder.path_join(f))
		var copy := write(file("0.21.0", ".bak"), text(played(30))); var sha := write(file("0.21.0"), text(q[1])); Save.load_game(); var ok := whole() and rides() == 30 and Save.notice.contains("just before"); Save.state.stats.rides = 31; Save.store()
		check(ok and FileAccess.get_sha256(file("0.21.0", ".bak")) == copy and FileAccess.get_sha256(file("0.21.0", ".damaged")) == sha, "%s: the copy counts and outlives the next save, and the file is kept" % q[0]); Save.load_game(); check(rides() == 31 and Save.notice == "", "and then it goes on as usual")
	# Without a copy the newest older game counts, and with nothing else at all it is a new game. Either way the file is kept, and the player is told.
	world("own2", "0.21.0"); var part_only := write(file("0.21.0"), text({ "space": Save.SPACE, "v": Save.VERSION, "items": ["hat_cone"] })); write(file("0.20.0"), text(played(20))); Save.load_game(); check(rides() == 20 and whole() and Save.notice.contains("0.21.0") and Save.notice.contains("0.20.0"), "half a save and no copy: goes on from 0.20.0, and says so", Save.notice)
	DirAccess.remove_absolute(file("0.20.0")); Save.load_game(); check(rides() == 0 and not Save.has("hat_cone") and Save.notice.contains("could not be read"), "nor is it mixed into a new game"); Save.store(); check(FileAccess.get_sha256(file("0.21.0", ".damaged")) == part_only, "it is kept beside it")


## Cut off anywhere, or spoilt in the ways a disk does it.
func cut_off() -> void:
	world("cut", "0.21.0"); write(file("0.21.0", ".bak"), text(played(30))); var words := text(played(77)); var taken := []; var n := 0
	for i in words.length(): if i % 9 == 0 or i > words.length() - 40: n += 1; write(file("0.21.0"), words.left(i)); Save.load_game(); if rides() != 30 or not whole(): taken.append(i)
	check(taken.is_empty() and n > 200, "cut off at any place it is not a save", taken if taken else "%d places" % n)
	var zeros := PackedByteArray(); zeros.resize(words.length())
	for q: Array in [["all zeros, as after a power cut", zeros], ["the end of a longer one behind it", (words + words.right(60)).to_utf8_buffer()], ["twice in one file", (words + words).to_utf8_buffer()], ["zeros at the end", words.left(-300).to_utf8_buffer() + zeros.slice(0, 300)]]:
		var f := FileAccess.open(file("0.21.0"), FileAccess.WRITE); f.store_buffer(q[1]); f.close(); Save.load_game(); check(rides() == 30 and whole() and Save.notice.contains("just before"), q[0])
	var marked := FileAccess.open(file("0.21.0"), FileAccess.WRITE); marked.store_buffer(PackedByteArray([0xef, 0xbb, 0xbf]) + words.replace("\n", "\r\n").to_utf8_buffer()); marked.close(); Save.load_game(); check(rides() == 77 and whole() and Save.notice == "", "but one that was opened and saved again in a simple editor still is")


## Whatever is on the disk when the program ends in the middle of a save: the newest whole game counts.
func interrupted() -> void:
	var words := text(played(42)); var ends := { "nothing is written yet": 0, "a little": 50, "half": words.length() / 2, "all but the last sign": words.length() - 1 }
	for k: String in ends:
		world("stop-" + str(ends[k]), "0.21.0"); write(file("0.21.0"), text(played(41))); write(file("0.21.0", ".bak"), text(played(40))); var sha := write(file("0.21.0", ".new"), words.left(ends[k])); Save.load_game(); var ok := rides() == 41 and whole() and Save.notice.contains("just before"); Save.state.stats.rides = 43; Save.store()
		check(ok and FileAccess.get_sha256(file("0.21.0", ".new.damaged")) == sha, "stopped while writing, %s: the save from before, and it says so" % k); Save.load_game(); check(rides() == 43 and Save.notice == "", "and then it goes on as usual")
	world("stop-whole", "0.21.0"); write(file("0.21.0"), text(played(41))); write(file("0.21.0", ".bak"), text(played(40))); write(file("0.21.0", ".new"), words); Save.load_game(); check(rides() == 42 and Save.notice == "", "stopped with everything written but nothing moved: the new one", rides())
	Save.state.stats.rides = 43; Save.store(); check(int(Save._read(Save.path()).stats.rides) == 43 and int(Save._read(Save.path() + ".bak").stats.rides) == 41 and not FileAccess.file_exists(Save.path() + ".new"), "which then gets its place as ever")
	DirAccess.remove_absolute(file("0.21.0")); write(file("0.21.0", ".new"), words); Save.load_game(); check(rides() == 42 and Save.notice == "", "stopped between the two moves: the new one", rides())
	# Somebody has put an older one in its place by hand since then: that is what they want to go on with.
	OS.delay_msec(1100); write(file("0.21.0"), text(played(12))); Save.load_game(); check(rides() == 12 and Save.notice == "", "one that somebody has put there by hand since then counts", rides())
	# The same in the folder of the version before.
	world("stop-older", "0.21.0"); write(file("0.20.0"), text(played(41))); write(file("0.20.0", ".new"), words.left(200)); Save.load_game(); check(rides() == 41 and Save.notice.contains("0.20.0") and Save.notice.contains("just before"), "0.20.0 stopped while writing: what it had before, and says so", Save.notice)


## Another program keeps the file to itself, so the new save does not get its place.
func locked() -> void:
	world("locked", "0.21.0"); Save.state = Save.clean(played(60)); Save.store(); Save.state.stats.rides = 61; Save.store(); write(Save.path() + ".new", ""); var saved := [0]; var said: Array[String] = []
	var count := func() -> void: saved[0] += 1
	var hear := func(t: String, _k: String) -> void: said.append(t)
	Bus.saved.connect(count); Bus.toast.connect(hear)
	var hold: FileAccess = FileAccess.open(Save.path(), FileAccess.READ) if OS.has_feature("windows") else null; if not hold: FileAccess.set_unix_permissions(Save.folder, 365)		# r-x: nothing in there can be moved
	Save.state.stats.rides = 62; check(not Save.store() and Save.dirty and saved[0] == 0, "a save that does not get its place is not called saved, and is still due"); check(int(Save._read(Save.path()).stats.rides) == 61, "the one before is untouched")
	Save.load_game(); check(rides() == 62 and whole() and Save.notice == "", "if the program ended now, nothing would be lost", rides()); Save.dirty = true; Save._failed = 0
	var again := []; for i in 4: Save._wait = 0.0; Save._process(0.016); again.append(Save._wait > 1.0 and Save.dirty)
	check(again == [true, true, true, true], "it is tried again and again, a little later each time"); check(said.size() == 1 and said[0].contains("cannot be saved"), "and after the second time the player is told, once", said)
	if hold: hold.close()
	else: FileAccess.set_unix_permissions(Save.folder, 493)
	Save.state.stats.rides = 63; Save._wait = 0.0; Save._process(0.016); check(not Save.dirty and saved[0] == 1 and Save._failed == 0 and int(Save._read(Save.path()).stats.rides) == 63 and not FileAccess.file_exists(Save.path() + ".new"), "as soon as it can, it gets its place"); Bus.saved.disconnect(count); Bus.toast.disconnect(hear)
	# A damaged file that cannot be put aside is not written over either.
	if hold == null:
		world("stuck", "0.21.0"); var torn := write(file("0.21.0"), "{ torn"); write(file("0.21.0", ".bak"), text(played(30))); write(file("0.21.0", ".new"), ""); Save.load_game(); DirAccess.remove_absolute(file("0.21.0", ".new")); write(file("0.21.0", ".new"), text(played(29))); Save._broken.assign([Save.path()]); FileAccess.set_unix_permissions(Save.folder, 365); Save.state.stats.rides = 31
		check(not Save.store() and Save.dirty and FileAccess.get_sha256(Save.path()) == torn and int(Save._read(Save.path() + ".new").stats.rides) == 31, "a damaged file that cannot be moved is not written over: the new save waits beside it"); FileAccess.set_unix_permissions(Save.folder, 493); check(Save.store() and FileAccess.get_sha256(Save.path() + ".damaged") == torn, "until it can")


## The right shape with odd things in it is put right, and nothing that comes out of it can stop the game.
func odd_things() -> void:
	world("odd", "0.21.0"); var words := FileAccess.get_file_as_string("res://tests/fixtures/saves/0.21.0.json"); var n := 0; var bad := []; var city := MuseCityMissions.new()
	for at: Array in inside(JSON.parse_string(words)):
		for odd: Variant in KINDS + [-1.0, 1e300, [[]], { "x": [] }]:
			var d: Dictionary = JSON.parse_string(words); var q: Variant = d; for i in at.size() - 1: q = q[at[i]]
			q[at[-1]] = odd; write(file("0.21.0"), text(d)); Save.load_game(); n += 1; city.load_data(Save.state.muse_city); var s := Save.state
			if not Save._whole(Save._parse(text(s)), true) or rides() == 0 or not (s.at.is_empty() or s.at.size() == 4 and s.at.all(Save._real)) or not s.items.all(func(v: Variant) -> bool: return v is String) or not s.home.things.values().all(func(a: Variant) -> bool: return a is Array and a.size() == 8 and a[0] is String): bad.append([at, odd])
	check(bad.is_empty() and n > 500, "odd things inside are put right, and the rest of the game is there", bad if bad else "%d files" % n); city.free()
	# And what goes wrong in the game itself does not get into the file: where nobody can be, or something missing.
	print("(The next two errors are made on purpose.)"); world("odd2", "0.21.0"); Save.state = Save.clean(played(70)); Save.state.at = [NAN, NAN, NAN, 0.0]; var ok := Save.store(); Save.load_game(); check(ok and rides() == 70 and Save.has("hat_cone") and Save.state.at.is_empty() and Save.notice == "", "a place that is none is not remembered, and everything else is", Save.state.at)
	Save.state.erase("rings"); ok = Save.store(); Save.load_game(); check(ok and rides() == 70 and Save.state.rings is Array and Save.notice == "", "what is missing is added before it is written")
## The way to everything that lies inside lists, missions, home and city: there the shape alone says nothing.
func inside(d: Variant, at := []) -> Array:
	var out := []; var deep: bool = at.size() > 1 or (at.size() == 1 and at[0] in ["missions", "muse_city", "dyes", "dyes2"]) or (at.size() == 1 and d is Array)
	if d is Dictionary: for k: String in d: if deep and not (at.size() == 1 and at[0] in ["settings", "stats", "outfit", "outfit2"]): out.append(at + [k])
	if d is Dictionary: for k: String in d: if d[k] is Dictionary or d[k] is Array: out.append_array(inside(d[k], at + [k]))
	if d is Array: for i in d.size(): out.append(at + [i]); if d[i] is Dictionary or d[i] is Array: out.append_array(inside(d[i], at + [i]))
	return out


# ---- what a power cut does. Run "--part write", stop the program the hard way, then run "--part read" with the same HOME.
func part_write() -> void:
	Save.root = "user://v21-save-cut"; Save.folder = Save.root + "/0.21.0"; Save.load_game(); if not Save.has("hat_cone"): Save.state = Save.clean(played(0))
	while true:
		for i in 25: Save.state.stats.rides = rides() + 1; print("KEPT %d" % rides() if Save.store() else "NOT KEPT %d" % rides())
		await get_tree().process_frame
func part_read() -> void:
	Save.root = "user://v21-save-cut"; Save.folder = Save.root + "/0.21.0"; Save.load_game(); print("READ %d %s files %s notice [%s]" % [rides(), "whole" if Save.has("hat_cone") and Save.state.pets.has("gnome") else "LOST", str(DirAccess.get_files_at(Save.folder)), Save.notice]); get_tree().quit()


## A write that fails must not cost the save, or the copy.
func full_disk() -> void:
	world("disk", "0.21.0"); Save.state = Save.clean(played(50)); Save.store(); Save.state.stats.rides = 51; Save.store(); var now := FileAccess.get_sha256(Save.path()); var before := FileAccess.get_sha256(Save.path() + ".bak")
	DirAccess.make_dir_absolute(Save.path() + ".new"); Save.state.stats.rides = 52; Save.dirty = true; check(not Save.store() and Save.dirty, "a save that cannot be written is not counted as written")
	check(FileAccess.get_sha256(Save.path()) == now and FileAccess.get_sha256(Save.path() + ".bak") == before, "and the last save and its copy stay as they were")
	Save._wait = 0.0; Save._process(0.016); check(Save._wait > 1.0, "it is tried again a little later, not in every frame", Save._wait); DirAccess.remove_absolute(Save.path() + ".new"); Save._wait = 0.0; Save._process(0.016); Save.load_game(); check(rides() == 52, "and works as soon as it can", rides()); Save.dirty = false


## A build under test may go on from real releases, but no release goes on from a build under test.
func trial_builds() -> void:
	for mine: String in ["0.21.0-rc1", "0.21.0+qa"]: world("trial" + mine, mine); write(file("0.20.0"), text(played(20))); Save.load_game(); check(rides() == 20, "%s goes on from 0.20.0" % mine, rides())
	world("final", "0.21.0"); write(file("0.21.0-rc1"), text(played(1))); write(file("0.20.0"), text(played(20))); Save.load_game(); check(rides() == 20, "0.21.0 does not go on from 0.21.0-rc1", rides())
	Save.folder = "user://test-saves-elsewhere"; check(Save.older_versions().is_empty(), "the folder for tests never looks at real versions")
