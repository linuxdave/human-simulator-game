class_name Snowball extends RigidBody3D
## Snow that somebody has licked up. Flung at something it goes to pieces. Rolled through the snow it grows, and against a bigger one it climbs on top.

signal touched(a: Snowball, b: Snowball)
const LEAST := 0.15
const MOST := 0.52
const THROWN := 0.27			# larger ones are not for throwing, and do not go to pieces
var r := LEAST
var by: Node3D					# whoever threw it is not hit by it
var flying := -1.0				# seconds since it was thrown, or less than nothing
var idle := 0.0					# seconds of lying about
var rolled := 0.0				# metres
var _was := Vector3.ZERO		# how fast it was a moment ago
var _ball: MeshInstance3D
var _round := SphereShape3D.new()
var _sized := 0.0
static var _snow: StandardMaterial3D
static var _mesh: SphereMesh


static func snow() -> StandardMaterial3D:
	if _snow == null: _snow = StandardMaterial3D.new(); _snow.albedo_color = Color(0.70, 0.75, 0.84); _snow.roughness = 0.85; _snow.metallic_specular = 0.3; _snow.normal_enabled = true; _snow.normal_scale = 0.9; _snow.normal_texture = Terrain._noise(256, 0.035, 4, 7, true); _snow.uv1_scale = Vector3(3, 2, 1); _snow.rim_enabled = true; _snow.rim = 0.25; _snow.rim_tint = 0.0
	return _snow
static func ball() -> SphereMesh:
	if _mesh == null: _mesh = SphereMesh.new(); _mesh.radius = 1.0; _mesh.height = 2.0; _mesh.radial_segments = 40; _mesh.rings = 20; _mesh.material = snow()
	return _mesh


static func make(at: Vector3, size := LEAST) -> Snowball:
	var b := Snowball.new(); b.r = size; b.position = at; b.collision_layer = 4; b.collision_mask = 1 | 2 | 4 | 16; b.contact_monitor = true; b.max_contacts_reported = 6; b.continuous_cd = true; b.linear_damp = 0.12; b.angular_damp = 0.5; var f := PhysicsMaterial.new(); f.friction = 0.9; f.bounce = 0.02; b.physics_material_override = f
	b._ball = MeshInstance3D.new(); b._ball.mesh = ball(); b._ball.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; b.add_child(b._ball); var c := CollisionShape3D.new(); c.shape = b._round; b.add_child(c); b._fit(); b.body_entered.connect(b._hit); return b


func _fit() -> void: _sized = r; _round.radius = r; _ball.scale = Vector3.ONE * r; mass = 1.5 + 110.0 * r * r * r * 2.0
func lick_point(_f: Vector3) -> Vector3: return global_position
func lick_weight() -> float: return 0.35
func grabbed() -> void: flying = -1.0; idle = 0.0
## Let go of: the small ones fly where you look, and help a little if somebody stands there.
func flung() -> void:
	flying = -1.0; if r >= THROWN: return
	var h: Human = null; for q in Human.all: if q.tongue.body == self: h = q
	if h == null: return
	by = h; flying = 0.0; var look := h.tongue._look(); var best := 0.955; var at := Vector3.INF; var from := h.mouth()
	for o: Node3D in get_tree().get_nodes_in_group("people") + get_tree().get_nodes_in_group("goats") + Human.all:
		if o == h or not o.visible: continue
		var to := o.global_position + Vector3.UP * 1.25 - from; var c := Vector3(to.x, 0, to.z).normalized().dot(Vector3(look.x, 0, look.z).normalized()); if c > best and to.length() < 17.0: best = c; at = from + to
	if at.is_finite(): global_position = global_position.lerp(from + (at - from).normalized() * 0.5, 0.7); throw_at(at, 15.0)
	else: look.y = maxf(look.y, 0.0) + 0.22; linear_velocity = look.normalized() * 14.0


## Off it goes, so that it comes down at that place.
func throw_at(to: Vector3, fast := 11.0) -> void:
	var d := to - global_position; var t := clampf(d.length() / fast, 0.25, 1.6); linear_velocity = d / t + Vector3.UP * 0.5 * float(ProjectSettings.get_setting("physics/3d/default_gravity")) * t; flying = 0.0; angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), 0)


func _physics_process(dt: float) -> void:
	var flat := Vector2(linear_velocity.x, linear_velocity.z).length(); idle = 0.0 if flat > 0.4 else idle + dt; if flying >= 0.0: flying += dt
	if not Winter.now.on or global_position.y < Winter.now.world.terrain.sea - 0.2 or not global_position.is_finite(): queue_free(); return
	if flying < 0.0 and flat > 0.3 and Winter.now.lies(global_position + Vector3.DOWN * r, 0.14): rolled += flat * dt; r = minf(r + flat * dt * 0.0165 * (1.0 - r / 0.60), MOST); if r - _sized > 0.004: _fit()
	if flying < 0.0 and flat < 0.9 and not licked_by_anybody(): var stick := exp(-dt * 25.0); linear_velocity = Vector3(linear_velocity.x * stick, linear_velocity.y, linear_velocity.z * stick); angular_velocity *= stick		# snow is sticky: it does not roll away by itself
	_was = linear_velocity


func licked_by_anybody() -> bool: return Human.all.any(func(h: Human) -> bool: return h.tongue.body == self)
func _hit(o: Node) -> void:
	if o is Snowball:
		if flying < 0.0: touched.emit(self, o)
		return
	if flying < 0.02 or o == by or _was.length() < 4.0: return
	if o is Person: (o as Person).snowed(by as Human)
	elif o is Human: (o as Human).snowed()
	elif o is RigidBody3D: (o as RigidBody3D).apply_impulse(_was * minf(mass, 4.0) * 0.6, global_position - (o as Node3D).global_position); if o.has_method("say"): o.call("say", "Meh!" if o is Goat else "?")
	splat()


func splat() -> void:
	if is_queued_for_deletion(): return
	Fx.burst(get_parent(), global_position, 26, 0.8, Vector2(0.055, 0.055), 3.2, 70.0, [Color(0.92, 0.95, 1.0), Color(1, 1, 1)], -9.0, true); Fx.dust(get_parent(), global_position, Color(0.93, 0.96, 1.0)); queue_free()


## A little hat of snow, which slides off after a while. It goes on a bone of the head.
static func cap(sk: Skeleton3D, bone: String, at: Vector3, size: float, secs: float) -> void:
	var old := sk.get_node_or_null("SnowCap"); if old: old.free()
	var a := BoneAttachment3D.new(); a.name = "SnowCap"; a.bone_name = bone; sk.add_child(a); var g := MeshInstance3D.new(); g.mesh = ball(); g.position = at; g.scale = Vector3(size, size * 0.42, size); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; a.add_child(g)
	var t := a.create_tween(); t.tween_interval(secs); t.tween_property(g, "position", at + Vector3(size * 1.1, -size * 1.6, size * 0.4), 0.5).set_ease(Tween.EASE_IN); t.parallel().tween_property(g, "scale", Vector3.ONE * 0.01, 0.5); t.tween_callback(a.queue_free)
