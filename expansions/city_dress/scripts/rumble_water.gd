class_name RumbleWater extends Node3D
## A hydrant that somebody has driven off its foot. The water has waited for this for a long time: it stands as high as a house, lifts whoever steps into it, chairs too, and comes down as rain all round. After a while the waterworks notice.
const LONG := 24.0				# seconds
const DRY := 14.0				# and until the pavement is dry again
const TALL := 5.4				# metres
const WIDE := 0.95				# so near to its middle it lifts
const MANY := 3
static var _jet: Mesh
static var _rain: MultiMesh
static var _plane: PlaneMesh
var all: Rumble
var t := 0.0
var end := LONG
var jet := MeshInstance3D.new()
var rain := MultiMeshInstance3D.new()
var pool := MeshInstance3D.new()
var _tick := 0
var _in: Array[RigidBody3D] = []
var _shape := PhysicsShapeQueryParameters3D.new()
var _told := {}


## Made behind the loading screen, or the first one would stop the picture.
static func ready_() -> void:
	if _jet: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11: var w := TAU * i / 11.0; NibbleToys._thread(st, w, 0.05, 0.0, 0.27, TALL - 0.5, 0.45, 0.10, 0.24)
	for i in 5: var w := TAU * (i + 0.3) / 5.0; NibbleToys._thread(st, w, 0.02, 0.0, 0.10, TALL + 0.1, 0.35, 0.09, 0.17)
	for i in 21: var w := TAU * (i + 0.5) / 21.0; NibbleToys._thread(st, w, 0.13, 0.9, 1.35 + 0.42 * (i * 7 % 4), 0.0, TALL - 1.1 - 0.35 * (i % 3), 0.06, 0.22)
	st.set_material(null); _jet = st.commit(); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/city_jet.gdshader"); _jet.surface_set_material(0, m)
	var q := QuadMesh.new(); q.size = Vector2.ONE; var d := ShaderMaterial.new(); d.shader = preload("res://shaders/loose_rain.gdshader"); d.set_shader_parameter("tall", TALL); q.material = d; var r := RandomNumberGenerator.new(); r.seed = 5
	_rain = MultiMesh.new(); _rain.transform_format = MultiMesh.TRANSFORM_3D; _rain.use_custom_data = true; _rain.mesh = q; _rain.instance_count = 340; for i in 340: _rain.set_instance_transform(i, Transform3D()); _rain.set_instance_custom_data(i, Color(r.randf(), r.randf(), sqrt(r.randf()), r.randf()))
	var p := PlaneMesh.new(); p.size = Vector2(8.6, 8.6); var w_ := ShaderMaterial.new(); w_.shader = preload("res://shaders/city_puddle.gdshader"); p.material = w_; _plane = p


func show_only() -> void:
	ready_(); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; for g: GeometryInstance3D in [jet, rain, pool]: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(g)
	jet.mesh = _jet; jet.scale.y = 0.01; jet.visibility_range_end = 190.0; rain.multimesh = _rain; rain.custom_aabb = AABB(Vector3(-4, -0.5, -4), Vector3(8, TALL + 3.0, 8)); rain.visibility_range_end = 80.0; pool.mesh = _plane; pool.position.y = 0.016; pool.visibility_range_end = 80.0; pool.set_instance_shader_parameter("full", 0.0); rain.set_instance_shader_parameter("rise", 0.0)
func start(r: Rumble, at: Vector3) -> void:
	all = r; position = at; show_only()
	var s := CylinderShape3D.new(); s.radius = WIDE + 0.15; s.height = TALL + 0.6; _shape.shape = s; _shape.transform = Transform3D(Basis(), at + Vector3.UP * (TALL * 0.5 + 0.2)); _shape.collision_mask = 4 | RumbleBit.BIG | RumbleBit.LITTLE
	all.wake(at, 1.1); Sfx.play("loose_break", at, 3.0); if all.city.fun: all.city.fun.noise.bed(jet, "loose_water", 0.0, 6.0, 75.0)
## Somebody turns it off, a little sooner than it would have stopped by itself.
func stop() -> void: end = minf(end, t + 1.2)


func _physics_process(dt: float) -> void:
	t += dt; _tick += 1; var high := clampf(1.12 * smoothstep(0.0, 0.42, t) - 0.12 * smoothstep(0.42, 0.9, t), 0.0, 1.12) * smoothstep(end, end - 1.4, t); jet.scale.y = maxf(high * (0.965 + 0.035 * sin(t * 4.1) * sin(t * 2.3)), 0.01); jet.visible = high > 0.02; rain.set_instance_shader_parameter("rise", clampf(high, 0.0, 1.0)); rain.visible = high > 0.03
	pool.set_instance_shader_parameter("full", smoothstep(0.3, 6.0, t) * smoothstep(end + DRY, end + 2.0, t)); if t > end: jet.set_meta("quiet", true)
	if t > end + DRY: queue_free(); return
	if high < 0.3: return
	var top := TALL * high; var at := global_position
	for h: Human in Human.all:
		if not is_instance_valid(h) or h.state not in [Human.WALK, Human.FLOP]: continue
		var d := h.global_position - at; if Vector2(d.x, d.z).length() > WIDE or d.y < -0.5 or d.y > top + 0.9: continue
		if not _told.has(h) and all.city.fun: _told[h] = true; all.city.fun.tell(h, all.folk.line("water"), 2.4)
		if h.velocity.y < 1.0 and d.y < 0.5: h.flung(Vector3(h.velocity.x * 0.5, 7.6, h.velocity.z * 0.5)); Sfx.play("splashdown", h.global_position, -8.0, 1.3); continue
		h.velocity.y = lerpf(h.velocity.y, (top - d.y) * 3.2 + sin(t * 5.0) * 0.7, 1.0 - exp(-dt * 7.0)); h.velocity.x -= d.x * 2.2 * dt; h.velocity.z -= d.z * 2.2 * dt
	if _tick % 6 == 0: _in.clear(); for r: Dictionary in get_world_3d().direct_space_state.intersect_shape(_shape, 16): if r.collider is RigidBody3D and (r.collider is RumbleBit or not r.collider.freeze) and not (r.collider is Prop and r.collider._held): _in.append(r.collider)
	# What is light dances on top of it; what is heavy is only pushed about.
	for q: Variant in _in:
		if not is_instance_valid(q): continue
		var b: RigidBody3D = q; if b is RumbleBit and not b.visible: continue
		var d := b.global_position - at; if Vector2(d.x, d.z).length() > WIDE + 0.35 or d.y > top + 0.8: continue
		if b is RumbleBit: b.age = 0.0; if b.of and not b.of.touched: all._hit(b.of, null, at)
		if b.freeze: continue
		if b.sleeping: b.sleeping = false
		var k := clampf(26.0 / b.mass, 0.0, 1.0); b.apply_central_force((Vector3(-d.x * 5.0, 9.8 * b.gravity_scale + clampf((top - d.y) * 6.0 - b.linear_velocity.y * 3.0, -9.0, 24.0), -d.z * 5.0) * b.mass) * k); b.apply_torque(Vector3(sin(t * 3.0 + b.mass), cos(t * 2.0), sin(t * 2.6 + 1.0)) * b.mass * 0.10 * k)
