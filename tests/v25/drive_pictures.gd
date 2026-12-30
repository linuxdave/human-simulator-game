extends "res://tests/v25/drive.gd"
## Takes pictures of the drive to New Nibbling, for whoever wants to look at it. With a window, once:
##   Godot --windowed --resolution 1600x900 --path . res://tests/v25/drive_pictures.tscn -- --test-save --into /somewhere/ [--only jump,close] [--quality ultra]
var into := "user://"
const HOURS := { "day": 12.5, "dusk": 19.4, "night": 23.0 }


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if not a.has("--test-save"): print("Run with --test-save, so that the real save is left alone."); get_tree().quit(2); return
	if a.has("--into"): into = a[a.find("--into") + 1]
	_wipe(); Save.state = Save.fresh(); Save.state.settings.mood = "morning"; Save.state.settings.snow = "off"; if a.has("--quality"): Save.state.settings.quality = a[a.find("--quality") + 1]
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; Quality.hold = true; main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame
	while not main.ready_to_play: await get_tree().process_frame
	h = main.human; main.play(); main.camera._blend = 1.0; main.ui.visible = false; await ticks(30); var only := a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray()
	for m: Dictionary in get_method_list(): if String(m.name).begins_with("pic_") and (only.is_empty() or only.has(String(m.name).trim_prefix("pic_"))): print("PICTURE ", m.name); await call(m.name)
	_wipe(); OS.kill(OS.get_process_id())


func hour(q: String) -> void: main.world.mood.current = "hour"; Save.state.settings.mood = "hour"; for i in 2: main.world.mood.show_hour(HOURS[q], true)
## Time passes without anything being drawn, so it passes quickly.
func pass_(n: int) -> void: RenderingServer.render_loop_enabled = false; await ticks(n); RenderingServer.render_loop_enabled = true
## From there to there; without them the camera is the game's own.
func snap(name_: String, from := Vector3.INF, to := Vector3.ZERO, fov := 65.0, settle := 14) -> void:
	if from != Vector3.INF: main.camera.view({ "from": from, "to": to, "fov": fov }); main.camera._blend = 1.0; main.camera.cam.fov = fov; main.camera.cam.look_at_from_position(from, to)		# (while the game is paused the camera does not go there by itself)
	else: main.camera.view({}); main.camera._blend = 1.0
	for i in settle: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(into + name_ + ".jpg", 0.92)
	if from != Vector3.INF: main.camera.view({}); main.camera._blend = 1.0
## In a car, at that many metres from the old town, on the way to the city (1) or home (-1), and on the move.
func driving(d: float, way: float, secs := 3.0, lane := 3.0) -> MuseRoadCar:
	var c := await car(h); var t := Wayside.beside(d - 14.0 * secs * way, way, lane); c.global_transform = Transform3D(t.basis, t.origin + Vector3.UP * 0.05); c.speed = 14.0; c.reset_physics_interpolation(); main.camera.yaw = t.basis.get_euler().y + PI; main.camera.pitch = -0.12
	RenderingServer.render_loop_enabled = false; for i in int(secs * 120.0): onward(h, way, lane); await ticks(1)
	RenderingServer.render_loop_enabled = true; return c
func rolling(way: float, n := 12) -> void: for i in n: onward(h, way); await ticks(1)


## What one sees at the wheel, from the game's own camera, all along the way.
func pic_wheel() -> void:
	for q: Array in [["day", 1.0, [30, 62, 95, 130, 185, 205, 225, 262, 300, 345, 400, 440, 475]], ["night", 1.0, [62, 205, 262, 300, 440]], ["dusk", -1.0, [480, 440, 400, 350, 300, 240, 180, 110, 60, 34]]]:
		hour(q[0]); await calm(); await line_up([], []); for d: int in q[2]: await driving(d, q[1]); await snap("wheel_%s_%s_%03d" % [q[0], "to" if q[1] > 0.0 else "back", d], Vector3.INF, Vector3.ZERO, 65.0, 6)


## Over the gap, seen from the water, from beside the road and from behind.
func pic_jump() -> void:
	for q: Array in [["day", "a", at(-27, 7.5, 5.5), at(1, 4.6, -1.0), 50.0, -0.6], ["day", "b", at(6.2, 3.2, 27.0), at(-0.6, 4.4, 0.0), 55.0, 0.8], ["dusk", "c", at(26, 7.0, 5.0), at(0, 4.4, -0.6), 50.0, -0.6], ["day", "d", Vector3.INF, Vector3.ZERO, 65.0, 2.2], ["day", "e", at(-2.6, 7.4, -13.0), at(1.2, 5.4, 0.0), 58.0, 0.4]]:
		hour(q[0]); var c := await car(h); await calm(); await open_to(Drawbridge.HOLD); set_down(c, at(1.6, 0.05, 52.0), 0.0); main.camera.yaw = bridge().transform.basis.get_euler().y + PI; h.puppet = { "drive": Vector2(0, -1) }; var stop: float = q[5]; await until(func() -> bool: return here(c.global_position).z < stop, 1400)
		get_tree().paused = true; await snap("jump_%s_%s" % [q[1], q[0]], q[2], q[3], q[4], 10); get_tree().paused = false; await until(func() -> bool: return here(c.global_position).z < -30.0, 1400)


## The others wait: from the driver's seat behind them, and from the front.
func pic_queue() -> void:
	for q: String in ["day", "dusk", "night"]:
		hour(q); await calm(); h.put(at(-5.7, 0.05, 40.0)); h.puppet = { "move": Vector3.ZERO }; line_up([20.0, 36.0, 52.0, 75.0], [14.0, 30.0, 52.0]); main.ship.at = main.ship._spot(0); bridge()._rest = 0.0; bridge().ask("ship"); RenderingServer.render_loop_enabled = false; await until(func() -> bool: return bridge().state == Drawbridge.UP, 6000); await ticks(100); RenderingServer.render_loop_enabled = true
		await snap("queue_a_" + q, at(-0.6, 2.6, 47.0), at(1.6, 2.6, 14.0), 65.0); await snap("queue_b_" + q, at(-3.2, 5.6, 18.0), at(3.4, 0.8, 34.0), 62.0); await snap("queue_c_" + q, at(28.0, 1.2, 40.0), at(0, 2.5, 6.0), 62.0); await calm()


## The pirates go through.
func pic_ship() -> void:
	var s := main.ship; var b := bridge(); hour("dusk"); await calm(); h.put(at(-5.7, 0.05, 40.0)); var g := s.gangway(0); s.at = s._spot(0); s.yaw = s._turn(0); s.berth = 0; s.state = Ship.MOORED; await ticks(4); await put(g.x + 1.0, g.z, 0.0, 0.3); s.use(h); await until(func() -> bool: return s.state == Ship.SAIL and s.helmsman == h, 400)
	for q: Array in [["dusk", 20.0, "a", at(-40, 8.0, -7.0), at(10, 8.5, 0.0), 62.0], ["day", 8.0, "b", at(-44.0, -2.6, 13.0), at(6, 6.5, 0.0), 60.0], ["day", 30.0, "c", Vector3.INF, Vector3.ZERO, 65.0], ["night", 14.0, "d", at(-34.0, 3.0, 22.0), at(8, 6.0, -3.0), 62.0]]:
		hour(q[0]); await calm(); line_up([18.0, 34.0, 55.0], [16.0, 34.0]); var from := at(250.0, 0, 6.0); var to := at(-62.0, 0, 0.0); s.at = Vector2(from.x, from.z); s.speed = 9.0; s.yaw = atan2(to.x - from.x, to.z - from.z); b._rest = 0.0; s._bump = 0.0; await ticks(2); RenderingServer.render_loop_enabled = false; var t := 0
		while t < 9000 and (b.inv * Vector3(s.at.x, 0, s.at.y)).x > float(q[1]): var d := Vector2(to.x, to.z) - s.at; await helm(Vector3(d.x, 0, d.y).normalized(), 4); t += 4
		RenderingServer.render_loop_enabled = true; await snap("ship_%s_%s" % [q[2], q[0]], q[3], q[4], q[5], 12); await until(func() -> bool: return b.state == Drawbridge.SHUT, 6000)
	s.at = s._spot(0); s.yaw = s._turn(0); s.speed = 0.0; h.puppet = { "move": Vector3.ZERO }; s.state = Ship.MOORED; await ticks(10); if s.helmsman: s.use(h)
	h.puppet = {}; await ticks(200)


## A giraffe goes to sea.
func pic_boat() -> void:
	var g: TallBoat = main.muse_city.drive.boat; var b := bridge()
	for q: Array in [["day", 21.5, "a", Vector3(-16, 1.2, 13), Vector3(-24, 3.0, 2)], ["day", 0.0, "b", Vector3(-22.0, 0.3, 9.0), Vector3(2, 3.4, -1.0)], ["night", 0.5, "c", Vector3(-20.0, 1.0, 12.0), Vector3(2, 3.0, -1.0)]]:
		hour(q[0]); await calm(); h.put(at(-5.7, 0.05, 40.0)); h.puppet = { "move": Vector3.ZERO }; g.out = true; g.d = 0.0; g._place(0.0); b._rest = 0.0; await ticks(4); g.start(); RenderingServer.render_loop_enabled = false; await until(func() -> bool: return g.to_go() < float(q[1]), 20000); await ticks(30); RenderingServer.render_loop_enabled = true; await snap("boat_%s_%s" % [q[2], q[0]], at(q[3].x, q[3].y - 5.0, q[3].z), at(q[4].x, q[4].y - 5.0, q[4].z), 58.0)
		RenderingServer.render_loop_enabled = false; await until(func() -> bool: return not g.sails, 20000); RenderingServer.render_loop_enabled = true


## Close up, one after the other.
func pic_close() -> void:
	await calm()
	for q: Array in [["creator", Vector3(27.0, 8.6, -290.0), Vector3(28.8, 9.4, -302), 62.0], ["ciaran", Vector3(-25.0, 9.6, -297.0), Vector3(-37.0, 10.9, -306.5), 62.0], ["otto", Vector3(14.0, 6.0, -97.0), Vector3(7.0, 6.9, -108.0), 62.0], ["dax", Vector3(39.5, 8.2, -183.0), Vector3(48.0, 8.8, -192.0), 66.0], ["turtle", Vector3(-150.0, 10.0, -300.5), Vector3(-161.0, 11.0, -307.0), 66.0], ["ottobot", Vector3(-194.0, 10.2, -277.5), Vector3(-183.0, 11.0, -272.5), 66.0], ["all", Vector3(-216.0, 9.8, -277.5), Vector3(-226.0, 10.9, -272.0), 66.0], ["town", Vector3(29.0, 3.2, -96.0), Vector3(26.0, 1.0, -62.0), 65.0], ["city", Vector3(-252.0, 6.4, -290.5), Vector3(-290.0, 4.0, -298.0), 65.0]]:
		for t: String in ["day", "night"]: hour(t); await snap("close_%s_%s" % [q[0], t], q[1], q[2], q[3], 20)
