class_name Weigh
## Where the triangles go: adds up, for the picture on screen, what each kind of model costs at the level of detail it is drawn with.

static var _known := {}


static func levels(m: Mesh) -> Array:		# [[edge length, triangles], ...] added over all surfaces, finest first
	if _known.has(m): return _known[m]
	var out: Array = []
	for s in m.get_surface_count():
		var d := RenderingServer.mesh_get_surface(m.get_rid(), s); var list: Array = [[0.0, int(d.get("index_count", 0)) / 3]]; var small: bool = d.get("vertex_count", 0) <= 65535
		for l: Dictionary in d.get("lods", []): list.append([l.edge_length, l.index_data.size() / (2 if small else 4) / 3])
		out.append(list)
	_known[m] = out; return out


static func now(root: Node, cam: Camera3D, vp: Viewport) -> String:
	var sum := {}; var planes := cam.get_frustum(); var eye := cam.global_position; var px := vp.get_visible_rect().size.x * vp.scaling_3d_scale; var k := 2.0 * tan(deg_to_rad(cam.fov) * 0.5) * vp.get_visible_rect().size.x / vp.get_visible_rect().size.y; var limit := vp.mesh_lod_threshold / px
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree(): continue
		var m: Mesh = null; var n := 1
		if g is MeshInstance3D: m = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh: m = g.multimesh.mesh; n = g.multimesh.instance_count
		if m == null: continue
		var box := g.global_transform * (g.custom_aabb if g.custom_aabb.size != Vector3.ZERO else g.get_aabb()); var near_ := eye.distance_to(eye.clamp(box.position, box.end))
		if g.visibility_range_end > 0.0 and eye.distance_to(box.get_center()) > g.visibility_range_end or eye.distance_to(box.get_center()) < g.visibility_range_begin: continue
		var seen := g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; for p in planes: var c := box.get_center(); var r := box.size.dot(p.normal.abs()) * 0.5; seen = seen and p.distance_to(c) < r
		var tris := 0; for s: Array in levels(m):
			var pick: int = s[0][1]
			for l: Array in s: if l[0] * g.global_basis.get_scale().x * g.lod_bias / maxf(near_ * k, 0.001) <= limit: pick = l[1]
			tris += pick
		var key: String = g.get_meta("asset", m.resource_name if m.resource_name != "" else String(g.name)); if not sum.has(key): sum[key] = [0, 0, 0, 0]
		if seen: sum[key][0] += tris * n; sum[key][1] += m.get_surface_count()
		if near_ < 170.0 and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: sum[key][2] += tris * n; sum[key][3] += m.get_surface_count()
	var keys := sum.keys(); keys.sort_custom(func(a, b) -> bool: return sum[a][0] + sum[a][2] > sum[b][0] + sum[b][2]); var out := "seen tris, seen draws, may cast tris, may cast draws\n"; var tot := [0, 0, 0, 0]
	for q in keys: for i in 4: tot[i] += sum[q][i]
	out += "  %-34s %8d %5d %8d %5d\n" % (["ALL"] + tot)
	for q in keys.slice(0, 26): out += "  %-34s %8d %5d %8d %5d\n" % ([q] + sum[q])
	return out
