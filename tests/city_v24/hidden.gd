extends "res://tests/v20_review/base.gd"
## Is anything left out of the picture that one ought to see? Behind the houses nothing is drawn, and what hides it are plain boxes in them: one that stands askew or reaches out of its wall
## takes things away that are in full view. Wherever the camera of a player gets to in New Nibbling, the picture must be the same with these boxes and without. A window, no --headless:
##   Godot --path . res://tests/city_v24/hidden.tscn -- --test-save [--many 70] [--seed 1] [--shots <folder/start of name>] [--roofs yes | --yards yes] [--all <folder/start of name>: every picture, to see what it has looked at]
const W := 384
const H := 216
var vp: Viewport


func _card() -> PackedByteArray:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_L8); im.generate_mipmaps(); im.resize(W, H, Image.INTERPOLATE_TRILINEAR); im.clear_mipmaps(); return im.get_data()


static func _gap(a: PackedByteArray, b: PackedByteArray) -> Array:
	var many := 0; var at := Vector2.ZERO; for i in a.size(): if absi(a[i] - b[i]) > 14: many += 1; at += Vector2(i % W, i / W)
	return [100.0 * many / a.size(), at / maxf(many, 1.0)]


## Behind the houses: somewhere in a block where there is ground below, nothing solid round one and at least one house between here and the street.
func _yards(dice: RandomNumberGenerator, many: int) -> PackedVector3Array:
	var out := PackedVector3Array(); var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/city_dress/plan.json")); var room := (main as Node3D).get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); var body := CapsuleShape3D.new(); body.radius = 0.34; body.height = 1.6; q.shape = body; q.collision_mask = 1 | 16; var tries := 0; var b := 0
	while out.size() < many and tries < many * 60:
		tries += 1; b = (b + 1) % plan.blocks.size(); var p := PackedVector2Array(); for c: Array in plan.blocks[b].poly: p.append(Vector2(c[0], c[1]))
		var box := Rect2(p[0], Vector2.ZERO); for c in p: box = box.expand(c)
		var at := box.position + Vector2(dice.randf(), dice.randf()) * box.size; if not Geometry2D.is_point_in_polygon(at, p): continue
		var hit := room.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 5.6, at.y), Vector3(at.x, 2.6, at.y), 1)); if hit.is_empty() or absf(hit.position.y - 3.45) > 0.25: continue
		q.transform.origin = Vector3(at.x, hit.position.y + 0.95, at.y); if not room.intersect_shape(q, 1).is_empty(): continue
		out.append(hit.position)
	print("HIDDEN | %d places behind the houses, found in %d tries" % [out.size(), tries]); return out


func _ready() -> void:
	if DisplayServer.get_name() == "headless": print("HIDDEN | needs a picture"); get_tree().quit(2); return
	await boot("HIDDEN"); vp = get_viewport(); get_window().size = Vector2i(960, 540); main.ui.visible = false; var h: Human = main.human; still(h); vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 1.0; vp.use_taa = false; main.world.mood.apply("morning")
	var dice := RandomNumberGenerator.new(); dice.seed = int(arg("--seed", "1")); var many := int(arg("--many", "70")); var bad := []; var ways: Array = MuseCrowd.ways; var worst := 0.0; var roofs := arg("--roofs", "") != ""; var shafts: Array = MuseElevator._shafts.filter(func(l: MuseElevator) -> bool: return not l.roof_end)
	var yards := _yards(dice, many) if arg("--yards", "") != "" else PackedVector3Array(); if arg("--yards", "") != "": many = yards.size()
	for n in many:
		var at: Vector3; var w: MuseCrowd.Way = ways[dice.randi_range(0, ways.size() - 1)]
		if roofs: var l: MuseElevator = shafts[n % shafts.size()]; at = l._top + Vector3(dice.randf_range(-6, 6), 1.5, dice.randf_range(-6, 6))
		elif yards.size(): at = yards[n]
		else: at = w.at(dice.randf() * w.long, dice.randf_range(-1.2, 1.2))
		h.put(at + Vector3.UP * 0.25, dice.randf() * TAU); main.camera.yaw = dice.randf() * TAU; main.camera.pitch = dice.randf_range(-0.45, 0.1); main.camera._idle = -1e9; await ticks(70)
		get_tree().paused = true; Engine.time_scale = 0.0; vp.use_occlusion_culling = true; var a: PackedByteArray = await _card(); vp.use_occlusion_culling = false; var b: PackedByteArray = await _card(); vp.use_occlusion_culling = true; var c: PackedByteArray = await _card(); var d := _gap(a, b); var e := _gap(a, c); worst = maxf(worst, d[0] - e[0])
		if d[0] - e[0] > 0.12:
			bad.append([d[0] - e[0], h.global_position, main.camera.cam.global_position, d[1]]); if arg("--shots", "") != "": for on in 2: vp.use_occlusion_culling = on == 0; await _card(); vp.get_texture().get_image().save_jpg("%s%d_%s.jpg" % [arg("--shots", ""), bad.size(), "with" if on == 0 else "without"], 0.9)
		if arg("--all", "") != "": vp.get_texture().get_image().save_jpg("%s%02d.jpg" % [arg("--all", ""), n], 0.9)
		vp.use_occlusion_culling = true; Engine.time_scale = 1.0; get_tree().paused = false
	bad.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); for q: Array in bad.slice(0, 12): print("HIDDEN |   %.2f %% of the picture missing: player at %s, camera at %s, about at %s of %d x %d" % [q[0], q[1], q[2], q[3], W, H])
	expect(bad.is_empty() and many > 0, "the picture is the same with what hides things and without, at %d places" % many, "%d differ, the worst by %.2f %% of the picture" % [bad.size(), worst]); done()
