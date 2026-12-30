class_name Prop extends RigidBody3D
## Anything loose: it can be shoved, licked, dragged, swung and flung.

static var kinds: Dictionary = {}
static var _shapes := {}
var kind := ""
var uid := ""				# which one it is: what is taken home is known by this next time
var home := Transform3D()
var middle := Vector3.ZERO
var sole := 0.0				# how far its lowest point is above (or below) where it was put
var _held := false


static func make(k: String, at: Transform3D) -> Prop:
	if kinds.is_empty(): kinds = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json")).kinds
	var d: Dictionary = kinds[k]; var p: Prop = (load("res://scripts/play/fish.gd") as GDScript).new() if k == "fish" else (load("res://scripts/play/sofa.gd") as GDScript).new() if k == "sofa" else Prop.new(); p.kind = k; p.home = at; var m := Packs.mesh(d.pack, d.mesh); var scale_: float = d.get("k", 1.0); var box := m.get_aabb(); var g := MeshInstance3D.new(); g.mesh = m; g.scale = Vector3.ONE * scale_; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; p.middle = box.get_center() * scale_; p.sole = box.position.y * scale_; g.position = -p.middle; g.visibility_range_end = 90.0; p.add_child(g)
	for q: Array in d.get("also", []): var e := MeshInstance3D.new(); e.mesh = Packs.mesh(d.pack, q[0]); e.position.y = q[1]; e.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.add_child(e)
	var key := "%s|%s" % [d.mesh, scale_]
	if not _shapes.has(key):
		var s: Shape3D; var size := box.size * scale_
		match d.get("shape", "hull"):
			"box": s = BoxShape3D.new(); s.size = size * 0.94
			"ball": s = SphereShape3D.new(); s.radius = size[size.min_axis_index()] * 0.5
			"cyl": s = CylinderShape3D.new(); s.radius = maxf(size.x, size.z) * 0.47; s.height = size.y
			"egg": s = CapsuleShape3D.new(); s.radius = minf(size.x, size.z) * 0.5; s.height = maxf(size.y, s.radius * 2.0)
			"long": s = CapsuleShape3D.new(); s.radius = size.x * 0.52; s.height = size.z * 0.95
			_:
				var h := m.create_convex_shape(true, true); var q := PackedVector3Array(); for v in h.points: q.append(v * scale_ - p.middle)
				s = ConvexPolygonShape3D.new(); s.points = q
		_shapes[key] = s
	var c := CollisionShape3D.new(); c.shape = _shapes[key]; if d.get("shape", "") == "long": c.rotation.x = PI / 2.0
	p.add_child(c); p.mass = d.mass; p.collision_layer = 4; p.collision_mask = 1 | 2 | 4; var f := PhysicsMaterial.new(); f.friction = d.get("grip", 0.7); f.bounce = d.get("bounce", 0.15); p.physics_material_override = f; p.linear_damp = 0.08; p.angular_damp = 0.35; p.continuous_cd = d.mass < 4.0
	if d.has("light"): var l := OmniLight3D.new(); l.position.y = float(d.light[0]) - p.middle.y; l.omni_range = d.light[1]; l.light_energy = d.light[2]; l.light_color = Color(1.0, 0.78, 0.50); l.distance_fade_enabled = true; l.distance_fade_begin = 40.0; p.add_child(l)
	p.transform = Transform3D(at.basis.orthonormalized(), at.origin + at.basis.orthonormalized() * p.middle); p.home = p.transform; p.sleeping = true; return p


func lick_point(_from: Vector3) -> Vector3: return global_position
func lick_weight() -> float: return 0.1 if mass < 20.0 else -0.1
func grabbed() -> void: _held = true
func flung() -> void: _held = false


## Below the world, or nowhere at all: then it goes back to where it came from. What lies still is not asked, and that is nearly all of it.
func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	if s.transform.origin.y < -16.0 or not s.transform.origin.is_finite(): back.call_deferred(); return
	var w := get_parent().get_parent() as World if get_parent() else null; var sea := w.surface(s.transform.origin) if w and w.terrain else -2.6; var under := sea + 0.05 - s.transform.origin.y
	if under > 0.0: s.linear_velocity += Vector3.UP * minf(under * 3.0, 1.35) * 18.0 * s.step; s.linear_velocity *= 1.0 - 2.4 * s.step; s.angular_velocity *= 1.0 - 2.0 * s.step
	if s.linear_velocity.length() > 32.0: s.linear_velocity = s.linear_velocity.limit_length(32.0)


func back() -> void: linear_velocity = Vector3.ZERO; angular_velocity = Vector3.ZERO; global_transform = home; reset_physics_interpolation()
