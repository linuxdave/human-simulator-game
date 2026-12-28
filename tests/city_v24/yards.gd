extends "res://tests/city_v24/base.gd"
## Nobody stays behind the houses. Whoever falls from a roof into a yard without an alley, and runs about in it, is over the houses in one hop and stands on the pavement; where there is an alley, and up on the roofs where a lift ends, nobody hops anywhere.
##   --only yards   every closed yard, two people at a time in different ones [--part k/n]
##   --only calm    a while in open yards, on every roof with a lift and on every roof a helicopter lands on
const LONGEST := 60.0			# seconds anybody may have to stay in a yard
var closed := []				# [square metres, a place well inside]
var open := []
func _init() -> void: tag = "CITY_YARDS"
func every() -> String: return "yards,calm"


## Somebody small who wants to get out: runs this way and that, and jumps now and then.
func fret(h: Human, n: int, runs := true) -> void: var a := float(n / 90) * 2.4 + h.player; h.puppet = {"move": Vector3(sin(a), 0, cos(a)), "run": 1 if runs and n / 90 % 2 else 0, "jump": 2 if runs and n % 70 == 20 else 1 if runs and n % 70 < 50 and n % 70 > 20 else 0}


## All yards there are: from a grid of 2 m over the blocks, each looked at with the search that the game itself uses.
func look() -> void:
	var space := main.get_world_3d().direct_space_state; var w := main.human.way_out; var seen := {}
	for i in range(1, 290):
		for j in range(1, 249):
			var q := Vector3(-820.0 + i * 2.0, MuseCityConfig.WALK_Y, -752.0 + j * 2.0); if MuseCityConfig.wall(q) < 1.0 or not MuseCityConfig.behind_houses(q) or seen.has(Vector2i(roundi(q.x), roundi(q.z))): continue
			var f := Town.floor_at(space, q, 1.2, 1.2); if f.is_empty() or f.normal.y < 0.9 or not MuseCrowd.fits(f.position, space) or not space.intersect_ray(PhysicsRayQueryParameters3D.create(f.position + Vector3.UP * 0.5, f.position + Vector3.UP * 60.0, 1)).is_empty(): continue
			w.look_from(f.position); var r := 0; while r == 0: r = w.look_on()
			var best: Vector3 = f.position; var deep := -INF
			for s: Vector3 in w._seen.values():
				for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]: seen[Vector2i(roundi(s.x), roundi(s.z)) + d] = true
				if s.y < 3.9 and MuseCityConfig.wall(s) > deep and MuseCrowd.fits(s, space): deep = MuseCityConfig.wall(s); best = s
			(closed if r < 0 else open).append([roundi(w._seen.size() * WayOut.GRID * WayOut.GRID), best]); w._stop()
	closed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])


func part_yards() -> void:
	var t0 := Time.get_ticks_msec(); look(); print(tag, " | %d closed yards, %d square metres; %d open ones; found in %.1f s | " % [closed.size(), closed.reduce(func(n: int, q: Array) -> int: return n + q[0], 0), open.size(), (Time.get_ticks_msec() - t0) * 0.001], closed.slice(0, 12))
	main.duo.start(); await ticks(10); var both: Array[Human] = [main.human, main.duo.guest]; var list := []; for i in closed.size(): if mine_(i / 2): list.append(closed[i])
	var bad_ := []; var on_top := []; var long := 0.0; var total := 0.0; var far := 0.0; var last := []
	for i in range(0, list.size(), 2):
		var at := {}; for k in 2: if i + k < list.size(): at[both[k]] = list[i + k]
		for h: Human in at: h.puppet = {}; h.way_out.forget(); h.way_out.crumbs.clear(); await place(h, at[h][1] + Vector3.UP * 0.2)
		var out := {}; var n := 0
		while out.size() < at.size() and n < int(LONGEST * 120.0):
			await get_tree().physics_frame; n += 1
			for h: Human in at:
				if out.has(h): continue
				fret(h, n); if h.state == Human.WALK and h.is_on_floor() and not MuseCityConfig.behind_houses(h.global_position) and h.global_position.y < 6.0: out[h] = n / 120.0; still(h)
		await until(func() -> bool: return at.keys().all(func(h: Human) -> bool: return h.is_on_floor() or h.state != Human.WALK), 480)
		for h: Human in at:
			if not out.has(h) and h.way_out.has_one(h.global_position) and h.global_position.distance_to(at[h][1]) > 3.0: on_top.append(Town.round_(h.global_position)); continue		# up on something from which one gets on, only not by running about blindly
			if not out.has(h): bad_.append("P%d still in the yard of %d m2 at %s, now at %s, state %d" % [h.player + 1, at[h][0], Town.round_(at[h][1]), Town.round_(h.global_position), h.state]); continue
			long = maxf(long, out[h]); total += out[h]; far = maxf(far, h.global_position.distance_to(at[h][1])); last = [Town.round_(at[h][1]), Town.round_(h.global_position)]
			if not dry(h) or h.global_position.y < 2.9 or h.collision_layer == 0 or not h._leap.is_empty(): bad_.append("P%d out of %s, but at %s, layer %d" % [h.player + 1, Town.round_(at[h][1]), Town.round_(h.global_position), h.collision_layer])
	check(bad_.is_empty(), "out of %d closed yards, on to the pavement" % list.size(), bad_ if bad_ else "%.0f s on the average, %.0f at most, %.0f m at most; the last %s; on a low roof with a way on after a minute: %s" % [total / maxf(list.size(), 1), long, far, last, on_top]); main.duo.stop()


func part_calm() -> void:
	if closed.is_empty() and open.is_empty(): look()
	var p := main.human; var gen := main.muse_city.gen; var spots := []; open.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for q: Array in open.slice(0, 5): spots.append(["the open yard at %s" % Town.round_(q[1]), q[1]])
	for e: MuseElevator in gen.elevators: spots.append(["the roof with a lift at %s" % Town.round_(e.roof_pos), e._roof_exit])
	for q: Dictionary in gen.helipads: if q.pos.y > 6.0 and gen.elevators.all(func(e: MuseElevator) -> bool: return e.roof_pos.distance_to(q.pos) > 16.0): spots.append(["the roof of %s" % q.name, q.pos])
	var bad_ := []; var shut := []
	for i in spots.size():
		if not mine_(i): continue
		var q: Array = spots[i]; await place(p, q[1] + Vector3.UP * 0.4); p.way_out.forget(); if not p.way_out.has_one(p.global_position): shut.append(q[0])
		var y := p.global_position.y; var hop := false; for n in 1800:
			await get_tree().physics_frame; fret(p, n, false); if p.state == Human.HOP: hop = true; break
			if p.global_position.y < y - 3.0: break
		if hop: bad_.append("a hop from %s" % q[0]); await until(func() -> bool: return p.state != Human.HOP, 900)
		still(p)
	check(bad_.is_empty(), "nobody who runs about in an open yard or up there is carried off", bad_ if bad_ else "%d places, 15 s in each" % spots.size())
	check(shut.is_empty(), "and one gets down from all of these roofs without a lift as well", shut)
