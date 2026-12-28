extends RefCounted
## The ways back up from the water. Where the wall of the quay is straight, stone steps lie against it, down to the left and to the right of one landing; where something has
## bitten into the island, they lead straight out from it; and in the south there is a beach. Nobody in the water is further than fifty metres from a way out, whichever way they swim,
## and none of them needs a button. Big red and white lifebuoys mark each one. Everything stands on the sea bed: nobody can end up underneath.
## The same steps stand at four piers of the bridge, on both sides, for whoever hopped over its rail.

const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
const PAVEMENT := MuseCityConfig.WALK_Y		# where people walk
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
const PORCH := 1.3				# how far the landing reaches out where the steps lead straight out to sea
const HALF := 1.25				# and half of how wide they are there
const BAY := Vector2(-580.0, -484.0)		# the beach fills the bay between these two, from west to east; beyond them its sand runs out along the wall, down under the water
const RUN := 14.0
const LEAN := 0.30				# how far it goes down for every metre away from the wall


## Every way out: "feet" are where a swimmer heads for, "top" is dry pavement beside it, "ring" is where it is marked.
static func ways() -> Array[Dictionary]:
	if not _ways.is_empty(): return _ways
	var out: Array[Dictionary] = []
	for f: Transform3D in flights() + piers():
		var down := MuseCityConfig.SEA_LEVEL - f.origin.y; var foot := LANDING + _steps(f.origin.y) * TREAD + SHELF_LONG * 0.5
		out.append({"feet": [f * Vector3(foot, down, SHELF_WIDE * 0.5), f * Vector3(-foot, down, SHELF_WIDE * 0.5)], "landing": f * Vector3(0, 0, WIDE * 0.5), "top": f * Vector3(0, 0, -2.0), "ring": f * Vector3(0, down + 2.6, WIDE)})
	for f: Transform3D in flights("out"):
		var down := MuseCityConfig.SEA_LEVEL - PAVEMENT; out.append({"feet": [f * Vector3(0, down, PORCH + STEPS * TREAD + SHELF_LONG * 0.5)], "landing": f * Vector3(0, 0, PORCH * 0.6), "top": f * Vector3(0, 0, -2.0), "ring": f * Vector3(0, down + 2.6, 0.2)})
	for q: Array in MuseCityPlan.read().get("beach", []):
		var up := Vector3(q[2], PAVEMENT, q[3]); if MuseCityConfig.shore(up) < 1.0: up = MuseCityConfig.climb(MuseCityConfig.SHORE, Vector3(q[0], PAVEMENT, q[1]), 2.6)		# straight up the sand, where that line of the plan ends in the water: the huts stand beside it
		out.append({"feet": [Vector3(q[0], MuseCityConfig.SEA_LEVEL, q[1])], "landing": up, "top": up, "ring": Vector3(q[0], 0.0, q[1])})
	_ways = out; return out
static var _ways: Array[Dictionary] = []


static func nearest(p: Vector3) -> Dictionary:
	var best := {}; var least := INF
	for w in ways():
		var d := Vector2(p.x - (w.ring as Vector3).x, p.z - (w.ring as Vector3).z).length_squared()
		if d < least: least = d; best = w
	return best


## Where they stand. In each one's own space x goes along the wall, y is up from the pavement and z leads away from the city.
static func flights(kind := "wall") -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for f: Dictionary in MuseCityPlan.read().flights: if f.kind == kind: out.append(Transform3D(Basis(Vector3.UP, float(f.yaw)), MuseCityPlan.world(f.at, PAVEMENT)))
	return out


## How high the sand of the beach lies at a spot, or -INF where there is none: level with the pavement at the wall, under water twenty metres out.
static func sand(x: float, z: float) -> float:
	var aside := maxf(maxf(BAY.x - x, x - BAY.y), 0.0); if aside > RUN + 4.0 or z < -330.0 or z > -240.0: return -INF
	var out := -MuseCityConfig.field(MuseCityConfig.SHORE, x, z); if out < -1.7: return -INF
	var y := PAVEMENT - 0.04 - (absf(out) * (LEAN if out > 0.0 else 0.5)) - aside * 0.5 - maxf(out - 25.0, 0.0) * 0.30; return y if y > BED - 0.8 else -INF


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
	_ways = []; var wall := _flight(); var straight := _outward()
	for f in flights(): _show(parent, wall, f, "QuaySteps"); _solid(parent, f, BED)
	for f in flights("out"): _show(parent, straight, f, "QuayStairs"); _solid_out(parent, f)
	var alike := {}
	for f in piers():
		var top := snappedf(f.origin.y, 0.01); if not alike.has(top): alike[top] = _flight(f.origin.y, BED_DEEP, true)
		_show(parent, alike[top], f, "PierSteps"); _solid(parent, f, BED_DEEP)
	for q: Dictionary in MuseCityPlan.read().piers: _jetty(parent, q)
	_beach(parent)


## The sand, metre by metre: what one sees and what one walks on are the same triangles.
static func _beach(parent: Node3D) -> void:
	var from := Vector2(BAY.x - RUN - 4.0, -330.0); var wide := int(BAY.y - BAY.x + 2.0 * RUN + 8.0) + 1; var deep := 90; var at := PackedInt32Array(); at.resize(wide * deep); var v := PackedVector3Array(); var n := PackedVector3Array(); var idx := PackedInt32Array(); var faces := PackedVector3Array()
	for j in deep:
		for i in wide:
			var x := from.x + i; var z := from.y + j; var y := sand(x, z); at[j * wide + i] = v.size() if y > -INF else -1; if y == -INF: continue
			var e := maxf(sand(x + 0.7, z), y - 1.0) - maxf(sand(x - 0.7, z), y - 1.0); var s := maxf(sand(x, z + 0.7), y - 1.0) - maxf(sand(x, z - 0.7), y - 1.0); v.append(Vector3(x, y, z)); n.append(Vector3(-e, 1.4, -s).normalized())
	for j in deep - 1:
		for i in wide - 1:
			var a := at[j * wide + i]; var b := at[j * wide + i + 1]; var c := at[(j + 1) * wide + i + 1]; var d := at[(j + 1) * wide + i]; if mini(mini(a, b), mini(c, d)) < 0: continue
			for k: int in [a, b, c, a, c, d]: idx.append(k); faces.append(v[k])
	var parts := []; parts.resize(Mesh.ARRAY_MAX); parts[Mesh.ARRAY_VERTEX] = v; parts[Mesh.ARRAY_NORMAL] = n; parts[Mesh.ARRAY_INDEX] = idx; var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	var look := ShaderMaterial.new(); look.resource_name = "beach sand"; look.shader = preload("res://shaders/city_beach.gdshader"); var home := "res://assets/city_dress/"; var wild := "res://assets/terrain/"
	for q: Array in [["ground", home + "ground_color.webp"], ["relief", home + "ground_surface.webp"], ["lamp_map", home + "lamps.png"], ["wild_color", wild + "ground_color.webp"], ["wild_surface", wild + "ground_surface.webp"]]: look.set_shader_parameter(q[0], load(q[1]))
	var m := MeshInstance3D.new(); m.name = "Beach"; m.mesh = mesh; m.material_override = look; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; parent.add_child(m)
	var body := StaticBody3D.new(); body.name = "Beach"; body.collision_layer = 1; body.collision_mask = 0; var shape := ConcavePolygonShape3D.new(); shape.set_faces(faces); body.shape_owner_add_shape(body.create_shape_owner(body), shape); parent.add_child(body)


static func _show(parent: Node3D, mesh: Mesh, at: Transform3D, what: String) -> void: var m := MeshInstance3D.new(); m.name = what; m.mesh = mesh; m.transform = at; m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; m.visibility_range_end = 340.0; m.visibility_range_end_margin = 10.0; parent.add_child(m)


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
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(DressGround.material(DressGround.QUAY))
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


## Straight out from the wall: a landing, steps down between two rails, and the broad step under water. Free on three sides, down to the bed.
static func _outward() -> ArrayMesh:
	var mesh := ArrayMesh.new(); var low := BED - PAVEMENT; var shelf := -STEPS * RISE; var a := PORCH + STEPS * TREAD; var b := a + SHELF_LONG; var w := HALF; var s := w + 0.55
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(DressGround.material(DressGround.QUAY)); var paint := SurfaceTool.new(); paint.begin(Mesh.PRIMITIVE_TRIANGLES); paint.set_material(MuseMaterialFactory.mat("quay_edge", Color(0.98, 0.80, 0.16), 0.6, 0.0, 0.12)); var before := 0.0
	_quad(st, Vector3(-w, 0, -0.02), Vector3(w, 0, -0.02), Vector3(w, 0, PORCH), Vector3(-w, 0, PORCH)); for m: float in [-1.0, 1.0]: _wall(st, Vector3(m * w, 0, 0), Vector3(m * w, 0, PORCH), low, m)
	for k in STEPS + 1:
		var y := 0.0 if k == 0 else -RISE * (k - 0.5); var from := PORCH + (k - 1) * TREAD; var to := PORCH + k * TREAD
		if k > 0:
			_quad(st, Vector3(-w, before, from), Vector3(w, before, from), Vector3(w, y, from), Vector3(-w, y, from)); _quad(st, Vector3(-w, y, from), Vector3(w, y, from), Vector3(w, y, to), Vector3(-w, y, to)); for m: float in [-1.0, 1.0]: _wall(st, Vector3(m * w, y, from), Vector3(m * w, y, to), low, m)
		var e := w - 0.12; _quad(paint, Vector3(-e, y + 0.006, to - 0.08), Vector3(e, y + 0.006, to - 0.08), Vector3(e, y + 0.006, to + 0.006), Vector3(-e, y + 0.006, to + 0.006)); _quad(paint, Vector3(-e, y + 0.006, to + 0.006), Vector3(e, y + 0.006, to + 0.006), Vector3(e, y - 0.06, to + 0.006), Vector3(-e, y - 0.06, to + 0.006)); before = y
	_quad(st, Vector3(-w, before, a), Vector3(w, before, a), Vector3(w, shelf, a), Vector3(-w, shelf, a)); _quad(st, Vector3(-s, shelf, a), Vector3(s, shelf, a), Vector3(s, shelf, b), Vector3(-s, shelf, b)); _quad(st, Vector3(-s, shelf, b), Vector3(s, shelf, b), Vector3(s, low, b), Vector3(-s, low, b)); _quad(st, Vector3(s, shelf, a), Vector3(-s, shelf, a), Vector3(-s, low, a), Vector3(s, low, a))
	for m: float in [-1.0, 1.0]: _wall(st, Vector3(m * s, shelf, a), Vector3(m * s, shelf, b), low, m)
	st.commit(mesh); paint.commit(mesh); var steel := SurfaceTool.new(); steel.begin(Mesh.PRIMITIVE_TRIANGLES); var end := _dry(PAVEMENT)
	for m: float in [-1.0, 1.0]:
		var x := m * (w - 0.06)
		for h: float in [0.52, 1.0]: _bar(steel, Vector3(x, h, 0.05), Vector3(x, h, PORCH)); _bar(steel, Vector3(x, h, PORCH), Vector3(x, _slope(end) + h, PORCH + end))
		for u: float in [-PORCH + 0.08, 0.0, end * 0.25, end * 0.5, end * 0.75, end]: var y := _slope(maxf(u, 0.0)); _bar(steel, Vector3(x, y - 0.12, PORCH + u), Vector3(x, y + 1.02, PORCH + u))
	steel.generate_normals(); steel.set_material(MuseMaterialFactory.metal(1)); steel.commit(mesh); for m: float in [-1.0, 1.0]: _buoy(mesh, Vector3(m * (w + 1.15), MuseCityConfig.SEA_LEVEL - PAVEMENT + 2.6, 0.16), 0.68, 0.19)
	return mesh


## A side wall under an edge that runs along z.
static func _wall(st: SurfaceTool, a: Vector3, b: Vector3, low: float, m: float) -> void:
	if m > 0.0: _quad(st, b, a, Vector3(a.x, low, a.z), Vector3(b.x, low, b.z))
	else: _quad(st, a, b, Vector3(b.x, low, b.z), Vector3(a.x, low, a.z))


static func _solid_out(parent: Node3D, f: Transform3D) -> void:
	var t := f * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO); var body := StaticBody3D.new(); body.name = "QuayStairs"; body.collision_layer = 1; body.collision_mask = 0; body.transform = t; parent.add_child(body)		# there x leads out and z to the left
	var low := BED - PAVEMENT; var shelf := -STEPS * RISE; var a := PORCH + STEPS * TREAD; var end := _dry(PAVEMENT); var w := HALF
	_hull(body, [Vector2(-0.02, low), Vector2(-0.02, 0), Vector2(PORCH, 0), Vector2(a, shelf), Vector2(a, low)], -w, w); _hull(body, [Vector2(a - 0.4, shelf), Vector2(a + SHELF_LONG, shelf), Vector2(a + SHELF_LONG, low), Vector2(a - 0.4, low)], -w - 0.55, w + 0.55)
	for m: float in [-1.0, 1.0]: var z0 := minf(m * w, m * (w - 0.12)); _hull(body, [Vector2(0.05, 0), Vector2(0.05, 1.0), Vector2(PORCH, 1.0), Vector2(PORCH, 0)], z0, z0 + 0.12); _hull(body, [Vector2(PORCH, 0), Vector2(PORCH, 1.0), Vector2(PORCH + end, _slope(end) + 1.0), Vector2(PORCH + end, _slope(end))], z0, z0 + 0.12)


## A round platform on piles with a landing on it, and a gangway of planks out to it.
static func _jetty(parent: Node3D, q: Dictionary) -> void:
	var at := MuseCityPlan.world(q.at, PAVEMENT); var from := MuseCityPlan.world(q.from, PAVEMENT); var to := MuseCityPlan.world(q.to, PAVEMENT); var r: float = q.r; var k := MuseKit.new(); var n := 48; const RIM := 0.20
	k.use(S.SETTS_BIG, S.OWN, Color(0.60, 0.575, 0.53)); k.lathe(PackedVector2Array([Vector2(r - 0.42, 0.0), Vector2(6.9, 0.0)]), Vector3.ZERO, n); k.use(S.DIRT, S.OWN, Color(0.30, 0.29, 0.28)); k.lathe(PackedVector2Array([Vector2(6.95, 0.0), Vector2(0.0, 0.0)]), Vector3.ZERO, 32)
	k.use(S.ASHLAR, S.OWN, Color(0.66, 0.645, 0.61)); k.lathe(PackedVector2Array([Vector2(r - 1.2, -1.15), Vector2(r - 0.05, -0.62), Vector2(r, -0.55), Vector2(r, RIM - 0.03), Vector2(r - 0.04, RIM), Vector2(r - 0.40, RIM), Vector2(r - 0.42, RIM - 0.02), Vector2(r - 0.42, 0.0)]), Vector3.ZERO, n); k.use(S.SMOOTH, S.OWN, Color(0.34, 0.335, 0.32)); k.lathe(PackedVector2Array([Vector2(0.0, -1.15), Vector2(r - 1.2, -1.15)]), Vector3.ZERO, n)
	var body := StaticBody3D.new(); body.name = "Jetty" + String(q.name); body.collision_layer = 1; body.collision_mask = 0; parent.add_child(body); body.position = at; var disc := CylinderShape3D.new(); disc.radius = r; disc.height = 1.15; var o := body.create_shape_owner(body); body.shape_owner_set_transform(o, Transform3D(Basis(), Vector3(0, -0.575, 0))); body.shape_owner_add_shape(o, disc)
	for i in 9:		# piles, with a collar of weed where the water stands
		var d := Vector3.ZERO if i == 8 else Vector3(cos(TAU * (i + 0.5) / 8.0), 0, sin(TAU * (i + 0.5) / 8.0)) * (r - 2.4); k.use(S.COURSED, S.OWN, Color(0.47, 0.455, 0.42)); k.lathe(PackedVector2Array([Vector2(0.62, BED - PAVEMENT), Vector2(0.55, -1.15)]), d, 14); k.use(S.DIRT, S.OWN, Color(0.10, 0.145, 0.07)); var sea := MuseCityConfig.SEA_LEVEL - PAVEMENT; k.lathe(PackedVector2Array([Vector2(0.60, sea - 0.9), Vector2(0.66, sea - 0.2), Vector2(0.60, sea + 0.55)]), d, 14); k.hard(d + Vector3(-0.5, BED - PAVEMENT, -0.5), d + Vector3(0.5, -1.1, 0.5))
	# the rim is open where the gangway arrives
	var way := to - at; way.y = 0.0; way = way.normalized(); var a0 := atan2(way.x, way.z); var gap := 1.75 / r; var parts := 40
	for i in parts: var a := a0 + gap + (TAU - gap * 2.0) * (i + 0.5) / parts; k.hard_at(Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * (r - 0.21) + Vector3(0, RIM * 0.5, 0)), Vector3((TAU - gap * 2.0) * r / parts + 0.02, RIM, 0.42))
	k.xf = Transform3D(Basis(Vector3.UP, a0), Vector3.ZERO); k.use(S.ASHLAR, S.OWN, Color(0.62, 0.605, 0.57)); k.quad(Vector3(-1.75, 0.0, r + 0.02), Vector3(1.75, 0.0, r + 0.02), Vector3(1.75, RIM + 0.012, r - 0.22), Vector3(-1.75, RIM + 0.012, r - 0.22)); k.quad(Vector3(-1.75, RIM + 0.012, r - 0.22), Vector3(1.75, RIM + 0.012, r - 0.22), Vector3(1.75, 0.0, r - 0.80), Vector3(-1.75, 0.0, r - 0.80)); k.hull(PackedVector2Array([Vector2(-1.75, r + 0.02), Vector2(1.75, r + 0.02), Vector2(1.75, r - 0.80), Vector2(-1.75, r - 0.80)]), -0.2, 0.012)
	# the gangway: planks on beams, a rail on both sides, piles every four metres
	var long := from.distance_to(to) + 1.2; var b := Transform3D(Basis(Vector3.UP, atan2((from - to).x, (from - to).z)), to - at); k.xf = b; var planks := roundi(long / 0.24); var dice := RandomNumberGenerator.new(); dice.seed = hash(q.name)
	for i in planks: var z := -0.35 + long * i / planks; k.use(S.PLANKS, S.OWN, Color(0.46, 0.36, 0.26).lightened(dice.randf() * 0.10)); k.block(Vector3(-1.62 + dice.randf_range(-0.03, 0.03), -0.06, z), Vector3(1.62 + dice.randf_range(-0.03, 0.03), 0.0, z + long / planks - 0.014))
	k.use(S.PLANKS, S.OWN, Color(0.30, 0.235, 0.17)); for x: float in [-1.3, 0.0, 1.3]: k.block(Vector3(x - 0.09, -0.34, -0.3), Vector3(x + 0.09, -0.06, long - 0.35))
	k.hard(Vector3(-1.62, -0.34, -0.35), Vector3(1.62, 0.0, long - 0.35)); var posts := maxi(roundi((long - 1.2) / 2.0), 1)
	for x: float in [-1.56, 1.56]:
		for i in posts + 1:
			var z := 0.15 + (long - 1.5) * i / posts; k.use(S.PLANKS, S.OWN, Color(0.36, 0.28, 0.20)); k.block(Vector3(x - 0.06, -0.36, z - 0.06), Vector3(x + 0.06, 1.04, z + 0.06)); if i % 2 == 0: k.rod(Vector3(x, BED - PAVEMENT, z), 0.17, -BED + PAVEMENT - 0.3, 9, 0.15); k.hard(Vector3(x - 0.15, BED - PAVEMENT, z - 0.15), Vector3(x + 0.15, -0.3, z + 0.15))
		k.use(S.PLANKS, S.OWN, Color(0.42, 0.33, 0.24)); k.block(Vector3(x - 0.075, 1.0, 0.05), Vector3(x + 0.075, 1.06, long - 1.25)); k.use(S.CLOTH, S.OWN, Color(0.62, 0.53, 0.38)); for h: float in [0.34, 0.68]: k.bar(Vector3(x, h, 0.1), Vector3(x, h, long - 1.35), 0.032)
		k.hard(Vector3(x - 0.08, 0, 0.05), Vector3(x + 0.08, 1.06, long - 1.25))
	# lamps, knee-high, and four posts for ropes
	k.xf = Transform3D()
	for i in 12: var a := a0 + TAU * (i + 0.5) / 12.0; MuseSquare.light(k, Vector3(sin(a), 0, cos(a)) * (r - 0.95))
	for i in 4: var a := a0 + PI * 0.5 * i + PI * 0.25; MuseSquare.bollard(k, Vector3(sin(a), 0, cos(a)) * (r - 1.75))
	var m := MeshInstance3D.new(); m.name = "Jetty"; m.mesh = k.mesh(); m.position = at; m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; m.visibility_range_end = 420.0; parent.add_child(m); MuseKit.boxes(body, k.solid); MuseKit.prisms(body, k.hulls)
