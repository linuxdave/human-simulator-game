extends "res://tests/landfill/jobs.gd"
## The Log Flume, the castle of mattresses, the Poo-seum, the cinema and the twelve fridges, played with the ordinary controls. One and two players.
## -- --test-save [--only flume|two|castle|museum|fridges]
var fun: DumpFun
var flume: DumpFlume


func _ready() -> void:
	await boot("FUN"); land = main.landfill; fun = land.fun; flume = land.flume; var only := arg("--only", ""); await ticks(120)
	if only in ["", "flume"]: await _flume()
	if only in ["", "two"]: await _two()
	if only in ["", "castle"]: await _castle()
	if only in ["", "museum"]: await _museum()
	if only in ["", "fridges"]: await _fridges()
	done()


func egg(x: float, z: float, y := 13.6) -> Vector3: return land.works.spot("eggs") * Vector3(x, y, z)
func solid(h: Human) -> bool: return h.collision_mask & 5 == 5 and h.collision_layer & 2 == 2
func wet(h: Human) -> String: return land.goo.pool(h.global_position).get("id", "")


## Down to the end. steer: 0 lets go of everything, 1 goes for the ducks.
func ride(h: Human, steer := 0) -> Dictionary:
	var f: DumpFlume = h.slide; var n := 0; var most := 0.0; var fast := 0.0; var off := 0.0
	while h.state == Human.SLIDE and n < 3000:
		var lean := 0.0
		if steer: var next := flume.ducks.filter(func(q: Dictionary) -> bool: return q.away <= 0.0 and float(q.s) > f.s + 0.4); if next: lean = clampf((float(next[0].phi) - f.phi) * 3.0 - f.spin * 0.5, -1.0, 1.0)
		h.puppet = {"move": f._mix(f.side, f.s) * lean}; most = maxf(most, absf(f.phi)); fast = maxf(fast, f.v); off = maxf(off, (h.global_position - f._mix(f.line, f.s)).length()); await get_tree().physics_frame; n += 1
	still(h); return { "secs": n / 120.0, "ducks": f.got if f else -1, "wall": rad_to_deg(most), "fast": fast, "off": off }


func _flume() -> void:
	var h := main.human; var ex := land.works.spot("express"); await place(h, ex * Vector3(0, 0.4, 2.0), ex.basis.get_euler().y + PI); var said := await press(h); expect(land.toys.flying(h), "one sits down on the express loo", said); var top := 0.0; var n := 0
	while n < 900 and land.toys.flying(h): top = maxf(top, h.global_position.y); await get_tree().physics_frame; n += 1
	await ticks(90); expect(h.is_on_floor() and absf(h.global_position.y - egg(0, 0).y) < 0.5 and absf((land.works.spot("eggs").affine_inverse() * h.global_position).x) < 0.75, "and is on the way over the eggs a moment later", "%.1f s, up to %.1f m, stands at %s (deck %.2f)" % [n / 120.0, top, h.global_position.snapped(Vector3.ONE * 0.01), egg(0, 0).y])
	var ok := await to(h, egg(0, 8.1), 0.4) and await to(h, egg(2.6, 8.1), 0.4, 600); h.puppet = {"move": (egg(6, 8.1) - egg(2.6, 8.1)).normalized()}; ok = ok and await until(func() -> bool: return h.state == Human.SLIDE, 400); expect(ok and h.slide == flume, "walks along it and in through the seat, and sits in the flume", h.global_position.snapped(Vector3.ONE * 0.1))
	var r := await ride(h); expect(r.secs > 5.0 and r.secs < 14.0 and r.off < 1.31, "down it goes", r); await ticks(140); expect(wet(h) == "foam" and h.slide == null and solid(h), "and into the foam", "%s, state %d, mask %d" % [h.global_position.snapped(Vector3.ONE * 0.1), h.state, h.collision_mask])
	# somebody who is good at it
	await place(h, egg(2.4, 8.1, 13.7)); h.puppet = {"move": (egg(6, 8.1) - egg(2.6, 8.1)).normalized(), "run": 1}; await until(func() -> bool: return h.state == Human.SLIDE, 400); r = await ride(h, 1); expect(r.ducks >= 9, "steering for them gets the ducks", r); await ticks(140); expect(wet(h) == "foam", "again into the foam", h.global_position.snapped(Vector3.ONE * 0.1))
	expect(flume.ducks.all(func(q: Dictionary) -> bool: return q.away < 4.01), "the ducks come back"); await ticks(600); expect(flume.ducks.all(func(q: Dictionary) -> bool: return q.away <= 0.0 and q.node.visible and (q.node as Node3D).transform.origin.distance_to((q.home as Transform3D).origin) < 0.02), "every one of them, and where it was")
	# out of the sky into the middle of it
	for i: int in [12, 40, 66, 92]:
		h.put(flume.line[i] + Vector3.UP * 3.2); still(h); ok = await until(func() -> bool: return h.state == Human.SLIDE, 300); var at_ := h.global_position; r = await ride(h); await ticks(150); expect(ok and wet(h) == "foam" and solid(h), "falling into it at %d m rides along" % i, "from %s, %.1f s, ends at %s in '%s'" % [at_.snapped(Vector3.ONE * 0.1), r.secs, h.global_position.snapped(Vector3.ONE * 0.1), wet(h)])
	# called back in the middle
	await place(h, egg(1.6, 8.1, 13.7)); h.puppet = {"move": (egg(6, 8.1) - egg(2.6, 8.1)).normalized()}; await until(func() -> bool: return h.state == Human.SLIDE, 500); still(h); await ticks(300); var where := h.global_position; h.rescue(); await ticks(4); expect(h.slide != flume or flume.s < 3.0, "a rescue in the middle of it puts one back at the start", "from %s to %s, state %d" % [where.snapped(Vector3.ONE * 0.1), h.global_position.snapped(Vector3.ONE * 0.1), h.state]); await until(func() -> bool: return h.state != Human.SLIDE, 2400); await ticks(200); expect(solid(h) and h.slide == null, "and nothing is left behind", "state %d, mask %d" % [h.state, h.collision_mask])
	# under it and beside it nobody is drawn in
	var bad := 0
	for i in range(6, 100, 7): var p := flume.line[i]; for o: float in [-2.2, 0.0, 2.2]: var q := p + flume.side[i] * o; q.y = main._floor(q.x, q.z).y; if q.y < p.y - 2.5: h.put(q + Vector3.UP * 0.3); await ticks(4); bad += 1 if h.state == Human.SLIDE else 0
	expect(bad == 0, "nobody below it is drawn in", "%d" % bad)


func _two() -> void:
	main.duo.start(); await ticks(30); main.duo.stay = true; var h := main.human; var g := main.duo.guest; var way := (egg(6, 8.1) - egg(2.6, 8.1)).normalized(); await place(h, egg(2.9, 8.1, 13.7)); await place(g, egg(1.2, 8.1, 13.7)); await ticks(20)
	h.puppet = {"move": way, "run": 1}; await ticks(50); g.puppet = {"move": way, "run": 1}; var both := await until(func() -> bool: return h.state == Human.SLIDE and g.state == Human.SLIDE, 400); expect(both and h.slide != g.slide, "both of them at once, each on their own trousers", "%s, %s" % [h.slide, g.slide]); still(h); still(g); var near := INF; var n := 0
	while (h.state == Human.SLIDE or g.state == Human.SLIDE) and n < 3000: near = minf(near, h.global_position.distance_to(g.global_position)); await get_tree().physics_frame; n += 1
	await ticks(160); expect(wet(h) == "foam" and wet(g) == "foam", "and both end in the foam", "%.1f s, %d and %d ducks" % [n / 120.0, flume.got, flume.second.got])
	for id: String in Data.pets: if id != "gnome" and not main.pets.has(id): main._bring(id, h.global_position + Vector3(1.0, 0, 1.0))
	await place(h, egg(2.4, 8.1, 13.7)); await ticks(200); h.puppet = {"move": way}; await until(func() -> bool: return h.state == Human.SLIDE, 500); still(h); var far := 0.0; while h.state == Human.SLIDE: await get_tree().physics_frame; far = main.pets.keys().filter(func(id: String) -> bool: return id != "gnome").reduce(func(m: float, id: String) -> float: return maxf(m, main.pets[id].global_position.distance_to(h.global_position)), far)
	await ticks(400); var left := main.pets.keys().filter(func(id: String) -> bool: return id != "gnome").map(func(id: String) -> Pet: return main.pets[id]).filter(func(p: Pet) -> bool: return not p.global_position.is_finite() or p.global_position.distance_to(h.global_position) > 27.0 or p.global_position.y < 0.0).map(func(p: Pet) -> String: return "%s at %s" % [p.name, p.global_position.snapped(Vector3.ONE)]); expect(left.is_empty(), "all the pets come along", "%d pets, at most %.1f m away on the way; left: %s" % [main.pets.size(), far, left])
	# the second one far away: the game fetches it, and then it has to be this slide and not the one in the drains
	main.duo.stay = false; main.duo.apart = false; await place(g, Vector3(-316.0, 4.0, 60.0)); await place(h, egg(2.4, 8.1, 13.7)); main.duo.apart = false; main.duo.stay = false; h.puppet = {"move": way}; await until(func() -> bool: return h.state == Human.SLIDE, 500); still(h); await ticks(60); main.duo.beside(); await ticks(30); expect(g.state == Human.SLIDE and g.slide is DumpFlume, "whoever is fetched on the way down sits in the same flume", "%s at %s, first at %s" % [g.slide, g.global_position.snapped(Vector3.ONE), h.global_position.snapped(Vector3.ONE)])
	await until(func() -> bool: return h.state != Human.SLIDE and g.state != Human.SLIDE, 3000); await ticks(200); expect(wet(h) == "foam" and wet(g) == "foam", "and ends where the first one does", "%s, %s" % [h.global_position.snapped(Vector3.ONE), g.global_position.snapped(Vector3.ONE)])
	# one at the museum while the other one pushes the fridges
	main.duo.stay = true; await place(g, fun.plinth(5, 3.4, 0.4)); await place(h, Vector3(-374.6, 3.6, 41.4), PI / 2.0); main.duo.stay = true; var a := await press(g); var b := await press(h); expect(fun._tasted[1].has("unicorn") and not fun._tasted[0].has("unicorn") and fun._who == h, "each does something of their own", "%s; %s" % [a, b])


func _castle() -> void:
	var h := main.human; var t := land.works.spot("pile_beds"); await place(h, t * Vector3(-0.6, 0.3, 5.6), t.basis.get_euler().y + PI); var up := 0.0; var high := 0.0; var n := 0; var marks := [t * Vector3(-0.6, 0, 2.2), t * Vector3(-0.6, 0, 0.0), t * Vector3(0.6, 0, -2.2), t * Vector3(1.7, 0, -2.2)]; var k := 0
	while n < 2600:
		var aim: Vector3 = marks[k]; var d := (aim - h.global_position) * Vector3(1, 0, 1); if d.length() < 0.6 and k < 3 and h.is_on_floor(): k += 1
		h.puppet = {"move": d.limit_length(1.0), "jump": 2 if h.is_on_floor() and d.length() < 2.6 else 0}; up = maxf(up, h.velocity.y); high = maxf(high, h.global_position.y - t.origin.y); await get_tree().physics_frame; n += 1
	still(h); expect(up > 9.0 and high > 4.0, "the castle throws one up", "%.1f m/s, %.1f m; says %.1f" % [up, high, fun._best[0]]); expect(absf(float(fun._best[0]) - high) < 0.6, "and knows how high it was", fun._best)
	n = 0; while n < 1500 and not (h.is_on_floor() and h.global_position.distance_to(t.origin) > 7.0): h.puppet = {"move": (t.basis * Vector3(0.2, 0, 1)).normalized(), "run": 1}; await get_tree().physics_frame; n += 1
	still(h); expect(n < 1500, "one gets off again", "%.1f s" % (n / 120.0))
	# the cinema
	var c := land.works.spot("pile_cinema"); await place(h, c * Vector3(0.0, 0.3, 1.9), c.basis.get_euler().y + PI); var said := await press(h); expect(fun._on, "one switches the film on", said); await ticks(300); expect(fun._lamp.light_energy > 1.0, "it shines", "%.2f" % fun._lamp.light_energy); await ticks(700); expect(not fun._on and not fun._lamp.visible, "and is over soon")


func _museum() -> void:
	var h := main.human
	for i in DumpFun.WHO.size():
		await place(h, fun.plinth(i, 3.35, 0.4), land.works.spot("museum").basis.get_euler().y + PI - deg_to_rad((i - 3) * 33.0)); var had: int = fun._tasted[0].size(); var said: String
		if i % 2: said = await press(h)
		else:
			var at := fun.plinth(i, 5.3, 1.30); h.puppet = {"aim": at}; await ticks(10); h.puppet = {"aim": at, "tongue": 2}; await ticks(3); var n := 0
			while fun._tasted[0].size() == had and n < 90: h.puppet = {"aim": at, "tongue": 1}; await get_tree().physics_frame; n += 1
			said = "tongue"
		still(h); expect(fun._tasted[0].size() == had + 1 and fun._tasted[0].has(DumpFun.WHO[i]), "%s has been tasted" % DumpFun.WHO[i], said); await ticks(90)
	await ticks(420); expect(fun._tasted[0].is_empty(), "seven of seven make a professor"); expect(h.is_on_floor() and h.global_position.distance_to(fun.plinth(6)) < 14.0, "and the dragon has thrown one back", h.global_position.snapped(Vector3.ONE * 0.1))


func _fridges() -> void:
	var h := main.human; var b0: RigidBody3D = fun.fridges[0].body; var way := b0.global_basis.x; expect(fun.fridges.size() == 12 and fun.fridges.all(func(q: Dictionary) -> bool: return (q.body as RigidBody3D).global_position.distance_to((q.home as Transform3D).origin) < 0.06 and (q.body as RigidBody3D).global_basis.y.y > 0.999), "twelve fridges stand in a row and wait")
	await place(h, b0.global_position - way * 1.9, atan2(way.x, way.z)); var said := await press(h); var n := 0; while fun._down < 12 and n < 2400: await get_tree().physics_frame; n += 1
	expect(fun._down == 12, "one push and all of them go", "%s, %d down after %.1f s" % [said, fun._down, n / 120.0]); await to(h, b0.global_position - way * 9.0); n = 0; while (fun._down > 0 or fun._rising) and n < 3600: await get_tree().physics_frame; n += 1
	await ticks(240); expect(fun._down == 0 and fun.fridges.all(func(q: Dictionary) -> bool: return (q.body as RigidBody3D).global_position.distance_to((q.home as Transform3D).origin) < 0.06 and (q.body as RigidBody3D).global_basis.y.y > 0.999), "and all of them get up again", "after %.1f s" % (n / 120.0))
	# without the button: simply run into it
	await place(h, b0.global_position - way * 5.0, atan2(way.x, way.z)); n = 0; while fun._down < 2 and n < 700: h.puppet = {"move": way, "run": 1}; await get_tree().physics_frame; n += 1
	still(h); await until(func() -> bool: return fun._down == 12, 2400); expect(fun._down == 12, "running into the first one does it too", "%d" % fun._down)
	# between two of them when it comes
	await to(h, b0.global_position - way * 9.0); await until(func() -> bool: return fun._down == 0 and not fun._rising, 4000); var a: Vector3 = (fun.fridges[5].home as Transform3D).origin; var c: Vector3 = (fun.fridges[6].home as Transform3D).origin; await place(h, (a + c) * 0.5 - Vector3.UP * 0.9); fun.push(h); await ticks(1500); var at := h.global_position; n = 0
	while n < 1500 and h.global_position.distance_to(at) < 6.0: h.puppet = {"move": Vector3(0.3, 0, 1).normalized(), "run": 1, "jump": 2 if n % 90 == 0 else 0}; await get_tree().physics_frame; n += 1
	still(h); expect(n < 1500 and h.global_position.y > 2.5, "whoever stands between them gets out", "%d down, %.1f s, at %s" % [fun._down, n / 120.0, h.global_position.snapped(Vector3.ONE * 0.1)])
