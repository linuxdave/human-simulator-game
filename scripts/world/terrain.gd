class_name Terrain extends Node3D
## The ground: one picture of heights drives what is drawn (nested grids that follow the camera), what is walked on, and every question about how high it is.

const LEVELS := 6
const HALF := 48
const NEAR := 110.0			# metres from an island to where the grids round the camera take over from its fixed sheet


## One island: a picture of heights and a picture of what covers them.
class Land extends RefCounted:
	var id := ""
	var info: Dictionary
	var size: int
	var spacing: float
	var origin: Vector2
	var rect: Rect2
	var heights: PackedFloat32Array
	var height_tex: ImageTexture
	var control_tex: Texture2D
	var control: Image
	var small: Image			# how much grass grows, in squares of eight samples
	var sheet: MeshInstance3D
	func height(x: float, z: float) -> float:
		var u := clampf((x - origin.x) / spacing, 0, size - 1.001); var v := clampf((z - origin.y) / spacing, 0, size - 1.001); var i := int(u); var j := int(v); var f := u - i; var h := v - j; var a := j * size + i
		return lerpf(lerpf(heights[a], heights[a + 1], f), lerpf(heights[a + size], heights[a + size + 1], f), h)
	func cover(x: float, z: float) -> Color: return control.get_pixel(clampi(int((x - origin.x) / spacing + 0.5), 0, size - 1), clampi(int((z - origin.y) / spacing + 0.5), 0, size - 1))
	func field() -> Vector4: return Vector4(origin.x, origin.y, spacing, size)
	func gap(e: Vector2) -> float: return e.distance_to(e.clamp(rect.position, rect.end))


var lands: Array[Land] = []	# the first one answers for everything that is not on another
var sea := -2.6
var clock := 0.0				# moves the waves
var mat: ShaderMaterial
var sea_mat: ShaderMaterial
var grass: Grass
var _shared: Array[ShaderMaterial] = []


func setup(paths := ["res://data/terrain/terrain.json"]) -> void:
	mat = ShaderMaterial.new(); mat.shader = preload("res://shaders/ground.gdshader"); mat.set_shader_parameter("ground_color", load("res://assets/terrain/ground_color.webp")); mat.set_shader_parameter("ground_surface", load("res://assets/terrain/ground_surface.webp")); mat.set_shader_parameter("dump_color", load("res://assets/landfill/ground_color.webp")); mat.set_shader_parameter("dump_surface", load("res://assets/landfill/ground_surface.webp")); share(mat)
	_rings(mat, "Ground", true); _sea(); grass = Grass.new(); grass.name = "Grass"; add_child(grass); grass.setup(self)
	for p: String in paths: add(p)


## Puts another island into the world: what is drawn, what is walked on, and what hides what is behind it.
func add(path: String) -> Land:
	var l := Land.new(); l.info = JSON.parse_string(FileAccess.get_file_as_string(path)); l.id = path.get_file().get_basename(); l.size = int(l.info.size); l.spacing = l.info.spacing; l.origin = Vector2(l.info.origin[0], l.info.origin[1]); l.rect = Rect2(l.origin, Vector2.ONE * (l.size - 1) * l.spacing); if lands.is_empty(): sea = l.info.sea
	var raw := FileAccess.get_file_as_bytes(l.info.height); l.heights.resize(l.size * l.size); var k: float = l.info.height_scale
	for i in l.heights.size(): l.heights[i] = raw.decode_s16(i * 2) * k
	l.height_tex = ImageTexture.create_from_image(Image.create_from_data(l.size, l.size, false, Image.FORMAT_RF, l.heights.to_byte_array())); l.control_tex = load(l.info.control); l.control = l.control_tex.get_image(); l.small = l.control.duplicate(); for i in 3: l.small.shrink_x2()
	lands.append(l); _body(l); _hides(l); _sheet(l); for m in _shared: _tell(m)
	return l


## How far the swell lifts the sea at a spot just now. The two longest waves of shaders/sea.gdshader; the small ones do not lift a ship.
func swell(x: float, z: float) -> float:
	var y := 0.0
	for w: Vector4 in [Vector4(0.8211, 0.5708, 17.0, 0.135), Vector4(0.9535, -0.3011, 9.5, 0.075)]: var k := TAU / w.z; y += sin(k * (w.x * x + w.y * z) - sqrt(9.8 * k) * clock) * w.w
	return y


func _process(dt: float) -> void: clock += dt; sea_mat.set_shader_parameter("clock", clock)


func land_at(x: float, z: float) -> Land:
	for i in range(1, lands.size()): var r := lands[i].rect; if x > r.position.x and z > r.position.y and x < r.end.x and z < r.end.y: return lands[i]
	return lands[3] if lands.size() > 3 and x < lands[3].rect.end.x else lands[0]		# west of the main island its coast goes on, and so does the shader


func share(m: ShaderMaterial) -> void:
	if not _shared.has(m): _shared.append(m)
	_tell(m)


func _tell(m: ShaderMaterial) -> void:
	m.set_shader_parameter("sea_level", sea)
	for i in mini(lands.size(), 4): var l := lands[i]; var tag: String = ["", "_b", "_c", "_d"][i]; m.set_shader_parameter("height_map" + tag, l.height_tex); m.set_shader_parameter("control_map" + tag, l.control_tex); m.set_shader_parameter("field" + tag, l.field())


func height_at(x: float, z: float) -> float: return land_at(x, z).height(x, z)


## r grass, g sand, b trail, a woodland; all 0..1
func cover_at(x: float, z: float) -> Color: return land_at(x, z).cover(x, z)


## Two players share one set of grids, which stay half way between them. The grass is looked after for each.
func follow(eye: Vector3, other := Vector3.INF) -> void:
	if other == Vector3.INF: other = eye
	var e := Vector2(eye.x + other.x, eye.z + other.z) * 0.5; var away := Vector4.ZERO; var home := lands[0].gap(e) if lands.size() < 4 else minf(lands[0].gap(e), lands[3].gap(e))		# the main island and the coast west of it are one piece of ground
	for i in mini(lands.size(), 4): var far := (home if i % 3 == 0 else lands[i].gap(e)) > NEAR; away[i] = 1.0 if far else 0.0; lands[i].sheet.visible = far
	mat.set_shader_parameter("eye", e); mat.set_shader_parameter("away", away); sea_mat.set_shader_parameter("eye", e); grass.follow(Vector2(eye.x, eye.z), Vector2(other.x, other.z))


static func grid(hole: bool) -> ArrayMesh:
	var v := PackedVector3Array(); var idx := PackedInt32Array(); var n := HALF * 2 + 1
	for j in n:
		for i in n: v.append(Vector3(i - HALF, 0, j - HALF))
	for j in n - 1:
		for i in n - 1:
			var x := i - HALF; var z := j - HALF
			if hole and x >= -22 and x < 22 and z >= -22 and z < 22: continue
			var a := j * n + i
			if (i + j) % 2 == 0: idx.append_array([a, a + 1, a + n + 1, a, a + n + 1, a + n])
			else: idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var nor := PackedVector3Array(); nor.resize(v.size()); nor.fill(Vector3.UP)
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nor; arr[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m


func _rings(m: ShaderMaterial, label: String, shadows: bool, levels := LEVELS) -> void:
	var whole := grid(false); var ring := grid(true)
	for l in levels:
		var g := MeshInstance3D.new(); g.name = "%s%d" % [label, l]; g.mesh = whole if l == 0 else ring; g.material_override = m; g.set_instance_shader_parameter("cell", 0.5 * pow(2, l)); g.set_instance_shader_parameter("half_cells", float(HALF))
		g.custom_aabb = AABB(Vector3(-4000, -60, -4000), Vector3(8000, 160, 8000)); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows and l < 5 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.ignore_occlusion_culling = true; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_STATIC if shadows else GeometryInstance3D.GI_MODE_DISABLED; add_child(g)


## A fixed sheet over a whole island, four metres to a square, for when it is far away.
func _sheet(l: Land) -> void:
	var step := int(4.0 / l.spacing); var n := l.size / step; var v := PackedVector3Array(); var idx := PackedInt32Array(); var nor := PackedVector3Array()
	for j in n + 1: for i in n + 1: v.append(Vector3(l.origin.x + minf(i * step, l.size - 1.01) * l.spacing, 0, l.origin.y + minf(j * step, l.size - 1.01) * l.spacing))
	for j in n: for i in n: var a := j * (n + 1) + i; idx.append_array([a, a + 1, a + n + 2, a, a + n + 2, a + n + 1] if (i + j) % 2 == 0 else [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	nor.resize(v.size()); nor.fill(Vector3.UP); var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nor; arr[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var t: ShaderMaterial = mat.duplicate(); t.set_shader_parameter("still", 1.0); share(t); var g := MeshInstance3D.new(); g.name = "Far" + l.id.to_pascal_case(); g.mesh = m; g.material_override = t; g.custom_aabb = AABB(Vector3(l.rect.position.x, -16, l.rect.position.y), Vector3(l.rect.size.x, 80, l.rect.size.y)); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.ignore_occlusion_culling = true; g.visible = false; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(g); l.sheet = g


## Jolt wants the samples one unit apart, so the shape is made twice as large and then halved.
func _body(l: Land) -> void:
	var b := StaticBody3D.new(); b.name = "GroundBody" if lands.size() == 1 else "GroundBody" + l.id.to_pascal_case(); b.collision_layer = 1; b.collision_mask = 0; var s := HeightMapShape3D.new(); var d := PackedFloat32Array(); d.resize(l.heights.size())
	for i in d.size(): d[i] = l.heights[i] / l.spacing
	var half := (l.size - 1) * l.spacing * 0.5; s.map_width = l.size; s.map_depth = l.size; s.map_data = d; var c := CollisionShape3D.new(); c.shape = s; c.scale = Vector3.ONE * l.spacing; c.position = Vector3(l.origin.x + half, 0, l.origin.y + half); b.add_child(c); add_child(b); b.set_meta("surface", "ground")


## A coarse copy of the hills, a little lower than the real ones, so that nothing behind a hill is drawn.
func _hides(l: Land) -> void:
	const STEP := 16; var n := l.size / STEP; var v := PackedVector3Array(); var idx := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			var lo := INF
			for b in range(-STEP, STEP + 1, 4): for a in range(-STEP, STEP + 1, 4): lo = minf(lo, l.heights[clampi(j * STEP + b, 0, l.size - 1) * l.size + clampi(i * STEP + a, 0, l.size - 1)])
			v.append(Vector3(l.origin.x + i * STEP * l.spacing, lo - 0.5, l.origin.y + j * STEP * l.spacing))
	for j in n: for i in n: var a := j * (n + 1) + i; idx.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	var o := ArrayOccluder3D.new(); o.set_arrays(v, idx); var g := OccluderInstance3D.new(); g.name = "Hides" + l.id.to_pascal_case(); g.occluder = o; add_child(g)


func _sea() -> void:
	sea_mat = ShaderMaterial.new(); sea_mat.shader = preload("res://shaders/sea.gdshader"); share(sea_mat)
	sea_mat.set_shader_parameter("ripple_a", _noise(512, 0.012, 5, 3, true)); sea_mat.set_shader_parameter("ripple_b", _noise(512, 0.022, 4, 9, true)); sea_mat.set_shader_parameter("foam_map", _noise(512, 0.028, 4, 21, false, FastNoiseLite.TYPE_CELLULAR)); _rings(sea_mat, "Sea", false, 7)


static func _noise(px: int, freq: float, octaves: int, seed_: int, normal: bool, type := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> NoiseTexture2D:
	var f := FastNoiseLite.new(); f.noise_type = type; f.frequency = freq; f.fractal_octaves = octaves; f.seed = seed_
	var t := NoiseTexture2D.new(); t.width = px; t.height = px; t.seamless = true; t.seamless_blend_skirt = 0.25; t.as_normal_map = normal; t.bump_strength = 6.0; t.generate_mipmaps = true; t.noise = f; return t
