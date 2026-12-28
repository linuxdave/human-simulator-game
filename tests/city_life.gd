extends Node
## The life in the streets of the city: the people on its pavements, the traffic that waits for them, and the cars that stand along the kerbs. The real main scene and Main.use.
## Needs --test-save. "--only people,kerb" runs those parts alone, so the parts can run side by side.
## Where the streets, crossings and pavements are it reads from the plan of the city (tests/city_v24/town.gd).
const Town := preload("res://tests/city_v24/town.gd")
var main: Main
var total := 0
var bad := 0
var part := ""


func check(ok: bool, what: String, detail: Variant = "") -> void:
	total += 1; if not ok: bad += 1
	print("CITY_LIFE %s %s: %s%s" % ["PASS" if ok else "FAIL", part, what, "" if str(detail) == "" else " (%s)" % str(detail).left(6000)])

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
	print("CITY_LIFE_RESULT %d/%d" % [total - bad, total]); get_tree().quit(1 if bad or total == 0 else 0)


# ---- the pavements -------------------------------------------------------------------------------------------------------
func part_ways() -> void:
	var c := crowd(); var space := main.get_world_3d().direct_space_state; var shape := CapsuleShape3D.new(); shape.radius = 0.24; shape.height = 1.5; var q := PhysicsShapeQueryParameters3D.new(); q.shape = shape; q.collision_mask = 1; var shut := []; var ways := 0; var floors := []; var metres := 0.0
	Town.hush(traffic()); await ticks(2); var straight := MuseCrowd.ways.map(func(w: MuseCrowd.Way) -> PackedVector3Array: return w.p.duplicate()); var t0 := Time.get_ticks_usec(); c.settle(); var bent := 0; var wide := 0.0; for i in straight.size(): for k in straight[i].size(): var d: float = (straight[i][k] as Vector3).distance_to(MuseCrowd.ways[i].p[k]); bent += int(d > 0.01); wide = maxf(wide, d)
	print("CITY_LIFE | the ways go round what stands on them at %d places, %.1f m at most; with the seats that took %.0f ms" % [bent, wide, (Time.get_ticks_usec() - t0) * 0.001])
	var free := func(p: Vector3, what: String, deck := false) -> bool:
		if deck: p = c.floor_at(p + Vector3.UP * 1.2)
		elif DressPark.inside(p.x, p.z) > 0.0: p.y = DressPark.height(p.x, p.z)
		q.transform = Transform3D(Basis(), p + Vector3.UP * 0.95); var hit := space.intersect_shape(q, 1); if not hit.is_empty(): shut.append("%s at %s: %s" % [what, p.snapped(Vector3.ONE * 0.1), Town.what(main.muse_city.gen, hit[0], p)]); return false
		var g := Town.floor_at(space, p, 1.0, 1.0); var road := MuseCityConfig.kerb(p) < -0.15
		if g.is_empty() or absf(g.position.y - (Town.STREET if road else p.y)) > (0.12 if DressPark.inside(p.x, p.z) <= 0.0 else 0.30): floors.append("%s at %s: %s" % [what, p.snapped(Vector3.ONE * 0.1), "nothing" if g.is_empty() else "%.2f, %s" % [g.position.y, g.collider.name]])
		return true
	for i in MuseCrowd.ways.size():
		var w := MuseCrowd.ways[i]
		for off: float in [MuseCrowd.TRACK, -MuseCrowd.TRACK]:
			ways += 1; metres += w.long; var s := 0.0; var bad_ := 0
			while s < w.long and bad_ < 3:
				var p := w.at(s, off); if not free.call(p, "%s %d, %.0f m along it" % [w.kind, i, s]): bad_ += 1; s += 4.0
				s += 0.4
	check(ways >= 2 * MuseCrowd.ways.size() - 4 and metres > 12000.0 and shut.is_empty(), "both tracks of every way of the walkers are free all the way round", shut if shut else "%d tracks, %.0f m" % [ways, metres])
	check(floors.is_empty(), "and there is a pavement under them", "%d: %s" % [floors.size(), floors.slice(0, 12)] if floors else "")
	# From one way to the next: over the stripes, as far to the side as they walk there, or simply across.
	shut.clear(); floors.clear(); var links := 0; var closed := []; var round_ := 0; var bow := false
	for i in MuseCrowd.ways.size(): for l: Array in MuseCrowd.ways[i].links:
		if i > int(l[1]): continue
		links += 1; var from := MuseCrowd.ways[i].at(l[0]); var to := MuseCrowd.ways[l[1]].at(l[2]); var over: bool = int(l[3]) == MuseCrowd.OVER; bow = bow or over
		if l[4].shut: closed.append("%d-%d over %d at %s" % [i, l[1], l[3], Town.round_(from)]); continue
		round_ += int(l[4].before.size() + l[4].behind.size() > 0)
		for by: float in [0.0, 0.8, -0.8]:		# as they walk it, so and so far beside the middle of the stripes
			var way: PackedVector3Array = c.across(l, by, from, to)[0]
			for k in way.size() - 1:
				var long := way[k].distance_to(way[k + 1]); var m := 0.0
				while m <= long:
					var p := way[k].lerp(way[k + 1], m / maxf(long, 0.01)); if not free.call(p, "link %d-%d over %d" % [i, l[1], l[3]], over): break
					m += 0.4
			if int(l[3]) < 0: break
	check(links > 100 and shut.is_empty() and closed.size() <= 2 and bow, "and so is every way across from one of them to another", [shut, closed] if shut or closed.size() > 2 else "%d links, one of them over the bow bridge, %d with a bend round something; nobody goes %s" % [links, round_, closed]); check(floors.is_empty(), "with stripes on the road, or a pavement", floors.slice(0, 12))
	var had := c.lost_seats + c.stays.size(); for key: int in c.places: had += c.places[key].size()
	var seats := 0; var tight := []; var chairs := 0; var there := func(at: Vector3) -> String: return "%s: %s" % [Town.round_(at), Town.what(main.muse_city.gen, space.intersect_shape(c._shape, 1)[0], at)]
	for key: int in c.places:
		for s: Dictionary in c.places[key]:
			seats += 1; chairs += 1; if not s.has("do") and not c.room(s.off): tight.append("way %d at %s" % [key, there.call(s.off)])
	for s: Dictionary in c.stays: seats += 1; if not s.has("do") and not c.room(s.off): tight.append("on a square at %s" % there.call(s.off))
	Town.hush(traffic(), false); check(seats >= 150 and seats > had * 0.8 and tight.is_empty(), "before every bench and every café chair is room to stand", tight if tight else "%d seats, %d of them along the streets; %d more that nobody can get to stay empty" % [seats, chairs, had - seats])


# ---- people --------------------------------------------------------------------------------------------------------------
## Over a minute at a busy corner: where they walk, how they cross, and whether anybody turns up out of nothing.
func part_people() -> void:
	var c := crowd(); var t := traffic(); var p := main.human; await place(p, Town.at_kerb(Town.zebra_near(Town.heart()), 1.0, 2.0) + Vector3.UP * 0.3, 0.6); await ticks(60)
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
	await place(p, Town.heart() + Vector3(0, 0, -15.5)); q.turn_up(p.global_position + Vector3(0.6, 0, 0.0), 0.0); q._quiet = 0.0; both = offer(p); check(both.ends_with("Say hello to %s" % q.title), "elsewhere one says hello", both); q.process_mode = Node.PROCESS_MODE_INHERIT


## A player on the stripes, and people who want to go over.
func part_stripes() -> void:
	var t := traffic(); var p := main.human; var n := Town.zebra_near(Town.heart()); var where := Town.over(t, n); var on_line: Vector2 = (where[0] as MuseTraffic.Lane).at(where[1]) if where else Vector2.ZERO; await place(p, Vector3(on_line.x, 3.6, on_line.y), 0.0)
	check(n >= 0 and where.size() == 2 and MuseTraffic.crossing(on_line) == n and MuseCityConfig.kerb(Vector3(on_line.x, 0, on_line.y)) < -1.5, "the crossing is where it is painted, and a lane goes over it", n); var close := INF; var waits := 0; var car: MuseRoadCar = null
	for i in 4800:
		await ticks(1)
		for q in t.cars:
			if not q.ai: continue
			var l := q.global_transform.affine_inverse() * p.global_position; if absf(l.x) < 1.2 and l.z < 0.0 and l.z > -14.0: close = minf(close, -l.z - 2.1); if absf(q.speed) < 0.1 and -l.z < 9.0: car = q
		if car: waits += 1; if waits > 240: break
	check(car != null and close > 1.2, "a car stops before the stripes while a player stands on them", "%.1f m away" % close)
	var from := car.global_position if car else Vector3.ZERO; await place(p, Town.at_kerb(n, 1.0, 4.0) + Vector3.UP * 0.3); var on := await until(func() -> bool: return car != null and car.global_position.distance_to(from) > 6.0, 1200); check(on, "and goes on when the way is free")
	# as many as may come: nobody waits for ever, neither on foot nor at the wheel
	var stood := {}; var longest := 0.0; var patient := 0.0; var on_foot := {}; var waits_at := {}
	for i in 900:
		await ticks(6)
		for q in t.cars:
			if q.ai and q.speed < 0.15: stood[q] = float(stood.get(q, 0.0)) + 0.05; longest = maxf(longest, stood[q])
			else: stood.erase(q)
			if stood.get(q, 0.0) > 25.0: waits_at[q.name] = [t.lanes.find(q.lane), Town.round_(q.global_position)]
		for q: MuseCitizen in about():
			if q.state == Person.STROLL and q.cross.has(q._i) and q._over < 0: on_foot[q] = float(on_foot.get(q, 0.0)) + 0.05; patient = maxf(patient, on_foot[q])
			else: on_foot.erase(q)
	check(longest < 25.0, "no car waits for ever", "%.0f s at the most %s" % [longest, waits_at if waits_at else ""]); check(patient < 25.0, "and nobody at the kerb either", "%.0f s at the most" % patient)


# ---- the cars along the kerbs --------------------------------------------------------------------------------------------
func beside(i: int, side: float) -> Vector3: return traffic().kerb.spaces[i].at * Vector3(side * 1.75, 0.5, 0.18)
func standing(near: Vector3, not_: Array = []) -> Array:
	var k := traffic().kerb; var a := range(k.spaces.size()).filter(func(i: int) -> bool: return not not_.has(i) and k.spaces[i].car == null and k.spaces[i].at.origin.distance_to(near) < 70.0 and crowd().room(beside(i, 1.0))); a.sort_custom(func(x: int, y: int) -> bool: return k.spaces[x].at.origin.distance_squared_to(near) < k.spaces[y].at.origin.distance_squared_to(near)); return a
func get_in(h: Human, i: int, side: float) -> MuseRoadCar:
	await place(h, beside(i, side)); await until(func() -> bool: return offer(h) == "Get in as driver", 120); press(h); await until(func() -> bool: return h.city_car != null and h.city_car._entry.is_empty(), 240); return h.city_car
func pull_out(h: Human, car: MuseRoadCar, secs: float) -> void:		# nothing but the pedal, as a child does it, and stop. While others go by it waits; that does not count
	var went := 0; var waited := 0
	while went < int(secs * 120.0) and waited < 3600:
		if car._waits > 0.0: waited += 1
		else: went += 1
		h.puppet = {"drive": Vector2(0, clampf((car.speed - 6.0) * 0.8, -1.0, 1.0))}; await ticks(1)
	h.puppet = {"drive": Vector2(0, 1)}; await until(func() -> bool: return car.speed < 0.3, 600); h.puppet = {"drive": Vector2.ZERO}; await ticks(20)
func part_kerb() -> void:
	var t := traffic(); var k := t.kerb; var p := main.human; var cars := t.cars.size(); var near := Town.heart() + Vector3(-20, 0, 38); var off := Town.away(crowd(), near); check(k.spaces.size() > Town.plan().spaces.size() * 0.6 and off != Vector3.INF, "cars stand along the streets", "%d parked cars in 7 makes" % k.spaces.size())
	for side: float in [1.0, -1.0]:
		var i: int = standing(near)[0 if side > 0.0 else 1]; var s := k.spaces[i]; var who := "from the pavement" if side > 0.0 else "from the road"; var car := await get_in(p, i, side)
		check(car != null and car.driver == p and s.car == car and not s.shown.visible and t.cars.size() == cars + 1, "a parked car can be driven, " + who, offer(p)); if car == null: continue
		check(car.global_position.distance_to(s.at.origin) < 0.15 and car.make == s.kind[0], "it is the same car, in the same place"); await pull_out(p, car, 4.0); var went := car.global_position.distance_to(s.at.origin); check(went > 12.0, "out of its space and off", "%.0f m" % went)
		await until(func() -> bool: return car.can_use(p), 240); press(p); await until(func() -> bool: return p.city_car == null, 240); check(p.city_car == null and p.state == Human.WALK, "and out again"); var twin := t.cars.filter(func(q: MuseRoadCar) -> bool: return q.place == i).size(); check(twin == 1 and not s.shown.visible, "it stays where it was left, and its space is empty", twin)
		await place(p, off); await ticks(30); car._idle = 1000.0; var home := await until(func() -> bool: return s.car == null and s.shown.visible, 1800); check(home and t.cars.size() == cars and k.get_child_count() > 40, "when it is left alone it goes back to its space and is a parked one again", [home, t.cars.size(), cars]); await ticks(5)
	# every one of them gets out, however close the next one stands in front
	var wedged := []; var tried := 0; var tight := []
	for i in k.spaces.size():
		var s := k.spaces[i]; var gap := INF; for e in k.spaces: if e != s and e.car == null: var l := s.at.affine_inverse() * e.at.origin; if absf(l.x) < 1.0 and l.z < 0.0: gap = minf(gap, -l.z)
		if gap < 7.0: tight.append([gap, i])
	tight.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for q: Array in tight.slice(0, 10):
		var s := k.spaces[q[1]]; var car := k.take(q[1]); p.put(car.global_position + car.global_basis.x * 1.8 + Vector3.UP * 0.5); car.use(p); if p.city_car != car: car._seat_for(p)
		await ticks(80); p.puppet = {"drive": Vector2(0, -1)}; await until(func() -> bool: return (s.at.affine_inverse() * car.global_position).z < -9.0, 3000); tried += 1; var l := s.at.affine_inverse() * car.global_position; if l.z > -8.0 or (car.aside != 2.65 and Town.off_lane(t, car.global_position) > 1.5): wedged.append("%.1f m to the next: %s" % [q[0], l.snapped(Vector3.ONE * 0.1)])
		p.put(off); car._recover(true); k.back(car); await ticks(4)
	check(tried == 10 and wedged.is_empty(), "with nothing but the pedal every one gets out past the car in front", wedged if wedged else "the closest stood %.1f m from middle to middle" % tight[0][0])
	# one after the other: there are never more than a handful away, and none is lost
	await place(p, off); var most := 0; var out := []
	for i: int in standing(near).slice(0, 10): k.take(i); out.append(i); await ticks(10); most = maxi(most, k.spaces.filter(func(s: MuseKerb.Space) -> bool: return s.car != null).size())
	check(most <= MuseKerb.MOST + 1, "never more than a handful of them are away at a time", most); await until(func() -> bool: return k.spaces.all(func(s: MuseKerb.Space) -> bool: return s.car == null), 2400); check(t.cars.size() == cars and k.spaces.all(func(s: MuseKerb.Space) -> bool: return s.shown.visible), "and in the end they all stand in their spaces", t.cars.size())


## Two players, each with a car of their own, and one in the car of the other.
func part_both() -> void:
	Controls.pretend = [0, 1]; main.duo.start(); await ticks(60); var a := main.human; var b := main.duo.guest; var k := traffic().kerb; var near := Town.heart() + Vector3(20, 0, 38); var i: int = standing(near)[0]; var j: int = standing(near, [i])[0]
	await place(a, beside(i, 1.0)); await place(b, beside(j, 1.0)); await ticks(20); check(offer(a).ends_with("Get in as driver") and offer(b).ends_with("Get in as driver"), "both are offered the car they stand beside", [offer(a), offer(b)]); press(a); await ticks(3); press(b); await until(func() -> bool: return a.city_car != null and b.city_car != null and a.city_car._entry.is_empty() and b.city_car._entry.is_empty(), 300)
	check(a.city_car != null and b.city_car != null and a.city_car != b.city_car and a.city_car == k.spaces[i].car and b.city_car == k.spaces[j].car, "each gets their own"); if a.city_car == null or b.city_car == null: main.duo.stop(); return
	await pull_out(a, a.city_car, 3.0); await pull_out(b, b.city_car, 2.0); check(a.city_car.driver == a and b.city_car.driver == b, "and both drive"); var car := a.city_car; await until(func() -> bool: return b.city_car.can_use(b), 240); press(b); await until(func() -> bool: return b.city_car == null, 240)
	await place(b, car.global_transform * Vector3(1.75, 0.4, 0.18)); var words := offer(b); press(b); await until(func() -> bool: return b.city_car == car and car._entry.is_empty(), 300); check(words.ends_with("Ride as passenger") and car.passenger == b, "the other one can ride along", words)
	var far := Town.away(crowd(), near, 170.0, 260.0); a.put(car.global_position + Vector3(0, 0.6, 0)); still(a); b.put(far); still(b); await ticks(1500); var c := crowd(); var counts := [a, b].map(func(h: Human) -> int: return about().filter(func(q: MuseCitizen) -> bool: return q.global_position.distance_to(h.global_position) < MuseCrowd.REACH + 12.0).size())
	check(counts.min() >= 7, "when they are far apart the people are shared between them", counts); check(c.people.size() == MuseCrowd.MOST, "and there are no more of them for that", c.people.size()); main.duo.stop(); await ticks(30)


# ---- a car that comes too close ------------------------------------------------------------------------------------------
func part_dodge() -> void:
	var c := crowd(); var p := main.human; var street: Transform3D = Town.straights(66.0)[0]; var i: int = standing(street.origin)[0]; var car := await get_in(p, i, 1.0); Town.hush(traffic()); var ends := {}; var held := 0; var odd := []
	for n in 8:
		var q: MuseCitizen = about().filter(func(x: MuseCitizen) -> bool: return x.calm())[n]; car.global_transform = street * Transform3D(Basis(), Vector3(2.6, 0.05, -4.0)); car.speed = 10.0; car.velocity = street.basis * Vector3(0, 0, -10); car._parked = false; car.reset_physics_interpolation(); q.let_go(); q.turn_up(street * Vector3(2.6 + (n % 3 - 1) * 0.5, 0.01, -22.0), 0.0); q._quiet = 0.0; var slow := INF; var how := "nothing"; var close := INF
		for k in 300:
			p.puppet = {"drive": Vector2(0, clampf((car.speed - 10.0) * 0.8, -1, 1))}; await ticks(1); if q.state == Person.DODGE and how == "nothing": how = "jumped aside"
			if q.state == Person.FLY: how = "tumbled"
			if k < 240: slow = minf(slow, car.speed)
			var l := car.global_transform.affine_inverse() * q.global_position; if absf(l.z) < 2.3: close = minf(close, absf(l.x))
		if slow < 5.0: held += 1
		if how == "nothing" and close > 1.15: how = "had walked on"
		ends[how] = int(ends.get(how, 0)) + 1; await until(func() -> bool: return q.lost or q.calm(), 1500); if not (q.lost or q.calm()): odd.append([q.title, q.state])
		if not q.lost: await until(func() -> bool: return q.lost or q.state != Person.WATCH, 600); await ticks(240); if not q.lost and MuseTraffic.on_road(q.global_position, 0.4) and q.state != Person.STROLL: odd.append([q.title, q.global_position])
	check(not ends.has("nothing") and ends.get("jumped aside", 0) >= 3, "people jump aside for a player's car, or tumble and get up again", ends); check(held == 0, "and the car is not stopped by them", held); check(odd.is_empty(), "afterwards they go on, off the road", odd); Town.hush(traffic(), false)


## Everybody cuts corners. A kerb as high as a hand is wide is no wall, wherever and however the car comes across it: at the corners of the blocks, the sharp ones and the blunt.
func part_corners() -> void:
	var p := main.human; var car := await get_in(p, standing(Town.heart() + Vector3(0, 0, 40))[0], 1.0); var k := traffic().kerb; var stopped := []; var posts := 0; var tried := 0; var all := Town.corners(); var some := []; for i in 10: some.append(all[i * all.size() / 10])
	for i in k.spaces.size(): if k.spaces[i].car == null: k._show(k.spaces[i], false)		# nothing but the kerb in the way: no other car, and nobody walking by
	for other: MuseRoadCar in traffic().cars: if other != car: other.collision_layer = 0; other.collision_mask = 0
	crowd().process_mode = Node.PROCESS_MODE_DISABLED; car._parked = false
	for corner: Array in some:
		for turn in range(-75, 76, 15):
			for off: float in [-0.7, 0.5]:
				var way := (corner[1] as Vector3).rotated(Vector3.UP, deg_to_rad(turn)); var at: Vector3 = corner[0]; at.y = 3.36; car.global_position = at - way * 4.2 + Vector3(-way.z, 0, way.x) * off; car.rotation = Vector3(0, atan2(-way.x, -way.z), 0); car.velocity = Vector3.ZERO; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2(0, -1)}; car.speed = 0.0; await ticks(2)
				car.speed = [6.0, 9.0, 12.0][tried % 3]; tried += 1; var was := car.speed
				for t in 50:
					await get_tree().physics_frame
					if was - car.speed > 1.2:
						if range(car.get_slide_collision_count()).any(func(z: int) -> bool: return String((car.get_slide_collision(z).get_collider() as Node).name).left(6) in ["Things", "Solid"]): posts += 1		# a lamp, a tree or the steps of a house at the corner may
						elif range(car.get_slide_collision_count()).all(func(z: int) -> bool: return car.get_slide_collision(z).get_position().y < 3.42): stopped.append([at.snapped(Vector3.ONE * 0.1), turn, off, snappedf(was, 0.1), snappedf(car.speed, 0.1), range(car.get_slide_collision_count()).map(func(z: int) -> String: var c_ := car.get_slide_collision(z); return "%s y %.2f n %s" % [(c_.get_collider() as Node).name, c_.get_position().y, c_.get_normal().snappedf(0.01)])])
						break
					was = car.speed
	p.puppet = {"drive": Vector2.ZERO}; check(all.size() >= 60 and tried == 220 and stopped.size() <= 2, "a kerb does not stop a car that cuts the corner", "%d corners; %d of %d stopped by it, %d by a lamp or a tree %s" % [all.size(), stopped.size(), tried, posts, stopped.slice(0, 6)])
	crowd().process_mode = Node.PROCESS_MODE_INHERIT; for i in k.spaces.size(): if k.spaces[i].car == null: k._show(k.spaces[i], true)
	for other: MuseRoadCar in traffic().cars: if other != car: other.collision_layer = car.collision_layer; other.collision_mask = car.collision_mask


func part_away() -> void:
	var c := crowd(); var p := main.human; var spot := Town.heart() + Vector3(-5, 0, 13); await place(p, spot); await ticks(200); var n := about().size(); await place(p, Vector3(41.0, 4.0, -8.0)); await ticks(200)
	check(n > 20 and about().is_empty() and c.people.all(func(q: MuseCitizen) -> bool: return not q.visible and q.collision_layer == 0 and not q.can_process()), "nobody walks through an empty city: they cost nothing while no player is there", [n, about().size()])
	await place(p, spot); await ticks(200); check(about().size() > 20, "and are back when somebody comes", about().size())
	main.world.mood.apply("night"); await ticks(20); for q: MuseCitizen in c.people: c.move_on(q, true)
	check(main.world.mood.night and about().size() <= MuseCrowd.LATE and about().size() > 8, "at night most of them are in bed", about().size()); main.world.mood.apply("morning")
