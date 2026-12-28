extends "res://tests/world_polish/traps.gd"
## Nobody is stranded in New Nibbling: from every square metre of the island where a grown person fits and can stand there is a way on foot to the plaza, and from every place where a game was saved on the old island as well. It begins on every floor of a grid of three metres, so it finds yards behind the houses that nobody walks into, but somebody may fall into.
## Without anything it looks at all that is lower than 14 m; "--from 60" takes the roofs up to 60 m as well. Any of the arguments of traps.gd may be given too. About half a minute. --test-save
const Quay := preload("res://expansions/muse_city/scripts/quay.gd")
const ISLAND := {"--rect": "-822,-754,-238,-252", "--home": "-478,3.4,-440", "--step": "1.0", "--limit": "200", "--from": "14", "--to": "-4", "--all": "3", "--show": "0"}
func arg(n: String, d: String) -> String: return super.arg(n, ISLAND.get(n, d))
func flag(n: String) -> bool: return n in ["--dry", "--over", "--saves"] or super.flag(n)


func judge(list: Array) -> void:
	if int(arg("--from", "")) < 30: _there()
	var streets := []; var yards := []; var roofs := []; var metres := 0; var fine := 0
	for q: Dictionary in list:
		if not q.level: continue
		var at := Vector3(q.at[0], q.at[1], q.at[2]); var word := [q.n, Town.round_(at)]
		if main.human.way_out.has_one(at): fine += 1; continue		# this grid is a metre wide; the search of the game itself, with half of that, has found the way
		if at.y > 6.0: roofs.append(word)
		elif MuseCityConfig.wall(at) > 0.3 and DressPark.inside(at.x, at.z) <= 0.0: yards.append(word); metres += int(q.n)
		else: streets.append(word)
	print("TRAPS | %d of %d pockets have a way out after all, says the finer search" % [fine, list.size()])
	expect(streets.is_empty(), "from every street, square, path and jetty there is a way on foot to the plaza", "[metres, where]: %s" % str(streets.slice(0, 20)) if streets else "none without")
	# Behind the houses there are yards without an alley, and here and there a balcony with a high rail. Nobody lives there, but one may fall in: then the game itself carries one out, over the houses to the pavement (WayOut).
	print("TRAPS | %d yards without an alley, %d square metres, [metres, where]: %s" % [yards.size(), metres, str(yards.slice(0, 100))]); var space := main.get_world_3d().direct_space_state
	var lost := yards.filter(func(w: Array) -> bool: return not MuseCityConfig.behind_houses(w[1]) or not MuseCrowd.spot(w[1], space).is_finite())
	expect(lost.is_empty(), "from every yard behind the houses there is an alley, or a hop over the houses to the pavement (tests/city_v24/yards.gd takes them all)", str(lost) if lost else "%d yards with a hop" % yards.size())
	print("TRAPS | %d roofs and balconies one does not get down from on foot, [metres, where]: %s" % [roofs.size(), str(roofs.slice(0, 60))]); var stuck := []; var long := 0.0; var h := main.human; get_tree().paused = false; h.collision_layer = 2 | 8
	for w: Array in roofs.slice(0, 60):
		h.way_out.forget(); h.way_out.crumbs.clear(); h.put(w[1] + Vector3.UP * 0.25); h.puppet = {"move": Vector3.ZERO}; for k in 60: await get_tree().physics_frame
		var out := false
		for n in 7200:
			var a := float(n / 90) * 2.4; h.puppet = {"move": Vector3(sin(a), 0, cos(a)), "run": n / 90 % 2, "jump": 2 if n % 70 == 20 else 1 if n % 70 > 20 and n % 70 < 50 else 0}; await get_tree().physics_frame
			if n % 60 == 59 and h.state == Human.WALK and h.is_on_floor() and h.global_position.distance_to(w[1]) > 3.0 and h.way_out.has_one(h.global_position): out = true; long = maxf(long, n / 120.0); break
		if not out: stuck.append([w[1], "now", Town.round_(h.global_position), "state %d" % h.state])
	h.puppet = {"move": Vector3.ZERO}; expect(stuck.is_empty(), "and from every roof and balcony lower than %s m one gets down, or is carried down" % arg("--from", ""), str(stuck) if stuck else "%d of them, %.0f s at most" % [mini(roofs.size(), 60), long])


## And the other way round: from the plaza on foot to whatever somebody may want to get to, and to the door of every house, whatever stands on the pavement before it.
func _there() -> void:
	var home := near(v3(arg("--home", ""))); var got := {home: true}; var todo := PackedInt32Array([home]); var i := 0; var gen := main.muse_city.gen; var plan := Town.plan(); var want := {}; var no := []; var up := Vector3.UP
	while i < todo.size():
		for b in out_edges[todo[i]]:
			if not got.has(b): got[b] = true; todo.append(b)
		i += 1
	for q: Array in plan.gates: want["park gate %s" % str(q)] = Vector3(q[0], MuseCityConfig.ground(q[0], q[1]), q[1])
	for q: Dictionary in plan.piers: want[q.name + " jetty"] = Vector3(q.at[0], MuseCityConfig.DECK_Y, q.at[1])
	var n := 0; for w in Quay.ways():
		n += 1; if MuseCityConfig.shore(w.top) > -2.0: want["way %d out of the water" % n] = w.top		# not those at the bridge on the other side
	n = 0; for e: MuseElevator in gen.elevators: n += 1; want["lift %d" % (n - 1)] = e._street_exit
	for k in 3: want["board %d" % k] = Vector3(MuseCityAdapter.BOARDS.x + 4.0 * k, MuseCityConfig.WALK_Y, MuseCityAdapter.BOARDS.y)
	var pads: Dictionary = DressPark.plan().pads; for k: String in pads: want["the %s in the park" % k] = Vector3(pads[k][0], pads[k][1], pads[k][2])
	for q: Dictionary in plan.zebras: want["crossing at %s" % str(q.at)] = MuseCityPlan.world(q.at, MuseCityConfig.STREET_Y)
	for k: String in want:
		var p: Vector3 = want[k]; var least := INF; var c := Vector2i(roundi((p.x - x0) / step), roundi((p.z - z0) / step))
		for dz in range(-4, 5): for dx in range(-4, 5): for f: int in floors(c.x + dx, c.y + dz): if got.has(f) and absf(pos[f].y - p.y) < 1.9: least = minf(least, Town.flat(pos[f]).distance_to(Town.flat(p)))
		if least > (4.5 if k.begins_with("the ") or k.ends_with("jetty") else 2.0): no.append([k, Town.round_(p), "%.1f m" % least])		# something may stand in the middle of those
	expect(no.is_empty(), "and on foot from the plaza to every gate of the park, jetty, way out of the water, lift, mission board, pad and crossing", str(no) if no else "%d places" % want.size())
	var doors := 0; var shut := []
	for b: MuseBlock in gen.blocks:
		for h: Dictionary in b.ring.houses:
			for f: Dictionary in h.fronts:
				if f.door == 2: continue
				var t: Transform3D = Transform3D(Basis(up, b.plan.yaw), b.plan.at) * (f.at as Transform3D); var x: float = 0.0 if f.door == 0 else (f.w * 0.5 - 1.2) * f.door * f.real / f.w; var free := false; doors += 1
				for z: float in [0.45, 0.65, 0.85, 1.05]:
					for aside: float in [0.0, 0.3, -0.3]:
						var p := t * Vector3(x + aside, 0, z); p.y = MuseCityConfig.WALK_Y; if free: break
						var foot := Town.floor_at(space, p, 1.9, 0.5); if foot: p.y = foot.position.y + 0.12		# some have steps before the door
						if not foot or not fits(p): continue
						var c := Vector2i(roundi((p.x - x0) / step), roundi((p.z - z0) / step))
						for dz in range(-2, 3): for dx in range(-2, 3): for g: int in floors(c.x + dx, c.y + dz): if not free and got.has(g) and absf(pos[g].y - p.y) < 1.4: free = way(p, Vector3(pos[g].x - p.x, 0, pos[g].z - p.z))
				if not free: var p := t * Vector3(x, 1.0, 0.7); _q.shape = cap; _q.transform = Transform3D(Basis(), Vector3(p.x, MuseCityConfig.WALK_Y + 0.87, p.z)); var hit := space.intersect_shape(_q, 1); shut.append([Town.round_(p), h.ground, Town.what(gen, hit[0], p) if hit else "no way to it"])
	expect(shut.size() == 0, "and to the door of every house", "%d of %d doors, [where, front, what stands there]: %s" % [shut.size(), doors, str(shut.slice(0, 60))] if shut else "%d doors" % doors)
