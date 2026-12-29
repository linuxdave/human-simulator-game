extends Node
## Photographs V25 in the real game, for whoever wants to see it before they play it.
##   Godot --windowed --path . res://tests/v25/pictures.tscn -- --test-save <prefix> <w> <h> <high|ultra> [names…]
## Every picture is taken through the camera the player has, or one put up beside them. Nothing is painted over.

var main: Main
var h: Human
var u: Unplace
var out := ""
func at(x: float, z: float, up := 0.1) -> Vector3: return Unplace.AT + u.scenery.land.at(x, z, up)
func inside(x: float, y: float, z: float) -> Vector3: return Unplace.AT + Vector3(x, y, z)
func ground(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, main.world.terrain.height_at(x, z) + up, z)


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args()).filter(func(s: String) -> bool: return not s.begins_with("--")); out = a[0]; get_window().size = Vector2i(int(a[1]), int(a[2])); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	Save.reset(); for k: Array in [["quality", a[3]], ["snow", "off"], ["mood", "morning"]]: Save.state.settings[k[0]] = k[1]
	Quality.hold = true; main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame
	while not main.ready_to_play: await get_tree().process_frame
	h = main.human; u = main.unplace; main.play(); main.camera._blend = 1.0; main.ui.visible = false; await quiet(60)
	for n: String in a.slice(4) if a.size() > 4 else ["path", "door", "woods", "arrive", "bed", "herd", "choir", "tea", "behind", "evening", "two", "hats"]: print("-- ", n, " after ", Time.get_ticks_msec(), " ms"); await call(n)
	OS.kill(OS.get_process_id())


## Time passes and nothing is drawn, so it passes quickly.
func quiet(n: int) -> void:
	RenderingServer.render_loop_enabled = false; for i in n: await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true
func shot(n: String, frames := 40) -> void:
	for i in frames: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out + n + ".png"); print("PICTURE ", n, "  me ", h.global_position.snappedf(0.1), " fps ", Engine.get_frames_per_second(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func stand(who: Human, p: Vector3, look: Vector3, pitch := -0.12) -> void: print("   stand ", p.snappedf(0.1), " ", Time.get_ticks_msec()); var d := look - p; who.put(p, atan2(d.x, d.z)); who.puppet = { "move": Vector3.ZERO }; who.camera.view({}); who.camera.yaw = atan2(d.x, d.z) + PI; who.camera.pitch = pitch; await quiet(70)
func from(p: Vector3, to: Vector3, lens := 60.0) -> void: h.camera.view({ "from": p, "to": to, "fov": lens }); h.camera._blend = 1.0; h.camera.cam.fov = lens


func path() -> void:
	await stand(h, ground(-114, 12.4), ground(-136, 12)); await shot("path1"); await stand(h, ground(-124, 12.3), ground(-136, 12)); await shot("path2")
func door() -> void:
	await stand(h, ground(-131.6, 12.0), ground(-136, 12)); u.woods.door.use(h); await quiet(200); await shot("door")
## The same from beside them: the whole door, and that there is no house to it.
func woods() -> void: await stand(h, ground(-132.4, 12.1), ground(-136, 12)); u.woods.door.use(h); await quiet(200); from(ground(-127.6, 7.6, 1.5), ground(-136, 12, 1.35), 52.0); await shot("woods"); h.camera.view({})
func arrive() -> void:
	main.ui.visible = true; await stand(h, ground(-131.5, 12.0), ground(-136, 12)); u.woods.door.use(h); await quiet(150); h.puppet = { "move": Vector3(-1, 0, 0) }; for i in 260: await get_tree().physics_frame; if u.inside(h): break
	h.puppet = { "move": Vector3.ZERO }; for i in 200: await get_tree().physics_frame
	await shot("arrive"); main.ui.visible = false
func bed() -> void: await stand(h, at(0.5, 58), at(0, 30)); await shot("bed")
func herd() -> void:
	await stand(h, at(-98, 0), at(-110, 8)); var c: UnChair = null; for q: UnChair in u.life.get_node("Herd").chairs: if q.title == "Marjorie": c = q
	h.put(c.global_position + Vector3(0.9, 0.3, 0.9)); await quiet(10); c.use(h); await quiet(30); h.puppet = { "move": Vector3(0.6, 0, 0.8) }; await quiet(150); h.puppet = { "move": Vector3.ZERO }; await quiet(60); await shot("herd"); var p := h.global_position; from(p + Vector3(4.2, 1.2, 3.4), p + Vector3(0, 0.3, 0), 50.0); await shot("ride"); h.camera.view({}); h.mount.dismount() if h.mount and h.mount.has_method("dismount") else null
func choir() -> void: await stand(h, at(88, 0), at(112, -16), 0.02); await shot("choir")
func tea() -> void: h.put(inside(0.6, -1.0, -126.0), PI); await stand(h, inside(0.6, -1.0, -126.0), inside(0, 0, -142), -0.05); await shot("tea")
func behind() -> void: var p := Unplace.AT + UnBehind.spot(-9, 9, 0.2); await stand(h, p, Unplace.AT + UnBehind.spot(-17, 13, 2)); await shot("behind1"); await stand(h, Unplace.AT + UnBehind.spot(6, 15, 0.2), Unplace.AT + UnBehind.spot(26, 10, 2)); await shot("behind2")
func evening() -> void:
	for q: Array in [["un_cue", ["doh", "ray", "me", "far", "gladys"]], ["un_calves", ["pip", "button", "toffee"]], ["un_tea", ["lump0", "lump1", "lump2"]]]: for w: String in q[1]: UnStory.add(q[0], w, h)
	await stand(h, at(-19.6, 25.6), at(0, 0)); for i in 3: u.life.moon.pull(h); await quiet(240)
	await quiet(3300); await stand(h, at(0, 74), at(0, 0), 0.0); await shot("evening")
func two() -> void:
	main.ui.visible = true; main.duo.start(); await quiet(20); var g := main.duo.guest; await stand(g, ground(-114, 12.4), ground(-136, 12)); main.duo.stay = true; h.put(main._on_ground(Main.START_AT.x, Main.START_AT.z)); main.duo.stay = true; await quiet(60)
	await stand(g, ground(-124, 12.3), ground(-136, 12)); await quiet(400); await shot("two_a1", 90); await shot("two_a2", 90); await stand(h, at(0, 118), at(0, 60)); await shot("two_b1", 90); await shot("two_b2", 90); await stand(g, at(1.6, 117), at(0, 60)); await shot("two_both", 60); main.duo.stop(); main.ui.visible = false
## Not of this version, only to compare how much there is to draw: the square with the fountain and the old square.
func before() -> void:
	await stand(h, ground(-503, -453, 0.2), ground(-470, -440)); await quiet(400); await shot("before_city"); await stand(h, ground(41, -8, 0.2), ground(60, 20)); await quiet(200); await shot("before_town")
func hats() -> void:
	await stand(h, at(0.5, 100), at(0, 140)); await quiet(700)
	for id: String in ["hat_horn", "hat_stool", "hat_cosy", "hat_moon", "hat_tuesday"]: Save.unlock(id); Save.wear("hat", id); await quiet(10); var p := h.global_position; var f := h.facing(); print("heading ", h.heading, " facing ", f, " state ", h.state); from(p - f * 1.7 + f.cross(Vector3.UP) * 0.7 + Vector3.UP * 1.70, p + Vector3.UP * 1.66, 42.0); await shot(id, 14)
