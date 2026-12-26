extends Node
## Save (autoload): what the player owns, wears and has done. It lives in the native game's own folder and never touches the browser version's save.
## Each version owns its own folder. V18 may adopt a compatible V17 save into its new folder; previous files are always left intact.
## Stable ids are shared with the browser version, so one of its save codes (HUMAN1. or HUMAN2.) can be brought in: it only ever adds.

const SPACE := "human-simulator-native"
const VERSION := 1
var root := "user://saves"
const START := ["top_red", "bot_green", "style_tee_sun", "style_tee_dots", "style_short_plain", "style_short_check", "style_trousers", "style_beanie", "style_sunnies", "style_shoes"]
var folder := "user://saves"
var state := {}
var dirty := false
var _wait := 0.0


func fresh() -> Dictionary:
	return { "space": SPACE, "v": VERSION, "items": START.duplicate(), "outfit": { "hat": "", "hair": "", "face": "", "top": "top_red", "bottom": "bot_green", "shoes": "", "hand": "", "extra": "" }, "dyes": {}, "dyes2": {}, "outfit2": { "hat": "", "hair": "", "face": "", "top": "top_red", "bottom": "bot_green", "shoes": "", "hand": "", "extra": "" }, "pets": [], "pet": "", "company": [], "missions": {}, "muse_city": {}, "crates": [], "areas": [], "animals": [], "ridden": [], "tasted": [], "washed": [], "found": [], "opened": [], "letters": [], "rings": [], "home": { "things": {}, "given": [], "wall": 0, "palette": {} }, "at": [], "hour": 8.0, "stats": { "jumps": 0, "licks": 0, "flings": 0, "zips": 0, "flops": 0, "bounces": 0, "seconds": 0.0, "rides": 0, "crashes": 0, "butted": 0, "flushes": 0, "swallowed": 0, "spat": 0 },
		"settings": { "quality": "auto", "edges": "fsr2", "step": -1, "mood": "passes", "clock": 1, "sensitivity": 1.0, "invert_y": false, "shake": true, "music": 0.7, "sfx": 0.8, "mute": false, "fov": 68.0, "fullscreen": true, "vsync": true, "goats": "cheeky", "snow": "auto", "deep": "awake", "giant_ocean": "awake", "giant_forest": "awake", "map_zoom_0": 0, "map_zoom_1": 0, "map_show_0": true, "map_show_1": true }, "imported": [], "born": Time.get_unix_time_from_system() }


func _enter_tree() -> void:
	folder = "user://saves/%s" % ProjectSettings.get_setting("application/config/version", "0"); if OS.get_cmdline_user_args().has("--test-save"): folder = "user://test-saves"
	load_game()


func path() -> String: return folder + "/game.json"


func load_game() -> void:
	state = fresh()
	for p in [path(), path() + ".bak"]:
		if not FileAccess.file_exists(p): continue
		var j := JSON.new(); var d = j.data if j.parse(FileAccess.get_file_as_string(p)) == OK else null
		if d is Dictionary and d.get("space", "") == SPACE: state = clean(d); return
	# A brand-new V20 save retains the compatible V19 world and map preferences.
	if folder == root + "/0.20.0" and not FileAccess.file_exists(path()) and not FileAccess.file_exists(path()+".bak"):
		if adopt_style_save(["0.19.0","0.18.0","0.17.1","0.17.0"]): return
	# A brand-new V19 save may adopt the nearest known compatible release.
	# Never fall back if a V19 primary or backup file already exists.
	if folder == root + "/0.19.0" and not FileAccess.file_exists(path()) and not FileAccess.file_exists(path() + ".bak"):
		if adopt_style_save(["0.18.0", "0.17.1", "0.17.0"]): return
	# Only a brand-new V18 save may adopt a known compatible V17 save.
	if folder == root + "/0.18.0" and not FileAccess.file_exists(path()) and not FileAccess.file_exists(path() + ".bak"):
		if adopt_style_save(): return
	if _compatible_hotfix_save(): return
	if folder.begins_with(root): _settings_from(earlier())


func adopt_style_save(versions: Array = ["0.17.1", "0.17.0"]) -> bool:
	for version: String in versions:
		for suffix: String in ["", ".bak"]:
			var p := root + "/" + version + "/game.json" + suffix
			if not FileAccess.file_exists(p): continue
			var j := JSON.new()
			if j.parse(FileAccess.get_file_as_string(p)) != OK or not j.data is Dictionary: continue
			var old: Dictionary = j.data
			if old.get("space") != SPACE or old.get("v") != VERSION: continue
			if not old.get("items") is Array or not old.get("outfit") is Dictionary or not old.get("outfit2") is Dictionary or not old.get("settings") is Dictionary or not old.get("missions") is Dictionary or not old.get("stats") is Dictionary: continue
			state = clean(old)
			# First edit/store creates the new version save. Old files remain untouched.
			return true
	return false


## 0.17.1 changes only menus and input. Copy a valid compatible 0.17.0 game
## into the new version once; never overwrite or mutate the previous save,
## and never fall back to old game progress if a 0.17.1 file already exists.
func _compatible_hotfix_save() -> bool:
	if str(ProjectSettings.get_setting("application/config/version", "0")) != "0.17.1" or folder != root.path_join("0.17.1"):
		return false
	if FileAccess.file_exists(path()) or FileAccess.file_exists(path() + ".bak"):
		return false
	var previous := root.path_join("0.17.0/game.json")
	for source in [previous, previous + ".bak"]:
		if not FileAccess.file_exists(source): continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(source)) != OK or not j.data is Dictionary: continue
		var old: Dictionary = j.data
		if old.get("space") != SPACE or old.get("v") != VERSION: continue
		if not old.get("items") is Array or not old.get("outfit") is Dictionary or not old.get("outfit2") is Dictionary or not old.get("settings") is Dictionary or not old.get("missions") is Dictionary or not old.get("stats") is Dictionary:
			continue
		state = clean(old)
		# Keep the normal atomic save/backup path; the old version's file
		# and backup were only ever opened for reading.
		if not store(): push_warning("could not store migrated 0.17.1 save; source 0.17.0 is intact")
		return true
	return false


## The save of the version played last before this one, or nothing.
func earlier() -> String:
	var best := ""; var when := 0; var all := [root + "/game.json"]		# versions up to 0.5.0 kept theirs here
	if DirAccess.dir_exists_absolute(root): for d in DirAccess.get_directories_at(root): all.append("%s/%s/game.json" % [root, d])
	for p: String in all: if p != path() and FileAccess.file_exists(p) and FileAccess.get_modified_time(p) > when: when = FileAccess.get_modified_time(p); best = p
	return best


func _settings_from(p: String) -> void:
	if p == "": return
	var j := JSON.new(); if j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary and j.data.get("space", "") == SPACE: state.settings = clean(j.data).settings


## Anything missing, damaged or unknown is put right; ids that this version does not know are kept, not thrown away.
func clean(d: Dictionary) -> Dictionary:
	var s := fresh()
	for k in ["items", "pets", "company", "crates", "areas", "animals", "ridden", "tasted", "washed", "found", "opened", "rings", "imported", "letters"]:
		if d.get(k) is Array: for v in d[k]: if v is String and not s[k].has(v): s[k].append(v)
	for k in ["outfit", "outfit2", "settings", "stats"]:
		if d.get(k) is Dictionary: for q in s[k]: if d[k].has(q) and (typeof(d[k][q]) == typeof(s[k][q]) or (d[k][q] is float and s[k][q] is int) or (d[k][q] is int and s[k][q] is float)): s[k][q] = d[k][q]
	for o: Dictionary in [s.outfit, s.outfit2]: for slot in o: if o[slot] != "" and not s.items.has(o[slot]): o[slot] = ""
	if d.get("missions") is Dictionary: for m in d.missions: if d.missions[m] is Dictionary: s.missions[m] = { "done": bool(d.missions[m].get("done", false)), "count": int(d.missions[m].get("count", 0)), "best": float(d.missions[m].get("best", 0.0)) }
	if d.get("muse_city") is Dictionary: s.muse_city = d.muse_city.duplicate(true)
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
	if d.get("at") is Array and d.at.size() == 4: s.at = d.at
	if d.get("home") is Dictionary: for k in s.home: if typeof(d.home.get(k)) == typeof(s.home[k]) or (d.home.get(k) is float and s.home[k] is int): s.home[k] = d.home[k]
	var paint := {}
	for part in s.home.palette:
		if part is String and StylePalette.HOUSE_PARTS.has(part) and s.home.palette[part] is String and StylePalette.valid(s.home.palette[part]) and s.home.palette[part] != "":
			paint[part] = s.home.palette[part]
	s.home.palette = paint
	if d.get("home") is Dictionary and d.home.get("told", false): s.home.told = true
	if d.get("born") is float or d.get("born") is int: s.born = d.born
	if d.get("hour") is float or d.get("hour") is int: s.hour = fposmod(float(d.hour), 24.0)
	if d.get("settings") is Dictionary and not d.settings.has("clock"): s.settings.mood = "passes"		# before 0.11.0 the time of day stood still, because there was no other way
	return s


func store() -> bool:
	DirAccess.make_dir_recursive_absolute(folder); state.v = VERSION; var t := path() + ".new"; var f := FileAccess.open(t, FileAccess.WRITE)
	if f == null: push_warning("could not write the save"); return false
	f.store_string(JSON.stringify(state, "\t")); f.close()
	if FileAccess.file_exists(path()): DirAccess.rename_absolute(path(), path() + ".bak")
	var ok := DirAccess.rename_absolute(t, path()) == OK; dirty = false; Bus.saved.emit(); return ok


func touch() -> void: dirty = true; _wait = 0.6


func _process(dt: float) -> void:
	if not get_tree().paused: state.stats.seconds += dt
	if dirty:
		_wait -= dt
		if _wait <= 0.0: store()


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
