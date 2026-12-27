extends "res://tests/v20_review/base.gd"
## The cave on the headland coast, walked by the real Human with the ordinary movement code: out of the sea, through the rock, along the ledge and up to the lawn, and back.
## --mode walk (both players at once, in opposite directions, with pets) | scooter | camera
const Dig := preload("res://tools/dig_caves.gd")
var inside := 0
func v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func points() -> Array: return Dig.CAVES[0].walk.map(func(a: Array) -> Vector3: return v(a))
## How much rock there is overhead, straight up; 0 under the open sky.
func roof(p: Vector3) -> float: var r := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.4, p + Vector3.UP * 30.0, 1)); return 0.0 if r.is_empty() else r.position.y - p.y
## How far a place lies outside the walls of the walk.
func off_walk(p: Vector3) -> float:
	var w: Array = Dig.CAVES[0].walk; var best := 1e9
	for i in w.size() - 1:
		var a := Vector2(w[i][0], w[i][2]); var b := Vector2(w[i + 1][0], w[i + 1][2]); var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b); var t := q.distance_to(a) / a.distance_to(b)
		best = minf(best, maxf(Vector2(p.x, p.z).distance_to(q) - lerpf(w[i][3], w[i + 1][3], t), p.y - lerpf(w[i][1] + w[i][4], w[i + 1][1] + w[i + 1][4], t)))
	return best
func clear(a: Vector3, b: Vector3) -> bool: return main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()
## Along some points with nothing but the stick. Seconds it took, or -1.
func go(h: Human, way: Array, run := false, limit := 40.0) -> float:
	var t := 0
	for p: Vector3 in way:
		while true:
			var d := p - h.global_position; d.y = 0.0; if d.length() < (1.9 if h.scooter else 0.8): break
			var riding := h.scooter != null; var speed := h.velocity; h.puppet = {"move": d.normalized() * (0.55 if h.scooter and not run else 1.0), "run": 1 if run else 0}; await get_tree().physics_frame; t += 1
			if riding and h.scooter == null: say("FELL OFF", "at %s, %s m/s, then %s; ground %.2f" % [h.global_position.snappedf(0.01), speed.snappedf(0.1), h.velocity.snappedf(0.1), main.world.terrain.height_at(h.global_position.x, h.global_position.z)])
			if t > limit * 120.0: still(h); say("STUCK", "at %s on the way to %s, on the floor %s, wall %s, ground %.2f" % [h.global_position.snappedf(0.01), p.snappedf(0.1), h.is_on_floor(), h.get_wall_normal().snappedf(0.01) if h.is_on_wall() else "none", main.world.terrain.height_at(h.global_position.x, h.global_position.z)]); return -1.0
	still(h); return t / 120.0
func _ready() -> void:
	await boot("CAVE"); var mode := arg("--mode", "walk"); var p := main.human; var cave := points(); var path: Array = Dig.CAVES[0].path.map(func(a: Array) -> Vector3: return Vector3(a[0], 0, a[1])); var up: Array = cave + path.slice(1); var down := up.duplicate(); down.reverse()
	if mode == "walk":
		for id: String in ["gnome"] + Data.pets.keys().filter(func(k: String) -> bool: return k != "gnome").slice(0, 3):
			if not main.pets.has(id) and Data.pets.has(id): main._bring(id, p.global_position)
			if main.pets.has(id): main._joined(id); main.company(id, true)
		main.duo.start(); await ticks(20); var g := main.duo.guest; p.put(Vector3(152.5, -3.4, 97.2), -PI / 2.0); g.put(main._on_ground(path[-1].x, path[-1].z) + Vector3.UP * 0.3, 0.0); still(p); still(g); await ticks(120); say("start", "P1 %s swims %s, P2 %s" % [p.global_position.snappedf(0.1), p.state == Human.SWIM, g.global_position.snappedf(0.1)])
		var took := {}; var watch := [true]; var worst := {"gap": 0.0, "hidden": 0, "through": 0, "low": 99.0}; var hidden := {}
		var one := func() -> void: took["P1 up"] = await go(p, up); await ticks(30); took["P1 down"] = await go(p, down)
		var two := func() -> void: took["P2 down"] = await go(g, down, true); await ticks(30); took["P2 up"] = await go(g, up, true)
		one.call(); two.call()
		while took.size() < 4 and watch[0]:
			await get_tree().physics_frame
			for h: Human in [p, g]:
				var r := roof(h.global_position); if r > 0.0 and h.global_position.z < 112.0 and h.global_position.x > 129.0: inside += 1; worst.low = minf(worst.low, r)
			for id: String in Save.state.company:
				var t: Pet = main.pets[id]; if t._carried() or p.state == Human.SWIM: continue
				worst.gap = maxf(worst.gap, t.global_position.distance_to(p.global_position)); var seen := clear(t.global_position + Vector3.UP * 0.5, p.global_position + Vector3.UP * 1.0); hidden[id] = 0 if seen else int(hidden.get(id, 0)) + 1; worst.hidden = maxi(worst.hidden, hidden[id])
			if Engine.get_physics_frames() % 12000 == 0: watch[0] = false
		say("times", took); expect(took.values().all(func(t: float) -> bool: return t > 0.0) and took.size() == 4, "both players walk through in both directions, without a jump", took)
		expect(worst.low > 2.2, "room overhead", "lowest roof %.2f m over their feet, %d ticks under it" % [worst.low, inside]); expect(worst.gap < 27.0, "pets keep up", "%d pets, never more than %.1f m behind" % [Save.state.company.size(), worst.gap]); expect(worst.hidden < 240, "pets do not end up in the rock", "longest out of sight of P1: %.1f s" % (worst.hidden / 120.0))
	elif mode == "scooter":
		var s := Scooter.park(main._on_ground(path[-2].x, path[-2].z) + Vector3.UP * 0.05, 0.0); main.world.props.add_child(s); await ticks(60); await place(p, s.global_position + Vector3(0.9, 0.3, 0)); s.mount(p); await ticks(30); expect(p.scooter == s, "on the scooter")
		var way: Array = [cave[1].lerp(cave[2], 0.5)] + cave.slice(2) + path.slice(1, -2); way.reverse(); var a := await go(p, way); expect(a > 0.0 and p.scooter == s, "scooter down through the cave to the water", "%.1f s, at %s, state %d, scooter at %s" % [a, p.global_position.snappedf(0.1), p.state, s.global_position.snappedf(0.1)])
		var back := way.duplicate(); back.reverse(); var b := await go(p, back); expect(b > 0.0 and p.scooter == s, "scooter turns round in the mouth and rides up again", "%.1f s, at %s" % [b, p.global_position.snappedf(0.1)])
		var fast: Array = [cave[1].lerp(cave[2], 0.5)] + cave.slice(2); fast.reverse(); await go(p, [fast[0]]); var f := await go(p, fast, true); expect(f > 0.0 and p.scooter == s, "and down through the cave again at full speed", "%.1f s, best %.1f m/s, crashes %d" % [f, s.best, int(Save.state.stats.get("crashes", 0))])
	else:
		# the camera of the walker: never on the far side of the rock, never above the hill, and never pressed against the back of the head for long
		p.put(cave[1] + Vector3.UP * 0.4, -PI / 2.0); await ticks(60); var n := 0; var bad := 0; var outside := 0; var near := 0; var close := 0; var worst := 0
		for way: Array in [cave.slice(2), cave.slice(1, 7)]:
			if way[0] == cave[1]: way.reverse()
			for q: Vector3 in way:
				for i in 900:
					var d := q - p.global_position; d.y = 0.0; if d.length() < 0.8: break
					p.puppet = {"move": d.normalized()}; await get_tree().physics_frame; await get_tree().process_frame; n += 1; var c := main.camera.cam.global_position; var head := p.global_position + Vector3.UP * 1.4
					if n < 4: continue		# it has only just been put there
					if not clear(head, c): bad += 1
					if roof(p.global_position) > 0.0 and off_walk(c) > 0.6: outside += 1; say("outside", "player %s camera %s, %.2f m" % [p.global_position.snappedf(0.1), c.snappedf(0.1), off_walk(c)])
					close = close + 1 if c.distance_to(head) < 0.9 else 0; worst = maxi(worst, close); near += 1 if c.distance_to(head) < 0.9 else 0
		expect(bad <= n / 100, "nothing between the camera and the player", "%d of %d pictures" % [bad, n]); expect(outside == 0, "the camera stays in the cave", "%d pictures from outside" % outside); expect(worst < 60, "and at a distance", "%d pictures closer than 0.9 m, at most %d in a row" % [near, worst])
	done()
