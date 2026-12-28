class_name NibbleJobs extends Node
## Four small jobs in New Nibbling: the stories in the alleys, ten doorbells against the clock, the rubber ducks that have walked off, and the cheeses that roll down the hill. Each player has their own count and their own prize; only the ducks count for both.

signal changed
const NEED := { "tales": 12, "bells": 10, "ducks": 8, "cheese": 8 }
const IDS := { "tales": "nib_tales", "bells": "nib_bells", "ducks": "nib_ducks", "cheese": "nib_cheese" }
const TITLE := { "tales": "Alley tales", "bells": "Doorbell dash", "ducks": "Duck rescue", "cheese": "Cheese roll" }
const PRIZE := { "tales": "hat_story", "bells": "hat_bell", "ducks": "hat_duck", "cheese": "hat_cheese" }
const DASH := 90.0				# seconds for ten doors
var fun: NibbleFun
var main: Main
var boards := {}				# job -> the board with its strip of stars
var _have: Array[Dictionary] = [{}, {}]		# player -> job -> how many; for the tales their names
var _won: Array[Array] = [[], []]
var _now: Array[String] = ["", ""]
var _aim: Array[Dictionary] = [{}, {}]		# where the map points, looked up twice a second
var _dash: Array[Dictionary] = [{}, {}]		# player -> {"t": seconds left, "rung": {door: true}}


static func register_data() -> void:
	for d: Array in [["hat_story", "hat_cone", "The Bright Idea", "Somebody is missing a lampshade.", "Twelve stories in the alleys of New Nibbling.", 1.655, 1.0, [-4, 0, 5]], ["hat_bell", "hat_cone", "The Ding-Dong", "It rings when you nod.", "Ring ten doorbells in New Nibbling before the street wakes up.", 1.655, 1.0, [-6, 0, 3]],
			["hat_duck", "hat_crown", "The Quack", "It knows the way to the pond.", "Bring the rubber ducks back to the pond in Central Snack.", 1.655, 0.95, [-4, 0, 2]], ["hat_cheese", "hat_crown", "The Big Slice", "Mice follow at a distance.", "Catch eight cheeses on Cheese Hill.", 1.655, 1.0, [-5, 0, 4]]]:
		if not Packs._mesh.has("nibbling/" + String(d[0])): Packs._mesh["nibbling/" + String(d[0])] = NibbleFun.mesh(d[0])
		if Data.items.has(d[0]): continue
		var i: Dictionary = Data.items[d[1]].duplicate(true); i.id = d[0]; i.name = d[2]; i.joke = d[3]; i.hint = d[4]; i.wear = { "pack": "nibbling", "mesh": d[0], "at": [0, d[5], -0.015], "k": d[6], "turn": d[7], "bone": "head" }; Data.items[i.id] = i; Data.item_order.append(i.id)
	for d: Array in [["tales", "Find twelve little stories in the alleys.", "Every alley has a story. Now you are in one.", "In the alleys behind the houses of New Nibbling."], ["bells", "Ring ten different doorbells in 90 seconds.", "The whole street is awake. Run!", "At the board where the doors are closest together."],
			["ducks", "Throw eight lost rubber ducks into the pond.", "All ducks in a row. At last.", "They are somewhere around the pond in Central Snack."], ["cheese", "Catch eight cheeses that roll down the hill.", "You smell wonderful.", "Pull the lever on Cheese Hill in Central Snack."]]:
		Data.missions[IDS[d[0]]] = { "id": IDS[d[0]], "name": TITLE[d[0]], "ask": d[1], "done": d[2], "count": NEED[d[0]], "reward": PRIZE[d[0]], "kind": "city", "place": "city", "where": d[3] }


	Data.missions["nib_all_tales"] = { "id": "nib_all_tales", "name": "Every alley tale", "ask": "Find all 23 stories.", "done": "There is no alley you do not know.", "count": 23, "reward": "", "kind": "city", "place": "city", "where": "There are more than twelve.", "after": "There is no alley you do not know." }


func setup(f: NibbleFun) -> void:
	fun = f; main = f.main
	for job: String in NEED:
		var q: Array = fun.plan.boards.get("job_" + job, []); if q.is_empty(): continue
		boards[job] = Signs.on_posts(fun, "job_" + job, Vector3(q[0], q[1], q[2]), q[3], 1.02, q[4])
		var t := DumpThing.make(fun, "Board_" + job, Vector3(q[0], float(q[1]) + 1.0, q[2])); t.usable(_words.bind(job), start.bind(job), 2.6)
	load_data(Save.state.get("nibbling", {})); refresh()


func count(who: int, job: String) -> int: return fun.loose.safe.size() if job == "ducks" else _have[who].get(job, []).size() if job == "tales" else int(_have[who].get(job, 0))
func has(who: int, tale: String) -> bool: return _have[who].get("tales", []).has(tale)
func won(who: int, job: String) -> bool: return _won[who].has(job)
func doing(who: int) -> String: return _now[who]
func dashing(who: int) -> bool: return not _dash[who].is_empty()


func _words(h: Human, job: String) -> String:
	if job == "bells": return "Go! Go! Go!" if dashing(h.player) else ("Ring them all again" if won(h.player, job) else "Start: Doorbell dash")
	var n := count(h.player, job); return ("Go on: %d of %d" % [n, NEED[job]] if n < NEED[job] else "Look for the rest: %d of 23" % n if job == "tales" and n < 23 else "Once more" if job == "ducks" else "All 23 found!") if n else "Start: " + String(TITLE[job])


## Whoever reads the board starts; whoever has already begun is told how far they are.
func start(h: Human, job: String) -> void:
	_now[h.player] = job
	match job:
		"bells": _dash[h.player] = { "t": DASH, "rung": {}, "said": 99 }; Sfx.play("city_bell", h.global_position, 0.0, 1.3); fun.tell(h, "Ten different doorbells in 90 seconds. Go!", 3.0)
		"ducks":
			if fun.loose.safe.size() >= int(NEED.ducks): fun.loose.ducks_off(); fun.tell(h, "They have walked off again. All of them.", 4.0)
			else: fun.tell(h, "%s: %s" % [TITLE.ducks, _left(h.player, job)], 4.0)
		_: fun.tell(h, "%s: %s" % [TITLE[job], _left(h.player, job)], 4.0)
	_note(job); keep()
func _left(who: int, job: String) -> String: var n := count(who, job); return "%d of %d. %s" % [n, NEED[job], Data.missions[IDS[job]].ask] if n else String(Data.missions[IDS[job]].ask)


# ---- the four of them ----------------------------------------------------------------------------------------------------
## A story has been found. Returns whether it was a new one.
func tale(h: Human, id: String, title: String) -> bool:
	if has(h.player, id): return false
	(_have[h.player].get_or_add("tales", []) as Array).append(id); var n := count(h.player, "tales"); _now[h.player] = "tales" if n < 23 else ""; Sfx.play("dump_ding", h.global_position, -2.0); Fx.burst(main.world, h.global_position + h.facing() * 0.9 + Vector3.UP * 1.5, 22, 1.0, Vector2(0.07, 0.07), 3.0, 55.0, [Color(1.0, 0.80, 0.25), Color(1.0, 0.94, 0.62), Color(0.95, 0.55, 0.35)], -6.0, true)
	if n == NEED.tales: _finish(h, "tales")
	elif n == 23:
		Fx.confetti(main.world, h.global_position + Vector3.UP * 2.0); Sfx.play("city_clap", h.global_position); fun.tell(h, "All 23 of them! There is no alley you do not know.", 6.0)
		Save.state.missions["nib_all_tales"] = { "done": true, "count": 23, "best": 0.0 }
		if main.house: main.house.deliver("nib_all_tales")
	else: fun.tell(h, "%s! Story %d of %d." % [title, n, NEED.tales if n < NEED.tales else 23], 3.4)
	if not Save.state.missions.get("nib_all_tales", {}).get("done", false): Save.state.missions["nib_all_tales"] = { "done": false, "count": maxi(count(0, "tales"), count(1, "tales")), "best": 0.0 }
	_note("tales"); keep(); return true


## Somebody has rung. During a dash each door counts once.
func rang(h: Human, door: int) -> bool:
	var d := _dash[h.player]; if d.is_empty(): return false
	if d.rung.has(door): fun.tell(h, "That one was already awake!", 1.6); return true
	d.rung[door] = true; var n: int = d.rung.size(); _have[h.player]["bells"] = maxi(int(_have[h.player].get("bells", 0)), mini(n, NEED.bells - 1)); Sfx.play("dump_ding", h.global_position, -8.0, 0.8 + 0.06 * n)
	if n >= int(NEED.bells): _dash[h.player] = {}; _finish(h, "bells"); fun.toys.doors_open(h)
	else: fun.tell(h, "%d of %d.  %d seconds left." % [n, NEED.bells, ceili(d.t)], 2.2)
	_note("bells"); keep(); return true


## A duck is back in the water: both of them have helped.
func duck(h: Human) -> void:
	var n := fun.loose.safe.size(); for q in Human.all: if is_instance_valid(q): _now[q.player] = "ducks" if n < int(NEED.ducks) and (q == h or _now[q.player] in ["", "ducks"]) else "" if _now[q.player] == "ducks" else _now[q.player]
	if n == int(NEED.ducks):
		for q in Human.all: if is_instance_valid(q): _finish(q, "ducks")
	elif h: fun.tell(h, "Splash! Duck %d of %d." % [n, NEED.ducks] if n < int(NEED.ducks) else "Splash! That one was not even missing yet.", 2.8)
	_note("ducks"); keep()


func cheese(h: Human) -> void:
	_now[h.player] = "cheese"; var n := count(h.player, "cheese") + 1; _have[h.player]["cheese"] = n
	if n >= int(NEED.cheese): _finish(h, "cheese"); _have[h.player]["cheese"] = 0
	else: fun.tell(h, "Got one! %d of %d." % [n, NEED.cheese], 2.2)
	_note("cheese"); keep()


func _physics_process(dt: float) -> void:
	for who in 2:
		var d := _dash[who]; if d.is_empty(): continue
		var h := fun.human(who); d.t -= dt; var s := ceili(d.t)
		if h == null or d.t <= 0.0:
			_dash[who] = {}; _now[who] = ""; refresh()
			if h: Sfx.play("city_over", h.global_position, -4.0); fun.tell(h, "Time! %d of %d. The street has turned over and gone back to sleep." % [d.rung.size(), NEED.bells], 5.0)
			continue
		if s in [30, 15, 10, 5, 4, 3, 2, 1] and s != d.said: d.said = s; Sfx.play("city_tick", h.global_position, -8.0, 1.0 + (0.3 if s < 6 else 0.0)); fun.tell(h, "%d seconds!" % s if s > 1 else "One second!", 1.0)


func _finish(h: Human, job: String) -> void:
	var first := not won(h.player, job); if _now[h.player] == job: _now[h.player] = ""
	if first: _won[h.player].append(job)
	Save.state.missions[IDS[job]] = { "done": true, "count": NEED[job], "best": 0.0 }; Fx.confetti(main.world, h.global_position + Vector3.UP * 2.0); Sfx.play("dump_ding", h.global_position, 0.0, 0.8); Sfx.play("city_clap", h.global_position, -4.0); fun.tell(h, String(Data.missions[IDS[job]].done), 5.0)
	if first and Data.items.has(PRIZE[job]): main.give(PRIZE[job], h)
	if main.house: main.house.deliver(IDS[job])


## What the list of things to do says: how far whoever is further has got.
func _note(job: String) -> void:
	var id: String = IDS[job]; if not Save.state.missions.get(id, {}).get("done", false): Save.state.missions[id] = { "done": false, "count": mini(maxi(count(0, job), count(1, job)), NEED[job]), "best": 0.0 }
	Bus.mission_changed.emit(id); refresh(); changed.emit()
func refresh() -> void: for job: String in boards: Signs.say(boards[job], DumpJobs.rows_for(NEED[job], [0, 1].map(func(who: int) -> int: return mini(count(who, job), NEED[job]) if count(who, job) or _now[who] == job else -1), Save.state.missions.get(IDS[job], {}).get("done", false)))


## Where a player's job goes on, for their map. Empty: nowhere.
func target(who: int) -> Dictionary:
	var job := _now[who]; var h := fun.human(who); if job == "" or h == null: return {}
	var was := _aim[who]; var now := Time.get_ticks_msec(); if was.get("job", "") == job and now - int(was.t) < 500: return was.to
	var at: Variant = null; var o := h.global_position
	match job:
		"tales": at = fun.talk.nearest(o, fun.talk.tales, func(s: NibbleTalk.Thing) -> bool: return not has(who, s.kind))
		"bells": at = fun.talk.nearest(o, fun.talk.doors, func(s: NibbleTalk.Thing) -> bool: return not _dash[who].rung.has(s.n)) if dashing(who) else null
		"ducks": at = fun.loose.next_duck(o)
		"cheese": at = Vector3(fun.plan.hill.rack[0], fun.plan.hill.rack[1], fun.plan.hill.rack[2])
	var to := { "pos": at, "label": TITLE[job] } if at is Vector3 else {}; _aim[who] = { "job": job, "t": now, "to": to }; return to


# ---- kept in the save ----------------------------------------------------------------------------------------------------
func keep() -> void: Save.state["nibbling"] = save_data(); Save.touch()
func save_data() -> Dictionary:
	var d := { "ducks": fun.loose.safe.duplicate() }; for who in 2: d[str(who)] = { "have": _have[who].duplicate(true), "won": _won[who].duplicate(), "now": _now[who] }
	return d
func load_data(d: Dictionary) -> void:
	var ducks: Variant = d.get("ducks"); if ducks is Array: for v: Variant in ducks: if (v is float or v is int) and int(v) >= 0 and int(v) < fun.loose.ducks.size(): fun.loose.rescued(int(v), null, true)
	for who in 2:
		_have[who] = {}; _won[who] = []; _now[who] = ""; var q: Variant = d.get(str(who)); if not q is Dictionary: continue
		var have: Variant = q.get("have")
		if have is Dictionary:
			for job: String in ["bells", "cheese"]: if have.get(job) is float or have.get(job) is int: _have[who][job] = clampi(int(have[job]), 0, NEED[job] - 1)
			if have.get("tales") is Array:
				_have[who]["tales"] = []
				for v: Variant in have.tales: if v is String and fun.plan.spots.has(v) and v.begins_with("tale_") and not has(who, v): _have[who].tales.append(v)
		if q.get("won") is Array: _won[who] = q.won.filter(func(v: Variant) -> bool: return v is String and NEED.has(v))
		if q.get("now") is String and NEED.has(q.now) and q.now != "bells": _now[who] = q.now
