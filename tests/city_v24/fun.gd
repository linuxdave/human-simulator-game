extends "res://tests/v20_review/base.gd"
## What one can do in New Nibbling, played: the button at doors, bins, benches and stories, the loose things, the four jobs for both players, the toys, and what the save keeps.
##   -- --test-save [--only loose,spots,doors,seats,tales,bells,ducks,cheese,piano,geyser,rocket,round,goals,ship,slips,life,save]
var fun: NibbleFun


func _ready() -> void:
	await boot("NIBBLE"); fun = main.muse_city.fun; main.world.mood.hour = 11.0; await place(main.human, MuseCityPlan.world(MuseCityPlan.read().fountain, 3.6) + Vector3(0, 0, 14.0)); var only := arg("--only", "")
	for part: String in ["loose", "spots", "doors", "seats", "tales", "bells", "ducks", "cheese", "piano", "geyser", "rocket", "round", "goals", "ship", "slips", "life", "save"]: if only == "" or only.split(",").has(part): print("NIBBLE | ---- %s" % part); await call("_" + part)
	done()


func press(h: Human) -> String: var text := offer(h); press_use(h); await ticks(2); return text
func said() -> String: var t: Array = main.ui.toasts.get_children(); return "" if t.is_empty() else String((t[-1] as Node).get_child(0).text)
func hush() -> void: for t in main.ui.toasts.get_children(): t.queue_free()
## In front of a thing, looking at it.
func face_(h: Human, t: NibbleTalk.Thing, far := 0.7) -> void: h.put(t.at + t.out() * far + Vector3.UP * 0.12, t.yaw + PI); still(h); await ticks(24)
func first(kind: String) -> NibbleTalk.Thing: var l := every(kind); return l[0] if l.size() else null
func every(kind: String) -> Array:
	var out := []; for l: Array in fun.talk._grid.values(): for t: NibbleTalk.Thing in l: if t.kind == kind: out.append(t)
	return out
func second() -> Human:
	if not main.duo.on(): main.duo.start(); await ticks(30)
	main.duo.stay = true; return main.duo.guest


func _loose() -> void:
	var all: Array[Prop] = fun.loose.all + fun.loose.men + fun.loose.ducks; var was := {}; for p in all: was[p] = p.home.origin
	await ticks(420); var gone := []; var awake := 0; for p in all: var d := p.global_position.distance_to(was[p]); if d > 0.5 or p.global_position.y < 2.0: gone.append("%s %.1f m to %s" % [p.kind, d, p.global_position.round()])
	for p in all: if not p.sleeping: awake += 1
	expect(gone.size() <= 6, "what lies about stays where it was put", "%d of %d moved: %s" % [gone.size(), all.size(), gone.slice(0, 8)]); expect(awake < 14, "and goes to sleep", "%d awake" % awake)
	var fallen := fun.loose.men.filter(func(p: Prop) -> bool: return p.global_basis.y.y < 0.9); expect(fallen.is_empty(), "all the chessmen stand", str(fallen.map(func(p: Prop) -> String: return p.kind)))
	for k: String in NibbleLoose.KINDS: var p := Prop.make("nib_" + k, Transform3D()); if p.get_child_count() < 2 or (p.get_child(0) as MeshInstance3D).mesh.get_surface_count() == 0: expect(false, "has a picture and a body: " + k); p.free()
	var h := main.human; for i in 24: fun.loose.pop("ball", h.global_position + Vector3(0, 1.5, 0), Vector3(randf_range(-2, 2), 3, randf_range(-2, 2))); await ticks(3)
	await ticks(90); var left := fun.loose.guests.filter(func(p: Variant) -> bool: return is_instance_valid(p)).size(); expect(left <= NibbleLoose.GUESTS, "there are never too many of those that fly out", str(left))


func _spots() -> void:
	var h := main.human; var bad := []; var quiet := []; var n := 0
	for k: String in fun.plan.spots:
		if String(fun.talk.words.kinds[k].get("ask", "")) == "": continue
		var list := every(k); var got := ""
		for t: NibbleTalk.Thing in list.slice(0, 3):
			await face_(h, t); got = offer(h); if got.ends_with(fun.talk.ask(t)): break
		var t0: NibbleTalk.Thing = fun.hands[0].thing; n += 1; if t0 == null or not got.ends_with(fun.talk.ask(t0)) or t0.kind != k: bad.append("%s: '%s'" % [k, got]); continue
		if k in ["hydrant", "tale_rocket"]: continue
		hush(); await ticks(2); press_use(h); await until(func() -> bool: return said() != "", 420); if said() == "": quiet.append(k)
		if h.state == Human.SIT: h.stand_up()
	expect(bad.is_empty(), "%d kinds of things are offered to whoever stands before them" % n, str(bad)); expect(quiet.is_empty(), "and all of them say something", str(quiet))


func _doors() -> void:
	var h := main.human; var bad := []; var list := fun.talk.doors; var n := 0; hush()
	for i in range(3, list.size(), 41):
		var t := list[i]; await face_(h, t); var got := offer(h); n += 1; if not (got.ends_with("Ring the bell") or got.ends_with("Knock")): bad.append("%d at %s: '%s'" % [i, t.at.round(), got])
	expect(bad.size() <= 1, "%d doors have a bell" % n, str(bad))
	var t := list[44]; await face_(h, t); var was: Variant = fun.loose.guests.back() if fun.loose.guests.size() else null; var lines := []; for i in 3: hush(); await ticks(2); press_use(h); await until(func() -> bool: return said() != "", 300); lines.append(said()); await ticks(30)
	expect(lines[1] == fun.talk.words.doors.again[0] and lines[2] == fun.talk.words.doors.again[2], "whoever rings three times is thrown something", str(lines)); expect(fun.loose.guests.size() > 0 and fun.loose.guests.back() != was, "and it lies there", str(fun.loose.guests.size()))
	main.world.mood.hour = 23.5; var u := list[88 if list[88].n % 3 else 89]; await face_(h, u); hush(); await ticks(3); press_use(h); await until(func() -> bool: return said() != "", 300); expect(fun.talk.words.doors.night.has(said()), "at night they are asleep", said()); main.world.mood.hour = 11.0


func _gets_away(h: Human, to: Vector3) -> bool:
	var stood := h.global_position
	for a: float in [0.0, PI / 2.0, -PI / 2.0, PI]: h.puppet = {"move": to.rotated(Vector3.UP, a)}; await ticks(50); still(h); if h.global_position.distance_to(stood) > 0.35: return true
	for a: float in [0.0, PI / 2.0, -PI / 2.0, PI]:		# over the chairs, then
		h.puppet = {"move": to.rotated(Vector3.UP, a), "jump": 2}; await ticks(1); h.puppet = {"move": to.rotated(Vector3.UP, a), "jump": 1}; await ticks(70); still(h); if h.global_position.distance_to(stood) > 0.6: return true
	return false
func _seats() -> void:
	var h := main.human; var list := every("seat"); var bad := []; var n := 0; var high := []; var odd := []; var shut := []
	for i in range(0, list.size(), maxi(list.size() / 40, 1)):
		var t: NibbleTalk.Thing = list[i]; if fun.talk.taken(t): continue
		h.put((t.seat[2] as Vector3) + Vector3.UP * 0.15, t.yaw + PI); still(h); await ticks(20); await until(func() -> bool: return h.is_on_floor(), 60); var from := h.global_position; await ticks(6); var hand := fun.hands[0].thing; if hand == null or hand.kind != "seat": odd.append(str(t.at.round())); continue
		if not await _gets_away(h, t.seat[1]): shut.append(str(t.at.round())); continue		# in a nook behind a table, where nobody comes from
		h.put((t.seat[2] as Vector3) + Vector3.UP * 0.15, t.yaw + PI); still(h); await ticks(20); await until(func() -> bool: return h.is_on_floor(), 60); await ticks(6); hand = fun.hands[0].thing; if hand == null or hand.kind != "seat": continue
		press_use(h); await ticks(16); n += 1; if h.state != Human.SIT: bad.append("not down at %s" % t.at.round()); continue
		var q: Vector3 = hand.at; if h.global_position.distance_to(q) > 0.05: bad.append("not on it %s" % q.round())
		if offer(h).ends_with("Get up") == false: bad.append("no way up at %s: %s" % [q.round(), offer(h)])
		press_use(h); await ticks(4); await until(func() -> bool: return h.is_on_floor(), 90); if h.state != Human.WALK or h.global_position.distance_to(from) > 2.2: bad.append("up at %s, stood at %s" % [h.global_position.round(), from.round()])
		if not await _gets_away(h, hand.seat[1]): high.append(str(q.round()))
	expect(n > 24, "seats tried", "%d of %d; something else was nearer at %d, no way in at %s" % [n, list.size(), odd.size(), shut]); expect(bad.is_empty(), "one sits down and gets up again", str(bad)); expect(high.is_empty(), "and can walk away", str(high))
	var t2: NibbleTalk.Thing = list[7]; var e := fun.talk._entry(t2); if not e.is_empty(): e.by = null; h.put((t2.seat[2] as Vector3) + Vector3.UP * 0.15, 0.0); await ticks(30); fun.talk._sit(h, t2); expect(e.by == h.chair, "in the book of the townspeople the seat is taken"); h.stand_up(); expect(e.by == null, "and free again")


func _tales() -> void:
	fun.jobs.load_data({}); var h := main.human; var g: Human = await second(); var j := fun.jobs; expect(fun.talk.tales.size() == 23, "23 stories", str(fun.talk.tales.size())); var n := 0
	for t in fun.talk.tales:
		if n == 12: break
		await face_(h, t); var got := await press(h); n += 1; if j.count(0, "tales") != n: say("not counted", "%s: '%s' at %s, human at %s" % [t.kind, got, t.at, h.global_position]); n = j.count(0, "tales")
	expect(j.count(0, "tales") == 12 and j.won(0, "tales"), "twelve stories, and the prize", "%d" % j.count(0, "tales")); expect(j.count(1, "tales") == 0, "only for whoever found them"); expect(Save.state.missions.nib_tales.done, "the job is done")
	var again := fun.talk.tales[0]; await face_(h, again); await press(h); expect(j.count(0, "tales") == 12, "a story counts once")
	await face_(g, again); await press(g); expect(j.count(1, "tales") == 1, "and the other one may find it as well"); expect(j.target(1).get("label", "") == "Alley tales", "the map shows the next one", str(j.target(1)))
	for t in fun.talk.tales: j.tale(h, t.kind, "x")
	expect(j.count(0, "tales") == 23 and Save.state.missions.nib_all_tales.done and Save.state.home.given.has("nib_all_tales"), "all 23 are something of their own", str(Save.state.home.given))


func _bells() -> void:
	var h := main.human; var j := fun.jobs; var q: Array = fun.plan.boards.job_bells; await place(h, Vector3(q[0], float(q[1]) + 0.1, q[2]) + Vector3(sin(q[3]), 0, cos(q[3])) * 1.5, float(q[3]) + PI); var got := await press(h); expect(got.ends_with("Doorbell dash") and j.dashing(0), "the board starts the dash", got)
	var o := h.global_position; var near_: Array = fun.talk.doors.duplicate(); near_.sort_custom(func(a: NibbleTalk.Thing, b: NibbleTalk.Thing) -> bool: return a.at.distance_to(o) < b.at.distance_to(o)); var rung := 0; var mapped: Dictionary = j.target(0); expect(not mapped.is_empty(), "the map shows a door", str(mapped))
	for t: NibbleTalk.Thing in near_.slice(0, 16): if j.dashing(0): await face_(h, t, 0.55); await press(h); rung += 1
	expect(j.won(0, "bells"), "ten doors, and the bell is won", "%d rung" % rung); await ticks(200); expect(fun.loose.guests.size() > 3, "and the street throws things", str(fun.loose.guests.size()))
	j.start(h, "bells"); j._dash[0].t = 0.5; await ticks(80); expect(not j.dashing(0) and said().begins_with("Time!"), "the time runs out", said())
	# on foot: is it possible at all? As somebody who looks where they are going: always to the door that is nearest on foot, round whatever stands in between
	h.put(o + Vector3.UP * 0.1, 0.0); await ticks(10); j._won[0].clear(); j.start(h, "bells"); var t0 := Engine.get_physics_frames(); var left: Array = near_.slice(0, 40); rung = 0
	while j.dashing(0) and left.size():
		var to := _way_to(h, left.map(func(t: NibbleTalk.Thing) -> Vector3: return t.at + t.out() * 0.7)); if to.is_empty(): break
		var t: NibbleTalk.Thing = left[to[0]]; left.erase(t)
		for p: Vector3 in to[1]: await walk(h, p, int(h.global_position.distance_to(p) * 30.0) + 60, true, 0.35)
		still(h); h.heading = t.yaw + PI; await ticks(8); var door: NibbleTalk.Thing = fun.hands[0].thing; if door and door.kind == "door": press_use(h); left.erase(door); rung += 1
	expect(j.won(0, "bells"), "ten doors on foot in time", "%.1f seconds, %d rung, at the end at %s" % [(Engine.get_physics_frames() - t0) / 120.0, rung, h.global_position.snapped(Vector3.ONE * 0.1)])


## On foot to the nearest of these places: a flood over the ground with the body of a player, then straight on as far as there is room. [which of them, the corners of the way], or nothing.
func _way_to(h: Human, goals: Array) -> Array:
	const GRID := 0.4; var space := main.get_world_3d().direct_space_state; var o := h.global_position; var q := PhysicsShapeQueryParameters3D.new(); var body := CapsuleShape3D.new(); body.radius = 0.3; body.height = 1.5; q.shape = body; q.collision_mask = 1 | 4; q.exclude = [h.get_rid()]; var up := Vector3.UP * 0.87
	var ends := {}; for k in goals.size(): var g: Vector3 = goals[k]; ends[Vector2i(roundi((g.x - o.x) / GRID), roundi((g.z - o.z) / GRID))] = k
	var at := { Vector2i.ZERO: o }; var from := {}; var queue: Array[Vector2i] = [Vector2i.ZERO]; var i := 0
	while i < queue.size() and i < 60000:
		var c := queue[i]; i += 1
		if ends.has(c):
			var way: Array[Vector2i] = [c]; while from.has(way[0]): way.push_front(from[way[0]])
			var out: Array[Vector3] = []; var k := 0
			while k < way.size() - 1:
				var m := way.size() - 1
				while m > k + 1:
					q.transform = Transform3D(Basis(), at[way[k]] + up); q.motion = at[way[m]] - at[way[k]]; if space.cast_motion(q)[0] > 0.999: break
					m -= 1
				out.append(at[way[m]]); k = m
			return [ends[c], out]
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d; if at.has(n): continue
			var p := Vector3(o.x + n.x * GRID, at[c].y, o.z + n.y * GRID); var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 0.5, 1)); if r.is_empty() or r.position.y - p.y > 0.36: continue
			q.motion = Vector3.ZERO; q.transform = Transform3D(Basis(), r.position + up); if space.intersect_shape(q, 1).is_empty(): at[n] = r.position; from[n] = c; queue.append(n)
	return []


func _ducks() -> void:
	var h := main.human; var g: Human = await second(); var j := fun.jobs; var q: Array = fun.plan.pond; var pond := Vector3(q[0], q[1], q[2]); var post: Array = fun.plan.boards.job_ducks; await place(h, Vector3(post[0], float(post[1]) + 0.1, post[2]) + Vector3(sin(post[3]), 0, cos(post[3])) * 1.9); fun.loose.ducks_off(); await ticks(4)
	for i in 8:
		var p := fun.loose.ducks[i]; p.set_meta("by", 1 if i == 0 else 0)
		p.sleeping = false; p.global_position = pond + Vector3(randf_range(-1, 1), 1.5, randf_range(-1, 1)); p.linear_velocity = Vector3.DOWN; await until(func() -> bool: return fun.loose.safe.size() > i, 360)
	expect(fun.loose.safe.size() == 8, "ducks that land in the pond are saved", str(fun.loose.safe.size())); expect(j.won(0, "ducks") and j.won(1, "ducks"), "and both have won", str([j._won, g.player])); await ticks(600)
	var row := fun.loose.safe.map(func(i: int) -> Vector3: return fun.loose.ducks[i].global_position); var dry := row.filter(func(p: Vector3) -> bool: return DressPark.water(p.x, p.z) < 0.15); expect(dry.is_empty(), "they swim in the water", str(row.map(func(p: Vector3) -> Vector3: return p.round())))
	await ticks(1600); row = fun.loose.safe.map(func(i: int) -> Vector3: return fun.loose.ducks[i].global_position); var gaps := []; for i in 7: gaps.append(snappedf(row[i].distance_to(row[i + 1]), 0.1))
	expect(gaps.all(func(d: float) -> bool: return d < 1.4), "in a row", str(gaps)); j.start(h, "ducks"); await ticks(60); expect(fun.loose.safe.is_empty() and fun.loose.ducks[0].global_position.distance_to(fun.loose.ducks[0].home.origin) < 1.0, "and walk off again when the job is played again")
	# thrown by hand
	var d := fun.loose.ducks[0]; var shore := pond; var out := (d.home.origin - pond); out.y = 0.0; out = out.normalized(); while DressPark.water(shore.x, shore.z) > 0.0: shore += out * 0.5
	shore += out * 1.6; d.global_position = shore + Vector3(0, DressPark.height(shore.x, shore.z) - shore.y + 0.5, 0) + out * 1.8; d.sleeping = false; d.linear_velocity = Vector3.ZERO; await ticks(60); await place(h, Vector3(shore.x, DressPark.height(shore.x, shore.z) + 0.1, shore.z)); var n := 0; h.puppet = {"aim": d.global_position}; await ticks(6); h.puppet = {"aim": d.global_position, "tongue": 2}; await ticks(2)
	while h.tongue.holding() != d and n < 120: h.puppet = {"aim": d.global_position, "tongue": 1}; await get_tree().physics_frame; n += 1
	expect(h.tongue.holding() == d, "a duck sticks to the tongue"); for i in 150: h.puppet = {"tongue": 1, "aim": pond + Vector3.UP * 1.0, "move": -out * 0.05}; h.heading = atan2(-out.x, -out.z); await get_tree().physics_frame
	var from := d.global_position; h.puppet = {"aim": pond, "tongue": 0}; await ticks(3); still(h);
	print("NIBBLE | the duck hung %.2f m from the mouth and leaves with %s" % [from.distance_to(h.mouth()), d.linear_velocity]); await until(func() -> bool: return fun.loose.safe.has(0), 420); expect(fun.loose.safe.has(0) and int(d.get_meta("by", -1)) == 0, "and flies into the pond", "%s, %.2f m of water, by %s, safe %s" % [d.global_position.snapped(Vector3.ONE * 0.01), DressPark.water(d.global_position.x, d.global_position.z), d.get_meta("by", -1), fun.loose.safe])


func _cheese() -> void:
	var h := main.human; var j := fun.jobs; var t := first("lever"); await face_(h, t); var got := await press(h); expect(got.ends_with("Pull the lever"), "the lever answers", got); await ticks(130); expect(fun.roll.cheeses.size() > 0, "cheeses roll", str(fun.roll.cheeses.size()))
	var way := []; var c: NibbleRoll.Cheese = fun.roll.cheeses[0]; var under := 0; var top := 0.0
	for i in 900:
		await get_tree().physics_frame; if not fun.roll.cheeses.has(c): break
		var p := c.node.global_position; if i % 60 == 0: way.append(p.round())
		if p.y < DressPark.height(p.x, p.z) + 0.05: under += 1
		top = maxf(top, c.v)
	expect(under == 0 and top > 3.5, "over the ground, and fast", "%.1f m/s at most, by way of %s" % [top, way]); await until(func() -> bool: return fun.roll.cheeses.is_empty() and fun.roll._left == 0, 1600); expect(fun.roll.cheeses.is_empty(), "at the bottom they are gone")
	var mid := fun.roll._on(12.0); await place(h, mid + Vector3.UP * 0.2); var n := 0
	while not j.won(0, "cheese") and n < 5:
		fun.roll.start(h); n += 1
		while fun.roll._left > 0 or fun.roll.cheeses.size():
			var next: NibbleRoll.Cheese = null; for q in fun.roll.cheeses: if q.over == 0.0 and q.s < 12.5 and (next == null or q.s > next.s): next = q
			if next: var a := fun.roll._on(12.0); var b := fun.roll._on(12.6); var r := (b - a).normalized().cross(Vector3.UP); var d := a + r * next.off - h.global_position; d.y = 0.0; h.puppet = {"move": d if d.length() < 1.0 else d.normalized()}
			else: still(h)
			await get_tree().physics_frame
	expect(j.won(0, "cheese"), "eight cheeses caught", "%d times five; now %d" % [n, j.count(0, "cheese")]); expect(j.count(1, "cheese") == 0, "only for whoever caught them")


func _piano() -> void:
	var h := main.human; var t: Transform3D = fun.toys._piano; var heard: int = Sfx.heard.get("city_key", 0); await place(h, t * Vector3(-3.6 * NibbleToys.KW, 0.1, 0.5)); var start := fun.toys.key_at(h.global_position); await walk(h, t * Vector3(3.6 * NibbleToys.KW, 0, 0.5), 500, false, 0.2); expect(start == 0 and int(Sfx.heard.get("city_key", 0)) - heard >= 8, "eight keys from left to right", "%d notes" % (int(Sfx.heard.get("city_key", 0)) - heard))
	expect(fun.toys.key_at(t * Vector3(-2.0 * NibbleToys.KW, 0.0, -0.4)) == 9, "the black ones as well", str(fun.toys.key_at(t * Vector3(-2.0 * NibbleToys.KW, 0.0, -0.4)))); var thing := first("follow"); await face_(h, thing, 0.3); var got := await press(h); expect(got.ends_with("Follow the light"), "there is a game", got); var n := 0
	while not fun.toys._game.is_empty() and n < 40: var to: Vector3 = t * Vector3((int(fun.toys._game.key) - 3.5) * NibbleToys.KW, 0, 0.55); await walk(h, to, 300, false, 0.12); await ticks(30); n += 1
	expect(NibbleToys.best > 0.0, "ten glowing keys", "%.1f seconds" % NibbleToys.best); expect(h.is_on_floor(), "and one stands on it")


func _geyser() -> void:
	var h := main.human; var t: NibbleTalk.Thing = every("hydrant")[5]; await face_(h, t); press_use(h); await ticks(100); expect(fun.toys.gushes.size() == 1, "the hydrant is open"); expect(fun.talk.ask(t) == "Close the hydrant", "and can be closed"); h.puppet = {"move": -t.out()}; await ticks(30); still(h); var top := -9.0
	for i in 420: top = maxf(top, h.global_position.y - t.at.y); await get_tree().physics_frame
	expect(top > 1.6 and top < 5.0, "it lifts whoever steps in", "%.1f m" % top); await until(func() -> bool: return fun.toys._gush_at(t.at) < 0, 1300); await until(func() -> bool: return h.is_on_floor(), 300); expect(h.is_on_floor() and h.global_position.distance_to(t.at) < 9.0, "and puts them down again", str(h.global_position.round())); await until(func() -> bool: return fun.toys.gushes.is_empty(), 2400); expect(fun.toys.gushes.is_empty(), "then it is dry")
	for i in 4: var u: NibbleTalk.Thing = every("hydrant")[i * 9]; fun.toys.do_geyser(h, u)
	expect(fun.toys.gushes.size() == 3, "never more than three")


func _rocket() -> void:
	var h := main.human; var t := first("tale_rocket"); await face_(h, t); var got := await press(h); var pad: Transform3D = fun.toys._pad; expect(got.ends_with("Press the red button"), "the red button", got); var top := 0.0; await until(func() -> bool: return fun.toys._fly == "up", 1200); expect(fun.toys._fly == "up", "off it goes")
	for i in 3000: if fun.toys._fly != "": top = maxf(top, fun.toys.rocket.position.y - pad.origin.y); await get_tree().physics_frame
	expect(top > 40.0, "high up", "%.0f m" % top); expect(fun.toys._fly == "" and fun.toys.rocket.transform.is_equal_approx(pad), "and back on the spot"); await ticks(30); expect(h.is_on_floor(), "nobody is squashed", str(h.global_position))


func _round() -> void:
	var h := main.human; var r := fun.toys.round_; await place(h, r.position + Vector3(0.9, 0.3, 0)); expect(h.is_on_floor() and h.aboard == r, "one stands on it", str(h.global_position - r.position)); var got := await press(h); expect(got.ends_with("Spin!"), "and spins it", got); press_use(h); await ticks(2); var a := h.global_position - r.position; await ticks(60); var b := h.global_position - r.position
	expect(absf(angle_difference(atan2(a.x, a.z), atan2(b.x, b.z))) > 0.5 and Vector2(b.x, b.z).length() < 1.7, "and goes round with it", "%s, then %s, %.1f rad/s" % [a, b, r.spin]); await ticks(900); expect(r.spin < 1.6, "it slows down", "%.2f" % r.spin); await until(func() -> bool: return r.spin == 0.0, 3000); expect(r.spin == 0.0, "and stops")


func _goals() -> void:
	var h := main.human; var t: Transform3D = fun.toys._mouths[0]; await place(h, t * Vector3(0, 0.2, 4.0), 0.0); var p := fun.loose.pop("ball", t * Vector3(0.3, 0.6, 2.5), -t.basis.z * 7.0); p.set_meta("by", 0); var was := fun.toys.goals; await ticks(200); expect(fun.toys.goals == was + 1, "a ball in the goal counts once", "%d; it lies at %s" % [fun.toys.goals - was, (t.affine_inverse() * p.global_position)])
	var bed := NibbleFun.place(fun.plan.beds[0]); await place(h, bed * Vector3(0.05, 0.5, 0.2)); var low := h.global_position.y; h.puppet = {"jump": 2}; await ticks(1); h.puppet = {"jump": 1}; await ticks(20); still(h); var top := 0.0; for i in 260: top = maxf(top, h.global_position.y - low); await get_tree().physics_frame
	expect(low - bed.origin.y > 0.3, "one stands on the bed", "%.2f" % (low - bed.origin.y)); expect(top > 0.7, "and bounces", "%.2f m" % top)


## The Soggy Biscuit: up the plank, over the rail, eight turns at the wheel, and home by way of the chute.
func _ship() -> void:
	if fun.toys.helm == null: expect(false, "the ship is there"); return
	var q: Array = fun.plan.helm; var t := Transform3D(Basis(Vector3.UP, float(q[3]) + PI * 0.5), Vector3(q[0], float(q[1]) - 2.485, q[2])); t.origin += t.basis.x * 3.30		# where its keel is, its bow to x: the numbers of dress_fun.py
	for h: Human in [main.human, await second()]:
		var who := "player %d" % (h.player + 1); await place(h, t * Vector3(5.6, 0.2, 2.30)); var a := await walk(h, t * Vector3(-1.15, 2.1, 2.28), 700, false, 0.35); var up := t.affine_inverse() * h.global_position
		expect(a < 0.4 and up.y > 1.9, who + " walks up the plank", str(up)); a = await walk(h, t * Vector3(-1.19, 1.5, 0.2), 400, false, 0.3); await ticks(30); up = t.affine_inverse() * h.global_position; expect(a < 0.4 and absf(up.y - 1.5) < 0.15, who + " steps over the rail and stands on the deck", str(up))
		a = await walk(h, t * Vector3(2.0, 1.5, 0.3), 400, false, 0.4); up = t.affine_inverse() * h.global_position; expect(a < 0.5 and absf(up.y - 1.5) < 0.15, who + " walks past the mast to the bow", str(up)); await walk(h, t * Vector3(-1.2, 1.5, 0.55), 400, false, 0.4); await walk(h, t * Vector3(-3.95, 1.5, 0.45), 400, false, 0.3)
		var wheel := first("helm"); await face_(h, wheel, 0.0); var got := offer(h); expect(got.ends_with("Turn the wheel"), who + " is offered the wheel", got); var was := fun.toys.helm.rotation.z; var lines := {}
		for i in 8 if h.player == 0 else 1: hush(); await ticks(2); press_use(h); await until(func() -> bool: return said() != "", 300); lines[said()] = true; await ticks(200)
		if h.player == 0: expect(lines.size() == 8, who + ": it says something else each time", str(lines.keys()))
		expect(absf(angle_difference(fun.toys.helm.rotation.z, was)) > 0.05 or absf(fun.toys._spin) > 0.02, "and it turned", "%.2f, %.2f" % [was, fun.toys.helm.rotation.z])
		await walk(h, t * Vector3(-4.95, 2.1, 0.0), 500, false, 0.2); up = t.affine_inverse() * h.global_position; expect(up.y > 1.95 and absf(up.z) < 0.5, who + " climbs to the chute", str(up)); await _down(h, t, Vector3(-5.6, 2.0, 0.0), Vector3(-9.1, 0.2, 0.0), who + " slides down it")
	main.duo.stop(); await ticks(30)
## From the top of a chute one gets down by doing nothing at all: end is where its foot is.
func _down(h: Human, t: Transform3D, top_: Vector3, end: Vector3, words: String) -> void:
	await walk(h, t * top_, 300, false, 0.2); await _ride(h, t * end, h.global_position.y, words)
func _ride(h: Human, end: Vector3, high: float, words: String) -> void:
	still(h); var n := 0; while n < 900 and Vector2(h.global_position.x - end.x, h.global_position.z - end.z).length() > 0.75: n += 1; await get_tree().physics_frame
	await ticks(90); expect(n < 900 and h.is_on_floor() and high - h.global_position.y > 1.2, words, "%.1f m down in %.1f s, then %.1f m from its foot" % [high - h.global_position.y, n / 120.0, h.global_position.distance_to(end)])


## Every chute of the city, from its top to its foot.
func _slips() -> void:
	var h := main.human; var i := 0; expect(fun.plan.slips.size() >= 2, "there are chutes", str(fun.plan.slips.size()))
	for q: Array in fun.plan.slips:
		var a := Vector3(q[1][0], q[1][1], q[1][2]); var b := Vector3(q[-1][0], q[-1][1], q[-1][2]); var way := (Vector3(b.x, 0, b.z) - Vector3(a.x, 0, a.z)).normalized(); h.put(a + way * 0.3 + Vector3.UP * 0.15, 0.0); await _ride(h, b, a.y, "chute %d goes down by itself" % i); i += 1
	i = 0
	for q: Array in fun.plan.slips:		# and on foot, the way everybody gets there: up the steps behind the wheel of the ship, or up the stairs behind the big head and out of its mouth
		var a := Vector3(q[1][0], q[1][1], q[1][2]); var b := Vector3(q[-1][0], q[-1][1], q[-1][2]); var way := (Vector3(b.x, 0, b.z) - Vector3(a.x, 0, a.z)).normalized(); var ship := a.distance_to(fun.toys.helm.global_position) < 12.0; var from := a - way * (1.4 if ship else 4.4); from = from + Vector3.UP * 0.1 if ship else main._floor(from.x, from.z) + Vector3.UP * 0.1
		for run in 2:
			await place(h, from, atan2(-way.x, -way.z)); h.puppet = {"move": way, "run": run}; var down: bool = await until(func() -> bool: return (h.global_position - b).dot(way) > -0.5, 700); still(h); expect(down, "chute %d can be reached %s" % [i, "running" if run else "on foot"], "from %s to %s" % [from.snapped(Vector3.ONE * 0.1), h.global_position.snapped(Vector3.ONE * 0.1)])
		i += 1
		if ship: continue
		var l: Array = fun.plan.lids[0]; var under := Vector3(l[0], a.y + 0.1, l[2]); var cam := main.camera; await place(h, from, atan2(way.x, way.z)); cam.snap(); await ticks(60); var least := 9.0; h.puppet = {"move": way, "run": 1}
		for f in 400:
			await get_tree().process_frame; least = minf(least, cam._arm)
			if (h.global_position - a).dot(way) > 3.0: break
		still(h); expect(least > 3.5, "and the view goes through the head as well, without ducking", "at least %.1f m behind" % least); await place(h, under, 0.0); var y := h.global_position.y; var most := y
		for n in 3:
			h.puppet = {"move": Vector3.ZERO, "jump": 2}; await ticks(2); h.puppet = {"move": Vector3.ZERO, "jump": 1}
			for f in 100: await ticks(1); most = maxf(most, h.global_position.y)
		still(h); expect(most > y + 0.05 and most < y + 1.0 and absf(h.global_position.y - y) < 0.2, "whoever jumps in its mouth stays in it", "%.2f m up" % (most - y))


func _life() -> void:
	if main.duo.guest: main.duo.stop(); await ticks(30)
	var h := main.human; var k: NibbleLife.Flock = fun.life.flocks[0]; await place(h, k.at + Vector3(k.r + 6.0, 0.2, 0)); await ticks(60); expect(not k.up and k.here.visible, "the pigeons stand about"); await walk(h, k.at, 400, true, 0.8); expect(k.up, "and fly up"); await ticks(200); var high := 0.0; for b in k.birds: high = maxf(high, fun.life._where(k, b, k.t).y)
	expect(high > 3.0, "over the heads", "%.1f m" % high); await place(h, k.at + Vector3(30, 0.3, 0)); await until(func() -> bool: return not k.up, 2400); expect(not k.up and k.here.visible, "when it is quiet they come back")
	var n: NibbleNoise = fun.noise; h.put(n._well + Vector3(0, 0, 7), 0.0); await ticks(60); expect(n._far.city_fountain < 14.0, "the fountain is heard", str(n._far)); var q: Array = fun.plan.pond; h.put(Vector3(q[0], 6.0, q[2]), 0.0); await ticks(30); expect(n._far.city_birds < 5.0 and n._far.city_traffic > 30.0, "birds in the park", str(n._far))


func _save() -> void:
	var j := fun.jobs; j._have = [{"tales": ["tale_tea", "tale_rats"], "cheese": 5}, {"tales": ["tale_tea"], "bells": 6}]; j._won = [["bells"], ["cheese"]]; j._now = ["cheese", "tales"]; fun.loose.ducks_off(); fun.loose.rescued(3, null, true); fun.loose.rescued(7, null, true); j.keep(); var kept: Dictionary = JSON.parse_string(JSON.stringify(Save.state)); var clean: Dictionary = Save.clean(kept)
	expect(clean.has("nibbling"), "kept through saving and reading"); fun.loose.ducks_off(); j.load_data({}); expect(j.count(0, "tales") == 0 and fun.loose.safe.is_empty(), "wiped"); j.load_data(clean.nibbling)
	expect(j.count(0, "tales") == 2 and j.count(0, "cheese") == 5 and j.count(1, "bells") == 6 and j.won(0, "bells") and j.won(1, "cheese") and not j.won(1, "bells") and j.doing(0) == "cheese" and fun.loose.safe == [3, 7], "all of it is back", str(j.save_data()))
	j.load_data({"ducks": [99, "x", -4, 3], "0": {"have": {"tales": ["tale_tea", "tale_tea", 4, "tale_nonsense"], "cheese": 9999, "bells": "x"}, "won": "no", "now": 3}, "1": 5}); expect(j.count(0, "tales") == 1 and j.count(0, "cheese") == 7 and j.count(0, "bells") == 0 and j.doing(0) == "", "nonsense in the file does no harm", str(j.save_data()))
	var old: Dictionary = Save.clean({"version": Save.fresh().get("version", 0)}); expect(not old.has("nibbling"), "an old save has none and needs none")
