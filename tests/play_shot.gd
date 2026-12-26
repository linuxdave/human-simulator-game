extends Node
## Runs the real game and photographs it. -- /tmp/prefix_ W H script.json  (a list of steps: put, move, press, wait, shot, call)
var main: Main
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); get_window().size = Vector2i(int(a[1]), int(a[2])); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var steps: Array = JSON.parse_string(FileAccess.get_file_as_string(a[3])); if steps[0].has("set"): for k: String in steps[0].set: Save.state.settings[k] = steps[0].set[k]		# so that the first step's settings hold from the start
	if not steps[0].get("set", {}).has("snow"): Save.state.settings.snow = "off"
	if Save.state.settings.mood == "passes": Save.state.settings.mood = "morning"
	Quality.hold = true; main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame
	var t := Time.get_ticks_msec(); while not main.ready_to_play: await get_tree().process_frame
	print("ready after ", Time.get_ticks_msec() - t, " ms, pipelines ", pipes())
	for s: Dictionary in steps:
		if s.has("play"): main.play(); main.camera._blend = 1.0
		if s.has("set"): for k: String in s.set: Save.state.settings[k] = s.set[k]
		if s.has("apply"): Quality.apply()
		if s.has("env"): for k: String in s.env: main.world.mood.env.set(k, s.env[k])
		if s.has("mood"): Save.state.settings.mood = s.mood; Quality.apply()
		if s.has("hour"): main.world.mood.current = "hour"; Save.state.settings.mood = "hour"; main.world.mood.show_hour(float(s.hour), true); main.world.mood.show_hour(float(s.hour), true)
		if s.has("put"): main.human.put(Vector3(s.put[0], main.world.terrain.height_at(s.put[0], s.put[1]) + 0.1 if s.put.size() < 4 else s.put[3], s.put[1]), deg_to_rad(s.put[2]))
		if s.has("yaw"): main.camera.yaw = deg_to_rad(s.yaw)
		if s.has("pitch"): main.camera.pitch = s.pitch
		if s.has("puppet"):
			var p: Dictionary = {}; for k: String in s.puppet: p[k] = Vector3(s.puppet[k][0], s.puppet[k][1], s.puppet[k][2]) if s.puppet[k] is Array else int(s.puppet[k])
			main.human.puppet = p
		if s.has("free"): main.human.puppet = {}
		if s.has("wear"): for k: String in s.wear: Save.unlock(s.wear[k]); Save.wear(k, s.wear[k])
		if s.has("me"):			# a portrait: metres away, degrees round, height, height looked at, lens
			var q: Array = s.me; var h := main.human; var o := h.global_position; main.camera.view({ "from": o + Basis(Vector3.UP, h.heading + deg_to_rad(q[1])) * Vector3(0, q[2], q[0]), "to": o + Vector3.UP * float(q[3]), "fov": float(q[4]) }); main.camera._blend = 1.0; main.camera.cam.fov = q[4]
		if s.has("look"): var q: Array = s.look; main.camera.view({ "from": Vector3(q[0], q[1], q[2]), "to": Vector3(q[3], q[4], q[5]), "fov": float(q[6]) }); main.camera._blend = 1.0; main.camera.cam.fov = q[6]		# from, to, lens
		if s.has("me_off"): main.camera.view({}); main.camera._blend = 1.0
		if s.has("hud"): main.ui.visible = s.hud
		if s.has("call"): main.call(s.call)
		if s.has("do"): var e := Expression.new(); if e.parse(s.do) == OK: e.execute([], self)
		if s.has("say"): var e := Expression.new(); if e.parse(s.say) == OK: print("shot-say ", s.say, " = ", e.execute([], self))
		if s.has("ray"): for q: Array in s.ray: var hit := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), 1)); print("shot-ray ", q, " -> ", hit.get("position", "nothing"), " ", hit.get("normal", ""))
		if s.has("pose"): for q: Array in s.pose: _pose(q)
		if s.has("ride"): var b := _beast(s.ride); main.human.put(b.global_position + Vector3.UP * (float(b.k.tall) + 0.6), b.yaw); main.human.state = Human.WALK; b.mount(main.human)
		if s.has("ui"): main.ui.call(s.ui)
		if s.has("nap"): for q: Node in main.world.props.get_children(): if q is Sofa: q.use(main.human); break
		if s.has("ticks"):		# nothing is drawn while time passes, so it passes quickly
			var t0 := Time.get_ticks_msec(); var was := get_viewport().disable_3d; get_viewport().disable_3d = true; var modes := main.duo.views.map(func(v: SubViewport) -> int: return v.render_target_update_mode); for v in main.duo.views: v.render_target_update_mode = SubViewport.UPDATE_DISABLED
			RenderingServer.render_loop_enabled = false
			for i in int(s.ticks): await get_tree().physics_frame
			RenderingServer.render_loop_enabled = true; get_viewport().disable_3d = was; for i in mini(modes.size(), main.duo.views.size()): main.duo.views[i].render_target_update_mode = modes[i]
			print("shot-wait ", s.ticks, " took ", Time.get_ticks_msec() - t0)
		if s.has("frames"): for i in int(s.frames): await get_tree().process_frame
		if s.has("weigh"): print("WEIGH ", s.weigh, " ", Weigh.now(main, main.camera.cam, get_viewport()))
		if s.has("shot"):
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(a[0] + s.shot + ".jpg", 0.92); print("shot ", s.shot, " at ", Time.get_ticks_msec(), " human ", main.human.global_position.snapped(Vector3.ONE * 0.01), " state ", main.human.state, " tongue ", main.human.tongue.state, " fps ", Engine.get_frames_per_second(), " tex ", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0), " buf ", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0), " vram ", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0), " ram ", int(OS.get_static_memory_usage() / 1048576.0), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " pipelines ", pipes(), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " seen draws ", RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " seen tris ", RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), " shadow draws ", RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " shadow tris ", RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	OS.kill(OS.get_process_id())


## An animal by its name.
func _beast(n: String) -> Beast:
	for g in [main.farm, main.jungle]: if g: for b: Beast in g.beasts: if b.title == n: return b
	return null


## [name, x, z, degrees, height]: stands there and stays there.
func _pose(q: Array) -> void:
	var b := _beast(q[0]); b.global_position = Vector3(q[1], main.world.terrain.height_at(q[1], q[2]) + 0.05 if q.size() < 5 else float(q[4]), q[2]); b.yaw = deg_to_rad(q[3]); b.linear_velocity = Vector3.ZERO; b.middle = b.global_position; b.roam = 0.1; b._go(Beast.GRAZE, 999.0); b.tame = false


func pipes() -> Array: var r := RenderingServer; return [r.get_rendering_info(r.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS), r.get_rendering_info(r.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH), r.get_rendering_info(r.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE), r.get_rendering_info(r.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW), r.get_rendering_info(r.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)]		# canvas, mesh, surface, draw, specialised
