extends Node
## Save (autoload): what the player owns, wears and has done. It lives in the native game's own folder and never touches the browser version's save.
## Each version owns its own folder. A new one goes on from the newest older save that can still be read; the files of other versions are only ever read.
## Stable ids are shared with the browser version, so one of its save codes (HUMAN1. or HUMAN2.) can be brought in: it only ever adds.

const SPACE := "human-simulator-native"
const VERSION := 1
var root := "user://saves"
const START := ["top_red", "bot_green", "style_tee_sun", "style_tee_dots", "style_short_plain", "style_short_check", "style_trousers", "style_beanie", "style_sunnies", "style_shoes"]
const FIRST_SHARED := [0, 17, 0]		# before this one every version began anew, on purpose
## What every version since then has written, every time. This is history, so nothing is ever added here: whatever came later may be missing in an older game.
const ALWAYS := {
	"": ["space", "v", "items", "outfit", "outfit2", "pets", "pet", "company", "missions", "settings", "stats", "home", "at", "born", "hour", "crates", "areas", "animals", "ridden", "tasted", "washed", "found", "opened", "rings", "imported", "letters"],
	"outfit": ["hat", "hair", "face", "top", "bottom", "shoes", "hand", "extra"], "outfit2": ["hat", "hair", "face", "top", "bottom", "shoes", "hand", "extra"],
	"settings": ["quality", "edges", "step", "mood", "clock", "sensitivity", "invert_y", "shake", "music", "sfx", "mute", "fov", "fullscreen", "vsync", "goats", "snow", "deep"],
	"stats": ["seconds", "jumps", "flops", "licks", "flings", "butted", "rides", "crashes", "bounces", "zips", "flushes", "swallowed", "spat"],
	"home": ["wall", "things", "given"] }
var folder := "user://saves"
var state := {}
var dirty := false
var notice := ""					# something about the save that the player should hear once they are playing
var _wait := 0.0
var _failed := 0					# how often in a row it could not be written
var _broken: Array[String] = []		# files of this version that are not a whole game: put aside before the first write, never written over


func fresh() -> Dictionary:
	return { "space": SPACE, "v": VERSION, "items": START.duplicate(), "outfit": { "hat": "", "hair": "", "face": "", "top": "top_red", "bottom": "bot_green", "shoes": "", "hand": "", "extra": "" }, "dyes": {}, "dyes2": {}, "outfit2": { "hat": "", "hair": "", "face": "", "top": "top_red", "bottom": "bot_green", "shoes": "", "hand": "", "extra": "" }, "pets": [], "pet": "", "company": [], "missions": {}, "muse_city": {}, "crates": [], "areas": [], "animals": [], "ridden": [], "tasted": [], "washed": [], "found": [], "opened": [], "letters": [], "rings": [], "home": { "things": {}, "given": [], "wall": 0, "palette": {} }, "at": [], "hour": 8.0, "stats": { "jumps": 0, "licks": 0, "flings": 0, "zips": 0, "flops": 0, "bounces": 0, "seconds": 0.0, "rides": 0, "crashes": 0, "butted": 0, "flushes": 0, "swallowed": 0, "spat": 0 },
		"settings": { "quality": "auto", "edges": "fsr2", "step": -1, "mood": "passes", "clock": 1, "sensitivity": 1.0, "invert_y": false, "shake": true, "music": 0.7, "sfx": 0.8, "mute": false, "fov": 68.0, "fullscreen": true, "vsync": true, "goats": "cheeky", "snow": "auto", "deep": "awake", "giant_ocean": "awake", "giant_forest": "awake", "map_zoom_0": 0, "map_zoom_1": 0, "map_show_0": true, "map_show_1": true }, "imported": [], "born": Time.get_unix_time_from_system() }


func _enter_tree() -> void:
	folder = "user://saves/%s" % ProjectSettings.get_setting("application/config/version", "0"); if OS.get_cmdline_user_args().has("--test-save"): folder = "user://test-saves"
	load_game()


func path() -> String: return folder + "/game.json"


func load_game() -> void:
	state = fresh(); notice = ""; _broken = []
	for p in _files(folder):
		var d := _read(p)
		if _whole(d, true):
			state = clean(d); if _broken.size(): notice = "The last save could not be read, so this is the one from just before it."
			return
		_broken.append(p)
	if _go_on_from_earlier(): return
	if _broken.size(): notice = "Your save could not be read, and there is no older one. It has been kept next to the new one."
	if folder.begins_with(root): _settings_from(earlier())


## Where one version keeps its game, the newest first: the save, and the copy before. One that was written but never got its place comes before both, unless somebody has put another file in that place since.
func _files(dir: String) -> Array[String]:
	var p := dir + "/game.json"; var out: Array[String] = []; for f: String in [p, p + ".new", p + ".bak"]: if FileAccess.file_exists(f): out.append(f)
	if out.has(p) and out.has(p + ".new") and FileAccess.get_modified_time(p + ".new") >= FileAccess.get_modified_time(p): out.erase(p); out.insert(1, p)
	return out


## What is in a file, if it is one of ours at all.
func _read(p: String) -> Dictionary: return _parse(FileAccess.get_file_as_string(p))
func _parse(text: String) -> Dictionary:
	var j := JSON.new(); if j.parse(text) != OK or not j.data is Dictionary: return {}
	return j.data if j.data.get("space") is String and j.data.space == SPACE else {}


## The three numbers of a version. Folders with any other name have none, except this version's own: a trial build such as 0.21.0-rc1 may go on from the versions before it, but nobody goes on from a trial build.
static func numbers(version: String, own := false) -> Array:
	var m := RegEx.create_from_string("^(\\d+)\\.(\\d+)\\.(\\d+)" + ("" if own else "$")).search(version); return [int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3))] if m else []


## Older versions with a game that may come along, the newest first. By number, not by date: dates change when a folder is copied.
func older_versions() -> Array:
	var mine := numbers(folder.get_file(), true); if mine.is_empty() or folder.get_base_dir() != root or not DirAccess.dir_exists_absolute(root): return []
	var out := Array(DirAccess.get_directories_at(root)).filter(func(d: String) -> bool: var n := numbers(d); return n.size() == 3 and n < mine and n >= FIRST_SHARED)
	out.sort_custom(func(a: String, b: String) -> bool: return numbers(a) > numbers(b)); return out


## Nothing readable in this version's own folder: the newest older game that is whole comes along. Nothing is written here; the first ordinary save makes this version's own file.
func _go_on_from_earlier() -> bool:
	var damaged := ""
	for version: String in older_versions():
		var files := _files(root + "/" + version)
		for p in files:
			var d := _read(p); if not _whole(d): continue
			state = clean(d)
			if _broken.size() or damaged != "": notice = "The save of %s could not be read, so you go on from %s. The damaged one has been kept." % [folder.get_file() if _broken.size() else damaged, version]
			elif p != files[0]: notice = "The last save of %s could not be read, so this is the one from just before it." % version
			return true
		if files.size() and damaged == "": damaged = version
	return false


## A whole game of ours. Every version writes all that it knows, every time: if something is missing or is of another kind, then this is not what the game has written.
## However well it reads, it must not pass for a save, or what is missing would be gone for good with the next one. In a file of this very version nothing at all may be missing.
func _whole(d: Dictionary, own := false) -> bool:
	var model := fresh()
	for part: String in ALWAYS:		# the whole comes first, so its parts are known to be there
		var want: Dictionary = model[part] if part else model; var got: Dictionary = d[part] if part else d
		for k: String in want:
			if not got.has(k):
				if own or ALWAYS[part].has(k): return false
			elif not _like(got[k], want[k]): return false
	return d.space == SPACE and d.v == VERSION


## The same kind of value. With and without a point is one kind, because JSON does not tell them apart.
static func _like(a: Variant, b: Variant) -> bool:
	if b is int or b is float: return (a is int or a is float) and is_finite(a)
	return typeof(a) == typeof(b)
static func _real(a: Variant) -> bool: return _like(a, 0.0)


## The save of the version played last before this one, or nothing.
func earlier() -> String:
	var best := ""; var when := 0; var all := [root + "/game.json"]		# versions up to 0.5.0 kept theirs here
	if DirAccess.dir_exists_absolute(root): for d in DirAccess.get_directories_at(root): all.append("%s/%s/game.json" % [root, d])
	for p: String in all: if p != path() and FileAccess.file_exists(p) and FileAccess.get_modified_time(p) > when: when = FileAccess.get_modified_time(p); best = p
	return best


func _settings_from(p: String) -> void:
	if p != "": state.settings = clean(_read(p)).settings


## Anything missing, damaged or unknown is put right; ids that this version does not know are kept, not thrown away.
func clean(d: Dictionary) -> Dictionary:
	var s := fresh()
	for k in ["items", "pets", "company", "crates", "areas", "animals", "ridden", "tasted", "washed", "found", "opened", "rings", "imported", "letters"]:
		if d.get(k) is Array: for v in d[k]: if v is String and not s[k].has(v): s[k].append(v)
	for k in ["outfit", "outfit2", "settings", "stats"]:
		if d.get(k) is Dictionary: for q in s[k]: if d[k].has(q) and _like(d[k][q], s[k][q]): s[k][q] = d[k][q]
	if d.get("stats") is Dictionary: for q: Variant in d.stats: if q is String and not s.stats.has(q) and _real(d.stats[q]): s.stats[q] = d.stats[q]		# counters that begin with the first time, such as the snowballs: a game may well be without them, but whoever has them keeps them
	for o: Dictionary in [s.outfit, s.outfit2]: for slot in o: if o[slot] != "" and not s.items.has(o[slot]): o[slot] = ""
	if d.get("missions") is Dictionary:
		for m in d.missions:
			var q: Variant = d.missions[m]; if q is Dictionary: s.missions[m] = { "done": bool(q.done) if q.get("done") is bool or _real(q.get("done")) else false, "count": int(q.count) if _real(q.get("count")) else 0, "best": float(q.best) if _real(q.get("best")) else 0.0 }
	if d.get("muse_city") is Dictionary: s.muse_city = d.muse_city.duplicate(true)
	if d.get("landfill") is Dictionary: s.landfill = d.landfill.duplicate(true)
	if d.get("unplace") is Dictionary: s.unplace = d.unplace.duplicate(true)
	if d.get("nibbling") is Dictionary: s.nibbling = d.nibbling.duplicate(true)
	if d.get("friend_shops") is Dictionary: s.friend_shops = d.friend_shops.duplicate(true)
	for key: String in ["dyes", "dyes2"]:
		if d.get(key) is Dictionary:
			for id in d[key]:
				if id is String and d[key][id] is String and (id == "body" or s.items.has(id)) and StylePalette.valid(d[key][id]) and d[key][id] != "":
					s[key][id] = d[key][id]
	for mission: String in Data.style_rewards:
		if s.missions.get(mission, {}).get("done", false):
			for id: String in Data.style_rewards[mission]:
				if not s.items.has(id): s.items.append(id)
	if d.get("pet") is String and s.pets.has(d.pet): s.pet = d.pet
	if not d.has("company") and s.pet != "": s.company = [s.pet]		# saves from the browser know only one
	s.company = s.company.filter(func(p: String) -> bool: return s.pets.has(p))
	if d.get("at") is Array and d.at.size() == 4 and d.at.all(_real): s.at = d.at
	if d.get("home") is Dictionary: for k in s.home: if _like(d.home.get(k), s.home[k]): s.home[k] = d.home[k].duplicate(true) if d.home[k] is Array or d.home[k] is Dictionary else d.home[k]
	s.home.given = s.home.given.filter(func(v: Variant) -> bool: return v is String)
	for id in s.home.things.keys(): var a: Variant = s.home.things[id]; if not (a is Array and a.size() == 8 and a[0] is String and a.slice(1).all(_real)): s.home.things.erase(id)		# what it is, where it stands and how it is turned
	var paint := {}
	for part in s.home.palette:
		if part is String and StylePalette.HOUSE_PARTS.has(part) and s.home.palette[part] is String and StylePalette.valid(s.home.palette[part]) and s.home.palette[part] != "":
			paint[part] = s.home.palette[part]
	s.home.palette = paint
	if d.get("home") is Dictionary and d.home.get("told") is bool and d.home.told: s.home.told = true
	if _real(d.get("born")): s.born = d.born
	if _real(d.get("hour")): s.hour = fposmod(float(d.hour), 24.0)
	if d.get("settings") is Dictionary and not d.settings.has("clock"): s.settings.mood = "passes"		# before 0.11.0 the time of day stood still, because there was no other way
	return s


## Writes everything into a new file, looks whether it is all there, and only then puts it in its place, with the one before as its copy. Until that has worked the save is still due, and at every moment one whole game is on the disk.
func store() -> bool:
	dirty = true; DirAccess.make_dir_recursive_absolute(folder); _put_aside(); state.v = VERSION; var t := path() + ".new"; var text := JSON.stringify(state, "\t")
	if not _whole(_parse(text), true): push_error("the save would not have been whole, so it was put right first"); text = JSON.stringify(clean(state), "\t")		# whatever is written here must be readable next time
	var f: FileAccess = null if _broken.has(t) else FileAccess.open(t, FileAccess.WRITE)
	if f == null: push_warning("could not write the save"); return false
	f.store_string(text); f.close()
	if FileAccess.get_file_as_string(t) != text: push_warning("the save was not written completely, so the one before it stays"); return false		# a full disk must not cost both the save and its copy
	if _broken.size(): push_warning("a damaged save cannot be put aside yet, so the new one waits beside it"); return false
	if FileAccess.file_exists(path()): DirAccess.rename_absolute(path(), path() + ".bak")
	if DirAccess.rename_absolute(t, path()) != OK: push_warning("the save is written, but does not get its place yet"); return false
	dirty = false; Bus.saved.emit(); return true


## What is not a whole game stays on the disk under another name, so that it can still be mended, and so that it never takes the place of the good copy.
func _put_aside() -> void:
	for p: String in _broken.duplicate():
		var to := p + ".damaged"; var n := 1
		while FileAccess.file_exists(to) or DirAccess.dir_exists_absolute(to): n += 1; to = "%s.damaged%d" % [p, n]
		if not FileAccess.file_exists(p) or DirAccess.rename_absolute(p, to) == OK: _broken.erase(p)


func touch() -> void: dirty = true; _wait = 0.6


func _process(dt: float) -> void:
	if not get_tree().paused: state.stats.seconds += dt
	if dirty:
		_wait -= dt
		if _wait <= 0.0:
			if store(): _failed = 0
			else:
				_wait = 5.0; _failed += 1		# not every frame
				if _failed == 2: Bus.toast.emit("Your game cannot be saved right now. Is the disk full? It keeps trying.", "")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not state.is_empty() and is_inside_tree(): store()


func has(id: String) -> bool: return state.items.has(id)


func unlock(id: String) -> bool:
	if has(id): return false
	state.items.append(id); touch(); Bus.item_unlocked.emit(id); return true


## The second player has clothes of their own, out of the same wardrobe.
func wear(slot: String, id: String, who := 0) -> void:
	if who not in [0, 1] or not Data.SLOTS.has(slot): return
	if id != "" and (not has(id) or not Data.items.has(id) or Data.items[id].slot != slot): return
	var o: Dictionary = state.outfit if who == 0 else state.outfit2
	o[slot] = id; touch(); Bus.outfit_changed.emit(who)


func dye_for(id: String, who := 0) -> String:
	return (state.dyes if who == 0 else state.dyes2).get(id, "")


func dye(id: String, color: String, who := 0) -> bool:
	if who not in [0, 1] or not StylePalette.valid(color) or not StylePalette.dyeable(id) or (id != "body" and not has(id)): return false
	var d: Dictionary = state.dyes if who == 0 else state.dyes2
	if color == "": d.erase(id)
	else: d[id] = color
	touch(); Bus.outfit_changed.emit(who)
	return true


func _ready() -> void:
	Bus.mission_changed.connect(_style_mission)


func _style_mission(id: String) -> void:
	if not state.missions.get(id, {}).get("done", false): return
	for reward: String in Data.style_rewards.get(id, []):
		if unlock(reward): Bus.toast.emit("New clothes!  " + Data.items[reward].name, "item")


func reset() -> void:
	var keep: Dictionary = state.settings; state = fresh(); state.settings = keep; store()


# ---- bringing things over from the browser version ---------------------------------------------------------------
static func crc32(text: String) -> String:
	var c := 0xffffffff
	for b in text.to_utf8_buffer():
		c ^= b
		for k in 8: c = (c >> 1) ^ (0xedb88320 if c & 1 else 0)
	return "%08x" % (c ^ 0xffffffff)


## Reads a HUMAN1. or HUMAN2. code. Returns the browser save, or an empty dictionary if the code is damaged or not one of ours.
static func read_code(code: String) -> Dictionary:
	var t := code.strip_edges().replace(" ", "").replace("\n", "").replace("\r", "").replace("\t", ""); var p := t.split(".")
	if p.size() != 3 or not p[0] in ["HUMAN1", "HUMAN2"] or crc32(p[1]) != p[2].to_lower(): return {}
	var b := p[1].replace("-", "+").replace("_", "/")
	while b.length() % 4: b += "="
	var j := JSON.new(); return j.data if j.parse(Marshalls.base64_to_raw(b).get_string_from_utf8()) == OK and j.data is Dictionary else {}


## Adds what a browser save owns. Nothing here is ever taken away or replaced, and the browser save itself is not changed.
func bring_in(code: String) -> Dictionary:
	var d := read_code(code)
	if d.is_empty(): return { "ok": false }
	var added := { "ok": true, "items": 0, "pets": 0, "waiting": 0 }
	for id in d.get("items", []): if id is String and not state.items.has(id): state.items.append(id); added.items += 1
	for id in state.items: if not Data.items.has(id): added.waiting += 1
	for id in d.get("pets", []): if id is String and not state.pets.has(id): state.pets.append(id); added.pets += 1
	if state.pet == "" and state.pets.has("gnome"): state.pet = "gnome"; state.company = ["gnome"]
	if d.has("outfits") and d.outfits is Array and d.outfits.size() and d.outfits[0] is Dictionary:
		var o: Dictionary = d.outfits[0]
		for slot in Data.SLOTS:
			var v = o.get(slot, ""); if v is Array: v = v[0] if v.size() else ""
			if v is String and v != "" and Data.items.has(v) and has(v) and state.outfit[slot] == "": state.outfit[slot] = v
	var tag := code.strip_edges().right(8)
	if not state.imported.has(tag): state.imported.append(tag)
	store(); Bus.outfit_changed.emit(0); Bus.pet_changed.emit(state.pet); return added
