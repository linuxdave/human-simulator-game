extends "res://tests/city_v24/base.gd"
## Out of the water, everywhere: up every flight of steps in the quay, both sides of it, up those at the bridge and up the sand; back to land from round every jetty; and over the gangways. "--part 2/3": every third swim from the second on.
func _init() -> void: tag = "CITY_SEA"
func every() -> String: return "steps,jetties,coast"


## From out at sea to this step under water, up, and on to dry ground. "" when that worked.
func _climb(h: Human, foot: Vector3, w: Dictionary, from: Vector3) -> String:
	h.put(from); still(h); await ticks(30); await until(func() -> bool: return h.state == Human.SWIM or h.is_on_floor(), 500); if h.global_position.y > MuseCityConfig.SEA_LEVEL + 0.4: return "no water at %s" % Town.round_(from)
	for q: Vector3 in [foot, w.landing, w.top]: if await walk(h, q, 2400, 0.7) > 0.8: return "stuck at %s on the way to %s" % [Town.round_(h.global_position), Town.round_(q)]
	await ticks(20); return "" if dry(h) and h.state == Human.WALK and h.global_position.y > w.top.y - 0.3 else "ended at %s, state %d" % [Town.round_(h.global_position), h.state]
func part_steps() -> void:
	var p := main.human; var bad_ := []; var n := 0; var i := 0; var began := Time.get_ticks_msec()
	for w in Quay.ways():
		for foot: Vector3 in w.feet:
			i += 1; if not mine_(i): continue
			var in_ := foot - (w.top as Vector3); in_.y = 0.0; var out := in_.normalized(); var from := Vector3.INF
			for d: float in [9.0, 7.0, 12.0, 5.0, 17.0, 22.0]:		# where it is deep enough to swim, so not over the sand of the beach
				for a: float in [0.0, 0.5, -0.5, 1.0, -1.0]: var q := foot + out.rotated(Vector3.UP, a) * d; if from == Vector3.INF and MuseCityConfig.shore(q) < -3.0 and Quay.sand(q.x, q.z) < MuseCityConfig.SEA_LEVEL - 1.2 and not MuseCityConfig.is_safe_land(q.x, q.z): from = Vector3(q.x, 1.0, q.z)
			var r := await _climb(p, foot, w, from) if from != Vector3.INF else "no water beside it"; n += 1; if r != "": bad_.append("%d at %s: %s" % [i, Town.round_(w.top), r])
	check(bad_.is_empty(), "%d of %d ways up out of the water, one after the other, all end on dry ground" % [n, i], bad_); print(tag, " that took ", (Time.get_ticks_msec() - began) / 1000, " s")


## To the nearest ring from beside a jetty: not through its piles, but round it, the shorter way.
func _swim_home(h: Human, from: Vector3, jetty: Vector3) -> String:
	h.put(from); still(h); if not await until(func() -> bool: return h.state == Human.SWIM, 500): return "no water at %s" % Town.round_(from)
	var w := Quay.nearest(h.global_position); var foot: Vector3 = w.feet[0]; for q: Vector3 in w.feet: if Town.flat(q).distance_to(Town.flat(from)) < Town.flat(foot).distance_to(Town.flat(from)): foot = q
	var a := Town.flat(from - jetty); var b := Town.flat(foot - jetty); var clear := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length()
	if clear < 14.0:
		var turn := a.angle_to(b); var n := ceili(absf(turn) / 0.35)
		for i in range(1, n): var q := Vector2.from_angle(a.angle() + turn * i / n) * maxf(lerpf(a.length(), minf(b.length(), 16.0), float(i) / n), 14.5); if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, Town.flat(h.global_position - jetty), b).length() < 13.0: await go(h, jetty + Town.up(q), 1.0)
	for g: Vector3 in [foot, w.landing, w.top]: if await go(h, g, 0.7, 40.0) > 0.8: return "stuck at %s on the way to %s" % [Town.round_(h.global_position), Town.round_(g)]
	await ticks(20); return "" if dry(h) and h.state == Human.WALK and h.global_position.y > w.top.y - 0.3 else "ended at %s, state %d" % [Town.round_(h.global_position), h.state]
## As far as two of them, one to the side of the other, can walk straight out from the middle in this direction. The middle is free for the helicopters, and what belongs to a jetty stands along its edge.
func _rim(at: Vector3, way: Vector3, side: Vector3) -> Vector3:
	var space := main.get_world_3d().direct_space_state; var best := at + way * 4.0
	for r: float in [4.5, 5.0, 5.5, 6.0, 6.5, 7.0, 7.5, 8.0]:
		var q := at + way * r; if not [q, q + side].all(func(p: Vector3) -> bool: var f := Town.floor_at(space, Vector3(p.x, MuseCityConfig.WALK_Y, p.z), 0.3, 0.5); return not f.is_empty() and Town.fits(space, f.position)): break
		best = q
	return best
func part_jetties() -> void:
	var p := main.human; var bad_ := []; var n := 0; var i := 0; main.duo.start(); await ticks(10); var g := main.duo.guest; still(g)
	for j: Dictionary in Town.plan().piers:
		var at := Vector3(j.at[0], 0, j.at[1]); var from := Vector3(j.from[0], 0, j.from[1]); var over := (at - from).normalized(); var aside := Vector3(-over.z, 0, over.x); var long := (at - from).length()
		for q: Vector3 in [at + over * 13.0, at + aside * 13.0, at - aside * 13.0, from + over * long * 0.35 + aside * 4.0, from + over * long * 0.35 - aside * 4.0]:
			i += 1; if not mine_(i): continue
			var r := await _swim_home(p, Vector3(q.x, 1.0, q.z), at); n += 1; if r != "": bad_.append("%s from %s: %s" % [j.name, Town.round_(q), r])
		if not mine_(i): continue
		# over the gangway and back, both of them, with a look over every edge of the jetty
		await place(p, from - over * 4.0 + Vector3.UP * 3.8); await place(g, from - over * 5.5 + aside * 0.4 + Vector3.UP * 3.8); var least := [INF]; var row := [from + over * 2.0]; for k in 8: var way := (-over).rotated(Vector3.UP, k * PI / 4.0); row.append_array([at + way * 4.0, _rim(at, way, aside * 0.5), at + way * 4.0])
		row.append_array([from + over * 2.0, from - over * 4.0])
		var r := await stroll({p: row, g: row.map(func(q: Vector3) -> Vector3: return q + aside * 0.5)}, 0.9, func(h: Human) -> void: least[0] = minf(least[0], h.global_position.y), false)
		for h: Human in r: if r[h].stuck != "": bad_.append("%s on foot: P%d %s" % [j.name, h.player + 1, r[h].stuck])
		if least[0] < 3.0: bad_.append("%s on foot: somebody got down to %.2f m" % [j.name, least[0]])
	main.duo.stop(); check(bad_.is_empty(), "%d swims from round the jetties and their gangways end on land, and two people walk over each and all round it" % n, bad_)


## Nobody has to swim for ever: how far it is along the coast to the next way out, from every place on it.
func part_coast() -> void:
	var worst := []; var shore: Array = Town.plan().shore; var rings := Quay.ways()
	for q: Array in shore:
		var d := INF; for w in rings: d = minf(d, Vector2(q[0], q[1]).distance_to(Vector2(w.ring.x, w.ring.z)))
		if d > 55.0: worst.append([roundi(d), roundi(q[0]), roundi(q[1])])
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); check(worst.is_empty() or worst[0][0] < 95, "from everywhere along the coast the nearest way out is in sight", "%d of %d places more than 55 m, the furthest %s" % [worst.size(), shore.size(), worst.slice(0, 3)])
