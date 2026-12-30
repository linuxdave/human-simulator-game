class_name MuseBurst extends Node3D
## A car bursts, or what is left of a helicopter: a round ball of cream and orange cloud rolls out of itself and turns to grey puffs, sparks fly in arcs, a ring of dust runs along the ground, springs and cogs come down again, and a hub cap rolls round and round until it falls over. It goes boing. Nobody is ever hurt.
## There are three of them, made once and lent out again and again.
const MOST := 3
const BITS: Array[String] = ["spring", "cog", "nut", "small"]
const LONG := 8.5						# seconds until the last smoke is gone
const BALL := 30
const RING := 18
const PILLAR := 14
static var pool: Array[MuseBurst] = []
static var count := 0					# how many there have been, for the tests
static var _puff: ArrayMesh
static var _fans: Array[GPUParticles3D] = []		# sparks, five of them, lent out as well
static var _bits := {}
var t := LONG
var _cloud := MeshInstance3D.new()
var _many := MultiMeshInstance3D.new()
var _sparks := GPUParticles3D.new()
var _light := OmniLight3D.new()


static func forget() -> void:
	if _fell > 0.0: _fell = -99.0; RenderingServer.global_shader_parameter_set("shaken", Vector4.ZERO)
	pool.clear(); _puff = null; _bits.clear(); _fans.clear()
## How many are going on just now.
static func going() -> int: pool.assign(pool.filter(func(b: Variant) -> bool: return is_instance_valid(b))); return pool.filter(func(b: MuseBurst) -> bool: return b.t < 2.2).size()


## Here, with that many metres to the ground. by: who will be told (Rumble.knocked). size: 1 for a car.
static func go(parent: Node, at: Vector3, size := 1.0, by: Human = null, v := Vector3.ZERO) -> MuseBurst:
	pool.assign(pool.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not b.is_queued_for_deletion())); var b: MuseBurst = null; for q in pool: if q.t >= LONG: b = q
	if b == null and pool.size() < MOST: b = _one(parent)
	if b == null: for q in pool: if b == null or q.t > b.t: b = q
	count += 1; b._go(at, size, by, v); return b


static func _one(parent: Node) -> MuseBurst: var b := MuseBurst.new(); b.name = "Burst%d" % pool.size(); parent.add_child(b); pool.append(b); return b
## Something whistles over there: one of them will be needed soon.
static func soon(parent: Node) -> void:
	pool.assign(pool.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not b.is_queued_for_deletion())); if pool.size() < MOST and pool.all(func(b: MuseBurst) -> bool: return b.t < LONG): _one(parent)


static func ball(n := 22) -> ArrayMesh:
	if _puff: return _puff
	var v := PackedVector3Array(); var idx := PackedInt32Array(); var w := n * 2 + 1
	for j in n + 1: var b := PI * j / n; var y := cos(b); var r := sin(b); for i in w: var a := TAU * i / (n * 2); v.append(Vector3(r * cos(a), y, r * sin(a)))
	for j in n: for i in n * 2:
		var k := j * w + i; if j > 0: idx.append_array([k, k + w + 1, k + 1] if j < n - 1 else [k, k + w, k + 1])
		if j < n - 1: idx.append_array([k, k + w, k + w + 1])
	_puff = _solid(v, v, idx); return _puff
static func _solid(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, stuff: Material = null) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); if stuff: m.surface_set_material(0, stuff)
	return m


func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = ball(); mm.instance_count = BALL + RING + PILLAR; var r := RandomNumberGenerator.new(); r.seed = 77
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D()); var a := r.randf() * TAU
		if i < BALL: var y := r.randf_range(-0.12, 1.0); var w := sqrt(1.0 - minf(y * y, 1.0)); mm.set_instance_custom_data(i, Color(cos(a) * w, y, sin(a) * w, r.randf())); mm.set_instance_color(i, Color(0.0, r.randf_range(0.95, 1.5) if i > 5 else 1.7, r.randf_range(0.0, 0.010), r.randf_range(0.11, 0.24) if i > 5 else 0.05))
		elif i < BALL + RING: a = TAU * (i - BALL + r.randf_range(-0.25, 0.25)) / RING; mm.set_instance_custom_data(i, Color(cos(a), 0.0, sin(a), r.randf())); mm.set_instance_color(i, Color(0.5, r.randf_range(0.55, 0.95), 0.004, r.randf_range(0.58, 0.74)))
		else: var w := r.randf_range(0.0, 0.7); mm.set_instance_custom_data(i, Color(cos(a) * w, 0.0, sin(a) * w, r.randf())); mm.set_instance_color(i, Color(1.0, r.randf_range(0.7, 1.25), 0.05 + 0.028 * (i - BALL - RING), 0.12))
	_many.multimesh = mm; var stuff := ShaderMaterial.new(); stuff.shader = preload("res://shaders/puff.gdshader"); _many.material_override = stuff; _many.custom_aabb = AABB(Vector3(-9, -2, -9), Vector3(18, 16, 18)); _many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _many.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; _many.visible = false; add_child(_many)
	var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 72.0; m.initial_velocity_min = 6.0; m.initial_velocity_max = 15.5; m.gravity = Vector3(0, -15.0, 0); m.damping_min = 0.4; m.damping_max = 1.4; m.scale_min = 0.6; m.scale_max = 1.5; m.particle_flag_align_y = true; m.collision_mode = ParticleProcessMaterial.COLLISION_DISABLED
	var fade := Curve.new(); fade.add_point(Vector2(0, 1)); fade.add_point(Vector2(0.65, 0.8)); fade.add_point(Vector2(1, 0)); var ft := CurveTexture.new(); ft.curve = fade; m.scale_curve = ft; _sparks.process_material = m
	var drop := CapsuleMesh.new(); drop.radius = 0.022; drop.height = 0.30; drop.radial_segments = 10; drop.rings = 4; var glow := StandardMaterial3D.new(); glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; glow.albedo_color = Color(2.6, 1.25, 0.28); drop.material = glow; _sparks.draw_pass_1 = drop
	_sparks.amount = 54; _sparks.lifetime = 1.5; _sparks.one_shot = true; _sparks.explosiveness = 0.97; _sparks.emitting = false; _sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _sparks.visibility_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 28, 40)); add_child(_sparks)
	_light.light_color = Color(1.0, 0.62, 0.26); _light.omni_range = 17.0; _light.omni_attenuation = 1.3; _light.light_energy = 0.0; _light.shadow_enabled = false; _light.light_volumetric_fog_energy = 0.4; _light.visible = false; _light.position.y = 2.2; add_child(_light); set_process(false)


func _go(at: Vector3, size: float, by: Human, v: Vector3) -> void:
	t = 0.0; global_position = at; _many.scale = Vector3.ONE * size; _many.visible = true; _many.set_instance_shader_parameter("t", 0.0); _sparks.restart(); _sparks.emitting = true; _light.visible = true; set_process(true)
	Sfx.play("car_burst", at, 3.0, randf_range(0.95, 1.05)); Sfx.play("car_boing", at, -3.0, randf_range(0.92, 1.08))
	if Rumble.now:
		Rumble.now.blast(at + Vector3.UP * 0.3, 8.5 * size, 11.0, by)
		for i in 9: var kind: String = ["spring", "cog", "nut", "spring", "cog", "nut", "spring", "small", "small"][i]; var a := TAU * i / 9.0 + randf_range(-0.3, 0.3); var out := Vector3(cos(a), 0, sin(a)); Rumble.now.toss(piece(kind), Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU), at + out * 0.7 + Vector3.UP * randf_range(0.7, 1.3)), out * randf_range(2.0, 5.5) + Vector3.UP * randf_range(6.5, 11.5) + v * 0.3, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 16.0, 2.0, 40.0)


func _process(dt: float) -> void:
	t += dt; _many.set_instance_shader_parameter("t", t); _light.light_energy = 5.0 * smoothstep(0.0, 0.16, t) * exp(-maxf(t - 0.16, 0.0) * 3.4); if t > 2.0: _light.visible = false
	if t >= LONG: _many.visible = false; set_process(false)


## A handful of sparks, where metal has met something hard. way: which way they fly.
static func sparks(parent: Node, at: Vector3, way := Vector3.UP) -> void:
	if DisplayServer.get_name() == "headless": return
	_fans.assign(_fans.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not p.is_queued_for_deletion())); var now := Time.get_ticks_msec(); var f: GPUParticles3D = null
	for q in _fans: if int(q.get_meta("till", 0)) < now: f = q
	if f == null:
		if _fans.size() >= 5: return
		f = _fan(); f.name = "Sparks%d" % _fans.size(); parent.add_child(f); _fans.append(f); f.finished.connect(func() -> void: f.visible = false)
	f.set_meta("till", now + 900); f.visible = true; var y := (way * Vector3(1, 0.5, 1) + Vector3.UP * 0.55).normalized(); var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized(); f.global_transform = Transform3D(Basis(x, y, x.cross(y)), at); f.restart(); f.emitting = true
static func _fan() -> GPUParticles3D:
	var f := GPUParticles3D.new(); f.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 48.0; m.initial_velocity_min = 2.5; m.initial_velocity_max = 8.5; m.gravity = Vector3(0, -15.0, 0); m.scale_min = 0.4; m.scale_max = 1.0; m.particle_flag_align_y = true; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = 0.16
	var fade := Curve.new(); fade.add_point(Vector2(0, 1)); fade.add_point(Vector2(0.6, 0.8)); fade.add_point(Vector2(1, 0)); var ft := CurveTexture.new(); ft.curve = fade; m.scale_curve = ft; f.process_material = m; var drop := CapsuleMesh.new(); drop.radius = 0.014; drop.height = 0.20; drop.radial_segments = 8; drop.rings = 3; var glow := StandardMaterial3D.new(); glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; glow.albedo_color = Color(2.4, 1.3, 0.36); drop.material = glow; f.draw_pass_1 = drop
	f.amount = 26; f.lifetime = 0.75; f.one_shot = true; f.explosiveness = 0.92; f.emitting = false; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.visibility_aabb = AABB(Vector3(-7, -7, -7), Vector3(14, 14, 14)); return f


static var _leaves: GPUParticles3D
static var _fell := -99.0
static var shaken := Vector3.INF			# the last tree that had to put up with it, and
static var rung := Vector3.INF			# the last lamp
## What has been driven into: a tree shakes, and a few leaves come down; a lamp rings. near: how close by it has to be.
static func rattle(parent: Node, at: Vector3, hard: float, near := 1.3) -> void:
	var cells: DressCells = Rumble.now.cells if Rumble.now else null; if cells == null: return
	for t in cells.trees: if Vector2(t.x - at.x, t.z - at.z).length_squared() < near * near and absf(t.y - at.y) < 12.0: _shake_tree(parent, t, clampf(hard / 11.0, 0.3, 1.0)); return
	for k: String in cells.stands:
		if not k.contains("streetlight"): continue
		for t: Vector3 in cells.stands[k]: if Vector2(t.x - at.x, t.z - at.z).length_squared() < 1.0: rung = t; Sfx.play("post_ring", at, clampf(hard - 14.0, -10.0, 0.0), randf_range(0.92, 1.08)); return


static func _shake_tree(parent: Node, t: Vector3, hard: float) -> void:
	shaken = t; var now := Time.get_ticks_msec() * 0.001; if now - _fell < 0.5 or DisplayServer.get_name() == "headless": return
	_fell = now; Sfx.play("tree_shake", t + Vector3.UP * 3.0, -5.0 + 4.0 * hard, randf_range(0.92, 1.08)); var tw := parent.create_tween(); tw.tween_method(func(k: float) -> void: RenderingServer.global_shader_parameter_set("shaken", Vector4(t.x, t.z, k, hard * (1.0 - k / 1.7) * (1.0 - k / 1.7))), 0.0, 1.7, 1.7); tw.tween_callback(func() -> void: RenderingServer.global_shader_parameter_set("shaken", Vector4.ZERO))
	if not is_instance_valid(_leaves): _leaves = _leafy(); _leaves.name = "Leaves"; parent.add_child(_leaves); _leaves.finished.connect(func() -> void: _leaves.visible = false)
	_leaves.visible = true; _leaves.global_position = t + Vector3.UP * 4.6; _leaves.amount_ratio = lerpf(0.35, 1.0, hard); _leaves.restart(); _leaves.emitting = true
static func _leafy() -> GPUParticles3D:
	var f := GPUParticles3D.new(); f.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(2.1, 1.0, 2.1); m.direction = Vector3.DOWN; m.spread = 80.0; m.initial_velocity_min = 0.6; m.initial_velocity_max = 2.6; m.gravity = Vector3(0.3, -4.6, 0.12); m.damping_min = 0.9; m.damping_max = 2.4; m.turbulence_enabled = true; m.turbulence_noise_strength = 1.4; m.turbulence_noise_scale = 2.2; m.turbulence_influence_min = 0.04; m.turbulence_influence_max = 0.10
	f.process_material = m; f.draw_pass_1 = _leaf(); f.amount = 110; f.lifetime = 2.7; f.one_shot = true; f.explosiveness = 0.80; f.emitting = false; f.visibility_aabb = AABB(Vector3(-6, -8, -6), Vector3(12, 12, 12)); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return f


## One leaf, folded a little along its rib and bent a little along its length.
static func _leaf() -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_smooth_group(0); const N := 9; var at := func(i: int, x: float) -> Array: var u := float(i) / N; var w := 0.034 * pow(sin(PI * pow(u, 0.75)), 0.8) * (1.0 + 0.16 * sin(u * 34.0)); return [Vector3(x * w, absf(x) * w * 0.32 + 0.05 * (u - 0.5) * (u - 0.5), (u - 0.5) * 0.115), Vector2(0.5 + 0.5 * x, u)]
	for i in N: for x: float in [-1.0, 0.0]: for q: Array in [[i, x], [i + 1, x], [i + 1, x + 1.0], [i, x], [i + 1, x + 1.0], [i, x + 1.0]]: var v: Array = at.call(q[0], q[1]); s.set_uv(v[1]); s.add_vertex(v[0])
	s.generate_normals(); s.index(); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/leaf_fall.gdshader"); s.set_material(m); return s.commit()


## Whoever stands near it: players tumble, townspeople are bowled over and complain, other cars get a dent, and one's picture shakes. Otto's friends stand as they stood.
static func around(city: MuseCityAdapter, at: Vector3, but: Node3D, out: Array[Human], by: Human) -> void:
	for h: Human in Human.all:
		var off := h.global_position + Vector3.UP * 0.6 - at; var far := off.length()
		if h.camera: h.camera.shake(clampf(1.1 - far / 34.0, 0.0, 0.9))
		if far < 5.6 and h not in out and h.city_car == null and h.helicopter == null and h.city_lift == null and h.playing() and not h.out(): var k := 1.0 - far / 7.0; off.y = 0.0; h.thrown((off.normalized() if off.length() > 0.2 else Vector3.BACK) * lerpf(3.0, 9.0, k) + Vector3.UP * lerpf(4.5, 9.5, k), 0.9, but as CollisionObject3D)
	if city == null: return
	for crowd: Variant in [city.main.crowd, city.people]:
		if not is_instance_valid(crowd): continue
		for p: Person in crowd.people:
			if not is_instance_valid(p) or not p.visible or p.process_mode == PROCESS_MODE_DISABLED: continue
			var off := p.global_position + Vector3.UP * 0.8 - at; var far := off.length()
			if far < 8.5 and p.collision_layer != 0: off.y = 0.0; p.bowl(off.normalized() * lerpf(12.0, 5.0, far / 8.5))
	for c: MuseRoadCar in city.traffic.cars.duplicate():
		if c == but or not is_instance_valid(c): continue
		var off := c.global_position + Vector3.UP * 0.5 - at
		if c.harm >= 1.0:
			if off.length() < 7.0 and c.wounds and c.wounds.stage == MuseCarHarm.WRECK: c.wounds.pushed(off.normalized() * (5.0 - off.length() * 0.5))
			continue
		if off.length() < 7.0: c.hurt(minf(0.34 * (1.0 - off.length() / 9.0), 0.88 - c.harm), c.global_position - off.normalized() * 1.2 + Vector3.UP * 0.5, off.normalized(), by)
	for craft in city.helis: if craft != but: var off := craft.global_position + Vector3.UP * 1.2 - at; if off.length() < 8.0: craft.nudge(off.normalized() * (4.0 - off.length() * 0.3)); craft.hurt(minf(0.30 * (1.0 - off.length() / 9.0), 0.88 - craft.harm), at, off.normalized(), by)
	city.traffic.kerb.near_burst(at, by)


## Something big slides or rolls along there: townspeople are bowled over, and players fly a little, except for those who have only just been thrown out of it.
static func run_over(city: MuseCityAdapter, at: Vector3, reach: float, v: Vector3, but: Array[Human]) -> void:
	for h: Human in Human.all: if h not in but and h.global_position.distance_to(at) < reach and h.city_car == null and h.helicopter == null and h.city_lift == null and h.playing() and not h.out(): h.thrown(v * 0.6 + Vector3.UP * 5.0, 0.8)
	if city == null: return
	for crowd: Variant in [city.main.crowd, city.people]:
		if is_instance_valid(crowd): for p: Person in crowd.people: if is_instance_valid(p) and p.visible and p.collision_layer != 0 and p.process_mode != PROCESS_MODE_DISABLED and p.global_position.distance_to(at) < reach: p.bowl(v)


# ---- what comes down again ---------------------------------------------------------------------------------------------------
static func steel(c: Color, rough := 0.34) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.metallic = 0.92; m.roughness = rough; return m
## A spring, two cogs and a nut, turned and milled.
static func piece(kind: String) -> ArrayMesh:
	if _bits.has(kind): return _bits[kind]
	if kind == "spring":
		const N := 132; const M := 10; var mid := func(u: float) -> Vector3: var a := u * TAU * 5.5; var r := 0.085 - 0.02 * absf(u - 0.5); return Vector3(cos(a) * r, (u - 0.5) * 0.30, sin(a) * r)
		var v := PackedVector3Array(); var n := PackedVector3Array(); var idx := PackedInt32Array()
		for i in N + 1:
			var u := float(i) / N; var p: Vector3 = mid.call(u); var f: Vector3 = (mid.call(u + 0.002) as Vector3 - mid.call(u - 0.002)).normalized(); var x := f.cross(Vector3.UP).normalized(); var y := x.cross(f); var w := 0.0135 * (1.0 if i > 0 and i < N else 0.3)
			for j in M: var a := TAU * j / M; var out := x * cos(a) + y * sin(a); v.append(p + out * w); n.append(out)
		for i in N: for j in M: var a := i * M + j; var b := i * M + (j + 1) % M; idx.append_array([a, b + M, a + M, a, b, b + M])
		_bits[kind] = _solid(v, n, idx, steel(Color(0.62, 0.63, 0.66), 0.28)); return _bits[kind]
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	if true:		# cogs and nuts: an outline with a hole, bevelled above and below
		var teeth: int = { "cog": 14, "small": 10, "nut": 6 }[kind]; var big: float = { "cog": 0.155, "small": 0.085, "nut": 0.062 }[kind]; var hole := big * (0.30 if kind != "nut" else 0.55); var thick := big * (0.20 if kind != "nut" else 0.42); var n := teeth * 12
		var edge := func(i: int) -> float: var x := fposmod(float(i) / 12.0, 1.0); return big / maxf(cos(wrapf(TAU * i / n, -PI / 6.0, PI / 6.0)), 0.5) * 0.94 if kind == "nut" else big * lerpf(0.80, 1.0, smoothstep(0.16, 0.30, x) * (1.0 - smoothstep(0.70, 0.84, x)))
		var prof := [[1.0, -0.72], [1.0, 0.72], [0.965, 1.0]]		# from below to above, at the rim; then inwards
		for i in n:
			var a0 := TAU * i / n; var a1 := TAU * (i + 1) / n; var r0: float = edge.call(i); var r1: float = edge.call(i + 1); var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
			var band := func(ra0: float, ra1: float, ya: float, rb0: float, rb1: float, yb: float) -> void:
				var p := [d0 * ra0 + Vector3.UP * ya, d1 * ra1 + Vector3.UP * ya, d1 * rb1 + Vector3.UP * yb, d0 * rb0 + Vector3.UP * yb]; var m: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]); if m.length_squared() < 1e-14: m = (p[3] - p[0]).cross(p[2] - p[0])
				m = m.normalized(); for k: int in [0, 1, 2, 0, 2, 3]: s.set_normal(m); s.add_vertex(p[k])
			var y := thick; band.call(r0 * 0.955, r1 * 0.955, -y, r0, r1, -y * 0.74); band.call(r0, r1, -y * 0.74, r0, r1, y * 0.74); band.call(r0, r1, y * 0.74, r0 * 0.955, r1 * 0.955, y); var web := y * (0.62 if kind != "nut" else 1.0); var step := big * 0.66
			if kind == "nut": band.call(r0 * 0.955, r1 * 0.955, y, hole, hole, y); band.call(hole, hole, -y, r0 * 0.955, r1 * 0.955, -y)
			else: band.call(r0 * 0.955, r1 * 0.955, y, step, step, y); band.call(step, step, y, step * 0.96, step * 0.96, web); band.call(step * 0.96, step * 0.96, web, hole * 1.6, hole * 1.6, web); band.call(hole * 1.6, hole * 1.6, web, hole * 1.5, hole * 1.5, y * 1.25); band.call(hole * 1.5, hole * 1.5, y * 1.25, hole, hole, y * 1.25); band.call(hole, hole, -y, r0 * 0.955, r1 * 0.955, -y)
			band.call(hole, hole, y * (1.25 if kind != "nut" else 1.0), hole, hole, -y)
		s.set_material(steel(Color(0.66, 0.50, 0.24) if kind == "small" else Color(0.46, 0.46, 0.48), 0.36))
	s.index(); _bits[kind] = s.commit(); return _bits[kind]
