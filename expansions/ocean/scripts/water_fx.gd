extends Node3D
## Everything wet: the disc on the sea (shape, glow, bubbles, dome, foam), the wake ribbon, splashes, drips and the spout.
## Works over any host water, because it only needs to know where the surface is. World space; keep the node unrotated.

const PATCH := preload("res://expansions/ocean/shaders/sea_patch.gdshader")
const WAKE := preload("res://expansions/ocean/shaders/wake.gdshader")
const CROWN := preload("res://expansions/ocean/shaders/crown.gdshader")
const PUFF := preload("res://expansions/ocean/shaders/puff.gdshader")
const WEB := preload("res://expansions/ocean/assets/fx/foam_web.jpg")
const BLOBS := preload("res://expansions/ocean/assets/fx/foam_blobs.png")
const SHAPE := preload("res://expansions/ocean/assets/creature/shape_top.png")
const SPRAY_ATLAS := preload("res://expansions/ocean/assets/fx/spray_atlas.png")
const MIST_ATLAS := preload("res://expansions/ocean/assets/fx/mist_atlas.png")
const BUBBLE_ATLAS := preload("res://expansions/ocean/assets/fx/bubble_atlas.png")
const PATCH_RADIUS := 60.0
const TRAIL_LIFE := 5.5

var level := 0.0
var sea: ShaderMaterial
var _patch: MeshInstance3D
var _wake: MeshInstance3D
var _wake_mesh := ImmediateMesh.new()
var _wake_mat: ShaderMaterial
var _trail: Array[Dictionary] = []
var _crowns: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _bursts := {}
var _streams := {}
var _churn := 0.0
var _churn_radius := 0.0
var _amount := 1.0
var _values := {}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sea = ShaderMaterial.new()
	sea.shader = PATCH
	sea.render_priority = 20
	for t: Array in [["web_map", WEB], ["blob_map", BLOBS], ["shape_map", SHAPE], ["patch_radius", PATCH_RADIUS]]:
		sea.set_shader_parameter(t[0], t[1])
	_patch = MeshInstance3D.new()
	_patch.name = "SeaPatch"
	_patch.mesh = _disc(PATCH_RADIUS, 44, 72)
	_patch.material_override = sea
	_patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_patch.extra_cull_margin = 12.0
	add_child(_patch)
	_wake_mat = ShaderMaterial.new()
	_wake_mat.shader = WAKE
	_wake_mat.render_priority = 21
	_wake_mat.set_shader_parameter("web_map", WEB)
	_wake_mat.set_shader_parameter("blob_map", BLOBS)
	_wake = MeshInstance3D.new()
	_wake.name = "Wake"
	_wake.mesh = _wake_mesh
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wake)
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = CROWN
		m.render_priority = 23
		m.set_shader_parameter("web_map", WEB)
		m.set_shader_parameter("blob_map", BLOBS)
		m.set_shader_parameter("seed", 0.37 * i)
		var c := MeshInstance3D.new()
		c.name = "Crown%d" % i
		c.mesh = _sheet(110, 9)
		c.material_override = m
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.custom_aabb = AABB(Vector3(-24, -2, -24), Vector3(48, 24, 48))
		c.visible = false
		add_child(c)
		_crowns.append({"node": c, "mat": m, "age": 1.0, "life": 1.0})
	_bursts["spray"] = _particles("Spray", SPRAY_ATLAS, 640, 1.7, true, 24, true)
	_bursts["mist"] = _particles("Mist", MIST_ATLAS, 64, 2.8, true, 22)
	_bursts["plume"] = _particles("Plume", SPRAY_ATLAS, 160, 1.4, true, 24, true)
	_streams["bubbles"] = _particles("Bubbles", BUBBLE_ATLAS, 260, 0.95, false, 21)
	var round_ones := (_streams["bubbles"].draw_pass_1 as QuadMesh).material as ShaderMaterial
	round_ones.set_shader_parameter("bubble", true)
	round_ones.set_shader_parameter("soften", 0.05)
	_streams["drips"] = _particles("Drips", SPRAY_ATLAS, 240, 1.15, false, 24, true)
	_streams["trail"] = _particles("Trail", SPRAY_ATLAS, 70, 0.8, false, 24)
	for k: Array in [["spray", 0.16], ["mist", 0.45], ["plume", 0.16]]:
		((_bursts[k[0]].draw_pass_1 as QuadMesh).material as ShaderMaterial).set_shader_parameter("glow", k[1])
	_shape_particles()
	clear()


## 0..3. Fewer sprites and a coarser disc on the low settings.
func set_quality(q: int) -> void:
	_amount = [0.35, 0.65, 1.0, 1.35][clampi(q, 0, 3)]
	for d: Dictionary in [_bursts, _streams]:
		for k: String in d:
			var p: GPUParticles3D = d[k]
			p.amount = maxi(4, roundi(float(p.get_meta("amount")) * _amount))
	_patch.mesh = _disc(PATCH_RADIUS, [22, 32, 44, 60][q], [40, 56, 72, 96][q])


func set_colors(water: Color, foam: Color) -> void:
	sea.set_shader_parameter("water_color", water)
	sea.set_shader_parameter("crest_color", water.lerp(Color(0.25, 0.62, 0.62), 0.35))
	sea.set_shader_parameter("foam_color", foam)
	_wake_mat.set_shader_parameter("foam_color", foam)


## bias: how far the disc may win against the host's waves. Near a beach it must be small, or foam would lie on the sand.
func place(at: Vector3, water_level: float, bias := 0.8) -> void:
	level = water_level
	_put("depth_bias", bias)
	_patch.global_position = Vector3(at.x, water_level + 0.03, at.z)


## Everything off at once.
func clear() -> void:
	_trail.clear()
	_rings.clear()
	_churn = 0.0
	_wake_mesh.clear_surfaces()
	_wake.visible = false
	_patch.visible = false
	for c in _crowns:
		c.age = 1.0
		(c.node as Node3D).visible = false
	for k: String in _bursts:
		(_bursts[k] as GPUParticles3D).emitting = false
		(_bursts[k] as GPUParticles3D).visible = false
	for k: String in _streams:
		(_streams[k] as GPUParticles3D).emitting = false
		(_streams[k] as GPUParticles3D).visible = false
	for v: Array in [["dome_height", 0.0], ["collar", Vector3(5, 1.5, 0)], ["ring", Vector4(0, 1, 0, 0)], ["ring_b", Vector4(0, 1, 0, 0)], ["churn", Vector2.ZERO], ["boil", Vector4(0, 0, 1, 0)], ["noose", Vector2(6, 0)], ["shape", Vector4(0, 4, 1, 0)], ["glow", Vector4(0, 0, 3, 0)]]:
		_put(v[0], v[1])


func _put(key: String, value: Variant) -> void:
	if _values.get(key) != value:
		_values[key] = value
		sea.set_shader_parameter(key, value)


func shape(at: Vector3, heading: float, size: float, strength: float, blur: float, bend := 0.0) -> void:
	_put("shape", Vector4(strength, blur, size, bend))
	_put("shape_at", Vector4(at.x, at.z, sin(heading), cos(heading)))


func glow(at: Vector3, radius: float, energy: float) -> void:
	_put("glow", Vector4(at.x, at.z, radius, energy))


func boil(at: Vector3, radius: float, amount: float) -> void:
	_put("boil", Vector4(at.x, at.z, radius, amount))


func noose(radius: float, amount: float) -> void:
	_put("noose", Vector2(radius, amount))


func dome(at: Vector3, height: float, radius: float) -> void:
	_put("dome_at", Vector2(at.x, at.z))
	_put("dome_height", height)
	_put("dome_radius", radius)


func collar(radius: float, width: float, amount: float) -> void:
	_put("collar", Vector3(radius, width, amount))


## A ring of foam that runs outwards, with churned water left inside it.
func ring(at: Vector3, strength: float) -> void:
	_put("ring_at", Vector2(at.x, at.z))
	_rings.append({"age": 0.0, "strength": strength})
	if _rings.size() > 2:
		_rings.pop_front()
	_churn = maxf(_churn, minf(1.0, 0.62 + 0.3 * strength))
	_churn_radius = maxf(_churn_radius, 1.2 + 10.8 * strength)


## Radius of the thrown-up wall at its beginning and end.
func _wall(strength: float) -> Vector2:
	return Vector2(0.25 + 5.3 * strength, 0.7 + 11.3 * strength)


## Wall of water, spray and mist. strength 1 is the full breach.
func splash(at: Vector3, strength: float) -> void:
	var pick: Dictionary = _crowns[0]
	for c in _crowns:
		if c.age > pick.age:
			pick = c
	pick.age = 0.0
	pick.life = 1.05 + 0.55 * strength
	var m: ShaderMaterial = pick.mat
	m.set_shader_parameter("radius_from", _wall(strength).x)
	m.set_shader_parameter("radius_to", _wall(strength).y)
	m.set_shader_parameter("height", 0.45 + 7.6 * strength)
	(pick.node as Node3D).global_position = Vector3(at.x, level, at.z)
	(pick.node as Node3D).visible = true
	_burst("spray", at, strength)
	_burst("mist", at, strength)
	ring(at, strength)


func _burst(kind: String, at: Vector3, strength: float) -> void:
	var p: GPUParticles3D = _bursts[kind]
	var m := p.process_material as ParticleProcessMaterial
	p.global_position = at
	p.visible = true
	match kind:
		"spray":
			m.emission_ring_radius = 0.2 + 5.4 * strength
			m.emission_ring_inner_radius = 0.1 + 3.4 * strength
			m.initial_velocity_min = 2.0 + 6.0 * strength
			m.initial_velocity_max = 4.0 + 14.0 * strength
			m.scale_min = 0.13 + 0.13 * strength
			m.scale_max = 0.32 + 0.56 * strength
		"mist":
			m.emission_ring_radius = 0.2 + 6.6 * strength
			m.initial_velocity_min = 0.6 + 1.2 * strength
			m.initial_velocity_max = 1.5 + 4.0 * strength
			m.scale_min = 0.5 + 3.1 * strength
			m.scale_max = 0.9 + 7.0 * strength
		"plume":
			m.initial_velocity_min = 4.0 + 7.0 * strength
			m.initial_velocity_max = 8.0 + 13.0 * strength
			m.scale_min = 0.22 + 0.33 * strength
			m.scale_max = 0.4 + 1.0 * strength
			p.amount_ratio = clampf(0.12 + 1.2 * strength, 0.0, 1.0)
	p.restart()
	p.emitting = true


## A column of water from the blowhole or the mouth. direction need not be vertical.
func plume(at: Vector3, direction: Vector3, strength: float) -> void:
	var p: GPUParticles3D = _bursts["plume"]
	(p.process_material as ParticleProcessMaterial).direction = direction.normalized()
	_burst("plume", at, strength)


## Continuous effects: "bubbles", "drips", "trail". rate 0 stops them.
func stream(kind: String, at: Vector3, radius: float, rate: float) -> void:
	var p: GPUParticles3D = _streams[kind]
	var on := rate > 0.01
	if on:
		p.global_position = at
		var m := p.process_material as ParticleProcessMaterial
		m.emission_ring_radius = radius
		m.emission_ring_inner_radius = radius * (0.0 if kind != "drips" else 0.75)
		p.amount_ratio = clampf(rate, 0.02, 1.0)
		p.visible = true
	p.emitting = on


## Call every frame while the fin is up.
func wake(at: Vector3, direction: Vector3, strength: float) -> void:
	if not _trail.is_empty() and (_trail[-1].at as Vector3).distance_to(at) > 9.0:
		# it has come up somewhere else: end the old ribbon and begin a new one, with nothing in between
		var end: Dictionary = _trail[-1].duplicate()
		end.k = 0.0
		_trail.append(end)
		strength = 0.0
	if _trail.is_empty() or (_trail[-1].at as Vector3).distance_to(at) > 0.55:
		_trail.append({"at": Vector3(at.x, level, at.z), "side": Vector3(-direction.z, 0, direction.x).normalized(), "age": 0.0, "k": strength})
		if _trail.size() > 90:
			_trail.pop_front()


func tick(delta: float) -> void:
	for c in _crowns:
		if c.age < 1.0:
			c.age = minf(1.0, c.age + delta / float(c.life))
			(c.mat as ShaderMaterial).set_shader_parameter("age", c.age)
			if c.age >= 1.0:
				(c.node as Node3D).visible = false
	var slot := 0
	for r in _rings:
		r.age += delta
		var a: float = r.age
		var k: float = r.strength
		# starts under the wall of water and runs on when that has fallen
		var grow := 1.0 - pow(1.0 - minf(1.0, a / (1.05 + 0.55 * k)), 2.2)
		var radius := lerpf(_wall(k).x, _wall(k).y, grow) + a * (0.6 + 1.9 * k)
		_put("ring" if slot == 0 else "ring_b", Vector4(radius, 0.9 + 0.5 * k + a * 0.9, minf(1.4, 0.5 + k) * exp(-a * 0.62), 1.0 * k * exp(-a * 1.3) * smoothstep(0.0, 0.15, a)))
		slot += 1
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < 6.0)
	if _churn > 0.0:
		_churn = maxf(0.0, _churn - delta * 0.105)
		_churn_radius += delta * 0.8
		_put("churn", Vector2(_churn_radius, _churn))
		if _churn <= 0.0:
			_churn_radius = 0.0
	_draw_wake(delta)
	_patch.visible = _busy()


## True while anything can still be seen, so that the owner may switch the node off afterwards.
func _busy() -> bool:
	return _churn > 0.0 or not _rings.is_empty() or (_values["shape"] as Vector4).x > 0.002 or (_values["glow"] as Vector4).w > 0.002 or (_values["boil"] as Vector4).w > 0.002 or (_values["noose"] as Vector2).y > 0.002 or absf(_values["dome_height"]) > 0.01 or (_values["collar"] as Vector3).z > 0.002


func is_quiet() -> bool:
	return not _busy() and _trail.is_empty() and _crowns.all(func(c: Dictionary) -> bool: return c.age >= 1.0)


func _draw_wake(delta: float) -> void:
	for t in _trail:
		t.age += delta
	while not _trail.is_empty() and _trail[0].age > TRAIL_LIFE:
		_trail.pop_front()
	_wake_mesh.clear_surfaces()
	_wake.visible = _trail.size() >= 2
	if not _wake.visible:
		return
	# two arms that drift apart, and the churned strip between them
	for arm: Vector3 in [Vector3(-1.0, 0.70, 0.95), Vector3(1.0, 0.70, 0.95), Vector3(0.0, 0.55, 1.0)]:
		_wake_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _wake_mat)
		for t in _trail:
			var a: float = t.age / TRAIL_LIFE
			var side: Vector3 = t.side
			var mid: Vector3 = t.at + side * arm.x * (0.30 + t.age * 1.15)
			var wide: float = 0.45 + float(t.age) * arm.y
			for s: float in [-1.0, 1.0]:
				_wake_mesh.surface_set_color(Color(1, 1, 1, float(t.k) * arm.z))
				_wake_mesh.surface_set_normal(Vector3.UP)
				_wake_mesh.surface_set_uv(Vector2(0.5 + 0.5 * s, a))
				_wake_mesh.surface_add_vertex(to_local(mid + side * s * wide + Vector3.UP * 0.05))
		_wake_mesh.surface_end()


func _disc(radius: float, rings: int, segments: int) -> ArrayMesh:
	var v := PackedVector3Array([Vector3.ZERO])
	var n := PackedVector3Array([Vector3.UP])
	var ix := PackedInt32Array()
	for r in rings:
		var d := radius * pow(float(r + 1) / rings, 1.55)
		for s in segments:
			var a := TAU * s / segments
			v.append(Vector3(cos(a) * d, 0, sin(a) * d))
			n.append(Vector3.UP)
	for s in segments:
		ix.append_array([0, 1 + s, 1 + (s + 1) % segments])
	for r in rings - 1:
		for s in segments:
			var a := 1 + r * segments + s
			var b := 1 + r * segments + (s + 1) % segments
			ix.append_array([a, a + segments, b, b, a + segments, b + segments])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func _sheet(around: int, up: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for y in up + 1:
		for x in around + 1:
			uv.append(Vector2(float(x) / around, float(y) / up))
			v.append(Vector3(uv[-1].x, uv[-1].y, 0))
			n.append(Vector3.UP)
	for y in up:
		for x in around:
			var a := y * (around + 1) + x
			ix.append_array([a, a + 1, a + around + 1, a + 1, a + around + 2, a + around + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func _particles(title: String, atlas: Texture2D, amount: int, life: float, once: bool, priority: int, upright := false) -> GPUParticles3D:
	var m := ShaderMaterial.new()
	m.shader = PUFF
	m.render_priority = priority
	m.set_shader_parameter("atlas", atlas)
	m.set_shader_parameter("upright", upright)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = m
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_height = 0.2
	pm.angle_min = 0.0 if upright else -180.0
	pm.angle_max = 0.0 if upright else 180.0
	pm.particle_flag_align_y = upright
	var p := GPUParticles3D.new()
	p.name = title
	p.amount = amount
	p.lifetime = life
	p.one_shot = once
	p.explosiveness = 0.92 if once else 0.0
	p.emitting = false
	p.local_coords = false
	p.fixed_fps = 0
	p.interpolate = false
	p.process_material = pm
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-40, -12, -40), Vector3(80, 60, 80))
	p.set_meta("amount", amount)
	add_child(p)
	return p


func _shape_particles() -> void:
	var grow := func(points: Array) -> CurveTexture:
		var c := Curve.new()
		for q: Vector2 in points:
			c.add_point(q)
		var t := CurveTexture.new()
		t.curve = c
		return t
	var fade := func(points: Array) -> GradientTexture1D:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array(points.map(func(q: Vector2) -> float: return q.x))
		g.colors = PackedColorArray(points.map(func(q: Vector2) -> Color: return Color(1, 1, 1, q.y)))
		var t := GradientTexture1D.new()
		t.gradient = g
		return t
	var gravity := {"Spray": -15.0, "Mist": -0.6, "Plume": -13.0, "Bubbles": 0.6, "Drips": -12.0, "Trail": -9.0}
	for d: Dictionary in [_bursts, _streams]:
		for k: String in d:
			var p: GPUParticles3D = d[k]
			var m := p.process_material as ParticleProcessMaterial
			m.gravity = Vector3(0, gravity[String(p.name)], 0)
			m.direction = Vector3.UP
			match String(p.name):
				"Spray":
					m.spread = 34.0
					m.radial_accel_min = 1.0
					m.radial_accel_max = 4.0
					m.scale_curve = grow.call([Vector2(0, 0.35), Vector2(0.25, 0.8), Vector2(1, 1.0)])
					m.color_ramp = fade.call([Vector2(0, 0.0), Vector2(0.05, 0.95), Vector2(0.45, 0.70), Vector2(1, 0.0)])
				"Mist":
					m.spread = 55.0
					m.damping_min = 0.6
					m.damping_max = 1.4
					m.scale_curve = grow.call([Vector2(0, 0.35), Vector2(0.3, 0.8), Vector2(1, 1.25)])
					m.color_ramp = fade.call([Vector2(0, 0.0), Vector2(0.10, 0.15), Vector2(0.5, 0.08), Vector2(1, 0.0)])
				"Plume":
					m.emission_ring_radius = 0.35
					m.spread = 9.0
					m.scale_curve = grow.call([Vector2(0, 0.35), Vector2(0.4, 0.9), Vector2(1, 1.3)])
					m.color_ramp = fade.call([Vector2(0, 0.0), Vector2(0.05, 0.95), Vector2(0.6, 0.6), Vector2(1, 0.0)])
					p.explosiveness = 0.55
				"Bubbles":
					m.spread = 12.0
					m.initial_velocity_min = 0.2
					m.initial_velocity_max = 0.8
					m.scale_min = 0.03
					m.scale_max = 0.12
					m.scale_curve = grow.call([Vector2(0, 0.2), Vector2(0.75, 1.0), Vector2(1, 1.25)])
					m.color_ramp = fade.call([Vector2(0, 0.0), Vector2(0.2, 0.8), Vector2(0.85, 0.85), Vector2(1, 0.0)])
				"Drips":
					m.spread = 20.0
					m.initial_velocity_min = 0.2
					m.initial_velocity_max = 1.6
					m.scale_min = 0.12
					m.scale_max = 0.36
					m.color_ramp = fade.call([Vector2(0, 0.0), Vector2(0.12, 0.8), Vector2(0.7, 0.55), Vector2(1, 0.0)])
				"Trail":
					m.spread = 180.0
					m.initial_velocity_min = 0.3
					m.initial_velocity_max = 1.4
					m.scale_min = 0.35
					m.scale_max = 0.95
					m.color_ramp = fade.call([Vector2(0, 0.9), Vector2(0.5, 0.5), Vector2(1, 0.0)])
