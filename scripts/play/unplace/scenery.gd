class_name UnScenery extends Node3D
## Everything in The Unplace that only stands there: the land, the painted sky, the curtains, the bed, the choir's cliffs, the trees, and its air and light. All places are in metres from the middle of the bed; x runs east, z south.

const SUN := Vector3(-0.74, 0.60, 0.30)		# where the light comes from: the chandelier over the pasture
const MOON := Vector3(0.084, 0.603, -0.793)		# and in the evening, when there is a moon up there
const ROUND := 215.0						# metres to the sky
const MOON_BED := Vector3(0, 2.9, -11.5)	# the middle of the moon's chin on its bed
const CHOIR := Vector3(106, 0, -8)
const TABLE := Vector3(0, -3.6, -142)
var land: UnLand
var env: Environment
var sun: DirectionalLight3D
var chandelier: MeshInstance3D
var dusk := 0.0					# 0 afternoon, 1 evening
var canvas: ShaderMaterial
var _sky: ShaderMaterial
var _glow: Array[OmniLight3D] = []
var solids: Node3D


func setup(e: Environment) -> void:
	env = e; air(env); _sky = env.sky.sky_material; solids = Node3D.new(); solids.name = "Solids"; add_child(solids)
	land = UnLand.new(); land.name = "Land"; add_child(land); land.setup(); sun = lamp(); add_child(sun)
	_hang(); _foyer(); _bed(); _cliffs(); _table(); _grow(); _wonders(); evening(0.0)
func settle(at: Vector3) -> void: land.settle(at)


# ---- air and light -----------------------------------------------------------------------------------------------------------
static func air(e: Environment) -> void:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/un_sky.gdshader"); m.set_shader_parameter("far", UnKit.fetch(UnKit.HOME + "far.webp")); var s := Sky.new(); s.sky_material = m; s.radiance_size = Sky.RADIANCE_SIZE_256; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL; e.sky = s; e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_sky_contribution = 1.0; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true; e.ssao_radius = 1.6; e.ssao_intensity = 2.4; e.ssao_power = 1.5; e.ssao_detail = 0.6; e.ssao_light_affect = 0.15
	# as if a stocking had been pulled over the lens: everything bright has a soft edge, and none of it moves
	e.glow_enabled = true; e.glow_intensity = 0.75; e.glow_strength = 1.05; e.glow_bloom = 0.10; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT; e.glow_hdr_threshold = 0.9
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_EXPONENTIAL; e.fog_sky_affect = 0.0; e.fog_aerial_perspective = 0.0; e.adjustment_enabled = true
	e.volumetric_fog_anisotropy = 0.55; e.volumetric_fog_length = 130.0; e.volumetric_fog_ambient_inject = 0.30; e.volumetric_fog_sky_affect = 0.0; e.volumetric_fog_gi_inject = 0.0
static func lamp() -> DirectionalLight3D:
	var l := DirectionalLight3D.new(); l.name = "Chandelier"; l.layers = Unplace.OWN; l.light_cull_mask = Unplace.OWN; l.shadow_caster_mask = Unplace.OWN; l.look_at_from_position(SUN, Vector3.ZERO); l.shadow_enabled = true; l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; l.directional_shadow_max_distance = 210.0; l.directional_shadow_split_1 = 0.055; l.directional_shadow_split_2 = 0.15; l.directional_shadow_split_3 = 0.40; l.directional_shadow_blend_splits = true; l.directional_shadow_fade_start = 0.85
	l.shadow_bias = 0.04; l.shadow_normal_bias = 1.1; l.light_angular_distance = 0.0; l.shadow_blur = 1.1; return l


## From a long afternoon (0) to the evening everybody has been waiting for (1). Whoever calls this does it slowly.
func evening(t: float) -> void:
	dusk = t; var m := func(a: Variant, b: Variant) -> Variant: return a.lerp(b, t) if a is Color else lerpf(a, b, t)
	sun.look_at_from_position(SUN.lerp(MOON, smoothstep(0.0, 1.0, t)).normalized(), Vector3.ZERO); sun.light_color = m.call(Color(1.0, 0.80, 0.58), Color(0.62, 0.66, 1.0)); sun.light_energy = m.call(2.7, 0.62); env.ambient_light_energy = m.call(0.72, 1.15); env.tonemap_exposure = m.call(0.80, 1.05); env.tonemap_agx_contrast = m.call(1.36, 1.32); env.adjustment_saturation = m.call(1.20, 1.14); env.adjustment_contrast = 1.0; env.adjustment_brightness = 1.0
	env.fog_light_color = m.call(Color(0.93, 0.68, 0.58), Color(0.20, 0.15, 0.30)); env.fog_density = m.call(0.00085, 0.0012); env.fog_sun_scatter = m.call(0.20, 0.0); env.fog_height = 0.0; env.fog_height_density = 0.0
	env.volumetric_fog_density = m.call(0.0020, 0.0032); env.volumetric_fog_albedo = m.call(Color(1.0, 0.86, 0.80), Color(0.72, 0.70, 1.0)); sun.light_volumetric_fog_energy = m.call(1.1, 0.8)
	canvas.set_shader_parameter("evening", t); _sky.set_shader_parameter("evening", t); land.milk.set_shader_parameter("evening", t); for l in _glow: l.light_energy = float(l.get_meta("full")) * m.call(0.35, 1.0)


## A small warm light. There are few of them, and they never flicker.
func glow(at: Vector3, wide := 12.0, strong := 3.0, tone := Color(1.0, 0.66, 0.36), to: Node3D = null) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = at; l.omni_range = wide; l.light_color = tone; l.light_energy = strong; l.set_meta("full", strong); l.layers = Unplace.OWN; l.light_cull_mask = Unplace.OWN; l.shadow_enabled = false; l.distance_fade_enabled = true; l.distance_fade_begin = 110.0; l.distance_fade_length = 30.0; l.light_volumetric_fog_energy = 0.6; (to if to else self).add_child(l); _glow.append(l); return l


# ---- what stands there ---------------------------------------------------------------------------------------------------------
func put(g: MeshInstance3D, solid := "", convex := false) -> MeshInstance3D:
	add_child(g); if solid != "": solids.add_child(UnKit.solid(g, solid, convex))
	return g
func _sheet(id: String, at := Vector3.ZERO, o := {}) -> MeshInstance3D: var g := UnKit.cast(id, at); g.material_override = UnKit.cloth("un_sheet", o); add_child(g); return g


func _hang() -> void:
	canvas = UnKit.cloth("un_canvas", { "far": UnKit.fetch(UnKit.HOME + "far.webp") }); var g := UnKit.cast("sky"); g.name = "Sky"; g.material_override = canvas; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
	solids.add_child(_wall()); chandelier = put(UnKit.scan("lamp", SUN.normalized() * 186.0 + Vector3(0, 22, 0), 34.0, 20.0, { "dull": 0.8 })); chandelier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Where the sky has come undone, and one can slip through.
static func gap(p: Vector3, more := 0.0) -> bool: var a := atan2(p.z, p.x) - UnBehind.SLIT; return absf(a) * ROUND < 3.2 - 0.24 * (p.y - UnBehind.FLOOR) + more
## Nobody gets through anywhere else. It is only cloth, but it is very well sewn.
func _wall() -> StaticBody3D:
	var f := PackedVector3Array(); const N := 720
	for i in N:
		var a := TAU * i / N; var b := TAU * (i + 1) / N; var p := Vector3(cos(a), 0, sin(a)) * ROUND; var q := Vector3(cos(b), 0, sin(b)) * ROUND; var y := -16.0
		while y < 70.0:
			var up := 3.0 if y >= UnBehind.FLOOR - 0.1 and y < UnBehind.FLOOR + 14.0 else UnBehind.FLOOR - y if y < UnBehind.FLOOR else 70.0 - y; var mid := (p + q) * 0.5 + Vector3(0, y + up * 0.5, 0)
			if y < UnBehind.FLOOR - 0.1 or not gap(mid): var u := Vector3(0, y, 0); var v := Vector3(0, y + up, 0); f.append_array([p + u, q + u, q + v, p + u, q + v, p + v])
			y += up
	var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(f); var c := CollisionShape3D.new(); c.shape = s; var w := StaticBody3D.new(); w.name = "Sky"; w.collision_layer = 1; w.collision_mask = 0; w.set_meta("surface", "cloth"); w.add_child(c); return w


func _foyer() -> void:
	var y := 15.6; var red := { "tile": 2.6, "sway": 0.35 }; _sheet("curtain_l", Vector3(0, y, 113), red); _sheet("curtain_r", Vector3(0, y, 113), red); _sheet("swags", Vector3(0, y + 59.0, 113.6), { "tile": 2.6 })
	for side: int in 2: var t := _sheet("curtain_tie", Vector3(float(land.plan.tie[side]), y + 15.4, 113.4), { "tile": 0.8 }); if side == 1: t.scale.x = -1.0
	var run := _sheet("runner", Vector3.ZERO, { "carpet": 1.0, "tile": 1.15 }); run.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# rows of seats for an audience that has not come yet. The moss has
	var r := RandomNumberGenerator.new(); r.seed = 7
	for row in 5: for i in range(-7, 8):
		if absi(i) < 1 + int(row < 2): continue
		var a := i * 0.105; var far := 34.0 + row * 5.2; var x := sin(a) * far * 1.25; var z := 118.0 + cos(a) * far; var sunk := r.randf_range(0.02, 0.30) + (0.45 if r.randf() < 0.12 else 0.0); var g := UnKit.scan("armchair", land.at(x, z, -sunk), 1.55, 180.0 + rad_to_deg(a) * 0.8 + r.randf_range(-7, 7), { "grey": 0.9, "bright": 0.30, "wash": Color(0.88, 0.16, 0.20), "moss": 0.42, "tile": 0.8, "page": 1.0 }); g.rotate_object_local(Vector3.RIGHT, r.randf_range(-0.07, 0.07)); g.rotate_object_local(Vector3.BACK, r.randf_range(-0.10, 0.10)); put(g, "cloth", true)
	for i in range(-6, 7): if absi(i) > 0: var p := land.at(i * 3.0, 115.6, 0.0); put(UnKit.scan("shell", p, 7.0, 90.0 + i * 5.0, { "wash": Color(1.0, 0.90, 0.84) })); if absi(i) % 2 == 0: glow(p + Vector3(0, 0.7, 0.7), 9.0, 2.2)


func _bed() -> void:
	var k := 22.0; var at := Vector3(-0.77, -7.0, 0.66); put(UnKit.scan("bed", at, k, 0.0, { "grey": 0.25, "wash": Color(1.0, 0.90, 0.88), "bright": 0.14, "tile": 0.10, "page": 7.0 }), "cloth")
	for q: Array in [[-7.4, -18.6, 12.0, 27.0], [7.6, -18.9, -10.0, 26.0], [0.2, -16.6, 2.0, 25.0]]: var g := UnKit.scan("cushions", Vector3(q[0], 2.4, q[1]), q[3], q[2], { "grey": 0.96, "bright": 0.62, "wash": Color(0.98, 0.93, 0.90), "tile": 0.05, "page": 7.0 }); g.rotate_object_local(Vector3.RIGHT, -0.32); put(g, "cloth")


## In the east the hills open their mouths. These are what they are set in.
func _cliffs() -> void:
	for q: Array in [["cliff_a", -58.0, 39.0, 0.74, -2.0], ["cliff_b", -8.0, 42.0, 0.80, -2.0], ["cliff_a", 44.0, 40.0, 0.70, -2.0], ["cliff_b", 92.0, 41.0, 0.62, -2.5], ["cliff_c", -98.0, 40.0, 0.95, -1.0], ["cliff_b", 20.0, 62.0, 1.0, 3.0], ["cliff_a", -34.0, 66.0, 1.1, 2.0]]:
		var a := deg_to_rad(q[1]); var x := CHOIR.x + cos(a) * float(q[2]); var z := CHOIR.z + sin(a) * float(q[2]); var g := UnKit.cast(q[0], Vector3(x, land.height(x, z) + float(q[4]), z), q[3], { "tile": 5.0, "deep": 1.1 }); g.rotation.y = -a - PI * 0.5; g.lod_bias = 0.5; put(g, "stone")


func _table() -> void:
	var china := { "dull": 0.8 }; put(UnKit.scan("plate", TABLE, 160.0, 0.0, { "dull": 0.8, "tile": 0.012, "page": 16.0 }), "stone"); var up := TABLE + Vector3(0, 1.75, 0)
	put(UnKit.scan("teapot", up + Vector3(-1.2, 0, -1.5), 46.0, 118.0, china), "stone", true); put(UnKit.scan("cake", up + Vector3(5.6, 0.0, 3.4), 24.0, 30.0, { "bright": 0.12 }), "cloth"); put(UnKit.scan("croissant", up + Vector3(-6.6, 0.15, 4.2), 24.0, 24.0), "cloth", true); put(UnKit.scan("sugar", up + Vector3(3.0, 0, -6.4), 34.0, 200.0, china), "stone", true)
	for q: Array in [[-7.8, -3.2, 40.0], [0.4, -8.8, 10.0], [8.3, -2.6, -70.0]]: put(UnKit.scan("cup", up + Vector3(q[0], 0.35, q[1]), 30.0, q[2], china), "stone"); put(UnKit.scan("saucer", up + Vector3(q[0], 0, q[1]), 34.0, 0.0, china))


## What grows here is what grows on balconies at home, only nobody told it when to stop.
func _grow() -> void:
	var flat := { "fern_a": 78.0, "fern_b": 78.0, "aroid_a": 90.0, "aroid_b": 90.0, "aroid_c": 80.0, "gazania_a": 58.0, "gazania_b": 58.0, "succulent_a": 80.0, "succulent_b": 80.0, "iceplant": 60.0 }
	for q: Array in land.plan.grown:
		var id: String = q[0]; var at := Vector3(q[1], q[2], q[3]); var k: float = q[5]; var far: float = flat.get(id, 0.0); var g: MeshInstance3D
		if id == "cliff_c": g = put(_stone(id, at + Vector3(0, -0.4, 0), k, q[4]), "stone"); continue
		if id == "rock": g = put(UnKit.scan(id, at + Vector3(0, -0.25 * k, 0), k * 1.4, q[4], { "grey": 0.92, "wash": Color(0.84, 0.76, 0.96), "bright": 0.46, "moss": 0.45, "tile": 0.45, "page": 20.0 }), "stone", true); continue
		var o := { "reach": far * clampf(k / 2.0, 0.8, 1.5) } if far > 0.0 else {}; g = UnKit.scan(id, at - Vector3(0, 0.03 * k, 0), k, q[4], o); g.set_instance_shader_parameter("kind", float(q[6])); add_child(g)
		if far > 0.0: g.visibility_range_end = float(o.reach) + 1.0; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var n := land.normal(at.x, at.z); g.transform = Transform3D(Basis(Quaternion(Vector3.UP, n)) * g.basis, g.position)
		else: var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = (0.42 if id == "jacaranda" else 0.10) * k; s.height = (7.0 if id == "jacaranda" else 1.6) * k; c.shape = s; b.add_child(c); b.position = at + Vector3(0, s.height * 0.4, 0); b.set_meta("surface", "wood"); solids.add_child(b)
		# every third quiver tree has been given a lampshade, so that it knows what it is for
		if id.begins_with("quiver") and fmod(float(q[6]) * 97.0, 1.0) < 0.45: var top := at + Vector3(0, (2.45 if id == "quiver_a" else 1.30) * k, 0); put(UnKit.cast("shade_hat", top, 1.9 * k * 0.62, { "tile": 0.7 })); glow(top - Vector3(0, 0.25 * k, 0), 8.0 + 2.0 * k, 2.6)
func _stone(id: String, at: Vector3, k: float, yaw: float) -> MeshInstance3D: var g := UnKit.cast(id, at, k, { "tile": 5.0, "deep": 1.1 }); g.rotation.y = deg_to_rad(yaw); g.lod_bias = 0.5; return g


## Things that are far too large, or in the wrong place, and do not mind.
func _wonders() -> void:
	var g := UnKit.scan("bust", land.at(-128, -36, -9.0), 62.0, 68.0, { "grey": 0.85, "bright": 0.92, "wash": Color(1.0, 0.92, 0.92), "moss": 0.40, "tile": 0.060, "page": 16.0 }); g.rotate_object_local(Vector3.BACK, 0.22); g.rotate_object_local(Vector3.RIGHT, -0.16); put(g, "stone")
	g = UnKit.scan("shell", land.at(-150, 62, -1.0), 190.0, 40.0, { "wash": Color(1.0, 0.86, 0.82), "tile": 0.02, "page": 16.0, "moss": 0.25 }); g.rotate_object_local(Vector3.RIGHT, 0.3); put(g, "stone")
	for q: Array in [[-31.0, -98.0, 20.0, 9.0], [36.0, -104.0, -35.0, 8.0], [52.0, -122.0, 60.0, 10.0], [-49.0, -118.0, -70.0, 10.5], [68.0, -101.0, 10.0, 7.5]]: put(UnKit.scan("heron", Vector3(q[0], -5.2, q[1]), q[3], q[2], { "grey": 0.9, "bright": 0.45, "wash": Color(0.98, 0.56, 0.56) }))
	for q: Array in [[14.0, 96.0, 40.0], [-13.0, 71.0, -60.0], [31.0, 44.0, 100.0], [70.0, 13.0, -20.0], [-71.0, 38.0, 35.0], [-49.0, -36.0, 80.0]]: var p := land.at(q[0], q[1], -0.1); put(UnKit.scan("oil_lamp", p, 3.4, q[2]), "stone", true); glow(p + Vector3(0, 1.9, 0), 11.0, 2.4)
