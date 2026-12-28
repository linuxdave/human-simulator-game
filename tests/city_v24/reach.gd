extends "res://tests/v20_review/base.gd"
## Can all of it be reached by somebody with legs? A flood over the whole city with the body of a player, 1.62 m high, starting on the plaza: everywhere one can walk to, and then everywhere one can jump to, from the pavement as well as from the roofs where the lifts end.
## The other tests set people down beside the things they try. That is how a slide got through whose way in was seven centimetres too low.
const GRID := 0.4
const ONWARDS: Array[Vector3] = [Vector3(GRID, 0, 0), Vector3(-GRID, 0, 0), Vector3(0, 0, GRID), Vector3(0, 0, -GRID)]
const UP := Vector3.UP * 0.86		# from the soles to the middle
var space: PhysicsDirectSpaceState3D
var q := PhysicsShapeQueryParameters3D.new()
var ray := PhysicsRayQueryParameters3D.new()
var at := {}
var queue: Array[Vector3] = []


func _key(p: Vector3) -> Vector3i: return Vector3i(roundi(p.x / GRID), floori(p.y / 1.3 + 0.35), roundi(p.z / GRID))
func _room(p: Vector3) -> bool:
	q.motion = Vector3.ZERO; q.transform = Transform3D(Basis(), p + UP); if space.intersect_shape(q, 1).is_empty(): return true
	q.transform.origin.y += 0.16; return space.intersect_shape(q, 1).is_empty()		# on a slope or beside a step the body stands a little higher
## The ground under this place, or nothing: outside the island, in the sea, too far down.
func _ground(p: Vector3, above: float, below: float) -> Dictionary:
	if p.x < -800 or p.x > -240 or p.z < -790 or p.z > -200: return {}
	ray.from = p + Vector3.UP * above; ray.to = p + Vector3.DOWN * below; var r := space.intersect_ray(ray); return r if r and r.position.y > 1.2 else {}
func _add(p: Vector3) -> void: at[_key(p)] = p; queue.append(p)


## Walks on from everywhere in the queue, from this one on.
func _walk(i: int) -> void:
	while i < queue.size():
		var c := queue[i]; i += 1
		for d in ONWARDS:
			var r := _ground(c + d, 1.0, 1.3); if r.is_empty() or r.position.y - c.y > 0.44 or at.has(_key(r.position)) or not _room(r.position): continue
			_add(r.position)


## Jumps from wherever walking comes to an end: up as far as there is room, across, and down on whatever is there.
func _hop() -> void:
	var i := 0
	while i < queue.size():
		var c := queue[i]; i += 1; if ONWARDS.all(func(d: Vector3) -> bool: return [0.0, 0.3, -0.3].any(func(y: float) -> bool: return at.has(_key(c + d + Vector3.UP * y)))): continue
		q.transform = Transform3D(Basis(), c + UP + Vector3.UP * 0.05); q.motion = Vector3.UP * 2.0; var lift: float = space.cast_motion(q)[0] * 2.0; if lift < 0.5: continue
		for d in ONWARDS:
			q.transform = Transform3D(Basis(), c + UP + Vector3.UP * lift); q.motion = d * 6.0; var far := int(space.cast_motion(q)[0] * 6.0)
			for n in range(1, far + 1):
				var p := c + d * n + Vector3.UP * lift; var r := _ground(p, 0.8, 30.0); if r.is_empty() or r.position.y > p.y + 0.1 or at.has(_key(r.position)) or not _room(r.position): continue
				var from := queue.size(); _add(r.position); _walk(from)


func _near(where: Dictionary, p: Vector3, reach: float) -> bool:
	var n := ceili(reach / GRID); var c := _key(p)
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			for y in range(-1, 2):
				var w: Variant = where.get(c + Vector3i(x, y, z)); if w != null and Vector2(w.x - p.x, w.z - p.z).length() <= reach and absf(w.y - p.y) < 1.3: return true
	return false


func _ready() -> void:
	await boot("CITY_REACH"); var h := main.human; var fun: NibbleFun = main.muse_city.fun; space = main.get_world_3d().direct_space_state; await place(h, Vector3(-489, 3.6, -440)); var body := CapsuleShape3D.new(); body.radius = 0.27; body.height = 1.62
	q.shape = body; q.collision_mask = 1 | 16; q.exclude = [h.get_rid()]; ray.collision_mask = 1; ray.exclude = q.exclude; var o := h.global_position; _add(Vector3(roundi(o.x / GRID) * GRID, o.y, roundi(o.z / GRID) * GRID)); _walk(0); var walked := at.duplicate()
	for e: MuseElevator in lifts():
		var r := _ground(e._roof_exit, 1.0, 3.0); if r and not at.has(_key(r.position)): _add(r.position)
	_walk(walked.size()); _hop(); print("CITY_REACH | %.0f square metres on foot, %.0f with the roofs and with jumping" % [walked.size() * GRID * GRID, at.size() * GRID * GRID])
	# everything that is there for somebody: where one stands to use it, and how near is near enough
	var every := {}; var put := func(kind: String, p: Vector3, reach: float) -> void: (every.get_or_add(kind, []) as Array).append([p, reach])
	var before := func(s: Array, far: float) -> Vector3: return Vector3(s[0], s[1], s[2]) + Vector3(sin(s[3]), 0, cos(s[3])) * far
	for t: NibbleTalk.Thing in fun.talk.doors: put.call("doors", t.at + t.out() * 0.6, 0.8)
	for r: NibbleShops.Room in fun.shops.rooms: put.call("shops, inside", r.global_transform * Vector3(0, 0.05, -r.deep * 0.4), 1.2)
	for e: MuseElevator in lifts(): put.call("lifts", e._street_exit, 1.2)
	for s: Array in fun.plan.plates: put.call("plates of the quarters", Vector3(s[1], s[2], s[3]), 1.6)
	for k: String in fun.plan.boards: put.call("boards with a job", before.call(fun.plan.boards[k], 0.9), 0.8)
	for s: Array in fun.plan.slips: put.call("tops of the chutes", Vector3(s[1][0], s[1][1], s[1][2]), 0.9)
	for s: Array in fun.plan.men: put.call("chess men", Vector3(s[1], s[2], s[3]), 1.2)
	for s: Array in fun.plan.ducks: put.call("ducks to save", Vector3(s[0], s[1], s[2]), 1.6)
	for k: String in ["helm", "piano", "round", "rocket"]: put.call(k, Vector3(fun.plan[k][0], fun.plan[k][1], fun.plan[k][2]), 1.6)
	put.call("cheese", Vector3(fun.plan.hill.rack[0], fun.plan.hill.rack[1], fun.plan.hill.rack[2]), 1.8)
	for kind: String in every: var bad: Array = every[kind].filter(func(g: Array) -> bool: return not _near(walked, g[0], g[1])); expect(bad.is_empty(), "on foot to all of these: " + kind, "%d of %d%s" % [every[kind].size() - bad.size(), every[kind].size(), "" if bad.is_empty() else ", not " + str(bad.map(func(g: Array) -> Vector3: return g[0].snapped(Vector3.ONE * 0.1)))])
	# of what stands about more than once, some stand in yards without an alley: they are for those who come from above
	every.clear(); for k: String in fun.plan.spots: for s: Array in fun.plan.spots[k]: put.call(k, before.call(s, 0.8), 1.0)
	for s: Array in fun.plan.loose: put.call("loose things", Vector3(s[1], s[2], s[3]), 1.6)
	for s: Array in fun.plan.beds: put.call("beds to bounce on", Vector3(s[0], s[1], s[2]), 2.2)
	for s: Array in fun.plan.goals: put.call("goals", Vector3(s[0], s[1], s[2]), 1.6)
	var none := []; var few := []; var sums := [0, 0, 0]
	for kind: String in every:
		var foot: int = every[kind].filter(func(g: Array) -> bool: return _near(walked, g[0], g[1])).size(); var hop: int = every[kind].filter(func(g: Array) -> bool: return _near(at, g[0], g[1])).size(); sums[0] += every[kind].size(); sums[1] += foot; sums[2] += hop
		if foot == 0 and kind != "duck_big": none.append(kind)
		if hop < every[kind].size(): few.append("%s %d+%d/%d" % [kind, foot, hop - foot, every[kind].size()])
	expect(none.is_empty(), "of everything else at least one can be reached on foot, %d kinds" % every.size(), "%d things, %d on foot, %d with a jump or from a roof%s; from the air only: %s" % [sums[0], sums[1], sums[2], "" if none.is_empty() else ", NOT ON FOOT: " + str(none), ", ".join(few)])
	var big: Array = fun.plan.spots.duck_big[0]; var duck := Vector3(big[0], big[1], big[2]); var said := []
	for turn in 4:
		var out := Vector3(sin(turn * PI / 2), 0, cos(turn * PI / 2)); var shore := duck; while DressPark.water(shore.x, shore.z) > 0.0: shore += out * 0.5
		shore += out * 1.5; await place(h, Vector3(shore.x, DressPark.height(shore.x, shore.z) + 0.1, shore.z), atan2(-out.x, -out.z)); h.puppet = {"move": -out, "run": 0}; await until(func() -> bool: return h.global_position.distance_to(duck) < 4.5 and offer(h) != "", 3000); still(h); await ticks(10); said.append(offer(h))
	expect(said.all(func(s: String) -> bool: return s.contains("duck")), "and one gets to the big duck from every shore", str(said)); done()
