extends "res://tests/v26/shops.gd"
## Takes pictures of the friends in their shops, for whoever wants to look at them. With a window:
##   Godot --windowed --resolution 1600x900 --path . res://tests/v26/shops_pictures.tscn -- --test-save --into /somewhere/ [--only doors,sour] [--shop sweets,hats] [--hours day,night] [--quality ultra]
var into := "user://"
const HOURS := { "day": 12.5, "dusk": 19.4, "night": 23.0 }


func arg(n: String, other: String) -> String: var a := OS.get_cmdline_user_args(); return a[a.find(n) + 1] if a.has(n) and a.find(n) + 1 < a.size() else other
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if not a.has("--test-save"): print("Run with --test-save, so that the real save is left alone."); get_tree().quit(2); return
	into = arg("--into", into); _wipe(); Save.state = Save.fresh(); Save.state.settings.mood = "morning"; Save.state.settings.snow = "off"; Save.state.settings.quality = arg("--quality", "high")
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; Quality.hold = true; main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame
	while not main.ready_to_play: await get_tree().process_frame
	h = main.human; main.play(); main.camera._blend = 1.0; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; await ticks(30); var only := arg("--only", "").split(",", false)
	for m: Dictionary in get_method_list(): if String(m.name).begins_with("pic_") and (only.is_empty() or only.has(String(m.name).trim_prefix("pic_"))): print("PICTURE ", m.name); await call(m.name)
	_wipe(); OS.kill(OS.get_process_id())


func hours() -> PackedStringArray: return arg("--hours", "day,night").split(",")
func wanted() -> Array: var s := arg("--shop", ""); return fun().shops.rooms.filter(func(r: NibbleShops.Room) -> bool: return s.split(",").has(r.trade) if s != "" else r.trade in FRIENDS.values())
func hour(q: String) -> void: main.world.mood.current = "hour"; Save.state.settings.mood = "hour"; for i in 2: main.world.mood.show_hour(HOURS[q], true)
## From there to there; without them the camera is the game's own. bare: without what is written on the screen.
func snap(name_: String, from := Vector3.INF, to := Vector3.ZERO, fov := 65.0, settle := 14, bare := false) -> void:
	main.ui.visible = not bare
	if from != Vector3.INF: main.camera.view({ "from": from, "to": to, "fov": fov }); main.camera._blend = 1.0; main.camera.cam.fov = fov; main.camera.cam.look_at_from_position(from, to)
	else: main.camera.view({}); main.camera._blend = 1.0
	for i in settle: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(into + name_ + ".jpg", 0.92)
	if from != Vector3.INF: main.camera.view({}); main.camera._blend = 1.0


## Whatever the player sees just now, with the view where the game has put it.
func seen(name_: String) -> void: main.ui.visible = true; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(into + name_ + ".jpg", 0.92)


## What one sees of each room from its door: at eye height, and as the game itself shows it to whoever has just come in.
func pic_doors() -> void:
	for t: String in hours():
		hour(t)
		for r: NibbleShops.Room in wanted():
			await go_in(r, h, 0.0, -0.35); h.puppet = { "move": Vector3.ZERO }; main.camera.yaw = r.global_rotation.y; main.camera.pitch = -0.12; await ticks(150)
			await snap("door_%s_%s_game" % [r.trade, t]); h.put(in_(r, 0.0, 3.0), r.global_rotation.y + PI); await ticks(20); await snap("door_%s_%s" % [r.trade, t], in_(r, 0.0, 0.9, 1.55), in_(r, 0.0, -r.deep, 1.15), 70.0, 14, true)


## What one sees of each shop from the street, with whoever plays standing out there.
func pic_street() -> void:
	for t: String in hours():
		hour(t)
		for r: NibbleShops.Room in wanted(): h.puppet = { "move": Vector3.ZERO }; h.put(in_(r, 0.9, 7.0), r.global_rotation.y + PI); main.camera.yaw = r.global_rotation.y; main.camera.pitch = -0.06; await ticks(170); await seen("street_%s_%s" % [r.trade, t])


## Each friend from two steps away, and the whole door from the pavement.
func pic_near() -> void:
	for t: String in hours():
		hour(t)
		for r: NibbleShops.Room in wanted():
			var k: FriendKeeper = main.muse_city.fun.friends.keepers.get(main.muse_city.fun.friends.who_in(r)); await go_in(r, h, 0.0, -1.1); h.puppet = { "move": Vector3.ZERO }; await ticks(100)
			var f := Vector3(sin(k._home_yaw), 0, cos(k._home_yaw)); var side := f.cross(Vector3.UP); await snap("near_%s_%s" % [r.trade, t], k.global_position + f * 2.1 + side * 0.5 + Vector3.UP * 1.0, k.global_position + Vector3.UP * 0.45, 52.0, 14, true)
			h.put(in_(r, 0.6, 2.6), r.global_rotation.y + PI); await ticks(20); await snap("posts_%s_%s" % [r.trade, t], in_(r, 1.2, 3.0, 1.35), in_(r, -0.4, -0.5, 0.75), 60.0, 14, true)


## What one can get from them, worn by whoever got it.
func pic_worn() -> void:
	for t: String in hours():
		hour(t); var r: NibbleShops.Room = wanted()[0]; await go_in(r, h, 0.0, 1.2); h.puppet = { "move": Vector3.ZERO }
		for d: Array in FriendShops.WEAR:
			if not NibbleFun.mesh(d[0]): continue
			Save.unlock(d[0]); for slot: String in ["hat", "hair"]: Save.wear(slot, d[0] if d[1] == slot else "")
			h.put(in_(r, 0.0, 2.2), r.global_rotation.y); await ticks(12); var p := h.global_position + Vector3.UP * 1.62; var f := h.facing(); var side := f.cross(Vector3.UP); await snap("worn_%s_%s" % [d[0], t], p + f * 1.55 + side * 0.75 + Vector3.UP * 0.35, p + Vector3.UP * 0.04, 40.0, 10, false); await snap("back_%s_%s" % [d[0], t], p - f * 1.5 + side * 0.9 + Vector3.UP * 0.45, p + Vector3.UP * 0.04, 40.0, 4, false)


## What belongs to the games, side by side in the light of the shop.
func pic_props() -> void:
	hour(hours()[0]); var r: NibbleShops.Room = wanted()[0]; await go_in(r, h, 0.0, -0.8); h.puppet = { "move": Vector3.ZERO }; h.put(in_(r, 2.6, -0.8), 0.0); var list := [["drop_0", 2.0], ["drop_1", 2.0], ["drop_2", 2.0], ["scissor", 1.6], ["comb", 1.4], ["plug", 1.6], ["coin", 1.0], ["loaf", 1.0], ["tin_arm", 1.2], ["tin_0", 0.8], ["tin_1", 0.8], ["tin_2", 0.8], ["tin_3", 0.8], ["bread", 1.0], ["sour", 0.85], ["score", 0.75]]
	var at := [Vector3(-0.75, 1.55, 0), Vector3(-0.38, 1.55, 0), Vector3(0.0, 1.55, 0), Vector3(0.34, 1.50, 0), Vector3(0.52, 1.50, 0), Vector3(0.72, 1.55, 0), Vector3(-0.95, 1.18, 0), Vector3(-0.50, 1.12, 0), Vector3(-0.18, 1.28, 0), Vector3(0.05, 0.98, 0), Vector3(0.33, 0.98, 0), Vector3(0.61, 0.98, 0), Vector3(0.89, 0.98, 0), Vector3(-0.72, 0.35, 0), Vector3(-0.08, 0.10, 0), Vector3(0.72, 0.42, 0)]
	for i in list.size(): var g := NibbleShops.picture(NibbleFun.mesh("fr_" + String(list[i][0])), true); r.add_child(g); g.transform = Transform3D(Basis(Vector3.UP, 0.35 if i in [5, 9, 10, 11, 12] else 0.0).scaled(Vector3.ONE * float(list[i][1])), at[i] + Vector3(0, 0, -0.75))
	await ticks(10); await snap("props", in_(r, 0.0, 0.95, 1.05), in_(r, 0.0, -0.75, 0.95), 62.0, 14, true)


## The front of somebody, from so far away and a little to the side.
func face(name_: String, who: Human, far := 2.0, aside := 0.7, up := 0.3, look := 1.35, fov := 45.0, settle := 3, bare := true) -> void:
	var p := who.global_position; var f := who.facing(); await snap(name_, p + f * far + f.cross(Vector3.UP) * aside + Vector3.UP * (look + up), p + Vector3.UP * look, fov, settle, bare)


## What comes to the lawn, and the counter from above.
func pic_cactus() -> void:
	hour(hours()[0]); var r := room("otto"); await go_in(r, h, 0.0, 3.0); h.puppet = { "move": Vector3.ZERO }; h.put(in_(r, 0.8, 3.0), r.global_rotation.y); var g := MeshInstance3D.new(); g.mesh = NibbleFun.mesh("loose_cactus"); main.world.add_child(g); g.global_transform = r.global_transform * Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.05, 0.02, 2.9)); await ticks(10)
	await snap("cactus", in_(r, 0.25, 5.0, 1.0), in_(r, 0.25, 2.9, 0.75), 45.0, 14, true); await snap("counter_otto", in_(r, -0.2, -4.6, 2.5), in_(r, -0.2, -5.6, 1.0), 70.0, 14, true)


func pic_sour() -> void:
	hour(hours()[0]); var o: RoleSour = role("otto"); var b := await two(); var r := await meet("otto", h, -0.35); b.put(in_(r, 1.05, -1.60), r.global_rotation.y + PI); await ticks(20)
	await push(h); await push(b); await ticks(74); await snap("sour_1_drop", in_(r, -1.25, -0.9, 1.65), in_(r, 0.45, -2.6, 1.25), 55.0, 1, true); await until(func() -> bool: return o.left[0][0] > 0.0 and o.left[1][0] > 0.0, 200); await ticks(50); await face("sour_2_tongue", h, 1.5, 0.55, 0.05, 1.45)
	await push(h); await ticks(260); await push(h); await ticks(260); await snap("sour_3_meter", in_(r, -0.55, -3.9, 1.75), in_(r, 0.12, -5.5, 1.50), 45.0, 6, true); h.put(in_(r, 0.0, 4.4), r.global_rotation.y + 0.9); await ticks(20); h.puppet["jump"] = 2; await ticks(62); await snap("sour_4_jump", in_(r, -3.4, 7.4, 1.6), h.global_position + Vector3.UP * 0.2, 60.0, 1, true); h.puppet["jump"] = 0; await one()


## Every trick a little after it has happened.
func pic_hat() -> void:
	hour(hours()[0]); var o: RoleHat = role("ciaran"); var r := await meet("ciaran", h, 0.5); var was: String = Save.state.outfit.hat; await step(h, r, 0.35, -1.35)
	for q: Array in [["doves", 80], ["silk", 215], ["hats", 150], ["soap", 170], ["rabbit", 40], ["three", 30], ["you", 14], ["fish", 20]]:
		h.put(in_(r, 0.45, -1.3), r.global_rotation.y + PI); await ticks(5); await trick(q[0], h); await ticks(q[1]); await snap("hat_" + String(q[0]), in_(r, 1.5, 1.9, 1.9), in_(r, -0.15, -2.6, 1.35), 58.0, 1, true); await snap("hat_%s_game" % q[0])
	Save.state.outfit.hat = was


func pic_robot() -> void:
	hour(hours()[0]); var o: RoleRobot = role("ottobot"); var r := await meet("ottobot", h, 0.5); o._turn = 0; if arg("--short", "") != "": await _charged(r, o); return
	await push(h); await ticks(120); await snap("robot_dance", in_(r, 0.6, 3.4, 2.1), in_(r, -0.3, -1.8, 0.95), 62.0, 1, true); h.puppet["jump"] = 2; await ticks(44); await snap("robot_jump", in_(r, 0.6, 2.6, 1.6), in_(r, -0.3, -1.8, 1.05), 62.0, 1, true); h.puppet["jump"] = 0; await ticks(100); await snap("robot_game"); await until(func() -> bool: return not o.going(), 2400); await _charged(r, o)
func _charged(r: NibbleShops.Room, o: RoleRobot) -> void:
	await step(h, r, -0.1, -1.4); h.put(in_(r, -0.1, -1.4), r.global_rotation.y + PI * 0.5); o._turn = 1; await push(h); await ticks(190); await snap("robot_charge", in_(r, -2.3, -0.2, 1.6), in_(r, -0.45, -1.7, 0.80), 55.0, 1, true); await until(func() -> bool: return o.charged[0] > 0.0, 500); await ticks(60); await face("robot_glow", h, 2.2, 0.6, 0.2, 0.95, 55.0)
	o.gone(0); var k: FriendKeeper = friends().keepers.ottobot; var near := car_at(k.global_position)
	near.hurt(0.7, near.global_transform * Vector3(0.7, 0.6, 1.9), near.global_basis.z, null, 0.8); near.hurt(0.2, near.global_transform * Vector3(0.9, 0.7, 0.2), near.global_basis.x, null, 0.5); await ticks(30); await push(h); for i in 4: await ticks(118 if i == 0 else 96); await seen("robot_mend_%d" % i)
func pic_barber() -> void:
	hour(hours()[0]); var o: RoleBarber = role("roland"); var r := await meet("roland", h, -0.4); o._bag.assign(["hair_rooster", "hair_tower", "", "hair_clown", "hair_bowl", "hair_hedge", "hair_one"]); await push(h); await ticks(40); await snap("barber_0", in_(r, 1.6, 1.4, 1.9), in_(r, -0.9, -1.6, 0.9), 60.0, 1, true); await until(func() -> bool: return o.sits(h) >= 0, 300)
	for i in 3: await ticks(170); await seen("barber_cut_%d" % i)
	for i in 4: await until(func() -> bool: return o._under[0].done, 900); await ticks(70); await seen("barber_done_%d" % i); await until(func() -> bool: return o._under[0].has("rest"), 900); await push(h); await ticks(30)
	h.puppet["jump"] = 2; await ticks(5); h.puppet["jump"] = 0


func pic_bread() -> void:
	hour(hours()[0]); var o: RoleBread = role("turtle"); var r := await meet("turtle", h, 0.25); await push(h); await ticks(260); await snap("bread_0_nap", in_(r, 0.5, 1.2, 1.7), in_(r, -0.9, -2.6, 1.1), 55.0, 1, true); await until(func() -> bool: return o._basket.size() == 1, 900); await ticks(90); h.put(in_(r, 0.4, 3.4), r.global_rotation.y); await ticks(60); await snap("bread_1_basket"); await snap("bread_2_back", h.global_position - h.facing() * 2.4 + Vector3.UP * 1.7 + h.facing().cross(Vector3.UP) * 0.8, h.global_position + Vector3.UP * 1.1, 50.0, 1, true)
	var c := car_at(friends().rooms.dax.global_position); await behind_wheel(h, c); await ticks(100); await snap("bread_3_roof"); var goal: NibbleShops.Room = friends().rooms.dax; c.global_position = goal.global_transform * Vector3(0.0, 0.3, 6.5); c.rotation.y = goal.global_rotation.y + PI * 0.5; await until(func() -> bool: return not o.left.has("dax"), 100); await ticks(64); await snap("bread_4_throw", goal.global_transform * Vector3(3.2, 2.2, 5.2), goal.global_transform * Vector3(0.0, 1.0, 0.5), 70.0, 1, true); await ticks(110); await snap("bread_5_thanks", goal.global_transform * Vector3(0.6, 1.6, 1.9), goal.global_transform * Vector3(0.7, 1.0, -1.4), 55.0, 1, true); o._over("")
func pic_bowling() -> void:
	hour(hours()[0]); var o: RoleBowling = role("dax"); var r := await meet("dax", h, -0.3); o.top = [[420, 0], [310, 1], [120, 0]]; o._paint(); await snap("bowl_0_board", in_(r, 0.0, 1.0, 1.6), in_(r, -0.5, -2.4, 1.6), 65.0, 14, true); await push(h); await ticks(80); await snap("bowl_1_ready"); var c := car_at(r.global_position); await behind_wheel(h, c); h.puppet = { "drive": Vector2(0, -1) }; await until(func() -> bool: return o.run_, 300)
	for i in 6: await ticks(150); await seen("bowl_2_drive_%d" % i)
	h.puppet = { "move": Vector3.ZERO }


## The map with their faces, near and wide, and a coin on its way.
func pic_map() -> void:
	hour(hours()[0]); afresh(); friends().stamp("roland", h); await ticks(10); var r := room("roland"); await go_in(r, h, 0.0, 3.2); main.camera.yaw = r.global_rotation.y; for i in 3: main.ui.minimaps[0].mode = i; await ticks(30); await seen("map_%d" % i)
	main.ui.minimaps[0].mode = 0; r = await meet("otto", h, -0.4); await push(h); await ticks(240); await seen("coin_0"); await snap("coin_1", in_(r, -2.0, 0.6, 1.9), in_(r, 0.0, -1.8, 1.7), 60.0, 1, true)
	b_told(); await until(func() -> bool: return not role("otto").going(), 1800); h.put(in_(room("dax"), 6.0, 5.0), 0.0); await ticks(320); await seen("told")
func b_told() -> void: friends()._told.clear()
func pic_visit() -> void:
	var v: FriendVisitors = main.world.get_node("FriendVisitors")
	for t: String in hours():
		hour(t); for k in v.visitors: var f := k.global_position + k.facing() * 1.9; h.put(f + Vector3.UP * 0.2, k.yaw + PI); h.puppet = { "move": Vector3.ZERO }; main.camera.yaw = k.yaw; await ticks(100); await seen("visit_%s_%s_0" % [k.id, t]); await push(h); await ticks(60); await snap("visit_%s_%s_1" % [k.id, t], k.global_position + k.facing().rotated(Vector3.UP, 0.7) * 2.4 + Vector3.UP * 1.3, k.global_position + Vector3.UP * 0.9, 50.0, 1, true)
