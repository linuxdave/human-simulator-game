extends RefCounted
## The edge of the city, and the ways back up from the water. Stone steps lie against the quay wall in the middle of every block, down to the left and to
## the right of one landing, and the old south ledge is a real slipway. So nobody in the water is further than half a block from a way out, whichever
## way they swim, and none of them needs a button. A big red and white lifebuoy marks each one. Everything stands on the sea bed: nobody can end up underneath.
## The same steps stand at four piers of the bridge, on both sides, for whoever hopped over its rail.

const PAVEMENT := MuseCityConfig.DECK_Y + 0.245		# where people walk: the top of the pavement that is drawn
const SHELF := MuseCityConfig.SEA_LEVEL - 0.85		# a broad step just under the surface, which a swimmer can stand on
const BED := -9.2
const BED_DEEP := -14.6		# under the bridge
const STEPS := 27
const TREAD := 0.36
const RISE := (PAVEMENT - SHELF) / STEPS
const WIDE := 2.4
const LANDING := 1.1			# half of it
const SHELF_LONG := 3.0
const SHELF_WIDE := 3.6
const PIERS: Array[int] = [2, 4, 6, 8]		# the spans of the bridge whose pier stands in deep water
const GAP := 3.0				# so long is the opening in the rail there
const SLIP_WIDE := 20.0
const SLIP_LONG := 22.0
const SLIP_END := -4.3


## Every way out: "feet" are where a swimmer heads for, "top" is dry pavement beside it, "ring" is where it is marked.
static func ways() -> Array[Dictionary]:
	if not _ways.is_empty(): return _ways
	var out: Array[Dictionary] = []
	for f: Transform3D in flights() + piers():
		var down := MuseCityConfig.SEA_LEVEL - f.origin.y; var foot := LANDING + _steps(f.origin.y) * TREAD + SHELF_LONG * 0.5
		out.append({"feet": [f * Vector3(foot, down, SHELF_WIDE * 0.5), f * Vector3(-foot, down, SHELF_WIDE * 0.5)], "landing": f * Vector3(0, 0, WIDE * 0.5), "top": f * Vector3(0, 0, -2.0), "ring": f * Vector3(0, down + 2.6, WIDE)})
	var c := MuseCityConfig.CENTER; var edge := c.z + MuseCityConfig.SIZE.y * 0.5
	out.append({"feet": [Vector3(c.x, MuseCityConfig.SEA_LEVEL, edge + SLIP_LONG - 2.0)], "landing": Vector3(c.x, PAVEMENT, edge + 1.0), "top": Vector3(c.x, PAVEMENT, edge - 3.0), "ring": Vector3(c.x, 0.0, edge)})
	_ways = out; return out
static var _ways: Array[Dictionary] = []


static func nearest(p: Vector3) -> Dictionary:
	var best := {}; var least := INF
	for w in ways():
		var d := Vector2(p.x - (w.ring as Vector3).x, p.z - (w.ring as Vector3).z).length_squared()
		if d < least: least = d; best = w
	return best


## Where they stand. In each one's own space x goes along the wall, y is up from the pavement and z leads away from the city.
static func flights() -> Array[Transform3D]:
	var out: Array[Transform3D] = []; var c := MuseCityConfig.CENTER; var half := MuseCityConfig.SIZE * 0.5
	for side: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
		var long := side.x == 0.0; var block := 60.0 if long else 50.0
		for i in range(-4, 4):
			var middle := c + side * (half.y if long else half.x) + (Vector3.RIGHT if long else Vector3.BACK) * (i + 0.5) * block
			out.append(Transform3D(Basis(Vector3.UP.cross(side), Vector3.UP, side), Vector3(middle.x, PAVEMENT, middle.z)))
	return out


## Those at the bridge: left and right of each of its deep piers, as high as the deck is there.
static func piers() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in PIERS:
		for side: float in [-1.0, 1.0]:
			var a := MuseBridge.edge(i, side); var b := MuseBridge.edge(i + 1, side); var along := b - a; along.y = 0.0; var away := along.normalized().cross(Vector3.UP) * side
			out.append(Transform3D(Basis(Vector3.UP.cross(away), Vector3.UP, away), (a + b) * 0.5))
	return out


## So many steps lead from that height down to just under the surface.
static func _steps(top: float) -> int: return ceili((top - SHELF) / RISE - 0.05)


static func build(parent: Node3D) -> void:
	var all := flights(); var mesh := _flight()
	# One MultiMesh a side: five draw calls for eight of them, and a side that is out of the picture costs nothing.
	for side in 4:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = 8
		for i in 8: mm.set_instance_transform(i, all[side * 8 + i])
		var mi := MultiMeshInstance3D.new(); mi.name = "QuaySteps%d" % side; mi.multimesh = mm; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; parent.add_child(mi)
	for f in all: _solid(parent, f, BED)
	var deep := piers(); var alike := {}
	for f in deep: (alike.get_or_add(snappedf(f.origin.y, 0.01), []) as Array).append(f); _solid(parent, f, BED_DEEP)
	for top: float in alike:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _flight(top, BED_DEEP, true); mm.instance_count = alike[top].size()
		for i in mm.instance_count: mm.set_instance_transform(i, alike[top][i])
		var mi := MultiMeshInstance3D.new(); mi.name = "PierSteps%d" % roundi(top * 100.0); mi.multimesh = mm; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; parent.add_child(mi)
	_slipway(parent)


static func _solid(parent: Node3D, f: Transform3D, bed: float) -> void:
	var body := StaticBody3D.new(); body.name = "QuaySteps"; body.collision_layer = 1; body.collision_mask = 0; body.transform = f; parent.add_child(body)
	var top := f.origin.y; var low := bed - top; var shelf := -_steps(top) * RISE; var foot := LANDING + _steps(top) * TREAD; var end := _dry(top)
	_hull(body, [Vector2(-foot, low), Vector2(-foot, shelf), Vector2(-LANDING, 0), Vector2(LANDING, 0), Vector2(foot, shelf), Vector2(foot, low)], 0.0, WIDE)
	_hull(body, [Vector2(-LANDING, 0), Vector2(-LANDING, 1.0), Vector2(LANDING, 1.0), Vector2(LANDING, 0)], WIDE - 0.12, WIDE)
	for m: float in [-1.0, 1.0]:
		_hull(body, [Vector2(m * (foot - 0.4), shelf), Vector2(m * (foot + SHELF_LONG), shelf), Vector2(m * (foot + SHELF_LONG), low), Vector2(m * (foot - 0.4), low)], 0.0, SHELF_WIDE)
		# The handrail, down to the water. It stops there, so the steps can also be reached from the side.
		_hull(body, [Vector2(m * LANDING, 0), Vector2(m * LANDING, 1.0), Vector2(m * (LANDING + end), _slope(end) + 1.0), Vector2(m * (LANDING + end), _slope(end))], WIDE - 0.12, WIDE)


## A slice of the given outline, from z0 to z1.
static func _hull(body: StaticBody3D, outline: Array, z0: float, z1: float) -> void:
	var pts := PackedVector3Array(); for q: Vector2 in outline: pts.append(Vector3(q.x, q.y, z0)); pts.append(Vector3(q.x, q.y, z1))
	var hull := ConvexPolygonShape3D.new(); hull.points = pts; var c := CollisionShape3D.new(); c.shape = hull; body.add_child(c)


## The slope that feet follow, so far down the steps, and how far down them the water begins.
static func _slope(s: float) -> float: return -RISE / TREAD * s
static func _dry(top: float) -> float: return (top - MuseCityConfig.SEA_LEVEL) * TREAD / RISE - 0.5


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var n := (c - a).cross(b - a).normalized()
	for p: Vector3 in [a, b, c, a, c, d]: st.set_normal(n); st.add_vertex(p)
## The same on the right (1) or, as in a mirror, on the left (-1) of the landing.
static func _both(st: SurfaceTool, m: float, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var t := Transform3D(Basis.from_scale(Vector3(m, 1, 1)), Vector3(m * LANDING, 0, 0))
	if m > 0.0: _quad(st, t * a, t * b, t * c, t * d)
	else: _quad(st, t * a, t * d, t * c, t * b)


## Those at the bridge have a back too: there is no wall behind them, and one can swim round underneath the deck.
static func _flight(top := PAVEMENT, bed := BED, free := false) -> ArrayMesh:
	var steps := _steps(top); var rise := RISE; var low := bed - top; var shelf := -steps * rise; var mesh := ArrayMesh.new(); var a := steps * TREAD; var b := a + SHELF_LONG; var last := -rise * (steps - 0.5)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(MuseMaterialFactory.quay())
	var paint := SurfaceTool.new(); paint.begin(Mesh.PRIMITIVE_TRIANGLES); paint.set_material(MuseMaterialFactory.mat("quay_edge", Color(0.98, 0.80, 0.16), 0.6, 0.0, 0.12))
	_quad(st, Vector3(-LANDING, 0, 0), Vector3(LANDING, 0, 0), Vector3(LANDING, 0, WIDE), Vector3(-LANDING, 0, WIDE)); _quad(st, Vector3(-LANDING, 0, WIDE), Vector3(LANDING, 0, WIDE), Vector3(LANDING, low, WIDE), Vector3(-LANDING, low, WIDE))
	for m: float in [-1.0, 1.0]:
		var before := 0.0
		for k in steps + 1:		# every step is half a riser off the slope that people walk on, up or down
			var y := 0.0 if k == 0 else -rise * (k - 0.5); var from := (k - 1) * TREAD; var to := k * TREAD
			if k > 0:
				_both(st, m, Vector3(from, before, 0), Vector3(from, y, 0), Vector3(from, y, WIDE), Vector3(from, before, WIDE)); _both(st, m, Vector3(from, y, 0), Vector3(to, y, 0), Vector3(to, y, WIDE), Vector3(from, y, WIDE)); _both(st, m, Vector3(from, y, WIDE), Vector3(to, y, WIDE), Vector3(to, low, WIDE), Vector3(from, low, WIDE))
			_both(paint, m, Vector3(to - 0.08, y + 0.006, 0.04), Vector3(to + 0.006, y + 0.006, 0.04), Vector3(to + 0.006, y + 0.006, WIDE - 0.14), Vector3(to - 0.08, y + 0.006, WIDE - 0.14))
			_both(paint, m, Vector3(to + 0.006, y + 0.006, 0.04), Vector3(to + 0.006, y - 0.06, 0.04), Vector3(to + 0.006, y - 0.06, WIDE - 0.14), Vector3(to + 0.006, y + 0.006, WIDE - 0.14)); before = y
		_both(st, m, Vector3(a, last, 0), Vector3(a, shelf, 0), Vector3(a, shelf, WIDE), Vector3(a, last, WIDE)); _both(st, m, Vector3(a, shelf, 0), Vector3(b, shelf, 0), Vector3(b, shelf, SHELF_WIDE), Vector3(a, shelf, SHELF_WIDE)); _both(st, m, Vector3(a, shelf, SHELF_WIDE), Vector3(b, shelf, SHELF_WIDE), Vector3(b, low, SHELF_WIDE), Vector3(a, low, SHELF_WIDE))
		if free: for k in range(1, steps + 1): _both(st, m, Vector3(k * TREAD, -rise * (k - 0.5), 0), Vector3((k - 1) * TREAD, -rise * (k - 0.5), 0), Vector3((k - 1) * TREAD, low, 0), Vector3(k * TREAD, low, 0))
		if free: _both(st, m, Vector3(b, shelf, 0), Vector3(a, shelf, 0), Vector3(a, low, 0), Vector3(b, low, 0)); _both(st, m, Vector3.ZERO, Vector3(-LANDING, 0, 0), Vector3(-LANDING, low, 0), Vector3(0, low, 0))
		_both(st, m, Vector3(b, shelf, 0), Vector3(b, low, 0), Vector3(b, low, SHELF_WIDE), Vector3(b, shelf, SHELF_WIDE)); _both(st, m, Vector3(a, shelf, WIDE), Vector3(a, shelf, SHELF_WIDE), Vector3(a, low, SHELF_WIDE), Vector3(a, low, WIDE))
	st.commit(mesh); paint.commit(mesh)
	var steel := SurfaceTool.new(); steel.begin(Mesh.PRIMITIVE_TRIANGLES); var end := _dry(top); var z := WIDE - 0.06
	for h: float in [0.52, 1.0]:
		_bar(steel, Vector3(-LANDING, h, z), Vector3(LANDING, h, z))
		for m: float in [-1.0, 1.0]: _bar(steel, Vector3(m * LANDING, h, z), Vector3(m * (LANDING + end), _slope(end) + h, z))
	for m: float in [-1.0, 1.0]:
		for s: float in [0.0, end * 0.25, end * 0.5, end * 0.75, end]: _bar(steel, Vector3(m * (LANDING + s), _slope(s) - 0.12, z), Vector3(m * (LANDING + s), _slope(s) + 1.02, z))
	steel.generate_normals(); steel.set_material(MuseMaterialFactory.metal(1)); steel.commit(mesh)
	_buoy(mesh, Vector3(0, MuseCityConfig.SEA_LEVEL - top + 2.6, WIDE + 0.13), 0.78, 0.21)
	return mesh


## A square bar between two points.
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, thick := 0.065) -> void:
	var box := BoxMesh.new(); box.size = Vector3(thick, thick, a.distance_to(b) + thick * 0.5); var d := (b - a).normalized()
	st.append_from(box, 0, Transform3D(Basis.looking_at(d, Vector3.RIGHT if absf(d.y) > 0.9 else Vector3.UP), (a + b) * 0.5))


## The lifebuoy: a red ring with four white bands, facing out to sea.
static func _buoy(mesh: ArrayMesh, at: Vector3, big: float, thick: float) -> void:
	for white in 2:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(MuseMaterialFactory.mat("buoy_white" if white else "buoy_red", Color(0.97, 0.97, 0.95) if white else Color(0.93, 0.16, 0.10), 0.45, 0.0, 0.30))
		var r := thick * (1.10 if white else 1.0)
		for band in 4:
			var from := band * PI * 0.5 + (0.0 if white else 0.42); var arc := 0.42 if white else PI * 0.5 - 0.42; var n := 3 if white else 7
			for i in n:
				for j in 10:
					var ring := func(u: int, w: int) -> Array:
						var p := from + arc * u / n; var q := TAU * w / 10.0; var spoke := Vector3(cos(p), sin(p), 0.0); var normal := spoke * cos(q) + Vector3.BACK * sin(q); return [at + spoke * big + normal * r, normal]
					var a: Array = ring.call(i, j); var b: Array = ring.call(i + 1, j); var c: Array = ring.call(i + 1, j + 1); var d: Array = ring.call(i, j + 1)
					for v: Array in [a, c, b, a, d, c]: st.set_normal(v[1]); st.add_vertex(v[0])
		st.commit(mesh)


## The south ledge was to be "a quay ramp: boats beach here, players walk up", but it lay 0.9 m below the pavement and 5 m above the water. Now it does what it says, for cars as well.
static func _slipway(parent: Node3D) -> void:
	var c := MuseCityConfig.CENTER; var at := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(c.x + SLIP_WIDE * 0.5, PAVEMENT, c.z + MuseCityConfig.SIZE.y * 0.5)); var low := BED - PAVEMENT; var end := SLIP_END - PAVEMENT
	var body := StaticBody3D.new(); body.name = "Slipway"; body.collision_layer = 1; body.collision_mask = 0; body.transform = at; parent.add_child(body); _hull(body, [Vector2(0, 0), Vector2(SLIP_LONG, end), Vector2(SLIP_LONG, low), Vector2(0, low)], 0.0, SLIP_WIDE)
	var mesh := ArrayMesh.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(MuseMaterialFactory.quay()); var w := SLIP_WIDE; var l := SLIP_LONG
	_quad(st, Vector3(0, 0, 0), Vector3(l, end, 0), Vector3(l, end, w), Vector3(0, 0, w)); _quad(st, Vector3(0, 0, w), Vector3(l, end, w), Vector3(l, low, w), Vector3(0, low, w)); _quad(st, Vector3(l, end, 0), Vector3(0, 0, 0), Vector3(0, low, 0), Vector3(l, low, 0)); _quad(st, Vector3(l, end, 0), Vector3(l, low, 0), Vector3(l, low, w), Vector3(l, end, w)); st.commit(mesh)
	var paint := SurfaceTool.new(); paint.begin(Mesh.PRIMITIVE_TRIANGLES); paint.set_material(MuseMaterialFactory.mat("quay_edge", Color(0.98, 0.80, 0.16), 0.6, 0.0, 0.12)); var up := Vector3(0, 0.012, 0)
	for z: float in [0.25, w - 0.55]: _quad(paint, up + Vector3(0, 0, z), up + Vector3(l, end, z), up + Vector3(l, end, z + 0.3), up + Vector3(0, 0, z + 0.3))
	paint.commit(mesh)
	for z: float in [-1.2, w + 1.2]:		# one at each side, on the wall. In this space the wall faces +x
		var ring := ArrayMesh.new(); _buoy(ring, Vector3.ZERO, 0.68, 0.19); var r := MeshInstance3D.new(); r.mesh = ring; r.transform = at * Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(0.16, MuseCityConfig.SEA_LEVEL - PAVEMENT + 2.6, z)); parent.add_child(r)
	var mi := MeshInstance3D.new(); mi.name = "SlipwayMesh"; mi.mesh = mesh; mi.transform = at; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; parent.add_child(mi)
