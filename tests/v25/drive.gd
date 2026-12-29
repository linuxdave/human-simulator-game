extends "res://tests/run_tests.gd"
## The drive to New Nibbling: its bridge that opens, the jump, the ship, the signs. No picture is needed.
##   Godot --headless --fixed-fps 60 --path . res://tests/v25/drive.tscn -- --test-save --only drive_

const Town := preload("res://tests/city_v24/town.gd")
var all_: Array[MuseRoadCar] = []

func bridge() -> Drawbridge: return main.muse_city.drive.draw
## A place by the bridge: metres to the right for whoever drives to the city, metres up from the road, metres back from the middle of the channel.
func at(x: float, y: float, z: float) -> Vector3: return bridge().transform * Vector3(x, y, z)
func here(p: Vector3) -> Vector3: return bridge().inv * p
func deg() -> float: return rad_to_deg(bridge().tilt)
func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call(): return true
		await ticks(1)
	return f.call()


## Who has nothing to do with it stands still meanwhile, so that time passes faster.
func quiet() -> void:
	for n: Node in [main.crowd, main.muse_city.people, main.farm, main.jungle, main.get_node_or_null("Landfill"), main.world.get_node_or_null("Landfill"), main.muse_city.get_node_or_null("CityStreetDetail"), main.muse_city.missions]: if n: n.process_mode = Node.PROCESS_MODE_DISABLED
	line_up([], []); Town.hush(main.muse_city.traffic); main.muse_city.drive.boat._pause = 9999.0		# none of the cars is out of town, and the small boat stays where it is


## Shut, and nobody waits for anything.
func calm() -> bool:
	var b := bridge(); quiet(); b.close()
	await ticks(2); var done := await until(func() -> bool:
		b._left = minf(b._left, 0.0); if OS.has_environment("TRACE") and Engine.get_physics_frames() % 240 == 0: print("   calm: state %d for %.1f s, %.1f degrees, for %s, between %s, run up %s, below %s, somebody %s, trips %d, rate %f, pace %f" % [b.state, b._for, deg(), b.why, b._between(), b._run_up(), b.below(), b._anybody(), b._trips.size(), b.rate, b._pace(0.0, 0.0)])
		return b.state == Drawbridge.SHUT, 9000 if not OS.has_environment("TRACE") else 6000)
	b._rest = 0.0; return done
func open_to(state: int, most := 6000) -> bool:
	var b := bridge(); if b.state == Drawbridge.SHUT: b._rest = 0.0; b.ask("lever")
	return await until(func() -> bool: return b.state == state, most)


## A car from the kerb of the city with somebody at the wheel. The same one again the next time.
func car(who: Human, nth := 0) -> MuseRoadCar:
	while all_.size() <= nth: all_.append(null)
	if not is_instance_valid(all_[nth]): all_[nth] = Town.from_kerb(main.muse_city.traffic.kerb, MuseBridge.PATH[-1], nth)		# the one of before has gone home
	var c := all_[nth]; c._parked = false; c.set_physics_process(true); set_down(c, at(3.0 if nth % 2 == 0 else -3.0, 0.1, 60.0 + 8.0 * nth), 0.0)
	if who and who.city_car != c: who.puppet = { "move": Vector3.ZERO }; await ticks(20); who.put(c._door_pos(who) + Vector3.UP * 0.3); await until(func() -> bool: return c.can_use(who), 200); c.use(who); await until(func() -> bool: return who.city_car == c and c._entry.is_empty(), 400)
	return c
## The cars of the test before go home, or one of them stands in the lane of those who drive by themselves. In the game an empty one that holds others up does that on its own after a while, but not while somebody stands beside it.
func clear() -> void:
	for who in Human.all: if who.city_car or who.scooter: who.put(at(0, 0.1, 30))
	await ticks(10); for c in all_: if is_instance_valid(c): c._recover(true)
	await ticks(2)
func set_down(c: MuseRoadCar, p: Vector3, yaw: float) -> void: c.global_position = p; c.rotation.y = bridge().transform.basis.get_euler().y + yaw; c.speed = 0.0; c.velocity = Vector3.ZERO; c.nose = 0.0; c.bank = 0.0; c._idle = 0.0; c.reset_physics_interpolation()


func test_drive_shut_is_solid() -> void:
	var b := bridge(); await calm(); var space := main.get_world_3d().direct_space_state; var worst := 0.0; var step := 0.0
	for lane: float in [-5.75, -3.0, -0.25, 0.25, 3.0, 5.75]:
		var was := NAN
		for i in range(-300, 301):
			var p := at(lane, 0, i * 0.1); var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 2.0, 1)); if not ok(not r.is_empty(), "closed at %s" % p): return
			worst = maxf(worst, absf(r.position.y - p.y)); step = maxf(step, absf(r.position.y - was) if not is_nan(was) else 0.0); was = r.position.y
	note("off by %.4f m at most, steps of %.4f m" % [worst, step]); ok(worst < 0.01 and step < 0.002, "as flat as if it had never been cut"); ok(b.tilt == 0.0, "down")


func two() -> Human:
	Controls.pretend = [0, 1]; if not main.duo.on(): main.duo.start()
	await ticks(10); main.duo.guest.puppet = { "move": Vector3.ZERO }; return main.duo.guest
func one() -> void:
	if main.duo.on(): main.duo.stop()
	Controls.pretend = []; await ticks(10)
## How many metres from the old town that is.
func metres(p: Vector3) -> float:
	var q := MuseBridge.PATH; var best := INF; var out := 0.0; var sum := 0.0; var at_ := Vector2(p.x, p.z)
	for i in q.size() - 1:
		var a := Vector2(q[i].x, q[i].z); var b := Vector2(q[i + 1].x, q[i + 1].z); var n := Geometry2D.get_closest_point_to_segment(at_, a, b); if n.distance_to(at_) < best: best = n.distance_to(at_); out = sum + a.distance_to(n)
		sum += a.distance_to(b)
	return out
## So that somebody goes on along the road, on the right, with their foot down. How high above the road they are.
func onward(who: Human, way: float, lane := 3.0) -> float:
	var on: Node3D = who.city_car if who.city_car else who; var p := on.global_position; var to := Wayside.beside(metres(p) + 9.0 * way, way, lane).origin - p; to.y = 0.0
	if who.city_car: who.puppet = { "drive": Vector2(clampf(-wrapf(atan2(-to.x, -to.z) - on.rotation.y, -PI, PI) * 2.2, -1.0, 1.0), -1.0) }
	else: who.puppet = { "move": to.normalized(), "run": 1 }
	return p.y - OverTheBridge._high(Vector2(p.x, p.z), [9999.0, 0.0, 0.0, 0.0, 1.0])


## From one end to the other and back, one of the two in a car and the other on a scooter, and they meet halfway: the road is one road, also where it can be cut in two.
func test_drive_smooth() -> void:
	await calm(); var g := await two(); var c := await car(h); var s := Scooter.park(at(2.0, 0.05, 48.0), 0.0); main.world.add_child(s); await ticks(10); var long := 0.0; for i in MuseBridge.PATH.size() - 1: long += Vector2(MuseBridge.PATH[i].x, MuseBridge.PATH[i].z).distance_to(Vector2(MuseBridge.PATH[i + 1].x, MuseBridge.PATH[i + 1].z))
	for way: float in [1.0, -1.0]:
		var a := Wayside.beside(12.0 if way > 0.0 else long - 12.0, way, 3.0); var b := Wayside.beside(12.0 if way < 0.0 else long - 12.0, -way, 3.0); c.global_transform = Transform3D(a.basis, a.origin + Vector3.UP * 0.05); c.speed = 0.0; c.velocity = Vector3.ZERO; c.reset_physics_interpolation()
		if g.scooter == null: s.global_position = b.origin; g.put(b.origin + Vector3.UP * 0.05, atan2(-b.basis.z.x, -b.basis.z.z)); await ticks(20); s.mount(g); await ticks(10)
		ok(g.scooter == s and h.city_car == c, "both are on their wheels"); var most := [Vector2(9, -9), Vector2(9, -9)]; var mid := [Vector2(9, -9), Vector2(9, -9)]; var slow := [99.0, 99.0]; var over := [0, 0]; var t := 0; var there := [0, 0]; var was := [c.global_position, g.global_position]
		while t < 12000 and 0 in there:
			var up := [onward(h, way), onward(g, -way)]; await ticks(1); t += 1; var now_ := [c.global_position, g.global_position]
			for i in 2:
				if there[i]: (g if i else h).puppet = { "move": Vector3.ZERO } if i else { "drive": Vector2.ZERO }; continue
				var d := metres(now_[i]); if (d > long - 14.0 if (way if i == 0 else -way) > 0.0 else d < 14.0): there[i] = t; continue
				if t < 480: continue
				most[i] = Vector2(minf(most[i].x, up[i]), maxf(most[i].y, up[i])); if absf(here(was[i]).z) < 34.0: mid[i] = Vector2(minf(mid[i].x, up[i]), maxf(mid[i].y, up[i]))
				slow[i] = minf(slow[i], Vector2(now_[i].x - was[i].x, now_[i].z - was[i].z).length() * 120.0); if not (c.is_on_floor() if i == 0 else g.is_on_floor()): over[i] += 1
			was = now_
		note("%s: the car %.0f s, never slower than %.1f m/s, %.3f to %.3f above the road, and over the leaves %.3f to %.3f; the scooter %.0f s, %.1f m/s, %.3f to %.3f, %.3f to %.3f;" % ["to the city" if way > 0.0 else "home", there[0] / 120.0, slow[0], most[0].x, most[0].y, mid[0].x, mid[0].y, there[1] / 120.0, slow[1], most[1].x, most[1].y, mid[1].x, mid[1].y])
		ok(there[0] > 0 and there[1] > 0, "both arrive"); ok(slow[0] > 11.0 and slow[1] > 4.0, "nothing stops them"); ok(most.all(func(v: Vector2) -> bool: return v.y - v.x < 0.12) and mid.all(func(v: Vector2) -> bool: return v.y - v.x < 0.02), "no lip, no gap and no step")		# uphill the flat box of a car stands on its front edge
	s.leave(); h.puppet = { "move": Vector3.ZERO }; g.puppet = { "move": Vector3.ZERO }; await ticks(10); s.queue_free()
	# on foot over the middle, both at once
	h.put(at(-3.0, 0.05, 24.0)); g.put(at(0.2, 0.05, 24.0)); await ticks(20); var feet := Vector2(9, -9); var off := 0; var t := 0
	while here(h.global_position).z > -24.0 and t < 3000: await ticks(1); t += 1; h.puppet = { "move": bridge().transform.basis * Vector3(0, 0, -1), "run": 1 }; g.puppet = h.puppet; for q: Human in [h, g]: var y := here(q.global_position).y; feet = Vector2(minf(feet.x, y), maxf(feet.y, y)); off += 0 if q.is_on_floor() else 1
	note("on foot %.3f to %.3f, %d ticks in the air" % [feet.x, feet.y, off]); ok(t < 3000 and feet.y - feet.x < 0.05 and off == 0, "nor for their feet"); h.puppet = {}; await one()


## The two of them: one pulls the lever, the other one jumps; then both in one car; and then the other lever. Each has their own jumps.
func test_drive_two() -> void:
	await calm(); var g := await two(); var b := bridge(); var heard := []; b.jumped.connect(func(q: Human, m: float) -> void: heard.append([q.player, m])); if h.city_car: h.put(at(0, 0.1, 30)); await ticks(10)
	for k: String in ["bridge_jumps_0", "bridge_jumps_1"]: Save.state.stats.erase(k)
	var c := await car(g); h.put(at(5.8, 0.05, 25.0)); h.puppet = { "move": Vector3.ZERO }; await ticks(20); b._rest = 0.0; ok(b.levers[0].can_use(h), "one gets to the lever"); b.levers[0].use(h); ok(b.busy() and not b.levers[0].can_use(h) and not b.levers[1].can_use(h), "and nobody pulls the other way meanwhile")
	ok(await until(func() -> bool: return b.state == Drawbridge.HOLD, 6000), "half open"); set_down(c, at(3.0, 0.05, 55.0), 0.0); await ticks(4); g.puppet = { "drive": Vector2(0, -1) }; ok(await until(func() -> bool: return here(c.global_position).z < -26.0, 2000), "the second player is across"); g.puppet = { "drive": Vector2.ZERO }; ok(heard.size() == 1 and heard[0][0] == 1, "it was their jump")
	ok(int(Save.state.stats.get("bridge_jumps_1", 0)) == 1 and int(Save.state.stats.get("bridge_jumps_0", 0)) == 0, "and is counted for them alone"); await until(func() -> bool: return absf(c.speed) < 0.05, 900); c.use(g); await until(func() -> bool: return g.city_car == null, 400); await car(h); await car(g); ok(c._users().size() == 2 and c._users()[0] == h, "both in one car"); heard.clear()
	ok(await open_to(Drawbridge.HOLD), "half open"); set_down(c, at(-3.0, 0.05, -55.0), PI); await ticks(4); h.puppet = { "drive": Vector2(0, -1) }; ok(await until(func() -> bool: return here(c.global_position).z > 26.0, 2000), "both are across"); h.puppet = { "drive": Vector2.ZERO }; await until(func() -> bool: return absf(c.speed) < 0.05, 900)
	note("jumps %s;" % [heard]); ok(heard.size() == 2 and int(Save.state.stats.bridge_jumps_0) == 1 and int(Save.state.stats.bridge_jumps_1) == 2, "that counts for both"); for q: Human in [h, g]: c.use(q); await until(func() -> bool: return q.city_car == null, 400)
	await calm(); g.put(at(-5.8, 0.05, -25.0)); h.put(at(1.0, 0.05, 6.0)); h.puppet = { "move": Vector3.ZERO }; g.puppet = { "move": Vector3.ZERO }; ok(await open_to(Drawbridge.HOLD), "half open, with player 1 on the leaf"); await ticks(20); ok(here(h.global_position).y > 1.0, "up there"); ok(b.levers[1].can_use(g), "the other lever can be reached as well"); b.levers[1].use(g); ok(b.state == Drawbridge.SINK, "and brings it down")
	ok(await until(func() -> bool: return b.state == Drawbridge.SHUT, 4000), "shut"); ok(h.is_on_floor() and absf(here(h.global_position).y) < 0.05, "and player 1 has come down with it"); h.puppet = {}; await one()


func test_drive_jump() -> void:
	await calm(); for k: String in ["bridge_jump", "bridge_jumps_0"]: Save.state.stats.erase(k)
	Save.state.missions.erase("city_jump"); var c := await car(h); ok(h.city_car == c, "at the wheel"); var b := bridge(); var heard := []; b.jumped.connect(func(_h: Human, m: float) -> void: heard.append(m))
	for q: Array in [[60.0, 0.0, "a long run-up"], [38.0, 0.0, "from the line"], [22.0, 0.0, "from just before the leaf"], [-60.0, PI, "the other way"]]:
		ok(await open_to(Drawbridge.HOLD), "it stays half open"); heard.clear(); set_down(c, at(3.0 if q[1] == 0.0 else -3.0, 0.05, q[0]), q[1]); await ticks(6); h.puppet = { "drive": Vector2(0, -1) }; var high := -9.0; var to := -signf(q[0]); var low := 9.0; var up := 0.0; var t := 0
		while t < 1400:
			await ticks(1); t += 1; var l := here(c.global_position); high = maxf(high, l.y); low = minf(low, l.y); up = maxf(up, c.nose)
			if OS.has_environment("TRACE") and absf(l.z) < 18.0 and t % 6 == 0: print("   z %6.2f y %5.2f v %5.2f nose %5.1f %s" % [l.z, l.y, c.speed, rad_to_deg(c.nose), "fly" if b._trips.has(c) and b._trips[c].flying else ""])
			if l.z * to > 24.0 or l.y < -3.0: break
		var l := here(c.global_position); note("%s: %s m, %.1f high, %.0f degrees, ends at %.1f %.1f %.1f with %.1f m/s;" % [q[2], heard, high, rad_to_deg(up), l.x, l.y, l.z, c.speed]); ok(l.z * to > 20.0 and absf(l.y) < 0.3 and heard.size() == 1, "%s: over the gap and down on the road" % q[2]); h.puppet = {}; ok(low > -0.2, "not through the road")
	h.puppet = {}; ok(Save.state.missions.get("city_jump", {}).get("done", false) and Save.has("hat_jump") and h.rig.worn.has("hat") and Save.state.home.given.has("city_jump"), "three of them, and there are wings, and a wheel at home"); ok(int(Save.state.stats.bridge_jumps_0) == 4 and float(Save.state.stats.bridge_jump) > 13.0, "counted"); await calm()


## Slowly over the edge: a splash, and then everybody stands on dry land again.
func test_drive_too_slow() -> void:
	await calm(); var c := await car(h); var b := bridge(); var jumps := []; b.jumped.connect(func(_h: Human, m: float) -> void: jumps.append(m))
	for v: float in ([6.0] if OS.has_environment("TRACE") else [1.2, 3.0, 4.5, 6.0]):
		ok(await open_to(Drawbridge.HOLD), "half open"); jumps.clear(); set_down(c, at(3, 0.05, 17), 0.0); await ticks(4); var low := 9.0; var t := 0; var wet := false; var l := Vector3.ZERO
		while t < 2400 and not wet:
			h.puppet = { "drive": Vector2(0, clampf((c.speed - v) * 0.8, -1.0, 1.0)) }; await ticks(1); t += 1; l = here(c.global_position); low = minf(low, l.y); wet = l.y < -4.5
			if OS.has_environment("TRACE") and l.z < 4.0 and l.z > -6.0 and t % 8 == 0: print("   %.1f: z %6.2f y %5.2f v %5.2f nose %5.1f %s" % [v, l.z, l.y, c.speed, rad_to_deg(c.nose), "fly" if b._trips.has(c) and b._trips[c].flying else ""])
			if l.z < -18.0 or l.z > 40.0: break
		note("%.1f m/s: %s;" % [v, "splash after %.1f s" % (t / 120.0) if wet else "across at %.1f %.1f, %s" % [l.y, l.z, jumps]]); h.puppet = { "move": Vector3.ZERO }
		if wet: ok(await until(func() -> bool: return c.global_position.y > 2.0 and absf(here(c.global_position).z) > 14.0 or h.city_car == null and h.is_on_floor() and h.global_position.y > MuseCityConfig.SEA_LEVEL + 0.3, 1800), "out of the water again"); note("then at %s, %s" % [str(here(h.global_position).snapped(Vector3.ONE * 0.1)), "in the car" if h.city_car else "on foot"])
		if h.city_car != c: c = await car(h)
	h.puppet = {}; ok(await calm(), "and it shuts again")


## What stands on a leaf when it goes up: somebody who stays, a car with somebody in it, and an empty one. Nobody falls through, and in the end everybody is on the road.
func test_drive_on_the_leaf() -> void:
	var b := bridge(); var north := b.transform.basis * Vector3(0, 0, -1)
	for who: String in ["lever", "ship"]:
		await calm(); if h.city_car: h.put(at(0, 0.1, 30)); await ticks(10)
		h.put(at(1.0, 0.05, 6.0)); h.puppet = { "move": Vector3.ZERO }; var empty := await car(null, 1); set_down(empty, at(-3.0, 0.0, 5.0), 0.0); var other := await car(null, 2); set_down(other, at(3.0, 0.0, -7.0), 0.0); await ticks(30); b._rest = 0.0; b.ask(who); var low := 9.0; var worst := 0.0; var t := 0; var rode := 0.0
		while t < 5000 and not (b.state == Drawbridge.HOLD or b.state == Drawbridge.UP):
			await ticks(1); t += 1; if b.tilt <= 0.0: continue
			var l := here(h.global_position); if absf(l.z) < 14.0: var up := l.y - b.top(l.z); worst = maxf(worst, absf(up)); low = minf(low, up); rode = maxf(rode, l.y)
			for c: MuseRoadCar in [empty, other]: low = minf(low, here(c.global_position).y)
			if OS.has_environment("TRACE") and t % 60 == 0: print("   %s: %.1f deg, me %s v %s on floor %s, empty %s, other %s" % [who, deg(), l.snapped(Vector3.ONE * 0.01), h.velocity.snapped(Vector3.ONE * 0.1), h.is_on_floor(), here(empty.global_position).snapped(Vector3.ONE * 0.01), here(other.global_position).snapped(Vector3.ONE * 0.01)])
		var l := here(h.global_position); var e := here(empty.global_position); var o := here(other.global_position)
		note("%s: up after %.1f s at %.0f degrees; I rode up to %.1f and stand at %s, never more than %.2f from the leaf; the empty cars are at %s and %s;" % [who, t / 120.0, deg(), rode, l.snapped(Vector3.ONE * 0.1), worst, e.snapped(Vector3.ONE * 0.1), o.snapped(Vector3.ONE * 0.1)])
		ok(worst < 0.35 and low > -0.4, "carried, not dropped"); ok(absf(e.z) > 15.5 and absf(o.z) > 15.5 and absf(e.y) < 0.2 and absf(o.y) < 0.2, "the empty cars have rolled back to the road")
		if who == "ship": ok(absf(l.z) > 13.5 and absf(l.y) < 0.2 and h.is_on_floor(), "nobody stays on a leaf that stands up")
		else: ok(h.is_on_floor() and absf(l.z) < 14.0 and l.y > 0.5, "one can stand on the ramp")
	h.puppet = {}; ok(await calm(), "and it shuts again"); ok(h.is_on_floor(), "")


## Over the gap on foot and on a scooter; and somebody who only walks over the edge gets wet and out of the water again.
func test_drive_on_foot() -> void:
	var b := bridge(); var heard := []; b.jumped.connect(func(_h: Human, m: float) -> void: heard.append(m)); var way := b.transform.basis * Vector3(0, 0, -1)
	await calm(); if h.city_car: h.put(at(0, 0.1, 30)); await ticks(10)
	for q: Array in [["running", 1, false], ["walking", 0, false], ["on a scooter", 0, true], ["on a fast scooter", 1, true]]:
		heard.clear(); ok(await open_to(Drawbridge.HOLD), "half open"); h.put(at(2.0, 0.05, 50.0 if q[2] else 16.0), atan2(way.x, way.z)); h.puppet = { "move": Vector3.ZERO }; await ticks(20); var s: Scooter = null
		if q[2]: s = Scooter.park(at(2.0, 0.05, 48.0), atan2(way.x, way.z)); main.world.add_child(s); await ticks(10); s.mount(h); await ticks(10); ok(h.scooter == s, "rides")
		h.puppet = { "move": way, "run": q[1] }; var t := 0; var high := 0.0; var l := Vector3.ZERO; var wet := false
		while t < 1600:
			await ticks(1); t += 1; l = here(h.global_position); high = maxf(high, l.y); wet = wet or h.state == Human.SWIM or l.y < -6.0; if l.z < (-32.0 if q[2] else -20.0) or wet: break
			if OS.has_environment("TRACE") and absf(l.z) < 16.0 and t % 10 == 0: print("   %s: z %6.2f y %5.2f v %s %s" % [q[0], l.z, l.y, h.velocity.snapped(Vector3.ONE * 0.1), h.is_on_floor()])
		h.puppet = { "move": Vector3.ZERO }; note("%s: %s, %.1f high, %s;" % [q[0], "splash" if wet else "across at %.1f %.1f" % [l.y, l.z], high, heard]); ok(wet or (absf(l.y) < 0.3 or high > 4.0) and l.z < -19.0, "across, or wet")
		if q[2]: ok(not wet and heard.size() == 1, "a scooter flies over it"); if h.scooter: h.scooter.leave()
		if wet: h.rescue(); await ticks(30); ok(h.is_on_floor() and h.global_position.y > 1.0, "back on dry land")
		if s: await ticks(5); s.queue_free()
		await ticks(20)
	h.puppet = {}; ok(await calm(), "and it shuts again")


## The ship comes from the sea, the bridge opens for it, it sails through with somebody at the wheel, and the bridge shuts behind it. And back again. Everywhere else the bridge holds it off.
func test_drive_ship() -> void:
	await calm(); var b := bridge(); var s := main.ship; if h.city_car or h.scooter: h.put(at(0, 0.1, 30)); await ticks(10)
	var g := s.gangway(0); s.at = s._spot(0); s.yaw = s._turn(0); s.berth = 0; s.state = Ship.MOORED; await ticks(4); await put(g.x + 1.0, g.z, 0.0, 0.3); s.use(h); await until(func() -> bool: return s.state == Ship.SAIL and s.helmsman == h, 400); ok(s.helmsman == h, "at the wheel")
	for q: Array in [["from the sea", 1.0], ["out again", -1.0]]:
		var from := at(330.0 * q[1], 0, 6.0); var to := at(-62.0 * q[1], 0, 0.0) if q[1] > 0.0 else at(120.0, 0, 0.0); if q[1] > 0.0: s.at = Vector2(from.x, from.z); s.speed = 9.0; s.yaw = atan2(to.x - from.x, to.z - from.z)
		else: s.at = Vector2(at(-54, 0, 0).x, at(-54, 0, 0).z); s.speed = 0.0; s.yaw = atan2(to.x - s.at.x, to.z - s.at.y)
		b._rest = 0.0; s._bump = 0.0; await ticks(2); var t := 0; var slowest := 99.0; var side := 0.0; var up_at := 0.0; var bumps := 0.0; var under := 0.0
		while t < 9000:
			var d := Vector2(to.x, to.z) - s.at; await helm(Vector3(d.x, 0, d.y).normalized(), 4); t += 4; var l := b.inv * Vector3(s.at.x, 0, s.at.y); if up_at == 0.0 and b.tilt > Drawbridge.CLEARED: up_at = t / 120.0; note("up when it is %.0f m away;" % absf(l.x))
			if absf(l.x) < 24.0: slowest = minf(slowest, absf(s.speed)); side = maxf(side, absf(l.z)); under = maxf(under, Drawbridge.WIDE - b.tilt)
			bumps = maxf(bumps, s._bump)
			if OS.has_environment("TRACE") and t % 120 == 0: print("   ship %s v %.1f yaw %.0f, bridge %d %.0f deg for %s" % [l.snapped(Vector3.ONE * 0.1), s.speed, rad_to_deg(s.yaw), b.state, deg(), b.why])
			if l.x * q[1] < -44.0: break
		var l := b.inv * Vector3(s.at.x, 0, s.at.y); note("%s: through after %.0f s, at %.1f m/s at least, %.1f m from the middle at most, bumps %.1f;" % [q[0], t / 120.0, slowest, side, bumps]); ok(l.x * q[1] < -40.0 and (slowest > 9.0 or q[1] < 0.0), "%s: through it sails" % q[0]); ok(bumps <= 0.0 and side < 7.0, "without touching anything"); ok(h.aboard == s or h.state == Human.HELM, "with everybody aboard")
		ok(await until(func() -> bool: return b.state == Drawbridge.SHUT, 6000), "and the bridge shuts behind it")
	# elsewhere, and where it is shut
	for q: Array in [["at a pier in the west", 70.0], ["further east", -60.0], ["at the shut leaves", 0.0]]:
		await calm(); b._rest = 9999.0; var p := at(60.0, 0, q[1]); s.at = Vector2(p.x, p.z); var into := b.transform.basis * Vector3(-1, 0, 0); s.yaw = atan2(into.x, into.z); s.speed = 12.0; var near := 99.0
		for i in 200: await helm(into, 5, true); near = minf(near, (b.inv * Vector3(s.at.x, 0, s.at.y)).x)
		note("%s: it comes to within %.1f m;" % [q[0], near]); ok(near > 14.0, "%s: held off" % q[0])
	s.at = Vector2(-150, -420); s.yaw = -PI * 0.5; s.speed = 12.0; var land := -99.0; for i in 200: await helm(Vector3(-1, 0, 0), 5, true); land = maxf(land, MuseCityConfig.shore(Vector3(s.at.x, 0, s.at.y)))
	note("at the quay of the city it stays %.1f m out" % -land); ok(land < -9.0, "nor does it sail into the city")
	b._rest = 0.0; s.at = s._spot(0); s.yaw = s._turn(0); s.speed = 0.0; h.puppet = { "move": Vector3.ZERO }; s.state = Ship.MOORED; await ticks(10); if s.helmsman: s.use(h)
	h.puppet = {}; await ticks(200); if h.state != Human.WALK: h.put(at(0, 0.1, 30))


## A small boat with a long neck: it toots, waits for the bridge, sails through below the open leaves, and the bridge shuts behind it. Whoever is just jumping may finish first.
func test_drive_tall_boat() -> void:
	await calm(); var b := bridge(); var g: TallBoat = main.muse_city.drive.boat; if h.city_car or h.scooter: h.put(at(0, 0.1, 30)); await ticks(10)
	h.put(at(2.0, 0.05, 32.0)); h.puppet = { "move": Vector3.ZERO }; var toots: int = Sfx.heard.get("bridge_toot", 0); g._pause = 9999.0
	for q: Array in [["out to sea", false], ["home again, while somebody is jumping", true]]:
		b._rest = 0.0; if q[1]: ok(await open_to(Drawbridge.HOLD), "half open for a jump")
		g.start(); var t := 0; var flat := 90.0; var side := 0.0; var wait := 0; var still := 0; var from := here(g.global_position)
		while g.sails and t < 26000:
			await ticks(1); t += 1; var l := here(g.global_position); if absf(l.x) < 11.0: flat = minf(flat, deg()); side = maxf(side, absf(l.z))
			if g.speed < 0.05 and g.to_go() > 0.0: wait += 1
			if q[1] and b.state == Drawbridge.HOLD and b.why == "lever": still += 1
			if OS.has_environment("TRACE") and t % 240 == 0: print("   boat %s v %.1f to go %.0f, bridge %d %.0f deg for %s" % [l.snapped(Vector3.ONE * 0.1), g.speed, g.to_go(), b.state, deg(), b.why])
		var to := here(g.global_position); note("%s: from %s to %s in %.0f s, %.0f s of them waiting; the leaves at %.0f degrees at least above it, %.1f m from the middle at most;" % [q[0], from.snapped(Vector3.ONE), to.snapped(Vector3.ONE), t / 120.0, wait / 120.0, flat, side])
		ok(not g.sails and signf(to.x) != signf(from.x), "%s: it has arrived" % q[0]); ok(flat >= rad_to_deg(Drawbridge.CLEARED) - 0.1 and side < 5.0, "its neck fits through"); if q[1]: ok(still > 100, "those who jump may finish")
		ok(await until(func() -> bool: return b.state == Drawbridge.SHUT, 6000), "and the bridge shuts behind it")
	ok(Sfx.heard.get("bridge_toot", 0) >= toots + 2, "it toots"); h.puppet = {}; g._pause = 9999.0


## How near a small boat comes to the hull of the big ship.
func off_hull(s: Ship, p: Vector3) -> float:
	var q := s.global_transform.affine_inverse() * p; var o := Vector2(q.x, q.z); if Geometry2D.is_point_in_polygon(o, s._hull): return 0.0
	var best := INF; for i in s._hull.size(): best = minf(best, Geometry2D.get_closest_point_to_segment(o, s._hull[i], s._hull[(i + 1) % s._hull.size()]).distance_to(o))
	return best
## At the wheel, on the way through the open leaves, and in the middle of them. From the sea (1) or from the bay (-1).
func half_through(way: float, stop := false) -> void:
	var s := main.ship; var b := bridge()
	if s.helmsman != h: s.at = s._spot(0); s.yaw = s._turn(0); s.berth = 0; s.speed = 0.0; s.state = Ship.MOORED; await ticks(4); var g := s.gangway(0); await put(g.x + 1.0, g.z, 0.0, 0.3); s.use(h); await until(func() -> bool: return s.state == Ship.SAIL and s.helmsman == h, 400)
	var from := at(74.0 * way, 0, 0); var to := at(-70.0 * way, 0, 0); s.at = Vector2(from.x, from.z); s.yaw = atan2(to.x - from.x, to.z - from.z); s.speed = 3.0; s._bump = 0.0; b._rest = 0.0; await ticks(2)
	for i in 1500: await helm((to - from).normalized(), 4); if here(Vector3(s.at.x, 0, s.at.y)).x * way < 7.0: break
	if stop: for i in 300: await helm((from - to).normalized() * 0.5, 2); if s.speed < 0.4: break
## Lets go of the wheel, like anybody.
func let_go() -> void: h.puppet = { "move": Vector3.ZERO, "use": 2 }; await ticks(2); h.puppet = { "move": Vector3.ZERO }; await ticks(2)


## Somebody lets go of the wheel right below the open leaves. The current takes the ship along, the bridge shuts, and whoever waits in a car can go on; whoever stands on deck goes on standing there. The small boat gets through all the same, and at the wheel everything is as before.
func test_drive_ship_left() -> void:
	await calm(); var b := bridge(); var s := main.ship; var g: TallBoat = main.muse_city.drive.boat; if h.city_car or h.scooter: h.put(at(0, 0.1, 30)); await ticks(10)
	g.out = true; g.d = 0.0; g.sails = false; g._pause = 9999.0
	for q: Array in [["from the sea", 1.0], ["from the bay, and right in the middle", -1.0], ["asleep at the wheel", 1.0]]:
		await half_through(q[1], q[0] != "from the sea"); if q[1] < 0.0: s.yaw += 0.2; await helm(Vector3.ZERO, 30)		# and not even straight
		ok(b.state == Drawbridge.UP and b.below(), "%s: below the open leaves" % q[0]); var asleep: bool = q[0].begins_with("asleep")
		if asleep: h.puppet = { "move": Vector3.ZERO }
		else: await let_go(); ok(s.helmsman == null and h.state == Human.WALK and h.aboard == s, "nobody at the wheel")
		var some := line_up([24.0], [24.0]); var gone: Array = some.map(func(c: MuseRoadCar) -> float: return c.distance_along); var stood := s.global_transform.affine_inverse() * h.global_position; var t := 0; var slid := 0.0; var fast := 0.0; var began := 0.0; var clear := 90.0
		while b.state != Drawbridge.SHUT and t < 14400:
			await ticks(1); t += 1; slid = maxf(slid, (s.global_transform.affine_inverse() * h.global_position).distance_to(stood)); fast = maxf(fast, s._drift.length()); if began == 0.0 and s._drift.length() > 0.1: began = t / 120.0
			var x := absf(here(Vector3(s.at.x, 0, s.at.y)).x); if x < 19.0: clear = minf(clear, deg())
			if OS.has_environment("TRACE") and t % 240 == 0: print("   left: ship %s yaw %.0f drift %.1f idle %.0f, bridge %d %.0f deg for %s" % [here(Vector3(s.at.x, 0, s.at.y)).snapped(Vector3.ONE * 0.1), rad_to_deg(s.yaw), s._drift.length(), s.idle, b.state, deg(), b.why])
		var l := here(Vector3(s.at.x, 0, s.at.y)); note("%s: the current takes it after %.0f s, at %.1f m/s at most, to %.0f m from the middle; shut after %.0f s, the leaves never below %.0f degrees above it, and whoever stands on deck has moved by %.2f m;" % [q[0], began, fast, l.x, t / 120.0, clear, slid])
		ok(t < (120 if asleep else 90) * 120, "%s: the bridge is shut in time" % q[0]); ok(l.x * q[1] < -24.0, "the ship is out on the side where it was going"); ok(clear > rad_to_deg(Drawbridge.CLEARED) - 0.1, "its masts are not touched"); ok(slid < 0.35 and h.aboard == s and s.holds(h.global_position), "nobody is pushed overboard")
		ok(await until(func() -> bool: return range(some.size()).all(func(i: int) -> bool: return fposmod(some[i].distance_along - gone[i], traffic_lane().total) > 70.0), 3600), "whoever has waited in a car drives on"); quiet()
		if asleep: ok(s.helmsman == h, "still at the wheel"); break
		# the small boat, with the ship still lying about
		var was := here(g.global_position); g.start(); t = 0; var near := INF; var wait := 0
		while g.sails and t < 26000:
			await ticks(1); t += 1; near = minf(near, off_hull(s, g.global_position)); if g.speed < 0.05 and g.to_go() > 0.0: wait += 1
			if OS.has_environment("TRACE") and t % 240 == 0: print("   boat %s v %.1f waits %.0f, ship %s drift %.1f, bridge %d %.0f deg" % [here(g.global_position).snapped(Vector3.ONE * 0.1), g.speed, g._waits, here(Vector3(s.at.x, 0, s.at.y)).snapped(Vector3.ONE * 0.1), s._drift.length(), b.state, deg()])
		note("the small boat is through %.0f s later, %.0f s of them waiting, never nearer to the ship than %.1f m, which now lies at %s;" % [t / 120.0, wait / 120.0, near, here(Vector3(s.at.x, 0, s.at.y)).snapped(Vector3.ONE)]); ok(not g.sails and signf(here(g.global_position).x) != signf(was.x), "the small boat still gets through"); ok(near > 2.0, "past the ship, not through it")
		ok(await until(func() -> bool: return b.state == Drawbridge.SHUT, 6000), "and the bridge shuts again"); h.global_position = s.helm() + Vector3.UP * 0.05; await ticks(30); ok(s.can_use(h), "the wheel is free"); s.use(h); await ticks(200); ok(s.helmsman == h and h.state == Human.HELM, "and somebody takes it")
	# taking the wheel while the current has the ship
	await half_through(1.0, true); await let_go(); ok(await until(func() -> bool: return s._drift.length() > 1.2, 4000), "the current has it"); s.use(h); var into := b.transform.basis * Vector3(-1, 0, 0); var t2 := 0
	while t2 < 1800 and (s.speed < 6.0 or s._drift.length() > 0.01): await helm(into, 4); t2 += 4
	note("back at the wheel it makes %.1f m/s after %.0f s" % [s.speed, t2 / 120.0]); ok(t2 < 1800 and s.helmsman == h, "back at the wheel it sails as ever")
	s.at = s._spot(0); s.yaw = s._turn(0); s.speed = 0.0; h.puppet = { "move": Vector3.ZERO }; s.state = Ship.MOORED; await ticks(10); if s.helmsman: s.use(h)
	h.puppet = {}; await ticks(200); if h.state != Human.WALK: h.put(at(0, 0.1, 30))
	g.out = true; g.d = 0.0; g.sails = false; g._pause = 9999.0


## The lane that goes over the bridge: on the road from end to end, on the right, at the height of the road, and with nothing in its way.
func test_drive_lane() -> void:
	await calm(); var t := main.muse_city.traffic; var lane: MuseTraffic.Lane = null; for l in t.lanes: if l.gates.size(): lane = l
	if not ok(lane != null and lane.gates.size() == 2 and t.lanes.filter(func(l: MuseTraffic.Lane) -> bool: return l.gates.size() > 0).size() == 1, "one lane goes over the bridge"): return
	var space := main.get_world_3d().direct_space_state; var off := []; var high := 0.0; var box := BoxShape3D.new(); box.size = Vector3(1.9, 1.3, 4.5); var q := PhysicsShapeQueryParameters3D.new(); q.shape = box; q.collision_mask = 1; q.exclude = t.cars.map(func(k: MuseRoadCar) -> RID: return k.get_rid()); var what := {}; var bend := 0.0; var d := lane.away.x - 30.0; var cars: Array[RID] = q.exclude
	while d < lane.away.y + 30.0:
		var a := lane.at(d); var b := lane.at(d + 0.5); var c := lane.at(d + 1.5); var y := lane.road(d).x; var p := Vector3(a.x, y, a.y); d += 0.5; bend = maxf(bend, absf((b - a).angle_to(c - b)))
		if not MuseTraffic.on_road(p, 1.02): off.append(p.snapped(Vector3.ONE * 0.1))
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 1.5, 1, cars)); if r.is_empty(): off.append(["no ground", p.snapped(Vector3.ONE * 0.1)])
		elif absf(r.position.y - y + 0.01) > high and (absf(p.x + 286.6) > 4.5 or absf(r.position.y - y) > 0.085):		# but for the edge of the doormat
			high = absf(r.position.y - y + 0.01); if high > 0.025: what["height"] = [snappedf(high, 0.001), p.snapped(Vector3.ONE * 0.1), Town.what(main.muse_city.gen, r, p)]
		q.transform = Transform3D(Basis(Vector3.UP, atan2(-(b - a).x, -(b - a).y)), p + Vector3.UP * 0.80); for h_: Dictionary in space.intersect_shape(q, 6): what[Town.what(main.muse_city.gen, h_, p)] = p.snapped(Vector3.ONE * 0.1)
	var stops := []; for i in lane.stops.size(): if lane.which[i] == 36: stops.append(snappedf(lane.stops[i], 0.1))
	var g := lane.gates; note("%.0f m round, %.0f of them out of town; the road is met to %.3f m; sharpest %.2f; waits at %s for the bridge, at %s for people; %d cars;" % [lane.total, lane.away.y - lane.away.x, high, bend, g.map(func(v: Vector2) -> Array: return [here(_at(lane, v.x)).snapped(Vector3.ONE * 0.1), here(_at(lane, v.y)).snapped(Vector3.ONE * 0.1)]), stops, lane.cars.size()])
	ok(off.is_empty(), "on the road all the way: %s" % str(off.slice(0, 6))); ok(high < 0.04, "at the height of the road"); ok(what.is_empty(), "nothing in the way: %s" % what); ok(bend < 0.5, "no corners"); ok(stops.size() == 2, "it waits for people at the crossing, there and back")
func _at(lane: MuseTraffic.Lane, d: float) -> Vector3: var p := lane.at(d); return Vector3(p.x, lane.road(d).x, p.y)


## Those who drive by themselves come over the bridge: they wait at the line, one behind the other, while it is open, nobody is on it when it goes up, and then all of them go on.
func traffic_lane() -> MuseTraffic.Lane:
	for l in main.muse_city.traffic.lanes: if l.gates.size(): return l
	return null
## Sets the cars of that lane down: `there` are metres before the line on the way to the old town, `home` on the way back; all the others are somewhere in the city.
func line_up(there: Array, home: Array) -> Array:
	var t := main.muse_city.traffic; Town.hush(t, false); var lane := traffic_lane(); var out := []; var n := 0; var rest := lane.total - (lane.away.y - lane.away.x) - 80.0
	for i in lane.cars.size():
		var c := lane.cars[i]; var d := lane.gates[0].x - float(there[i]) if i < there.size() else lane.gates[1].x - float(home[i - there.size()]) if i < there.size() + home.size() else fposmod(lane.away.y + 40.0 + rest * n / float(lane.cars.size()), lane.total); if i >= there.size() + home.size(): n += 1
		else: out.append(c)
		var p := _at(lane, d); var q := _at(lane, d + 0.6); c.ai = true; c.distance_along = d; c.transform = Transform3D(Basis(Vector3.UP, atan2(p.x - q.x, p.z - q.z)), p); c.speed = c.cruise; c.far = false; c.set_physics_process(true); c.reset_physics_interpolation()
	lane.changed = true; lane.measure(); return out
## Two of them in one another?
func apart(cars: Array) -> float:
	var least := INF; for a: MuseRoadCar in cars: for b: MuseRoadCar in cars: if a != b: least = minf(least, a.global_position.distance_to(b.global_position))
	return least


func test_drive_traffic() -> void:
	await calm(); await clear(); var b := bridge()
	h.put(at(-5.6, 0.05, 31.0)); h.puppet = { "move": Vector3.ZERO }; var some := line_up([26.0, 44.0, 66.0, -20.0], [18.0, 40.0, 58.0]); var gone := {}; for c: MuseRoadCar in some: gone[c] = 0.0
	b._rest = 0.0; b.ask("lever"); var low := INF; var on_leaf := 0; var over_line := 0.0; var level := 0.0; var t := 0
	while b.state != Drawbridge.HOLD and t < 4000:
		await ticks(1); t += 1; low = minf(low, apart(some)); if b.tilt > 0.0: on_leaf += some.filter(func(c: MuseRoadCar) -> bool: return absf(here(c.global_position).z) < 16.0).size()
	await ticks(600); var stand := some.map(func(c: MuseRoadCar) -> Vector3: return here(c.global_position).snapped(Vector3.ONE * 0.1)); var waiting := some.filter(func(c: MuseRoadCar) -> bool: return c.speed < 0.05); note("they stand at %s, %d of them wait;" % [stand, waiting.size()])
	ok(on_leaf == 0, "nobody is on it when it goes up"); ok(waiting.size() == 6 and stand.all(func(p: Vector3) -> bool: return absf(p.z) > 28.0), "six of them wait before the line, and the one that was past it has gone on"); ok(low > 4.9, "one behind the other (%.1f m)" % low)
	h.put(at(6.0, 0.05, 23.6)); await ticks(20); ok(b.levers[0].can_use(h), "one still gets to the lever"); b.levers[0].use(h); ok(b.state == Drawbridge.SINK, "and with it the bridge comes down"); h.put(at(-5.6, 0.05, 40.0))
	for c: MuseRoadCar in some: gone[c] = c.distance_along
	ok(await until(func() -> bool: return b.state == Drawbridge.SHUT, 4000), "shut"); var lane := traffic_lane(); t = 0; var close := INF
	while t < 5400:
		await ticks(1); t += 1; if t % 6 == 0: close = minf(close, apart(some)); for c: MuseRoadCar in some: level = maxf(level, absf(c.global_position.y - lane.road(c.distance_along).x))
		if some.all(func(c: MuseRoadCar) -> bool: return fposmod(c.distance_along - gone[c], lane.total) > 95.0): break
	note("all are across %.0f s after it has shut, never nearer than %.1f m, %.3f m from the road at most;" % [t / 120.0, close, level]); ok(t < 5400, "they go on, past somebody who stands at the rail"); ok(close > 4.4 and level < 0.05, "in line, and on the road"); await calm()


## One that cannot get off in time, because somebody has left a car in its way: it rolls back to the road and goes on later.
func test_drive_traffic_stuck() -> void:
	await calm(); await clear(); var b := bridge(); h.put(at(0.0, 0.05, 40.0)); h.puppet = { "move": Vector3.ZERO }; var block := await car(null, 1); set_down(block, at(-3.6, 0.0, 12.5), PI); block._idle = -999.0; var some := line_up([-22.0, -34.0], [120.0]); await ticks(240)
	var where := some.map(func(c: MuseRoadCar) -> Vector3: return here(c.global_position).snapped(Vector3.ONE * 0.1)); b._rest = 0.0; b.ask("ship"); var low := 9.0; var t := 0
	while b.state != Drawbridge.UP and t < 6000: await ticks(1); t += 1; for c: MuseRoadCar in some + [block]: if absf(here(c.global_position).z) < 30.0: low = minf(low, here(c.global_position).y)
	var then := some.map(func(c: MuseRoadCar) -> Vector3: return here(c.global_position).snapped(Vector3.ONE * 0.1)); note("they stood at %s; up it goes after %.0f s, and they are at %s, the empty car at %s, none lower than %.2f;" % [where, t / 120.0, then, here(block.global_position).snapped(Vector3.ONE * 0.1), low])
	ok(b.state == Drawbridge.UP and low > -0.4, "nobody falls through"); ok(then.slice(0, 2).all(func(p: Vector3) -> bool: return absf(p.z) > 15.5 and absf(p.y) < 0.1), "they are back on the road")
	set_down(block, at(-6.0 + 12.0, 0.0, 90.0), 0.0); var lane := traffic_lane(); var from := some.map(func(c: MuseRoadCar) -> float: return c.distance_along); ok(await until(func() -> bool: return b.state == Drawbridge.SHUT, 9000), "it shuts")
	ok(await until(func() -> bool: return range(2).all(func(i: int) -> bool: return fposmod(some[i].distance_along - from[i], lane.total) > 60.0 and fposmod(some[i].distance_along - from[i], lane.total) < 900.0), 6000), "and they drive on"); await calm()


## When all of that is over: shut, dark, and the road is free.
func test_drive_ends() -> void:
	ok(await calm(), "shut"); await clear(); await until(func() -> bool: return bridge()._down <= 0.0, 600); var b := bridge(); var space := main.get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); var o := BoxShape3D.new(); o.size = Vector3(5.6, 1.6, 1.0); q.shape = o; q.collision_mask = 1; var hit := {}; var long := metres(MuseBridge.PATH[-1]); var d := 4.0
	while d < long - 4.0:
		for side: float in [3.05, -3.05]: var t := Wayside.beside(d, 1.0, side); q.transform = Transform3D(t.basis, t.origin + Vector3.UP * 1.0); for r: Dictionary in space.intersect_shape(q, 4): hit[Town.what(main.muse_city.gen, r, t.origin)] = snappedf(d, 0.1)
		d += 0.9
	ok(b.tilt == 0.0 and b._trips.is_empty() and b._feet.is_empty() and b._down <= 0.0 and b.is_shut() and not b.stops(), "the gates are up"); ok(b._eyes.all(func(m: StandardMaterial3D) -> bool: return m.emission_energy_multiplier < 0.01), "the lamps are out"); ok(hit.is_empty(), "nothing stands in the road: %s" % hit); note("%.0f m of road, 11.7 m wide, with nothing in it" % long)
