extends Node
## Packs (autoload): keeps the asset packs and hands out meshes by name, with leaves and lamps already dressed in the game's own materials.

const LEAFY := "leaf|leaves|buxus|cypress|linden|ivy|flower|foliage|plant|fern|grass|quiver|tuft|moss|branch"
const NOT_LEAFY := "decal|letter|sign|bark|banner|trunk|pot"
var _mesh := {}
var _mats := {}
var _loaded := {}
var towers: Array[StandardMaterial3D] = []			# the skyline: dark at night, with a blue glow of its own
var glowers: Array[StandardMaterial3D] = []		# lamps, signs and string lights; the mood sets how bright they are
const PANES := ["glass_clean_01_010", "Glass_Dirty_01_031", "glass_dirty_01_063", "frosted_glass_072", "window_room"]		# glass with a room behind it
var leaf_shader: Shader = preload("res://shaders/foliage.gdshader")
var window_mat: ShaderMaterial
const STONE := { "coastal_cliff_01": Vector3(0.053, 0.043, 0.026), "namaqualand_cliff_02": Vector3(0.137, 0.096, 0.068) }		# rock faces, and the average colour of each picture
var stones: Array[ShaderMaterial] = []


func need(pack: String) -> void:
	if _loaded.has(pack): return
	_loaded[pack] = true
	if pack == "rocks": _caves(); return
	if pack == "unplace": UnKit.pack(_mesh); return
	var path := "res://assets/%s/%s.gltf" % [pack, pack]
	if not ResourceLoader.exists(path): push_error("missing asset pack: " + path); return
	var root := (load(path) as PackedScene).instantiate()
	for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false): _mesh[pack + "/" + String(n.name)] = _dress(pack, n.mesh)
	root.free()
	if pack == "nature": _thick_rocks()
	if pack == "trees": _join_levels(pack)
	if pack == "town": _thin_leaves()
	_walls(pack)


func mesh(pack: String, asset: String) -> Mesh:
	need(pack)
	return _mesh.get(pack + "/" + asset)


## The rock faces came from photographs as thin as paper. The copies made by tools/thick_rocks.gd have edges as thick as a rock.
func _thick_rocks() -> void:
	for asset: String in ["cliff_a", "cliff_b"]:
		var thin := _mesh.get("nature/" + asset) as Mesh; var thick := load("res://assets/rocks/%s.res" % asset) as ArrayMesh
		if thin and thick: thick.surface_set_material(0, thin.surface_get_material(0)); _mesh["nature/" + asset] = thick


## The caves, dug by tools/dig_caves.gd: each is one closed piece of rock, outside and vault, and it is as solid as it looks. The rock faces that they cut through are here too.
func _caves() -> void:
	need("nature")
	for asset: String in ["cove", "cove_cliff_1", "cove_cliff_2", "cove_cliff_3"]:
		if not ResourceLoader.exists("res://assets/rocks/%s.res" % asset): continue
		var m := load("res://assets/rocks/%s.res" % asset) as ArrayMesh; if m == null: push_error("missing cave: " + asset); continue
		for i in m.get_surface_count():
			if STONE.has(m.surface_get_name(i)): m.surface_set_material(i, _mats.get("nature|" + m.surface_get_name(i))); continue
			var under := 1.0 if m.surface_get_name(i) == "inside" else 0.0; var key := "rocks|%d" % int(under)
			if not _mats.has(key): var s := ShaderMaterial.new(); s.shader = preload("res://shaders/cave.gdshader"); s.resource_name = key; s.set_shader_parameter("under", under); s.set_shader_parameter("ground_surface", load("res://assets/terrain/ground_surface.webp")); s.set_meta("solid", true); _mats[key] = s; stones.append(s)
			m.surface_set_material(i, _mats[key])
		_mesh["rocks/" + asset] = m


## What some models lacked. Two houses had an open back: tools/town_walls.gd built the missing walls, out of the materials that the town has anyway. And one saw through the temple's roof from inside: tools/inner_sides.gd gave it a ceiling.
const WALLS := { "town": ["paris_building_6", "paris_building_01_main_1"], "jungle": ["temple", "hut"], "farm": ["hayshed", "farmhouse"] }
func _walls(pack: String) -> void:
	for asset: String in WALLS.get(pack, []):
		if not ResourceLoader.exists("res://assets/walls/%s.res" % asset): continue
		var m := load("res://assets/walls/%s.res" % asset) as ArrayMesh; if m == null: push_error("missing walls: " + asset); continue
		for i in m.get_surface_count(): m.surface_set_material(i, _mats.get(pack + "|" + m.surface_get_name(i)))
		_mesh[pack + "/" + asset + "__wall"] = m


## The walls or ceilings that a model came without, or null.
func wall(pack: String, asset: String) -> Mesh: return _mesh.get(pack + "/" + asset + "__wall")


## The plainer copy of a big model, for further away, or null.
func far(pack: String, asset: String) -> Mesh: return _mesh.get(pack + "/" + asset + "__f1")


## Windows, shutters and drainpipes for the walls a building was made without, or null.
func back(pack: String, asset: String) -> Mesh: return _mesh.get(pack + "/" + asset + "__back")


func names(pack: String) -> PackedStringArray:
	need(pack); var out := PackedStringArray()
	for k: String in _mesh: if k.begins_with(pack + "/"): out.append(k.trim_prefix(pack + "/"))
	return out


func _dress(pack: String, m: Mesh) -> Mesh:
	for i in m.get_surface_count():
		var a := m.surface_get_material(i) as StandardMaterial3D
		if a == null: continue
		var key := pack + "|" + a.resource_name
		if not _mats.has(key): _mats[key] = _material(pack, a)
		m.surface_set_material(i, _mats[key])
	return m


func _material(pack: String, a: StandardMaterial3D) -> Material:
	var n := a.resource_name.to_lower(); var re := RegEx.create_from_string(LEAFY); var no := RegEx.create_from_string(NOT_LEAFY)
	if a.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and re.search(n) and not no.search(n):
		var s := ShaderMaterial.new(); s.shader = leaf_shader; s.resource_name = a.resource_name
		s.set_shader_parameter("albedo_map", a.albedo_texture); s.set_shader_parameter("painted", pack == "trees" or pack == "farm"); s.set_shader_parameter("varied", pack == "trees" or pack == "nature"); s.set_shader_parameter("cut", 0.38); if pack == "farm": s.set_shader_parameter("tone", Color(1.0, 0.97, 0.92) if n.contains("bloom") or n.contains("lavender") else Color(0.90, 0.92, 0.82))
		if a.normal_texture: s.set_shader_parameter("normal_map", a.normal_texture); s.set_shader_parameter("bumpy", true)
		s.set_shader_parameter("sway", 1.0 if pack == "trees" else 0.16); s.set_shader_parameter("flutter", 1.0 if pack == "trees" else 0.35)
		return s
	if pack == "turtle_things" and n == "shell": var s := ShaderMaterial.new(); s.shader = preload("res://shaders/turtle_shell.gdshader"); s.resource_name = "shell"; return s
	if pack == "drains":
		if n == "drain_water": return drain_water()
		if n == "drain_lamp": return a
		var s := ShaderMaterial.new(); s.shader = preload("res://shaders/damp.gdshader"); s.resource_name = a.resource_name; s.set_meta("solid", true); s.set_shader_parameter("tint", a.albedo_color); s.set_shader_parameter("rough", a.roughness); s.set_shader_parameter("metal", a.metallic); s.set_shader_parameter("has_map", 1.0 if a.albedo_texture else 0.0); s.set_shader_parameter("bumps", 1.0 if a.normal_texture else 0.0); s.set_shader_parameter("moist", 0.15 if n.contains("plank") or n.contains("china") or n.contains("brass") else 1.0)
		if a.albedo_texture: s.set_shader_parameter("albedo_map", a.albedo_texture)
		if a.normal_texture: s.set_shader_parameter("normal_map", a.normal_texture)
		return s
	if PANES.has(a.resource_name):
		if window_mat == null: window_mat = ShaderMaterial.new(); window_mat.shader = preload("res://shaders/window.gdshader")
		return window_mat
	if STONE.has(a.resource_name):
		var s := ShaderMaterial.new(); s.shader = preload("res://shaders/cliff.gdshader"); s.resource_name = a.resource_name; s.set_shader_parameter("own_color", a.albedo_texture); s.set_shader_parameter("own_normal", a.normal_texture); s.set_shader_parameter("own_mean", STONE[a.resource_name]); stones.append(s); return s
	if a.resource_name == "glass_214":		# the glass of the street lamps glows itself, because the bulb inside is not seen through it
		a.albedo_color = Color(0.62, 0.60, 0.55); a.roughness = 0.25; a.emission_enabled = true; a.emission = Color(1.0, 0.62, 0.28); a.set_meta("night", true)
	if a.emission_enabled:
		a.set_meta("glow", 1.0); glowers.append(a)
	if n.contains("glass") and not a.albedo_texture: a.metallic_specular = 0.9; a.roughness = 0.05
	if a.ao_enabled and pack == "farm": a.ao_on_uv2 = true; a.ao_light_affect = 0.45
	if n.contains("wet"): a.roughness = minf(a.roughness, 0.55)
	if pack == "trees" or pack == "farm": a.vertex_color_use_as_albedo = false
	if pack == "ship": a.albedo_color = Color(1.35, 1.30, 1.24)
	if n.begins_with("tower"): a.disable_fog = true; a.vertex_color_use_as_albedo = true; a.emission_enabled = true; a.emission = Color(0.03, 0.12, 0.62); towers.append(a)
	return a


## Snow on roofs, walls and paving, or none.
func snow(on: bool) -> void:
	const NOT_THESE := ["town|roofing_shingle_03_077"]		# a shop's rolled shutters
	const CAPS := { "level|home_roof": 1.0, "level|home_ridge": 1.0, "level|stone_cap": 1.0, "level|curb": 0.9, "level|pave_brick": 0.45, "level|pave_cobble": 0.45, "level|slab": 0.6, "level|pier_wood": 0.6 }
	RenderingServer.global_shader_parameter_set("snow", 1.0 if on else 0.0)
	for k: String in _mats:
		var a := _mats[k] as StandardMaterial3D; var most: float = CAPS.get(k, 1.0 if k.begins_with("town|") and k.to_lower().contains("roofing") and not NOT_THESE.has(k) else 0.0); if a == null or most == 0.0: continue
		if on and a.next_pass == null: var s := ShaderMaterial.new(); s.shader = preload("res://shaders/snow_cap.gdshader"); s.set_shader_parameter("most", most); a.next_pass = s
		elif not on: a.next_pass = null


var _drain: ShaderMaterial
func drain_water() -> ShaderMaterial:
	if _drain == null: _drain = ShaderMaterial.new(); _drain.shader = preload("res://shaders/drain_water.gdshader"); _drain.set_shader_parameter("ripple_a", Terrain._noise(512, 0.012, 5, 3, true)); _drain.set_shader_parameter("ripple_b", Terrain._noise(512, 0.022, 4, 9, true)); _drain.set_shader_parameter("foam_map", Terrain._noise(512, 0.028, 4, 21, false, FastNoiseLite.TYPE_CELLULAR))
	return _drain


## The four sizes of each tree become one mesh with four levels of detail: every level has its own points and its own triangles.
func _join_levels(pack: String) -> void:
	const KEYS := [0.030, 0.075, 0.165]
	for k: String in _mesh.keys():
		if not (k.begins_with(pack + "/") and k.ends_with("_0")): continue
		var base := k.trim_suffix("_0"); var out := ArrayMesh.new(); var first: Mesh = _mesh[k]
		for s in first.get_surface_count():
			var all: Array = []; var lods := {}; var at := 0; var zero: PackedInt32Array
			for l in 4:
				var a: Array = (_mesh[base + "_" + str(l)] as Mesh).surface_get_arrays(s); var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var n: int = a[Mesh.ARRAY_VERTEX].size()
				for i in idx.size(): idx[i] += at
				if l == 0: all = a.duplicate(); zero = idx
				else:
					lods[KEYS[l - 1]] = idx
					for c in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
						if all[c] != null and a[c] != null: all[c].append_array(a[c])
				at += n
			all[Mesh.ARRAY_INDEX] = zero; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], lods); out.surface_set_material(s, first.surface_get_material(s))
		_mesh[base] = out
		for l in 4: _mesh.erase(base + "_" + str(l))


## Hedges, ivy and flowers in the town: the thinner copies made by tools/town_leaves.py become levels of detail of the full one. Wood and stone keep the levels Godot made for them.
func _thin_leaves() -> void:
	var levels := Data.read("leaf_levels")
	for asset: String in levels:
		var first := _mesh.get("town/" + asset) as ArrayMesh; if first == null: continue
		var out := ArrayMesh.new(); var next := 0; var thin: Array = []
		for l in [1, 2, 3]: thin.append(_mesh["town/%s__l%d" % [asset, l]]); _mesh.erase("town/%s__l%d" % [asset, l])
		for s in first.get_surface_count():
			var a := first.surface_get_arrays(s); var mat := first.surface_get_material(s); var lods := {}
			if next < thin[0].get_surface_count() and mat == thin[0].surface_get_material(next):
				for l in 3:
					var b: Array = (thin[l] as Mesh).surface_get_arrays(next); var idx: PackedInt32Array = b[Mesh.ARRAY_INDEX]; var at: int = a[Mesh.ARRAY_VERTEX].size()
					for i in idx.size(): idx[i] += at
					for c in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV]: if a[c] != null and b[c] != null: a[c].append_array(b[c])
					lods[levels[asset][l]] = idx
				next += 1
			else:
				for q: Dictionary in RenderingServer.mesh_get_surface(first.get_rid(), s).get("lods", []): lods[q.edge_length] = _numbers(q.index_data, a[Mesh.ARRAY_VERTEX].size())
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods); out.surface_set_material(s, mat)
		_mesh["town/" + asset] = out


func _numbers(b: PackedByteArray, points: int) -> PackedInt32Array:
	if points > 65535: return b.to_int32_array()
	var out := PackedInt32Array(); out.resize(b.size() / 2); for i in out.size(): out[i] = b.decode_u16(i * 2)
	return out
