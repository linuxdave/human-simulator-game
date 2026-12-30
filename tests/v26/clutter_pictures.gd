extends "res://tests/v26/clutter.gd"
## Takes pictures of things being knocked over, four of each: just before, at the hit, a moment later, and when it lies there. With a window, once:
##   Godot --windowed --resolution 1600x900 --path . res://tests/v26/clutter_pictures.tscn -- --test-save --into /somewhere/ [--only bin,cafe] [--quality ultra]
var into := "user://"
const HOURS := { "day": 12.5, "dusk": 19.4, "night": 23.0 }


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if not a.has("--test-save"): print("Run with --test-save, so that the real save is left alone."); get_tree().quit(2); return
	if a.has("--into"): into = a[a.find("--into") + 1]
	_wipe(); Save.state = Save.fresh(); Save.state.settings.mood = "morning"; Save.state.settings.snow = "off"; if a.has("--quality"): Save.state.settings.quality = a[a.find("--quality") + 1]
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; Quality.hold = true; main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame
	while not main.ready_to_play: await get_tree().process_frame
	h = main.human; main.play(); main.camera._blend = 1.0; main.ui.visible = false; await ticks(30); var only := a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray()
	for m: Dictionary in get_method_list(): if String(m.name).begins_with("pic_") and (only.is_empty() or only.has(String(m.name).trim_prefix("pic_"))): print("PICTURE ", m.name); notes = ""; await call(m.name); print(notes)
	_wipe(); OS.kill(OS.get_process_id())


func hour(q: String) -> void: main.world.mood.current = "hour"; Save.state.settings.mood = "hour"; for i in 2: main.world.mood.show_hour(HOURS[q], true)
## From there to there; without them the camera is the game's own. Meanwhile the world stands still.
func snap(name_: String, from := Vector3.INF, to := Vector3.ZERO, fov := 65.0, settle := 5) -> void:
	get_tree().paused = true
	if from != Vector3.INF: main.camera.view({ "from": from, "to": to, "fov": fov }); main.camera._blend = 1.0; main.camera.cam.fov = fov; main.camera.cam.look_at_from_position(from, to)
	for i in settle: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(into + name_ + ".jpg", 0.9)
	if from != Vector3.INF: main.camera.view({}); main.camera._blend = 1.0
	get_tree().paused = false


## Drives at a thing and takes four pictures, from behind the wheel or from the side: before, 0.12 s, 0.45 s and 2.5 s after the hit.
func series(name_: String, kind: String, side: bool, nth := 0, long := 16.0, beyond := 6.0, wants := Callable()) -> void:
	quiet(); var c := await car(h); var up := []; var tight := false
	for q: Array in [[long, beyond], [long, 2.0], [10.0, 4.0], [10.0, 0.0], [7.0, 2.0], [7.0, 0.0], [5.0, 0.0], [12.0, 0.0, true], [8.0, 0.0, true], [5.0, 0.0, true]]: up = run_ups(kind, q[0], nth + 1, q[1], wants, q.size() > 2); if up.size() > nth: long = q[0]; tight = q.size() > 2; break
	if up.is_empty(): print("nobody can get at ", kind); return
	var u: Array = up[mini(nth, up.size() - 1)]; var th: DressCells.Thing = u[0]; var t: Transform3D = u[1]; set_down(c, t); if long < 15.0: c.speed = 9.0; c.velocity = -t.basis.z * 9.0
	main.camera.yaw = t.basis.get_euler().y + PI; main.camera.pitch = -0.16; await ticks(12); var x := t.basis.x; var z := t.basis.z; var best := x
	if side: var space := main.get_world_3d().direct_space_state; for q: Vector3 in [x, -x]: if space.intersect_ray(PhysicsRayQueryParameters3D.create(th.mid + Vector3.UP * 0.8, th.mid + q * 6.6 + Vector3.UP * 1.4 - z * 1.5, 1)).is_empty(): best = q; break
	var from := th.mid + best * 6.2 + Vector3.UP * 1.25 - z * 1.8 if side else Vector3.INF; var to := th.mid - z * 1.4 + Vector3.UP * 0.35; h.puppet = { "drive": Vector2(0, -1) }
	if side and tight: from = Vector3(th.mid.x, th.at.origin.y + 2.5, th.mid.z) + best * 4.4 + z * 4.6; to = th.mid - z * 0.6		# with a wall behind it one looks over the car's shoulder
	var there := await until(func() -> bool: return (c.global_position - th.mid).dot(z) < 4.2, 700); print("  %s: %s, from %.0f m%s; %.1f m away at %.1f m/s, driver %s, state %d" % [name_, "there" if there else "NOT THERE", long, " rough" if tight else "", (c.global_position - th.mid).dot(z), c.speed, c.driver == h, h.state]); await snap(name_ + "_1", from, to)
	await until(func() -> bool: return fallen(th) != null and fallen(th).touched, 200); await ticks(10); await snap(name_ + "_2", from, to); await ticks(34); await snap(name_ + "_3", from, to); h.puppet = { "drive": Vector2(0, 0) , "flop": 1 }; await ticks(240); await snap(name_ + "_4", from, to)
	h.puppet = { "drive": Vector2.ZERO }; rum().whole(); await ticks(10)


## All four from the side and from behind the car, by day and by night.
func pic_bin() -> void: hour("day"); await series("bin_side_day", "town/paris_trashcan_01a_1", true); await series("bin_back_day", "town/paris_trashcan_01a_1", false, 1)
## A real café: several tables side by side, in a street.
func row(th: DressCells.Thing) -> bool: return cells().around(th.mid, 5.0).filter(func(o: DressCells.Thing) -> bool: return o.kind.begins_with("cafe_")).size() >= 3 and MuseCityConfig.shore(th.mid) > 30.0
func pic_cafe() -> void: hour("day"); for k: String in ["cafe_a", "cafe_b", "cafe_c"]: await series("%s_side_day" % k, k, true, 0, 14.0, 5.0, row); await series("%s_back_day" % k, k, false, 1, 14.0, 5.0, row)
func pic_night() -> void: hour("night"); await series("cafe_side_night", "cafe_b", true, 0, 14.0, 5.0, row); await series("cafe_back_night", "cafe_c", false, 0, 14.0, 5.0, row); await series("bin_back_night", "town/paris_trashcan_01a_1", false, 3)
func pic_dusk() -> void: hour("dusk"); await series("bin_side_dusk", "town/paris_trashcan_01a_1", true, 4)
func pic_cones() -> void: hour("day"); await series("cones_side_day", "cones", true)
func pic_crates() -> void: hour("day"); await series("crates_side_day", "crates_b", true)
func pic_fruit() -> void: hour("day"); await series("fruit_side_day", "show_fruit", true)
func pic_pizza() -> void: hour("day"); await series("pizza_side_day", "pizza_tower", true)
func pic_umbrella() -> void: hour("day"); await series("umbrella_side_day", "cafe_umbrella", true)
func pic_bags() -> void: hour("day"); await series("bags_side_day", "bags_b", true)
func pic_bench() -> void: hour("day"); await series("bench_side_day", "bench_long", true)
func pic_sign() -> void: hour("day"); await series("sign_side_day", "sign_post", true)
func pic_wheelies() -> void: hour("day"); await series("wheelies_side_day", "wheelie_pair", true)
func pic_post() -> void: hour("day"); await series("post_side_day", "post_b", true); await series("post_back_day", "post_a", false, 1)
func pic_piano() -> void: hour("day"); await series("piano_side_day", "show_music", true)
func pic_market() -> void: hour("day"); for k: String in ["stall_bread", "stall_flowers", "stall_fish", "stall_cheese", "stall_odds"]: await series(k + "_side_day", k, true)
func pic_carts() -> void: hour("day"); for k: String in ["cart_ice", "cart_dogs", "cart_juice"]: await series(k + "_side_day", k, true)
func pic_carts_back() -> void: hour("day"); await series("cart_ice_back_day", "cart_ice", false, 1); hour("night"); await series("cart_pretzel_side_night", "cart_pretzel", true)
func pic_odd() -> void: hour("day"); for k: String in ["bales", "cheese_wheels", "lean_gas", "lean_diner", "show_fish", "easels", "busker", "show_bikes", "coffee_van"]: await series(k + "_side_day", k, true)
func pic_water() -> void:
	hour("day"); await series("water_side_day", "hydrant_a", true, 1)
	var up := run_ups("hydrant_a", 12.0, 2); if up.is_empty(): return
	var th: DressCells.Thing = up[0][0]; var z := (up[0][1] as Transform3D).basis.z; if h.city_car: h.city_car.detach(h); await ticks(10)
	h.put(th.mid + z * 7.0); h.puppet = { "move": Vector3.ZERO }; await ticks(10); rum().blast(th.mid + z * 0.8 + Vector3.UP * 0.2, 3.0, 9.0, h); await ticks(70); h.put(th.mid + Vector3(0.15, 0.4, 0.1)); await ticks(130); for q: Array in [["a", 7.5, 2.2], ["b", 3.2, 1.5]]: await snap("water_lift_" + String(q[0]), th.mid + z * float(q[1]) + Vector3.UP * float(q[2]), th.mid + Vector3.UP * 2.4)
	hour("night"); await ticks(30); await snap("water_lift_night", th.mid + z * 7.5 + Vector3.UP * 2.2, th.mid + Vector3.UP * 2.4); hour("day"); rum().whole()
## Who lives in a bin: each of them a moment after it has come out, and a little later.
func pic_guests() -> void:
	hour("day"); quiet(); if h.city_car: h.city_car.detach(h); await ticks(10)
	var up := run_ups("town/paris_trashcan_01a_1", 13.0, 3, 5.0); if up.is_empty(): up = run_ups("town/paris_trashcan_01a_1", 13.0)
	var th: DressCells.Thing = up[-1][0]; var t: Transform3D = up[-1][1]; var z := t.basis.z; h.put(th.mid + z * 5.0 + Vector3.UP * 0.1); h.puppet = { "move": Vector3.ZERO }; await ticks(20)
	for k: String in RumbleFolk.GUESTS:
		var g := rum().folk.come_out(k, th.mid + Vector3.UP * 0.6, z * 0.8 + t.basis.x * 0.6, h); await ticks(26); if is_instance_valid(g): await snap("guest_%s_1" % k, g.global_position + z * 2.0 + Vector3.UP * 0.4, g.global_position + Vector3.UP * 0.15, 32.0)
		await ticks(90); if is_instance_valid(g): await snap("guest_%s_2" % k, g.global_position + Vector3(sin(g.yaw + 0.5), 0.35, cos(g.yaw + 0.5)) * 1.9, g.global_position + Vector3.UP * 0.15, 32.0)
		rum().folk.everybody_home()
## What came out of it, from close by.
func pic_heap() -> void: await heap("day"); await heap("night")
func heap(q: String) -> void:
	hour(q); quiet(); if h.city_car: h.city_car.detach(h); await ticks(10)
	var up := run_ups("town/paris_trashcan_01a_1", 13.0, 2, 5.0); if up.is_empty(): up = run_ups("town/paris_trashcan_01a_1", 13.0)
	var th: DressCells.Thing = up[-1][0]; var z := (up[-1][1] as Transform3D).basis.z; h.put(th.mid + z * 6.0 + Vector3.UP * 0.1); h.puppet = { "move": Vector3.ZERO }; await ticks(20); rum().blast(th.mid + z * 0.7, 2.0, 4.0, h); await ticks(300); await snap("heap_" + q, th.mid + z * 3.4 + Vector3.UP * 1.5, th.mid - z * 0.9 - Vector3.UP * 0.4, 50.0)
	var lid: RumbleBit = fallen(th).bits[1]; await snap("lid_" + q, lid.global_position + z * 2.6 + Vector3.UP * 1.4, lid.global_position, 40.0); var g: Array = main.muse_city.fun.loose.guests; if g.size() and is_instance_valid(g[-1]): await snap("prize_" + q, g[-1].global_position + z * 2.6 + Vector3.UP * 1.4, g[-1].global_position, 40.0)
	for i in 6: var b := rum().spill(RumbleParts.kind("dump").parts[i * 3], Transform3D(Basis(), th.mid + z * 2.0 + Vector3(0.5 * i - 1.2, 0.2, 0.0)), Vector3.ZERO)
	await ticks(120); await snap("dump_" + q, th.mid + z * 5.2 + Vector3.UP * 1.3, th.mid + z * 2.0 - Vector3.UP * 0.4, 42.0)
