class_name DumpGoo extends Node3D
## What the tanks and the pond are full of. It is swum in like water, only slower to forget. Entirely harmless; it is mostly bubbles and bad manners.

const BROWN := [Color(0.20, 0.115, 0.045), Color(0.44, 0.285, 0.13), Color(0.70, 0.55, 0.34)]
const GREEN := [Color(0.105, 0.155, 0.030), Color(0.30, 0.385, 0.085), Color(0.62, 0.66, 0.34)]
const TAN := [Color(0.30, 0.19, 0.085), Color(0.55, 0.39, 0.21), Color(0.86, 0.74, 0.54)]
static var now: DumpGoo
var terrain: Terrain
var pools: Array[Dictionary] = []
var bounds := AABB()


func _enter_tree() -> void: now = self
func _exit_tree() -> void: if now == self: now = null


func setup(t: Terrain, list: Array) -> void:
	terrain = t
	for d: Dictionary in list:
		var round_: bool = d.shape != "box"; var half := Vector2(d.r, d.r) if d.has("r") else Vector2(d.half[0], d.half[1]); var p := {"id": d.id, "at": Vector2(d.at[0], d.at[1]), "half": half, "round": round_, "top": float(d.top), "bed": NAN if d.bed == null else float(d.bed), "kind": String(d.kind)}; pools.append(p)
		var b := AABB(Vector3(p.at.x - half.x, p.top - 4.0, p.at.y - half.y), Vector3(half.x * 2.0, 10.0, half.y * 2.0)); bounds = b if pools.size() == 1 else bounds.merge(b)
		var g := MeshInstance3D.new(); g.name = String(d.id).to_pascal_case(); g.mesh = _disc(half) if round_ else _slab(half); g.position = Vector3(p.at.x, p.top, p.at.y); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 420.0; g.set_meta("asset", "goo"); add_child(g)
		var tones: Array = {"brown": BROWN, "green": GREEN, "tan": TAN}[p.kind]; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/dump_goo.gdshader"); m.set_shader_parameter("deep_tone", tones[0]); m.set_shader_parameter("tone", tones[1]); m.set_shader_parameter("froth_tone", tones[2])
		m.set_shader_parameter("swirl", 1.0 if round_ and d.id != "pond" else 0.0); m.set_shader_parameter("froth", {"brown": 0.34, "green": 0.22, "tan": 0.86}[p.kind] if d.id != "pond" else 0.12); m.set_shader_parameter("reach", half); g.material_override = m; p.look = m


func pool(p: Vector3) -> Dictionary:
	if not bounds.has_point(p): return {}
	for q in pools:
		if p.y > q.top + 5.0 or p.y < q.top - 4.0: continue
		var d: Vector2 = (Vector2(p.x, p.z) - q.at) / q.half
		if (d.length_squared() < 1.0) if q.round else (absf(d.x) < 1.0 and absf(d.y) < 1.0): return q
	return {}


func holds(p: Vector3) -> bool: return not pool(p).is_empty()
func top(p: Vector3) -> float: return float(pool(p).get("top", terrain.sea))
func bed(p: Vector3) -> float: var q := pool(p); return terrain.height_at(p.x, p.z) if q.is_empty() or is_nan(q.bed) else float(q.bed)
## What it splashes like there; empty where there is only water.
static func drops(p: Vector3) -> Array:
	if now == null: return []
	var q := now.pool(p); return [] if q.is_empty() else bits(q.kind)
## The same tones for what flies about: mostly the thick stuff, a little froth.
static func bits(kind: String) -> Array: var c: Array = {"brown": BROWN, "green": GREEN, "tan": TAN}[kind]; return [(c[0] as Color).lerp(c[1], 0.45).srgb_to_linear(), (c[1] as Color).srgb_to_linear(), (c[0] as Color).lerp(c[1], 0.75).srgb_to_linear(), (c[1] as Color).lerp(c[2], 0.45).srgb_to_linear()]


## A burst of it, or with `secs` a pillar for so long. What comes close to somebody's eyes melts away: nobody gets a screen full of flying drops.
static var _bit: StandardMaterial3D
static func bit() -> StandardMaterial3D:
	if _bit: return _bit
	_bit = StandardMaterial3D.new(); _bit.vertex_color_use_as_albedo = true; _bit.cull_mode = BaseMaterial3D.CULL_DISABLED; _bit.roughness = 0.3; _bit.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; _bit.albedo_texture = Fx.cut_out("drop"); _bit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; _bit.alpha_scissor_threshold = 0.5
	_bit.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; _bit.distance_fade_min_distance = 1.6; _bit.distance_fade_max_distance = 3.6; return _bit
static func burst(parent: Node, at: Vector3, n: int, life: float, size: float, up: float, spread: float, kind := "brown", gravity := -13.0, secs := 0.0) -> void:
	var p := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = spread; m.initial_velocity_min = up * (0.62 if secs > 0.0 else 0.55); m.initial_velocity_max = up; m.gravity = Vector3(0, gravity, 0); m.angular_velocity_min = -400.0; m.angular_velocity_max = 400.0; m.angle_max = 360.0; m.scale_min = 0.6; m.scale_max = 1.4; m.damping_min = 0.6; m.damping_max = 1.8; m.particle_flag_rotate_y = true
	var tones := bits(kind); var g := Gradient.new(); g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT; g.offsets = PackedFloat32Array(range(tones.size()).map(func(i: int) -> float: return float(i) / tones.size())); g.colors = PackedColorArray(tones); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_initial_ramp = gt; p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2(size, size); q.material = bit(); p.draw_pass_1 = q; p.amount = n; p.lifetime = life; p.position = at; p.visibility_aabb = AABB(Vector3(-9, -6, -9), Vector3(18, 24, 18)); parent.add_child(p)
	if secs > 0.0: p.get_tree().create_timer(secs).timeout.connect(func() -> void: if is_instance_valid(p): p.emitting = false; p.get_tree().create_timer(life + 0.5).timeout.connect(p.queue_free))
	else: p.one_shot = true; p.explosiveness = 0.95; p.emitting = true; p.finished.connect(p.queue_free)
## Somebody or something falls in. False where there is only water.
static func splash(parent: Node, at: Vector3, k := 1.0) -> bool:
	if now == null: return false
	var q := now.pool(at); if q.is_empty(): return false
	burst(parent, at, int(110 * k), 1.0 + 0.1 * k, 0.07 + 0.012 * k, 5.4 + 0.7 * k, 30.0, q.kind, -16.0); return true


static func _disc(half: Vector2) -> ArrayMesh:
	const RINGS := 12; const SIDES := 60; var v := PackedVector3Array([Vector3.ZERO]); var n := PackedVector3Array([Vector3.UP]); var idx := PackedInt32Array()
	for i in RINGS:
		for j in SIDES: var a := TAU * j / SIDES; var r := (i + 1.0) / RINGS; v.append(Vector3(cos(a) * half.x * r, 0.0, sin(a) * half.y * r)); n.append(Vector3.UP)
	for j in SIDES: idx.append_array([0, 1 + j, 1 + (j + 1) % SIDES])
	for i in RINGS - 1:
		for j in SIDES: var a := 1 + i * SIDES + j; var b := 1 + i * SIDES + (j + 1) % SIDES; idx.append_array([a, a + SIDES, b + SIDES, a, b + SIDES, b])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m


static func _slab(half: Vector2) -> Mesh: var q := PlaneMesh.new(); q.size = half * 2.0; q.subdivide_width = 47; q.subdivide_depth = 19; return q
