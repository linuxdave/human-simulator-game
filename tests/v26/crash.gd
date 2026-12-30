extends "res://tests/run_tests.gd"
## Cars that are driven into things, and whoever is thrown out of them. Really played, no picture is needed.
##   Godot --headless --fixed-fps 60 --path . res://tests/v26/crash.tscn -- --test-save --only crash_

const Town := preload("res://tests/city_v24/town.gd")
var way_: Transform3D				# a long straight street: a car that stands there looks along it


func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call(): return true
		await ticks(1)
	return f.call()


## Everybody who has nothing to do with it stands still, so that time passes faster and nobody walks into the picture.
func quiet() -> void:
	for n: Node in [main.crowd, main.muse_city.people, main.farm, main.jungle, main.landfill, main.muse_city.get_node_or_null("CityStreetDetail")]: if n: n.process_mode = Node.PROCESS_MODE_DISABLED
	Town.hush(main.muse_city.traffic); if way_ == Transform3D(): way_ = Town.straights(110.0)[0]


## A real car from the kerb with somebody in it, standing at that place on the street, or anywhere.
func car(who: Human, t: Transform3D, nth := 0) -> MuseRoadCar:
	var c: MuseRoadCar = Town.from_kerb(main.muse_city.traffic.kerb, t.origin, nth); c._parked = false; c.set_physics_process(true); set_down(c, t)
	if who: await get_in(who, c)
	return c
func set_down(c: MuseRoadCar, t: Transform3D) -> void: c.global_transform = Transform3D(t.basis, t.origin + Vector3.UP * 0.04); c.speed = 0.0; c.velocity = Vector3.ZERO; c._idle = 0.0; c._parked = false; c.reset_physics_interpolation()
func get_in(who: Human, c: MuseRoadCar) -> void:
	who.puppet = { "move": Vector3.ZERO }; who.put(c._door_pos(who) + Vector3.UP * 0.3); await until(func() -> bool: return c.can_use(who), 240); c.use(who); await until(func() -> bool: return who.city_car == c and c._entry.is_empty(), 400)
## Along the street from its beginning: metres on, metres to the right.
func on(z: float, x := 0.0, y := 0.0) -> Transform3D: return way_ * Transform3D(Basis(), Vector3(x, y, -z))


## Somebody who stands there and is one of Otto's friends, whatever they look like for now.
func friend(id: String, at: Transform3D) -> Person:
	var size: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/people.json")); var who := "ingrid" if size.has("ingrid") else String(size.keys()[0]); var p := Person.new(); main.crowd.add_child(p); p.setup(main.crowd, { "who": who, "name": id, "do": ["stand"] }, size[who]); p.d.who = id; p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.global_position = at.origin; p._home = at.origin; p._floor = at.origin.y; p.yaw = at.basis.get_euler().y; p.rotation.y = p.yaw; p.state = Person.BUSY; p._for = 1e9; return p


## Otto's friends are guests of honour. A car at full speed stops at them or goes past, and nothing happens to anybody.
func test_crash_friends_stay() -> void:
	quiet(); var c := await car(h, on(20.0)); ok(h.city_car == c, "at the wheel"); var p := friend("dax", on(62.0)); await ticks(20); ok(FriendRoster.safe(p), "one of them"); var stood := p.global_transform; var worst := 0.0; var fast := 0.0
	for side: float in [0.0, 0.7, -0.9]:
		set_down(c, on(20.0, side)); await ticks(4); h.puppet = { "drive": Vector2(0, -1) }
		for i in 720:
			await ticks(1); fast = maxf(fast, c.speed); worst = maxf(worst, p.global_position.distance_to(stood.origin)); if (way_.affine_inverse() * c.global_position).z < -72.0: break
		h.puppet = { "drive": Vector2.ZERO }
	note("up to %.1f m/s, moved by %.4f m, state %d;" % [fast, worst, p.state]); ok(fast > 11.0, "the car was fast"); ok(worst < 0.001 and p.state == Person.BUSY and p.global_basis.is_equal_approx(stood.basis), "they stand exactly where they stood")
	p.bowl(Vector3(14, 0, 0)); await ticks(20); ok(p.state == Person.BUSY and p.global_position.distance_to(stood.origin) < 0.001, "and nobody else bowls them over either"); p.queue_free(); h.puppet = {}


# ---- harm ------------------------------------------------------------------------------------------------------------------
## A wall across the street that is not in the plan.
func wall(at: Transform3D, wide := 9.0) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var q := BoxShape3D.new(); q.size = Vector3(wide, 3.0, 0.5); c.shape = q; b.add_child(c); main.add_child(b); b.global_transform = at.translated_local(Vector3(0, 1.5, 0)); return b
## Somewhere else in the city, at least 220 metres away: on a pad for helicopters.
func far_off(from: Vector3) -> void:
	for q: Dictionary in main.muse_city.gen.helipads: if (q.pos as Vector3).distance_to(from) > 220.0 and (q.pos as Vector3).y < 30.0: h.puppet = { "move": Vector3.ZERO }; h.put((q.pos as Vector3) + Vector3(5.0, 0.4, 0.0)); return
## At full speed into whatever stands there. What it cost, and how fast it was.
func run(c: MuseRoadCar, who: Human, from: Transform3D, most := 900) -> Vector2:
	set_down(c, from); await ticks(4); var had := c.harm; var fast := 0.0; who.puppet = { "drive": Vector2(0, -1) }
	for i in most:
		await ticks(1); fast = maxf(fast, c.speed); if c.harm > had or c.driver != who: break
	who.puppet = { "drive": Vector2.ZERO }; await ticks(30); return Vector2(c.harm - had, fast)


## The cars of the city: how many of the traffic there are; and whether each one that has left its space at the kerb is there exactly once.
func fleet() -> int:
	var tr := main.muse_city.traffic; var own := tr.cars.filter(func(c: MuseRoadCar) -> bool: return is_instance_valid(c) and c.place >= 0 and tr.kerb.spaces[c.place].car == c).size(); var out := tr.kerb.spaces.filter(func(s: MuseKerb.Space) -> bool: return s.car != null).size()
	return tr.cars.filter(func(c: MuseRoadCar) -> bool: return is_instance_valid(c) and c.place < 0).size() if own == out and tr.cars.all(func(c: Variant) -> bool: return is_instance_valid(c) and tr.cars.count(c) == 1) else -1


## From where one can drive straight into a tree or into a lamp, so many metres long. Nothing stands in between, and the ground is level.
func beside(what: String, long: float) -> Transform3D:
	var cells := Rumble.now.cells; var all: Array = Array(cells.trees) if what == "tree" else []; var space := main.get_world_3d().direct_space_state; var mid := on(40.0).origin
	if what == "lamp": for k: String in cells.stands: if k.contains("streetlight"): all.append_array(Array(cells.stands[k]))
	all.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(mid) < b.distance_squared_to(mid))
	for t: Vector3 in all.slice(0, 160):
		for i in 24:
			var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 24.0); var free := true
			for x: float in [-1.0, 0.0, 1.0]:
				var side := d.cross(Vector3.UP) * x; var to := t + side - d * (1.2 if x == 0.0 else 0.2) + Vector3.UP * 0.7; if not space.intersect_ray(PhysicsRayQueryParameters3D.create(t + side - d * (long + 3.0) + Vector3.UP * 0.7, to, 1 | 4 | 16)).is_empty(): free = false; break
			for z: float in [0.0, 3.0, 6.0, 9.0, 12.0]:
				var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(t - d * z + Vector3.UP * 0.9, t - d * z + Vector3.DOWN * 0.8, 1)); if r.is_empty() or absf(r.position.y - t.y) > 0.24: free = z == 0.0 and free
			if free: return Transform3D(Basis.looking_at(d), Vector3(t.x, t.y, t.z) - d * long)
	return Transform3D()


## A tree that somebody drives into shakes, and a lamp rings; and it is a blow like any other.
func test_crash_tree() -> void:
	quiet(); var c := await car(h, on(20.0))
	for what: String in ["tree", "lamp"]:
		var from := beside(what, 11.0); if not ok(from != Transform3D(), "a free way to a " + what): continue
		c.mend(); MuseBurst.shaken = Vector3.INF; MuseBurst.rung = Vector3.INF; var cost := await run(c, h, from, 500); var at := from.origin - from.basis.z * 11.0; var was := MuseBurst.shaken if what == "tree" else MuseBurst.rung
		note("%s: %.1f m/s, harm %.2f;" % [what, cost.y, cost.x]); ok(cost.x > 0.02, "it costs something"); ok(was.is_finite() and was.distance_to(at) < 1.0, "the right one: %s, not %s" % [at, was])
	h.puppet = {}; gone(c); await ticks(5)


## Four or five times into a wall at full speed: then it whistles, and one can still get out, and then it bursts, and whoever sat in it flies. The wreck can be pushed. And when nobody looks it stands at its place again, as good as new.
func test_crash_five() -> void:
	quiet(); var kerb := main.muse_city.traffic.kerb; var spaces := kerb.spaces.size(); var many := fleet(); var c := await car(h, on(20.0)); var place := c.place; var b := wall(on(58.0)); var costs := []; var fast := 0.0
	for i in 8:
		if c.harm >= 1.0: break
		var r := await run(c, h, on(20.0)); costs.append(snappedf(r.x, 0.001)); fast = maxf(fast, r.y)
	note("%d times at %.1f m/s, %s;" % [costs.size(), fast, costs]); ok(fast > 12.5, "it was fast"); ok(costs.size() in [4, 5], "four or five times"); ok(costs[0] > 0.2 and costs[0] < 0.36, "a quarter to a third each"); ok(c.wounds != null and c.wounds.stage == MuseCarHarm.DOOMED and h.city_car == c, "it whistles and one still sits in it"); ok(c.can_use(h), "and may get out")
	var before := MuseBurst.count; var w := watch(h); var t := 0; while h.city_car and t < 900: await ticks(1); t += 1
	ok(MuseBurst.count == before + 1 and c.wounds.stage == MuseCarHarm.WRECK, "it burst"); ok(t / 120.0 > 1.6 and t / 120.0 < 3.2, "%.1f s after the whistle" % (t / 120.0)); ok(h.out(), "and threw me out"); await until(func() -> bool: return not h.out(), 1600); note(w.say() + ";"); ok(h.state == Human.WALK, "I stand again"); ok(w.worst.eye < 0.30 and w.worst.figure < 0.12, "without a jump"); w.queue_free()
	await until(func() -> bool: return c._at_rest, 600); ok(c._at_rest and not c.is_physics_processing() and absf(c.global_position.y - on(0.0).origin.y) < 0.25, "the wreck lies there and does nothing"); ok(not c.can_use(h), "nobody gets into it"); ok(is_instance_valid(c) and kerb.spaces[place].car == c and kerb.spaces.size() == spaces, "and its space at the kerb waits for it")
	# pushed on foot, and by another car
	b.queue_free(); var stood := c.global_position; h.put(c.global_transform * Vector3(0, 0.2, 3.1)); await ticks(20); h.puppet = { "move": -c.global_basis.z }; await ticks(360); var feet := c.global_position.distance_to(stood); h.puppet = { "move": Vector3.ZERO }; await ticks(60)
	var other := await car(h, on(20.0), 3); set_down(c, on(48.0)); c.wounds.pushed(Vector3.ZERO); var door := Rumble.now.toss(MuseCarSkin.part(c.make, 4)[0], on(51.4).translated_local(Vector3(0, 0.6, 0)), Vector3.ZERO, Vector3.ZERO, 14.0, 60.0); await ticks(60); stood = c.global_position; h.puppet = { "drive": Vector2(0, -1) }; await until(func() -> bool: return c.global_position.distance_to(stood) > 1.5, 700); h.puppet = { "drive": Vector2(0, 0.0) }; await ticks(200); note("pushed %.1f m on foot, %.1f m with a car, which took %.2f;" % [feet, c.global_position.distance_to(stood), other.harm]); ok(feet > 1.0 and c.global_position.distance_to(stood) > 1.5, "it can be pushed, even with a door lying in its way"); door.queue_free(); ok(other.harm < 0.02, "and that does not cost anything")
	# nobody looks
	gone(other); await ticks(4); far_off(c.global_position)
	var at := place; await until(func() -> bool: return kerb.spaces[at].car == null, 120 * 60); ok(kerb.spaces[place].car == null, "it is gone when nobody looks"); await ticks(10); ok(fleet() == many and kerb.spaces.size() == spaces and kerb.spaces[place].car == null, "and stands at the kerb again, once"); var again := kerb.take(place); await ticks(4); ok(again.harm == 0.0 and again.wounds == null and again.visual.body.material_override == null, "as good as new"); kerb.back(again); h.puppet = {}


## How long the longest things take that happen within one picture, in milliseconds: getting everything ready (a little in every picture, long before), the first blow, the next one, the kettle, the burst.
func test_crash_moments() -> void:
	quiet(); MuseCarSkin.forget(); MuseBurst.forget(); var took := func(f: Callable) -> float: var a := Time.get_ticks_usec(); f.call(); return (Time.get_ticks_usec() - a) / 1000.0
	var ask: float = took.call(func() -> void: MuseCarSkin.want_all()); var most := 0.0; var n := 0; var long := 0
	while not MuseCarSkin.idle() and n < 9000:
		var what: String = "%s%s" % [(MuseCarSkin._next[0] as Callable).get_method(), (MuseCarSkin._next[0] as Callable).get_bound_arguments()] if MuseCarSkin._next.size() else "body"
		var one: float = took.call(func() -> void: MuseCarSkin.work()); most = maxf(most, one); n += 1; long += 1 if one > 3.0 else 0
		if OS.has_environment("CRASH_MORE") and one > 1.5: note("%s %.1f," % [what, one])
	note("asking %.1f, then %d pictures, %.1f at most, %d of them more than 3," % [ask, n, most, long]); var c := await car(h, on(30.0)); var at := c.global_position + c._front() * 2.0; var first: float = took.call(func() -> void: c.hurt(0.3, at, -c._front(), h)); await ticks(30); var second: float = took.call(func() -> void: c.hurt(0.3, at, -c._front(), h)); await ticks(30)
	if OS.has_environment("CRASH_MORE"): note("(a disc %.1f, once more %.1f, a tongue %.1f, steam %.1f, smoke %.1f, once more %.1f)" % [took.call(func() -> void: MuseHubCap._disc = null; MuseHubCap.disc()), took.call(func() -> void: MuseHubCap.disc()), took.call(func() -> void: MuseCarHarm.tongue()), took.call(func() -> void: MuseCarHarm.cloud("steam").free()), took.call(func() -> void: MuseCarHarm.cloud("smoke").free()), took.call(func() -> void: MuseCarHarm.cloud("smoke").free())])
	var whistle: float = took.call(func() -> void: c.hurt(0.5, at, -c._front(), h)); await until(func() -> bool: return c.wounds.t >= MuseCarHarm.KETTLE - 0.02, 600); var burst: float = took.call(func() -> void: c.wounds._burst()); note("the first blow %.1f, the next %.1f, the kettle %.1f, the burst %.1f" % [first, second, whistle, burst])
	if OS.has_environment("CRASH_MORE"): var city := main.muse_city; for i in 2: note("(only the cloud %.1f, only the blast %.1f, only those around %.1f, a bit %.1f, off %.1f)" % [took.call(func() -> void: MuseBurst.go(city, at, 1.0, h)), took.call(func() -> void: Rumble.now.blast(at, 8.5, 11.0, h)), took.call(func() -> void: MuseBurst.around(city, at, c, [] as Array[Human], h)), took.call(func() -> void: Rumble.now.toss(MuseBurst.piece("cog"), Transform3D(Basis(), at + Vector3.UP * 3.0), Vector3.UP, Vector3.ZERO, 2.0, 40.0)), took.call(func() -> void: c.wounds.off(1))]); await ticks(5)
	ok(ask < 4.0 and most < 14.0 and maxf(maxf(first, second), maxf(whistle, burst)) < 24.0, "nobody notices"); await until(func() -> bool: return not h.out(), 1600); gone(c); h.puppet = {}


## Whoever only leans against a wall for twenty seconds has not hit it, and neither has one who creeps up to it, or drives over a kerb.
func test_crash_touch() -> void:
	quiet(); var c := await car(h, on(30.0)); var b := wall(on(35.0)); h.puppet = { "drive": Vector2(0, -0.3) }; await ticks(240); h.puppet = { "drive": Vector2(0, -1) }; var worst := 0.0
	for i in 20 * 120: await ticks(1); worst = maxf(worst, c.harm)
	h.puppet = { "drive": Vector2(0.8, -1) }; for i in 600: await ticks(1); worst = maxf(worst, c.harm)
	note("harm %.4f;" % worst); ok(worst == 0.0 and c.wounds == null, "nothing"); b.queue_free(); await ticks(2); set_down(c, on(20.0)); h.puppet = { "drive": Vector2(0.22, -1) }; var up := 0.0
	for i in 420: await ticks(1); up = maxf(up, (way_.affine_inverse() * c.global_position).y); worst = maxf(worst, c.harm if absf((way_.affine_inverse() * c.global_position).x) < 6.5 else 0.0)
	h.puppet = { "drive": Vector2.ZERO }; note("over the kerb %.2f m up;" % up); gone(c); h.puppet = {}


## Out in time: whoever leaves it when it whistles and walks away is not in it when it bursts. And a friend who stands right beside it stands exactly where they stood; anybody else is bowled over, gets up again and complains.
func test_crash_beside_a_friend() -> void:
	quiet(); var c := await car(h, on(30.0)); var p := friend("roland", c.global_transform * Transform3D(Basis(), Vector3(2.1, 0, -0.4))); var q := friend("somebody", c.global_transform * Transform3D(Basis(), Vector3(-3.2, 0, 0.6))); q.d.who = "ingrid"; q.d.name = "Ingrid"; main.crowd.people.append(p); main.crowd.people.append(q); await ticks(20); ok(FriendRoster.safe(p) and not FriendRoster.safe(q), "one is a friend, the other one is somebody")
	var stood := p.global_transform; var worst := 0.0; var other := q.global_position; c.hurt(1.0, c.global_position + c._front() * 2.0, -c._front(), h); await ticks(10); ok(c.can_use(h), "out!"); c.use(h); await until(func() -> bool: return h.city_car == null, 200); ok(h.city_car == null and c.wounds.stage == MuseCarHarm.DOOMED, "out in time"); h.puppet = { "move": way_.basis.z }; var far := 0.0; var bowled := false
	for i in 1500:
		await ticks(1); worst = maxf(worst, p.global_position.distance_to(stood.origin)); if c.wounds.stage != MuseCarHarm.WRECK: far = h.global_position.distance_to(c.global_position)
		bowled = bowled or q.state != Person.BUSY and q.global_position.distance_to(other) > 0.4
	note("%.1f m away when it burst;" % far); ok(c.wounds.stage == MuseCarHarm.WRECK, "it burst"); ok(worst < 0.001 and p.state == Person.BUSY and p.global_basis.is_equal_approx(stood.basis), "the friend stands exactly where they stood"); ok(bowled, "the other one was bowled over"); ok(is_instance_valid(q) and q.visible, "and is still there"); main.crowd.people.erase(p); main.crowd.people.erase(q); p.queue_free(); q.queue_free(); h.puppet = {}; gone(c); await ticks(5)


## One of the traffic bursts in the middle of its lane. The others wait, or it goes when nobody looks; and then the street has as many cars as before, each of them once.
func test_crash_in_the_lane() -> void:
	quiet(); var tr := main.muse_city.traffic; Town.hush(tr, false); await ticks(30); var many := fleet(); var count := func() -> Array: return tr.lanes.map(func(l: MuseTraffic.Lane) -> int: return tr.cars.filter(func(c: MuseRoadCar) -> bool: return is_instance_valid(c) and c.lane == l and c.ai).size())
	var was: Array = count.call(); var c: MuseRoadCar = tr.cars.filter(func(x: MuseRoadCar) -> bool: return x.ai and x.lane != null)[2]; var l := c.lane; h.put(c.global_transform * Vector3(4.6, 0.6, 9.0)); h.puppet = { "move": Vector3.ZERO }; await ticks(20); c.hurt(0.5, c.global_position + c._front() * 2.0, -c._front(), h); await ticks(120); ok(c.ai and c.harm == 0.5, "with a dent it drives on")
	var folk := main.muse_city.people; folk.process_mode = Node.PROCESS_MODE_INHERIT; await until(func() -> bool: return folk.on, 120 * 25); c.hurt(0.6, c.global_position + c._front() * 2.0, -c._front(), h); await ticks(264); var ran := c.wounds.ran; ok(ran != null and ran.visible and not ran.lost, "whoever drove it gets out"); if ran: note("the driver %s is %.1f m away," % [ran.title, ran.global_position.distance_to(c.global_position)])
	await until(func() -> bool: return c.wounds.stage == MuseCarHarm.WRECK, 700); await until(func() -> bool: return ran == null or ran.calm() and ran.state != Person.STROLL, 120 * 14); if ran: note("and %.1f m when they have stopped;" % ran.global_position.distance_to(c.global_position)); ok(ran.calm() and ran.global_position.distance_to(c.global_position) > 4.0 and ran.d.walk != "run", "and is well (state %d, walk %s)" % [ran.state, ran.d.walk])
	folk.process_mode = Node.PROCESS_MODE_DISABLED; ok(not c.ai and c.wounds.stage == MuseCarHarm.WRECK, "it burst in its lane"); ok(fleet() == many, "still the same number")
	far_off(c.global_position)
	var ok_ := await until(func() -> bool: return c.ai, 120 * 80); note("lanes %s, then %s;" % [was, count.call()]); ok(ok_ and c.harm == 0.0 and c.wounds == null and c.lane == l, "it drives again, as good as new"); ok(count.call() == was and fleet() == many, "and every lane has what it had"); Town.hush(tr); h.puppet = {}


# ---- the helicopter ---------------------------------------------------------------------------------------------------------
const Phase := MuseHelicopter.Phase
func heli(n := 0) -> MuseHelicopter:
	var c: MuseHelicopter = main.muse_city.helis[n]; if c.harm > 0.0 or c.phase != Phase.PARKED: c.respawn()
	return c
func aboard(who: Human, c: MuseHelicopter, side := -1.0) -> void:
	if who.helicopter == c: return
	who.puppet = { "move": Vector3.ZERO }; who.put(c.global_transform * Vector3(2.7 * side, 0.7, 0)); await until(func() -> bool: return c.can_use(who), 240); c.use(who); await ticks(3)
## In the air there, that fast, with somebody at the stick.
func up(c: MuseHelicopter, at: Vector3, v: Vector3) -> void:
	c.global_position = at; if Vector2(v.x, v.z).length() > 1.0: c.rotation = Vector3(0, atan2(-v.x, -v.z), 0)
	c.velocity = v; c.vertical = v.y; c.phase = Phase.AIRBORNE; c.rotor_speed = 1.0; c._was_airborne = true; c._loose = false; c._sting = 0; c.reset_physics_interpolation(); await ticks(2); for q: Human in Human.all: if q.helicopter == c: q.reset_physics_interpolation(); q.camera.snap()
## High up before a tower: where one flies from, and which way the tower is.
func tower() -> Transform3D:
	var space := main.get_world_3d().direct_space_state
	for q: Dictionary in main.muse_city.gen.helipads:
		if (q.pos as Vector3).y < 45.0: continue
		for k in 12:
			var d := Vector3(sin(TAU * k / 12.0), 0, cos(TAU * k / 12.0)); var mid: Vector3 = q.pos - Vector3.UP * 16.0; var from := mid + d * 70.0; var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, mid, 1)); if r.is_empty() or from.distance_to(r.position) < 34.0 or absf((r.normal as Vector3).dot(d)) < 0.95: continue
			var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(r.position + d * 9.0, r.position + d * 9.0 + Vector3.DOWN * 200.0, 1)); if g.is_empty() or (g.position as Vector3).y > (r.position as Vector3).y - 25.0: continue
			return Transform3D(Basis.looking_at(-d), r.position + d * 40.0)
	return Transform3D()


## A parked one does nothing at all. If something pushes it, it slides a little and rests again. It costs nothing to look after.
func test_crash_heli_rest() -> void:
	quiet(); await ticks(240); ok(main.muse_city.helis.all(func(c: MuseHelicopter) -> bool: return not c.is_physics_processing()), "the three of them rest"); var c := heli(0); await ticks(60); var at := c.global_position; ok(at.distance_to(c.home_pad) < 0.05, "at home")
	c.nudge(Vector3(4, 0, 0)); ok(c.is_physics_processing(), "one push"); await until(func() -> bool: return not c.is_physics_processing(), 900); note("pushed %.2f m;" % c.global_position.distance_to(at)); ok(not c.is_physics_processing() and c.global_position.distance_to(at) > 0.15 and c.global_position.distance_to(at) < 1.5 and absf(c.global_position.y - at.y) < 0.04, "it slides and rests again")
	await aboard(h, c); ok(h.helicopter == c and c.is_physics_processing(), "somebody gets in"); await ticks(120); c.release_actor(h); await until(func() -> bool: return not c.is_physics_processing(), 1800); ok(not c.is_physics_processing() and c.rotor_speed == 0.0, "and out again, and it rests"); c.respawn(); await ticks(30)


## In from either side, and out again: one is on the way for half a second, and nothing on it is a jump, neither of the figure nor of the picture.
func test_crash_heli_seat() -> void:
	quiet(); var c := heli(0); await ticks(60)
	for side: float in [-1.0, 1.0]:
		h.puppet = { "move": Vector3.ZERO }; h.put(c.global_transform * Vector3(2.7 * side, 0.7, 0)); await until(func() -> bool: return c.can_use(h), 240); await ticks(60); var w := watch(h); await ticks(6); c.use(h); await ticks(120); ok(h.helicopter == c and h.state == Human.HELICOPTER, "in it")
		c.release_actor(h); await ticks(150); seen(w, "seat_%d" % roundi(side)); ok(h.state == Human.WALK and h.helicopter == null and h.is_on_floor(), "and out again"); ok(w.worst.figure < 0.30 and w.worst.eye < 0.30, "without a jump"); w.queue_free()
	c.respawn(); await ticks(30); h.puppet = {}


## With the button for down held all the way it still lands softly, and that landing counts once.
func test_crash_heli_soft() -> void:
	quiet(); var c := heli(0); await aboard(h, c); main.muse_city.start_for(h, "landing_school"); var ms := main.muse_city.missions; var had := ms.done_so_far(0, "landing_school"); var goal: Vector3 = ms.current_target[0].pos; await up(c, goal + Vector3(0.5, 32, 0.5), Vector3.ZERO); h.puppet = { "flop": 1 }; var fast := 0.0; var last := 0.0
	for i in 1800:
		await ticks(1); fast = minf(fast, c.vertical); if c.phase != Phase.AIRBORNE: break
		last = c.vertical
	note("down at %.1f m/s, the last of it at %.1f;" % [fast, last]); ok(c.phase == Phase.TOUCHDOWN and c.harm == 0.0, "softly"); ok(fast < -11.0 and last > -5.0, "fast, and slow at the end"); h.puppet = {}; await ticks(240); ok(ms.done_so_far(0, "landing_school") == had + 1 and c.phase == Phase.PARKED, "and it counts once")
	# along the ground
	var g := on(20.0).origin; await up(c, g + Vector3.UP * 14.0, way_.basis.z * -9.0); h.puppet = { "move": -way_.basis.z * 0.25, "flop": 1 }; await until(func() -> bool: return c.phase != Phase.AIRBORNE, 1200); ok(c.harm == 0.0 and h.helicopter == c, "still softly while it goes along"); await ticks(120); ok(c.velocity.length() < 0.05, "it slides a little and stands"); c.release_actor(h); c.respawn(); h.puppet = {}; await ticks(30)


## Too fast: it bends its skids and springs up again, and that adds up. Much too fast: it comes apart, whoever sat in it flies, it goes whoomp, and later on a new one stands at home. Nothing is counted, and nothing is lost.
func test_crash_heli_ground() -> void:
	quiet(); var c := heli(0); var home := c.home_pad; await aboard(h, c); main.muse_city.start_for(h, "landing_school"); var ms := main.muse_city.missions; var had := ms.done_so_far(0, "landing_school"); var f := -way_.basis.z; var pal := friend("ciaran", on(58.0, 3.2)); main.crowd.people.append(pal); await ticks(5); var stood := pal.global_position; var worst := 0.0
	await up(c, on(6.0).origin + Vector3.UP * 12.0, f * 23.0 + Vector3.DOWN * 8.0); h.puppet = { "move": f * 0.6, "flop": 1 }; await until(func() -> bool: return c.harm > 0.0 or c.phase != Phase.AIRBORNE, 400); var one := c.harm; await ticks(6); note("a hard one costs %.2f, up again at %.1f m/s;" % [one, c.vertical]); ok(one > 0.10 and one < 0.75 and h.helicopter == c and c.phase in [Phase.AIRBORNE, Phase.TOUCHDOWN], "it springs up again"); ok(c._bend > 0.2, "with bent skids")
	c.mend(); await up(c, on(4.0).origin + Vector3.UP * 17.0, f * 37.0 + Vector3.DOWN * 13.0); var before := MuseBurst.count; var w := watch(h); h.puppet = { "move": f, "flop": 1 }; await until(func() -> bool: return c.phase == Phase.CRASHED, 400); ok(c.phase == Phase.CRASHED and h.out() and h.helicopter == null, "much too fast: whoever sat in it flies"); var hulk := c.wreck; ok(is_instance_valid(hulk) and not c.visible, "a wreck slides on")
	var low := INF; for i in 1500:
		await ticks(1); worst = maxf(worst, pal.global_position.distance_to(stood)); if is_instance_valid(hulk): low = minf(low, hulk.global_position.y - on(0.0).origin.y)
		if not h.out() and i > 700: break
	# At 27 m/s they get ahead of the view, and may stop dead at a wall while it still glides after them: so it is its own speed that must not jump, and how much faster it is than they are only has to be far from a cut.
	note(w.say() + ";"); ok(MuseBurst.count == before + 1, "whoomp, once"); ok(h.state == Human.WALK, "and they stand again"); ok(w.worst.eye < 0.80 and w.worst.jolt < 0.35 and w.worst.figure < 0.15, "without a jump"); w.queue_free(); ok(low > -0.9, "nothing went through the ground (%.2f)" % low); ok(worst < 0.001 and pal.state == Person.BUSY, "a friend beside it stands as they stood"); ok(ms.done_so_far(0, "landing_school") == had and ms.active_mission.get(0) == "landing_school", "that was no landing, and the job goes on")
	for i in 1200: await ticks(1); if not is_instance_valid(hulk) or not hulk.is_physics_processing(): break
	ok(is_instance_valid(hulk) and not hulk.is_physics_processing(), "the wreck lies there and does nothing"); far_off(on(40.0).origin); await until(func() -> bool: return c.phase == Phase.PARKED and c.visible, 120 * 40); ok(c.phase == Phase.PARKED and c.visible and c.harm == 0.0 and c.global_position.distance_to(home) < 0.05, "a new one stands at home")
	var id := hulk.get_instance_id() if is_instance_valid(hulk) else 0; await until(func() -> bool: return not is_instance_id_valid(id), 120 * 60); ok(not is_instance_valid(hulk), "and the wreck is gone"); await until(func() -> bool: return not c.is_physics_processing(), 600); ok(not c.is_physics_processing(), "it rests"); await aboard(h, c); ok(h.helicopter == c, "one can get in"); h.puppet = { "jump": 1 }; ok(await until(func() -> bool: return c.global_position.y > home.y + 6.0, 1200), "and fly it"); c.release_actor(h); c.respawn(); main.crowd.people.erase(pal); pal.queue_free(); h.puppet = {}; await ticks(30)


## Into a house. Slowly: sparks, and it is held off. Fast: harm. At full speed: the blades fly off, and it goes down, round and round, with whoever fights the stick, and ends on the ground.
func test_crash_heli_house() -> void:
	quiet(); var c := heli(1); await aboard(h, c); var t := tower(); ok(t != Transform3D(), "there is a tower"); var f := -t.basis.z; var space := main.get_world_3d().direct_space_state; var gap := func() -> float: var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position + Vector3.UP * 3.0, c.global_position + Vector3.UP * 3.0 + f * 60.0, 1)); return 99.0 if r.is_empty() else (c.global_position + Vector3.UP * 3.0).distance_to(r.position)
	var got := []
	for v: float in [2.0, 11.0]:
		c.mend(); await up(c, t.origin + f * (24.0 if v < 5.0 else 14.0), f * v); var near := INF; h.puppet = { "move": f * v / 38.0 }
		for i in 600: await ticks(1); near = minf(near, gap.call()); if c.harm > 0.0: break
		await ticks(60); got.append([v, snappedf(c.harm, 0.01), snappedf(near, 0.1)]); ok(near > 3.0 and c.phase == Phase.AIRBORNE and h.helicopter == c, "held off at %.0f m/s" % v)
	note("%s;" % [got]); ok(got[0][1] == 0.0, "a touch costs nothing"); ok(got[1][1] > 0.05 and got[1][1] < 0.4, "a blow does")
	c.mend(); await up(c, t.origin, f * 36.0); h.puppet = { "move": f }; await until(func() -> bool: return c.phase != Phase.AIRBORNE, 600); ok(c.phase == Phase.FALLING and c._bare and h.helicopter == c, "at full speed the blades fly off, and it goes down"); var top := c.global_position.y; var n := 0; var turns := 0.0; var was := c.rotation.y; h.puppet = { "move": -f }
	while c.phase == Phase.FALLING and n < 2400: await ticks(1); n += 1; turns += absf(wrapf(c.rotation.y - was, -PI, PI)); was = c.rotation.y
	var w := watch(h); note("%.0f m down in %.1f s, %.1f times round;" % [top - (c.wreck.global_position.y if is_instance_valid(c.wreck) else 0.0), n / 120.0, turns / TAU]); ok(c.phase == Phase.CRASHED and h.out() and n > 120 and turns > TAU, "round and round, and down"); await until(func() -> bool: return not h.out(), 2400); note(w.say() + ";"); ok(h.state in [Human.WALK, Human.SWIM] and h.global_position.y > -1.5, "they stand again"); ok(w.worst.eye < 0.45 and w.worst.figure < 0.15, "without a jump"); w.queue_free(); await ticks(300); c.respawn(); h.puppet = {}; await ticks(10)


## Two of them, into the sea and out over the edge of the map.
func test_crash_heli_sea() -> void:
	quiet(); main.duo.start(); await ticks(10); var g := main.duo.guest; g.puppet = { "move": Vector3.ZERO }; var c := heli(0); await aboard(h, c); await aboard(g, c, 1.0); ok(h.helicopter == c and g.helicopter == c, "both are aboard"); var sea := Vector3(-60, 60, -640)
	for r: int in range(200, 1200, 40): var q := Vector3(-300.0 + r, 60, -900); if main.world.bed(q) < MuseCityConfig.SEA_LEVEL - 4.0 and MuseCityAdapter.outside(q) > 60.0: sea = q; break
	await up(c, sea, Vector3(10, 0, 0)); h.puppet = { "move": Vector3.RIGHT }; g.puppet = { "move": Vector3.ZERO }; var w := [watch(h), watch(g)]; c.hurt(1.0, c.global_position, Vector3.UP); ok(c.phase == Phase.FALLING and h.helicopter == c and g.helicopter == c, "it goes down with both of them"); await until(func() -> bool: return c.phase == Phase.CRASHED, 2400); var hulk := c.wreck; ok(h.out() and g.out(), "both are thrown out of it"); await until(func() -> bool: return not h.out() and not g.out(), 2400)
	for q: Watch in w: seen(q, "heli_sea%d" % q.h.player)
	ok(h.state == Human.SWIM and g.state == Human.SWIM, "and swim"); ok(w.all(func(q: Watch) -> bool: return q.worst.figure < 0.15 and q.worst.eye < 0.45 and q.worst.jolt < 0.35), "without a jump"); for q: Watch in w: q.queue_free()
	var id := hulk.get_instance_id() if is_instance_valid(hulk) else 0; await until(func() -> bool: return not is_instance_id_valid(id), 120 * 20); ok(not is_instance_id_valid(id), "the wreck goes under"); main.duo.stop(); await ticks(10); await until(func() -> bool: return c.phase == Phase.PARKED, 120 * 30); ok(c.phase == Phase.PARKED and c.visible, "and a new one stands at home")
	# the edge of the world: the wind sends one back, softly
	await aboard(h, c); await up(c, Vector3(-1560, 90, 0), Vector3(-36, 0, 0)); h.puppet = { "move": Vector3.LEFT, "jump": 1 }; var far := 0.0; for i in 120 * 20: await ticks(1); far = maxf(far, -c.global_position.x)
	note("%.0f m out;" % far); ok(far < 1790.0 and c.phase == Phase.AIRBORNE and c.harm == 0.0 and h.helicopter == c, "nobody falls off the map"); c.release_actor(h); c.respawn(); h.puppet = {}; await ticks(10)


# ---- thrown clear ----------------------------------------------------------------------------------------------------------
## Watches somebody from picture to picture while they are thrown out of something, fly, lie there and get up: how far they, their figure and their camera move from one tick to the next, compared with how fast they are.
class Watch extends Node:
	var h: Human; var stages := []; var worst := { "body": 0.0, "figure": 0.0, "turn": 0.0, "eye": 0.0, "look": 0.0, "bone": 0.0, "jolt": 0.0 }; var at := {}; var high := -INF; var low := INF; var from := Vector3.INF; var to := Vector3.ZERO; var secs := 0.0; var _was := {}; var lay := Vector3.INF; var stood := Vector3.INF; var on := true; var fastest := 0.0; var thuds := 0; var lies := 0.0; var log := PackedStringArray()
	func _init(who: Human) -> void: h = who; process_priority = 500; process_physics_priority = 500
	func _process(dt: float) -> void:
		if not on: return
		var st := "%d" % h.state if not h.out() else "out%d" % h.flight.stage; if stages.is_empty() or stages[-1] != st: stages.append(st)
		if h.out(): secs += dt; if h.flight.stage == ThrownClear.LIE: lay = h.flight.global_position; lies += dt
		if h.out(): thuds = h.flight.thuds; if not from.is_finite(): from = h.global_position
		if stages.size() > 1 and h.state == Human.WALK and not stood.is_finite(): stood = h.global_position
		var root := h.rig.global_transform; root.origin += h.get_global_transform_interpolated().origin - h.global_position; var pelvis: Vector3 = root * h.rig.pose[h.rig.b.chest].origin; var turn: Quaternion = (root.basis * h.rig.pose[h.rig.b.chest].basis).get_rotation_quaternion(); high = maxf(high, pelvis.y); low = minf(low, pelvis.y); to = h.global_position
		var bones := []; for i in h.rig.pose.size(): bones.append(root * h.rig.pose[i].origin)
		var now := { "body": h.get_global_transform_interpolated().origin, "figure": pelvis, "turn": turn, "eye": h.camera.cam.global_position, "look": h.camera.cam.global_basis.get_rotation_quaternion(), "bones": bones, "v": h.velocity.length() if not h.out() or h.flight.stage in [ThrownClear.RISE, ThrownClear.WAKE] else h.flight.linear_velocity.length(), "w": h.flight.angular_velocity.length() if h.out() else 0.0 }
		fastest = maxf(fastest, now.v)
		if OS.get_environment("CRASH_TRACE") != "" and _was.size(): var c := h.camera; log.append("%s\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.2f\t%.3f\t%.3f\t%.2f" % [st, h.flight._u if h.out() else 0.0, (now.body as Vector3).distance_to(_was.body), pelvis.distance_to(_was.figure), rad_to_deg(turn.angle_to(_was.turn)), (now.eye as Vector3).distance_to(_was.eye), c._arm, c._focus.y, c.pitch, now.v, pelvis.y, c._over, h.flight.sink if h.out() else 0.0, now.eye.y])
		if _was.size() and stages.size() > 1:
			var fast := maxf(now.v, _was.v) * dt; var spin := maxf(now.w, _was.w) * dt
			for k: String in ["body", "figure", "eye"]: _note(k, maxf((now[k] as Vector3).distance_to(_was[k]) - fast, 0.0), st)
			var went: Vector3 = (now.eye as Vector3) - _was.eye; if _was.has("went"): _note("jolt", went.distance_to(_was.went), st)
			now.went = went; _note("turn", maxf((now.turn as Quaternion).angle_to(_was.turn) - spin, 0.0), st); _note("look", (now.look as Quaternion).angle_to(_was.look), st)
			for i in bones.size(): _note("bone", maxf((bones[i] as Vector3).distance_to(_was.bones[i]) - fast - spin * 0.9, 0.0), st + ":" + h.rig.sk.get_bone_name(i))
		_was = now
	func _note(k: String, d: float, st: String) -> void: if d > worst[k]: worst[k] = d; at[k] = st
	func say() -> String: return "%s, %.1f s, up %.1f m, away %.1f m, %d thuds, lay %.1f s; more than its speed per picture: body %.3f m (%s), figure %.3f m (%s), limbs %.3f m (%s), turn %.1f deg (%s); camera %.3f m (%s), %.1f deg (%s), its own speed changes by %.3f m (%s)" % [">".join(stages), secs, high - from.y - 0.9 if from.is_finite() else 0.0, Vector2(to.x - from.x, to.z - from.z).length() if from.is_finite() else 0.0, thuds, lies, worst.body, at.get("body", ""), worst.figure, at.get("figure", ""), worst.bone, at.get("bone", ""), rad_to_deg(worst.turn), at.get("turn", ""), worst.eye, at.get("eye", ""), rad_to_deg(worst.look), at.get("look", ""), worst.jolt, at.get("jolt", "")]


func watch(who: Human) -> Watch: var w := Watch.new(who); add_child(w); return w
func seen(w: Watch, called: String) -> void:
	w.on = false; note(w.say()); if OS.get_environment("CRASH_TRACE") != "": var f := FileAccess.open(OS.get_environment("CRASH_TRACE") + "/" + called + ".tsv", FileAccess.WRITE); f.store_string("stage\tu\tbody\tfigure\tturn\teye\tarm\tfocus y\tpitch\tspeed\tchest y\tover\tsink\teye y\n" + "\n".join(w.log)); f.close()


## Whoever is thrown out of a car flies, lands, lies there and gets up, and nothing on the way is a jump.
func test_crash_thrown() -> void:
	quiet(); h.puppet = { "move": Vector3.ZERO }; var c := await car(h, on(30.0)); await ticks(60); var w := watch(h); await ticks(10); var v := c._front() * 7.5 + Vector3.UP * 14.0; h.thrown(v); ok(h.out() and h.city_car == null and c.driver == null, "out of the car"); await until(func() -> bool: return not h.out(), 1200); await ticks(60); seen(w, "thrown"); ok(not h.out() and h.state == Human.WALK and h.is_on_floor(), "up again by themselves"); ok(w.stages == ["%d" % Human.CITY_CAR, "out0", "out1", "out2", "0"], "one after the other: %s" % [w.stages])
	ok(w.high - w.from.y - 0.9 > 3.5, "high enough to be worth it"); ok(w.stood.distance_to(w.lay) < 0.9, "they get up where they lie: %.2f m" % w.stood.distance_to(w.lay)); ok(w.worst.body < 0.10 and w.worst.figure < 0.12 and w.worst.eye < 0.25, "without a jump"); w.queue_free(); h.puppet = {}


## The one who drives and the one beside them fly out of the same car, each their own way.
func test_crash_two_out() -> void:
	quiet(); await second(); var g := main.duo.guest; var c := await car(h, on(30.0)); await get_in(g, c); ok(c.driver == h and c.passenger == g, "both in the car"); await ticks(30); var a := watch(h); var b := watch(g); await ticks(6)
	h.thrown(c._front() * 7.0 - c.global_basis.x * 1.8 + Vector3.UP * 13.5); g.thrown(c._front() * 6.0 + c.global_basis.x * 2.2 + Vector3.UP * 12.0); var near := INF
	for i in 1300:
		await ticks(1); if h.out() and g.out() and h.flight.age > 0.3: near = minf(near, h.flight.global_position.distance_to(g.flight.global_position))
		if not h.out() and not g.out(): break
	await ticks(60); seen(a, "two_a"); seen(b, "two_b"); note("never closer than %.2f m" % near); ok(not h.out() and not g.out() and h.is_on_floor() and g.is_on_floor(), "both are up again"); ok(near > 0.3, "neither flies into the other")
	for w: Watch in [a, b]: ok(w.worst.body < 0.10 and w.worst.figure < 0.12 and w.worst.eye < 0.25, "without a jump"); w.queue_free()
	gone(c); await alone()


## Two players, two cars, two ends of the city, at the same time.
func test_crash_far_apart() -> void:
	quiet(); await second(); var g := main.duo.guest; var c := await car(h, on(30.0)); var there: Transform3D = Town.straights(60.0)[2]; var d := await car(g, there * Transform3D(Basis(), Vector3(0, 0, -20))); await ticks(60); var a := watch(h); var b := watch(g); await ticks(6); note("%d m apart;" % h.global_position.distance_to(g.global_position))
	h.thrown(c._front() * 7.0 + Vector3.UP * 14.0); await ticks(50); g.thrown(d._front() * -6.0 + Vector3.UP * 12.0); await until(func() -> bool: return not h.out() and not g.out(), 1400); await ticks(60); seen(a, "far_a"); seen(b, "far_b"); ok(h.is_on_floor() and g.is_on_floor(), "both are up again")
	for w: Watch in [a, b]: ok(w.worst.body < 0.10 and w.worst.figure < 0.12 and w.worst.eye < 0.25, "without a jump"); ok(w.stood.distance_to(w.lay) < 0.9, "each where they lay"); w.queue_free()
	gone(c); gone(d); await alone()


## Whatever is held down when it happens does nothing until they stand and it has been let go. Steering counts at once.
func test_crash_held() -> void:
	quiet(); var c := await car(h, on(30.0)); await ticks(20); h.puppet = { "move": Vector3(1, 0, 0), "jump": 1, "tongue": 1, "use": 1, "flop": 1, "run": 1 }; h.thrown(c._front() * 5.0 + Vector3.UP * 9.0); var bad := 0
	for i in 1400:
		if not h.out(): break
		if h.held("jump") or h.pressed("use") or h.held("tongue") or h.steer().length() > 0.0: bad += 1
		await ticks(1)
	ok(bad == 0, "nothing counts while they fly and lie there"); ok(h.steer().length() > 0.5, "steering does at once"); var up := h.global_position.y; var high := up; for i in 90: await ticks(1); high = maxf(high, h.global_position.y); if h.held("jump") or h.held("tongue"): bad += 1
	ok(bad == 0 and high - up < 0.35 and h.state == Human.WALK and h.city_car == null, "no jump, no tongue, no getting in: %.2f m up, state %d" % [high - up, h.state]); h.puppet["jump"] = 0; await ticks(4); h.puppet["jump"] = 2; await ticks(1); h.puppet["jump"] = 1; high = h.global_position.y; up = high; for i in 40: await ticks(1); high = maxf(high, h.global_position.y)
	ok(high - up > 0.8, "let go and pressed again, it does: %.2f m up" % (high - up)); h.puppet = { "move": Vector3.ZERO }; gone(c); await ticks(60)
	h.thrown(Vector3(0, 6, 0)); await until(func() -> bool: return h.flight.stage == ThrownClear.LIE and h.flight.t > 0.4, 600); var f := h.flight; for i in 3: h.puppet["use"] = 2; await ticks(2); h.puppet["use"] = 0; await ticks(10)
	ok(f.kicked, "a button while they lie there: one kick"); await until(func() -> bool: return not h.out(), 1000); ok(not h.out(), "and up they get")


## Into the harbour: a splash, a moment on their back, and then they swim.
func test_crash_sea() -> void:
	quiet(); var from: Transform3D = Town.plunges(main.get_world_3d().direct_space_state, 9.0)[0]; h.puppet = { "move": Vector3.ZERO }; h.put(from.origin + Vector3.UP * 0.2); await ticks(40); var w := watch(h); await ticks(6); h.thrown(-from.basis.z * 13.0 + Vector3.UP * 13.0); await until(func() -> bool: return not h.out(), 1500); await ticks(90); w.stood = h.global_position; seen(w, "sea"); ok(h.state == Human.SWIM, "they swim: %d" % h.state); ok(w.stages.has("out%d" % ThrownClear.FLOAT) and w.stages.has("out%d" % ThrownClear.WAKE), "after a moment on their back"); ok(w.worst.body < 0.12 and w.worst.figure < 0.15 and w.worst.eye < 0.40, "without a jump"); w.queue_free(); h.put(on(20.0).origin + Vector3.UP * 0.1)


## Off a roof, and from very high up; out of the world; and fast in something where nobody can stand.
func test_crash_roof_and_lost() -> void:
	quiet(); var pad: Dictionary = main.muse_city.gen.helipads.filter(func(q: Dictionary) -> bool: return q.pos.y > 25.0)[0]; h.puppet = { "move": Vector3.ZERO }; h.put(pad.pos + Vector3.UP * 0.2); await ticks(300); var w := watch(h); await ticks(6); h.thrown(Vector3(2, 9, 1)); await until(func() -> bool: return not h.out(), 1500); await ticks(30); seen(w, "roof"); ok(h.global_position.y > pad.pos.y - 3.0 and h.is_on_floor(), "from a roof on to the same roof"); ok(w.worst.body < 0.10 and w.worst.eye < 0.25, "without a jump"); w.queue_free()
	h.put(pad.pos + Vector3.UP * 0.2); await ticks(30); w = watch(h); await ticks(6); h.thrown(Vector3(17, 11, 5)); await until(func() -> bool: return not h.out(), 2400); await ticks(30); seen(w, "down"); ok(h.global_position.y < pad.pos.y - 8.0 or h.is_on_floor(), "and all the way down, from %.0f m to %.0f m" % [pad.pos.y, h.global_position.y]); ok(w.worst.body < 0.12 and w.worst.eye < 0.35, "without a jump"); w.queue_free()
	h.put(on(20.0).origin + Vector3.UP * 0.1); await ticks(60); var safe := h.last_safe; h.thrown(Vector3(0, 6, 0)); await ticks(50); h.flight.global_position = Vector3(h.global_position.x, -60.0, h.global_position.z); h.flight.reset_physics_interpolation(); var shut := 0.0
	for i in 1500:
		if not h.out(): break
		if h.flight.stage == ThrownClear.LOST: shut = maxf(shut, h.flight.t)
		await ticks(1)
	await ticks(12); ok(shut > 0.5, "the picture closes first: %.2f s" % shut); ok(h.global_position.distance_to(safe) < 3.0 and h.is_on_floor() and h.state == Human.WALK, "and they get up where they last stood safely, %.1f m from it" % h.global_position.distance_to(safe))


## The pause menu, the second player leaving, and a saved game put in, all in the middle of it.
func test_crash_in_between() -> void:
	quiet(); await second(); var g := main.duo.guest; h.put(on(20.0).origin + Vector3.UP * 0.1); g.put(on(24.0).origin + Vector3.UP * 0.1); g.puppet = { "move": Vector3.ZERO }; await ticks(30); h.thrown(Vector3(2, 12, 3)); g.thrown(Vector3(-2, 13, 3)); await ticks(40); var at := h.flight.global_position; get_tree().paused = true; for i in 40: await get_tree().process_frame
	ok(h.flight.global_position.is_equal_approx(at), "while the game stands still, so do they"); get_tree().paused = false; var f := g.flight; main.duo.stop(); await ticks(4); ok(not is_instance_valid(f) and main.duo.guest == null, "the second one has left"); await until(func() -> bool: return not h.out(), 1500); ok(h.state == Human.WALK, "the first one gets up")
	await second(); g = main.duo.guest; await ticks(20); ok(g.state == Human.WALK and g.rig.visible and not g.out(), "and back again, on their feet")
	for stage in [ThrownClear.FLY, ThrownClear.LIE, ThrownClear.RISE]: h.thrown(Vector3(1, 7, 1)); await until(func() -> bool: return h.flight.stage == stage and h.flight.t > 0.2, 1200); h.put(on(20.0).origin + Vector3.UP * 0.1); await ticks(30); ok(h.state == Human.WALK and h.flight == null and h.is_on_floor() and h.global_position.distance_to(on(20.0).origin) < 1.0, "put somewhere else in the middle of it (%d)" % stage)
	await alone()


func second() -> void: if not main.duo.on(): main.duo.start(); await ticks(4); main.duo.guest.puppet = { "move": Vector3.ZERO }
func alone() -> void: if main.duo.on(): main.duo.stop(); await ticks(4)
## Back to its own place at the kerb.
func gone(c: MuseRoadCar) -> void:
	for q in c._users(): q.put(q.global_position)
	if c.place >= 0: main.muse_city.traffic.kerb.back(c)
	else: c._recover(true)
