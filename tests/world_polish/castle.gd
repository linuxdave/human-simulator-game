extends "res://tests/world_polish/cave_walk.gd"
## The castle on the hill: up the trail into the courtyard and down again with the ordinary movement code. Both players at once in opposite directions with pets, then on the scooter;
## and off the walls and the crag in every direction, on foot, to see that one always comes down on open ground.
const Castle := preload("res://tools/castle_hill.gd")
func _ready() -> void:
	await boot("CASTLE"); var p := main.human; var up: Array = [Vector3(6, 0, 146)] + Castle.PATH.map(func(a: Array) -> Vector3: return Vector3(a[0], 0, a[1])) + [Vector3(-8.0, 0, 169.0)]; var down := up.duplicate(); down.reverse(); var yard: Vector3 = main._on_ground(-8.0, 169.0)
	for id: String in ["gnome"] + Data.pets.keys().filter(func(k: String) -> bool: return k != "gnome").slice(0, 3):
		if not main.pets.has(id) and Data.pets.has(id): main._bring(id, p.global_position)
		if main.pets.has(id): main._joined(id); main.company(id, true)
	main.duo.start(); await ticks(20); var g := main.duo.guest; p.put(main._on_ground(up[0].x, up[0].z) + Vector3.UP * 0.2, 0.0); g.put(yard + Vector3.UP * 0.3, 0.0); still(p); still(g); await ticks(60); expect(g.is_on_floor() and yard.y > 59.0, "one can stand in the courtyard", "at %s" % g.global_position.snappedf(0.1))
	var took := {}; var gap := [0.0]
	var one := func() -> void: took["P1 up"] = await go(p, up); await ticks(120); gap[0] = Save.state.company.map(func(id: String) -> float: return main.pets[id].global_position.distance_to(p.global_position)).max(); took["P1 down"] = await go(p, down)
	var two := func() -> void: took["P2 down"] = await go(g, down, true); await ticks(30); took["P2 up"] = await go(g, up, true)
	one.call(); two.call(); await until(func() -> bool: return took.size() == 4, 14000)
	say("times", took); expect(took.size() == 4 and took.values().all(func(t: float) -> bool: return t > 0.0), "both players walk the trail in both directions, without a jump", took); expect(gap[0] < 14.0, "the pets come along into the courtyard", "%d pets, the last one %.1f m away" % [Save.state.company.size(), gap[0]])
	main.duo.stop(); await ticks(30)
	var s := Scooter.park(main._on_ground(up[0].x, up[0].z) + Vector3.UP * 0.05, 0.0); main.world.props.add_child(s); await ticks(60); await place(p, s.global_position + Vector3(0.9, 0.3, 0)); s.mount(p); await ticks(30); var a := await go(p, up.slice(1)); expect(a > 0.0 and p.scooter == s, "the scooter climbs into the courtyard", "%.1f s, at %s" % [a, p.global_position.snappedf(0.1)])
	var b := await go(p, down.slice(1)); expect(b > 0.0 and p.scooter == s, "and rolls down again", "%.1f s, at %s" % [b, p.global_position.snappedf(0.1)]); s.dismount(p) if s.has_method("dismount") else p.put(p.global_position); await ticks(30)
	# off the walls in every direction
	var bad := []; var n := 0; var tops := [yard, Vector3(2.0, 67.5, 170.5), Vector3(-9.6, 64.4, 162.0), Vector3(-3.0, 65.8, 169.5)]
	for top: Vector3 in tops:
		for k in 8:
			p.put(top + Vector3.UP * 0.5, 0.0); still(p); await ticks(20); var way := Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)); p.puppet = {"move": way, "run": 1, "jump": 0}; n += 1
			for i in 60 * 9: p.puppet = {"move": way, "run": 1, "jump": 2 if i % 130 == 40 else 1 if i % 130 < 60 and i % 130 > 40 else 0}; await get_tree().physics_frame; await get_tree().physics_frame
			still(p); await ticks(100); var q := p.global_position; var floor_: float = main.world.terrain.height_at(q.x, q.z)
			if q.y < floor_ - 0.4 or not (p.is_on_floor() or p.state == Human.SWIM): bad.append("%s from %s way %d, ground %.1f, state %d" % [q.snappedf(0.1), top.snappedf(0.1), k, floor_, p.state])
	expect(bad.is_empty(), "off the walls in every direction one lands on open ground", "%d leaps, %s" % [n, bad]); done()
