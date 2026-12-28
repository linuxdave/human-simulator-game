extends Node3D
## The shops one can walk into, looked at from the street, from the middle and from the back, in the game's own materials.
## Godot --path . --windowed --resolution 640x400 res://tools/city_dress/look_in.tscn -- out.jpg [night] [name …]
const W := 640
const H := 400


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; get_viewport().msaa_3d = Viewport.MSAA_4X; get_viewport().scaling_3d_scale = 1.0; var a := OS.get_cmdline_user_args(); var out := a[0]; var night := a.has("night"); var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/city_dress/pieces.json")); var want: Array = Array(a).slice(1).filter(func(s: String) -> bool: return s != "night")
	var names: Array = info.keys().filter(func(n: String) -> bool: return n.begins_with("in_") and (want.is_empty() or want.any(func(w: String) -> bool: return n.match(w)))); names.sort(); RenderingServer.global_shader_parameter_set("lights_on", 1.0 if night else 0.0); var cam := Camera3D.new(); add_child(cam); cam.fov = 70.0; cam.far = 100.0; cam.near = 0.05
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 35, 0); sun.shadow_enabled = true; sun.light_energy = 0.02 if night else 2.2; add_child(sun); var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03, 0.04, 0.07) if night else Color(0.62, 0.70, 0.80); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5, 0.6, 0.8); e.ambient_light_energy = 0.12 if night else 0.75; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; e.glow_enabled = true; we.environment = e; add_child(we)
	var it := MeshInstance3D.new(); add_child(it); var sheet := Image.create_empty(W * 3, H * names.size(), false, Image.FORMAT_RGB8)
	for i in names.size():
		var n: String = names[i]; var m: ArrayMesh = load("res://assets/city_dress/pieces/%s.res" % n); it.mesh = m; for s in m.get_surface_count(): it.set_surface_override_material(s, DressCells.material(m.surface_get_name(s), true))
		var b := m.get_aabb(); var back := b.position.z; var half := b.size.x / 2 - 0.7; var views := [[Vector3(-0.4, 1.7, 1.9), Vector3(0.1, 1.25, back)], [Vector3(half - 0.5, 1.9, -0.7), Vector3(-half * 0.6, 0.95, back * 0.75)], [Vector3(-half + 0.6, 2.0, back * 0.62), Vector3(half * 0.9, 0.7, -0.6)]]
		for k in 3:
			cam.look_at_from_position(views[k][0], views[k][1])
			for f in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); if im.get_size() != Vector2i(W, H): im.resize(W, H)
			sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(k * W, i * H))
	sheet.save_jpg(out, 0.88); print("LOOK | %d rooms, %s" % [names.size(), out]); get_tree().quit()
