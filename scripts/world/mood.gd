class_name Mood extends Node3D
## Light, sky, haze and lamps. data/moods.json has some hours of the day; everything in between is mixed from them.

signal night_fell
signal day_broke
var env: Environment
var we: WorldEnvironment
var sun: DirectionalLight3D		# or the moon, when the sun has gone
var sky: ShaderMaterial
var lamp_power := 0.0
var current := ""				# which hour was chosen, or "passes"
var hour := 8.0
var minutes := 24.0			# how long a day lasts when time passes
var list: Dictionary			# the hours that can be chosen
var world: World
var _keys: Array[Dictionary] = []
var _lamps: Dictionary
var _glow := -1.0
var _next := 0.0
var _dark := false


## Dark enough for the ones who only come out at night.
var night: bool:
	get: return hour > 21.0 or hour < 5.3
var passing: bool:
	get: return current == "passes"


func setup(w: World) -> void:
	world = w; var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/moods.json")); minutes = d.day_minutes; _lamps = d.lamps; list = {}
	for id: String in d.keys: var m: Dictionary = d.keys[id]; _colours(m); _colours(m.sky); _keys.append(m); if m.has("name"): list[id] = m
	_keys.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.hour < b.hour); env = Environment.new(); we = WorldEnvironment.new(); we.environment = env; add_child(we)
	we.compositor = Cleaner.crew()		# for every camera in this world: one player, both halves for two, the title and the wardrobe
	sky = ShaderMaterial.new(); sky.shader = preload("res://shaders/sky.gdshader"); sky.set_shader_parameter("cloud_noise", Terrain._noise(1024, 0.0045, 5, 12, false)); sky.set_shader_parameter("fine_noise", Terrain._noise(512, 0.014, 5, 40, false))
	var s := Sky.new(); s.sky_material = sky; s.radiance_size = Sky.RADIANCE_SIZE_256; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL; env.sky = s; env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.ambient_light_sky_contribution = 1.0; env.background_energy_multiplier = 1.0
	env.ssao_enabled = true; env.ssao_radius = 1.4; env.ssao_intensity = 2.2; env.ssao_power = 1.5; env.ssao_detail = 0.6; env.ssao_light_affect = 0.12
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_strength = 0.95; env.glow_bloom = 0.04; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT; env.glow_hdr_threshold = 1.1
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = 0.55; env.fog_height = 6.0; env.adjustment_enabled = true; env.adjustment_contrast = 1.0
	env.volumetric_fog_albedo = Color.WHITE; env.volumetric_fog_anisotropy = 0.62; env.volumetric_fog_length = 110.0; env.volumetric_fog_ambient_inject = 0.35; env.volumetric_fog_sky_affect = 0.0
	sun = DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = 170.0; sun.directional_shadow_split_1 = 0.055; sun.directional_shadow_split_2 = 0.15; sun.directional_shadow_split_3 = 0.40; sun.directional_shadow_blend_splits = true; sun.directional_shadow_fade_start = 0.85; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.4
	# No angular distance: with one, Godot 4.8 lets the edge of a shadow grow softer the farther away it is thrown, and for that it divides by how far that is from the front of the shadow map. Whatever stands farther towards the sun than that front is laid flat on it, the distance becomes a ten-thousandth,
	# and the edge many times as wide as the whole map. Then four single points in the corners of that map decided how much sun fell on everything that lies in the shade of a tower or of a tall house, nothing, a quarter, half or all of it, and up to nine times a second it changed its mind: the whole street flashed.
	sun.light_angular_distance = 0.0; sun.shadow_blur = 0.7; add_child(sun); apply("morning")


func _exit_tree() -> void: Cleaner.all.clear()


func _colours(m: Dictionary) -> void: for k: String in m: if m[k] is String and m[k].begins_with("#"): m[k] = Color(m[k])


## One of the hours with a name, and there it stays. Or "passes": the clock goes on from where it is.
func apply(id: String) -> void:
	current = id; if list.has(id): hour = list[id].hour
	show_hour(hour, true)


func _process(dt: float) -> void:
	if not passing: return
	hour = fposmod(hour + dt * 24.0 / (minutes * 60.0), 24.0); _turn(); _next -= dt; if _next <= 0.0: _next = 0.12; show_hour(hour)


func _between(h: float) -> Array:
	var i := 0
	while i < _keys.size() and _keys[i].hour <= h: i += 1
	var a := _keys[posmod(i - 1, _keys.size())]; var b := _keys[i % _keys.size()]; return [a, b, fposmod(h - a.hour, 24.0) / maxf(fposmod(b.hour - a.hour, 24.0), 0.001)]


static func _mix(a: Variant, b: Variant, t: float) -> Variant: return a.lerp(b, t) if a is Color else lerpf(a, b, t)
static func _way(height: float, from: float) -> Vector3: var h := deg_to_rad(height); var f := deg_to_rad(from); return Vector3(sin(f) * cos(h), sin(h), cos(f) * cos(h))
static func _angle(a: float, b: float, t: float) -> float: return a + wrapf(b - a, -180.0, 180.0) * t


## Where the sun and the moon are. This happens in every picture; the rest a few times a second.
func _turn() -> void:
	var q := _between(hour); var a: Dictionary = q[0]; var b: Dictionary = q[1]; var t: float = q[2]
	var s := Vector2(lerpf(a.sun_height, b.sun_height, t), _angle(a.sun_from, b.sun_from, t)); var m := Vector2(lerpf(a.moon_height, b.moon_height, t), _angle(a.moon_from, b.moon_from, t)); var moonlight: float = lerpf(a.moon_energy, b.moon_energy, t); var up := moonlight > 0.0 and s.x < 0.0; var w := m if up else s
	sun.rotation_degrees = Vector3(-w.x, w.y, 0); sun.light_energy = moonlight if up else lerpf(a.sun_energy, b.sun_energy, t); sun.light_color = Color(0.56, 0.71, 1.0) if up else _mix(a.sun_color, b.sun_color, t)
	sky.set_shader_parameter("sun_at", _way(s.x, s.y)); sky.set_shader_parameter("moon_at", _way(m.x, m.y)); sky.set_shader_parameter("moon", lerpf(a.moon, b.moon, t))


func show_hour(h: float, at_once := false) -> void:
	hour = h; if at_once: _turn()
	if night != _dark: _dark = night; (night_fell if _dark else day_broke).emit()
	var q := _between(h); var a: Dictionary = q[0]; var b: Dictionary = q[1]; var t: float = q[2]; var v := func(k: String, or_: Variant) -> Variant: return _mix(a.get(k, or_), b.get(k, or_), t)
	for k: String in a.sky: sky.set_shader_parameter(k, _mix(a.sky[k], b.sky[k], t))
	sun.light_volumetric_fog_energy = v.call("shafts", 1.0); env.ambient_light_energy = v.call("ambient", 1.0); env.tonemap_exposure = v.call("exposure", 1.0); env.tonemap_agx_contrast = v.call("contrast", 1.25); env.fog_light_color = v.call("fog_color", Color.WHITE); env.fog_density = v.call("fog", 0.001); env.fog_sun_scatter = v.call("fog_sun", 0.25); env.fog_height_density = v.call("fog_low", 0.0); env.adjustment_saturation = v.call("saturation", 1.1); env.volumetric_fog_density = v.call("haze", 0.004)
	for w in Packs.towers: var lit: float = v.call("rooms", 1.0); w.albedo_color = Color(0.10, 0.13, 0.24).lerp(Color.WHITE, clampf(lit * 1.2, 0.0, 1.0)); w.emission_energy_multiplier = 0.9 * (1.0 - smoothstep(0.05, 0.40, lit))
	var on := clampf(smoothstep(_lamps.on, _lamps.on + 0.35, h) + 1.0 - smoothstep(_lamps.off, _lamps.off + 0.35, h), 0.0, 1.0); RenderingServer.global_shader_parameter_set("lights_on", on); RenderingServer.global_shader_parameter_set("daylight", v.call("rooms", 1.0))
	if absf(on - _glow) > 0.02 or (on != _glow and (on == 0.0 or on == 1.0)):
		_glow = on; lamp_power = on * _lamps.power
		for g in Packs.glowers: g.emission_energy_multiplier = lerpf(1.0, _lamps.glow, on) if not g.has_meta("night") else on * _lamps.glow * 0.8
		for d: District in world.districts.values(): d.set_lamps(lamp_power)
