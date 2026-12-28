extends Node
## What makes a place in New Nibbling dear: one group of things after another is taken away and the graphics card asked again. A window, no --headless.
##   Godot --path . res://tests/city_v24/weigh.tscn -- --test-save [--only fountain,hill] [--places res://tests/city_v24/cost.json] [--size 1920x1080]
## Each group is there, gone, there, gone, there: what counts is the difference to the pictures just before and after, in the quickest fifth of the frames, because other programs may use the card as well.
func arg(n: String, d: String) -> String: var a := OS.get_cmdline_user_args(); return a[a.find(n) + 1] if a.has(n) and a.find(n) + 1 < a.size() else d


func _card(frames: int) -> float:
	var v := get_viewport().get_viewport_rid(); for i in 4: await get_tree().process_frame
	var t: Array[float] = []; for i in frames: await get_tree().process_frame; t.append(RenderingServer.viewport_get_measured_render_time_gpu(v))
	t.sort(); return t[frames / 5]


func _ready() -> void:
	if DisplayServer.get_name() == "headless": print("WEIGH | needs a picture"); get_tree().quit(2); return
	var size := arg("--size", "1920x1080").split("x"); get_window().size = Vector2i(int(size[0]), int(size[1])); Save.state = Save.fresh(); Quality.hold = true; var s: Dictionary = Save.state.settings; s.fullscreen = false; s.vsync = false; s.quality = arg("--quality", "high"); s.mood = "morning"; s.snow = "off"
	var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame; while not main.ready_to_play: await get_tree().process_frame
	main.play(); main.camera._blend = 1.0; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; main.ui.visible = false; await get_tree().create_timer(0.5).timeout; RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var city: Node3D = null; for n in get_tree().root.find_children("*", "Node3D", true, false): if n is MuseCityGenerator: city = n
	var groups := {}; for c in city.get_children():
		if c is DressCells:
			for g in c.get_children(): if g is MultiMeshInstance3D: var k := String(g.get_meta("asset")); (groups.get_or_add("trees" if k.begins_with("trees/") and not k.contains("bush") else "bushes, plants" if k.contains("bush") or k.begins_with("farm/") or k.begins_with("nature/") or k.contains("hedge") or k.contains("flowers") or k.contains("ivy") else "things far" if g.visibility_range_begin > 0.0 else "things near", []) as Array).append(g)
		elif c is Node3D: var name_ := (c.get_script() as Script).get_global_name() if c.get_script() else &""; (groups.get_or_add("greens and grass" if name_ == &"DressGreens" else "the park" if name_ == &"DressPark" else "the ground" if name_ == &"DressGround" or c.name == &"Ground" else "houses, towers, quays", []) as Array).append(c)
	for c in main.world.get_children(): if c is Node3D and not c.is_ancestor_of(city) and not c is Light3D: (groups.get_or_add("world: " + String(c.name).rstrip("0123456789@_"), []) as Array).append(c)
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arg("--places", "res://tests/city_v24/cost.json"))); var env := main.world.mood.env; var sun := main.world.mood.sun
	for k: String in arg("--only", "fountain,hill,pond").split(","):
		var p: Array = places[k]; main.human.put(Vector3(p[0], p[4], p[1]), deg_to_rad(p[2])); main.camera.yaw = deg_to_rad(p[2]) + PI; main.camera.pitch = p[3]; main.camera._idle = -1e9; await get_tree().create_timer(1.5).timeout
		var rows := []; var base: float = await _card(20); print("WEIGH | %s | %.2f ms, %d draw calls, %.2f M triangles" % [k, base, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
		var tests := {}; for g: String in groups: tests[g] = func(on: bool) -> void: for n: Node3D in groups[g]: n.visible = on
		tests["the sun's shadows"] = func(on: bool) -> void: sun.shadow_enabled = on
		for e: String in ["ssao_enabled", "ssil_enabled", "volumetric_fog_enabled"]: tests[e] = func(on: bool) -> void: env.set(e, on)
		for g: String in tests:
			var only := arg("--groups", ""); if only != "" and not Array(only.split(",")).any(func(o: String) -> bool: return g.begins_with(o)): continue
			var R := RenderingServer; (tests[g] as Callable).call(true); for i in 3: await get_tree().process_frame
			var tris := R.get_rendering_info(R.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME); var calls := R.get_rendering_info(R.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME); (tests[g] as Callable).call(false); for i in 3: await get_tree().process_frame
			tris -= R.get_rendering_info(R.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME); calls -= R.get_rendering_info(R.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME); (tests[g] as Callable).call(true); if g.begins_with("world:") and tris < 20000 and calls < 40: continue
			var there: float = await _card(10); var saved := 0.0; for turn in 2: (tests[g] as Callable).call(false); var gone: float = await _card(10); (tests[g] as Callable).call(true); var after: float = await _card(10); saved += (there + after) * 0.25 - gone * 0.5; there = after
			rows.append([saved, g, tris / 1e6, calls])
		rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); for r: Array in rows: print("WEIGH |   %-24s %6.2f ms   %5.2f M triangles   %5d draw calls" % [r[1], r[0], r[2], r[3]])
		print("WEIGH |   at the end again %.2f ms" % await _card(20))
	get_tree().quit()
