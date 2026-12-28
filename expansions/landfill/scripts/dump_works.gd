class_name DumpWorks extends Node3D
## Everything that was built: the bridge, the gate, the hall, the machines, the tanks of the Number Two Works. One mesh each, and beside it the plain shapes that make it solid.
## Where things stand is worked out by tools/landfill/place.py; what they look like and what is solid about them by tools/landfill/works_*.py.

const CROWD := {"fence": 90.0, "lamp": 260.0, "vent": 150.0, "slab_a": 170.0, "slab_b": 170.0, "slab_c": 170.0, "bale_tins": 190.0, "bale_card": 190.0, "bale_plastic": 190.0, "reeds": 95.0, "weed_a": 60.0, "weed_b": 52.0}		# many of a kind: drawn together, square by square, and how far
const MOVES := ["wheel", "manhole_lid"]			# these are put in by whoever moves them
const SOFT := ["reeds", "weed_a", "weed_b"]		# one walks through these, and they are too small for shadows that count
const RUBBISH := ["bale_", "pile_"]		# made of rubbish, so they wear its pictures
const CELL := 32.0
var plan: Dictionary
var look: Material
var rubbish: Material
var shapes := {}					# name -> [[Shape3D, Transform3D], ...]
var bodies := {}					# name -> [StaticBody3D, ...]
var lights: Array[OmniLight3D] = []


func setup(d: Dictionary) -> void:
	plan = d; look = load("res://assets/landfill/works.tres"); rubbish = load("res://assets/landfill/things.tres")
	for k: String in d.solids: shapes[k] = _shapes(d.solids[k])
	for k: String in d.at:
		if MOVES.has(k): continue
		elif CROWD.has(k): _crowd(k, d.at[k])
		else: for p: Array in d.at[k]: _one(k, place(p))
	_things(); _lamps()


## x, y, z, turn, size, pitch, roll.
static func place(p: Array) -> Transform3D: return Transform3D(Basis.from_euler(Vector3(deg_to_rad(p[5]), deg_to_rad(p[3]), deg_to_rad(p[6]))).scaled_local(Vector3.ONE * float(p[4])), Vector3(p[0], p[1], p[2]))
func spot(k: String, i := 0) -> Transform3D: return place(plan.at[k][i])
func mesh(k: String, coat: Material = null) -> Mesh: var m: Mesh = load("res://assets/landfill/mesh/%s.res" % k); m.surface_set_material(0, coat if coat else rubbish if RUBBISH.has(k.left(5)) else look); return m


func picture(k: String, far := 0.0) -> MeshInstance3D:
	var g := MeshInstance3D.new(); g.mesh = mesh(k); g.name = k.to_pascal_case(); g.set_meta("asset", k); var big := g.mesh.get_aabb().size.length(); g.visibility_range_end = far if far > 0.0 else clampf(big * 26.0, 90.0, 900.0)
	if k == "flume": g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED		# on ultra its thin wall throws blotches of bounced light into its own shade, and they rush past whoever slides
	return g


func fill(b: Node3D, k: String, t := Transform3D.IDENTITY) -> void:
	for s: Array in shapes[k]: var c := CollisionShape3D.new(); c.shape = s[0]; c.transform = t * (s[1] as Transform3D); b.add_child(c)


func body(k: String) -> StaticBody3D: var b := StaticBody3D.new(); b.name = k.to_pascal_case() + "Solid"; b.collision_layer = 1; b.collision_mask = 0; b.set_meta("asset", k); return b


func _one(k: String, t: Transform3D) -> void:
	var g := picture(k); g.transform = t; add_child(g); var b := body(k); b.transform = t; fill(b, k); add_child(b); (bodies.get_or_add(k, []) as Array).append(b)


func _crowd(k: String, list: Array) -> void:
	var cells := {}; var m := mesh(k); var net: Mesh = _net() if k == "fence" else null
	for p: Array in list: (cells.get_or_add(Vector2i(floori(p[0] / CELL), floori(p[2] / CELL)), []) as Array).append(place(p))
	for c: Vector2i in cells:
		var mid := (cells[c][0] as Transform3D).origin; var soft := SOFT.has(k); var b: StaticBody3D = null
		if not soft: b = body(k); b.position = mid; add_child(b); (bodies.get_or_add(k, []) as Array).append(b)
		for what: Mesh in [m, net] if net else [m]:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = what; mm.instance_count = cells[c].size(); var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.position = mid; g.visibility_range_end = CROWD[k]; g.set_meta("asset", k); add_child(g)
			for i in cells[c].size(): var t: Transform3D = cells[c][i]; t.origin -= mid; mm.set_instance_transform(i, t); if what == m and b: fill(b, k, t)
			if what == net or soft: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The wire between the posts: one sheet for four metres, the wires are drawn by its shader.
func _net() -> Mesh:
	var q := QuadMesh.new(); q.size = Vector2(4.0, 2.2); q.orientation = PlaneMesh.FACE_X; q.center_offset = Vector3(0, 1.17, 0); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/dump_net.gdshader"); q.material = m; return q


## Single pieces of rubbish that somebody put down on purpose.
func _things() -> void:
	var coat: Material = load("res://assets/landfill/things.tres"); var solid := body("things"); solid.name = "ThingsSolid"; add_child(solid)
	for k: String in plan.things:
		var m := mesh("one_" + k, coat); var size := Vector3(plan.sizes[k][0], plan.sizes[k][1], plan.sizes[k][2])
		for p: Array in plan.things[k]:
			var t := place(p); var g := MeshInstance3D.new(); g.mesh = m; g.transform = t; g.set_meta("asset", "one_" + k); g.visibility_range_end = clampf(size.length() * p[4] * 60.0, 45.0, 260.0); add_child(g)
			if p[7]: var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size * float(p[4]) * 0.94; c.shape = s; c.transform = t.orthonormalized(); solid.add_child(c)


func _lamps() -> void:
	for p: Array in plan.lamps:
		var l := OmniLight3D.new(); l.position = Vector3(p[0], p[1], p[2]); l.omni_range = 15.0; l.omni_attenuation = 1.3; l.light_color = Color(1.0, 0.74, 0.42); l.light_energy = 0.0; l.visible = false; l.distance_fade_enabled = true; l.distance_fade_begin = 55.0; l.distance_fade_length = 18.0; l.light_specular = 0.3; add_child(l); lights.append(l)


func set_lamps(power: float) -> void: for l in lights: l.visible = power > 0.01; l.light_energy = power * 1.5


static func _shapes(list: Array) -> Array:
	var out := []
	for a: Array in list:
		match String(a[0]):
			"box": var s := BoxShape3D.new(); s.size = Vector3(a[13], a[14], a[15]).abs(); out.append([s, Transform3D(Basis(Vector3(a[1], a[2], a[3]), Vector3(a[4], a[5], a[6]), Vector3(a[7], a[8], a[9])).orthonormalized(), Vector3(a[10], a[11], a[12]))])
			"pole":
				var s := CylinderShape3D.new(); s.height = a[7]; s.radius = a[8]; var y := Vector3(a[4], a[5], a[6]).normalized(); var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized(); out.append([s, Transform3D(Basis(x, y, x.cross(y)), Vector3(a[1], a[2], a[3]))])
			"mesh":
				var p := PackedVector3Array(); var f := PackedVector3Array(); var q: Array = a[1]; for i in range(0, q.size(), 3): p.append(Vector3(q[i], q[i + 1], q[i + 2]))
				for i: float in a[2]: f.append(p[int(i)])
				var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(f); out.append([s, Transform3D.IDENTITY])
	return out
