extends "res://tests/city_v24/base.gd"
## Every lane of New Nibbling is driven round by its own cars, for minutes: nobody gets stuck, nobody leaves the asphalt, and no two are ever in one another.
## "clear": nothing that was put up stands in a lane, or anywhere on the asphalt between two kerbs where a car could be steered. "free": all of them drive with their bodies and nobody is about. "busy": two people stand at the kerb beside one lane after another, so there is a crowd that crosses, and the cars change between gliding and driving. "--part 2/3": every third place from the second on.
const EVERY := 12			# ticks between two looks: at 7 m/s a car has gone 70 cm
var _size := {}				# make -> half as wide and half as long as its boxes
var _stood := {}			# car -> how long it has been standing
var _was := {}				# car -> how far along its lane it was at the last look
var gone := {}				# car -> how far it has driven
var long := []				# [seconds, which lane, where, what was before it]
var over := []				# [metres over the kerb, which lane, where]
var into := []				# two cars in one another
var longest := 0.0			# how long one of them stood at the most
var longest_open := 0.0		# and how long the drawbridge kept the road, at the most
var _open := 0.0


func _init() -> void: tag = "CITY_LANES"
func every() -> String: return "clear,free,busy"
func _half(car: MuseRoadCar) -> Vector2:
	if not _size.has(car.make):
		var b := AABB(); for q: Array in MuseCars.boxes(car.make): var one := AABB(q[0] - q[1] * 0.5, q[1]); b = one if b.size == Vector3.ZERO else b.merge(one)
		_size[car.make] = Vector2(b.size.x, b.size.z) * 0.5
	return _size[car.make]


## How far over the edge of the road a place is. The lane round the island goes over the bridge as well.
func _off(p: Vector3) -> float: return minf(MuseCityConfig.kerb(p) if MuseCityConfig.shore(p) > 0.0 else INF, MuseBridge.distance_to_path(p) - MuseBridge.WIDTH * 0.5)
func _begin() -> void:
	_stood.clear(); _was.clear(); gone.clear(); long.clear(); over.clear(); into.clear(); longest = 0.0; _open = 0.0; longest_open = 0.0
	for car: MuseRoadCar in main.muse_city.traffic.cars: if car.lane: _stood[car] = 0.0; _was[car] = car.distance_along; gone[car] = 0.0
## One look at all of them.
func _look(limit: float) -> void:
	var t := main.muse_city.traffic; var by := {}; var up := Drawbridge.now != null and Drawbridge.now.stops(); _open = _open + EVERY / 120.0 if up else 0.0; longest_open = maxf(longest_open, _open)		# whoever waits for a ship on the bridge waits for good reason; how long it may keep the road is looked at by itself
	for car: MuseRoadCar in _stood:
		var d := fposmod(car.distance_along - _was[car], car.lane.total); _was[car] = car.distance_along; if d < car.lane.total * 0.5: gone[car] += d
		_stood[car] = _stood[car] + EVERY / 120.0 if d < 0.02 and not (up and car.lane.outside(car.distance_along)) else 0.0; longest = maxf(longest, _stood[car]); var id := t.lanes.find(car.lane)
		if _stood[car] > limit and _stood[car] - EVERY / 120.0 <= limit: long.append(["%.0f s" % limit, id, Town.round_(car.global_position), "next one %.1f m on" % car.ahead, "crossing %d %s" % [int(car.lane.stop_after(car.distance_along).y), "held" if t.held(int(car.lane.stop_after(car.distance_along).y)) else "free"], "gliding" if car.far else "driving"])
		var h := _half(car); var worst := -INF; for c: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]: worst = maxf(worst, _off(car.global_transform * Vector3(c.x * h.x, 0, c.y * h.y)))
		if worst > 0.0: over.append([snappedf(worst, 0.01), id, Town.round_(car.global_position)])
		var cell := Vector2i((Vector2(car.global_position.x, car.global_position.z) / 6.0).floor()); (by.get_or_add(cell, []) as Array).append(car)
	for cell: Vector2i in by:
		for a: MuseRoadCar in by[cell]:
			for x in range(-1, 2):
				for y in range(-1, 2):
					for b: MuseRoadCar in by.get(cell + Vector2i(x, y), []):
						if a.get_instance_id() >= b.get_instance_id() or a.global_position.distance_to(b.global_position) > 7.0: continue
						var ha := _half(a); var hb := _half(b); if Town.boxes_meet(a.global_transform, AABB(Vector3(-ha.x, 0, -ha.y), Vector3(ha.x * 2.0, 1.4, ha.y * 2.0)), b.global_transform, AABB(Vector3(-hb.x, 0, -hb.y), Vector3(hb.x * 2.0, 1.4, hb.y * 2.0))): into.append([t.lanes.find(a.lane), t.lanes.find(b.lane), Town.round_(a.global_position), Town.round_(b.global_position)])


func _verdict(what: String, patient: float, tolerance: float) -> void:
	var t := main.muse_city.traffic; over.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); var bad_ := over.filter(func(o: Array) -> bool: return o[0] > tolerance); var where := {}; for o: Array in bad_: if not where.has(o[1]): where[o[1]] = o
	check(long.is_empty(), "%s: no car stands longer than %.0f s" % [what, patient], long.slice(0, 12) if long else "the longest %.1f s" % longest); check(longest_open < 120.0, "%s: and the drawbridge lets them go on within two minutes" % what, "the longest %.1f s" % longest_open); check(bad_.is_empty(), "%s: all four corners of every car stay on the asphalt" % what, "at most %.2f m over the kerb %s" % [over[0][0] if over else 0.0, where.values().slice(0, 12)])
	check(into.is_empty(), "%s: no two cars are ever in one another" % what, into.slice(0, 12)); var rows := []
	for i in t.lanes.size(): var g := t.lanes[i].cars.filter(func(c: MuseRoadCar) -> bool: return gone.has(c)).map(func(c: MuseRoadCar) -> float: return gone[c]); rows.append([i, roundi(t.lanes[i].total), g.size(), roundi(g.min()), roundi(g.max())])
	print("%s lanes, each [number, metres round, cars, the least and the most one of them has driven]: %s" % [tag, rows])


func part_clear() -> void:
	var t := main.muse_city.traffic; var space := main.get_world_3d().direct_space_state; var gen := main.muse_city.gen; var box := BoxShape3D.new(); box.size = Vector3(2.1, 1.1, 1.2); var q := PhysicsShapeQueryParameters3D.new(); q.shape = box; q.collision_mask = 1
	var bad_ := {}; var metres := 0.0
	for i in t.lanes.size():
		var lane := t.lanes[i]; metres += lane.total; var d := 0.0
		while d < lane.total:
			var a := lane.at(d); var b := lane.at(fposmod(d + 0.6, lane.total)); var v := b - a; q.transform = Transform3D(Basis(Vector3.UP, atan2(-v.x, -v.y)), Vector3(a.x, lane.road(d).x + 0.94, a.y)); d += 0.6
			for h: Dictionary in space.intersect_shape(q, 8): if not h.collider is MuseRoadCar: var w := "%s" % Town.what(gen, h, q.transform.origin); if not bad_.has(w): bad_[w] = [i, Town.round_(q.transform.origin)]
	check(bad_.is_empty(), "clear: nothing stands in the way of the cars", bad_ if bad_ else "%d lanes, %.0f m" % [t.lanes.size(), metres])
	# And beside the lanes: whoever steers a car by hand uses the whole road.
	var beside := {}; var small := CylinderShape3D.new(); small.radius = 0.45; small.height = 1.0; q.shape = small; var spots := 0
	for i in range(1, 560):
		for j in range(1, 480):
			var p := Vector3(-820.0 + i, Town.STREET, -752.0 + j); if MuseCityConfig.kerb(p) > -0.95 or MuseCityConfig.shore(p) < 1.0: continue
			spots += 1; q.transform = Transform3D(Basis(), p + Vector3.UP * 0.75); for h: Dictionary in space.intersect_shape(q, 4): if not h.collider is MuseRoadCar and not String(h.collider.name).begins_with("Parked"): var w := Town.what(gen, h, p); if not beside.has(w): beside[w] = Town.round_(p)
	check(beside.is_empty(), "clear: and nothing stands anywhere on the asphalt", beside if beside else "%d square metres" % spots)


func part_free() -> void:
	var t := main.muse_city.traffic; var p := main.human; await place(p, Vector3(41.0, 4.0, -8.0)); await ticks(60); t.set_physics_process(false); for car in t.cars: car.far = false; car.set_physics_process(true)
	_begin(); var most := 0.0; for lane in t.lanes: most = maxf(most, lane.total)
	var n := int(most / 5.4 * 120.0); var began := Time.get_ticks_msec()
	for i in n:
		if i % 4 == 0: for lane in t.lanes: lane.measure()
		if i % EVERY == 0: _look(3.0)
		await get_tree().physics_frame
	_verdict("all %d cars, %.0f s" % [_stood.size(), n / 120.0], 3.0, 0.05); print(tag, " that took ", (Time.get_ticks_msec() - began) / 1000, " s")
	var short := []; for car: MuseRoadCar in gone: if gone[car] < car.lane.total: short.append([t.lanes.find(car.lane), roundi(gone[car]), roundi(car.lane.total)])
	check(short.is_empty(), "and every one of them has been round its whole lane", short); t.set_physics_process(true)


## Beside each lane, seventy metres apart: where somebody can stand on the pavement and watch.
func _kerbs() -> Array[Vector3]:
	var t := main.muse_city.traffic; var space := main.get_world_3d().direct_space_state; var out: Array[Vector3] = []
	for lane in t.lanes:
		var s := 10.0
		while s < lane.total:
			if lane.outside(s): s += 6.0; continue		# nobody stands at a kerb out there
			var a := lane.at(s); var b := lane.at(s + 0.6); var right := Vector2(-(b - a).y, (b - a).x).normalized(); var found := Vector3.INF
			for d: float in [4.6, 5.2, 4.0, 6.0, 3.4, 7.0]:
				var q := Town.up(a + right * d, Town.WALK); if found == Vector3.INF and MuseCityConfig.kerb(q) > 0.7 and MuseCityConfig.wall(q) < -0.2 and Town.fits(space, q, 0.3): found = q
			if found != Vector3.INF: out.append(found); s += 70.0
			else: s += 6.0
	return out
func part_busy() -> void:
	var t := main.muse_city.traffic; var all := _kerbs(); var some: Array[Vector3] = []; for i in all.size(): if mine_(i): some.append(all[i])
	Controls.pretend = [0, 1]; main.duo.start(); await ticks(30); var p := main.human; var g := main.duo.guest; _begin(); var near := {}; var began := Time.get_ticks_msec(); var half := ceili(some.size() / 2.0); var i := 0
	while i < half:
		p.put(some[i]); still(p); if i + half < some.size(): g.put(some[i + half]); still(g)
		for n in 1080:
			if n % EVERY == 0: _look(40.0)
			if n % 60 == 0: for car: MuseRoadCar in _stood: if not car.far: near[t.lanes.find(car.lane)] = true
			await get_tree().physics_frame
		i += 1
	_verdict("%d places at the kerb, 9 s each" % some.size(), 40.0, 0.05); print(tag, " that took ", (Time.get_ticks_msec() - began) / 1000, " s"); check(near.size() == t.lanes.size() or int(share()[1]) > 1, "every lane has been watched from near by", "%d of %d" % [near.size(), t.lanes.size()])
	main.duo.stop(); await ticks(20)
