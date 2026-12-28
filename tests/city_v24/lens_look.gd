extends "res://tests/v20_review/base.gd"
## A thing that steps out of its crowd in front of a lens, or back into it (DressLens), has to be there in every single picture, and as large as before. Everything else stands still meanwhile. Needs a window, and one of about the size that one player really has (1720 x 1440 on the family PC): in one of 640 x 360 the models are so coarse that a thing which steps back can lack parts of itself for one picture.
##   Godot --windowed --resolution 1600x1000 --disable-vsync --path . res://tests/city_v24/lens_look.tscn -- --test-save [--many 24] [--seed 5] [--kind things|trees|<part of a name>] [--tell 1] [--out <folder>]
func _look() -> PackedByteArray:
	await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(320, 180, Image.INTERPOLATE_BILINEAR); return im.get_data()
func _apart(a: PackedByteArray, b: PackedByteArray, at: int) -> int: return maxi(absi(a[at] - b[at]), maxi(absi(a[at + 1] - b[at + 1]), absi(a[at + 2] - b[at + 2])))


func _save(to: String, all: Array) -> void:
	var sheet := Image.create_empty(320 * all.size(), 180, false, Image.FORMAT_RGB8); for i in all.size(): sheet.blit_rect(Image.create_from_data(320, 180, false, Image.FORMAT_RGB8, all[i]), Rect2i(0, 0, 320, 180), Vector2i(320 * i, 0))
	DirAccess.make_dir_recursive_absolute(to.get_base_dir()); sheet.save_png(to)


func _ready() -> void:
	await boot("LOOK"); var lens: DressLens = main.muse_city.gen.cells.lens; var rig := main.human.camera; var cam := rig.cam; var r := RandomNumberGenerator.new(); r.seed = int(arg("--seed", "5")); var many := int(arg("--many", "24"))
	await place(main.human, Vector3(-489, 3.6, -432)); process_mode = Node.PROCESS_MODE_ALWAYS; rig.set_process(false); rig.set_physics_process(false); lens.set_process(false); main.human.visible = false; for c: CanvasLayer in main.find_children("*", "CanvasLayer", true, false): c.visible = false
	# the same things from the same sides in every version: sorted by where they stand, then drawn by lot. --kind trees|things|<part of the name>
	var angle := RandomNumberGenerator.new(); var pool: Array = []; var kind := arg("--kind", "things"); var crowns := {}
	for k in DressCells._pieces: var p: Dictionary = DressCells._pieces[k]; if str(k).begins_with("trees/") and p.has("mesh"): crowns[p.mesh] = str(k)
	for n in lens._what.size(): var tree: bool = crowns.has(lens._what[n][0]); if tree == (kind == "trees") and (kind in ["trees", "things"] or (lens._what[n][0] as Mesh).resource_path.contains(kind)): pool.append(n)
	pool.sort_custom(func(x: int, y: int) -> bool: var p: Vector3 = (lens._what[x][5] as AABB).get_center(); var q: Vector3 = (lens._what[y][5] as AABB).get_center(); return p.x < q.x if absf(p.x - q.x) > 0.001 else p.z < q.z if absf(p.z - q.z) > 0.001 else p.y < q.y)
	print("LOOK | pool | %d of %d, seen in %s pixels" % [pool.size(), lens._what.size(), get_viewport().get_texture().get_size()]); for i in range(pool.size() - 1, 0, -1): var j := r.randi() % (i + 1); var h: int = pool[i]; pool[i] = pool[j]; pool[j] = h
	var ball := PhysicsShapeQueryParameters3D.new(); ball.shape = SphereShape3D.new(); (ball.shape as SphereShape3D).radius = 0.2; ball.collision_mask = 1 | CameraRig.SCREENS
	var seen := 0; var tries := 0; var worst := {"still": 0.0, "out": 0.0, "back": 0.0}; var gone := {"out": 0, "back": 0}
	while seen < many and tries < many * 12:
		tries += 1; if tries > pool.size(): break
		var n: int = pool[tries - 1]; angle.seed = hash(Vector3i((lens._what[n][5] as AABB).get_center() * 10.0)); r = angle; var w: Array = lens._what[n]; var b: AABB = w[5]; var a := r.randf() * TAU; var mid := b.get_center(); var eye := mid + Vector3(sin(a), 0.12, cos(a)) * (b.size.length() * 0.5 + 2.9)
		ball.transform.origin = eye; var q := PhysicsRayQueryParameters3D.create(eye, mid, 1); var hit := cam.get_world_3d().direct_space_state.intersect_ray(q); if hit and not b.grow(0.15).has_point(hit.position): continue
		var edge: Variant = b.grow(0.16).intersects_segment(eye, mid); q = PhysicsRayQueryParameters3D.create(edge if edge != null else mid, eye, 1 | CameraRig.SCREENS); if cam.get_world_3d().direct_space_state.intersect_ray(q): continue		# the eye would be inside a house, where the camera cannot get and where the engine leaves out everything that is outside
		if cam.get_world_3d().direct_space_state.intersect_shape(ball, 1).size(): continue
		cam.global_position = eye; cam.look_at(mid); get_tree().paused = true; for i in 24: await get_tree().process_frame
		var crowd: MultiMesh = w[1]; var there := await _look(); crowd.set_instance_transform(w[2], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), (w[3] as Transform3D).origin)); for i in 6: await get_tree().process_frame
		var away := await _look(); crowd.set_instance_transform(w[2], w[3]); for i in 10: await get_tree().process_frame
		there = await _look(); var own := PackedInt32Array(); var size := get_viewport().get_visible_rect().size; var on := Rect2(cam.unproject_position(mid) / size, Vector2.ZERO); for i in 8: on = on.expand(cam.unproject_position(b.get_endpoint(i)) / size)		# only inside its own outline: its neighbours of the same kind may change to a coarser model
		for at in range(0, there.size(), 3): if on.has_point(Vector2((at / 3) % 320 + 0.5, (at / 960) + 0.5) / Vector2(320, 180)) and _apart(there, away, at) > 24: own.append(at)
		if own.size() < 600: get_tree().paused = false; await ticks(2); continue		# hardly to be seen from here
		seen += 1; var row := []; var calm := 0.0
		for way: String in ["still", "out", "back"]:		# "still": nothing happens. A barber's pole turns and a basket sways all the same
			var before := await _look(); await get_tree().process_frame
			if way == "out": lens._take(n)
			elif way == "back": lens._back(n)
			var most := 0.0; var strip := [before]
			for i in 3:
				var now := await _look(); strip.append(now); var lost := 0; for at in own: if _apart(now, before, at) > 12 and _apart(now, before, at) > _apart(now, away, at): lost += 1		# looks more like the picture without it
				most = maxf(most, float(lost) / own.size())
			for i in 6: await get_tree().process_frame
			if most > 0.1 and arg("--out", "") != "": _save("%s/%s_%d.png" % [arg("--out", ""), way, seen], strip + [away])		# before, the three pictures after, and without the thing
			row.append("%s %.0f %%" % [way, most * 100.0]); worst[way] = maxf(worst[way], most); if way == "still": calm = most
			elif most > calm + 0.15: gone[way] += 1
		if arg("--tell", "") != "": print("LOOK | thing | %s at %s, %.1f %% of the picture: %s" % [crowns.get(w[0], (w[0] as Mesh).resource_path.get_file()), "%.1f %.1f %.1f" % [mid.x, mid.y, mid.z], own.size() / 576.0, row])
		get_tree().paused = false; await ticks(2)
	expect(seen == many, "things to look at", "%d in %d tries" % [seen, tries])
	for way: String in ["out", "back"]: expect(gone[way] == 0, "none is missing or smaller in any picture when it steps %s" % way, "%d of %d, the worst by %.0f %%; with nothing done, by its own swaying, %.0f %%" % [gone[way], seen, worst[way] * 100.0, worst.still * 100.0])
	done()
