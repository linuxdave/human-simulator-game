class_name Snowman extends StaticBody3D
## Somebody being built. The bottom comes first, the middle climbs on top of it, and with a head on he can see.

signal grown(m: Snowman)
var sizes: Array[float] = []
var _parts: Array[MeshInstance3D] = []


static func start(big: Snowball) -> Snowman:
	var m := Snowman.new(); m.collision_layer = 1 | 8; m.collision_mask = 0; m.position = big.global_position + Vector3.DOWN * big.r; m._add(big); return m


func top() -> float:
	var h := 0.0
	for i in sizes.size(): h += sizes[i] * (2.0 if i == 0 else 1.62)
	return h


## True if this one can go on top: smaller than the last, but not a crumb.
func takes(b: Snowball) -> bool: return sizes.size() < 3 and b.r <= sizes[-1] * 0.94 and b.r >= 0.16


func put(b: Snowball) -> void: _add(b); grown.emit(self)


func _add(b: Snowball) -> void:
	var first := sizes.is_empty(); var y := b.r if first else top() - b.r * 0.38 + b.r; sizes.append(b.r); var g := MeshInstance3D.new(); g.mesh = Snowball.ball(); g.scale = Vector3.ONE * b.r; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; add_child(g); _parts.append(g); g.position = Vector3(0, y, 0); g.basis = Basis(b.global_basis.get_rotation_quaternion()).scaled(Vector3.ONE * b.r)
	var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = b.r; c.shape = s; c.position.y = y; add_child(c)
	if not first: var from := b.global_position - position; var t := create_tween(); t.tween_method(func(f: float) -> void: g.position = from.lerp(Vector3(0, y, 0), f) + Vector3.UP * sin(f * PI) * 0.55, 0.0, 1.0, 0.45)
	b.queue_free()


# ---- what he looks like when he is done -------------------------------------------------------------------------------------
static func _plain(c: Color, rough := 0.7) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; return m
static func carrot(long: float) -> MeshInstance3D: var c := CylinderMesh.new(); c.top_radius = 0.004; c.bottom_radius = long * 0.17; c.height = long; c.radial_segments = 14; c.material = _plain(Color(0.92, 0.36, 0.05), 0.6); var g := MeshInstance3D.new(); g.mesh = c; g.rotation.x = PI / 2.0; return g
static func figure(three: Array) -> Node3D:
	var n := Node3D.new(); var y := 0.0; var a: float = three[0]; var b: float = three[1]; var c: float = three[2]; var mids := [a, a * 2.0 - b * 0.38 + b, 0.0]; mids[2] = mids[1] + b * 0.62 + c; var coal := _plain(Color(0.03, 0.03, 0.035), 0.5); var stick := _plain(Color(0.20, 0.12, 0.06), 0.9)
	for i in 3: var g := MeshInstance3D.new(); g.mesh = Snowball.ball(); g.scale = Vector3.ONE * float(three[i]); g.position.y = mids[i]; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; n.add_child(g)
	y = mids[2]; var dot := func(at: Vector3, size: float) -> void: var s := SphereMesh.new(); s.radius = size; s.height = size * 2.0; s.radial_segments = 14; s.rings = 7; s.material = coal; var g := MeshInstance3D.new(); g.mesh = s; g.position = at; n.add_child(g)
	var on := func(round_: float, up: float) -> Vector3: return Vector3(sin(round_) * cos(up), sin(up), cos(round_) * cos(up)) * c * 0.99 + Vector3.UP * y		# a spot on his face
	for side: float in [-1.0, 1.0]: dot.call(on.call(side * 0.40, 0.28), c * 0.125)
	for i in 7: dot.call(on.call((i - 3) * 0.20, -0.52 + 0.030 * (i - 3) * (i - 3)), c * 0.066)
	for i in 3: dot.call(Vector3(0, mids[1] + b * (0.45 - 0.42 * i), b * cos(asin(clampf(0.45 - 0.42 * i, -1.0, 1.0))) * 0.99), b * 0.085)
	var nose := carrot(c * 1.25); nose.position = Vector3(0, y + c * 0.02, c * 1.45); n.add_child(nose)
	for side: float in [-1.0, 1.0]: for q: Array in [[0.0, 1.0, 0.026, 0.55], [0.62, 0.42, 0.016, 1.15], [0.66, 0.36, 0.014, 0.05]]: var s := CylinderMesh.new(); s.top_radius = b * float(q[2]) * 1.6; s.bottom_radius = b * float(q[2]) * 2.4; s.height = b * 2.1 * float(q[1]); s.radial_segments = 7; s.material = stick; var g := MeshInstance3D.new(); g.mesh = s; var way := Vector3(side * cos(q[3]), sin(q[3]), 0.10).normalized(); var root := Vector3(side * b * 0.82, mids[1] + b * 0.30, 0.05) + Vector3(side * cos(0.55), sin(0.55), 0.10).normalized() * b * 2.1 * float(q[0]); g.position = root + way * s.height * 0.5; g.basis = Basis(Quaternion(Vector3.UP, way)); n.add_child(g)
	return n
