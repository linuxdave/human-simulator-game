class_name Solid
## What things feel like to bump into. Street furniture gets plain, smooth shapes, so that nobody ever gets stuck on a railing.

static var _cache := {}
static var _table := {}


static func table() -> Dictionary:
	if _table.is_empty() and FileAccess.file_exists("res://data/collision.json"): _table = JSON.parse_string(FileAccess.get_file_as_string("res://data/collision.json"))
	return _table


static func add(body: StaticBody3D, pack: String, asset: String, at: Transform3D, m: Mesh) -> void:
	var list = table().get(pack + "/" + asset, [{ "kind": "own" }] if pack == "rocks" else null)
	if list == null: return
	for s: Dictionary in list:
		var c := CollisionShape3D.new(); var k := at.basis.get_scale().y; var turn := Transform3D(at.basis.orthonormalized(), at.origin)
		match s.kind:
			"own":			# exactly as it looks, but without its leaves
				var f := PackedVector3Array()
				for i in m.get_surface_count():
					var look := m.surface_get_material(i); if look is ShaderMaterial and not look.has_meta("solid"): continue
					var a := m.surface_get_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; for k2: int in a[Mesh.ARRAY_INDEX]: f.append(at * v[k2])
				var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(f); c.shape = sh
			"mesh":
				var f := PackedVector3Array(); var v: Array = s.v; f.resize(v.size() / 3)
				for i in f.size(): f[i] = at * Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2])
				var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(f); c.shape = sh
			"hull":
				var f := PackedVector3Array(); var v: Array = s.v; f.resize(v.size() / 3)
				for i in f.size(): f[i] = at * Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2])
				var sh := ConvexPolygonShape3D.new(); sh.points = f; c.shape = sh
			"box":
				var sh := BoxShape3D.new(); var b := Basis(); var by := at.basis.get_scale()		# a thing may be stretched more one way than another, and so is its box. Up to 0.21.0 every wall of the farm was solid for a metre and a half past both of its ends
				if s.has("b"): var q: Array = s.b; b = Basis(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), Vector3(q[6], q[7], q[8]))
				sh.size = Vector3(s.size[0], s.size[1], s.size[2]) * Vector3((b.x * by).length(), (b.y * by).length(), (b.z * by).length()); c.shape = sh; c.transform = turn * Transform3D(b, Vector3(s.at[0], s.at[1], s.at[2]) * by)
			"cyl": var sh := CylinderShape3D.new(); sh.radius = s.r * k; sh.height = s.h * k; c.shape = sh; c.transform = turn * Transform3D(Basis(), Vector3(s.at[0], s.at[1], s.at[2]) * k)
		if s.has("bounce"): bouncy(body, c, s.bounce)
		else: body.add_child(c)


## Awnings (1) and hay (2) throw you back up, so they get bodies of their own.
static func bouncy(body: StaticBody3D, c: CollisionShape3D, sort := 1.0) -> void:
	var n := "Bouncy%d" % int(sort); var b := body.get_node_or_null(n) as StaticBody3D
	if b == null: b = StaticBody3D.new(); b.name = n; b.collision_layer = 1; b.collision_mask = 0; b.set_meta("bounce", sort); body.add_child(b)
	b.add_child(c)


static func trunk(body: StaticBody3D, at: Vector3, r: float) -> void:
	var s := CylinderShape3D.new(); s.radius = r; s.height = 6.0; var c := CollisionShape3D.new(); c.shape = s; c.position = at + Vector3.UP * 2.8; body.add_child(c)


## The great trees of the jungle are much thicker at the foot than further up, and the banyan stands on a dozen roots: the lowest six metres of their bark are as solid as they are drawn.
static func bark(body: StaticBody3D, key: String, m: Mesh, at: Transform3D) -> void:
	if not _cache.has(key):
		var f := PackedVector3Array()
		for i in m.get_surface_count():
			if m.surface_get_material(i) is ShaderMaterial: continue		# leaves
			var a := m.surface_get_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, idx.size(), 3): if minf(v[idx[t]].y, minf(v[idx[t + 1]].y, v[idx[t + 2]].y)) < 6.0: for k in 3: f.append(v[idx[t + k]])
		_cache[key] = f
	var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(at * (_cache[key] as PackedVector3Array)); var c := CollisionShape3D.new(); c.shape = s; body.add_child(c)


static func boulder(body: StaticBody3D, pack: String, asset: String, m: Mesh, at: Transform3D) -> void:
	var key := pack + "/" + asset
	if not _cache.has(key): _cache[key] = m.create_convex_shape(true, true).points
	var p: PackedVector3Array = _cache[key]; var q := PackedVector3Array(); var k := at.basis.get_scale().x
	for v in p: q.append(v * k)
	var s := ConvexPolygonShape3D.new(); s.points = q; var c := CollisionShape3D.new(); c.shape = s; c.transform = Transform3D(at.basis.orthonormalized(), at.origin); body.add_child(c)
