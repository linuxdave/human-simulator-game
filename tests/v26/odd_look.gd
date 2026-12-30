extends Node3D
## A small stage for looking at Billy's Turtle and OTTO-BOT (or anybody else from assets/friends and assets/people) while they do what they do. With a window, once:
##   Godot --windowed --resolution 1600x900 --path . res://tests/v26/odd_look.tscn -- --test-save --into /somewhere/ --who turtle,ottobot [--clips stand,wave] [--faces] [--turn] [--portrait] [--things] [--light day,evening,night]
## The little helicopter: --who none --heli old_town,harbour,east [--rate 0,0.3,1] [--parts]
var into := "user://"; var cam: Camera3D; var sun: DirectionalLight3D; var env: Environment; var stage: Node3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if not a.has("--test-save"): print("Run with --test-save, so that the real save is left alone."); get_tree().quit(2); return
	var of := func(k: String, or_: String) -> PackedStringArray: return (a[a.find(k) + 1] if a.has(k) else or_).split(",")
	into = of.call("--into", "user://")[0]; get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; get_viewport().msaa_3d = Viewport.MSAA_4X; Person.library(); _stage(); await get_tree().process_frame
	for l: String in of.call("--light", "day"):
		_light(l)
		for which: String in of.call("--heli", ""): if which != "": await heli(which, l, of.call("--rate", "0"), a.has("--parts"))
		for who: String in of.call("--who", "turtle,ottobot"):
			if who == "none": continue
			if a.has("--turn"): await turn(who, l)
			if a.has("--faces"): await faces(who, l)
			if a.has("--portrait"): await portrait(who, l)
			if a.has("--things"): await things(who, l)
			if a.has("--clips"): await clips(who, of.call("--clips", "stand"), l)
	OS.kill(OS.get_process_id())


func _stage() -> void:
	env = Environment.new(); var we := WorldEnvironment.new(); we.environment = env; add_child(we); var sky := Sky.new(); sky.sky_material = ProceduralSkyMaterial.new(); env.sky = sky; env.background_mode = Environment.BG_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_agx_contrast = 1.25; env.ssao_enabled = true; env.ssao_radius = 1.4; env.ssao_intensity = 2.2; env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_strength = 0.95; env.glow_hdr_threshold = 1.1
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 12.0; sun.light_angular_distance = 0.6; add_child(sun); cam = Camera3D.new(); cam.fov = 24.0; add_child(cam); cam.current = true
	var g := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(60, 60); g.mesh = p; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.42, 0.40, 0.36); m.roughness = 0.9; g.material_override = m; add_child(g); stage = Node3D.new(); add_child(stage)
func _light(l: String) -> void:
	var s: ProceduralSkyMaterial = env.sky.sky_material
	match l:
		"evening": sun.rotation_degrees = Vector3(-13, 38, 0); sun.light_energy = 2.2; sun.light_color = Color(1.0, 0.66, 0.38); s.sky_top_color = Color(0.20, 0.30, 0.55); s.sky_horizon_color = Color(0.95, 0.62, 0.42); s.ground_horizon_color = s.sky_horizon_color; s.sky_energy_multiplier = 0.7; env.tonemap_exposure = 1.0
		"night": sun.rotation_degrees = Vector3(-48, 25, 0); sun.light_energy = 0.10; sun.light_color = Color(0.56, 0.71, 1.0); s.sky_top_color = Color(0.01, 0.015, 0.04); s.sky_horizon_color = Color(0.03, 0.05, 0.10); s.ground_horizon_color = s.sky_horizon_color; s.sky_energy_multiplier = 1.0; env.tonemap_exposure = 1.6
		_: sun.rotation_degrees = Vector3(-42, 32, 0); sun.light_energy = 1.7; sun.light_color = Color(1.0, 0.95, 0.87); s.sky_top_color = Color(0.25, 0.45, 0.80); s.sky_horizon_color = Color(0.70, 0.78, 0.86); s.ground_horizon_color = s.sky_horizon_color; s.ground_bottom_color = Color(0.35, 0.33, 0.30); s.sky_energy_multiplier = 1.0; env.tonemap_exposure = 1.0
	if l == "night": var o := OmniLight3D.new(); o.position = Vector3(1.6, 2.6, 1.8); o.light_color = Color(1.0, 0.78, 0.5); o.light_energy = 2.0; o.omni_range = 7.0; o.shadow_enabled = true; o.name = "Lamp"; stage.add_child(o)


## -> the model with bones that move, at that place, in that clip, at that moment.
func one(who: String, at: Vector3, clip := "stand", t := 0.0, turned := 0.0) -> Node3D:
	var f := "res://assets/friends/%s.gltf" % who; if not ResourceLoader.exists(f): f = "res://assets/people/%s.gltf" % who
	var s: Node3D = (load(f) as PackedScene).instantiate(); stage.add_child(s); s.position = at; s.rotation.y = turned; var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]; sk.motion_scale = hips(who); var ap := AnimationPlayer.new(); s.add_child(ap); ap.root_node = ap.get_path_to(sk.get_parent()); ap.add_animation_library("", Person.clips)
	var face := FriendFace.on(s); if face: face.pose.active = clip != "rest"			# eyes, lamps and chin as in the game
	if clip != "rest": ap.play(clip); ap.seek(fmod(t, Person.info[clip].length), true); ap.pause()
	return s
func hips(who: String) -> float:
	for f: String in ["res://assets/friends/friends.json", "res://assets/people/people.json"]:
		if FileAccess.file_exists(f): var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f)); if j.has(who): return j[who].hips
	return { "turtle": 0.285, "ottobot": 0.355 }.get(who, 0.9)
func clear() -> void: for c in stage.get_children(): if c.name != "Lamp": c.free()
func snap(name_: String, from: Vector3, to: Vector3, fov := 24.0) -> void:
	cam.fov = fov; cam.look_at_from_position(from, to); for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(into + name_ + ".jpg", 0.93); print("PICTURE ", name_)


## From all sides, with a grown-up of the bay beside him.
func turn(who: String, l: String) -> void:
	clear(); for i in 4: one(who, Vector3(-2.1 + i * 1.15, 0, 0), "stand", 0.4, [0.0, -0.7, -PI / 2, PI][i])
	one("amara", Vector3(2.45, 0, -0.1), "stand", 0.4, -0.25); await snap("%s_turn_%s" % [who, l], Vector3(0.1, 1.05, 7.6), Vector3(0.1, 0.78, 0), 34.0); clear(); one(who, Vector3.ZERO, "stand", 0.4, 0.0); await snap("%s_close_%s" % [who, l], Vector3(0.42, 0.95, 2.3), Vector3(0, 0.80, 0.05), 26.0)
## His face with each of its shapes.
func faces(who: String, l: String) -> void:
	clear(); var names := ["", "blink", "half", "squint", "talk", "smile", "oh", "tongue", "brow_up", "brow_down"]
	for i in names.size():
		var s := one(who, Vector3((i % 5 - 2) * 0.66, 0.70 * (1 - i / 5), -0.6 * (1 - i / 5)), "rest", 0.0, 0.0)
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): var k := m.find_blend_shape_by_name(names[i]) if names[i] != "" else -1; if k >= 0: m.set_blend_shape_value(k, 1.0)
	var g := get_child(3) as MeshInstance3D; g.visible = false; await snap("%s_faces_%s" % [who, l], Vector3(0, 1.20, 6.4), Vector3(0, 1.20, 0), 14.0); g.visible = true
## Twelve moments out of what he does, four to a clip.
func clips(who: String, names: PackedStringArray, l: String) -> void:
	for j in range(0, names.size(), 3):
		clear()
		for i in 12:
			var c := j + i / 4; if c >= names.size(): continue
			one(who, Vector3((i % 4 - 1.5) * 1.02 + (i / 4) * 0.1, 0, -(i / 4) * 1.9), names[c], Person.info[names[c]].length * (0.08 + 0.23 * (i % 4)), 0.45)
		await snap("%s_clips_%s_%d" % [who, l, j / 3], Vector3(0.1, 4.6, 5.6), Vector3(0.1, 0.30, -1.55), 33.0)
## With what he can hold and put on: the small shell; cap and apron, standing, talking, walking and on a chair.
func things(who: String, l: String) -> void:
	clear(); var all: Array[Node3D] = []; for c: Array in [["stand", 0.5], ["wave", 0.8], ["talk", 1.6], ["walk", 0.3], ["sit", 0.6]]: all.append(one(who, Vector3((all.size() - 2) * 1.05, 0, 0), c[0], c[1], 0.15 * (2 - all.size())))
	for i in all.size():
		if i < 2: FriendHand.give(all[i], "shell", true)
		if i > 0: FriendWear.put_on(all[i], "cap"); FriendWear.put_on(all[i], "apron")
	await snap("%s_things_%s" % [who, l], Vector3(0.0, 1.15, 6.6), Vector3(0, 0.62, 0), 30.0); await snap("%s_things_back_%s" % [who, l], Vector3(1.0, 1.5, -6.4), Vector3(0, 0.62, 0), 30.0); await snap("%s_things_near_%s" % [who, l], Vector3(-1.4, 1.0, 2.9), Vector3(-1.5, 0.72, 0), 36.0); await snap("%s_things_baker_%s" % [who, l], Vector3(0.35, 1.05, 2.5), Vector3(0.0, 0.70, 0), 30.0)
## Straight from the front, as in the illustration: standing, head up. What the arms do can be said with --pose (bone:x,y,z in degrees; and so on, with + between them).
func portrait(who: String, l: String) -> void:
	clear(); var a := OS.get_cmdline_user_args(); var s := one(who, Vector3.ZERO, "rest"); var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
	if a.has("--pose"): for q in a[a.find("--pose") + 1].split("+"): var v := q.get_slice(":", 1).split_floats(","); sk.set_bone_pose_rotation(sk.find_bone(q.get_slice(":", 0)), Quaternion.from_euler(Vector3(v[0], v[1], v[2]) * PI / 180.0))
	var g := get_child(3) as MeshInstance3D; await snap("%s_front_%s" % [who, l], Vector3(0.0, 0.72, 5.0), Vector3(0, 0.62, 0), 15.5); await snap("%s_face_%s" % [who, l], Vector3(0.35, 0.92, 2.6), Vector3(0, 0.86, 0.05), 17.0); await snap("%s_back_%s" % [who, l], Vector3(-1.6, 1.0, -4.2), Vector3(0, 0.62, 0), 16.0); g.visible = true


## The helicopter from all sides, with somebody in each seat; and in pieces.
func heli(which: String, l: String, rates: PackedStringArray, pieces: bool) -> void:
	clear(); sun.directional_shadow_max_distance = 40.0; var h := MuseHeliLook.new(); stage.add_child(h); h.build(which); h.position.y = -0.13; one("amara", Vector3(2.9, 0, -1.9), "stand", 0.4, 2.4)
	for i in 2: one(["turtle", "ottobot"][i], h.position + h.seat(i).origin + Vector3(0, -0.52, 0.02), "sit", 0.5, PI)
	for q in rates:
		for i in 90: h.spin(float(q), 1.0 / 60.0)
		var n := "heli_%s_%s_%s_" % [which, l, q.replace(".", "")]
		await snap(n + "front", Vector3(-4.6, 2.0, -9.6), Vector3(0, 1.75, 0.6), 30.0); await snap(n + "side", Vector3(13.0, 2.6, 0.6), Vector3(0, 1.75, 1.5), 34.0); await snap(n + "back", Vector3(-7.0, 4.6, 11.0), Vector3(0, 1.7, 1.6), 32.0); await snap(n + "nose", Vector3(0.9, 1.5, -5.4), Vector3(0, 1.45, -1.2), 34.0)
	h.door(0, 0.9); h.door(1, 0.5); await snap("heli_%s_%s_door" % [which, l], Vector3(-4.2, 2.3, -3.4), Vector3(-0.2, 1.45, -1.0), 34.0); h.door(0, 0.0); h.door(1, 0.0); await snap("heli_%s_%s_inside" % [which, l], Vector3(0.0, 1.95, -0.42), Vector3(0.0, 1.45, -2.2), 78.0); await snap("heli_%s_%s_head" % [which, l], Vector3(-1.9, 3.7, -1.9), Vector3(0, 2.9, 0.2), 32.0); await snap("heli_%s_%s_tail" % [which, l], Vector3(2.9, 2.7, 7.7), Vector3(0, 2.2, 5.7), 34.0)
	if pieces:
		var i := 0
		for n: String in ["rotor", "door_l", "door_r", "skid_l", "skid_r", "tail_rotor", "tail"]: for m in h.take(n): stage.add_child(m); m.global_position += Vector3([-3.0, 3.2, -2.2, 2.2, -1.4, 1.5, 0.4][i % 7] * 0.6, 0.9 + 0.3 * (i % 3), 0.6 * (i % 4) - 0.6); m.rotate_object_local(Vector3(0.3, 0.7, 0.5).normalized(), 0.35 + 0.2 * i); i += 1
		await snap("heli_%s_%s_parts" % [which, l], Vector3(-6.5, 5.0, -11.0), Vector3(0, 1.9, 1.0), 42.0); h.whole()
