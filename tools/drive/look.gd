extends SceneTree
## Puts meshes of tools/drive on a table and takes their picture. For looking at them only.
## Godot --path . --script tools/drive/look.gd -- <list.json>; the list: {"put": [[mesh, x, y, z, yaw, pitch]...], "shots": [[file, from xyz, to xyz, fov]...], "floor": height or null, "size": [w, h], "night": 0..1}

func _initialize() -> void: go.call_deferred()


func go() -> void:
	if not FileAccess.file_exists(OS.get_cmdline_user_args()[0]): push_error("no such list"); quit(1); return
	var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])); var size: Array = q.get("size", [1600, 1000]); root.size = Vector2i(size[0], size[1]); var night := float(q.get("night", 0.0))
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.66, 0.78).lerp(Color(0.02, 0.03, 0.06), night); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.72, 0.80, 0.92); e.ambient_light_energy = lerpf(0.75, 0.10, night); e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, float(q.get("sun", 38)), 0); sun.light_energy = lerpf(2.0, 0.08, night); sun.light_color = Color(1.0, 0.95, 0.86); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 80.0; root.add_child(sun)
	if q.get("floor") != null: var f := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(400, 400); f.mesh = p; var g := StandardMaterial3D.new(); g.albedo_color = Color(0.16, 0.28, 0.33); g.roughness = 0.2; f.material_override = g; f.position.y = q.floor; root.add_child(f)
	for r: Array in q.put:
		var path := String(r[0]); path = path if path.begins_with("res://") else "res://assets/drive/mesh/%s.res" % path; var o := MeshInstance3D.new(); o.mesh = load(path); o.lod_bias = float(q.get("lod", 100.0)); o.material_override = load(String(r[6])) if r.size() > 6 else load("res://assets/drive/bridge.tres")
		o.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(r[4])) * Basis(Vector3.RIGHT, deg_to_rad(r[5])), Vector3(r[1], r[2], r[3])); root.add_child(o)
	for l: Array in q.get("lamps", []): var b := OmniLight3D.new(); b.position = Vector3(l[0], l[1], l[2]); b.omni_range = l[3]; b.light_energy = l[4]; b.light_color = Color(1.0, 0.78, 0.5); root.add_child(b)
	var c := Camera3D.new(); root.add_child(c); c.current = true; c.near = 0.05; c.far = 900.0
	for s: Array in q.shots:
		c.fov = s[7]; c.look_at_from_position(Vector3(s[1], s[2], s[3]), Vector3(s[4], s[5], s[6]), Vector3.UP)
		for i in 10: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(s[0], 0.92)
	quit()
