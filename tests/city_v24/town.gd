extends RefCounted
## What the tests know of New Nibbling. All of it is read from its plan (data/city_dress/plan.json) and from what stands there; nothing was measured by hand.
## So they go on meaning the same thing when a street is drawn anew.
const Quay := preload("res://expansions/muse_city/scripts/quay.gd")
const STREET := MuseCityConfig.STREET_Y
const WALK := MuseCityConfig.WALK_Y


static func plan() -> Dictionary: return MuseCityPlan.read()
static func flat(p: Vector3) -> Vector2: return Vector2(p.x, p.z)
static func up(p: Vector2, y := 0.0) -> Vector3: return Vector3(p.x, y, p.y)
static func round_(p: Vector3) -> Vector3: return p.snapped(Vector3.ONE * 0.1)


## Is that spot in one of the places on the plan: park, fountain, pickle, herring, palette, corner?
static func inside(place: String, p: Vector3) -> bool:
	var q := PackedVector2Array(); for v: Array in plan().places[place]: q.append(Vector2(v[0], v[1]))
	return Geometry2D.is_point_in_polygon(flat(p), q)


static func road(name: String) -> Dictionary:
	for q: Dictionary in plan().roads: if q.name == name: return q
	return {}


## Points along a line, one every so many metres.
static func even(line: Array, step := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array(); if line.is_empty(): return out
	out.append(Vector2(line[0][0], line[0][1])); var need := step
	for i in line.size() - 1:
		var a := Vector2(line[i][0], line[i][1]); var b := Vector2(line[i + 1][0], line[i + 1][1]); var d := a.distance_to(b); var t := need
		while t <= d: out.append(a.lerp(b, t / d)); t += step
		need = t - d
	return out


## The straightest pieces of street that are so long, one from each street, the straightest first. A car that stands there looks along it: -z is ahead, x is to its right.
static func straights(long: float, half := 6.0) -> Array[Transform3D]:
	var found := []
	for q: Dictionary in plan().roads:
		if q.kind != "car" or float(q.half) < half: continue
		var p := even(q.line); var n := ceili(long); var best := INF; var from := -1
		for i in range(0, p.size() - n, 2):
			var u := (p[i + n] - p[i]).normalized(); var off := 0.0
			for k in range(i, i + n + 1, 3): off = maxf(off, absf((p[k] - p[i]).cross(u)))
			if off < best: best = off; from = i
		if from >= 0 and best < 1.0: found.append([best, p[from], p[from + n]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); var out: Array[Transform3D] = []
	for f: Array in found: var d: Vector2 = (f[2] - f[1]).normalized(); out.append(Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), up(f[1], STREET)))
	return out


## The right-hand side of a street, as somebody drives along it: from its beginning to its end, or the other way.
static func side(name: String, back := false, off := -1.0) -> Array[Vector2]:
	var q := road(name); var p := even(q.line, 2.0); if back: p.reverse()
	var by: float = off if off >= 0.0 else float(q.half) * 0.42; var out: Array[Vector2] = []
	for i in p.size(): var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized(); out.append(p[i] + Vector2(-d.y, d.x) * by)
	return out


## All cars with a lane out of the way: no body, not moving. For tests that need a street to themselves.
static func hush(traffic: MuseTraffic, on := true) -> void:
	traffic.set_physics_process(not on)
	for car in traffic.cars:
		if car.lane == null: continue
		car.collision_layer = 0 if on else 1 | 4; car.visible = not on; car.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


## A real car from the space at the kerb that is nearest to a spot; the next one after that, and so on.
static func from_kerb(kerb: MuseKerb, p: Vector3, nth := 0) -> MuseRoadCar:
	var all := range(kerb.spaces.size()).filter(func(i: int) -> bool: return kerb.spaces[i].car == null)
	all.sort_custom(func(a: int, b: int) -> bool: return kerb.spaces[a].at.origin.distance_squared_to(p) < kerb.spaces[b].at.origin.distance_squared_to(p)); return kerb.take(all[nth])


## A body at a height above the ground there: does it fit?
static func fits(space: PhysicsDirectSpaceState3D, feet: Vector3, radius := 0.25, high := 1.5, lift := 0.06, but: Array[RID] = []) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var c := CapsuleShape3D.new(); c.radius = radius; c.height = high; q.shape = c; q.collision_mask = 1; q.exclude = but; q.transform = Transform3D(Basis(), feet + Vector3.UP * (lift + high * 0.5)); return space.intersect_shape(q, 1).is_empty()
## What one stands on there, or nothing.
static func floor_at(space: PhysicsDirectSpaceState3D, p: Vector3, above := 5.0, below := 5.0, but: Array[RID] = []) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * above, p + Vector3.DOWN * below, 1, but))


## Two boxes, each in a frame of its own: do they reach into one another? (Fifteen axes, as ever.)
static func boxes_meet(a: Transform3D, a_box: AABB, b: Transform3D, b_box: AABB) -> bool:
	var ca := a * a_box.get_center(); var cb := b * b_box.get_center(); var ax := [a.basis.x.normalized(), a.basis.y.normalized(), a.basis.z.normalized()]; var bx := [b.basis.x.normalized(), b.basis.y.normalized(), b.basis.z.normalized()]
	var ha := a_box.size * 0.5 * a.basis.get_scale(); var hb := b_box.size * 0.5 * b.basis.get_scale(); var axes := ax + bx
	for u: Vector3 in ax: for v: Vector3 in bx: var c := u.cross(v); if c.length_squared() > 1e-6: axes.append(c.normalized())
	for n: Vector3 in axes:
		var r := 0.0; for i in 3: r += absf((ax[i] as Vector3).dot(n)) * ha[i] + absf((bx[i] as Vector3).dot(n)) * hb[i]
		if absf((cb - ca).dot(n)) >= r - 0.002: return false
	return true


## Is there a triangle of that mesh in the box? Both in a frame of their own. How many.
static func faces_in(mesh: Mesh, t: Transform3D, b: Transform3D, box: AABB) -> int:
	var to := b.affine_inverse() * t; if not box.intersects(to * mesh.get_aabb()): return 0
	var n := 0; var half := box.size * 0.5; var mid := box.get_center(); var f := mesh.get_faces()
	for i in range(0, f.size() - 2, 3):
		var p := [to * f[i] - mid, to * f[i + 1] - mid, to * f[i + 2] - mid]; var out := false
		for k in 3: if (p[0][k] > half[k] and p[1][k] > half[k] and p[2][k] > half[k]) or (p[0][k] < -half[k] and p[1][k] < -half[k] and p[2][k] < -half[k]): out = true; break
		if out: continue
		var normal: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]); if normal.length_squared() < 1e-12: continue
		if absf(normal.dot(p[0])) > absf(normal.x) * half.x + absf(normal.y) * half.y + absf(normal.z) * half.z: continue
		for e: Vector3 in [p[1] - p[0], p[2] - p[1], p[0] - p[2]]:
			for k in 3:
				var axis := e.cross([Vector3.RIGHT, Vector3.UP, Vector3.BACK][k]); if axis.length_squared() < 1e-9: continue
				var r := absf(axis.x) * half.x + absf(axis.y) * half.y + absf(axis.z) * half.z; var a := axis.dot(p[0]); var c := axis.dot(p[1]); var d := axis.dot(p[2])
				if minf(a, minf(c, d)) > r or maxf(a, maxf(c, d)) < -r: out = true; break
			if out: break
		if not out: n += 1
	return n


## The fountain on the plaza, and a spot on the pavement so far from another one, with room for somebody.
static func heart(y := 3.7) -> Vector3: var f: Array = plan().fountain; return Vector3(f[0], y, f[1])
static func away(crowd: MuseCrowd, from: Vector3, least := 150.0, most := 230.0) -> Vector3:
	for w in MuseCrowd.ways:
		if w.kind != "block": continue
		for i in range(0, w.p.size(), 5): var d := w.p[i].distance_to(from); if d > least and d < most and crowd.room(w.p[i]) and crowd.room(w.p[i] + Vector3.RIGHT * 0.8): return w.p[i] + Vector3.UP * 0.3
	return Vector3.INF


## The crossing nearest to a spot that cars go over as well: its number on the plan. And where somebody waits at one end of it, a little back from the kerb.
static func zebra_near(p: Vector3) -> int:
	var best := -1; var far := INF; var busy := {}
	for l: Dictionary in plan().lanes: for q: Array in l.stops: busy[int(q[1])] = true
	for i: int in busy: var d := Vector2(plan().zebras[i].at[0], plan().zebras[i].at[1]).distance_squared_to(flat(p)); if d < far: far = d; best = i
	return best
static func at_kerb(zebra: int, side_ := 1.0, back := 1.6) -> Vector3:
	var z: Dictionary = plan().zebras[zebra]; return Vector3(z.at[0], WALK, z.at[1]) + Vector3(sin(float(z.yaw)), 0, cos(float(z.yaw))) * side_ * (float(z.half) + back)
## Where a lane goes over a crossing: [the lane, how far along it].
static func over(traffic: MuseTraffic, zebra: int) -> Array:
	for lane in traffic.lanes:
		var i := lane.which.find(zebra); if i < 0: continue
		var on := []; for k in 60: var d := lane.stops[i] + k * 0.25; if MuseTraffic.crossing(lane.at(d)) == zebra: on.append(d)
		if on.size(): return [lane, on[on.size() / 2]]
	return []
## How far a spot is from the nearest lane.
static func off_lane(traffic: MuseTraffic, p: Vector3) -> float:
	var best := INF; var q := flat(p)
	for lane in traffic.lanes:
		for i in lane.points.size(): best = minf(best, Geometry2D.get_closest_point_to_segment(q, lane.points[i], lane.points[(i + 1) % lane.points.size()]).distance_squared_to(q))
	return sqrt(best)


## The corners of the blocks: where a kerb turns by a good deal within a few metres, and which way it is from there into the block.
static func corners(most := 100) -> Array[Array]:
	var out: Array[Array] = []; MuseCrowd.lay_ways()
	for w in MuseCrowd.ways:
		if w.kind != "block": continue
		var best := []; var c := w.p.size()
		for i in c:
			var a := w.right(i * w.step - 4.0); var b := w.right(i * w.step + 4.0); if a.angle_to(b) > 0.9 and a.cross(b).y > 0.0: best.append([a.angle_to(b), i])
		best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); var used := []
		for q: Array in best:
			if used.any(func(j: int) -> bool: return absi(wrapi(j - int(q[1]), -c / 2, c / 2)) * w.step < 12.0): continue
			used.append(q[1]); var n := w.right(int(q[1]) * w.step); var p := w.p[q[1]]; var k := 0
			while k < 80 and MuseCityConfig.kerb(p + n * (k * 0.1)) > 0.0: k += 1
			if k < 80: out.append([p + n * (k * 0.1), -n]); if out.size() >= most: return out
	return out


## A name for something one runs into there: what kind of piece it is, or whose wall.
static func what(gen: MuseCityGenerator, hit: Dictionary, near: Vector3) -> String:
	var o: Object = hit.collider
	if o is CollisionObject3D and hit.has("shape"):
		var owner_: Object = o.shape_owner_get_owner(o.shape_find_owner(hit.shape)); var t: Transform3D = o.global_transform * o.shape_owner_get_transform(o.shape_find_owner(hit.shape)); var shape: Shape3D = o.shape_owner_get_shape(o.shape_find_owner(hit.shape), 0); var size := ""
		if shape is BoxShape3D: size = " %.1f x %.1f x %.1f" % [shape.size.x, shape.size.y, shape.size.z]
		elif shape is CylinderShape3D: size = " round, %.2f" % shape.radius
		elif shape is ConvexPolygonShape3D: size = " hull of %d" % shape.points.size()
		var kind := ""; var best := 9.0
		if String(o.name).begins_with("Things"):
			for k: String in gen.cells.stands: for p: Vector3 in gen.cells.stands[k]: var d := Vector2(p.x - near.x, p.z - near.z).length(); if d < best: best = d; kind = k
			return "%s%s (nearest piece %.1f m)" % [kind, size, best]
		return "%s/%s%s at %s" % [o.get_parent().name, owner_.name if owner_ is Node else o.name, size, round_(t.origin)]
	return String(o.name) if o is Node else str(o)


## Places along the quay where a car can go straight over the edge: it stands so far inland, looks out to sea, and nothing is in its way.
static func plunges(space: PhysicsDirectSpaceState3D, inland := 15.0, most := 8) -> Array[Transform3D]:
	var out: Array[Transform3D] = []; var shore: Array = plan().shore; var n := shore.size(); var stairs := Quay.flights("wall") + Quay.flights("out"); var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(2.3, 1.2, 4.6); q.shape = b; q.collision_mask = 1
	for i in n:
		var p := Vector2(shore[i][0], shore[i][1]); var a := Vector2(shore[(i + n - 2) % n][0], shore[(i + n - 2) % n][1]); var c := Vector2(shore[(i + 2) % n][0], shore[(i + 2) % n][1]); var t := (c - a).normalized(); var o := Vector2(-t.y, t.x)
		if MuseCityConfig.shore(up(p + o * 2.0)) > 0.0: o = -o
		if absf((p - a).cross(t)) > 0.8 or stairs.any(func(f: Transform3D) -> bool: return flat(f.origin).distance_to(p) < 14.0) or plan().piers.any(func(w: Dictionary) -> bool: return Vector2(w.from[0], w.from[1]).distance_to(p) < 18.0) or out.any(func(w: Transform3D) -> bool: return flat(w.origin).distance_to(p) < 60.0): continue
		if p.distance_to(Vector2(-280, -290)) < 40.0 or p.distance_to(Vector2(-400, -290)) < 30.0: continue
		var w := Transform3D(Basis(Vector3.UP, atan2(-o.x, -o.y)), up(p - o * inland, WALK)); var free := MuseCityConfig.shore(w.origin) > inland * 0.7; var d := -inland		# not from a tongue of land with the sea on its other side as well
		while d < 9.0 and free:
			q.transform = Transform3D(w.basis, up(p + o * d, WALK + 0.95)); free = space.intersect_shape(q, 1).is_empty()
			if free and d < -1.5: var g := floor_at(space, up(p + o * d, WALK), 0.8, 0.8); free = not g.is_empty() and g.normal.y > 0.95
			d += 1.0
		if free: out.append(w); if out.size() >= most: break
	return out


## A spot off the quay, so many metres out from the wall, away from every way up.
static func off_quay(out: float, y: float, nth := 0) -> Vector3:
	var shore: Array = plan().shore; var n := shore.size(); var ways := Quay.ways(); var found := 0
	for i in range(0, n, 9):
		var p := Vector2(shore[i][0], shore[i][1]); var a := Vector2(shore[(i + n - 2) % n][0], shore[(i + n - 2) % n][1]); var c := Vector2(shore[(i + 2) % n][0], shore[(i + 2) % n][1]); var t := (c - a).normalized(); var o := Vector2(-t.y, t.x)
		if MuseCityConfig.shore(up(p + o * 2.0)) > 0.0: o = -o
		var at := up(p + o * out, y); if absf(MuseCityConfig.shore(at) + out) > 1.0 or ways.any(func(w: Dictionary) -> bool: return flat(w.ring).distance_to(p) < 16.0) or at.distance_to(Vector3(-280, y, -290)) < 40.0 or at.distance_to(Vector3(-400, y, -290)) < 30.0: continue
		if found == nth: return at
		found += 1
	return Vector3.INF


## From the end of the bridge along Bridge Street, round the roundabout as one should, and so many metres down Nibble Way, keeping right; and the same the other way.
static func into_town(far: float) -> Array[Vector2]:
	var ring: Array = plan().ring; var m := Vector2(ring[0], ring[1]); var on := side("Nibble Way").filter(func(p: Vector2) -> bool: return p.distance_to(m) > float(ring[2]) + 2.0)
	return _round(side("Bridge Street", true, 2.6).filter(func(p: Vector2) -> bool: return p.distance_to(m) > float(ring[2]) + 1.0), on.slice(0, int(far / 2.0)), m, (float(ring[2]) + float(ring[3])) * 0.5)
static func out_of_town(far: float) -> Array[Vector2]:
	var ring: Array = plan().ring; var m := Vector2(ring[0], ring[1]); var on := side("Nibble Way", true).filter(func(p: Vector2) -> bool: return p.distance_to(m) > float(ring[2]) + 2.0)
	return _round(on.slice(-int(far / 2.0)), side("Bridge Street", false, 2.6).filter(func(p: Vector2) -> bool: return p.distance_to(m) > float(ring[2]) + 1.0), m, (float(ring[2]) + float(ring[3])) * 0.5)
## Counterclockwise as seen on the map: with the middle on the left.
static func _round(from: Array, to: Array, m: Vector2, r: float) -> Array[Vector2]:
	var out: Array[Vector2] = []; out.assign(from); var a := (Vector2(from[-1]) - m).angle(); var b := (Vector2(to[0]) - m).angle(); var turn := fposmod(a - b, TAU); var n := maxi(int(turn / 0.22), 1)
	for i in range(1, n): out.append(m + Vector2.from_angle(a - turn * i / n) * r)
	for p: Vector2 in to: out.append(p)
	return out


## Where games have been saved on the island of 0.21 to 0.23: the walk along its water, and all over its sixty-four blocks, on the ground, on a step, on the roofs that were there, and up on its towers.
static func old_spots() -> PackedVector3Array:
	var out := PackedVector3Array(); var c := MuseCityConfig.CENTER
	for along in range(-238, 239, 2):
		for deep: float in [1.0, 2.0, 3.5, 5.0]:
			for side: float in [-1.0, 1.0]: out.append(Vector3(c.x + along, 3.4, c.z + side * (200.0 - deep))); out.append(Vector3(c.x + side * (240.0 - deep), 3.4, c.z + along * 200.0 / 240.0))
	for bx in range(-4, 4):
		for bz in range(-4, 4):
			for x in range(-24, 25, 3):
				for z in range(-20, 21, 3):
					var p := Vector3(c.x + (bx + 0.5) * 60.0 + x, 3.4, c.z + (bz + 0.5) * 50.0 + z); for y: float in [0.0, 1.3, 9.0]: out.append(p + Vector3.UP * y)
					if (x + z) % 4 == 0: out.append(p + Vector3.UP * (30.0 + 5.0 * absi(x) + absi(z)))
	return out


## On foot from one place to another, by the ways of the people of the city and over their crossings: [place, the crossing one is on when one gets there or -1], one after the other.
static func on_foot(from: Vector3, to: Vector3) -> Array:
	MuseCrowd.lay_ways(); var ways := MuseCrowd.ways; var a := MuseCrowd.nearest(from, 60.0); var b := MuseCrowd.nearest(to, 60.0); if a.is_empty() or b.is_empty(): return []
	var spots := [[a[0], fposmod(a[1], ways[a[0]].long)], [b[0], fposmod(b[1], ways[b[0]].long)]]; var on := {}; var next := {}		# where one way meets another: [way, how far along it]; what lies on each way; and where one gets from there: [spot, metres, crossing, which way round]
	for i in ways.size():
		for l: Array in ways[i].links:
			if i > int(l[1]): continue
			var m := spots.size(); spots.append([i, fposmod(l[0], ways[i].long)]); spots.append([l[1], fposmod(l[2], ways[l[1]].long)]); var d := ways[i].at(l[0]).distance_to(ways[l[1]].at(l[2])) + (8.0 if l[3] >= 0 else 0.1)
			(next.get_or_add(m, []) as Array).append([m + 1, d, l[3], 0]); (next.get_or_add(m + 1, []) as Array).append([m, d, l[3], 0])
	for k in spots.size(): (on.get_or_add(spots[k][0], []) as Array).append(k)
	for i: int in on:
		var row: Array = on[i]; row.sort_custom(func(p: int, q: int) -> bool: return spots[p][1] < spots[q][1])
		for k in row.size():
			var p: int = row[k]; var q: int = row[(k + 1) % row.size()]; if p == q: continue
			var d: float = fposmod(spots[q][1] - spots[p][1], ways[i].long); (next.get_or_add(p, []) as Array).append([q, d, -1, 1]); (next.get_or_add(q, []) as Array).append([p, d, -1, -1])
	var far := {0: 0.0}; var came := {}; var open := {0: true}
	while not open.is_empty():
		var u := -1; for k: int in open: if u < 0 or far[k] < far[u]: u = k
		open.erase(u); if u == 1: break
		for e: Array in next.get(u, []): if far[u] + e[1] < float(far.get(e[0], INF)): far[e[0]] = far[u] + e[1]; came[e[0]] = [u, e]; open[e[0]] = true
	if not came.has(1): return []
	var steps := []; var k := 1
	while k != 0: steps.append(came[k]); k = came[k][0]
	steps.reverse(); var out := [[ways[a[0]].at(a[1]), -1]]
	for s: Array in steps:
		var u: Array = spots[s[0]]; var e: Array = s[1]; var v: Array = spots[e[0]]
		if e[3] != 0: var w := ways[u[0]]; for p in w.bends(u[1], e[1], e[3], -MuseCrowd.TRACK * int(e[3])): out.append([p, -1])
		elif e[2] >= 0:
			var z: Dictionary = plan().zebras[e[2]]; var mid := MuseCityPlan.world(z.at, WALK); var over := Vector3(sin(float(z.yaw)), 0, cos(float(z.yaw))) * (float(z.half) + 0.45); if over.dot(ways[u[0]].at(u[1]) - mid) < 0.0: over = -over
			out.append([mid + over, -1]); out.append([mid - over, e[2]])
		out.append([ways[v[0]].at(v[1]), -1])
	return out
