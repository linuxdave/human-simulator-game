class_name District extends Node3D
## One neighbourhood, built from its data file: buildings and street things, plants in crowds, lamps, and what you bump into.

const CELL := 32.0
const FLAT := ["streetlight_flowers_group_1", "ivy_building_1", "ivy_bistro_1", "paris_stringlights_geomcache_01a_1", "paris_stringlights_geomcache_01b_1", "paris_stringlights_geomcache_01c_1", "paris_stringlights_geomcache_01d_1", "paris_stringlights_hook_1", "flower_bistro_1", "flower_bistro_2", "forest_ground_patch_leafs_b_1", "forest_ground_patch_leafs_big_a_1", "forest_ground_patch_leafs_med_b_1", "doormat_1"]		# whose shadows nobody would miss
const FAR := 38.0			# metres from a big building to where its plainer copy takes over
const AWAY := 600.0			# metres to the middle of sixteen crowds of plants to where they are drawn as one. Nearer it costs more than it saves: from 200 m on it was two milliseconds of the graphics card at the dump, for woods behind its hills
var data: Dictionary
var id: String
var ready_to_play := false
var lamps: Array[OmniLight3D] = []


## Builds a little each frame when given a budget in milliseconds, or all at once with 0.
func build(d: Dictionary, terrain: Terrain, budget := 0.0) -> void:
	data = d; id = d.id; name = id.to_pascal_case(); var t0 := Time.get_ticks_usec(); var body := StaticBody3D.new(); body.name = "Solid"; body.collision_layer = 1; body.collision_mask = 0; add_child(body)
	for it: Dictionary in d.get("items", []):
		var m := Packs.mesh(it.pack, it.asset)
		if m == null: push_warning("no mesh %s/%s" % [it.pack, it.asset]); continue
		var g := MeshInstance3D.new(); g.mesh = m; var x: Array = it.x; g.transform = Transform3D(Vector3(x[0], x[1], x[2]), Vector3(x[3], x[4], x[5]), Vector3(x[6], x[7], x[8]), Vector3(x[9], x[10], x[11])); g.set_meta("asset", it.asset); add_child(g); if FLAT.has(it.asset): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var small := m.get_aabb().get_longest_axis_size()
		if small < 1.4: g.visibility_range_end = 70.0 + small * 40.0; g.visibility_range_end_margin = 6.0
		var plain := Packs.far(it.pack, it.asset)
		if plain:			# big things have a plainer copy that takes over at a distance
			var reach := FAR + small * 0.5; var f := MeshInstance3D.new(); f.mesh = plain; f.transform = g.transform; f.visibility_range_begin = reach; f.visibility_range_begin_margin = 3.0; f.set_meta("asset", it.asset + "__f1"); add_child(f); g.visibility_range_end = reach; g.visibility_range_end_margin = 3.0
		var back := Packs.back(it.pack, it.asset)
		if back: var w := MeshInstance3D.new(); w.mesh = back; w.transform = g.transform; w.visibility_range_end = 220.0; w.set_meta("asset", it.asset + "__back"); add_child(w)
		var wall := Packs.wall(it.pack, it.asset)
		if wall: var w := MeshInstance3D.new(); w.mesh = wall; w.transform = g.transform; w.set_meta("asset", it.asset + "__wall"); add_child(w)
		Solid.add(body, it.pack, it.asset, g.transform, m)
		if budget > 0.0 and Time.get_ticks_usec() - t0 > budget * 1000.0: await get_tree().process_frame; t0 = Time.get_ticks_usec()
	_hides(d)
	for p: Dictionary in d.get("plants", []):
		_plant(p, body)
		if budget > 0.0 and Time.get_ticks_usec() - t0 > budget * 1000.0: await get_tree().process_frame; t0 = Time.get_ticks_usec()
	for l: Array in d.get("lamps", []):
		var o := OmniLight3D.new(); o.position = Vector3(l[0], l[1], l[2]); o.omni_range = 11.0; o.omni_attenuation = 1.4; o.light_color = Color(1.0, 0.74, 0.44); o.light_energy = 0.0; o.visible = false; o.distance_fade_enabled = true; o.distance_fade_begin = 55.0; o.distance_fade_length = 15.0; o.light_specular = 0.4; add_child(o); lamps.append(o)
	for l: Array in d.get("lights", []):		# where the sun never comes: x, y, z, reach, power, colour
		var o := OmniLight3D.new(); o.position = Vector3(l[0], l[1], l[2]); o.omni_range = l[3]; o.omni_attenuation = 1.2; o.light_energy = l[4]; o.light_color = Color(l[5], l[6], l[7]); o.light_specular = 0.3; o.distance_fade_enabled = true; o.distance_fade_begin = 60.0; o.distance_fade_length = 15.0; o.shadow_enabled = false; o.set_meta("always", true); add_child(o)
	ready_to_play = true


## Some places are kept free of plants, such as the paddock.
static func _clear(x: float, z: float) -> bool:
	if _bare == null: _bare = Data.read("world_plan").get("clear", [])
	for r: Array in _bare: if x > r[0] and x < r[2] and z > r[1] and z < r[3]: return true
	return false
static var _bare = null


## What grows in the jungle: how thick a trunk is to bump into, how far away it is drawn, whether it casts a shadow.
const WILD := { "palm": [0.24, 0.0, true], "palm_tall": [0.24, 0.0, true], "palm_areca": [0.13, 0.0, true], "palm_royal": [0.22, 0.0, true], "banana": [0.17, 150.0, true], "bamboo_a": [0.42, 170.0, true], "bamboo_b": [0.0, 150.0, true], "banyan": [2.7, 0.0, true], "baobab": [1.9, 0.0, true], "teak": [0.75, 0.0, true], "fig": [0.8, 0.0, true], "bush_big": [0.0, 90.0, true], "shrub_palm": [0.0, 75.0, true], "fan": [0.0, 80.0, true], "cane": [0.0, 110.0, true], "shrub_flower": [0.0, 80.0, false], "reeds": [0.0, 70.0, false] }


const GREAT := ["banyan", "baobab", "teak", "fig"]		# one walked half a metre into the bark of these, and right into the roots of the banyan


func _plant(p: Dictionary, body: StaticBody3D) -> void:
	var m := Packs.mesh(p.pack, p.asset)
	if m == null: push_warning("no mesh %s/%s" % [p.pack, p.asset]); return
	var cells := {}; var a: String = p.asset; var tree: bool = p.pack == "trees"; var bush := a.begins_with("bush"); var rock := a.begins_with("rock"); var wild: Array = WILD.get(a, [0.0, 52.0, false]) if p.pack == "jungle" else []; var cell := CELL if tree and not bush else 40.0 if not wild.is_empty() else 24.0
	for q: Array in p.at: if not _clear(q[0], q[2]): var c := Vector2i(floori(q[0] / cell), floori(q[2] / cell)); (cells.get_or_add(c, []) as Array).append(q)
	var lasting := {}
	for c: Vector2i in cells:
		var list: Array = cells[c]; var mid := Vector3((c.x + 0.5) * cell, 0, (c.y + 0.5) * cell); var mm := _heap(m, list, mid)
		for q: Array in list:
			var b := _turned(q)
			if tree and not bush: Solid.trunk(body, Vector3(q[0], q[1], q[2]), 0.22 * q[4] * (1.5 if a.ends_with("_a") else 1.0))
			elif not wild.is_empty():
				if GREAT.has(a): Solid.bark(body, "bark/" + a, m, Transform3D(b.scaled(Vector3.ONE * float(q[4])), Vector3(q[0], q[1], q[2])))
				elif wild[0] > 0.0: Solid.trunk(body, Vector3(q[0], q[1], q[2]), float(wild[0]) * float(q[4]))
			elif rock and q[4] > 0.45: Solid.boulder(body, p.pack, a, m, Transform3D(b.scaled(Vector3.ONE * float(q[4])), Vector3(q[0], q[1], q[2])))
		var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.position = mid; g.set_meta("asset", a)
		if not wild.is_empty():
			g.visibility_range_end = wild[1]
			if not wild[2]: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif bush: g.visibility_range_end = 120.0
		elif a.begins_with("fern"): g.visibility_range_end = 46.0; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif a.begins_with("pebble"): g.visibility_range_end = 40.0; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if g.visibility_range_end > 0.0: g.visibility_range_end_margin = 5.0
		else: lasting[c] = g
		add_child(g)
		if (tree or bush) and wild.is_empty():		# shadows come from a thinner copy that is not itself seen
			var s := MultiMeshInstance3D.new(); s.multimesh = mm; s.position = mid; s.lod_bias = 0.3; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.set_meta("asset", a + " (shadow)"); if bush: s.visibility_range_end = 60.0
			add_child(s)
	_from_afar(m, a, cell, cells, lasting)


static func _turned(q: Array) -> Basis: return Basis(Vector3.UP, deg_to_rad(q[3])) * Basis(Vector3.RIGHT, deg_to_rad(q[6]))
static func _heap(m: Mesh, list: Array, mid: Vector3) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = list.size()
	for i in list.size(): var q: Array = list[i]; mm.set_instance_transform(i, Transform3D(_turned(q).scaled(Vector3.ONE * float(q[4])), Vector3(q[0], q[1], q[2]) - mid)); mm.set_instance_custom_data(i, Color(q[5], 0, 0, 0))
	return mm


## What one sees at any distance stands in small crowds, because each is drawn as finely as its nearest plant needs. From the city across the water these were a thousand drawings for a wood on the horizon:
## far away sixteen of them are one, which hides them while it is seen itself.
func _from_afar(m: Mesh, a: String, cell: float, cells: Dictionary, near: Dictionary) -> void:
	var large := {}; for c: Vector2i in near: (large.get_or_add(Vector2i(floori(c.x * 0.25), floori(c.y * 0.25)), []) as Array).append(c)
	for l: Vector2i in large:
		if large[l].size() < 2: continue
		var all := []; for c: Vector2i in large[l]: all.append_array(cells[c])
		var mid := Vector3((l.x + 0.5) * cell * 4.0, 0, (l.y + 0.5) * cell * 4.0); var g := MultiMeshInstance3D.new(); g.multimesh = _heap(m, all, mid); g.position = mid; g.set_meta("asset", a + " (far)"); g.visibility_range_begin = AWAY; g.visibility_range_begin_margin = 5.0; add_child(g)
		for c: Vector2i in large[l]: var n: MultiMeshInstance3D = near[c]; g.cast_shadow = n.cast_shadow; n.visibility_parent = n.get_path_to(g)


## Plain boxes well inside the walls: whatever is wholly behind them is not drawn at all.
## The tool that measured them turns the other way round than Basis does. Without the minus they stood askew and reached into the yards, and houses and trees were missing there.
func _hides(d: Dictionary) -> void:
	var table := Data.read("occluders"); var v := PackedVector3Array(); var n := PackedInt32Array()
	for it: Dictionary in d.get("items", []):
		if not table.has(it.pack + "/" + it.asset): continue
		var x: Array = it.x; var at := Transform3D(Vector3(x[0], x[1], x[2]), Vector3(x[3], x[4], x[5]), Vector3(x[6], x[7], x[8]), Vector3(x[9], x[10], x[11]))
		for b: Dictionary in table[it.pack + "/" + it.asset]:
			var t := at * Transform3D(Basis(Vector3.UP, -deg_to_rad(b.yaw)), Vector3(b.at[0], b.at[1], b.at[2])); var h := Vector3(b.size[0], b.size[1], b.size[2]) * 0.5; var k := v.size()
			for i in 8: v.append(t * (h * Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)))
			for q: int in [0, 2, 1, 1, 2, 3, 4, 5, 6, 5, 7, 6, 0, 1, 4, 1, 5, 4, 2, 6, 3, 3, 6, 7, 0, 4, 2, 2, 4, 6, 1, 3, 5, 3, 7, 5]: n.append(k + q)
	if v.is_empty(): return
	var o := ArrayOccluder3D.new(); o.set_arrays(v, n); var g := OccluderInstance3D.new(); g.name = "Hides"; g.occluder = o; add_child(g)


func set_lamps(power: float) -> void:
	for l in lamps: l.visible = power > 0.01; l.light_energy = power
