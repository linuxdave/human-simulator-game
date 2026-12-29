class_name UnKit
## The stores of The Unplace: every mesh, every cloth and every scan once, and how they are put together.
## Two kinds of things are kept here. What was modelled by hand ("cast": faces, coats, cliffs) wears pages of the picture book, what was scanned ("scan": furniture, china, plants) brings its own pictures and is only dyed.

const HOME := "res://assets/unplace/"
const LEAVES := ["jacaranda_tree_leaves", "fern_02", "anthurium_botany_01", "flower_gazania", "cheiridopsis_succulent", "cheiridopsis_succulent_flower", "crystalline_iceplant", "quiver_tree_01_leaf", "quiver_tree_02"]
const GLASS := ["vintage_grandfather_clock_01_glass", "vintage_oil_lamp_glass"]
## What is always covered with something else by whoever hangs it up.
const BARE := ["fancy_picture_frame_02_canvas"]
const FLAMES := ["brass_candleholders_flame", "vintage_oil_lamp_flame"]
## How bright each scan is by itself. Whoever wants one dyed says how bright it ought to be instead ("bright"), so that a black chair can be a white one.
const TONES := { "Armchair_01": 0.092, "BarberShopChair_01": 0.071, "GothicBed_01": 0.11, "GreenChair_01": 0.024, "Ottoman_01": 0.021, "Rockingchair_01": 0.027, "Sofa_01": 0.105, "Television_01": 0.069, "anthurium_botany_01": 0.049, "antique_ceramic_vase_01": 0.152, "basecolor_classic_chandelier_1": 0.151, "cheiridopsis_succulent": 0.26, "cheiridopsis_succulent_flower": 0.196, "concrete_cat_statue": 0.15, "croissant": 0.126, "crystalline_iceplant": 0.134, "fern_02": 0.086, "flower_gazania": 0.048, "horse_statue_01": 0.327, "horse_statue_01_base": 0.327, "jacaranda_tree_branches": 0.043, "jacaranda_tree_leaves": 0.168, "jacaranda_tree_trunk": 0.028, "lambis_shell": 0.208, "marble_bust_01": 0.031, "mid_century_lounge_chair": 0.078, "moon_rock_05": 0.196, "namaqualand_boulder_06": 0.094, "quiver_tree_01_leaf": 0.135, "quiver_tree_01_trunk": 0.112, "quiver_tree_02": 0.057, "strawberry_chocolate_cake": 0.087, "tea_set_01": 0.427, "throw_pillows_01": 0.085, "vintage_grandfather_clock_01": 0.082, "vintage_oil_lamp": 0.083, "vintage_suitcase_01": 0.05, "wooden_ladder": 0.073 }
## Plants in the colours they have in here: how much of their own goes, how bright they are, and the two colours every one of them lies between.
const DYES := {
	"jacaranda_tree_leaves": [1.0, 0.80, Color(0.46, 0.46, 1.0), Color(1.0, 0.82, 1.0)], "fern_02": [0.80, 0.50, Color(0.28, 0.62, 0.56), Color(0.58, 0.44, 0.76)], "anthurium_botany_01": [0.60, 0.42, Color(0.42, 0.78, 0.66), Color(0.86, 0.44, 0.52)], "flower_gazania": [0.10, 0.17, Color(1.0, 0.86, 0.80), Color(0.86, 0.74, 1.0)],
	"cheiridopsis_succulent": [0.45, 0.42, Color(0.62, 0.86, 0.82), Color(0.96, 0.70, 0.66)], "cheiridopsis_succulent_flower": [0.0, 0.32, Color(1.0, 0.8, 0.9), Color(1.0, 0.9, 0.7)], "crystalline_iceplant": [0.35, 0.34, Color(0.96, 0.62, 0.62), Color(0.70, 0.80, 0.96)], "quiver_tree_01_leaf": [0.7, 0.38, Color(0.36, 0.70, 0.64), Color(0.66, 0.52, 0.80)], "quiver_tree_02": [0.35, 0.24, Color(0.80, 0.86, 0.80), Color(0.96, 0.80, 0.80)] }
## What can be worn out of here: the mesh, where on somebody standing it sits, how large, how it is turned.
const WORN := { "hat_horn": ["hat_horn", [0, 1.655, -0.015], 0.92, [-6, 0, 3]], "hat_stool": ["footstool", [0, 1.69, -0.02], 0.44, [-5, 14, 4]], "hat_cosy": ["hat_cosy", [0, 1.625, -0.015], 0.95, [-7, 0, 4]], "hat_moon": ["hat_moon", [0, 1.70, -0.01], 1.0, [-6, 0, 4]], "hat_tuesday": ["jar", [0, 1.74, -0.015], 0.80, [-5, 0, 3]] }
## And what is sent home: the mesh, how large, how heavy, its rough shape, how it grips and how it bounces.
const SENT := { "un_bell": ["bell", 0.62, 6.0, "cyl", 0.6, 0.25], "un_stool": ["footstool", 1.0, 7.0, "box", 0.8, 0.2], "un_teapot": ["teapot", 2.6, 3.0, "egg", 0.6, 0.2], "un_moonrock": ["moonrock", 1.0, 14.0, "hull", 0.8, 0.1], "un_jar": ["jar", 1.15, 2.0, "cyl", 0.6, 0.3] }
## The calf that follows somebody home, and the one on their head.
const VELVET := { "grey": 0.88, "bright": 0.30, "wash": Color(0.86, 0.36, 0.44), "tile": 0.5, "page": 1.0 }
static var _kept := {}


# ---- fetching ----------------------------------------------------------------------------------------------------------------
## Asks for all of it ahead of time: it is read while the bay is still being built, and nobody waits for it.
static func order() -> void:
	for d: String in ["", "cast/", "scan/"]: for f in ResourceLoader.list_directory(HOME + d): if not f.ends_with("/"): ResourceLoader.load_threaded_request(HOME + d + f)
static func forget() -> void: _kept.clear()


static func fetch(path: String) -> Resource:
	if not _kept.has(path): _kept[path] = ResourceLoader.load_threaded_get(path) if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED] else load(path)
	return _kept[path]
static func picture(n: String) -> Texture2D: var p := HOME + "scan/" + n + ".webp"; return fetch(p) if ResourceLoader.exists(p) else null
static func mesh(id: String) -> Mesh:
	var k := "mesh:" + id; if _kept.has(k): return _kept[k]
	var p := HOME + "cast/" + id + ".res"; _kept[k] = fetch(p if ResourceLoader.exists(p) else HOME + "scan/" + id + ".res"); return _kept[k]
static func faces() -> Dictionary:
	if not _kept.has("faces"): _kept["faces"] = JSON.parse_string(FileAccess.get_file_as_string("res://data/unplace_faces.json"))
	return _kept["faces"]


# ---- cloth -------------------------------------------------------------------------------------------------------------------
## A material of one of the shaders of this place. The same wishes always give the same one.
static func cloth(shader: String, o := {}) -> ShaderMaterial:
	var k := shader + str(o); if _kept.has(k): return _kept[k]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % shader); m.set_shader_parameter("book_color", fetch(HOME + "book_color.webp")); m.set_shader_parameter("book_surface", fetch(HOME + "book_surface.webp"))
	for q: String in o: m.set_shader_parameter(q, o[q])
	_kept[k] = m; return m


static func glass() -> ShaderMaterial:
	if not _kept.has("glass"): var g := ShaderMaterial.new(); g.shader = load("res://shaders/un_glass.gdshader"); _kept["glass"] = g
	return _kept["glass"]


## What a part of a scan is covered with, by its name. o can be: wash, grey, bright, page, tile, moss, moss_tone, dull.
static func skin(n: String, o := {}) -> Material:
	var k := "skin:" + n + str(o); if _kept.has(k): return _kept[k]
	if n in GLASS: return glass()
	if n in BARE: if not _kept.has(k): _kept[k] = StandardMaterial3D.new()
	if n in BARE: return _kept[k]
	if n in FLAMES: var f := StandardMaterial3D.new(); f.albedo_color = Color.BLACK; f.emission_enabled = true; f.emission = Color(1.0, 0.62, 0.26); f.emission_energy_multiplier = 6.0; _kept[k] = f; return f
	var q := o.duplicate(); q["skin_color"] = picture(n + "_color"); q["skin_surface"] = picture(n + "_surface"); if DYES.has(n): var d: Array = DYES[n]; if not q.has("grey"): q["grey"] = d[0]; q["bright"] = d[1]; q["wash"] = d[2]; q["other"] = d[3]
	if q.has("bright"): q["lift"] = float(q.bright) / float(TONES.get(n, 0.12)); q.erase("bright")
	_kept[k] = cloth("un_leaf" if n in LEAVES else "un_scan", q); return _kept[k]


## A mesh that brings its own cover along, for out in the bay.
static func dressed(id: String) -> Mesh:
	var m := mesh(id).duplicate() as ArrayMesh; for i in m.get_surface_count(): m.surface_set_material(i, part(m.surface_get_name(i), id))
	return m
## What one part of a mesh is covered with, whichever kind it is.
static func part(n: String, id: String) -> Material:
	match n:
		"glass": return glass()
		"sun": var k := "sun"; if not _kept.has(k): var g := StandardMaterial3D.new(); g.albedo_color = Color(0.5, 0.35, 0.12); g.emission_enabled = true; g.emission = Color(1.0, 0.70, 0.28); g.emission_energy_multiplier = 1.6; _kept[k] = g
		_: return skin(n, VELVET if id == "footstool" else {}) if ResourceLoader.exists(HOME + "scan/" + id + ".res") else cloth("un_cast", { "tile": 0.42 })
	return _kept[n]
## The pack "unplace", for whoever asks Packs for it: hats, and what has been sent home.
static func pack(to: Dictionary) -> void:
	for id: String in WORN: to["unplace/" + id] = dressed(WORN[id][0])
	for id: String in SENT: to["unplace/" + id] = dressed(SENT[id][0])
static func register_data() -> void:
	if Prop.kinds.is_empty(): Prop.kinds = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json")).kinds
	for id: String in SENT: var d: Array = SENT[id]; Prop.kinds[id] = { "pack": "unplace", "mesh": id, "k": d[1], "mass": d[2], "shape": d[3], "grip": d[4], "bounce": d[5] }


## Small twigs all over a mesh, so that it looks clipped and not carved. n of them, each so large in the mesh's own measure.
static func leafy(id: String, n: int, big: float) -> MultiMeshInstance3D:
	var key := "leafy:" + id
	if not _kept.has(key):
		var a := mesh(id).surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var up: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var open: PackedColorArray = a[Mesh.ARRAY_COLOR]; var r := RandomNumberGenerator.new(); r.seed = hash(id); var most := 0.0
		for i in 400: var q := r.randi_range(0, t.size() / 3 - 1) * 3; most = maxf(most, (v[t[q + 1]] - v[t[q]]).cross(v[t[q + 2]] - v[t[q]]).length())
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = _twig(); m.instance_count = n; var i := 0; var tries := 0
		while i < n and tries < n * 12:
			tries += 1; var q := r.randi_range(0, t.size() / 3 - 1) * 3; var p := v[t[q]]; var e := v[t[q + 1]] - p; var f := v[t[q + 2]] - p; if e.cross(f).length() < r.randf() * most * 0.7 or open[t[q]].a < r.randf_range(0.50, 0.72): continue
			var s := r.randf(); var u := r.randf(); if s + u > 1.0: s = 1.0 - s; u = 1.0 - u
			var y := (up[t[q]] + Vector3(r.randf_range(-0.4, 0.4), r.randf_range(-0.1, 0.5), r.randf_range(-0.4, 0.4))).normalized(); var x := y.cross(Vector3(0.31, 0.2, 0.93)).normalized().rotated(y, r.randf() * TAU); var k := big * r.randf_range(0.7, 1.35); m.set_instance_transform(i, Transform3D(Basis(x, y, x.cross(y)) * k, p + e * s + f * u - y * k * 0.12)); m.set_instance_custom_data(i, Color(r.randf(), r.randf(), 0, 0)); i += 1
		m.visible_instance_count = i; _kept[key] = m
	var g := MultiMeshInstance3D.new(); g.multimesh = _kept[key]; g.material_override = cloth("un_sprig"); g.layers = Unplace.OWN; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 95.0; return g
## Five leaves round a stalk, one high. Each is folded along its rib and bends outwards. From farther away there are only three, and then two.
static func _twig() -> ArrayMesh:
	if _kept.has("twig"): return _kept["twig"]
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in 5:
		var a := l * 2.4 + 0.3; var out := Vector3(cos(a), 0, sin(a)); var side := Vector3(-sin(a), 0, cos(a)); var y0 := 0.10 + 0.13 * l; var lean := 0.95 - 0.13 * l; var rib: Array[Vector3] = []; var wide := [0.0, 0.19, 0.17, 0.0]
		for i in 4: var t := i / 3.0; rib.append(Vector3(0, y0, 0) + out * (0.62 * t * lean + 0.02) + Vector3.UP * (0.55 * t * (1.15 - 0.5 * lean) - 0.20 * t * t))
		for i in 3: for d: float in [-1.0, 1.0]:
			var p: Array[Vector3] = [rib[i], rib[i] + side * d * wide[i] + Vector3.UP * wide[i] * 0.35, rib[i + 1] + side * d * wide[i + 1] + Vector3.UP * wide[i + 1] * 0.35, rib[i + 1]]; var uv := [Vector2(0, i / 3.0), Vector2(d, i / 3.0), Vector2(d, (i + 1) / 3.0), Vector2(0, (i + 1) / 3.0)]; var n := (p[3] - p[0]).cross(side * d + Vector3.UP * 0.35) * d; n = (n if n.y > 0.0 else -n).normalized()
			for q: int in ([0, 1, 2, 0, 2, 3] if d > 0.0 else [0, 2, 1, 0, 3, 2]): s.set_normal(n); s.set_uv(uv[q]); s.add_vertex(p[q])
	var a := s.commit_to_arrays(); var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(); var all := PackedInt32Array(range(n)); a[Mesh.ARRAY_INDEX] = all; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], { 0.0045: all.slice(0, n * 3 / 5), 0.0110: all.slice(0, n * 2 / 5) }); _kept["twig"] = m; return m


# ---- putting things together ---------------------------------------------------------------------------------------------------
static func _shown(id: String) -> MeshInstance3D: var g := MeshInstance3D.new(); g.name = id.to_pascal_case(); g.mesh = mesh(id); g.layers = Unplace.OWN; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; return g
## Something modelled by hand, in metres of its own times k. o as for cloth("un_cast"): tile, deep, latex, hinge, jaw, swell.
static func cast(id: String, at := Vector3.ZERO, k := 1.0, o := {}, dye := Color.WHITE) -> MeshInstance3D:
	var g := _shown(id); g.material_override = cloth("un_cast", o); g.position = at; g.scale = Vector3.ONE * k; if dye != Color.WHITE: g.set_instance_shader_parameter("dye", dye)
	return g
## Something made of several stuffs, each part with its own cover: a jar and its glass.
static func thing(id: String, at := Vector3.ZERO, k := 1.0, yaw := 0.0) -> MeshInstance3D:
	var g := _shown(id); for i in g.mesh.get_surface_count(): g.set_surface_override_material(i, part((g.mesh as ArrayMesh).surface_get_name(i), id))
	g.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * k), at); return g
## Something scanned.
static func scan(id: String, at := Vector3.ZERO, k := 1.0, yaw := 0.0, o := {}, dye := Color.WHITE) -> MeshInstance3D:
	var g := _shown(id); var m := g.mesh as ArrayMesh; for i in m.get_surface_count(): g.set_surface_override_material(i, skin(m.surface_get_name(i), o))
	g.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * k), at); if dye != Color.WHITE: g.set_instance_shader_parameter("dye", dye)
	return g


## A body that follows its mesh. Only for what stands still.
static func solid(g: MeshInstance3D, surface := "", convex := false) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); var k := g.scale.x; var key := "shape:%s:%s:%s" % [g.mesh.resource_path, k, convex]
	if not _kept.has(key): _kept[key] = _shape(g.mesh, k, convex)
	c.shape = _kept[key]; b.add_child(c); b.transform = g.transform.orthonormalized(); if surface != "": b.set_meta("surface", surface)
	return b
## From the plainest copy of the mesh that is still true to a few centimetres, for the full one would have a hundred thousand sides.
static func _shape(m: Mesh, k: float, convex: bool) -> Shape3D:
	var v := PackedVector3Array(); var t := PackedVector3Array()
	for i in m.get_surface_count():
		var s := RenderingServer.mesh_get_surface(m.get_rid(), i); var a := m.surface_get_arrays(i); var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var best := 0.0
		for l: Dictionary in s.get("lods", []):
			if float(l.edge_length) * k > 0.10 or float(l.edge_length) < best: continue
			best = l.edge_length; var raw: PackedByteArray = l.index_data; idx = PackedInt32Array(); if p.size() <= 65536: idx.resize(raw.size() / 2); for j in idx.size(): idx[j] = raw.decode_u16(j * 2)
			else: idx = raw.to_int32_array()
		for j in idx: t.append(p[j] * k)
	if convex: var h := ConvexPolygonShape3D.new(); for i in range(0, t.size(), maxi(t.size() / 3000, 1)): v.append(t[i])
	if convex: var h := ConvexPolygonShape3D.new(); h.points = v; return h
	var c := ConcavePolygonShape3D.new(); c.backface_collision = true; c.set_faces(t); return c
