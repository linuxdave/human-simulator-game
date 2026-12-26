extends Node3D
## Builds the world and photographs it. -- /tmp/prefix_ W H "name;x,y,z;tx,ty,tz;fov|..." [mood] [quality]
func v(s: String) -> Vector3: var p := s.split(","); return Vector3(float(p[0]), float(p[1]), float(p[2]))
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); get_window().size = Vector2i(int(a[1]), int(a[2])); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; var t := Time.get_ticks_msec()
	var w := World.new(); add_child(w); w.setup(); print("built in ", Time.get_ticks_msec() - t, " ms"); var q := a[5] if a.size() > 5 else ""
	if a.size() > 4: w.mood.apply(a[4])
	if q.contains("gi"): w.mood.env.sdfgi_enabled = true
	if q.contains("fog"): w.mood.env.volumetric_fog_enabled = true
	if q.contains("ssil"): w.mood.env.ssil_enabled = true
	var cam := Camera3D.new(); add_child(cam); cam.far = 4000; cam.near = 0.08; cam.current = true
	for s in String(a[3]).split("|"):
		var p := s.split(";"); cam.position = v(p[1]); cam.look_at(v(p[2])); cam.fov = float(p[3])
		for k in (24 if q.contains("gi") else 5): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[0] + p[0] + ".jpg", 0.92); print("saved ", p[0], " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " at ", Time.get_ticks_msec())
	OS.kill(OS.get_process_id())
