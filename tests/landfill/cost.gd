extends Node
## What the landfill costs, next to the dearest places the game had before. Two players, the picture cut in half, nothing held back.
##   Godot --path . res://tests/landfill/cost.tscn -- --test-save [--size 1920x1080] [--quality auto|low|medium|high|ultra] [--seconds 2.5] [--one] [--only gate,square] [--mood morning] [--snow on] [--out table.txt] [--places res://tests/city_v24/cost.json]
## cpu = what the main thread and the renderer need for one frame (process, physics and drawing up), gpu = both halves together, gpu10% = the same in the quickest tenth of the frames, which other programs disturb least. The graphics card of this
## computer is not the one people play on, so compare places with each other and not with a number from elsewhere.

const PLACES := {		# [x, z, heading, pitch, height or null, the other player's or null]
	"lawn": [96.8, 50.6, 222, -0.12, null], "square": [40.0, 24, 330, 0.02, null], "street": [-14.5, 17.5, 130, 0.02, null], "seafront": [41.0, -8, 189, -0.05, null], "woods": [30, 119, 250, -0.05, null], "city_plaza": [-482, -454, 0, -0.05, 4.0], "city_street": [-357, -476, 180, -0.05, 4.0], "city_south": [-400, -330, 180, -0.03, 4.0],
	"gate": [-400, -236, 0, -0.03, 3.6], "plant": [-431, -183, 285, -0.02, 3.6], "tanks": [-486, -178, 60, -0.02, 3.6], "hall": [-371, -178, 160, -0.02, 3.6], "yard": [-404, -118, 60, 0.05, 3.6], "face": [-324, -122, 20, 0.05, 13.4], "top_north": [-320, -58, 215, -0.18, 36.6], "top_south": [-316, -46, 330, -0.15, 36.6], "scrap": [-398, 52, 40, -0.02, 3.6], "smelly": [-452, -10, 180, -0.15, 20.8],
	"apart_a": [-431, -183, 285, -0.02, 3.6, [40.0, 24, 330, 0.02, null]], "apart_b": [-320, -58, 215, -0.18, 36.6, [-482, -454, 0, -0.05, 4.0]]}


func arg(n: String, d: String) -> String: var a := OS.get_cmdline_user_args(); return a[a.find(n) + 1] if a.has(n) and a.find(n) + 1 < a.size() else d
func stand(main: Main, h: Human, rig: CameraRig, p: Array) -> void: h.put(Vector3(p[0], p[4] if p[4] != null else main._floor(p[0], p[1]).y + 0.05, p[1]), deg_to_rad(p[2])); rig.yaw = deg_to_rad(p[2]) + PI; rig.pitch = p[3]; rig._idle = 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless": print("COST | needs a picture"); get_tree().quit(2); return
	var size := arg("--size", "1920x1080").split("x"); get_window().size = Vector2i(int(size[0]), int(size[1])); var s := Save.fresh().settings as Dictionary; Save.state = Save.fresh(); Quality.hold = true; s = Save.state.settings; s.fullscreen = false; s.vsync = false; s.quality = arg("--quality", "auto"); s.mood = arg("--mood", "morning"); s.snow = arg("--snow", "off")
	var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame; var t0 := Time.get_ticks_msec(); while not main.ready_to_play: await get_tree().process_frame
	print("COST | built in %.1f s | %s | window %s | quality %s, drawn at %.0f%%" % [(Time.get_ticks_msec() - t0) / 1000.0, RenderingServer.get_video_adapter_name(), get_window().size, s.quality, get_viewport().scaling_3d_scale * 100.0])
	main.play(); main.camera._blend = 1.0; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; main.ui.visible = false; var two := not OS.get_cmdline_user_args().has("--one"); await get_tree().create_timer(0.5).timeout
	if two: main.duo.start(); await get_tree().create_timer(1.0).timeout; main.duo.stay = true
	var places: Dictionary = PLACES if arg("--places", "") == "" else JSON.parse_string(FileAccess.get_file_as_string(arg("--places", ""))); var secs := float(arg("--seconds", "2.5")); var only := arg("--only", ""); var R := RenderingServer; var table: Array[String] = ["%-12s %6s %8s %7s %7s %7s %7s %7s %7s %7s %6s" % ["place", "fps", "worst1%", "gpu", "gpu10%", "cpu", "process", "physics", "draws", "objects", "Mtri"]]; print("COST | " + table[0])
	for k: String in places:
		if only and not only.split(",").has(k): continue
		var p: Array = places[k]; if main.world.terrain.lands.size() < 4 and p[1] > -300 and p[0] < -200: continue		# no landfill in this one
		stand(main, main.human, main.camera, p); if two:
			if p.size() > 5: stand(main, main.duo.guest, main.duo.rig, p[5])
			else: main.duo.beside(); main.duo.rig.yaw = main.camera.yaw; main.duo.rig.pitch = p[3]
		var views: Array = main.duo.views.map(func(q: SubViewport) -> RID: return q.get_viewport_rid()) if main.duo.on() else [get_viewport().get_viewport_rid()]; for v: RID in views: R.viewport_set_measure_render_time(v, true)
		await get_tree().create_timer(1.6).timeout; var times: Array[float] = []; var cards: Array[float] = []; var gpu := 0.0; var draw := 0.0; var pro := 0.0; var phy := 0.0; var until := Time.get_ticks_usec() + int(secs * 1e6); var last := Time.get_ticks_usec()
		while Time.get_ticks_usec() < until or times.size() < 2:
			await get_tree().process_frame; var n := Time.get_ticks_usec(); times.append((n - last) / 1000.0); last = n; var card := 0.0; for v: RID in views: card += R.viewport_get_measured_render_time_gpu(v); draw += R.viewport_get_measured_render_time_cpu(v)
			gpu += card; cards.append(card); draw += R.get_frame_setup_time_cpu(); pro += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0; phy += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0; main.camera._idle = 0.0; if two: main.duo.rig._idle = 0.0
		times.sort(); cards.sort(); var mean := 0.0; for t in times: mean += t
		mean /= times.size(); var c := float(times.size()); var row := "%-12s %6.0f %8.0f %7.2f %7.2f %7.2f %7.2f %7.2f %7d %7d %6.2f" % [k, 1000.0 / mean, 1000.0 / times[mini(int(c * 0.99), times.size() - 1)], gpu / c, cards[int(c * 0.1)], draw / c, pro / c, phy / c, R.get_rendering_info(R.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), R.get_rendering_info(R.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), R.get_rendering_info(R.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6]; table.append(row); print("COST | " + row)
	print("COST | video memory %d MB, of it pictures %d MB | nodes %d | bodies %d" % [R.get_rendering_info(R.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, R.get_rendering_info(R.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, get_tree().get_node_count(), Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)]); print("COST | DONE")
	if arg("--out", ""): var f := FileAccess.open(arg("--out", ""), FileAccess.WRITE); f.store_string("\n".join(table) + "\n")
	get_tree().quit()
