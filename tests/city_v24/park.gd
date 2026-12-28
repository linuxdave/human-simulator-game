extends "res://tests/city_v24/base.gd"
## Central Snack on foot: along every one of its paths, from between its hills, trees and benches to the nearest of them, out of the pond on every side, and back to the ground after a fall, for people and pets. And its walkers have their feet on the ground.
var park := DressPark.plan()


func _init() -> void: tag = "CITY_PARK"
func every() -> String: return "paths,wild,pond,people,fall"
func _high(p: Vector3) -> float: return DressPark.height(p.x, p.z)
func _line(w: Dictionary) -> Array: var out: Array = w.line.map(func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2])); return out + ([out[0]] if w.closed else [])


func part_paths() -> void:
	main.duo.start(); await ticks(10); var p := main.human; var g := main.duo.guest; var pet: Pet = main.pets["gnome"]; pet.join(); var ways: Array = park.ways.duplicate(); ways.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.line.size() > b.line.size())
	var bad_ := []; var off := [0.0, null]; var low := [0.0, null]; var metres := 0.0
	var look := func(h: Human) -> void:
		if h.is_on_floor() and not _on_bow(h.global_position): var d := h.global_position.y - _high(h.global_position); if absf(d) > absf(off[0]): off[0] = d; off[1] = Town.round_(h.global_position)
		if h == p and pet._t >= 1.0 and not _on_bow(pet.global_position): var at := pet.global_position; var f := Town.floor_at(main.get_world_3d().direct_space_state, at, 0.4, 2.0); var e: float = at.y - (f.position.y if not f.is_empty() and f.position.y > _high(at) else _high(at)); if absf(e) > absf(low[0]): low[0] = e; low[1] = Town.round_(at)		# it likes to hop on to a bench, too
	for i in range(0, ways.size(), 2):
		var a := _line(ways[i]); var b := _line(ways[mini(i + 1, ways.size() - 1)]); await place(p, a[0] + Vector3.UP * 0.5); await place(g, b[0] + Vector3.UP * 0.5); await ticks(60); var r := await stroll({p: a, g: b}, 0.9, look); metres += _long(a) + _long(b)
		if r[p].stuck != "": bad_.append("%s: %s" % [ways[i].name, r[p].stuck])
		if r[g].stuck != "": bad_.append("%s: %s" % [ways[mini(i + 1, ways.size() - 1)].name, r[g].stuck])
	check(bad_.is_empty(), "every one of the %d paths can be walked from one end to the other, %.0f m" % [ways.size(), metres], bad_); check(absf(off[0]) < 0.35, "with one's feet on the ground, uphill and down", "%.2f m off at %s" % [off[0], off[1]]); check(absf(low[0]) < 0.45, "and the gnome's as well", "%.2f m off at %s" % [low[0], low[1]]); main.duo.stop()


## Over the pond the bridge is the ground.
func _on_bow(p: Vector3) -> bool: var b: Array = park.bridge; var a := Vector2(b[0][0], b[0][2]); var c := Vector2(b[1][0], b[1][2]); var d := (c - a).normalized(); return Town.flat(p).distance_to(Geometry2D.get_closest_point_to_segment(Town.flat(p), a - d, c + d)) < 2.0


## From anywhere between the paths to the nearest path, round whatever stands there: straight on, and when that does not work a little to the side, as anybody would do it.
func part_wild() -> void:
	var p := main.human; var rng := RandomNumberGenerator.new(); rng.seed = 24; var space := main.get_world_3d().direct_space_state; var bad_ := []; var spots := []; var nodes := PackedVector3Array(); for w: Dictionary in park.ways: if w.kind != "wood": for q: Array in w.line: nodes.append(Vector3(q[0], q[1], q[2]))
	while spots.size() < 60:
		var q := Vector3(rng.randf_range(-625.0, -370.0), 0, rng.randf_range(-608.0, -492.0)); if DressPark.inside(q.x, q.z) < 2.0 or DressPark.water(q.x, q.z) > -0.5: continue
		q.y = _high(q); var f := Town.floor_at(space, q, 3.0, 3.0); if f.is_empty() or absf(f.position.y - q.y) > 0.3 or not Town.fits(space, f.position, 0.26): continue
		spots.append(q)
	var began := Engine.get_physics_frames()
	for q: Vector3 in spots:
		var to := nodes[0]; for v in nodes: if v.distance_squared_to(q) < to.distance_squared_to(q): to = v
		p.put(q + Vector3.UP * 0.3); still(p); await ticks(24); var turn := 0.0; var was := p.global_position; var there := false
		for n in 2400:
			var d := to - p.global_position; d.y = 0.0; if d.length() < 1.2: there = true; break
			if n % 60 == 59: turn = ([0.9, -0.9, 1.6, -1.6, 2.4][(n / 60) % 5] if p.global_position.distance_to(was) < 0.6 else turn * 0.4); was = p.global_position
			p.puppet = {"move": d.normalized().rotated(Vector3.UP, turn), "run": 1}; await get_tree().physics_frame
		if not there: bad_.append("from %s to %s: at %s, state %d" % [Town.round_(q), Town.round_(to), Town.round_(p.global_position), p.state])
	still(p); check(bad_.is_empty(), "from %d places on the hills and between the trees one gets to the nearest path, in %.0f s on the average" % [spots.size(), (Engine.get_physics_frames() - began) / 120.0 / spots.size()], bad_)


## Into the pond at its deepest, and out of it in every direction; and from places all along its edge.
func part_pond() -> void:
	var p := main.human; var bad_ := []; var deep := Vector3(-501.0, 0, -560.0); var best := 0.0; var states := {}; var n := 0; var wet := []
	for x in range(-560, -440, 2):
		for z in range(-600, -520, 2): var d := DressPark.water(x, z); if d > best: best = d; deep = Vector3(x, 0, z)
	var from := []; for i in 12: from.append([deep, TAU * i / 12.0, 70.0])
	for q: Array in park.shore:
		if n % 8 == 0: var a := Vector3(q[0], 0, q[1]); var g := Vector2(DressPark.water(a.x + 1.0, a.z) - DressPark.water(a.x - 1.0, a.z), DressPark.water(a.x, a.z + 1.0) - DressPark.water(a.x, a.z - 1.0)); if g.length() > 0.001: g = g.normalized(); from.append([a + Vector3(g.x, 0, g.y) * 3.0, atan2(-g.x, -g.y), 12.0])
		n += 1
	for f: Array in from:
		var at: Vector3 = f[0]; if DressPark.water(at.x, at.z) <= 0.05: continue
		p.put(Vector3(at.x, DressPark.plan().water + 0.6, at.z)); still(p); await ticks(90); states[p.state] = int(states.get(p.state, 0)) + 1; wet.append(snappedf(p.global_position.y - _high(p.global_position), 0.01)); var way := Vector3(sin(f[1]), 0, cos(f[1])); var start := p.global_position; var out := false; var turn := 0.0; var was := start
		for k in 3600:
			if DressPark.water(p.global_position.x, p.global_position.z) < -0.25 and p.is_on_floor() and p.state == Human.WALK: out = true; break
			if k % 60 == 59: turn = ([0.7, -0.7, 1.3, -1.3][(k / 60) % 4] if p.global_position.distance_to(was) < 0.4 else turn * 0.4); was = p.global_position
			p.puppet = {"move": way.rotated(Vector3.UP, turn)}; await get_tree().physics_frame
		still(p); if not out or absf(p.global_position.y - _high(p.global_position)) > 0.4: bad_.append("from %s towards %d°: at %s, state %d" % [Town.round_(start), roundi(rad_to_deg(f[1])), Town.round_(p.global_position), p.state])
	check(bad_.is_empty(), "out of the pond on every side: %d ways, twelve of them from its deepest place (%.2f m)" % [from.size(), best], bad_); check(wet.all(func(y: float) -> bool: return absf(y) < 0.15), "whoever stands in it stands on its bed, up to the knees in water", "standing %.2f to %.2f m over the bed, states %s" % [wet.min(), wet.max(), states])


func part_people() -> void:
	var c := main.muse_city.people; var p := main.human; var space := main.get_world_3d().direct_space_state; var seen := {}; var off := []; var wet := []; var through := []; var many := []
	for at: Vector3 in [Vector3(-540.0, 6.0, -540.0), Vector3(-430.0, 6.0, -560.0)]:
		await place(p, Vector3(at.x, _high(at) + 0.5, at.z)); await ticks(400)
		for n in 300:
			await ticks(12); var here := 0
			for q: MuseCitizen in c.people:
				if q.lost or DressPark.inside(q.global_position.x, q.global_position.z) < 0.6 or q.state in [Person.FLY, Person.DODGE]: continue
				here += 1; seen[q.title] = true; var f := q.global_position; var g := Town.floor_at(space, f, 0.8, 1.5); var y: float = f.y - (g.position.y if not g.is_empty() else _high(f)); if absf(y) > 0.2 and off.size() < 8 and q.state != Person.SIT and q._slide <= 0.0: off.append([q.title, snappedf(y, 0.01), Town.round_(f), q.state])
				if DressPark.water(f.x, f.z) > 0.02 and wet.size() < 8: wet.append([q.title, Town.round_(f)])
			many.append(here)
	check(seen.size() > 10 and many.max() >= 8, "people walk in the park", "%d different ones, up to %d at a time" % [seen.size(), many.max()]); check(off.is_empty(), "with their feet on its hills and floors", off); check(wet.is_empty() and through.is_empty(), "and none of them through the pond", wet)


## The nearest place on a path, and what there is under somebody's feet, whatever it is.
func _path_near(p: Vector3) -> Vector3:
	var best := Vector3.INF; for w: Dictionary in park.ways: for q: Array in w.line: var v := Vector3(q[0], q[1], q[2]); if best == Vector3.INF or Town.flat(v).distance_to(Town.flat(p)) < Town.flat(best).distance_to(Town.flat(p)): best = v
	return best
func _floor_under(p: Vector3) -> float: var g := Town.floor_at(main.get_world_3d().direct_space_state, p, 0.8, 6.0); return g.position.y if not g.is_empty() else -INF


## Whoever gets under the ground or falls from high up stands on it again a moment later: people and pets.
func part_fall() -> void:
	var p := main.human; var pet: Pet = main.pets["gnome"]; pet.join(); var bad_ := []; var hill := Vector3(-579.0, 0, -565.0); hill.y = _high(hill)
	for q: Array in [["from 40 m up on to the hill", hill + Vector3.UP * 40.0], ["from 60 m up into the pond", Vector3(-501.0, 60.0, -560.0)], ["from 30 m up on to the lawn", Vector3(-430.0, 34.0, -560.0)]]:
		p.put(q[1]); still(p); var down := await until(func() -> bool: return p.is_on_floor() and p.state == Human.WALK, 1500); await ticks(60); var fell := p.global_position; var to := _path_near(fell); var short := await go(p, to, 1.0, 40.0); await until(func() -> bool: return pet.global_position.distance_to(p.global_position) < 6.0, 900); await ticks(120); await until(func() -> bool: return absf(pet.global_position.y - _floor_under(pet.global_position)) < 0.1, 480)		# the gnome hops: he is measured when he has landed
		var y := p.global_position.y - _floor_under(p.global_position); var z := pet.global_position.y - _floor_under(pet.global_position)
		if not down or short > 1.2 or absf(y) > 0.15 or absf(z) > 0.3 or pet.global_position.distance_to(p.global_position) > 6.0: bad_.append("%s: comes down at %s, gets to %.1f m from the path at %s; there the player is %.2f m, the gnome %.2f m over the floor, %.1f m from one another" % [q[0], Town.round_(fell), short, Town.round_(to), y, z, pet.global_position.distance_to(p.global_position)])
	# under the hill, where nobody can get to but by an accident: out of it again on foot
	for a in 4:
		p.put(Vector3(hill.x, 3.6, hill.z)); still(p); await ticks(30); var way := Vector3.RIGHT.rotated(Vector3.UP, a * PI / 2.0); var out := false
		for n in 2400:
			if p.is_on_floor() and absf(p.global_position.y - _high(p.global_position)) < 0.25 and p.global_position.y > 3.3 and Vector2(p.global_position.x - hill.x, p.global_position.z - hill.z).length() > 6.0: out = true; break
			p.puppet = {"move": way, "run": 1}; await get_tree().physics_frame
		still(p); if not out: bad_.append("under the hill, towards %s: at %s, %.2f m below the ground" % [way.round(), Town.round_(p.global_position), _high(p.global_position) - p.global_position.y])
	check(bad_.is_empty(), "after a fall, or from under the hill, everybody is on the ground again", bad_)
