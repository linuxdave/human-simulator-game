class_name UnLand extends Node3D
## The ground of The Unplace. One flat sheet, laid out again and again, takes its height from a picture of heights; the same picture is what one stands on.

const TILE := 64				# cells along one edge of a sheet
var size := 1024
var gap := 0.5
var west := -255.75				# where the picture begins, west and north alike
var heights := PackedFloat32Array()
var plan: Dictionary			# data/unplace/land.json: the ways, and what grows where
var cover: Image				# quilt, pasture, sugar stone, red carpet
var mat: ShaderMaterial
var milk: ShaderMaterial
var shag: UnShag
var _shared := {}


func setup() -> void:
	plan = JSON.parse_string(FileAccess.get_file_as_string("res://data/unplace/land.json")); size = int(plan.size); gap = plan.spacing; west = -(size - 1) * gap * 0.5; var raw := FileAccess.get_file_as_bytes("res://data/unplace/height.i16"); var unit: float = plan.unit; heights.resize(size * size)
	for i in heights.size(): heights[i] = raw.decode_s16(i * 2) * unit
	var im := Image.create_from_data(size, size, false, Image.FORMAT_RF, heights.to_byte_array()); var a: Texture2D = UnKit.fetch(UnKit.HOME + "land_a.webp"); cover = a.get_image(); _shared = { "heights": ImageTexture.create_from_image(im), "cover_a": a, "cover_b": UnKit.fetch(UnKit.HOME + "land_b.webp"), "field": Vector3(west, gap, size), "sky": plan.sky }
	mat = UnKit.cloth("un_ground"); share(mat); milk = UnKit.cloth("un_milk", { "far": UnKit.fetch(UnKit.HOME + "far.webp") }); share(milk); _tiles(); _body(); shag = UnShag.new(); shag.name = "Shag"; add_child(shag); shag.grow(self)
func share(m: ShaderMaterial) -> void: for k: String in _shared: m.set_shader_parameter(k, _shared[k])
## Once it hangs where it belongs.
func settle(at: Vector3) -> void: for m: ShaderMaterial in [mat, milk, shag.mat]: m.set_shader_parameter("middle", at)


## In metres from the middle of the bed.
func height(x: float, z: float) -> float:
	var u := clampf((x - west) / gap, 0.0, size - 1.001); var v := clampf((z - west) / gap, 0.0, size - 1.001); var i := int(u); var j := int(v); u -= i; v -= j; var n := j * size + i
	return lerpf(lerpf(heights[n], heights[n + 1], u), lerpf(heights[n + size], heights[n + size + 1], u), v)
func at(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, height(x, z) + up, z)
func normal(x: float, z: float, e := 1.0) -> Vector3: return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()


## The sheet, with plainer copies for farther away. Their edges all stay the same, so that two of them always fit together.
static func sheet(n: int, step: float) -> ArrayMesh:
	var v := PackedVector3Array(); var up := PackedVector3Array(); for j in n + 1: for i in n + 1: v.append(Vector3(i * step, 0, j * step)); up.append(Vector3.UP)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = up; a[Mesh.ARRAY_INDEX] = _net(n, 1); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], { 0.05: _net(n, 2), 0.16: _net(n, 4), 0.55: _net(n, 8) }); return m
static func _net(n: int, s: int) -> PackedInt32Array:
	var t := PackedInt32Array(); var w := n + 1; var lo := 0 if s == 1 else s; var hi := n - lo
	for j in range(lo, hi, s): for i in range(lo, hi, s): var a := j * w + i; var b := a + s; var c := a + s * w; var d := c + s; t.append_array([a, b, d, a, d, c])
	if s == 1: return t
	for side in 4:		# the hem, where every fine corner of the edge is kept
		for k in range(0, n, s):
			var a: int = clampi(k, s, n - s); var b: int = clampi(k + s, s, n - s); for q in range(k, k + s): t.append_array([_spot(side, n, q, 0), _spot(side, n, q + 1, 0), _spot(side, n, a, s)])
			if b != a: t.append_array([_spot(side, n, a, s), _spot(side, n, k + s, 0), _spot(side, n, b, s)])
	return t
## A corner of the sheet: so far along one of its four edges, and so far in from there.
static func _spot(side: int, n: int, along: int, in_: int) -> int:
	var w := n + 1
	match side:
		0: return in_ * w + along
		1: return along * w + n - in_
		2: return (n - in_) * w + n - along
	return (n - along) * w + in_


func _tiles() -> void:
	var m := sheet(TILE, gap); var wide := TILE * gap; var n := int(ceilf((size - 1) * gap / wide))
	for j in n: for i in n:
		var o := Vector3(west + i * wide, 0, west + j * wide); var c := Vector2(o.x + wide * 0.5, o.z + wide * 0.5); var r := c.length() - wide * 0.71; if r > plan.sky and not (c.x > 60.0 and c.y > 60.0): continue
		var lo := INF; var hi := -INF; for q in range(0, TILE + 1, 4): for p in range(0, TILE + 1, 4): var h := height(o.x + p * gap, o.z + q * gap); lo = minf(lo, h); hi = maxf(hi, h)
		if hi > -7.0: _tile(m, mat, o, AABB(Vector3(0, lo - 0.8, 0), Vector3(wide, hi - lo + 1.6, wide)))
		if lo < -3.4 and r < plan.sky and c.y < 0.0: _tile(m, milk, o + Vector3(0, plan.milk, 0), AABB(Vector3(0, -1.0, 0), Vector3(wide, 2.0, wide)))
func _tile(m: Mesh, w: Material, o: Vector3, box: AABB) -> void: var g := MeshInstance3D.new(); g.mesh = m; g.material_override = w; g.position = o; g.custom_aabb = box; g.layers = Unplace.OWN; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if w == milk else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(g)


## Jolt wants the samples one unit apart, so the shape is made twice as large and then halved. The quilt round the bed is a body of its own, because it throws one up again.
func _body() -> void:
	var low := heights.duplicate(); const R := 52.0; var a := int((-R - west) / gap); var n := int(2.0 * R / gap) + 1; var q := PackedFloat32Array(); q.resize(n * n)
	for j in n: for i in n:
		var k := (j + a) * size + i + a; q[j * n + i] = heights[k]
		if mini(mini(i, j), mini(n - 1 - i, n - 1 - j)) > 3 and cover.get_pixel(i + a, j + a).r > 0.55: low[k] -= 0.6
		else: q[j * n + i] -= 0.6
	_field("Ground", low, size, west).set_meta("surface", "ground"); var b := _field("Quilt", q, n, west + a * gap); b.set_meta("surface", "cloth"); b.set_meta("bounce", 1.0)
func _field(n: String, h: PackedFloat32Array, w: int, from: float) -> StaticBody3D:
	var b := StaticBody3D.new(); b.name = n; b.collision_layer = 1; b.collision_mask = 0; var s := HeightMapShape3D.new(); var d := h.duplicate(); for i in d.size(): d[i] /= gap
	s.map_width = w; s.map_depth = w; s.map_data = d; var c := CollisionShape3D.new(); c.shape = s; c.scale = Vector3.ONE * gap; var mid := from + (w - 1) * gap * 0.5; c.position = Vector3(mid, 0, mid); b.add_child(c); add_child(b); return b
