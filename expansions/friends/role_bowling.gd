class_name RoleBowling extends FriendRole
## Bin bowling. Sixty seconds, a car, and everything that stands in the street and falls over: the clock only starts when somebody drives. Whatever goes down quickly after something else counts double, and triple. Two of them play against each other. The table of the best hangs in his shop.
const SECONDS := 60.0
const CHAIN := 1.3				# seconds: until then it still belongs to the one before
const MOST := 5
const ENOUGH := 150				# points, for the lid
const PRIZE := "hat_lid"
const PATIENCE := 150.0			# seconds until somebody has to have found a car
var top: Array = []				# [points, player], the best first, five of them
var on := false
var run_ := false
var left := 0.0
var score: Array[int] = [0, 0]
var things: Array[int] = [0, 0]
var players: Array[Human] = []
var _chain: Array[int] = [0, 0]
var _last: Array[float] = [-9.0, -9.0]
var _tock := 99
var _ball := {}					# player -> where the nearest car is
var _board: Node3D
var _lines: Array[Label3D] = []


func ask(h: Human) -> String:
	if not on: return "Bin bowling"
	return "Stop the game" if players.has(h) else "Play against %s" % WHO[1 - h.player]
func going() -> bool: return super() or on
func has_plans(h: Human) -> bool: return players.has(h)
func start(h: Human) -> void:
	var k := keeper(); if on and players.has(h): _off("The bins breathe again."); return
	if on: players.append(h)
	else:
		on = true; run_ = false; left = PATIENCE; score = [0, 0]; things = [0, 0]; _chain = [0, 0]; players = [h]; _ball.clear(); for o in Human.all: if o != h and o.player < 2 and within(o, 7.0): players.append(o)
	k.tell("rules", 5.0); k.perform("happy", 2.0); k.mood("cheeky", 3.0); Sfx.play("dump_whistle", k.eye(), -4.0, 1.2)
	for p in players: tell(p, "Get into a car. The clock starts when it moves.", 5.0)


func tick(dt: float) -> void:
	if not on: return
	players.assign(players.filter(func(h: Variant) -> bool: return plays(h)))
	if players.is_empty(): _off(""); return
	left -= dt
	if not run_:
		if shops._tick % 30 == 0: for h in players: _ball[h.player] = _car_near(h)
		for h in players: note(h.player, "Find a car" if not _drives(h) else "Ready. Go.")
		if players.any(func(h: Human) -> bool: return _drives(h) and absf(h.city_car.speed) > 1.2): _go()
		elif left <= 0.0: _off("The bins have gone home. Come back any time.")
		return
	var s := ceili(left); if s != _tock:
		_tock = s; for h in players: note(h.player, "%d  ·  %d points" % [s, score[h.player]]); if s <= 5 and s > 0: Sfx.play("city_tick", h.global_position + Vector3.UP, 0.0, 1.0 if s > 1 else 1.4)
	if left <= 0.0: _result()
func _drives(h: Human) -> bool: return h.state == Human.CITY_CAR and is_instance_valid(h.city_car) and h.city_car.driver == h
func _go() -> void:
	run_ = true; left = SECONDS; _tock = 99; if Rumble.now and not Rumble.now.knocked.is_connected(_knocked): Rumble.now.knocked.connect(_knocked)
	for h in players: tell(h, "GO! Everything that falls over counts.", 3.0); Sfx.play("dump_whistle", h.global_position + Vector3.UP, 0.0, 1.0); word("GO", h.global_position + Vector3.UP * 2.6, COLOR[h.player], 2.6, 1.6)
## Down it goes. By nobody in particular: then by whoever drives nearest.
func _knocked(kind: String, who: Human, p: Vector3) -> void:
	if not run_: return
	var far := 14.0; if who == null: for h in players: if _drives(h) and h.global_position.distance_to(p) < far: far = h.global_position.distance_to(p); who = h
	if who == null or not players.has(who): return
	var n := who.player; _chain[n] = mini(_chain[n] + 1, MOST) if shops._t - _last[n] < CHAIN else 1; _last[n] = shops._t; var worth := int(RumbleParts.facts().get(kind, {}).get("points", 10)); var got := worth * _chain[n]; score[n] += got; things[n] += 1; _tock = 99
	Sfx.play("city_coin", p, -4.0, 0.85 + 0.12 * _chain[n]); word("+%d" % got if _chain[n] < 2 else "+%d  ×%d" % [got, _chain[n]], p + Vector3.UP * 1.5, COLOR[n].lightened(0.25), 1.3 + 0.25 * _chain[n], 1.2)
func _result() -> void:
	var win := -1; if players.size() > 1 and score[0] != score[1]: win = 0 if score[0] > score[1] else 1
	for h in players:
		var n := h.player; if score[n] > 0: top.append([score[n], n])
		var place := 0; top.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); if score[n] > 0: place = top.find_custom(func(a: Array) -> bool: return a[0] == score[n] and a[1] == n) + 1
		Sfx.play("city_gong", h.global_position + Vector3.UP, 0.0, 1.2); word("%d" % score[n], h.global_position + Vector3.UP * 2.6, COLOR[n], 3.0, 2.6)
		var line := "%d points, %d things. " % [score[n], things[n]]; if players.size() > 1: line = "Blue %d : %d Orange. %s " % [score[0], score[1], "A draw. Again?" if win < 0 else WHO[win] + " wins."]
		if not Save.has(PRIZE) and score[n] < ENOUGH: line += "With %d there is a lid." % ENOUGH
		elif place == 1 and players.size() == 1: line += "The best ever."
		tell(h, line, 7.0); if win == n or players.size() == 1 and place == 1: Fx.confetti(world(), h.global_position + Vector3.UP * 2.4); Sfx.play("city_clap", h.global_position)
		if score[n] >= ENOUGH and not Save.has(PRIZE): shops.fun.main.give(PRIZE, h)
	if top.size() > 5: top.resize(5)
	shops.keep(); _paint(); if keeper().visible: keeper().tell("over", 5.0)
	_off("")
func _off(line: String) -> void:
	on = false; run_ = false; if Rumble.now and Rumble.now.knocked.is_connected(_knocked): Rumble.now.knocked.disconnect(_knocked)
	for h: Variant in players: if is_instance_valid(h): note(h.player, ""); if line != "": tell(h, line, 3.4)
	players.clear(); _ball.clear()


## The nearest car that stands about and that nobody sits in: at the kerb, or wherever somebody has left one.
func _car_near(h: Human) -> Vector3:
	if h.state == Human.CITY_CAR: return Vector3.INF
	var p := h.global_position; var best := Vector3.INF; var far := 160.0; var t := shops.fun.main.muse_city.traffic if shops.fun.main.muse_city else null; if t == null: return best
	for s in t.kerb.spaces: var at_: Vector3 = s.at.origin; if s.car == null and at_.distance_to(p) < far: far = at_.distance_to(p); best = at_
	for c in shops.all_cars(): if is_instance_valid(c) and c.route.is_empty() and c.driver == null and c.passenger == null and c.global_position.distance_to(p) < far: far = c.global_position.distance_to(p); best = c.global_position
	return best
func target(who: int) -> Dictionary:
	if not on or run_ or not _ball.has(who) or not (_ball[who] as Vector3).is_finite(): return {}
	return { "pos": _ball[who], "label": "A car. Your ball" }


# ---- the table -----------------------------------------------------------------------------------------------------------
func open() -> void:
	_board = Node3D.new(); _board.position = Vector3(-1.30, 2.02, -2.45); _board.rotation.y = 0.16; room().add_child(_board); _board.add_child(piece("score", false)); _lines.clear()
	for i in 6: var l := label("", 0.075 if i else 0.10, Color(1.0, 0.86, 0.36) if i == 0 else Color.WHITE); l.position = Vector3(0.0, 0.335 if i == 0 else 0.175 - 0.122 * (i - 1), 0.040); l.outline_size = 10; l.outline_modulate = Color(0.05, 0.04, 0.10); _board.add_child(l); _lines.append(l)
	_paint()
func _paint() -> void:
	if _lines.is_empty(): return
	_lines[0].text = "BIN BOWLING"
	for i in 5: var on_: bool = i < top.size(); _lines[i + 1].text = "%d.  %s  %d" % [i + 1, WHO[top[i][1]], top[i][0]] if on_ else "%d.  a pigeon  %d" % [i + 1, 50 - 10 * i]; _lines[i + 1].modulate = COLOR[top[i][1]].lightened(0.3) if on_ else Color(0.62, 0.62, 0.72)
func shut() -> void: super(); if _board: _board.queue_free(); _board = null; _lines.clear()
func gone(who: int) -> void: players.assign(players.filter(func(h: Variant) -> bool: return is_instance_valid(h) and h.player != who)); if on and players.is_empty(): _off("")
func save_data() -> Variant: return { "top": top.duplicate(true) }
func load_data(d: Variant) -> void:
	top.clear(); var a: Variant = d.get("top") if d is Dictionary else null; if not a is Array: _paint(); return
	for v: Variant in a: if v is Array and v.size() == 2 and top.size() < 5: var p := whole(v[0], 99999); if p > 0: top.append([p, clampi(whole(v[1]), 0, 1)])
	top.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); _paint()
