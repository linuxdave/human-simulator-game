extends "res://tests/v20_review/shots.gd"
## Pictures of the V21 changes. Needs a window. --set quay|lift|bridge|cars|pads|boards|pads2|load --out <folder>
func _ready() -> void:
	out = arg("--out", "user://"); await boot("SHOTS21"); main.ui.loader.hide(); get_window().title = "V21 pictures"; quick(true); await call("set_" + arg("--set", "quay")); done()
func look(yaw: float, pitch := -0.18) -> void: free_cam(); main.camera.yaw = yaw; main.camera.pitch = pitch; main.camera.snap()
func set_quay() -> void:
	const Quay := preload("res://expansions/muse_city/scripts/quay.gd"); var p := main.human; var c := MuseCityConfig.CENTER; var f: Transform3D = Quay.flights()[5]
	p.put(f * Vector3(20, -3.0, 10.0), 0.0); still(p); await until(func() -> bool: return p.state == Human.SWIM, 400); await ticks(60); look(atan2(-f.basis.z.x, -f.basis.z.z) + 0.6 + PI); await ticks(30); await shot("quay_swimmer_view")
	await shot("quay_steps_from_sea", f * Vector3(9, 4, 22), f * Vector3(0, -2.5, 0), 55.0); await shot("quay_far", f * Vector3(60, 3, 60), f * Vector3(0, -2, 0), 60.0); await shot("quay_steps_near", f * Vector3(5.5, 1.2, 5.5), f * Vector3(0, -1.0, 1.0), 60.0)
	p.put(f * Vector3(5.0, -2.6, 1.2), 0.0); still(p); await ticks(60); await shot("quay_human_on_steps", f * Vector3(7.5, 0.2, 5.5), p.global_position + Vector3.UP * 0.6, 50.0); await shot("quay_from_pavement", f * Vector3(5, 3.2, -7), f * Vector3(0, 0, 1.2), 60.0)
	await shot("slipway", Vector3(c.x + 26, 6.5, c.z + 226), Vector3(c.x, 1.0, c.z + 206), 62.0)
func set_lift() -> void:
	var p := main.human; var e: MuseElevator = lifts()[11]; var g := e._ground
	await place(p, g + Vector3(1.0, 0.3, 6.5), PI); look(0.25, -0.06); await ticks(40); await shot("lift_open_players_view"); say("prompt", offer(p))
	await place(p, e._street_exit + Vector3.UP * 0.2, PI); press_use(p); await ticks(70); look(0.35, -0.1); await ticks(20); await shot("lift_rider_boarding"); say("prompt", offer(p))
	await until(func() -> bool: return e.phase == MuseElevator.Phase.TRAVEL and e.cabin.global_position.y > g.y + 3.5, 1500); await shot("lift_ride_players_view"); say("prompt", offer(p)); await shot("lift_shut_gate_street", g + Vector3(3.4, 2.0, 6.2), g + Vector3(0.2, 1.5, 0.5), 60.0)
	free_cam(); await until(func() -> bool: return p.city_lift == null, 3000); await ticks(30); look(0.0, -0.2); await ticks(20); await shot("lift_roof_players_view"); say("prompt", offer(p))
	var t := e._top; await shot("lift_roof_gate_open", t + Vector3(2.6, 2.6, -7.5), t + Vector3(0, 1.0, 0)); await place(p, e.roof_pos + Vector3(0, 0.6, 0)); e._request(p, false); await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.CLOSED, 3000)
	await shot("lift_roof_gate_shut", t + Vector3(2.6, 2.6, -7.5), t + Vector3(0, 1.0, 0)); await shot("lift_roof_from_side", t + Vector3(11, 5, -6), t + Vector3(0, 0, -4)); await shot("lift_whole", g + Vector3(16, 9, 24), g + Vector3(0, 5, 0))
func set_lobby() -> void:
	var c := MuseCityConfig.CENTER; var at := Vector3(c.x + 30.0, 3.1, c.z - 174.0); var p := main.human; await place(p, at + Vector3(0, 0.4, 14), PI); look(0.0, -0.1); await ticks(30); await shot("lobby_players_view"); await shot("lobby_outside", at + Vector3(20, 9, 28), at + Vector3(0, 2, 0)); await place(p, at + Vector3(0, 0.5, 2), PI); look(0.0, -0.1); await ticks(30); await shot("lobby_inside")
	var e: MuseElevator = lifts()[15]; await shot("lobby_lift_roof", e._top + Vector3(-9, 5, -9), e._top + Vector3(0, 0, 0))
func set_bridge() -> void:
	var p := main.human; var car: MuseRoadCar = parked()[2]; await board_car(p, car); car.global_position = Vector3(-240.0, 3.7, -290.0); car.rotation.y = PI / 2.0; car.reset_physics_interpolation(); free_cam(); main.camera.yaw = PI / 2.0; main.camera.pitch = -0.2; main.camera.snap(); p.puppet = {"drive": Vector2(0, -0.6)}; await ticks(280); await shot("bridge_city_end_driver"); p.puppet = {"drive": Vector2.ZERO}
	await shot("bridge_city_end_above", Vector3(-262, 26, -262), Vector3(-296, 3, -308), 62.0); await shot("bridge_link_quay", Vector3(-352, 9, -284), Vector3(-306, 3, -296), 62.0); await shot("bridge_under_end", Vector3(-262, -1.4, -306), Vector3(-280, 1, -302), 70.0)
	var b := Vector3(22.8, 3.5, -271.6); await shot("bridge_bend", b + Vector3(9.0, 17.0, 14.0), b + Vector3(-2, 0, -4), 55.0); await shot("bridge_bend_low", b + Vector3(3, 1.6, 9), b + Vector3(-3, 0.4, -5), 60.0); await shot("bridge_town_end", Vector3(6, 9, -52), Vector3(27, 0, -78), 62.0); await shot("bridge_town_sign", Vector3(16, 1.5, -64), Vector3(16, 1.0, -72), 62.0)
func set_piers() -> void:
	const Quay := preload("res://expansions/muse_city/scripts/quay.gd"); var p := main.human; var all: Array = Quay.piers()
	var f: Transform3D = all[4]; p.put(f * Vector3(24, -5.0, 14.0), 0.0); still(p); await until(func() -> bool: return p.state == Human.SWIM, 400); await ticks(60); look(atan2(-f.basis.z.x, -f.basis.z.z) + 0.6 + PI); await ticks(30); await shot("pier_swimmer_view")
	await shot("pier_from_sea", f * Vector3(16, 2, 26), f * Vector3(0, -3.5, 0), 60.0); await shot("pier_from_deck", f * Vector3(5, 2.6, -8), f * Vector3(0, 0, 1.2), 60.0); await shot("pier_above", f * Vector3(8, 9, 12), f * Vector3(0, -1, 0), 60.0)
	f = all[1]; await shot("pier_low", f * Vector3(12, 3, 18), f * Vector3(0, -2, 0), 60.0); await shot("pier_far", f * Vector3(60, 0, 70), f * Vector3(0, -2, 0), 50.0)
func set_mouth() -> void:
	var p := main.human; var car: MuseRoadCar = parked()[2]; await board_car(p, car)
	for v: Array in [["mouth_to_city", Vector3(25.2, 0.5, -54.0), 0.0], ["mouth_to_town", Vector3(28.0, 1.0, -92.0), PI]]:
		car.global_position = v[1]; car.rotation.y = v[2]; car.speed = 0.0; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2.ZERO}; main.camera.yaw = v[2]; main.camera.pitch = -0.16; main.camera.snap(); await ticks(60); await shot(v[0])
	await shot("mouth_above", Vector3(8, 15, -46), Vector3(27, 0, -72), 60.0); await shot("mouth_east", Vector3(52, 9, -46), Vector3(27, 0, -70), 60.0)
func set_cars() -> void:
	var p := main.human; var c := MuseCityConfig.CENTER; var car: MuseRoadCar = parked()[2]; await board_car(p, car); var road := Vector3(c.x + 120.0, 3.36, c.z + 20.0)
	car.global_position = road + Vector3(0, 0, 30.0); car.rotation.y = 0.0; car.speed = 0.0; car.reset_physics_interpolation(); main.duo.start(); await ticks(40); main.camera.yaw = 0.0; main.duo.rig.yaw = 0.3; main.camera.snap(); main.duo.rig.snap(); await ticks(60); await shot("cars_two_in_one"); main.duo.guest.put(road + Vector3(0.3, 0.3, 0)); still(main.duo.guest); await ticks(60)
	p.puppet = {"drive": Vector2(0, -1)}; var g := main.duo.guest; await until(func() -> bool: return g.global_position.distance_to(road) > 0.6, 600)
	for i in 4: await shot("cars_tumble_%d" % i, road + Vector3(9.0, 2.6, -1.0 - i * 1.6), road + Vector3(0, 0.6, -2.0 - i * 1.6), 60.0); await ticks(14)
	p.puppet = {"drive": Vector2.ZERO, "flop": 1}; await ticks(200); main.duo.stop(); await ticks(20)
	await shot("cars_street_trees", Vector3(c.x + 60.0, 6.2, c.z + 52.0), Vector3(c.x + 100.0, 4.0, c.z + 40.0), 65.0)
	p.puppet = {"drive": Vector2.ZERO}; press_use(p); await ticks(120); await place(p, Vector3(-480.0, 4.0, -451.0), 0.0); look(PI, -0.12); var near := lanes().slice(7, 14); await until(func() -> bool: return near.any(func(q: MuseRoadCar) -> bool: return q.global_position.distance_to(Vector3(-470.0, 3.3, -442.7)) < 4.0), 3600); await shot("cars_pass_the_plaza")
## Many small pictures on one sheet: [name, from, to, fov] each.
func sheet(n: String, views: Array, wide := 4, w := 480, h := 270) -> void:
	var out_ := Image.create_empty(w * wide, h * ceili(float(views.size()) / wide), false, Image.FORMAT_RGB8); quick(false)
	for i in views.size():
		var v: Array = views[i]; main.camera.view({"from": v[1], "to": v[2], "fov": v[3] if v.size() > 3 else 60.0}); main.camera._blend = 1.0
		for k in 10: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var img := get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.resize(w, h, Image.INTERPOLATE_LANCZOS); out_.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(w * (i % wide), h * (i / wide)))
	out_.save_png(out + "/" + n + ".png"); say("sheet " + n, str(views.map(func(v: Array) -> String: return v[0]))); quick(true); free_cam()
func set_roofs() -> void:
	var p := main.human; await place(p, Vector3(MuseCityConfig.CENTER.x + 30.0, 4.2, MuseCityConfig.CENTER.z + 40.0)); main.ui.visible = false; var views := []
	for pad: Dictionary in main.muse_city.gen.helipads: views.append([pad.name, pad.pos + Vector3(11.0, 13.0, 15.0), pad.pos + Vector3(0, -0.6, 0), 62.0])
	await sheet("pads_all", views)
func set_boards() -> void:
	var p := main.human; await place(p, Vector3(-482.0, 4.0, -443.0)); var plaza := Vector3(-482.0, 5.3, -447.0)
	main.ui.visible = false
	await sheet("boards_all", [["street", plaza + Vector3(0, 1.0, 9.0), plaza, 60.0], ["street near", plaza + Vector3(-4, 0.4, 4.2), plaza + Vector3(-4, 0, 0), 60.0], ["plaza side", plaza + Vector3(0, 0.4, -9.0), plaza, 60.0], ["from the fountain", Vector3(-486, 5.4, -470), plaza, 60.0], ["primer", Vector3(35, 2.2, -53.5), Vector3(35, 1.8, -59), 60.0], ["old town pad", Vector3(35, 4.0, -48), Vector3(46, 1.0, -64), 65.0],
		["muse city", Vector3(-270, 6.4, -294), Vector3(-292, 5.0, -301), 60.0], ["bridge sign", Vector3(28, 2.6, -50), Vector3(32.6, 3.0, -63), 60.0], ["quarter", Vector3(-566, 5.4, -522), Vector3(-572, 6, -533), 60.0], ["harbour", Vector3(-694, 5.4, -626), Vector3(-708, 6, -633), 60.0], ["market", Vector3(-628, 5.4, -420), Vector3(-632, 6, -433), 60.0], ["bus stop", Vector3(-664, 5.4, -340), Vector3(-670, 5, -350), 60.0]], 4)
	main.ui.visible = true
func set_map() -> void:
	var p := main.human; await place(p, Vector3(-482.0, 4.0, -443.6), PI); main.muse_city.start_for(p, "landing_school"); await ticks(20)
	for m in 3: main.ui.minimaps[0].mode = m; await shot("map_boards_%d" % m)
	main.ui.minimaps[0].mode = 0; await place(p, Vector3(-610, 4.0, -392)); await shot("map_street"); await place(p, Vector3(-271, -2.2, -470)); await ticks(60); await shot("map_swim")
	Controls.pretend = [0, 1]; main.duo.start(); await ticks(30); await place(main.duo.guest, Vector3(-478.0, 4.0, -443.6), PI); await place(p, Vector3(-486.0, 4.0, -443.6), PI); main.muse_city.start_for(main.duo.guest, "scavenger"); await ticks(30); await shot("map_two")
func set_prompts() -> void:
	Controls.pretend = [0, 1]; main.duo.start(); await ticks(30); var p := main.human; var g := main.duo.guest; var cars: Array = main.muse_city.traffic.cars.filter(func(c: MuseRoadCar) -> bool: return c.route.is_empty())
	for h: Array in [[p, cars[0]], [g, cars[4]]]: await place(h[0], h[1]._door_pos(h[0]) + Vector3.UP * 0.35); await ticks(40); main._find_use(); main.use(h[0])
	await ticks(200); await shot("prompt_two_cars"); Controls.pretend = [0]; await ticks(10); await shot("prompt_keys_pad")
func set_menus() -> void:
	Controls.pretend = [0, 1]; main.duo.start(); await ticks(30); Controls._pads = [true, true]; Controls.pad = true; await ticks(60); main.ui.pause(); await get_tree().create_timer(0.3).timeout; await shot("menu_pause"); main.ui._home(); await get_tree().create_timer(0.3).timeout; await shot("menu_home"); main.ui.close(); await ticks(10)
	Controls._pads = [true, true]; Input.joy_connection_changed.emit(1, false); await get_tree().create_timer(1.5).timeout; await shot("menu_lost"); Controls._pads[0] = true; Input.joy_connection_changed.emit(0, false); await get_tree().create_timer(1.5).timeout; await shot("menu_lost_both"); Input.joy_connection_changed.emit(1, true); Input.joy_connection_changed.emit(0, true); await get_tree().create_timer(0.8).timeout; await shot("menu_back")
## In motion: what the player sees, every so many ticks, on one sheet.
func film(n: String, frames: int, every: int, wide := 4, w := 480, h := 270) -> void:
	var out_ := Image.create_empty(w * wide, h * ceili(float(frames) / wide), false, Image.FORMAT_RGB8); free_cam(); quick(false); await ticks(12)
	for i in frames:
		await RenderingServer.frame_post_draw; var img := get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.resize(w, h, Image.INTERPOLATE_LANCZOS); out_.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(w * (i % wide), h * (i / wide))); await ticks(every)
	out_.save_png(out + "/" + n + ".png"); say("film " + n, "%d pictures, one every %.2f s" % [frames, every / 120.0]); quick(true)
func follow(h: Human, car: MuseRoadCar, pts: Array) -> void:
	for q: Vector3 in pts:
		while h.city_car == car and Vector2(q.x - car.global_position.x, q.z - car.global_position.z).length() > 9.0:
			var d := car.global_basis.inverse() * (q - car.global_position); var a := atan2(d.x, -d.z); h.puppet = {"drive": Vector2(clampf(a * 1.6, -1.0, 1.0), -1.0 if absf(a) < 0.5 or car.speed < 7.0 else 0.2)}; await get_tree().physics_frame
	h.puppet = {"drive": Vector2.ZERO}
func at_wheel(h: Human, at: Vector3, yaw: float) -> MuseRoadCar:
	var car: MuseRoadCar = parked()[2]; await board_car(h, car); car.global_position = at; car.rotation.y = yaw; car.speed = 0.0; car.velocity = Vector3.ZERO; car.reset_physics_interpolation(); h.puppet = {"drive": Vector2.ZERO}; await ticks(20)
	free_cam(); main.camera.yaw = yaw; main.camera.pitch = -0.2; main.camera.snap(); return car
func set_film_bridge() -> void:
	var p := main.human; var path: Array = MuseBridge.PATH; var car := await at_wheel(p, path[0] + Vector3(0, 0.5, 0), atan2(path[0].x - path[1].x, path[0].z - path[1].z)); var pts := range(1, path.size()).map(func(i: int) -> Vector3: return MuseBridge.edge(i, 1.0, 3.0)); var c := MuseCityConfig.CENTER
	for q: Vector2 in [Vector2(-294.0, -296.0), Vector2(c.x + 191.0, -296.0), Vector2(c.x + 183.5, c.z + 186.0), Vector2(c.x + 183.5, c.z + 60.0), Vector2(c.x + 172.0, c.z + 47.0), Vector2(c.x - 40.0, c.z + 47.0)]: pts.append(Vector3(q.x, 3.3, q.y))
	follow(p, car, pts); await film("film_bridge", 36, 270, 6, 320, 180); say("where the drive ended", car.global_position)
func set_film_plunge() -> void:
	var p := main.human; var c := MuseCityConfig.CENTER; var car := await at_wheel(p, Vector3(c.x + 20.0, 3.4, c.z + 178.0), PI); p.puppet = {"drive": Vector2(0, -1)}; await ticks(60); await film("film_plunge", 20, 30, 5, 384, 216); p.puppet = {"drive": Vector2.ZERO}; await ticks(120); say("after the plunge", "%s in the car: %s" % [car.global_position, p.city_car == car])
func set_film_tumble() -> void:
	var p := main.human; main.duo.start(); await ticks(30); var g := main.duo.guest; var c := MuseCityConfig.CENTER; main.duo.apart = true; await place(g, Vector3(c.x + 3.4, 3.8, c.z + 74.0), 0.0); await at_wheel(p, Vector3(c.x + 2.7, 3.4, c.z + 100.0), 0.0); main.duo.rig.yaw = PI * 0.75; main.duo.rig.snap(); p.puppet = {"drive": Vector2(0, -1)}; await ticks(190); await film("film_tumble", 16, 14, 4, 480, 270); p.puppet = {"drive": Vector2.ZERO, "flop": 1}; await ticks(200); say("player two", "state %d on floor %s" % [g.state, g.is_on_floor()])
func set_film_lift() -> void:
	var p := main.human; main.duo.start(); await ticks(30); var g := main.duo.guest; main.duo.apart = true; var e: MuseElevator = lifts()[3]; await place(p, e._street_exit + Vector3(-0.6, 0.3, 1.2), PI); await place(g, e._street_exit + Vector3(0.7, 0.3, 1.6), PI); for r: CameraRig in [main.camera, main.duo.rig]: r.yaw = 0.0; r.pitch = -0.12; r.snap()
	press_use(p); film("film_lift", 24, 110, 6, 320, 180); await ticks(200); press_use(g); await ticks(24 * 112); say("on the roof", "%s %s, inside %d" % [p.global_position, g.global_position, e.passengers.size()])
func set_film_steps() -> void:
	const Quay := preload("res://expansions/muse_city/scripts/quay.gd"); var p := main.human; var f: Transform3D = Quay.flights()[5]; p.put(f * Vector3(9, -3.0, 9.0), 0.0); still(p); await until(func() -> bool: return p.state == Human.SWIM, 400); await ticks(40); look(atan2(-f.basis.z.x, -f.basis.z.z) + PI + 0.35, -0.15); await ticks(20)
	film("film_steps", 20, 48, 5, 384, 216); var near: Dictionary = Quay.nearest(p.global_position); say("nearest", near); var feet: Array = near.feet; feet.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(p.global_position) < b.distance_to(p.global_position)); for q: Vector3 in [feet[0] + f.basis.z * 0.4, near.landing, near.top]: await walk(p, q, 900, false, 0.5)
	await ticks(300); say("up on the quay", "%s on floor %s" % [p.global_position, p.is_on_floor()])
func set_film_flight() -> void:
	var p := main.human; var h: MuseHelicopter = main.muse_city.helis[0]; var pad: Dictionary = main.muse_city.gen.helipads[1]; await place(p, h.global_position + Vector3(-2.6, 0.5, 0), 0.0); press_use(p); await ticks(60); main.camera.yaw = PI; main.camera.snap(); film("film_flight", 24, 170, 6, 320, 180)
	for i in 24 * 172:
		var d: Vector3 = pad.pos - h.global_position; d.y = 0.0; var v := Vector3(h.velocity.x, 0, h.velocity.z); var over := d.length() < 1.2 and v.length() < 1.0; var push := {"move": (d * 0.5 - v * 0.75).limit_length(1.0)}
		if h.phase != MuseHelicopter.Phase.AIRBORNE and i < 400 or (h.global_position.y < pad.pos.y + 14.0 and d.length() > 4.0): push.jump = 1
		elif over: push.flop = 1
		if h.global_position.y < pad.pos.y + 6.0 and d.length() > 9.0: push.move = Vector3.ZERO
		p.puppet = push; await get_tree().physics_frame
	say("landed", "phase %s, %.1f m from the middle of the pad" % [h.phase, Vector2(h.global_position.x - pad.pos.x, h.global_position.z - pad.pos.z).length()])
func around() -> Array:
	const Quay := preload("res://expansions/muse_city/scripts/quay.gd"); var c := MuseCityConfig.CENTER; var f: Transform3D = Quay.flights()[5]; var r: Transform3D = Quay.piers()[4]; var e: MuseElevator = lifts()[11]; var pad: Vector3 = main.muse_city.gen.helipads[3].pos; var har: Vector3 = main.muse_city.gen.helipads[12].pos
	return [["bridge_town", Vector3(20, 6, -50), Vector3(30, 1, -90), 62.0], ["bridge_mid", MuseBridge.PATH[3] + Vector3(0, 4, 0), MuseBridge.PATH[4], 65.0], ["bridge_pier", r * Vector3(9, 5, 14), r * Vector3(0, -2, 0), 60.0], ["bridge_city_end", Vector3(-262, 12, -270), Vector3(-296, 3, -304), 62.0],
		["steps", f * Vector3(9, 3, 16), f * Vector3(0, -1.5, 0), 55.0], ["lift", e._ground + Vector3(4, 2.4, 8.5), e._ground + Vector3(0, 1.8, 0), 60.0], ["boards", Vector3(c.x + 38, 5.4, c.z + 32), Vector3(c.x + 38, 4.4, c.z + 43), 62.0], ["plaza", Vector3(c.x + 30, 9, c.z + 60), Vector3(c.x + 30, 3, c.z + 20), 65.0],
		["pad", pad + Vector3(13, 9, 15), pad, 60.0], ["pier_pad", har + Vector3(-22, 12, 22), har, 60.0], ["street", Vector3(c.x + 3, 5.4, c.z + 130), Vector3(c.x + 2, 3.4, c.z + 90), 65.0], ["pier_far", r * Vector3(60, 10, 70), r * Vector3(0, 0, 0), 45.0]]
func set_night() -> void:
	await place(main.human, Vector3(MuseCityConfig.CENTER.x + 38, 4.0, MuseCityConfig.CENTER.z + 36)); Save.state.settings.mood = "night"; main.world.mood.apply("night"); await ticks(240); await sheet("around_night", around())
func set_snow() -> void:
	await place(main.human, Vector3(MuseCityConfig.CENTER.x + 38, 4.0, MuseCityConfig.CENTER.z + 36)); Save.state.settings.snow = "on"; Bus.settings_changed.emit(); await ticks(240); await sheet("around_snow", around())
