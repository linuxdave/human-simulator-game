class_name MuseSkin extends RefCounted
## What the streets of the city are made of: one material for all of it. Brick, stone, plaster, timber, slate, paving and cloth are the ones of the old town
## (Amazon Lumberyard Bistro, CC BY 4.0), stacked into one picture array when the game starts, so that a whole house is drawn in one go and a street of them costs next to nothing.
enum { BRICK, CLINKER, ASHLAR, BLOCKS, COURSED, SMOOTH, STUCCO, PALE, BOARDS, PAINT, PLANKS, OAK, SLATE, TIN, TILES, SETTS_ZIGZAG, SETTS_BIG, SETTS, METAL, SHUTTER, CLOTH, DIRT, GLAZED, MESH, FROST, GRAIN }
const ROOM := 60					# a window with a room behind it
const SIGN := 61					# painted: the name of the shop, its picture, its price list
const SHOP := 62					# the back of a shop, seen through its window
const LAMP := 63					# what shines
enum { OWN, WALL, TRIM, WOOD, AWNING }		# whose colour: that of the corner points, or one of the four a house is given
const AT := "res://assets/town/textures/"
## picture, relief, metres it covers, roughness, metal, how deep the relief is, and its own average colour (linear)
const LAYERS := [
	["brick_small_03_diff.webp", "brick_small_03_ddna.jpg", 1.15, 0.86, 0.0, 1.0, [0.2183, 0.0949, 0.0549]],
	["brick_small_02_diff.webp", "brick_small_02_ddna.jpg", 1.15, 0.80, 0.0, 1.0, [0.0635, 0.0303, 0.0246]],
	["brick_large_01_diff.webp", "brick_large_01_ddna.jpg", 2.7, 0.84, 0.0, 1.0, [0.4181, 0.4080, 0.3882]],
	["brick_large_02_diff.webp", "brick_large_02_ddna.jpg", 2.6, 0.80, 0.0, 1.0, [0.5411, 0.5582, 0.5887]],
	["brick_large_03_diff.webp", "brick_large_03_ddna.jpg", 2.6, 0.86, 0.0, 1.0, [0.2498, 0.2442, 0.2059]],
	["concrete_smooth_02_diff.webp", "plaster_01a_ddna.jpg", 3.0, 0.78, 0.0, 0.8, [0.3407, 0.3512, 0.3397]],
	["concrete_smooth_03_diff.webp", "concrete_smooth_03_ddna.jpg", 3.0, 0.88, 0.0, 1.0, [0.3151, 0.3071, 0.2876]],
	["concrete_smooth_01_diff.webp", "concrete_smooth_01_ddna.jpg", 3.0, 0.82, 0.0, 1.0, [0.5154, 0.5087, 0.5154]],
	["concrete_grooved_02_diff.webp", "concrete_grooved_02_ddna.jpg", 1.1, 0.74, 0.0, 1.0, [0.1936, 0.1849, 0.1799]],
	["wood_painted_flat_grey_01_diff.webp", "wood_painted_02_ddna.jpg", 1.6, 0.42, 0.0, 0.8, [0.2598, 0.2587, 0.2598]],
	["wood_planks_01_diff.webp", "wood_planks_01_ddna.jpg", 1.3, 0.80, 0.0, 1.0, [0.1022, 0.1035, 0.1022]],
	["wood_polished_01_diff.webp", "wood_polished_01_ddna.jpg", 1.3, 0.46, 0.0, 1.0, [0.0690, 0.0535, 0.0384]],
	["roofing_shingle_01_diff.webp", "roofing_shingle_01_ddna.jpg", 1.7, 0.72, 0.0, 1.0, [0.0553, 0.0629, 0.0609]],
	["roofing_metal_01_diff.webp", "roofing_metal_01_ddna.jpg", 2.1, 0.48, 0.35, 1.0, [0.0163, 0.0187, 0.0173]],
	["tile_hexagonal_01_diff.webp", "tile_hexagonal_01_ddna.jpg", 1.0, 0.36, 0.0, 1.0, [0.2890, 0.2691, 0.2401]],
	["pavement_brick_01_diff.webp", "pavement_brick_01_ddna.jpg", 1.9, 0.88, 0.0, 1.0, [0.2184, 0.2115, 0.2099]],
	["pavement_cobblestone_big_01_diff.webp", "pavement_cobblestone_big_01_ddna.jpg", 2.1, 0.80, 0.0, 1.0, [0.1149, 0.1093, 0.0977]],
	["pavement_cobblestone_03_diff.webp", "pavement_cobblestone_03_ddna.jpg", 1.6, 0.78, 0.0, 1.0, [0.1095, 0.1064, 0.1011]],
	["white.webp", "grain_metal_01_ddna.jpg", 1.0, 0.44, 0.55, 0.5, [1.0, 1.0, 1.0]],
	["concrete_smooth_01_diff.webp", "metal_rolldoor_01_ddna.jpg", 1.2, 0.52, 0.25, 1.0, [0.5154, 0.5087, 0.5154]],
	["paris_bistroawning_fabric_greyscale_01a_diff.webp", "paris_bistroawning_fabric_01a_ddna.jpg", 1.0, 0.92, 0.0, 0.5, [0.1394, 0.1326, 0.1222]],
	["ground_wet_01_diff.webp", "ground_wet_01_ddna.jpg", 1.6, 0.80, 0.0, 1.0, [0.0481, 0.0374, 0.0260]],
	["roofing_shingle_03_diff.webp", "roofing_shingle_03_ddna.jpg", 1.3, 0.24, 0.0, 0.8, [0.0874, 0.1670, 0.1797]],
	["grey_128.webp", "metal_hexagonal_grid_01_ddna.jpg", 0.5, 0.46, 0.5, 1.0, [0.2307, 0.2232, 0.2307]],
	["frosted_glass_diff.webp", "frosted_glass_ddna.jpg", 1.0, 0.18, 0.0, 0.6, [0.2307, 0.2232, 0.2307]],
	["wood_base_01_diff.jpg", "wood_planks_01_ddna.jpg", 1.4, 0.62, 0.0, 0.7, [0.2228, 0.1387, 0.0778]],
]
const SIDE := 1024
static var _mat: ShaderMaterial
static var _glass: StandardMaterial3D
static var _road: ShaderMaterial
static var _tower: ShaderMaterial


## Nothing of this may outlive the world it was made for.
static func forget() -> void: _mat = null; _glass = null; _road = null; _tower = null


static func material() -> ShaderMaterial:
	if _mat: return _mat
	_mat = ShaderMaterial.new(); _mat.resource_name = "city"; _mat.shader = preload("res://shaders/city.gdshader"); var one: PackedVector4Array = []; var two: PackedVector4Array = []
	for q: Array in LAYERS: var c: Array = q[6]; one.append(Vector4(1.0 / c[0], 1.0 / c[1], 1.0 / c[2], q[3])); two.append(Vector4(q[4], q[5], 1.0 / q[2], 0.0))
	_mat.set_shader_parameter("stuff", one); _mat.set_shader_parameter("feel", two)
	var t := Time.get_ticks_msec(); _mat.set_shader_parameter("skin", _stack(0)); _mat.set_shader_parameter("bump", _stack(1)); print("City skin: %d materials in %d ms" % [LAYERS.size(), Time.get_ticks_msec() - t])
	if ResourceLoader.exists("res://assets/signs/shops.webp"): _mat.set_shader_parameter("boards", load("res://assets/signs/shops.webp"))
	return _mat


## The streets: asphalt, and everything that is painted on it and let into it.
static func road() -> ShaderMaterial:
	if _road: return _road
	var m := material(); _road = ShaderMaterial.new(); _road.resource_name = "city street"; _road.shader = preload("res://shaders/city_street.gdshader"); for k: String in ["skin", "bump"]: _road.set_shader_parameter(k, m.get_shader_parameter(k))
	var tar := MuseMaterialFactory.asphalt(); _road.set_shader_parameter("tar", tar.albedo_texture); _road.set_shader_parameter("tar_rough", tar.roughness_texture); _road.set_shader_parameter("cover", load(AT + "paris_manholecover_01b_diff.webp")); _road.set_shader_parameter("cover_bump", load(AT + "paris_manholecover_01b_ddna.jpg")); return _road


## The towers: walls of glass and stone (MuseTowers). `tall` is what they mirror, by plot.
static func tower(tall: PackedVector4Array = []) -> ShaderMaterial:
	if _tower == null: var m := material(); _tower = ShaderMaterial.new(); _tower.resource_name = "city tower"; _tower.shader = preload("res://shaders/city_tower.gdshader"); for k: String in ["skin", "bump", "stuff", "feel"]: _tower.set_shader_parameter(k, m.get_shader_parameter(k))
	if tall.size(): _tower.set_shader_parameter("tall", tall)
	return _tower


## The colour that a stuff has by itself.
static func plain(layer: int) -> Color: var c: Array = LAYERS[layer][6]; return Color(pow(c[0], 1.0 / 2.2), pow(c[1], 1.0 / 2.2), pow(c[2], 1.0 / 2.2))


## Pictures of the same size and make, one behind the other. What is larger gives its next smaller copy, which it carries anyway.
static func _stack(which: int) -> Texture2DArray:
	var list: Array[Image] = []; var want := Image.FORMAT_DXT1 if which == 0 else Image.FORMAT_RGTC_RG; var ok := true
	for q: Array in LAYERS:
		var im := _fit(load(AT + q[which]) as Texture2D, want); if im == null: ok = false; break
		list.append(im)
	if not ok:		# another make of picture on this machine: unpacked they all fit together
		list.clear()
		for q: Array in LAYERS: list.append(_plain(load(AT + q[which]) as Texture2D, which))
	var t := Texture2DArray.new(); var e := t.create_from_images(list)
	if e != OK: push_warning("the skin of the city could not be stacked (%d)" % e)
	return t


static func _fit(t: Texture2D, want: int) -> Image:
	var im := t.get_image() if t else null
	if im == null or im.get_format() != want or not im.has_mipmaps() or im.get_width() != im.get_height(): return null
	if im.get_width() == SIDE: return im
	if im.get_width() > SIDE: return Image.create_from_data(SIDE, SIDE, true, want, im.get_data().slice(im.get_mipmap_offset(roundi(log(float(im.get_width()) / SIDE) / log(2.0)))))
	var big := Image.create_empty(SIDE, SIDE, true, want); var from := im.get_data(); var to := PackedByteArray(); var w := SIDE; var block := 8 if want == Image.FORMAT_DXT1 else 16		# a small one is laid side by side, block by block
	while w > im.get_width():
		var n := w / 4; var m := im.get_width() / 4; var row := PackedByteArray()
		for y in n: for x in n / m: row.append_array(from.slice((y % m) * m * block, (y % m) * m * block + m * block))
		to.append_array(row); w /= 2
	to.append_array(from); return Image.create_from_data(SIDE, SIDE, true, want, to) if to.size() == big.get_data().size() else null


static func _plain(t: Texture2D, which: int) -> Image:
	var im := t.get_image() if t else null
	if im == null: im = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8); im.fill(Color(0.6, 0.6, 0.6) if which == 0 else Color(0.5, 0.5, 1.0))
	if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGBA8); im.resize(SIDE, SIDE); im.generate_mipmaps(); return im


## The panes in front of the shop windows: hardly there, but the sky is in them.
static func glass() -> StandardMaterial3D:
	if _glass: return _glass
	_glass = StandardMaterial3D.new(); _glass.resource_name = "city_glass"; _glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _glass.albedo_color = Color(0.10, 0.14, 0.15, 0.16); _glass.roughness = 0.04; _glass.metallic_specular = 0.62; _glass.cull_mode = BaseMaterial3D.CULL_BACK; return _glass
