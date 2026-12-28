extends "res://tests/v20_review/base.gd"
## A lamp, a trunk or a bin may come between somebody and their camera for a moment, and the lens may go right through it (CameraRig._veil). That is only fair as long as none of it is drawn there and whoever is behind it can be seen.
## Without a window it measures how long somebody is hidden who stops right behind one of them, until the view has come past it.
## In a window pictures prove that nothing is drawn, with every kind of slim thing there is in the city and with both players, behind a grey cover:
##   Godot --windowed --resolution 640x360 --path . res://tests/city_v24/through.tscn -- --test-save [--part 0/2] [--snow] [--tell 1] [--out <folder>]
const SIZE := Vector2i(640, 360)
const APART := 24				# so much of 255 has a spot to change before it counts
const HIDDEN := 1.0				# seconds: longer than that nobody may be hidden
var lens: DressLens
var room: SubViewport
var eye: Camera3D
var space: PhysicsDirectSpaceState3D


func _ready() -> void:
	_cover(); await boot("THROUGH"); _cover(); if flag("--snow"): Save.state.settings.snow = "on"; Winter.now.look()
	main.duo.start(); await ticks(30); main.duo.stay = true; lens = main.muse_city.gen.cells.lens; space = main.human.get_world_3d().direct_space_state
	room = SubViewport.new(); room.size = SIZE; room.render_target_update_mode = SubViewport.UPDATE_ALWAYS; room.positional_shadow_atlas_size = get_tree().root.positional_shadow_atlas_size; room.world_3d = main.human.get_world_3d(); add_child(room); eye = Camera3D.new(); eye.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; eye.near = 0.06; eye.far = 3000.0; room.add_child(eye); eye.current = true
	var kinds := {}; for n in lens._what.size(): if _is_slim(n): (kinds.get_or_add((lens._what[n][0] as Mesh).get_instance_id(), []) as Array).append(n)
	var names := kinds.keys(); var part := arg("--part", "0/1").split("/"); var r := RandomNumberGenerator.new(); r.seed = 24; var seen := [0, 0]; var within := [0, 0]; var bad := []; var least := [1.0, 1.0]; var sum := [0.0, 0.0]; var nowhere := []; var tried := 0
	expect(names.size() > 20, "there are slim things of many kinds that the camera may pass through", "%d kinds, %d things" % [names.size(), kinds.values().reduce(func(a: int, l: Array) -> int: return a + l.size(), 0)])
	for k in names.size():
		if DisplayServer.get_name() == "headless": break
		var called := _called(kinds[names[k]][0]); if k % int(part[1]) != int(part[0]) or arg("--only", called).split(",").find(called) < 0: continue
		tried += 1
		for h: Human in Human.all:
			var far: float = [0.0, 0.7][(k / int(part[1]) + h.player) % 2]; var n := await _behind(h, kinds[names[k]], far, r)		# with the lens inside of it, or just behind it
			if n < 0: nowhere.append("%s, player %d" % [called, h.player + 1]); continue
			var got := await _seen(h, n); seen[h.player] += 1; within[h.player] += int(far == 0.0); least[h.player] = minf(least[h.player], got[0]); sum[h.player] += got[0]
			if arg("--tell", "") != "": print("THROUGH | thing | %s, player %d, lens %.1f m behind the middle of it: %.0f %% of the body to be seen (it is %.1f %% of the picture), %.1f %% of the picture changed by the thing" % [called, h.player + 1, far, got[0] * 100.0, got[2] * 100.0, got[1] * 100.0])
			if got[0] < 0.55: bad.append("%s hides %.0f %% of player %d" % [called, 100.0 - got[0] * 100.0, h.player + 1])
	if DisplayServer.get_name() == "headless": await _waits(kinds, r); done(); return
	for i in 2: expect(seen[i] >= tried * 0.65, "player %d looks through them" % [i + 1], "%d of %d kinds, %d times from inside of it" % [seen[i], tried, within[i]])
	for i in 2: expect(sum[i] >= seen[i] * 0.96, "player %d is seen as if they were not there, when the lens is in one or right behind it" % [i + 1], "%.1f %% of the body on average, %.0f %% at least" % [sum[i] / maxi(seen[i], 1) * 100.0, least[i] * 100.0])
	expect(bad.is_empty(), "and what is still seen of the far side of the wider ones never covers half of them", bad)
	if nowhere.size(): say("no place to stand behind", nowhere)
	done()


## What the lens may go through: on that layer, and all of it.
func _is_slim(n: int) -> bool:
	var at: Transform3D = lens._what[n][4]; var b: AABB = lens._what[n][5]; var q := PhysicsPointQueryParameters3D.new(); q.collision_mask = CameraRig.THINS; q.position = Vector3(at.origin.x, b.position.y + minf(b.size.y * 0.5, 0.6), at.origin.z); return space.intersect_point(q, 1).size() > 0
func _called(n: int) -> String: var m: Mesh = lens._what[n][0]; return m.resource_path.get_file().get_basename() if m.resource_path.get_file() else m.resource_name if m.resource_name else str(m.get_instance_id())


## Puts somebody where one of these things is between them and their camera, `far` metres in front of the lens. Which one, or -1 if there is no such place.
func _behind(h: Human, all: Array, far: float, r: RandomNumberGenerator) -> int:
	var body := CapsuleShape3D.new(); body.radius = 0.32; body.height = 1.6; var q := PhysicsShapeQueryParameters3D.new(); q.shape = body; q.collision_mask = 1 | 4 | 16; var rig := h.camera; var goes := 0
	for again in 400:
		var n: int = all[r.randi() % all.size()]; var foot: Vector3 = (lens._what[n][4] as Transform3D).origin; var top: float = (lens._what[n][5] as AABB).end.y - foot.y; var yaw := r.randf() * TAU; var tilt := -asin((minf(top * 0.6, 2.1) - CameraRig.HIGH) / CameraRig.FAR); var way := Basis.from_euler(Vector3(tilt, yaw, 0.0)) * Vector3(0.10, 0.0, 1.0).normalized(); var long := CameraRig.FAR - far; var at := Vector3(foot.x - way.x * long, foot.y, foot.z - way.z * long)
		var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 0.6, 1); var floor_ := space.intersect_ray(down); if floor_.is_empty(): continue
		at.y = floor_.position.y; q.transform.origin = at + Vector3.UP * 0.95; if space.intersect_shape(q, 1).size(): continue
		var focus := at + Vector3.UP * CameraRig.HIGH; rig._but = DressCells.slims(at, 12.0); if rig._free(focus, way * CameraRig.FAR, null, 0.0, 0.0) < CameraRig.FAR - 0.01 or rig._free(focus, Vector3.UP * 1.5, null, 0.0, 0.0) < 1.4: continue
		goes += 1; if goes > 6: return -1
		h.put(at + Vector3.UP * 0.05); still(h); await ticks(24); rig.snap(); rig.yaw = yaw; rig.pitch = tilt; for i in 4: rig._idle = 0.0; await get_tree().process_frame
		var c := rig.cam.global_position; var b: AABB = lens._what[n][5]; var off := Vector2(c.x - foot.x, c.z - foot.z).length()
		if rig._arm < CameraRig.FAR - 0.15 or absf(off - far) > 0.15 or c.y > b.end.y or h.global_position.distance_to(at) > 0.2:		# somebody pushed them
			if arg("--tell", "") == "2": print("THROUGH | no | arm %.2f off %.2f lens %.2f top %.2f moved %.2f" % [rig._arm, off, c.y - foot.y, b.end.y - foot.y, h.global_position.distance_to(at)])
			continue
		return n
	return -1


## Somebody stops right behind each of these things, so that it stands between them and their camera, and far enough from the lens to be drawn. How long are they gone?
func _waits(kinds: Dictionary, r: RandomNumberGenerator) -> void:
	var long := [0.0, 0.0]; var what := ["", ""]; var often := [0, 0]; var hid := [0, 0]; var names := kinds.keys(); var part := arg("--part", "0/1").split("/")
	for k in names.size():
		if k % int(part[1]) != int(part[0]): continue
		for h: Human in Human.all:
			for far: float in [1.75, 2.6]:
				var n := await _behind(h, kinds[names[k]], far, r); if n < 0: continue
				var gone := 0.0; var at_most := 0.0; often[h.player] += 1
				for i in 90: await get_tree().process_frame; gone = gone + get_process_delta_time() if _gone(h) > 0.5 else 0.0; at_most = maxf(at_most, gone)
				hid[h.player] += int(at_most > 0.0); if at_most > long[h.player]: long[h.player] = at_most; what[h.player] = "%s, %.1f m from the lens" % [_called(n), far]
				if at_most > 0.0 and arg("--tell", "") != "": print("THROUGH | wait | %s, player %d, %.1f m from the lens: hidden for %.2f s" % [_called(n), h.player + 1, far, at_most])
	for i in 2: expect(often[i] > 30 / int(part[1]) and long[i] <= HIDDEN, "nobody is hidden for long who stops behind one: player %d" % [i + 1], "%d places, hidden at %d of them, for %.2f s at most (%s)" % [often[i], hid[i], long[i], what[i]])
## How much of them something stands in front of that is drawn, from the lens to points all over the body. A bench or a crate below the line of sight does not count: that one never stopped the camera, and hides a pair of legs as it always did.
func _gone(h: Human) -> float:
	var c := h.camera.cam.global_position; var ball := SphereShape3D.new(); ball.radius = 0.2; var way := PhysicsShapeQueryParameters3D.new(); way.shape = ball; way.collision_mask = CameraRig.THINS; way.transform.origin = h.camera._focus; way.motion = c - h.camera._focus; var free := space.cast_motion(way); if free.is_empty() or free[0] >= 1.0: return 0.0
	var side := Vector3(c.z - h.global_position.z, 0, h.global_position.x - c.x).normalized(); var all := 0; var gone := 0
	for y: float in [0.25, 0.6, 0.95, 1.25, 1.55]: for x: float in [-0.16, 0.0, 0.16]:
		all += 1; var to := h.global_position + Vector3.UP * y + side * x; var from := c + (to - c).limit_length(DressLens.GONE); gone += int(not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, [h.get_rid()])).is_empty())
	return float(gone) / all


## Four pictures of the same moment: with all there is, without the thing, with it once more (leaves sway all the while), and without the thing and the body. How much of the body is seen past the thing, how much of the picture the thing changes, and how large the body is in it.
func _seen(h: Human, n: int) -> Array:
	var rig := h.camera; eye.global_transform = rig.cam.global_transform; eye.fov = rig.cam.fov; get_tree().paused = true; lens._process(0.0); var g: MeshInstance3D = lens._out.get(n); if g == null: get_tree().paused = false; return [0.0, 1.0, 0.0]
	for i in 12: await get_tree().process_frame
	var a := await _look(); var was := g.cast_shadow; _only_shadow(g, true, was); for i in 3: await get_tree().process_frame
	var without := await _look(); _only_shadow(g, false, was); for i in 3: await get_tree().process_frame
	var again := await _look(); _only_shadow(g, true, was); var parts := {}; for p: GeometryInstance3D in h.rig.find_children("*", "GeometryInstance3D", true, false): if p.is_visible_in_tree(): parts[p] = p.cast_shadow; _only_shadow(p, true, p.cast_shadow)
	for i in 4: await get_tree().process_frame
	var empty := await _look(); for p: GeometryInstance3D in parts: _only_shadow(p, false, parts[p])
	_only_shadow(g, false, was); var body := 0; var seen := 0; var changed := 0; var on := Rect2(eye.unproject_position(h.global_position), Vector2.ZERO); for x: float in [-0.7, 0.7]: for z: float in [-0.7, 0.7]: for y: float in [-0.1, 2.0]: on = on.expand(eye.unproject_position(h.global_position + Vector3(x, y, z)))
	for at in range(0, a.size(), 3):
		var by_thing := _apart(a, without, at) > APART and _apart(again, without, at) > APART and _apart(a, again, at) <= APART; changed += int(by_thing)
		if on.has_point(Vector2((at / 3) % SIZE.x, at / 3 / SIZE.x)) and _apart(without, empty, at) > APART: body += 1; seen += int(not by_thing)
	if arg("--out", "") != "": _save("%s/%s_%d.png" % [arg("--out", ""), _called(n), h.player + 1], [a, without])
	get_tree().paused = false; await ticks(2); return [float(seen) / maxi(body, 1), changed * 3.0 / a.size(), body * 3.0 / a.size()]
func _only_shadow(g: GeometryInstance3D, on: bool, was: GeometryInstance3D.ShadowCastingSetting) -> void:
	if was == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: g.visible = not on
	else: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on else was
func _look() -> PackedByteArray: await RenderingServer.frame_post_draw; var im := room.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); return im.get_data()
func _apart(a: PackedByteArray, b: PackedByteArray, at: int) -> int: return maxi(absi(a[at] - b[at]), maxi(absi(a[at + 1] - b[at + 1]), absi(a[at + 2] - b[at + 2])))
func _save(to: String, all: Array) -> void:
	var sheet := Image.create_empty(SIZE.x * all.size(), SIZE.y, false, Image.FORMAT_RGB8); for i in all.size(): sheet.blit_rect(Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8, all[i]), Rect2i(Vector2i.ZERO, SIZE), Vector2i(SIZE.x * i, 0))
	DirAccess.make_dir_recursive_absolute(to.get_base_dir()); sheet.save_png(to)


func _cover() -> void:
	get_tree().root.disable_3d = true; if has_node("Cover"): return
	var l := CanvasLayer.new(); l.name = "Cover"; l.layer = 128; l.process_mode = PROCESS_MODE_ALWAYS; add_child(l); var c := ColorRect.new(); c.color = Color(0.35, 0.37, 0.40); c.set_anchors_preset(Control.PRESET_FULL_RECT); l.add_child(c)
