extends "res://tests/v26/crash.gd"
## Takes pictures of dents, smoke, bursts and of those who fly out of it, for whoever wants to look at them. With a window, once:
##   Godot --windowed --resolution 1600x900 --path . res://tests/v26/crash_pictures.tscn -- --test-save --into /somewhere/ [--only up,flight] [--quality ultra] [--hour night]
var into := "user://"
const HOURS := { "day": 12.5, "dusk": 19.4, "night": 23.0 }


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if not a.has("--test-save"): print("Run with --test-save, so that the real save is left alone."); get_tree().quit(2); return
	if a.has("--into"): into = a[a.find("--into") + 1]
	_wipe(); Save.state = Save.fresh(); Save.state.settings.mood = "morning"; Save.state.settings.snow = "off"; if a.has("--quality"): Save.state.settings.quality = a[a.find("--quality") + 1]
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; Quality.hold = true; main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame
	while not main.ready_to_play: await get_tree().process_frame
	h = main.human; main.play(); main.camera._blend = 1.0; main.ui.visible = false; await ticks(30); hour(a[a.find("--hour") + 1] if a.has("--hour") else "day"); var only := a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray()
	for m: Dictionary in get_method_list(): if String(m.name).begins_with("pic_") and (only.is_empty() or only.has(String(m.name).trim_prefix("pic_"))): print("PICTURE ", m.name); await call(m.name)
	_wipe(); OS.kill(OS.get_process_id())


func hour(q: String) -> void: main.world.mood.current = "hour"; Save.state.settings.mood = "hour"; for i in 2: main.world.mood.show_hour(HOURS[q], true)
func blind(on_: bool) -> void: RenderingServer.render_loop_enabled = not on_
func pass_(n: int) -> void: blind(true); await ticks(n); blind(false)
## From there to there; without them the camera is the game's own.
func look(from := Vector3.INF, to := Vector3.ZERO, fov := 60.0) -> void:
	if from != Vector3.INF: main.camera.view({ "from": from, "to": to, "fov": fov }); main.camera._blend = 1.0; main.camera.cam.fov = fov; main.camera.cam.look_at_from_position(from, to)
	else: main.camera.view({}); main.camera._blend = 1.0
## The picture as it is just now; while time stands still, so that several of them come out sharp.
func shoot(name_: String, settle := 8) -> void:
	get_tree().paused = true; for i in settle: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(into + name_ + ".jpg", 0.92); get_tree().paused = false


## Getting up, from close by: from the back and from the front.
func pic_up() -> void:
	quiet(); for q: Array in [["back", -PI / 2.0], ["front", PI / 2.0]]:
		h.puppet = { "move": Vector3.ZERO }; h.put(on(40.0).origin + Vector3.UP * 0.1, 0.0); await pass_(30); h.thrown(Vector3(0, 1.0, 0)); var f := h.flight; f.global_transform = Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, q[1]), on(40.0).origin + Vector3.UP * 0.35); f.linear_velocity = Vector3.ZERO; f.angular_velocity = Vector3.ZERO; f.reset_physics_interpolation(); h.rig.limp_again()
		await pass_(150); var at := h.global_position; look(at + Vector3(2.6, 1.25, 1.5), at + Vector3(0, 0.45, 0.1), 45.0); await shoot("up_%s_0" % q[0]); blind(true); await until(func() -> bool: return f.stage == ThrownClear.RISE, 600); blind(false)
		for k in 9: await until(func() -> bool: return not is_instance_valid(f) or f._u >= 0.08 + k * 0.112 or not h.out(), 600); await shoot("up_%s_%d" % [q[0], k + 1], 3)
		look(); await pass_(60)


## Out of a car and through the air, from the side and as the player sees it.
func pic_flight() -> void:
	quiet(); for q: String in ["side", "own"]:
		var c := await car(h, on(30.0)); await pass_(60); var v := c._front() * 7.0 + Vector3.UP * 14.0; h.thrown(v); var f := h.flight; var side := way_.basis.x
		for k in 10:
			if k: await ticks(26)
			if q == "side": look(on(38.0, 15.0, 4.5).origin, on(38.0, 0.0, 3.6).origin, 62.0)
			await shoot("flight_%s_%d" % [q, k], 3)
		look(); await until(func() -> bool: return not h.out(), 1000); c.queue_free()


## Close to somebody who lies there with stars round the head, by day and by night, and in the water.
func pic_lie() -> void:
	quiet(); for q: String in ["day", "night"]:
		hour(q); h.puppet = { "move": Vector3.ZERO }; h.put(on(40.0).origin + Vector3.UP * 0.1, 0.0); await pass_(30); h.thrown(Vector3(0, 1.0, 0)); var f := h.flight; f.global_transform = Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, -PI / 2.0), on(40.0).origin + Vector3.UP * 0.35); f.linear_velocity = Vector3.ZERO; f.angular_velocity = Vector3.ZERO; f.reset_physics_interpolation(); h.rig.limp_again()
		await until(func() -> bool: return f.stage == ThrownClear.LIE and f.t > 0.8, 600); var head: Vector3 = h.rig._drawn * h.rig.pose[h.rig.b.head] * Vector3(0, 0.19, 0); look(head + Vector3(0.4, 1.15, 1.25), head + Vector3(0, 0.16, 0), 45.0); await shoot("lie_%s_a" % q)
		for n in get_tree().root.find_children("*", "Dazed", true, false): var b: Vector3 = n.global_transform * n._bird.get_instance_transform(0).origin; look(b + Vector3(0.45, 0.25, 0.35), b, 45.0); await shoot("lie_%s_bird" % q)
		look(); await ticks(20); await shoot("lie_%s_own" % q); await until(func() -> bool: return not h.out(), 1000)
	hour("day")


## Every make as it looks after a few blows, and at last.
func pic_dents() -> void:
	quiet(); var kerb := main.muse_city.traffic.kerb; var makes := range(7)
	for make: int in makes:
		var i := -1; for k in kerb.spaces.size(): if kerb.spaces[k].kind[0] == make and kerb.spaces[k].car == null: i = k; break
		if i < 0: print("no ", MuseCars.NAMES[make]); continue
		var c := kerb.take(i); set_down(c, on(40.0)); h.puppet = { "move": Vector3.ZERO }; h.put(on(60.0).origin + Vector3.UP * 0.1); await pass_(20); var f := c._front(); var x := c.global_basis.x; var nose := c.global_position + f * 2.0 + Vector3.UP * 0.5
		for q: Array in [[0.27, nose + x * 0.1, -f, 0.95], [0.10, c.global_position + x * 0.9 + Vector3.UP * 0.5 - f * 0.1, -x, 0.5], [0.27, nose - x * 0.5, (-f + x * 0.2).normalized(), 0.36], [0.27, c.global_position - f * 2.1 + Vector3.UP * 0.5, f, 0.7]]:
			c.hurt(q[0], q[1], q[2], null, q[3]); await pass_(40); if c.harm < 0.34 or c.harm > 0.6: var at := c.global_position; look(at + f * 4.3 + x * 3.1 + Vector3.UP * 1.9, at + Vector3.UP * 0.55 + f * 0.4, 42.0); await shoot("dents_%s_%02d" % [MuseCars.NAMES[make], roundi(c.harm * 100.0)])
		gone(c); await pass_(4)


## The kettle and the burst, picture by picture.
func pic_burst() -> void:
	quiet(); var c := await car(h, on(40.0), OS.get_environment("NTH").to_int()); await pass_(60); c.hurt(1.0, c.global_position + c._front() * 2.0 + Vector3.UP * 0.5, -c._front(), h); var at := c.global_position; var x := c.global_basis.x; var f := c._front(); await pass_(200); look(at + f * 6.5 + x * 8.5 + Vector3.UP * 3.2, at + Vector3.UP * 1.6, 60.0); await shoot("burst_0", 3); await until(func() -> bool: return c.wounds.stage == MuseCarHarm.WRECK, 400); var k := 1
	for n: int in [3, 9, 12, 16, 24, 40, 60, 90, 120, 160, 240]: await ticks(n); await shoot("burst_%d" % k, 3); k += 1
	look(); gone(c); await pass_(60)


## Into a helicopter, how one sits in it, and out again.
func pic_seat() -> void:
	quiet(); var c := heli(0); var b := c.global_basis; h.puppet = { "move": Vector3.ZERO }; h.put(c.global_transform * Vector3(-2.6, 0.5, -1.0), 0.0); await pass_(60); var at := c.global_position; var see := func() -> void: look(at - b.x * 4.6 - b.z * 4.2 + Vector3.UP * 2.3, at + Vector3.UP * 1.25 - b.z * 0.5, 48.0)
	c.use(h); var k := 0; for n: int in [8, 16, 18, 26, 90]: await ticks(n); see.call(); await shoot("seat_%d" % k, 3); k += 1
	look(); await shoot("seat_%d" % k); k += 1; c.release_actor(h); for n: int in [6, 16, 20, 30]: await ticks(n); see.call(); await shoot("seat_%d" % k, 3); k += 1
	look(); await shoot("seat_%d" % k); h.puppet = {}


## A helicopter that flies into a tower at full speed, and what comes of it.
func pic_heli() -> void:
	quiet(); var c := heli(1); await aboard(h, c); var t := tower(); var f := -t.basis.z; var x := t.basis.x; await up(c, t.origin, f * 36.0); h.puppet = { "move": f }; await ticks(20); var hit := t.origin + f * 40.0; var k := 0
	var see := func(back := 13.0, high := 3.0) -> void: var at: Vector3 = c.global_position if c.phase != Phase.CRASHED else c.wreck.global_position; look(at + x * back - f * back * 0.62 + Vector3.UP * high, at + Vector3.UP * 1.2, 58.0)
	see.call(); await shoot("heli_%d" % k); k += 1; await until(func() -> bool: return c.phase == Phase.FALLING, 300)
	for n: int in [3, 14, 40, 90, 150]: await ticks(n); if c.phase == Phase.FALLING: see.call(); await shoot("heli_%d" % k, 3); k += 1
	blind(true); await until(func() -> bool: return c.phase == Phase.CRASHED, 2400); blind(false)
	for n: int in [4, 20, 40, 60, 20, 40, 120]: await ticks(n); see.call(16.0, 5.0); await shoot("heli_%d" % k, 3); k += 1
	look(); await shoot("heli_%d" % k); await until(func() -> bool: return not h.out(), 1600); await pass_(700); see.call(9.0, 3.0); await shoot("heli_wreck"); c.respawn(); h.puppet = {}; look()


## A hard landing on a street, from close by; and what the pilot sees of it all.
func pic_heli_ground() -> void:
	quiet(); var c := heli(0); await aboard(h, c); var f := -way_.basis.z; var x := way_.basis.x
	for v: Array in [["hard", 13.0, 8.0], ["burst", 37.0, 13.0]]:
		c.mend(); await up(c, on(4.0).origin + Vector3.UP * 14.0, f * v[1] + Vector3.DOWN * v[2]); h.puppet = { "move": f * (0.35 if v[0] == "hard" else 1.0), "flop": 1 }; await until(func() -> bool: return c.harm > 0.0, 500); h.puppet = { "move": Vector3.ZERO }; var k := 0
		for n: int in [2, 10, 16, 30, 50, 60, 60, 60]:
			await ticks(n); var at: Vector3 = c.global_position if c.phase != Phase.CRASHED else c.wreck.global_position; if k % 2 == 0: look(at + x * 7.0 + f * 9.0 + Vector3.UP * 3.0, at + Vector3.UP * 1.3, 60.0)
			else: look()
			await shoot("ground_%s_%d" % [v[0], k], 4); k += 1
		look(); await until(func() -> bool: return not h.out(), 1500); c.respawn(); await ticks(30); await aboard(h, c)
	c.respawn(); h.puppet = {}


## A tree in the street that somebody drives into: it shakes, and leaves come down. And a lamp, which only rings.
func pic_tree() -> void:
	quiet(); var c := await car(h, on(20.0))
	for what: String in ["tree", "lamp"]:
		var from := beside(what, 11.0); if from == Transform3D(): print("PICTURE none for ", what); continue
		c.mend(); set_down(c, from); await ticks(4); var f := -from.basis.z; var at := from.origin + f * 11.0; h.puppet = { "drive": Vector2(0, -1) }; look(at + from.basis.x * 7.5 - f * 3.5 + Vector3.UP * 2.4, at + Vector3.UP * 2.6, 62.0); await until(func() -> bool: return c.harm > 0.0, 500); h.puppet = { "drive": Vector2.ZERO }
		print("PICTURE at ", at, " shaken ", MuseBurst.shaken, " rung ", MuseBurst.rung)
		var k := 0; for n: int in [6, 14, 24, 40, 60, 90]: await ticks(n); await shoot("%s_%d" % [what, k], 4); k += 1
	look(); h.puppet = {}


## The stages one can see coming: it steams, it smokes, it whistles and burns.
func pic_stages() -> void:
	quiet(); var c := await car(h, on(40.0), OS.get_environment("NTH").to_int()); await pass_(30); h.puppet = { "drive": Vector2(0, -0.001) }; var f := c._front(); var x := c.global_basis.x; var at := c.global_position
	for q: Array in [["0", 0.24, 0.0], ["1", 0.26, 0.8], ["2", 0.26, -0.7], ["3", 0.30, 0.2]]:
		c.hurt(q[1], at + f * 2.0 + x * q[2] + Vector3.UP * 0.5, -f, h); look(at + f * 5.6 - x * 3.4 + Vector3.UP * 2.0, at + Vector3.UP * 1.0, 55.0); await ticks(230 if q[0] != "3" else 110); await shoot("stage_%s" % q[0], 4)
		if q[0] == "3": look(at + f * 3.6 - x * 1.6 + Vector3.UP * 1.7, at + f * 1.2 + Vector3.UP * 1.0, 50.0); await ticks(20); await shoot("stage_4", 4)
	await until(func() -> bool: return not h.out() and c.harm >= 1.0 and c.wounds.stage == MuseCarHarm.WRECK, 900); await pass_(700); look(); gone(c); await pass_(60)


## Two of them in one car on a split screen: into the wall, up into the air, down, stars, and up again. The game's own cameras.
func pic_two() -> void:
	quiet(); await second(); var g := main.duo.guest; var c := await car(h, on(24.0)); await get_in(g, c); var b := wall(on(58.0)); c.harm = 0.8; h.puppet = { "drive": Vector2(0, -1) }; await until(func() -> bool: return c.harm >= 1.0, 700); h.puppet = { "drive": Vector2.ZERO }; await ticks(20); await shoot("two_0", 4); await until(func() -> bool: return h.out() or g.out(), 600); var k := 1
	for n: int in [8, 30, 50, 60, 60, 60, 60, 60, 60, 60, 60]: await ticks(n); await shoot("two_%d" % k, 4); k += 1
	b.queue_free(); await until(func() -> bool: return not h.out() and not g.out(), 900); h.puppet = {}; gone(c); await alone()


## Whoever drives a car of the traffic gets out before it bursts.
func pic_driver() -> void:
	quiet(); var tr := main.muse_city.traffic; var folk := main.muse_city.people; h.puppet = { "move": Vector3.ZERO }; h.put(on(60.0).origin + Vector3.UP * 0.1); folk.process_mode = Node.PROCESS_MODE_INHERIT; blind(true); await until(func() -> bool: return folk.on, 120 * 30); Town.hush(tr, false); await ticks(200)
	var c: MuseRoadCar = null; for x: MuseRoadCar in tr.cars: if x.ai and x.lane and folk.room(x.global_transform * Vector3(-2.0, 0, -4.0)) and (c == null or x.global_position.distance_to(h.global_position) < c.global_position.distance_to(h.global_position)): c = x
	c.hurt(1.0, c.global_position + c._front() * 2.0, -c._front(), h); await ticks(90); blind(false); var at := c.global_transform; look(at * Vector3(-6.2, 2.3, 3.6), at * Vector3(-1.6, 0.9, 0.0), 58.0)
	for k in 12: await shoot("driver_%d" % k, 3); await ticks(9 if k < 5 else 34)
	look(); await pass_(600); folk.process_mode = Node.PROCESS_MODE_DISABLED; Town.hush(tr)
