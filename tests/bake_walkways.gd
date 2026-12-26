extends Node
## Works out where people can walk in town, once, and writes it down.   Godot --headless --path . res://tests/bake_walkways.tscn
const FROM := Vector3(30, 0.2, 25)		# somewhere in the square; whatever cannot be reached from here is left out


func _ready() -> void:
	var w := World.new(); add_child(w); w.setup(true); for i in 3: await get_tree().physics_frame
	var n := NavigationMesh.new(); n.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; n.geometry_collision_mask = 1; n.cell_size = 0.2; n.cell_height = 0.1; n.agent_radius = 0.4; n.agent_height = 2.0; n.agent_max_climb = 0.3; n.agent_max_slope = 32.0; n.region_min_size = 6.0; n.edge_max_length = 14.0; n.edge_max_error = 1.1; n.filter_baking_aabb = AABB(Vector3(-46, -2.2, -76), Vector3(108, 4.6, 140))
	var g := NavigationMeshSourceGeometryData3D.new(); var t := Time.get_ticks_msec(); NavigationServer3D.parse_source_geometry_data(n, g, w); print("parsed ", g.get_indices().size() / 3, " triangles in ", Time.get_ticks_msec() - t, " ms"); var idx := g.get_indices(); var both := idx.duplicate(); for i in range(0, both.size(), 3): var k := both[i]; both[i] = both[i + 1]; both[i + 1] = k
	idx.append_array(both); g.set_indices(idx)		# the solid shapes do not say which side of them is up
	t = Time.get_ticks_msec(); NavigationServer3D.bake_from_source_geometry_data(n, g); print("baked ", n.get_polygon_count(), " pieces in ", Time.get_ticks_msec() - t, " ms")
	var paved := NavigationMesh.new(); for q in ["cell_size", "cell_height", "agent_radius", "agent_height", "agent_max_climb", "agent_max_slope"]: paved.set(q, n.get(q))
	paved.set_vertices(n.get_vertices())		# townspeople keep to the streets: no lawns, no beach, no roofs
	for i in n.get_polygon_count():
		var p := n.get_polygon(i); var mid := Vector3.ZERO; for k in p: mid += n.get_vertices()[k] / p.size()
		if w.terrain.cover_at(mid.x, mid.z).r < 0.22 and mid.y > -0.35 and mid.y < 1.6: paved.add_polygon(p)
		elif Vector2(mid.x + 2.0, mid.z - 24.0).length() < 6.0 and mid.y < 2.0: print("left out ", mid.snapped(Vector3.ONE * 0.1), " cover ", w.terrain.cover_at(mid.x, mid.z), " points ", Array(p).map(func(k: int) -> Vector3: return n.get_vertices()[k].snapped(Vector3.ONE * 0.1)))
	n = paved; print("paved ", n.get_polygon_count())
	var v := n.get_vertices(); var near := 1e9; var first := 0; var map := NavigationServer3D.map_create(); NavigationServer3D.map_set_cell_size(map, n.cell_size); NavigationServer3D.map_set_cell_height(map, n.cell_height); NavigationServer3D.map_set_active(map, true); var r := NavigationServer3D.region_create(); NavigationServer3D.region_set_map(r, map); NavigationServer3D.map_set_use_async_iterations(map, false); NavigationServer3D.region_set_use_async_iterations(r, false); NavigationServer3D.region_set_enabled(r, true); NavigationServer3D.region_set_navigation_mesh(r, n); for i in 12: await get_tree().physics_frame
	NavigationServer3D.map_force_update(map)
	var seen := {}; var start := NavigationServer3D.map_get_closest_point(map, FROM); print("start ", start)
	for i in n.get_polygon_count():
		var p := n.get_polygon(i); var mid := Vector3.ZERO; for k in p: mid += v[k] / p.size()
		if mid.distance_to(FROM) < near: near = mid.distance_to(FROM); first = i
		var way := NavigationServer3D.map_get_path(map, start, mid, false); if way.size() > 0 and way[-1].distance_to(mid) < 0.5: seen[i] = true
	var keep := NavigationMesh.new(); for q in ["cell_size", "cell_height", "agent_radius", "agent_height", "agent_max_climb", "agent_max_slope"]: keep.set(q, n.get(q))
	var pts := PackedVector3Array(); var at := {}; var polys: Array[PackedInt32Array] = []; var area := 0.0; var box := AABB(v[n.get_polygon(first)[0]], Vector3.ZERO)
	for i: int in seen:
		var p := n.get_polygon(i); var o := PackedInt32Array()
		for k in p: if not at.has(k): at[k] = pts.size(); pts.append(v[k]); box = box.expand(v[k])
		for k in p: o.append(at[k])
		polys.append(o); for k in range(1, p.size() - 1): area += (v[p[k]] - v[p[0]]).cross(v[p[k + 1]] - v[p[0]]).length() * 0.5
	keep.set_vertices(pts); for p in polys: keep.add_polygon(p)
	print("kept ", polys.size(), " pieces, ", int(area), " square metres, ", box, " start piece ", near, " m from the square"); print("saved ", ResourceSaver.save(keep, "res://assets/people/walkways.res"))
	# a map to look at
	var im := Image.create_empty(540, 700, false, Image.FORMAT_RGB8); im.fill(Color(0.1, 0.12, 0.15))
	var other: Array[PackedInt32Array] = []; for i in n.get_polygon_count(): if not seen.has(i): other.append(n.get_polygon(i))
	for pass_ in 2: for p in (other if pass_ == 0 else polys):
		if pass_ == 0: pts = v
		else: pts = keep.get_vertices()
		for k in range(1, p.size() - 1):
			var a := pts[p[0]]; var b := pts[p[k]]; var c := pts[p[k + 1]]
			for y in range(int((minf(a.z, minf(b.z, c.z)) + 76) * 5), int((maxf(a.z, maxf(b.z, c.z)) + 76) * 5) + 1):
				for x in range(int((minf(a.x, minf(b.x, c.x)) + 46) * 5), int((maxf(a.x, maxf(b.x, c.x)) + 46) * 5) + 1):
					if x < 0 or y < 0 or x >= 540 or y >= 700: continue
					var q := Vector2(x / 5.0 - 46, y / 5.0 - 76); if Geometry2D.point_is_inside_triangle(q, Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)): im.set_pixel(x, y, Color(0.6, 0.2, 0.25) if pass_ == 0 else Color(0.35, 0.7, 0.45).lerp(Color(0.9, 0.7, 0.3), clampf((a.y + 0.2) / 1.0, 0, 1)))
	NavigationServer3D.free_rid(r); NavigationServer3D.free_rid(map); im.save_png("/tmp/gd/walkways.png"); get_tree().quit()
