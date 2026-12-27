extends Node3D
## Puts meshes out on a table and takes their picture. For looking at them only.
## Godot --path . res://tests/landfill/view.tscn -- <picture> <things|works> <columns> <metres between> name name ...

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var mat: Material = load("res://assets/landfill/%s.tres" % a[1]); var n := int(a[2]); var gap := float(a[3]); var names := a.slice(4); var rows := ceili(names.size() / float(n)); var high := 0.0; get_window().size = Vector2i(1600, 1000)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.66, 0.78); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.72, 0.80, 0.92); e.ambient_light_energy = 0.75; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; env.environment = e; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 38, 0); sun.light_energy = 2.0; sun.light_color = Color(1.0, 0.95, 0.86); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 80.0; add_child(sun)
	var f := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(400, 400); f.mesh = p; var g := StandardMaterial3D.new(); g.albedo_color = Color(0.42, 0.40, 0.36); f.material_override = g; add_child(f)
	for i in names.size():
		var m: Mesh = load("res://assets/landfill/mesh/%s.res" % names[i]); var o := MeshInstance3D.new(); o.mesh = m; o.material_override = mat; o.lod_bias = float(OS.get_environment("LOD")) if OS.has_environment("LOD") else 100.0; var b := m.get_aabb(); high = maxf(high, b.size.y); o.position = Vector3((i % n - (n - 1) * 0.5) * gap, -b.position.y if a[1] == "things" and not names[i].begins_with("heap") else 0.0, (i / n - (rows - 1) * 0.5) * gap); o.rotation_degrees.y = 25.0; add_child(o)
	var c := Camera3D.new(); c.fov = 32.0; add_child(c); var w := maxf(n * gap, rows * gap * 1.35) * 0.5; c.position = Vector3(0, w * 1.05 + high, w * 1.75); c.look_at(Vector3(0, high * 0.3, w * 0.06)); c.current = true
	for i in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(a[0], 0.9); get_tree().quit()
