class_name OverTheBridge extends RefCounted
## The way of the cars that drive by themselves, out of New Nibbling and home again. The one lane that goes round the whole island leaves the roundabout for Bridge Street and the bridge,
## turns round before the promenade of the old town, where streets are for feet, and comes back into the roundabout just behind the place where it left it. So it is still one lane, closed, and it crosses no other.
## On the bridge it keeps to the edge: whoever is faster gets past in the middle. Before the drawbridge it goes over to the rail altogether, so that whoever wants to jump has the road for themselves.

const KEEP := 3.6				# metres from the middle of the bridge to the middle of a car,
const WAIT := 4.9				# where one waits for the drawbridge,
const STREET := 3.2				# and in Bridge Street
const TURN := 4.4				# half as wide as the turn at the end,
const END := 17.0				# which begins so far before the end of the road
const FAST := 1.25				# there is more room than in town
const QUEUE := 46.0				# so many metres before the line they are at the rail already
const LINE := MuseBridge.LEAF + 14.4				# from the middle of the drawbridge to the middle of the first one that waits, with room before it for whoever goes to the lever,
const EDGE := MuseBridge.LEAF + 3.0				# and to where one still stands on firm ground right before the leaf
const MORE := 6					# cars, for the longer way


static func _v(q: Array) -> Vector2: return Vector2(q[0], q[1])
## The point of a lane that lies in that direction on the roundabout, or -1.
static func _on_ring(lane: MuseTraffic.Lane, ring: Vector2, to: float) -> int:
	for i in lane.points.size(): var o := lane.points[i] - ring; if absf(o.length() - 11.5) < 0.6 and absf(angle_difference(o.angle(), to)) < 0.07: return i
	return -1


## That lane with the way over the bridge in it, or any other lane as it is.
static func lay(lane: MuseTraffic.Lane) -> MuseTraffic.Lane:
	var plan := MuseCityPlan.read(); var ring := Vector2(plan.ring[0], plan.ring[1]); var street: Array = plan.roads.filter(func(r: Dictionary) -> bool: return r.name == "Bridge Street")[0].line
	var to := (_v(street[1]) - ring).angle(); var a := _on_ring(lane, ring, to + 0.6); var b := _on_ring(lane, ring, to - 0.6); if a < 0 or b < a: return lane
	# the middle of the road, from the roundabout to the old town
	var mid := Curve3D.new(); mid.bake_interval = 0.5
	for q: Array in street.slice(1): if float(q[0]) < MuseBridge.PATH[-1].x - 1.0: mid.add_point(Vector3(q[0], MuseCityConfig.STREET_Y, q[1]))
	var quay := 0.0; for i in range(MuseBridge.PATH.size() - 1, -1, -1): mid.add_point(MuseBridge.PATH[i]); if i == MuseBridge.PATH.size() - 1: quay = mid.get_baked_length()
	var long := mid.get_baked_length(); var last := long - END; var p := PackedVector2Array(); var draw := _draw()
	var soft := func(s: float) -> Vector3:
		var v := Vector3.ZERO; for k in range(-3, 4): v += mid.sample_baked(clampf(s + k * 1.6, 0.0, long))
		return v / 7.0
	var on := func(s: float, way: float) -> Vector2:		# way: 1 to the old town, -1 home
		var c: Vector3 = soft.call(s); var d: Vector3 = (soft.call(s + 1.5) - soft.call(s - 1.5)); var u := Vector2(d.x, d.z).normalized() * way; var z := -_z(draw, Vector2(c.x, c.z)) * way		# metres to go to the middle of the drawbridge
		var off := lerpf(STREET, KEEP, smoothstep(quay, quay + 25.0, s)); off = lerpf(off, WAIT, smoothstep(LINE + QUEUE + 18.0, LINE + QUEUE, z) * smoothstep(MuseBridge.LEAF - 6.0, LINE - 4.0, z)); off = lerpf(off, TURN, smoothstep(last - 20.0, last - 2.0, s))
		return Vector2(c.x, c.z) + Vector2(-u.y, u.x) * off
	for i in a + 1: p.append(lane.points[i])
	var s := 9.0; _bend(p, p[-1], (p[-1] - p[-2]).normalized(), on.call(s, 1.0), (on.call(s + 0.5, 1.0) - on.call(s, 1.0)).normalized())
	while s < last: p.append(on.call(s, 1.0)); s += 1.5
	var c: Vector3 = soft.call(last); var d: Vector3 = (soft.call(last + 1.5) - soft.call(last - 1.5)).normalized(); var u := Vector2(d.x, d.z).normalized(); var turned := p.size()
	for k in 13: var f := PI * k / 12.0; p.append(Vector2(c.x, c.z) + Vector2(-u.y, u.x) * TURN * cos(f) + u * TURN * sin(f))
	s = last - 1.5
	while s > 9.0: p.append(on.call(s, -1.0)); s -= 1.5
	var in_ := lane.points[b]; _bend(p, on.call(9.0, -1.0), (on.call(9.0, -1.0) - on.call(9.5, -1.0)).normalized(), in_, (lane.points[b + 1] - in_).normalized()); var back := p.size()
	for i in range(b, lane.points.size()): p.append(lane.points[i])
	# the same crossings as before, and the one at the end of Bridge Street, there and back
	var out := MuseTraffic.Lane.new(p); var skipped := lane.sums[b - 1] - out.sums[back - 1]; var stops := []; var mine := -1.0
	for i in lane.stops.size(): if lane.stops[i] < lane.sums[a]: stops.append([lane.stops[i], lane.which[i]])
	for way: int in 2:
		var k := out.sums[a] if way == 0 else out.sums[turned]; var till := k + 40.0 if way == 0 else out.sums[back]; var which := -1; var from := 0.0
		while k < till:
			var z := MuseTraffic.crossing(out.at(k)); k += 0.1
			if z >= 0 and which < 0: which = z; from = k
			elif z < 0 and which >= 0: break
		if which >= 0: mine = (from + k) * 0.5 - MuseTraffic.STRIPES - 3.0; stops.append([mine, which])
	for i in lane.stops.size(): if lane.stops[i] > lane.sums[b - 1]: stops.append([lane.stops[i] - skipped, lane.which[i]])
	out = MuseTraffic.Lane.new(p, stops)
	# how high the road is, how fast one goes, and where one waits for the drawbridge
	out.high.resize(p.size()); out.pace.resize(p.size()); var mat: Array = Data.read("city_dress/things").sets.doormat
	for i in p.size():
		var away := i > a and i < back; out.high[i] = _high(p[i], mat) if away else MuseTraffic.ROAD_Y; var w := smoothstep(MuseBridge.PATH[-1].x, MuseBridge.PATH[-1].x + 25.0, p[i].x) if away else 0.0
		out.pace[i] = lerpf(1.0, FAST, w) * lerpf(0.8, 1.0, smoothstep(6.0, 30.0, absf(out.sums[i] - out.sums[mini(turned + 6, p.size() - 1)]))) if away else 1.0
	out.away = Vector2(out.sums[a], out.sums[back - 1])
	for way: float in [-1.0, 1.0]:		# from the city, and home
		var g := []
		for far: float in [LINE, EDGE]:
			for i in range(a + 1, back - 1):
				var z0 := _z(draw, p[i]) * way; var z1 := _z(draw, p[i + 1]) * way; if z0 >= far and z1 < far: g.append(out.sums[i - 1] + p[i].distance_to(p[i + 1]) * (z0 - far) / (z0 - z1)); break
		if g.size() == 2: out.gates.append(Vector2(g[0], g[1]))
	return out


## From one direction into another, without a corner.
static func _bend(p: PackedVector2Array, a: Vector2, da: Vector2, b: Vector2, db: Vector2) -> void:
	var k := a.distance_to(b) * 0.38; var n := ceili(a.distance_to(b) / 1.3); for i in range(1, n): p.append(a.bezier_interpolate(a + da * k, b - db * k, b, float(i) / n))


## The middle of the drawbridge, and the way from there back to the old town.
static func _draw() -> Array: var a := MuseBridge.PATH[MuseBridge.DRAW]; var b := MuseBridge.PATH[MuseBridge.DRAW + 1]; var m := (a + b) * 0.5; return [Vector2(m.x, m.z), Vector2(a.x - b.x, a.z - b.z).normalized()]
static func _z(draw: Array, p: Vector2) -> float: return (p - (draw[0] as Vector2)).dot(draw[1])


## How high the road is there. The bridge lies on two triangles on either side of its middle, as MuseBridge.slab lays them; and on the first metres of the city somebody has put a doormat.
static func _high(p: Vector2, mat: Array) -> float:
	var best := MuseCityConfig.STREET_Y if p.x < MuseBridge.PATH[-1].x + 12.0 else -INF; var m := Basis(Vector3.UP, mat[3]).inverse() * (Vector3(p.x - mat[0], 0, p.y - mat[2]) / float(mat[4])); if absf(m.x) < 2.75 and absf(m.z) < 1.42: best += 0.045 * float(mat[4])
	for i in MuseBridge.PATH.size() - 1:
		for side: float in [-1.0, 1.0]:
			var a := MuseBridge.PATH[i]; var b := MuseBridge.PATH[i + 1]; var ea := MuseBridge.edge(i, side); var eb := MuseBridge.edge(i + 1, side)
			for t: Array in ([[ea, a, b], [ea, b, eb]] if side < 0.0 else [[a, ea, eb], [a, eb, b]]):
				if Geometry2D.point_is_inside_triangle(p, Vector2(t[0].x, t[0].z), Vector2(t[1].x, t[1].z), Vector2(t[2].x, t[2].z)):
					var y: Variant = Plane(t[0], t[1], t[2]).intersects_ray(Vector3(p.x, 60.0, p.y), Vector3.DOWN); if y != null: best = maxf(best, (y as Vector3).y)
	return (best if best > -INF else MuseBridge.deck_height_at(Vector3(p.x, 0, p.y))) + 0.01
