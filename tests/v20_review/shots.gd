extends "res://tests/v20_review/base.gd"
## Native pictures of what the other probes measured. Needs a window. Options: --test-save --set a|b|c|d|load --out <folder>; give it a HOME of its own.
var out := ""
func quick(on: bool) -> void: RenderingServer.render_loop_enabled = not on
func shot(n: String, from := Vector3.INF, to := Vector3.ZERO, fov := 60.0) -> void:
	quick(false)
	if from != Vector3.INF: main.camera.view({"from": from, "to": to, "fov": fov}); main.camera._blend = 1.0
	for i in 14: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
	say("shot " + n, "draw calls %d, %.2f M primitives" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6]); quick(true)
func free_cam() -> void: main.camera.view({}); main.camera._blend = 1.0
func _ready() -> void:
	out = arg("--out", "user://"); await boot("SHOTS"); main.ui.loader.hide(); get_window().title = "V20 review pictures"; quick(true); var p := main.human; var c := MuseCityConfig.CENTER; var set_ := arg("--set", "a")
	if set_ == "a":
		await place(p, Vector3(c.x - 52.0, 4.0, c.z + 30.0), PI / 2.0); var f := p.global_position; await shot("pavement_feet", f + Vector3(2.4, 0.9, 1.6), f + Vector3(0, 0.55, 0), 45.0)
		var e: MuseElevator = lifts()[11]; await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 1500); e._request(p, true); await until(func() -> bool: return e.at_roof and e.phase == MuseElevator.Phase.CLOSED, 6000)
		await place(p, e._ground + Vector3(0, 0.3, 6.0), PI); await walk(p, e.global_position, 500, false, 1.3); var g := e._ground; p.heading = PI; await shot("lift_panel_call", g + Vector3(4.2, 2.6, 6.4), g + Vector3(0, 1.3, 0.4)); say("prompt in that picture", offer(p)); press_use(p)
		await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.OPEN, 6000); await ticks(60); await shot("lift_pressed_into_ground", g + Vector3(4.2, 2.6, 6.4), g + Vector3(0, 1.3, 0.4)); free_cam(); await ticks(20); await shot("lift_pressed_players_own_view")
		p.put(e._ground + Vector3(0, 0.3, 6.0)); still(p); await place(p, Vector3(c.x + 90.0, 4.0, c.z + 48.0), PI); await shot("skyglass_from_street", Vector3(c.x + 104.0, 9.0, c.z + 38.0), Vector3(c.x + 92.0, 5.0, c.z + 66.0), 68.0); await shot("skyglass_from_above", Vector3(c.x + 66.0, 34.0, c.z + 44.0), Vector3(c.x + 94.0, 5.0, c.z + 69.0), 55.0)
	elif set_ == "b":
		var car: MuseRoadCar = parked()[2]; await board_car(p, car); car.global_position = Vector3(c.x + 2.7, 3.36, c.z + 120.0); car.rotation.y = 0.0; car.reset_physics_interpolation(); free_cam(); main.camera.yaw = 0.0; main.camera.snap(); p.puppet = {"drive": Vector2(0, -1)}; await ticks(260); await shot("driving_players_view")
		var b := Vector3(22.8, 3.5, -271.6); car.global_position = Vector3(26.6, 3.3, -262.0); car.rotation.y = atan2(7.0, 21.0); car.speed = 0.0; car.reset_physics_interpolation(); await ticks(260); say("on the bridge bend", "car %s speed %.1f at full throttle" % [car.global_position, car.speed]); await shot("bridge_bend_stuck", b + Vector3(9.0, 4.0, 5.0), b + Vector3(-1.5, 0.3, -1.0)); await shot("bridge_bend_lip", b + Vector3(3.8, 0.5, 1.0), b + Vector3(-1.4, 0.15, -1.6), 50.0)
		car.global_position = Vector3(c.x + 237.0, 3.05, c.z + 150.0); car.rotation.y = PI / 2.0; car.speed = 0.0; car.reset_physics_interpolation(); await ticks(200); var r := car.global_position; await shot("road_end_step", r + Vector3(5.5, 2.2, 7.0), r + Vector3(-1.5, 0.3, 0.0))
		p.puppet = {"drive": Vector2.ZERO}; p.put(Vector3(c.x + 34.0, 4.0, c.z + 43.0), 0.0); still(p); await ticks(60); free_cam(); main.camera.yaw = 0.6; main.camera.snap(); await shot("mission_boards_view")
	elif set_ == "c":
		var e2: MuseElevator = lifts()[7]; p.put(e2._roof_exit + Vector3.UP * 0.2, 0.0); still(p); await ticks(60); var t := e2.roof_pos; await shot("helipad_24_with_lift_ramp", t + Vector3(13.0, 9.0, 12.0), t + Vector3(0, 0.6, 3.0)); await shot("shaft_without_gate", e2._roof_exit + Vector3(3.4, 3.0, -3.0), e2._top + Vector3(0, -0.6, 0))
		Controls.pretend = [0, 1]; var car: MuseRoadCar = parked()[2]; await board_car(p, car); car.global_position = Vector3(c.x + 2.7, 3.36, c.z + 120.0); car.rotation.y = 0.0; car.reset_physics_interpolation(); main.duo.start(); var g2 := main.duo.guest; var car2: MuseRoadCar = parked()[7]; await board_car(g2, car2); car2.global_position = Vector3(c.x - 57.3, 3.36, c.z + 120.0); car2.rotation.y = 0.0; car2.reset_physics_interpolation(); p.puppet = {"drive": Vector2(0, -0.7)}; g2.puppet = {"drive": Vector2(0, -0.7)}; free_cam(); await ticks(300); await shot("split_screen_driving")
	elif set_ == "load":		# how much is drawn, city against old town: same window, same quality, the player's own camera
		say("quality", "%s, window %s" % [Quality.level, get_viewport().get_visible_rect().size])
		for q: Array in [["town_home_lawn", Vector3(96.8, 14.5, 50.6), 222.0], ["town_seafront", Vector3(41.0, 4.0, -8.0), 189.0], ["city_plaza", Vector3(c.x + 38.0, 4.0, c.z + 36.0), 0.0], ["city_street", Vector3(c.x - 117.0, 4.0, c.z + 60.0), 180.0], ["city_quay", Vector3(c.x + 60.0, 4.0, c.z + 190.0), 180.0], ["city_roof_B30", lifts()[9]._roof_exit + Vector3.UP * 0.4, 0.0]]:
			p.put(q[1], deg_to_rad(q[2])); still(p); free_cam(); main.camera.yaw = deg_to_rad(q[2]) + PI; main.camera.snap(); await ticks(150); await shot("load_" + String(q[0]))
	elif set_ == "d":
		await place(p, Vector3(c.x + 38.0, 4.0, c.z + 36.0), 0.0); await shot("boards_from_plaza", Vector3(c.x + 38.0, 5.6, c.z + 33.0), Vector3(c.x + 38.0, 4.6, c.z + 43.0), 62.0); await shot("boards_from_road", Vector3(c.x + 38.0, 5.6, c.z + 53.0), Vector3(c.x + 38.0, 4.6, c.z + 43.0), 62.0)
		var pad: Dictionary = main.muse_city.gen.helipads[1]; p.put(pad.pos + Vector3(0, 0.6, 0)); still(p); await ticks(200); await shot("tower4_roof_is_a_helipad", pad.pos + Vector3(9.0, 11.0, 13.0), pad.pos + Vector3(0, 0.0, 0.0)); say("place name shown on that roof", main.area)
		var car: MuseRoadCar = parked()[2]; for id: String in ["gnome", "duck", "dog", "cat"]: if Data.pets.has(id) and not Save.state.pets.has(id): Save.state.pets.append(id)
		await board_car(p, car); p.puppet = {}; free_cam(); await ticks(30); main.ui.wardrobe(0); for i in 60: await get_tree().process_frame
		await shot("wardrobe_in_car"); main.ui.close()
		var W0 := Vector3(22.0, 3.6, -276.0); p.put(W0 + Vector3(1.6, 0.6, 3.4)); still(p); await ticks(60); await shot("bridge_bend_from_above", W0 + Vector3(9.0, 17.0, 12.0), W0, 55.0)
	done()
