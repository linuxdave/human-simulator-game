class_name NibbleTalk extends Node
## Everything in New Nibbling that answers: the people behind the doors, bins, telephones, stalls, benches, and the stories in the alleys. Where they are stands in data/city_dress/fun.json, what they say in data/city_dress/hand.json.

class Thing:
	var kind := ""
	var at := Vector3.ZERO			# on the ground before it, where one stands
	var yaw := 0.0					# which way its front looks
	var n := 0						# which one of its kind
	var trade := ""
	var far := 1.5
	var asked := 0					# how often in a row
	var last := -99.0
	var seat := []					# where one sits, which way one looks, where one stands afterwards
	func out() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))

const CELL := 8.0
const PATIENCE := 40.0				# after so many seconds nobody remembers that you have rung before
var fun: NibbleFun
var words: Dictionary
var doors: Array[Thing] = []
var tales: Array[Thing] = []
var _grid := {}
var _line := {}
var _now := 0.0
var _book := {}						# the seats of the townspeople, by where they are


func setup(f: NibbleFun) -> void:
	fun = f; words = Data.read("city_dress/hand")
	for q: Array in fun.plan.doors: var t := put("door", Vector3(q[0], q[1], q[2]), q[3], doors.size(), float(words.doors.far)); t.trade = q[4]; doors.append(t)
	for k: String in fun.plan.spots:
		var i := 0; if String(words.kinds[k].get("ask", "")) == "": continue
		for q: Array in fun.plan.spots[k]: var t := put(k, Vector3(q[0], q[1], q[2]), q[3], i, float(words.kinds[k].far)); i += 1; if k.begins_with("tale_"): tales.append(t)
	for q: Array in fun.talk_later: put(q[0], q[1], q[2], 0, float(words.kinds[q[0]].far))
	for s: Array in fun.gen.cells.seats + fun.shops.seats(): _seat(Transform3D(), s)
	for m in fun.gen.squares: for s: Array in m.seats: _seat(m.global_transform, s)
func _seat(x: Transform3D, s: Array) -> void: var t := put("seat", x * (s[0] as Vector3), atan2(s[1].x, s[1].z), 0, float(words.seats.far)); t.seat = [t.at, x.basis * (s[1] as Vector3), x * (s[2] as Vector3)]


func put(kind: String, at: Vector3, yaw: float, n: int, far: float) -> Thing: var t := Thing.new(); t.kind = kind; t.at = at; t.yaw = yaw; t.n = n; t.far = far; (_grid.get_or_add(_cell(at), []) as Array).append(t); return t
func _cell(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / CELL), floori(p.z / CELL))
func _physics_process(dt: float) -> void: _now += dt


## The nearest thing that this player can touch from here; what they look at goes first, and a seat last.
func reach(h: Human) -> Thing:
	var p := h.global_position; var f := h.facing(); var c := _cell(p); var best: Thing = null; var least := INF
	for i: int in [-1, 0, 1]: for j: int in [-1, 0, 1]: for t: Thing in _grid.get(c + Vector2i(i, j), []):
		var d := t.at - p; if absf(d.y) > 1.3: continue
		d.y = 0.0; var far := d.length(); if far > t.far: continue
		var s := far - 0.45 * d.dot(f) / maxf(far, 0.05) + (0.35 if t.kind == "seat" else 0.0); if s < least and (t.kind != "seat" or not taken(t)): least = s; best = t
	return best


## The nearest door nobody has rung yet, or the nearest story somebody does not know: for the map.
func nearest(o: Vector3, list: Array[Thing], wanted: Callable) -> Variant:
	var best: Variant = null; var far := INF
	for t in list: var d := t.at.distance_squared_to(o); if d < far and wanted.call(t): far = d; best = t.at
	return best


func ask(t: Thing) -> String:
	var other := fun.toys.words(t); if other != "": return other
	if t.kind == "door": return "Knock" if t.n % 4 == 3 else String(words.doors.ask)
	return String(words.seats.ask if t.kind == "seat" else words.kinds[t.kind].ask)


func answer(h: Human, t: Thing) -> void:
	if t.kind == "seat": _sit(h, t); return
	if _now - t.last > PATIENCE: t.asked = 0
	t.asked += 1; t.last = _now; if t.kind == "door": _ring(h, t); return
	var k: Dictionary = words.kinds[t.kind]; var hand := t.at + Vector3.UP * 1.0; if k.has("noise"): Sfx.play(k.noise[0], hand, float(k.noise[1]), float(k.noise[2]) * randf_range(0.96, 1.05))
	if k.has("do"): var what := "do_" + String(k["do"]); (fun.shops if fun.shops.has_method(what) else fun.toys).call(what, h, t)
	if k.has("out") and randi() % int(k.every) == 0: _throw(k.out[randi() % k.out.size()], t, 0.95, 1.5, 4.2)
	if k.has("tale") and fun.jobs.tale(h, t.kind, k.tale): await fun.wait(3.2); if not is_instance_valid(h) or h.global_position.distance_to(t.at) > 9.0: return
	if k.has("say") and not k.get("do", "") in fun.toys.SPEAK: fun.tell(h, say(t.kind, k.say), 3.4)


## The lines of one kind go round, one after the other: at the next bin it is another sandwich.
func say(of: String, lines: Array) -> String: var i: int = _line.get(of, randi() % lines.size()); _line[of] = i + 1; return String(lines[i % lines.size()])
func _throw(what: String, t: Thing, high: float, out: float, up: float) -> void: var side := Vector3(t.out().z, 0, -t.out().x) * randf_range(-0.9, 0.9); fun.loose.pop(what, t.at + Vector3.UP * high - t.out() * 0.1, t.out() * out * randf_range(0.8, 1.2) + side + Vector3.UP * up)


# ---- doors ---------------------------------------------------------------------------------------------------------------
## Somebody is at home everywhere. Whoever rings three times gets what they have asked for.
func _ring(h: Human, t: Thing) -> void:
	var d: Dictionary = words.doors; var at := t.at + Vector3.UP * 1.2; var knock := t.n % 4 == 3
	Sfx.play("city_knock" if knock else "city_buzz" if t.n % 7 == 2 else "city_bell", at, -2.0, 0.86 + 0.05 * float(t.n % 7)); if fun.jobs.rang(h, t.n): _voice(t, -9.0); return
	await fun.wait(0.75); if not is_instance_valid(h): return
	var hour: float = fun.main.world.mood.hour; var asleep := (hour > 22.5 or hour < 5.5) and t.n % 3 != 0 and t.asked < 3
	if asleep: Sfx.play("city_snore", at, -4.0, 0.85 + 0.06 * float(t.n % 6))
	else: _voice(t, -3.0)
	if t.asked >= 3: t.asked = 0; doors_open(t); fun.tell(h, d.again[2], 3.4); return
	var own: Array = d.trades.get(t.trade, []); var line := String(d.again[t.asked - 2]) if t.asked > 1 else say("night", d.night) if asleep else say("of " + t.trade, own) if own.size() and randf() < 0.55 else say("door", d.any)
	fun.tell(h, line, 3.4); if t.asked == 1 and not asleep and randi() % 6 == 0: doors_open(t)
func _voice(t: Thing, db: float) -> void: var v: Array = words.doors.voices; Sfx.play(v[t.n * 7 % v.size()], t.at + Vector3.UP * 1.3, db, 0.8 + 0.09 * float(t.n % 6))
## The door goes open a crack, and something comes out.
func doors_open(t: Thing) -> void: Sfx.play("city_door", t.at + Vector3.UP, 0.0, randf_range(0.9, 1.1)); Fx.dust(fun.main.world, t.at + t.out() * 0.3 + Vector3.UP * 0.2); _throw(words.doors.goods.get(t.trade, ["boot", "ball", "teapot", "bananas", "bear"][t.n % 5]), t, 1.25, 3.2, 3.0)


# ---- seats ---------------------------------------------------------------------------------------------------------------
## The townspeople keep a book of who sits where. In it a player is somebody like everybody else.
func _entry(t: Thing) -> Dictionary:
	if _book.is_empty() and fun.crowd: for list: Array in fun.crowd.places.values() + [fun.crowd.stays]: for s: Dictionary in list: _book[Vector3i((s.at as Vector3) * 4.0)] = s
	return _book.get(Vector3i(t.at * 4.0), {})
func taken(t: Thing) -> bool: return _entry(t).get("by") != null or Human.all.any(func(h: Human) -> bool: return is_instance_valid(h) and h.state == Human.SIT and is_instance_valid(h.chair) and h.chair.global_position.distance_to(t.at) < 0.35)
func _sit(h: Human, t: Thing) -> void:
	var s := Seat.at(t.seat[0], t.seat[1], t.seat[2]); fun.add_child(s); var e := _entry(t); if not e.is_empty(): e.by = s; s.place = e
	h.sit_down(s); Sfx.play("city_rustle", t.at, -10.0, 0.8); if randf() < 0.5: fun.tell(h, say("seat", words.seats.say), 2.6)
