extends Node3D
## Every piece from the workbench on a turntable, in the game's own materials: one picture with all that were asked for.
## Godot --path . --resolution 480x360 res://tools/city_dress/shelf.tscn -- out.jpg [night] [snow] [close] name* name ...		(close: as somebody sees it who stands two metres before it; then --resolution 640x480)
var W := 480
var H := 360
var ACROSS := 5
var cam := Camera3D.new()


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; get_viewport().msaa_3d = Viewport.MSAA_4X; get_viewport().scaling_3d_scale = 1.0; var a := OS.get_cmdline_user_args(); var out := a[0]; var night := a.has("night"); var close := a.has("close"); if close: W = 640; H = 480; ACROSS = 4
	var want: Array = Array(a).slice(1).filter(func(s: String) -> bool: return not s in ["night", "snow", "close"]); var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/city_dress/pieces.json")); var names: Array = info.keys().filter(func(n: String) -> bool: return want.is_empty() or want.any(func(w: String) -> bool: return n.match(w))); names.sort(); names.append_array(want.filter(func(w: String) -> bool: return w.contains("/")))
	RenderingServer.global_shader_parameter_set("lights_on", 1.0 if night else 0.0); RenderingServer.global_shader_parameter_set("snow", 1.0 if a.has("snow") else 0.0); add_child(cam); cam.fov = 32.0; cam.far = 200.0
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 35, 0); sun.shadow_enabled = true; sun.light_energy = 0.02 if night else 2.2; sun.light_color = Color(1.0, 0.95, 0.86); add_child(sun); var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03, 0.04, 0.07) if night else Color(0.62, 0.70, 0.80); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5, 0.6, 0.8); e.ambient_light_energy = 0.12 if night else 0.75; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; e.glow_enabled = true; we.environment = e; add_child(we)
	var floor_ := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.42, 0.41, 0.39); fm.roughness = 0.95; pm.material = fm; floor_.mesh = pm; add_child(floor_)
	var it := MeshInstance3D.new(); add_child(it); var tag := Label.new(); tag.position = Vector2(6, 4); tag.add_theme_font_size_override("font_size", 17); tag.add_theme_color_override("font_outline_color", Color.BLACK); tag.add_theme_constant_override("outline_size", 6); add_child(tag); var sheet := Image.create_empty(W * mini(ACROSS, names.size()), H * ceili(float(names.size()) / ACROSS), false, Image.FORMAT_RGB8)
	for i in names.size():
		var n: String = names[i]; var p := DressCells.piece(n); if p.is_empty(): print("SHELF | nothing: ", n); continue
		it.mesh = p.mesh; var b: AABB = p.mesh.get_aabb(); var c := b.get_center(); var r := b.size.length() * 0.5; floor_.position = Vector3(c.x, 0.0 if b.position.y > -0.05 else b.position.y - 0.02, c.z); var flat := b.size.z < 0.5 and b.size.y > 0.3; var d := Vector3(0.35 if flat else 0.62, 0.22 if flat else 0.52, 1.0).normalized() * r / sin(deg_to_rad(16.0)) * 0.92; cam.look_at_from_position(c + d, c)
		if close: cam.fov = 58.0; var eye := Vector3(c.x + 0.7, maxf(1.65, 0.0), b.end.z + 1.7); var to := Vector3(c.x, clampf(c.y, 0.3, 2.6), c.z); cam.look_at_from_position(eye, to)
		tag.text = "%s  %d %s" % [n, info[n].tris[0] if info.has(n) else 0, "%.1f×%.1f×%.1f" % [b.size.x, b.size.y, b.size.z]]
		for f in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); if im.get_size() != Vector2i(W, H): im.resize(W, H)
		sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i % ACROSS * W, i / ACROSS * H))
	sheet.save_jpg(out, 0.88); print("SHELF | %d pieces, %s" % [names.size(), out]); get_tree().quit()
