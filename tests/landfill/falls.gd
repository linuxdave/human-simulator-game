extends "res://tests/landfill/jobs.gd"
## Falling off, falling in and getting out again; the pets; two players at once.
## -- --test-save [--only falls|goo|sea|arms|pump|pets|pair|loads]
var pits := [["pea tank 1", Vector3(-506, 4.3, -204)], ["pea tank 2", Vector3(-470, 4.3, -188)], ["pea tank 3", Vector3(-506, 4.3, -152)], ["brown basin, north", Vector3(-500, 4.2, -124)], ["brown basin, south", Vector3(-506, 4.2, -113)], ["green pond", Vector3(-440, 3.0, -81)]]


func _ready() -> void:
	await boot("FALLS"); land = main.landfill; var only := arg("--only", ""); await ticks(120)
	if only in ["", "falls"]: await _falls()
	if only in ["", "goo"]: await _goo()
	if only in ["", "sea"]: await _sea()
	if only in ["", "arms"]: await _arms()
	if only in ["", "pump"]: await _pump()
	if only in ["", "pets"]: await _pets()
	if only in ["", "pair"]: await _pair()
	if only in ["", "loads"]: await _loads()
	done()


func dry(h: Human) -> bool: return h.is_on_floor() and h.state == Human.WALK and h.global_position.y > main.world.surface(h.global_position) - 0.95
func under(h: Human) -> bool: return h.global_position.y < main.world.terrain.height_at(h.global_position.x, h.global_position.z) - 0.6


## Runs off everything high in eight directions and has to stand on firm ground, or swim, a moment later.
func _falls() -> void:
	var h := main.human; var bad := []; var worst := 0.0; var deepest := 0.0; var n := 0
	for q: Array in [["Mount Stinkmore", Vector3(-316, 36.8, -47)], ["Old Smelly", Vector3(-456, 20.9, -11)], ["the tipping platform", Vector3(-326, 13.6, -126)], ["the eggs", Vector3(-466, 17.4, -150)], ["the bridge", Vector3(-400, 3.9, -268)], ["the stack of cars", land.works.spot("stand", 6).origin + Vector3(1.0, 0.6, 0)], ["the roof of the pump house", Vector3(-440, 9.2, -214.5)], ["the hall's roof", Vector3(-350, 14.0, -200)], ["the rim of a tank", Vector3(-493, 5.0, -196)], ["the squasher", land.works.spot("squasher").origin + Vector3(0, 5.0, 0)]]:
		for k in 8:
			var way := Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)); await place(h, q[1], atan2(way.x, way.z)); var top := h.global_position.y; var low := top
			for t in 260: h.puppet = {"move": way, "run": 1, "jump": 2 if t % 60 == 8 else 1 if t % 60 < 20 and t % 60 > 8 else 0}; await get_tree().physics_frame; low = minf(low, h.global_position.y - main.world.terrain.height_at(h.global_position.x, h.global_position.z))
			still(h); var t0 := 0; while not (h.is_on_floor() or h.state == Human.SWIM) and t0 < 1200: await get_tree().physics_frame; t0 += 1
			n += 1; worst = maxf(worst, top - h.global_position.y); if under(h) or t0 >= 1200 or not h.global_position.is_finite(): bad.append([q[0], k, h.global_position.snappedf(0.1), h.state])
			if main.world.surface(h.global_position) < h.global_position.y - 1.0: deepest = minf(deepest, low if low > -50.0 else 0.0)
	expect(bad.is_empty() and n == 80, "whoever runs off something high lands well, 80 times", "highest fall %.1f m; %s" % [worst, bad])


## Out of every pool with nothing but a direction and the jump button.
func _goo() -> void:
	var h := main.human
	for q: Array in pits:
		var slow := 0.0; var bad := []; var swam := 0
		for k in 8:
			h.put(q[1], 0.0); still(h); await ticks(150); if h.state == Human.SWIM: swam += 1
			var way := Vector3(sin(k * TAU / 8.0 + 0.2), 0, cos(k * TAU / 8.0 + 0.2)); var t := 0
			while t < 4800:
				h.puppet = {"move": way, "run": 1, "jump": 2 if t % 40 == 0 else 1 if t % 40 < 18 else 0}; await get_tree().physics_frame; t += 1
				if dry(h) and not DumpGoo.now.holds(h.global_position) and h.global_position.distance_to(q[1]) > 3.0: break
			slow = maxf(slow, t / 120.0); if t >= 4800: bad.append([k, h.global_position.snappedf(0.1), h.state])
		expect(bad.is_empty() and swam >= 6, "out of the %s in every direction" % q[0], "swam %d of 8 times, the slowest took %.0f s; %s" % [swam, slow, bad])


## All round the coast: from eighty metres out at sea back to dry land, straight on.
func _sea() -> void:
	var h := main.human; var bad := []; var slow := 0.0; var n := 0; var mid := Vector3(-392, 0, -10); var lane := int(arg("--lane", "0"))
	for k in 24:
		if arg("--lane", "") != "" and k % 3 != lane: continue
		var way := Vector3(sin(k * TAU / 24.0), 0, cos(k * TAU / 24.0)); var out := 330.0; while out > 60.0 and main.world.terrain.height_at(mid.x + way.x * out, mid.z + way.z * out) < main.world.terrain.sea - 0.2: out -= 2.0
		if out >= 328.0 or k == 12: say("no sea there", k); continue		# the way over to the main island, and the bridge
		var from := mid + way * (out + 22.0); from.y = main.world.terrain.sea + 0.2; h.put(from, 0.0); still(h); await ticks(60); var t := 0; n += 1
		while t < 4200:
			h.puppet = {"move": -way, "run": 1, "jump": 2 if t % 60 == 0 else 1 if t % 60 < 20 else 0}; await get_tree().physics_frame; t += 1
			if dry(h) and h.global_position.y > main.world.terrain.sea + 0.6: break
		slow = maxf(slow, t / 120.0); if t >= 4200: bad.append([k, from.snappedf(1.0), h.global_position.snappedf(0.1), h.state])
	expect(bad.is_empty() and n >= (4 if arg("--lane", "") != "" else 14), "back to land from %d places at sea" % n, "the slowest took %.0f s; %s" % [slow, bad])


## The arms in the tanks: they carry, they do not crush, and whoever swims in their way gets out of it.
func _arms() -> void:
	var h := main.human
	for i in 3:
		var a: AnimatableBody3D = land.life.arms[i]; await place(h, a.global_transform * Vector3(7.0, 2.2, 0), 0.0); if not h.is_on_floor(): await ticks(60)
		var rel := a.global_transform.affine_inverse() * h.global_position; var turn := a.rotation.y; await ticks(1200); var now := a.global_transform.affine_inverse() * h.global_position; expect(h.is_on_floor() and now.distance_to(rel) < 0.35, "arm %d carries whoever stands on it" % i, "turned %.0f degrees, moved %.2f m on it" % [rad_to_deg(absf(angle_difference(turn, a.rotation.y))), now.distance_to(rel)])
		var o := a.global_position; h.put(a.global_transform * Vector3(8.0, 0.75, 1.5), 0.0); still(h); var worst := 0.0; var was := h.global_position
		for t in 2400: await get_tree().physics_frame; worst = maxf(worst, h.global_position.distance_to(was)); was = h.global_position
		expect(worst < 0.35 and h.global_position.y > 2.0 and Vector2(h.global_position.x - o.x, h.global_position.z - o.z).length() < 15.5, "and only pushes along whoever swims in front of it", "at most %.2f m in one tick, now %s" % [worst, h.global_position.snappedf(0.1)])


## Up on the screws without a step, and out of the pump house into the peas. So does a poop.
func _pump() -> void:
	var h := main.human; var t := land.works.spot("headworks"); await place(h, t * Vector3(0, 1.9, -1.2), PI); var low := h.global_position.y; var n := 0; while not land.toys.flying(h) and n < 1500: await get_tree().physics_frame; n += 1
	expect(n < 1500, "the screws carry a player up", "%.1f s, from %.1f m to %.1f m" % [n / 120.0, low, h.global_position.y]); var high := 0.0; var m := 0; while land.toys.flying(h) and m < 900: high = maxf(high, h.global_position.y); await get_tree().physics_frame; m += 1
	await ticks(60); expect(DumpGoo.now.holds(h.global_position), "and the pump shoots them into the peas", "%.1f s, up to %.1f m, now at %s" % [m / 120.0, high, h.global_position.snappedf(0.1)])
	var p := land.loose.all.filter(func(q: Prop) -> bool: return q.kind == "dookie" and not land.loose.out(q))[0] as Prop; var where := [Vector3(2.4, 3.3, -1.8), Vector3(1.2, 3.2, -1.5), Vector3(-0.3, 3.4, -2.2)]; p.global_position = t * where[0]; p.linear_velocity = Vector3.ZERO; p.sleeping = false; p.reset_physics_interpolation(); n = 0; while p.global_position.distance_to(land.works.spot("clarifier", 1).origin) > 13.0 and n < 2400: await get_tree().physics_frame; n += 1
	await ticks(120); expect(n < 2400 and DumpGoo.now.holds(p.global_position), "so does a poop", "%.1f s, now at %s" % [n / 120.0, p.global_position.snappedf(0.1)]); var got := 0
	for i in 6: p.global_position = t * where[i % 3]; p.linear_velocity = Vector3(0, -2, 0); p.angular_velocity = Vector3.ZERO; p.sleeping = false; p.reset_physics_interpolation(); if await until(func() -> bool: return DumpGoo.now.holds(p.global_position), 1500): got += 1
	expect(got >= 5, "again and again, from beside the screws as well", "%d of 6" % got)
	# both of them at once
	main.duo.start(); await ticks(30); main.duo.stay = true; var g := main.duo.guest; await place(h, t * Vector3(-2.4, 1.9, -1.2), PI); await place(g, t * Vector3(2.4, 1.9, -1.2), PI); await ticks(1500); expect(DumpGoo.now.holds(h.global_position) and DumpGoo.now.holds(g.global_position), "both players one after the other", "%s and %s" % [h.global_position.snappedf(0.1), g.global_position.snappedf(0.1)]); main.duo.stop(); await ticks(10)


## Every pet there is, all the way round, and none is ever lost, buried or left behind.
func _pets() -> void:
	var h := main.human; await place(h, Vector3(-409, 3.6, -190), 0.0); var ids := []
	for id: String in Data.pets:
		if id != "gnome" and not main.pets.has(id): main._bring(id, h.global_position + Vector3(1.0, 0, 1.0))
		if main.pets.has(id): ids.append(id); if not Save.state.pets.has(id): Save.state.pets.append(id)
	for id: String in ids: main.company(id, true)
	await ticks(60); say("company", ids); var far := {}; var low := {}; var where := {}
	var see := func() -> void:
		for id: String in ids:
			var p: Pet = main.pets[id]; var d := p.global_position.distance_to(h.global_position); if d > float(far.get(id, 0.0)): far[id] = d
			var g := maxf(main.world.terrain.height_at(p.global_position.x, p.global_position.z), main.world.surface(p.global_position) - 1.6); if p.global_position.y - g < float(low.get(id, 0.0)): low[id] = p.global_position.y - g; where[id] = p.global_position.snappedf(0.1)
	var run := func(q: Vector3, most: int) -> void:
		var n := 0
		while n < most:
			var d := q - h.global_position; d.y = 0.0; if d.length() < 1.0: break
			h.puppet = {"move": d.normalized(), "run": 1, "jump": 2 if h.state == Human.SWIM and n % 60 == 0 else 0}; await get_tree().physics_frame; n += 1; if n % 6 == 0: see.call()
	for q: Vector3 in [Vector3(-409, 0, -165), Vector3(-425, 0, -128), Vector3(-446, 0, -94), Vector3(-446, 0, -72), Vector3(-452, 0, -58), Vector3(-456, 0, -20), Vector3(-430, 0, -40), Vector3(-405, 0, -88), Vector3(-370, 0, -150), Vector3(-368, 0, -178)]: await run.call(q, 2400)
	still(h); await ticks(300); see.call(); var lost := ids.filter(func(i: String) -> bool: return main.pets[i].global_position.distance_to(h.global_position) > 9.0); expect(lost.is_empty() and far.values().max() < 32.0, "all pets come along, over roads, rubbish and goo", "furthest away %s; at the end %s" % [far.values().map(func(x: float) -> float: return snappedf(x, 0.1)), ids.map(func(i: String) -> float: return snappedf(main.pets[i].global_position.distance_to(h.global_position), 0.1))])
	expect(low.values().all(func(x: float) -> bool: return x > -0.5), "none of them is ever below the ground", "%s %s" % [low, where])
	# off the throne, and up on the screws, with the whole company
	var seat := land.works.spot("throne"); await place(h, seat * Vector3(0, 0.6, 2.2), 0.0); await ticks(120); land.toys.sit(h); var n := 0; while (land.toys.flying(h) or n < 20) and n < 1400: await get_tree().physics_frame; n += 1
	await ticks(420); see.call(); lost = ids.filter(func(i: String) -> bool: return main.pets[i].global_position.distance_to(h.global_position) > 14.0); expect(lost.is_empty(), "they are there again after the flight from the throne", "%s" % [ids.map(func(i: String) -> float: return snappedf(main.pets[i].global_position.distance_to(h.global_position), 0.1))])
	main.duo.start(); await ticks(30); main.duo.stay = true; main.duo.lend_pets(); await place(main.duo.guest, Vector3(-470, 5.2, -203), 0.0); await ticks(500); var g := main.duo.guest; lost = ids.filter(func(i: String) -> bool: return main.pets[i].global_position.distance_to(g.global_position) > 14.0); expect(lost.is_empty(), "lent to the second player, they float in the peas with them", "%s" % [ids.map(func(i: String) -> float: return snappedf(main.pets[i].global_position.distance_to(g.global_position), 0.1))]); main.duo.stop(); await ticks(10)


## Two of them, far apart in the same area, doing different things at once.
func _pair() -> void:
	var h := main.human; await place(h, Vector3(-446, 3.0, -81), 0.0); main.duo.start(); await ticks(120); var g := main.duo.guest; expect(g.global_position.distance_to(h.global_position) < 3.5 and g.state in [Human.SWIM, Human.WALK], "whoever joins while the other swims in the pond swims as well", "%.1f m away, state %d" % [g.global_position.distance_to(h.global_position), g.state])
	main.duo.stop(); await ticks(10); await place(h, Vector3(-466, 17.4, -150), 0.0); main.duo.start(); await ticks(120); g = main.duo.guest; expect(g.global_position.y > 15.0 and g.global_position.distance_to(h.global_position) < 3.0, "and on top of the eggs stands beside them", "%s and %s" % [h.global_position.snappedf(0.1), g.global_position.snappedf(0.1)])
	main.duo.stay = true; await place(h, Vector3(-316, 36.8, -47), 0.0); await place(g, Vector3(-506, 4.3, -204), 0.0); var a := h.global_position
	for k in 6: g.puppet = {"move": Vector3(0, 0, 1).rotated(Vector3.UP, k), "run": 1, "jump": 2}; await ticks(60)
	still(g); expect(h.global_position.distance_to(a) < 0.3, "one in a tank, one on the summit, 230 m apart: neither moves the other", "%.2f m" % h.global_position.distance_to(a))
	# the second one falls into the sea off the bridge: rescue goes to firm ground
	await place(g, Vector3(-400, 3.9, -268), 0.0); await ticks(130); for i in 200: g.puppet = {"move": Vector3(1, 0, 0), "run": 1, "jump": 2 if i % 50 == 5 else 0}; await get_tree().physics_frame
	still(g); await ticks(240); var wet := g.state == Human.SWIM; g.rescue(); await ticks(240); expect(wet and dry(g), "P2 goes over the bridge's railing, swims, and is set down on land again", "state then %s, now at %s" % [wet, g.global_position.snappedf(0.1)])
	# both at one board, both at one lever, at the same moment
	await place(h, Vector3(-414.4, 3.6, -155.4), -PI / 2.0); await place(g, Vector3(-414.4, 3.6, -157.4), -PI / 2.0); await press(h); await press(g); expect(land.jobs.doing(0) == "feed" and land.jobs.doing(1) == "feed", "both start the same job at the same board", "%s, %s" % [land.jobs.doing(0), land.jobs.doing(1)])
	land.toys.sit(h); await ticks(30); land.toys.sit(g); await ticks(900); expect(not land.toys.flying(h) and not land.toys.flying(g) and DumpGoo.now.holds(h.global_position) and DumpGoo.now.holds(g.global_position), "both fly off the throne, one after the other", "%s and %s" % [h.global_position.snappedf(0.1), g.global_position.snappedf(0.1)])
	# the second one leaves in the middle of a flight, and comes back
	land.toys.sit(g); await ticks(260); main.duo.stop(); await ticks(60); var none := main.duo.guest == null; main.duo.start(); await ticks(240); g = main.duo.guest; expect(none and g != null and g.state in [Human.WALK, Human.SWIM] and g.global_position.is_finite(), "leaving in the middle of a flight leaves nothing behind", "back at %s" % g.global_position.snappedf(0.1)); main.duo.stop(); await ticks(10)


## A game that was saved in an awkward place begins in a good one.
func _loads() -> void:
	var h := main.human
	for q: Array in [["in a tank", Vector3(-506, 3.2, -204)], ["in the basin", Vector3(-500, 3.2, -118)], ["at the bottom of the pond", Vector3(-446, 0.6, -84)], ["in a skip", land.works.spot("skip_blue").origin + Vector3.UP * 0.5], ["in the Muncher", land.works.spot("hopper").origin + Vector3.UP * 0.6], ["in a loo", land.works.spot("loo", 1).origin + Vector3.UP * 0.4], ["on an arm", land.life.arms[0].global_transform * Vector3(7.0, 1.6, 0)], ["inside a hill", Vector3(-316, 12.0, -52)], ["inside the eggs", Vector3(-461, 8.0, -146)], ["under the bridge", Vector3(-400, -2.6, -268)], ["on the screws", land.works.spot("headworks") * Vector3(0, 4.5, -4.5)], ["inside a heap", Vector3(-352, 3.3, -160)]]:
		var at: Vector3 = q[1]; h.put(h.way_out.good(at), 0.0); still(h); await ticks(200); var t := 0; var from := h.global_position; var gone := false
		while t < 3000 and not gone: h.puppet = {"move": Vector3(sin(t / 260.0), 0, cos(t / 260.0)), "run": 1, "jump": 2 if t % 50 == 0 else 1 if t % 50 < 20 else 0}; await get_tree().physics_frame; t += 1; gone = h.global_position.distance_to(from) > 9.0
		expect(gone and not under(h), "saved %s: gets away" % q[0], "begins at %s, away after %.0f s" % [from.snappedf(0.1), t / 120.0])
