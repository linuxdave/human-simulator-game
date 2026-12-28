extends Node
## The life in the streets of the city: the people on its pavements, the traffic that waits for them, and the cars that stand along the kerbs. The real main scene and Main.use.
## Needs --test-save. "--only people,kerb" runs those parts alone, so the parts can run side by side.
var main: Main
var total := 0
var bad := 0
var part := ""


func check(ok: bool, what: String, detail: Variant = "") -> void:
	total += 1; if not ok: bad += 1
	print("CITY_LIFE %s %s: %s%s" % ["PASS" if ok else "FAIL", part, what, "" if str(detail) == "" else " (%s)" % str(detail).left(700)])

func ticks(n: int) -> void: for i in n: await get_tree().physics_frame
func until(fn: Callable, n: int) -> bool:
	for i in n:
		if fn.call(): return true
		await get_tree().physics_frame
	return fn.call()
func still(h: Human) -> void: h.puppet = {"move": Vector3.ZERO}
func place(h: Human, p: Vector3, yaw := 0.0) -> void: h.put(p, yaw); still(h); await ticks(12); await until(func() -> bool: return h.is_on_floor(), 360)
func offer(h: Human) -> String: main._find_use(); return String(main._offer(h)[1])
func press(h: Human) -> void: main._find_use(); main.use(h)
func crowd() -> MuseCrowd: return main.muse_city.people
func traffic() -> MuseTraffic: return main.muse_city.traffic
func about() -> Array: return crowd().people.filter(func(q: MuseCitizen) -> bool: return not q.lost)


func _ready() -> void:
	var args := OS.get_cmdline_user_args(); if not args.has("--test-save"): print("refusing to run without --test-save"); get_tree().quit(2); return
	Save.state = Save.fresh(); var s: Dictionary = Save.state.settings; s.mood = "morning"; s.snow = "off"; s.music = 0.0; s.giant_ocean = "asleep"; s.giant_forest = "asleep"; Save.state.stats.seconds = 100.0; Quality.hold = true
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); add_child(main)
	while not main.ready_to_play: await get_tree().process_frame
	main.play(); await ticks(30)
	for p in (args[args.find("--only") + 1] if args.has("--only") else "ways,people,button,stripes,kerb,both,dodge,corners,away").split(","): part = p; await call("part_" + p)
	print("CITY_LIFE_RESULT %d/%d" % [total - bad, total]); get_tree().quit(1 if bad else 0)


# ---- the pavements -------------------------------------------------------------------------------------------------------
func part_ways() -> void:
	var c := crowd(); var space := main.get_world_3d().direct_space_state; var shape := CapsuleShape3D.new(); shape.radius = 0.24; shape.height = 1.5; var q := PhysicsShapeQueryParameters3D.new(); q.shape = shape; q.collision_mask = 1; var shut := []; var ways := 0; var floors := []
	for x in range(MuseCityPlan.LOW, 4):
		for z in range(MuseCityPlan.LOW, 4):
			for side in 4:
				if MuseCrowd.closed(Vector2i(x, z), side): continue
				for out: float in [MuseCrowd.IN, MuseCrowd.OUT]:
					ways += 1; var long := MuseCrowd.half(side) + out; var at := -long
					while at <= long:
						var p := MuseCrowd.spot(Vector2i(x, z), side, at, out); q.transform = Transform3D(Basis(), p + Vector3.UP * 0.95); var hit := space.intersect_shape(q, 1)
						if not hit.is_empty(): shut.append("%d,%d side %d, %.1f along, %.2f out: %s" % [x, z, side, at, out, hit[0].collider.name]); break
						at += 0.4
					var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(MuseCrowd.spot(Vector2i(x, z), side, 3.0, out) + Vector3.UP, MuseCrowd.spot(Vector2i(x, z), side, 3.0, out) + Vector3.DOWN, 1)); if g.is_empty() or absf(g.position.y - MuseCrowd.Y) > 0.12: floors.append("%d,%d side %d" % [x, z, side])
	check(ways == 2 * (64 * 4 - 2) and shut.is_empty(), "both ways along every pavement of the city are free from corner to corner", shut if shut else "%d ways" % ways)
	check(floors.is_empty(), "and there is a pavement under them", floors)
	var seats := 0; var tight := []; var chairs := 0
	for key: Vector3i in c.places:
		for s: Dictionary in c.places[key]:
			seats += 1; if key.z == 0 or key.z < 4: chairs += 1
			if s.has("do"): continue
			if not c.room(s.off): tight.append("%s at %s" % [key, (s.off as Vector3).snapped(Vector3.ONE * 0.1)])
	check(seats > 350 and tight.is_empty(), "before every bench and every café chair is room to stand", tight if tight else "%d seats, %d of them along the streets" % [seats, chairs])


# ---- people --------------------------------------------------------------------------------------------------------------
## Over a minute at a busy corner: where they walk, how they cross, and whether anybody turns up out of nothing.
func part_people() -> void:
	var c := crowd(); var t := traffic(); var p := main.human; var o := MuseCityConfig.CENTER; await place(p, Vector3(o.x + 57.0, 3.6, o.z + 47.0), 0.6); await ticks(60)
	var few := 99; var road := {}; var solid := {}; var under := {}; var popped := []; var walked := {}; var was := {}; var states := {}; var crossed := {}; var probe := PhysicsShapeQueryParameters3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.14; cap.height = 1.4; probe.shape = cap; probe.collision_mask = 1; var space := main.get_world_3d().direct_space_state; var gone := {}
	var kinds := {}; var least := INF; var talks := {}; var odd := []; var round_ := 0.0;
	for i in 1500:
		await ticks(6); var here := about(); few = mini(few, here.size())
		for q: MuseCitizen in c.people:
			if q.lost: gone[q] = true; was.erase(q); continue
			var g := q.global_position; var f := Vector2(g.x, g.z); states[q.state] = int(states.get(q.state, 0)) + 1; kinds[q._clip] = true
			if was.has(q) and (was[q] as Vector3).distance_to(g) > 3.0: gone[q] = true
			if gone.has(q):
				gone.erase(q); var d := g.distance_to(p.global_position); if i > 0 and d < MuseCrowd.CLOSE - 1.5 or c.seen(g): popped.append("%s %.0f m away" % [q.title, d])
			elif was.has(q): walked[q.title] = float(walked.get(q.title, 0.0)) + (was[q] as Vector3).distance_to(g)
			was[q] = g; if q._over >= 0: crossed[[q.title, q._over]] = true
			if g.distance_to(p.global_position) < 30.0: round_ += 1.0 / 1500.0
			if q.with and q.state == Person.BUSY and q.with.state == Person.BUSY and q.with.with == q and q.get_instance_id() < q.with.get_instance_id():
				var to := q.with.global_position - g; to.y = 0.0; var key := [q.title, q.with.title]; talks[key] = int(talks.get(key, 0)) + 1
				if talks[key] == 12 and (to.length() < 0.55 or to.length() > 1.9 or q.facing().dot(to.normalized()) < 0.9 or q.with.facing().dot(to.normalized()) > -0.9): odd.append("%s and %s, %.1f m apart" % [q.title, q.with.title, to.length()])
			if q.state != Person.STROLL and q.state != Person.PAUSE: continue
			if MuseTraffic.on_road(g, 0.35) and MuseTraffic.crossing(f, 0.7) < 0: road[q.title] = g.snapped(Vector3.ONE * 0.1)
			if q._slide <= 0.0: probe.transform = Transform3D(Basis(), g + Vector3.UP * 0.95); var hit := space.intersect_shape(probe, 1); if not hit.is_empty() and not hit[0].collider is MuseRoadCar: solid[q.title] = "%s in %s" % [g.snapped(Vector3.ONE * 0.1), hit[0].collider.name]
			for car in t.cars:
				var l := car.global_transform.affine_inverse() * g; if absf(l.y) > 2.0 or absf(l.x) > 3.0 or absf(l.z) > 6.0: continue
				if absf(l.x) < 0.85 and absf(l.z) < 2.15: under[q.title] = "%s, car at %.1f m/s" % [g.snapped(Vector3.ONE * 0.1), car.speed]
				if absf(l.x) < 0.95 and l.z < -2.1 and car.speed > 1.5: least = minf(least, -l.z - 2.1)
	check(few >= MuseCrowd.MOST - 6 and round_ >= 7.0, "there are always people about in the streets round a player", "never fewer than %d of %d; %.0f of them within 30 m, on the average" % [few, MuseCrowd.MOST, round_])
	var names := {}; for q: MuseCitizen in c.people: names[q.title] = true
	check(names.size() == MuseCrowd.MOST and talks.size() >= 5 and odd.is_empty(), "no two are the same; and some stop for a chat, face to face", odd if odd else "%d names, %d chats" % [names.size(), talks.size()])
	check(road.is_empty(), "nobody walks on a road but over the stripes", road)
	check(solid.is_empty(), "nobody walks through anything that stands on the pavement", solid)
	check(under.is_empty(), "nobody is ever under a car", under if under else "the closest was %.1f m before a moving bumper" % least)
	check(popped.is_empty(), "nobody turns up where a player can see it", popped)
	check(crossed.size() >= 12, "they cross the streets", "%d times in 75 s" % crossed.size()); var far := walked.values(); far.sort(); check(far[-1] > 60.0 and far[far.size() / 2] > 12.0, "and get about", "the longest walk %.0f m, half of them more than %.0f m" % [far[-1], far[far.size() / 2]])
	check(kinds.size() >= 12 and states.has(Person.SIT) and states.has(Person.BUSY), "some walk, some sit, some chat and some look about", kinds.keys())
	var q: MuseCitizen = about().filter(func(x: MuseCitizen) -> bool: return x.state == Person.STROLL)[0]; var animals: int = Save.state.get("animals", []).size(); q.licked(p); await ticks(30); var turned := q.state == Person.ANIMAL; await until(func() -> bool: return q.lost or q.calm() and q.state != Person.WATCH, 2400); await ticks(600)
	check(turned and Save.state.animals.size() == animals + 1 and (q.lost or q.calm()), "one lick, and they believe that they are an animal; then they go on with their day", [turned, Save.state.animals, q.state])


## Somebody right beside a player who stands at a lift, and beside one who does not.
func part_button() -> void:
	var c := crowd(); var p := main.human; var e: MuseElevator = main.muse_city.gen.elevators[0]; var q: MuseCitizen = c.people[0]; q.process_mode = Node.PROCESS_MODE_DISABLED
	await place(p, e._street_exit + Vector3.UP * 0.2, PI); var lift := offer(p); q.vanish(); q.turn_up(p.global_position + Vector3(0.6, 0, 0.3), 0.0); q._quiet = 0.0; var both := offer(p); check(lift != "" and both == lift, "at a lift the button is for the lift, whoever walks by", [lift, both])
	var b: Node3D = main.muse_city.boards[0]; await place(p, b.global_position + b.global_basis.z * 1.6 + Vector3.UP * 0.2); var job := offer(p); q.turn_up(p.global_position + Vector3(0.4, 0, 0.2), 0.0); q._quiet = 0.0; both = offer(p); check(job != "" and both == job, "and at a board it is for the board", [job, both])
	var o := MuseCityConfig.CENTER; await place(p, Vector3(o.x + 30.0, 3.7, o.z + 9.5)); q.turn_up(p.global_position + Vector3(0.6, 0, 0.0), 0.0); q._quiet = 0.0; both = offer(p); check(both.ends_with("Say hello to %s" % q.title), "elsewhere one says hello", both); q.process_mode = Node.PROCESS_MODE_INHERIT


## A player on the stripes, and people who want to go over.
func part_stripes() -> void:
	var t := traffic(); var p := main.human; var o := MuseCityConfig.CENTER; var spot := Vector3(o.x + 60.0 + 2.7, 3.4, o.z + 8.15); var n := MuseTraffic.crossing(Vector2(spot.x, spot.z)); await place(p, Vector3(spot.x, 3.6, spot.z), 0.0)
	check(n >= 0, "the crossing is where it is painted", n); var close := INF; var waits := 0; var car: MuseRoadCar = null
	for i in 2400:
		await ticks(1)
		for q in t.cars:
			if not q.ai: continue
			var l := q.global_transform.affine_inverse() * p.global_position; if absf(l.x) < 1.2 and l.z < 0.0 and l.z > -14.0: close = minf(close, -l.z - 2.1); if absf(q.speed) < 0.1 and -l.z < 9.0: car = q
		if car: waits += 1; if waits > 240: break
	check(car != null and close > 1.2, "a car stops before the stripes while a player stands on them", "%.1f m away" % close)
	var from := car.global_position if car else Vector3.ZERO; await place(p, Vector3(o.x + 50.5, 3.7, o.z + 16.0)); var on := await until(func() -> bool: return car != null and car.global_position.distance_to(from) > 6.0, 1200); check(on, "and goes on when the way is free")
	# as many as may come: nobody waits for ever, neither on foot nor at the wheel
	var stood := {}; var longest := 0.0; var patient := 0.0; var on_foot := {}
	for i in 900:
		await ticks(6)
		for q in t.cars:
			if q.ai and q.speed < 0.15: stood[q] = float(stood.get(q, 0.0)) + 0.05; longest = maxf(longest, stood[q])
			else: stood.erase(q)
		for q: MuseCitizen in about():
			if q.state == Person.STROLL and q.cross.has(q._i) and q._over < 0: on_foot[q] = float(on_foot.get(q, 0.0)) + 0.05; patient = maxf(patient, on_foot[q])
			else: on_foot.erase(q)
	check(longest < 25.0, "no car waits for ever", "%.0f s at the most" % longest); check(patient < 25.0, "and nobody at the kerb either", "%.0f s at the most" % patient)


# ---- the cars along the kerbs --------------------------------------------------------------------------------------------
func beside(i: int, side: float) -> Vector3: return traffic().kerb.spaces[i].at * Vector3(side * 1.75, 0.5, 0.18)
func standing(near: Vector3, not_: Array = []) -> Array:
	var k := traffic().kerb; var a := range(k.spaces.size()).filter(func(i: int) -> bool: return not not_.has(i) and k.spaces[i].car == null and k.spaces[i].at.origin.distance_to(near) < 70.0 and crowd().room(beside(i, 1.0))); a.sort_custom(func(x: int, y: int) -> bool: return k.spaces[x].at.origin.distance_squared_to(near) < k.spaces[y].at.origin.distance_squared_to(near)); return a
func get_in(h: Human, i: int, side: float) -> MuseRoadCar:
	await place(h, beside(i, side)); await until(func() -> bool: return offer(h) == "Get in as driver", 120); press(h); await until(func() -> bool: return h.city_car != null and h.city_car._entry.is_empty(), 240); return h.city_car
func pull_out(h: Human, car: MuseRoadCar, secs: float) -> void:		# nothing but the pedal, as a child does it, and stop
	for i in int(secs * 120.0): h.puppet = {"drive": Vector2(0, clampf((car.speed - 6.0) * 0.8, -1.0, 1.0))}; await ticks(1)
	h.puppet = {"drive": Vector2(0, 1)}; await until(func() -> bool: return car.speed < 0.3, 600); h.puppet = {"drive": Vector2.ZERO}; await ticks(20)
func part_kerb() -> void:
	var t := traffic(); var k := t.kerb; var p := main.human; var o := MuseCityConfig.CENTER; var cars := t.cars.size(); var near := Vector3(o.x - 30.0, 3.3, o.z + 22.0); check(k.spaces.size() > 330, "cars stand along the streets", "%d parked cars in 7 makes" % k.spaces.size())
	for side: float in [1.0, -1.0]:
		var i: int = standing(near)[0 if side > 0.0 else 1]; var s := k.spaces[i]; var who := "from the pavement" if side > 0.0 else "from the road"; var car := await get_in(p, i, side)
		check(car != null and car.driver == p and s.car == car and not s.shown.visible and t.cars.size() == cars + 1, "a parked car can be driven, " + who, offer(p)); if car == null: continue
		check(car.global_position.distance_to(s.at.origin) < 0.15 and car.make == s.kind[0], "it is the same car, in the same place"); await pull_out(p, car, 4.0); var went := car.global_position.distance_to(s.at.origin); check(went > 12.0, "out of its space and off", "%.0f m" % went)
		await until(func() -> bool: return car.can_use(p), 240); press(p); await until(func() -> bool: return p.city_car == null, 240); check(p.city_car == null and p.state == Human.WALK, "and out again"); var twin := t.cars.filter(func(q: MuseRoadCar) -> bool: return q.place == i).size(); check(twin == 1 and not s.shown.visible, "it stays where it was left, and its space is empty", twin)
		await place(p, Vector3(o.x + 150.0, 3.7, o.z - 130.0)); await ticks(30); car._idle = 1000.0; var home := await until(func() -> bool: return s.car == null and s.shown.visible, 1800); check(home and t.cars.size() == cars and k.get_child_count() > 40, "when it is left alone it goes back to its space and is a parked one again", [home, t.cars.size(), cars]); await ticks(5)
	# every one of them gets out, however close the next one stands in front
	var wedged := []; var tried := 0; var tight := []
	for i in k.spaces.size():
		var s := k.spaces[i]; var gap := INF; for e in k.spaces: if e != s and e.car == null: var l := s.at.affine_inverse() * e.at.origin; if absf(l.x) < 1.0 and l.z < 0.0: gap = minf(gap, -l.z)
		if gap < 7.0: tight.append([gap, i])
	tight.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for q: Array in tight.slice(0, 10):
		var s := k.spaces[q[1]]; var car := k.take(q[1]); p.put(car.global_position + car.global_basis.x * 1.8 + Vector3.UP * 0.5); car.use(p); if p.city_car != car: car._seat_for(p)
		await ticks(80); p.puppet = {"drive": Vector2(0, -1)}; await until(func() -> bool: return (s.at.affine_inverse() * car.global_position).z < -9.0, 3000); tried += 1; var l := s.at.affine_inverse() * car.global_position; if l.z > -8.0 or absf(l.x + 2.4) > 1.0: wedged.append("%.1f m to the next: %s" % [q[0], l.snapped(Vector3.ONE * 0.1)])
		p.put(Vector3(o.x + 150.0, 3.7, o.z - 130.0)); car._recover(true); k.back(car); await ticks(4)
	check(tried == 10 and wedged.is_empty(), "with nothing but the pedal every one gets out past the car in front", wedged if wedged else "the closest stood %.1f m from middle to middle" % tight[0][0])
	# one after the other: there are never more than a handful away, and none is lost
	await place(p, Vector3(o.x + 20.0, 3.7, o.z - 180.0)); var most := 0; var out := []
	for i: int in standing(Vector3(o.x + 100.0, 3.3, o.z + 100.0)).slice(0, 10): k.take(i); out.append(i); await ticks(10); most = maxi(most, k.spaces.filter(func(s: MuseKerb.Space) -> bool: return s.car != null).size())
	check(most <= MuseKerb.MOST + 1, "never more than a handful of them are away at a time", most); await until(func() -> bool: return k.spaces.all(func(s: MuseKerb.Space) -> bool: return s.car == null), 2400); check(t.cars.size() == cars and k.spaces.all(func(s: MuseKerb.Space) -> bool: return s.shown.visible), "and in the end they all stand in their spaces", t.cars.size())


## Two players, each with a car of their own, and one in the car of the other.
func part_both() -> void:
	Controls.pretend = [0, 1]; main.duo.start(); await ticks(60); var a := main.human; var b := main.duo.guest; var o := MuseCityConfig.CENTER; var k := traffic().kerb; var near := Vector3(o.x + 30.0, 3.3, o.z - 28.0); var i: int = standing(near)[0]; var j: int = standing(near, [i])[0]
	await place(a, beside(i, 1.0)); await place(b, beside(j, 1.0)); await ticks(20); check(offer(a).ends_with("Get in as driver") and offer(b).ends_with("Get in as driver"), "both are offered the car they stand beside", [offer(a), offer(b)]); press(a); await ticks(3); press(b); await until(func() -> bool: return a.city_car != null and b.city_car != null and a.city_car._entry.is_empty() and b.city_car._entry.is_empty(), 300)
	check(a.city_car != null and b.city_car != null and a.city_car != b.city_car and a.city_car == k.spaces[i].car and b.city_car == k.spaces[j].car, "each gets their own"); if a.city_car == null or b.city_car == null: main.duo.stop(); return
	await pull_out(a, a.city_car, 3.0); await pull_out(b, b.city_car, 2.0); check(a.city_car.driver == a and b.city_car.driver == b, "and both drive"); var car := a.city_car; await until(func() -> bool: return b.city_car.can_use(b), 240); press(b); await until(func() -> bool: return b.city_car == null, 240)
	await place(b, car.global_transform * Vector3(1.75, 0.4, 0.18)); var words := offer(b); press(b); await until(func() -> bool: return b.city_car == car and car._entry.is_empty(), 300); check(words.ends_with("Ride as passenger") and car.passenger == b, "the other one can ride along", words)
	var far := Vector3(o.x + 150.0, 3.7, o.z + 130.0); a.put(car.global_position + Vector3(0, 0.6, 0)); still(a); b.put(far); still(b); await ticks(1500); var c := crowd(); var counts := [a, b].map(func(h: Human) -> int: return about().filter(func(q: MuseCitizen) -> bool: return q.global_position.distance_to(h.global_position) < MuseCrowd.REACH + 12.0).size())
	check(counts.min() >= 7, "when they are far apart the people are shared between them", counts); check(c.people.size() == MuseCrowd.MOST, "and there are no more of them for that", c.people.size()); main.duo.stop(); await ticks(30)


# ---- a car that comes too close ------------------------------------------------------------------------------------------
func part_dodge() -> void:
	var c := crowd(); var p := main.human; var o := MuseCityConfig.CENTER; var i: int = standing(Vector3(o.x + 0.0, 3.3, o.z + 60.0))[0]; var car := await get_in(p, i, 1.0); var ends := {}; var held := 0; var odd := []
	for n in 8:
		var q: MuseCitizen = about().filter(func(x: MuseCitizen) -> bool: return x.calm())[n]; car.global_position = Vector3(o.x + 2.6, 3.36, o.z + 44.0); car.rotation.y = 0.0; car.speed = 10.0; car.velocity = Vector3(0, 0, -10); car.reset_physics_interpolation(); q.let_go(); q.turn_up(Vector3(o.x + 2.6 + (n % 3 - 1) * 0.5, MuseTraffic.ROAD_Y, o.z + 26.0), 0.0); q._quiet = 0.0; var slow := INF; var how := "nothing"; var close := INF
		for k in 300:
			p.puppet = {"drive": Vector2(0, clampf((car.speed - 10.0) * 0.8, -1, 1))}; await ticks(1); if q.state == Person.DODGE and how == "nothing": how = "jumped aside"
			if q.state == Person.FLY: how = "tumbled"
			if k < 240: slow = minf(slow, car.speed)
			var l := car.global_transform.affine_inverse() * q.global_position; if absf(l.z) < 2.3: close = minf(close, absf(l.x))
		if slow < 5.0: held += 1
		if how == "nothing" and close > 1.15: how = "had walked on"
		ends[how] = int(ends.get(how, 0)) + 1; await until(func() -> bool: return q.lost or q.calm(), 1500); if not (q.lost or q.calm()): odd.append([q.title, q.state])
		if not q.lost: await until(func() -> bool: return q.lost or q.state != Person.WATCH, 600); await ticks(240); if not q.lost and MuseTraffic.on_road(q.global_position, 0.4) and q.state != Person.STROLL: odd.append([q.title, q.global_position])
	check(not ends.has("nothing") and ends.get("jumped aside", 0) >= 3, "people jump aside for a player's car, or tumble and get up again", ends); check(held == 0, "and the car is not stopped by them", held); check(odd.is_empty(), "afterwards they go on, off the road", odd)


## Everybody cuts corners. A kerb as high as a hand is wide is no wall, wherever and however the car comes across it: at the round corners of the blocks, at the square ones of the parks and of the plaza.
func part_corners() -> void:
	var p := main.human; var o := MuseCityConfig.CENTER; var car := await get_in(p, standing(Vector3(o.x, 3.3, o.z + 60.0))[0], 1.0); var k := traffic().kerb; var stopped := []; var tried := 0
	for i in k.spaces.size(): if k.spaces[i].car == null: k._show(k.spaces[i], false)		# nothing but the kerb in the way: no other car, and nobody walking by
	for other: MuseRoadCar in traffic().cars: if other != car: other.collision_layer = 0; other.collision_mask = 0
	crowd().process_mode = Node.PROCESS_MODE_DISABLED
	for id: Vector2i in [Vector2i(-2, -1), Vector2i(-3, 2), Vector2i(2, -3), Vector2i(0, 0), Vector2i(-4, -4)]:
		for c: Vector2 in [Vector2(1, -1), Vector2(-1, 1)]:
			var at := Vector3(o.x + id.x * 60.0 + 30.0 + c.x * 23.0, 3.36, o.z + id.y * 50.0 + 25.0 + c.y * 19.0)
			for turn in range(-75, 76, 15):
				for off: float in [-0.7, 0.5]:
					var way := Vector3(-c.x, 0, -c.y).normalized().rotated(Vector3.UP, deg_to_rad(turn)); car.global_position = at - way * 4.2 + Vector3(-way.z, 0, way.x) * off; car.rotation = Vector3(0, atan2(-way.x, -way.z), 0); car._parked = false; car.velocity = Vector3.ZERO; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2(0, -1)}; car.speed = 0.0; await ticks(2)
					car.speed = [6.0, 9.0, 12.0][tried % 3]; tried += 1; var was := car.speed
					for t in 50:
						await get_tree().physics_frame
						if was - car.speed > 1.2:
							if range(car.get_slide_collision_count()).all(func(z: int) -> bool: return car.get_slide_collision(z).get_position().y < 3.42): stopped.append([id, c, turn, off, snappedf(was, 0.1), snappedf(car.speed, 0.1)])
							break
						was = car.speed
	p.puppet = {"drive": Vector2.ZERO}; check(tried == 220 and stopped.size() <= 2, "a kerb does not stop a car that cuts the corner", "%d of %d stopped %s" % [stopped.size(), tried, stopped.slice(0, 6)])


func part_away() -> void:
	var c := crowd(); var p := main.human; var o := MuseCityConfig.CENTER; await place(p, Vector3(o.x + 25.0, 3.7, o.z + 38.0)); await ticks(200); var n := about().size(); await place(p, Vector3(41.0, 4.0, -8.0)); await ticks(200)
	check(n > 20 and about().is_empty() and c.people.all(func(q: MuseCitizen) -> bool: return not q.visible and q.collision_layer == 0 and not q.can_process()), "nobody walks through an empty city: they cost nothing while no player is there", [n, about().size()])
	await place(p, Vector3(o.x + 25.0, 3.7, o.z + 38.0)); await ticks(200); check(about().size() > 20, "and are back when somebody comes", about().size())
	main.world.mood.apply("night"); await ticks(20); for q: MuseCitizen in c.people: c.move_on(q, true)
	check(main.world.mood.night and about().size() <= MuseCrowd.LATE and about().size() > 8, "at night most of them are in bed", about().size()); main.world.mood.apply("morning")
