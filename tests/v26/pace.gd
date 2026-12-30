extends Node
## How long the pictures of New Nibbling take, on this computer: standing at three places, and driving along Nibble Way. One short run, the same one before and after a change, and the same one on every computer.
##   Godot --path . res://tests/v26/pace.tscn -- --test-save [--size 1600x900] [--quality high] [--seconds 4] [--two] [--night] [--name before]
## It reads nobody's save. The table is printed, and kept in the game's own folder (user://pace/<name>.txt) with one picture of each place.
## frame: from one picture to the next. scripts: everything the scripts do for a picture; ticks: everything they do in the physics ticks that belong to it, and jolt: the engine's share of those. draw: what the renderer needs on the processor, gpu: on the card.

const PLACES := [["fountain", -482.0, -446.0, 0.0, -0.05, -505.0, -437.0, 120.0], ["rind street", -386.0, -482.0, 88.0, -0.05, -436.0, -400.0, 200.0], ["market", -352.0, -372.0, 214.0, -0.06, -590.0, -500.0, 60.0]]
var main: Main
var clock: Clock
var rows: Array[String] = []


## Two of them stand at the head and at the tail of everything that is called in turn.
class Clock extends Node:
	var last: Node
	var from := 0; var from_t := 0; var spent := 0; var ticks := 0; var jolt := 0; var end_t := 0; var n_t := 0
	func _process(_dt: float) -> void: from = Time.get_ticks_usec(); if end_t: jolt += from - end_t; end_t = 0
	func _physics_process(_dt: float) -> void:
		var now := Time.get_ticks_usec(); if end_t: jolt += now - end_t; end_t = 0
		from_t = now
	class Tail extends Node:
		var c: Clock
		func _process(_dt: float) -> void: c.spent += Time.get_ticks_usec() - c.from
		func _physics_process(_dt: float) -> void: var now := Time.get_ticks_usec(); c.ticks += now - c.from_t; c.n_t += 1; c.end_t = now
	func _ready() -> void: process_priority = -100000; process_physics_priority = -100000; var t := Tail.new(); t.c = self; t.process_priority = 100000; t.process_physics_priority = 100000; add_child(t)
	func clear() -> void: spent = 0; ticks = 0; jolt = 0; n_t = 0; end_t = 0


func arg(n: String, d: String) -> String: var a := OS.get_cmdline_user_args(); return a[a.find(n) + 1] if a.has(n) and a.find(n) + 1 < a.size() else d


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if DisplayServer.get_name() == "headless" or not a.has("--test-save"): print("With a picture, and with --test-save."); get_tree().quit(2); return
	var size := arg("--size", "1600x900").split("x"); get_window().size = Vector2i(int(size[0]), int(size[1])); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	Save.state = Save.fresh(); Quality.hold = true; Save.state.settings.fullscreen = false; Save.state.settings.vsync = false; Save.state.settings.quality = arg("--quality", "high"); Save.state.settings.mood = "night" if a.has("--night") else "midday"; Save.state.settings.snow = "off"
	seed(26); main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame; var t0 := Time.get_ticks_msec()
	while not main.ready_to_play: await get_tree().process_frame
	clock = Clock.new(); main.add_child(clock); main.play(); main.camera._blend = 1.0; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; main.ui.visible = false; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var two := a.has("--two"); if two: Controls.pretend = [0, 1]; main.duo.start()
	say("%s  %s, %s, %s, %dx%d, %s, %s, %d player(s), built in %.1f s" % [arg("--name", "run"), ProjectSettings.get_setting("application/config/version"), OS.get_processor_name(), RenderingServer.get_video_adapter_name(), get_window().size.x, get_window().size.y, Quality.level, Save.state.settings.mood, 2 if two else 1, (Time.get_ticks_msec() - t0) / 1000.0])
	say("%-14s %7s %8s %8s %8s %8s %8s %8s %8s %7s %8s %7s" % ["place", "fps", "frame", "worst 1%", "scripts", "ticks", "jolt", "draw", "gpu", "draws", "tris M", "bodies"])
	for p: Array in PLACES:
		_stand(main.human, main.camera, p[1], p[2], p[3], p[4]); if two: _stand(main.duo.guest, main.duo.rig, p[5], p[6], p[7], p[4])
		await get_tree().create_timer(2.5).timeout; await measure(p[0], float(arg("--seconds", "4")))
	await drive(two); say("video memory %d MB" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0))
	DirAccess.make_dir_recursive_absolute("user://pace"); var f := FileAccess.open("user://pace/%s.txt" % arg("--name", "run"), FileAccess.WRITE); f.store_string("\n".join(rows) + "\n"); f.close(); print("Kept in ", ProjectSettings.globalize_path("user://pace")); OS.kill(OS.get_process_id())
func say(t: String) -> void: rows.append(t); print(t)


func _stand(h: Human, c: CameraRig, x: float, z: float, turn: float, pitch: float) -> void: h.put(Vector3(x, main._floor(x, z).y + 0.05, z), deg_to_rad(turn)); h.puppet = { "move": Vector3.ZERO }; c.yaw = deg_to_rad(turn) + PI; c.pitch = pitch; c._idle = 0.0; c.snap()


func measure(what: String, secs: float, each := Callable()) -> void:
	var views: Array[RID] = []; if main.duo.on(): for q in main.duo.views: views.append(q.get_viewport_rid())
	else: views.append(get_viewport().get_viewport_rid())
	for v in views: RenderingServer.viewport_set_measure_render_time(v, true)
	await get_tree().process_frame; clock.clear(); var times: Array[float] = []; var gpu := 0.0; var cpu := 0.0; var draws := 0.0; var tris := 0.0; var last := Time.get_ticks_usec(); var until := last + int(secs * 1e6)
	while Time.get_ticks_usec() < until:
		await get_tree().process_frame; var n := Time.get_ticks_usec(); times.append((n - last) / 1000.0); last = n; if each.is_valid(): each.call()
		for v in views: gpu += RenderingServer.viewport_get_measured_render_time_gpu(v); cpu += RenderingServer.viewport_get_measured_render_time_cpu(v)
		cpu += RenderingServer.get_frame_setup_time_cpu(); draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME); tris += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6; main.camera._idle = 0.0
	var c := times.size(); var mean := 0.0; for t in times: mean += t / c
	times.sort(); var bad := times[mini(int(c * 0.99), c - 1)]; say("%-14s %7.1f %8.2f %8.2f %8.2f %8.2f %8.2f %8.2f %8.2f %7d %8.2f %7d" % [what, 1000.0 / mean, mean, bad, clock.spent / 1000.0 / c, clock.ticks / 1000.0 / c, clock.jolt / 1000.0 / c, cpu / c, gpu / c, int(draws / c), tris / c, int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))])
	await RenderingServer.frame_post_draw; DirAccess.make_dir_recursive_absolute("user://pace"); get_viewport().get_texture().get_image().save_jpg("user://pace/%s_%s.jpg" % [arg("--name", "run"), what.replace(" ", "_")], 0.92)


## Along Nibble Way at full speed, as somebody does who has a car; the second player goes the other way.
func drive(two: bool) -> void:
	var line: Array = []; for q: Dictionary in MuseCityPlan.read().roads: if q.name == "Nibble Way": line = q.line
	var way := PackedVector3Array(); for q: Array in line: way.append(Vector3(q[0], MuseCityConfig.STREET_Y + 0.05, q[1]))
	var all: Array = [[main.human, main.camera, 1]]; if two: all.append([main.duo.guest, main.duo.rig, -1])
	for q: Array in all:
		var h: Human = q[0]; var c := MuseRoadCar.new(); c.setup(Vector3.ZERO, 0.0, MuseCars.pick(7 + int(q[2]), false)); main.muse_city.traffic.add_child(c); var i := 6 if q[2] > 0 else way.size() - 8; var to := way[i + int(q[2])] - way[i]; c.global_position = way[i] + Vector3(-to.z, 0, to.x).normalized() * 2.6; c.rotation.y = atan2(-to.x, -to.z); c.reset_physics_interpolation()
		h.put(c.global_position + c.global_basis.x * 1.9); q.append(c); q.append(i)
	for i in 30: await get_tree().physics_frame
	for q: Array in all: var c: MuseRoadCar = q[3]; c.use(q[0])
	await get_tree().create_timer(2.4).timeout
	await measure("driving", 9.0, func() -> void:
		for q: Array in all:
			var h: Human = q[0]; var c: MuseRoadCar = q[3]; var i: int = q[4]; var way_: int = q[2]; var p := c.global_position
			while i + way_ * 2 >= 0 and i + way_ * 2 < way.size() and (way[i] - p).dot(way[i + way_] - way[i]) < 0.0: i += way_
			q[4] = i; var to := way[i] - p; if i + way_ < way.size() and i + way_ >= 0: var on := way[i + way_] - way[i]; to += Vector3(-on.z, 0, on.x).normalized() * 2.6 + on.normalized() * 6.0
			var turn := wrapf(atan2(-to.x, -to.z) - c.rotation.y, -PI, PI); h.puppet = { "drive": Vector2(clampf(-turn * 2.2, -1.0, 1.0), -1.0) }; (q[1] as CameraRig)._idle = 0.0)
