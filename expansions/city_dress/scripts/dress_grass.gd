class_name DressGrass extends Grass
## The grass of the old country, growing in the park of New Nibbling: the same blades, the same wind, another map.
var _amount := -1.0


## The park, from its own maps.
func plant() -> void:
	DressPark._read(); var n := 513; var w := DressPark._wide; var h := DressPark._tall; var high := Image.create_empty(n, n, false, Image.FORMAT_RF); var cover := Image.create_empty(n, n, false, Image.FORMAT_RG8)
	high.fill(Color(MuseCityConfig.WALK_Y, 0, 0)); high.blit_rect(Image.create_from_data(w, h, false, Image.FORMAT_RF, DressPark._high.to_byte_array()), Rect2i(0, 0, w, h), Vector2i.ZERO)
	for j in h:
		for i in w:
			var s := DressPark._soft.get_pixel(i, j); var k := DressPark._in.get_pixel(i, j); var edge := (s.r - 0.5) * 5.0; var pond := (k.b - 0.5) * 16.0; var c := smoothstep(0.05, 0.45, edge) * (1.0 - s.g * 0.80) * (1.0 - smoothstep(0.2, 0.5, k.g)) * smoothstep(0.1, 0.6, pond) * (1.0 - smoothstep(0.1, 0.4, s.a)) * smoothstep(0.55, 0.9, k.a * 25.5)
			if c > 0.0: cover.set_pixel(i, j, Color(c, clampf(s.b * 1.1 + 0.25 * smoothstep(1.2, 0.1, edge), 0.0, 1.0), 0))
	sow(high, cover, DressPark._from, DressPark._step)


## Two square maps, how high the ground is and how thick and how long the grass stands on it.
func sow(high: Image, cover: Image, from: Vector2, step: float) -> void:
	_high = high.get_data().to_float32_array(); _cover = cover; _from = from; _step = step; _side = high.get_width(); mat = ShaderMaterial.new(); mat.shader = preload("res://shaders/park_grass.gdshader")
	mat.set_shader_parameter("height_map_c", ImageTexture.create_from_image(high)); mat.set_shader_parameter("control_map_c", ImageTexture.create_from_image(cover)); mat.set_shader_parameter("field_c", Vector4(from.x, from.y, step, _side)); mat.set_shader_parameter("lamp_map", load(DressPark.AT + "lamps.png")); set_amount(1.0)


var _cover: Image
var _high := PackedFloat32Array()
var _from := Vector2.ZERO
var _step := 0.5
var _side := 0


func set_amount(amount: float) -> void: _amount = amount; super(amount)


## As thick as the grass at home, whatever the player has asked for.
func walk(a: Vector3, b: Vector3) -> void:
	var home: Grass = Quality.world.terrain.grass if Quality.world and Quality.world.terrain else null; var want := 0.0 if home == null or home._gap.is_empty() else pow(float(RINGS[0].gap) / home._gap[0], 2.0)
	if absf(want - _amount) > 0.01: set_amount(want)
	follow(Vector2(a.x, a.z), Vector2(b.x, b.z)); mat.set_shader_parameter("step_spot", [Vector4(a.x, a.y, a.z, 0.55), Vector4(b.x, b.y, b.z, 0.55), Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])


func _box(r: int, k: Vector2i, s: float) -> AABB:
	var key := Vector3i(r, k.x, k.y); if _known.has(key): return _known[key]
	var a := Vector2(k) * s; var grows := false; var lo := INF; var hi := -INF
	for j in 9:
		for i in 9:
			var u := roundi((a.x + s * i / 8.0 - _from.x) / _step); var v := roundi((a.y + s * j / 8.0 - _from.y) / _step); if u < 0 or v < 0 or u >= _side or v >= _side: continue
			var h := _high[v * _side + u]; lo = minf(lo, h); hi = maxf(hi, h); grows = grows or _cover.get_pixel(u, v).r > 0.0
	_known[key] = AABB(Vector3(a.x - 0.5, lo - 1.0, a.y - 0.5), Vector3(s + 1.0, hi - lo + 2.6, s + 1.0)) if grows else AABB(); return _known[key]
