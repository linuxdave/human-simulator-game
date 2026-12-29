extends Node3D
## Shows The Unplace, or single things out of its stores, without the rest of the game, and photographs them. For whoever works on how it looks.
## It never reads or writes anybody's save: it begins with a new game each time, and keeps nothing.
## Godot --path . res://tests/v25/stage.tscn -- out_prefix W H "shot; shot; ..."     a shot: name fromx fromy fromz tox toy toz lens     (~1.6 for a height above the ground)
## With "row: a b c" instead of shots the named meshes stand side by side.
## The picture on the board beside the road to New Nibbling (tools/signs_art/unplace_poster.webp): 2424 800 "poster 54 ~2.4 38 -14 21 12 38", and then the lamp that is painted in the sky there taken out.
var env := Environment.new()
var cam := Camera3D.new()


func _ready() -> void:
	Save.folder = "user://test-saves/stage"; Save.state = Save.fresh(); Save.dirty = false; var a := OS.get_cmdline_user_args(); get_window().size = Vector2i(int(a[1]), int(a[2])); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; var t := Time.get_ticks_msec(); add_child(cam); cam.current = true; cam.cull_mask = 0xFFFFF; cam.far = 1300.0; cam.near = 0.05; cam.environment = env; Quality.level = "high"
	if a[3].begins_with("row:"): await _row(a[0], a[3].substr(4).strip_edges().split(" ", false)); get_tree().quit(); return
	var s := UnScenery.new(); add_child(s); s.setup(env); s.settle(Vector3.ZERO); UnStory.kept().up = a.size() > 4 and float(a[4]) >= 1.0; var l := UnLife.new(); s.add_child(l); l.setup(s, null); print("built in ", Time.get_ticks_msec() - t, " ms"); if a.size() > 4 and float(a[4]) < 1.0: s.evening(float(a[4]))
	if OS.has_environment("SING"): for q: Node in l.find_children("*", "StaticBody3D", true, false): if q is UnChoir.UnMouth: q.awake = true; q.sing(600.0, false)
	if a[3].begins_with("probe:"): await _probe(a[3].substr(6)); get_tree().quit(); return
	if a[3].begins_with("cost:"): await _cost(s, a[3].substr(5)); get_tree().quit(); return
	for q: String in a[3].split(";", false):
		var p := q.strip_edges().split(" ", false); cam.position = _at(s.land, p, 1); cam.look_at(_at(s.land, p, 4)); cam.fov = float(p[7]); s.land.shag.follow(Vector2(cam.position.x, cam.position.z), Vector2(cam.position.x, cam.position.z)); await _shot(a[0] + p[0] + ".png", 26)
	get_tree().quit()


## "probe: x z; x z" lists everything solid under a place, from above.
func _probe(list: String) -> void:
	for i in 4: await get_tree().physics_frame
	for q: String in list.split(";", false):
		var p := q.strip_edges().split(" ", false); var line := ""
		if p.size() == 6:		# from somewhere to somewhere
			var land: UnLand = (get_node("/root").find_child("Land", true, false)); var a := _at(land, p, 0); var b := _at(land, p, 3); var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + (b - a) * 3.0, 1)); print("ray ", q.strip_edges(), " -> ", r.get("position", "nothing"), "  over the ground ", r.position.y - land.height(r.position.x, r.position.z) if r else 0.0); continue
		var from := Vector3(float(p[0]), 90.0, float(p[1]))
		for i in 9:
			var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, Vector3(from.x, -40.0, from.z), 1)); if r.is_empty(): break
			line += "  %.2f (%s, steep %d)" % [r.position.y, r.collider.get_meta("surface", r.collider.name), int(rad_to_deg(acos(clampf(r.normal.y, -1.0, 1.0))))]; from.y = r.position.y - 0.05
		print("under ", q.strip_edges(), ":", line)


## "cost: shot; shot" lists what there is to draw at a place, group by group: how many triangles and calls fewer it is without them.
func _cost(s: UnScenery, list: String) -> void:
	var groups := {}
	for g: Node in s.find_children("*", "GeometryInstance3D", true, false):
		var v := g as GeometryInstance3D; if not v.visible: continue
		var mesh: Mesh = v.mesh if v is MeshInstance3D else v.multimesh.mesh if v is MultiMeshInstance3D and v.multimesh else null; var n := mesh.resource_path.get_file().get_basename() if mesh and mesh.resource_path != "" else "%s %s" % [v.get_class(), v.get_parent().name]
		if v is MultiMeshInstance3D: n += " (many)"
		(groups.get_or_add(n, []) as Array).append(v)
	for q: String in list.split(";", false):
		var p := q.strip_edges().split(" ", false); cam.position = _at(s.land, p, 1); cam.look_at(_at(s.land, p, 4)); cam.fov = float(p[7]); s.land.shag.follow(Vector2(cam.position.x, cam.position.z), Vector2(cam.position.x, cam.position.z)); for i in 20: await get_tree().process_frame
		var all := await _drawn(); print("COST ", p[0], "  all: ", all.y, " calls, %.2f million triangles" % (all.x / 1e6)); var rows := []
		for n: String in groups:
			for v: GeometryInstance3D in groups[n]: v.layers = v.layers << 20
			var now := await _drawn(); if all.x - now.x > 20000: rows.append([all.x - now.x, all.y - now.y, n, groups[n].size()])
			for v: GeometryInstance3D in groups[n]: v.layers = v.layers >> 20
		rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); for r: Array in rows.slice(0, 22): print("COST   %6.2f million  %4d calls  %s (%d in the place)" % [r[0] / 1e6, r[1], r[2], r[3]])
func _drawn() -> Vector2i:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


## x y z, where ~1.6 means 1.6 m above the ground there
func _at(land: UnLand, p: PackedStringArray, i: int) -> Vector3: var x := float(p[i]); var z := float(p[i + 2]); return Vector3(x, land.height(x, z) + float(p[i + 1].substr(1)) if p[i + 1].begins_with("~") else float(p[i + 1]), z)


func _shot(to: String, n := 12) -> void:
	for i in n: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(to); print("shot ", to, "  draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "  triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _row(to: String, names: PackedStringArray) -> void:
	UnScenery.air(env); env.fog_enabled = false; env.tonemap_exposure = 0.8; env.tonemap_agx_contrast = 1.36; env.adjustment_saturation = 1.2; env.ambient_light_energy = 0.72; var sun := UnScenery.lamp(); sun.light_energy = 2.7; sun.light_color = Color(1.0, 0.8, 0.58); add_child(sun); var x := 0.0; var tall := 0.0
	for n in names:
		var q := n.split("*"); var k := float(q[1]) if q.size() > 1 else 1.0; var g: Node3D
		if UnKit.faces().has(q[0]) and not q[0].begins_with("mouth"): g = UnFace.make(q[0], k)
		elif ResourceLoader.exists(UnKit.HOME + "cast/" + q[0] + ".res"): g = UnKit.cast(q[0], Vector3.ZERO, k, { "tile": 0.6 / k })
		else: g = UnKit.scan(q[0], Vector3.ZERO, k)
		add_child(g); var b := AABB(); for m: MeshInstance3D in ([g] if g is MeshInstance3D else []) + g.find_children("*", "MeshInstance3D", true, false): var c: AABB = (g.global_transform.affine_inverse() * m.global_transform) * m.mesh.get_aabb(); b = c if b.size == Vector3.ZERO else b.merge(c)
		if g is MeshInstance3D: b = AABB(b.position * k, b.size * k)
		g.position = Vector3(x - b.position.x, -b.position.y, 0); x += b.size.x + 0.15 * b.size.y; tall = maxf(tall, b.size.y)
	var w := x * 0.5; cam.fov = 28.0; var far := maxf(w / tan(deg_to_rad(14.0)) / (float(get_window().size.x) / get_window().size.y), tall * 0.62 / tan(deg_to_rad(14.0))) * 1.08; cam.position = Vector3(w - far * 0.22, tall * 0.62, far); cam.look_at(Vector3(w, tall * 0.48, 0)); await _shot(to + "row.png", 14)
