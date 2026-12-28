extends Node
## Measures speed on this computer and takes a picture in twenty-four places.
##   Godot --path . res://tests/speed.tscn -- --test-save [--quality low|medium|high|ultra] [--size 2560x1440] [--mood morning|midday|afternoon|dusk|night] [--seconds 3] [--two]
## With --two it measures two players, with the picture cut in half. Prints a table, and leaves it with the pictures in the game's own folder (the path is printed at the end).

const PLACES := [["title view", [], 0, 0], ["home lawn", [96.8, 50.6], 222, -0.12], ["zipline deck", [107.2, 53.2, 17.2], 218, -0.16], ["beach", [60, -8], 200, -0.05], ["seafront", [41.0, -8], 189, -0.05], ["the square", [40.0, 24], 330, 0.02], ["old street", [-14.5, 17.5], 130, 0.02], ["inside the cafe", [-9.0, 11.4, 0.6], 120, -0.08], ["north of the street", [-3, -13], 30, 0.05], ["woods", [30, 119], 250, -0.05], ["castle", [2, 146], 200, 0.10], ["headland edge", [128, 50], 150, -0.10], ["ship at the pier", [80, -26.2], 75, 0.02], ["farmyard", [572, 30], 160, -0.06], ["sheep meadow", [597, -30], 190, -0.10], ["wheat field", [628, 64], 178, -0.12], ["jungle jetty", [324, -338, 0.1], 180, 0.04], ["jungle path", [317, -394], 215, 0.02], ["the lagoon", [354, -391], 180, -0.04], ["the dry bit", [370, -450], 130, 0.0], ["the drains", [1.5, 26.6, 401.0], 78, -0.06], ["pump room", [40.2, -20.4, 400.95], 128, -0.10], ["city plaza", [-482, -454, 4.0], 0, -0.05], ["city street", [-357, -476, 4.0], 180, -0.05]]


func arg(n: String, d: String) -> String: var a := OS.get_cmdline_user_args(); return a[a.find(n) + 1] if a.has(n) and a.find(n) + 1 < a.size() else d


func _ready() -> void:
	if DisplayServer.get_name() == "headless": print("This test needs a picture; run it without --headless."); get_tree().quit(2); return
	var size := arg("--size", "").split("x"); if size.size() == 2: get_window().size = Vector2i(int(size[0]), int(size[1]))
	Save.state = Save.fresh() if Save.has_method("fresh") else Save.state; Quality.hold = not OS.get_cmdline_user_args().has("--adjust"); Save.state.settings.fullscreen = false; Save.state.settings.vsync = false; Save.state.settings.quality = arg("--quality", "auto"); Save.state.settings.mood = arg("--mood", "morning"); Save.state.settings.snow = "on" if OS.get_cmdline_user_args().has("--snow") else "off"; var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame
	var t0 := Time.get_ticks_msec(); while not main.ready_to_play: await get_tree().process_frame
	var built := Time.get_ticks_msec() - t0; var secs := float(arg("--seconds", "3")); var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); var dir := "user://speed"; DirAccess.make_dir_recursive_absolute(dir); var rows: Array[String] = []
	var head := "The Human Simulator %s, Godot %s\n%s, %s, %s\nwindow %dx%d, picture quality %s, drawn at %.0f%%, scaler %d, %s, world built in %.1f s\n" % [ProjectSettings.get_setting("application/config/version"), Engine.get_version_info().string, OS.get_name(), OS.get_processor_name(), RenderingServer.get_video_adapter_name() + " " + RenderingServer.get_video_adapter_api_version(), get_window().size.x, get_window().size.y, Quality.level, get_viewport().scaling_3d_scale * 100.0, get_viewport().scaling_3d_mode, main.world.mood.current, built / 1000.0]
	print(head); rows.append("%-20s %7s %8s %8s %8s %7s %8s" % ["place", "fps", "worst 1%", "gpu ms", "cpu ms", "draws", "tris M"]); print(rows[0])
	for p: Array in PLACES:
		if p[1].size():
			if not main.playing: main.play(); main.camera._blend = 1.0; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; main.ui.visible = false
			if OS.get_cmdline_user_args().has("--two") and not main.duo.on(): main.duo.start()
			var y: float = p[1][2] if p[1].size() > 2 else main._floor(p[1][0], p[1][1]).y + 0.05; main.human.put(Vector3(p[1][0], y, p[1][1]), deg_to_rad(p[2])); main.camera.yaw = deg_to_rad(p[2]) + PI; main.camera.pitch = p[3]; main.camera._idle = 0.0; if main.duo.on(): main.duo.beside(); main.duo.rig.yaw = main.camera.yaw; main.duo.rig.pitch = p[3]
		await get_tree().create_timer(1.6).timeout; var times: Array[float] = []; var gpu := 0.0; var cpu := 0.0; var until := Time.get_ticks_usec() + int(secs * 1e6); var last := Time.get_ticks_usec()
		while Time.get_ticks_usec() < until or times.size() < 2:
			await get_tree().process_frame; var n := Time.get_ticks_usec(); times.append((n - last) / 1000.0); last = n
			for v in (main.duo.views.map(func(q: SubViewport) -> RID: return q.get_viewport_rid()) if main.duo.on() else [vp]): gpu += RenderingServer.viewport_get_measured_render_time_gpu(v); cpu += RenderingServer.viewport_get_measured_render_time_cpu(v)
			cpu += RenderingServer.get_frame_setup_time_cpu(); main.camera._idle = 0.0
		times.sort(); var mean := 0.0; for t in times: mean += t
		mean /= times.size(); var bad := times[mini(int(times.size() * 0.99), times.size() - 1)]; var R := RenderingServer; var row := "%-20s %7.1f %8.1f %8.2f %8.2f %7d %8.2f" % [p[0], 1000.0 / mean, 1000.0 / bad, gpu / times.size(), cpu / times.size(), R.get_rendering_info(R.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), R.get_rendering_info(R.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6]; rows.append(row); print(row)
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, String(p[0]).replace(" ", "_")], 0.93)
	var tail := "video memory %d MB, textures %d MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0]; print(tail); var f := FileAccess.open(dir + "/report.txt", FileAccess.WRITE); f.store_string(head + "\n" + "\n".join(rows) + "\n" + tail + "\n"); f.close(); print("Pictures and table: ", ProjectSettings.globalize_path(dir)); get_tree().quit()
