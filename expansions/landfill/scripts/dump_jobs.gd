class_name DumpJobs extends Node
## The three jobs of the dump: feeding the Muncher, sorting, and finding the golden plungers. Each player has their own count, their own prizes and their own way to go; nothing is lost when one stops half way.

signal changed
const NEED := { "feed": 10, "sort": 8, "plunge": 7 }
const IDS := { "feed": "dump_feed", "sort": "dump_sort", "plunge": "dump_plunge" }
const TITLE := { "feed": "Feed the Muncher", "sort": "Sort it out", "plunge": "Golden plungers" }
const PRIZE := { "feed": "hat_dookie", "sort": "top_binman", "plunge": "hat_plunger" }
const ONE := Color(1.0, 0.88, 0.23)
const TWO := Color(0.45, 0.93, 1.0)
var main: Main
var boards: DumpBoards
var where := {}						# job -> Callable(who) -> Vector3 or null: where it goes on
var _have: Array[Dictionary] = [{}, {}]		# player -> job -> what they have: a number, or the names of the plungers
var _won: Array[Array] = [[], []]
var _now: Array[String] = ["", ""]	# what each of them is at


static func register_data() -> void:
	for d: Array in [["hat_dookie", "hat_crown", "The Crown Dookie", "It is an honour. Nobody else wants it.", "Feed the Muncher at the Number Two Works.", { "pack": "landfill", "mesh": "hat_dookie", "at": [0, 1.63, -0.015], "k": 1.0, "turn": [-7, 0, 4], "bone": "head" }],
			["hat_plunger", "hat_cone", "The Brainstormer", "Unblocks ideas.", "Seven golden plungers on Mount Stinkmore.", { "pack": "landfill", "mesh": "hat_plunger", "at": [0, 1.675, -0.02], "k": 1.3, "turn": [-9, 0, 6], "bone": "head" }],
			["top_binman", "top_sailor", "The Bin Boss", "Seen from space. Smelled from the city.", "Sort the rubbish at the sorting hall.", {}]]:
		if Data.items.has(d[0]): continue
		var i: Dictionary = Data.items[d[1]].duplicate(true); i.id = d[0]; i.name = d[2]; i.joke = d[3]; i.hint = d[4]; if not (d[5] as Dictionary).is_empty(): i.wear = d[5]
		else: i.wear.cloth.base = [0.98, 0.42, 0.03]; i.wear.cloth.trim = [0.86, 0.95, 0.30]
		Data.items[i.id] = i; Data.item_order.append(i.id)
	for d: Array in [["feed", "Throw ten poops into the Muncher.", "It burped. That means thank you.", "Pull the lever at the Number Two Works, or use whatever is lying about."], ["sort", "Throw eight things into the right skip.", "Everything has a place. Even that.", "In front of the sorting hall on the dump."], ["plunge", "Find seven golden plungers.", "Nothing will ever be blocked again.", "All over Mount Stinkmore. One is very high up, one is very wet."]]:
		Data.missions[IDS[d[0]]] = { "id": IDS[d[0]], "name": TITLE[d[0]], "ask": d[1], "done": d[2], "count": NEED[d[0]], "reward": PRIZE[d[0]], "kind": "dump", "place": "landfill", "where": d[3] }


func setup(m: Main, b: DumpBoards) -> void: main = m; boards = b; load_data(Save.state.get("landfill", {})); refresh()


func count(who: int, job: String) -> int: var v: Variant = _have[who].get(job, 0); return v.size() if v is Array else int(v)
func has(who: int, plunger: String) -> bool: return _have[who].get("plunge", []).has(plunger)
func won(who: int, job: String) -> bool: return _won[who].has(job)
func doing(who: int) -> String: return _now[who]


## Whoever reads the board starts; whoever has already begun is told how far they are.
func start(h: Human, job: String) -> void: _now[h.player] = job; tell(h, "%s: %s" % [TITLE[job], _left(h.player, job)]); _note(job); keep()
func _left(who: int, job: String) -> String: var n := count(who, job); return "%d of %d. %s" % [n, NEED[job], Data.missions[IDS[job]].ask] if n else Data.missions[IDS[job]].ask


## One more. Returns whether that was the last one.
func add(h: Human, job: String, n := 1, name_ := "") -> bool:
	var who := h.player; _now[who] = job
	if job == "plunge":
		if has(who, name_): return false
		(_have[who].get_or_add(job, []) as Array).append(name_)
	else: _have[who][job] = count(who, job) + n
	var done: bool = count(who, job) >= int(NEED[job])
	if done: _finish(h, job)
	_note(job); keep(); return done


func _finish(h: Human, job: String) -> void:
	var first := not won(h.player, job); _now[h.player] = ""; if first: _won[h.player].append(job)
	if job != "plunge": _have[h.player][job] = 0		# these can be done again; what has been found stays found
	Save.state.missions[IDS[job]] = { "done": true, "count": NEED[job], "best": 0.0 }; Fx.confetti(main.world, h.global_position + Vector3.UP * 2.0); Sfx.play("dump_ding", h.global_position, 0.0, 0.8); main.ui.tell(h.player, String(Data.missions[IDS[job]].done), 5.0)
	if first and Data.items.has(PRIZE[job]): main.give(PRIZE[job], h)
	if main.house: main.house.deliver(IDS[job])


func tell(h: Human, line: String, secs := 4.0) -> void:
	if main.playing and is_instance_valid(h): main.ui.tell(h.player, line, secs)


## What the list of things to do says: how far whoever is further has got.
func _note(job: String) -> void:
	var id: String = IDS[job]; if not Save.state.missions.get(id, {}).get("done", false): Save.state.missions[id] = { "done": false, "count": mini(maxi(count(0, job), count(1, job)), NEED[job]), "best": 0.0 }
	Bus.mission_changed.emit(id); refresh(); changed.emit()


## A star for everything the two of them have done.
func refresh() -> void: for job: String in boards.jobs: Signs.say(boards.jobs[job], rows(job, [0, 1].map(func(who: int) -> int: return mini(count(who, job), NEED[job]) if count(who, job) or _now[who] == job else -1), Save.state.missions.get(IDS[job], {}).get("done", false)))
## What stands on the strip: how many each of them has, -1 for whoever is not at it. A strip holds twenty signs: two rows of ten stars are too many, then it is a star and a number.
static func rows(job: String, have: Array, done: bool) -> Array: return rows_for(NEED[job], have, done)
static func rows_for(all: int, have: Array, done: bool) -> Array:
	var out := []; var busy := have.filter(func(n: int) -> bool: return n >= 0).size()
	for who in 2:
		if have[who] < 0: continue
		var tint := ONE if who == 0 else TWO; out.append(["P%d" % (who + 1), tint, 1.1])
		if busy * (all + 1) > 20: out.append_array([["star_on", tint, 0.30], [str(have[who]), tint, 0.24]])
		else: for i in all: out.append(["star_on" if i < have[who] else "star_off", tint, 0.30 if i == 0 else 0.14])
	return [out] if out.size() else [[["Done! Play it again?" if done else "Press the button to start", Color(1.0, 0.84, 0.45)]]]


## Where a player's job goes on, for their map. Empty: nowhere.
func target(who: int) -> Dictionary:
	var job := _now[who]; if job == "" or not where.has(job): return {}
	var at: Variant = where[job].call(who); return { "pos": at, "label": TITLE[job] } if at is Vector3 else {}


# ---- kept in the save ----------------------------------------------------------------------------------------------------
func keep() -> void: Save.state["landfill"] = save_data(); Save.touch()
func save_data() -> Dictionary:
	var d := {}; for who in 2: d[str(who)] = { "have": _have[who].duplicate(true), "won": _won[who].duplicate(), "now": _now[who] }
	return d
func load_data(d: Dictionary) -> void:
	for who in 2:
		_have[who] = {}; _won[who] = []; _now[who] = ""; var q: Variant = d.get(str(who)); if not q is Dictionary: continue
		var have: Variant = q.get("have")
		if have is Dictionary:
			for job: String in ["feed", "sort"]: if have.get(job) is float or have.get(job) is int: _have[who][job] = clampi(int(have[job]), 0, NEED[job] - 1)
			if have.get("plunge") is Array:
				_have[who]["plunge"] = []
				for v: Variant in have.plunge: if v is String and DumpToys.PLUNGERS.has(v) and not has(who, v): _have[who].plunge.append(v)
		if q.get("won") is Array: _won[who] = q.won.filter(func(v: Variant) -> bool: return v is String and NEED.has(v))
		if q.get("now") is String and NEED.has(q.now): _now[who] = q.now
