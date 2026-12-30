extends "res://tests/run_tests.gd"
## Otto's friends side by side in the light of the game, for whoever wants to look at them. With a window, once:
##   Godot --windowed --resolution 1600x900 --path . res://tests/v26/friends_look.tscn -- --test-save --into /somewhere/ [--only row,night,close,inside,poses,faces,things] [--who dax,ciaran]
const WHO := ["ciaran", "dax", "roland", "otto", "turtle", "ottobot"]
const HOURS := { "day": 12.5, "evening": 19.4, "night": 23.0, "morning": 8.0 }
var into := "user://"
var there: Array[Person] = []
var at := Vector3.ZERO				# the middle of the row
var way := Vector3.RIGHT			# along it, to their left
var out := Vector3.BACK				# where they look


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if not a.has("--test-save"): print("Run with --test-save, so that the real save is left alone."); get_tree().quit(2); return
	if a.has("--into"): into = a[a.find("--into") + 1]
	_wipe(); Save.state = Save.fresh(); Save.state.settings.mood = "morning"; Save.state.settings.snow = "off"; if a.has("--quality"): Save.state.settings.quality = a[a.find("--quality") + 1]
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; Quality.hold = true; var t0 := Time.get_ticks_msec(); main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame
	while not main.ready_to_play: await get_tree().process_frame
	h = main.human; main.play(); main.camera._blend = 1.0; main.ui.visible = false; hush(true); print("built in %d ms" % (Time.get_ticks_msec() - t0)); await on_prom(34.0, 6.6); var who: PackedStringArray = a[a.find("--who") + 1].split(",") if a.has("--who") else PackedStringArray(WHO)
	out = north(); way = Vector3.UP.cross(out); at = h.global_position + north() * 4.0; at.y = main._floor(at.x, at.z).y; h.put(at - out * 24.0 + Vector3.UP * 0.1); h.visible = false; h.puppet = { "move": Vector3.ZERO }
	for id in who: if ResourceLoader.exists("res://assets/friends/%s.gltf" % id): await stand(id)
	await stand("amara"); place(); await ticks(10); var only: PackedStringArray = a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray()
	for m: Dictionary in get_method_list(): if String(m.name).begins_with("pic_") and (only.is_empty() or only.has(String(m.name).trim_prefix("pic_"))): print("PICTURE ", m.name); await call(m.name)
	_wipe(); OS.kill(OS.get_process_id())


func stand(id: String) -> void:
	var p := Person.new(); main.crowd.add_child(p); p.setup(main.crowd, { "who": id, "name": id.capitalize(), "do": ["stand"] }, Person.sizes()[id]); p.set_process(false); there.append(p)
	if p.face == null: return
	for g: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):		# how much there is of him from near and from afar
		for i in g.mesh.get_surface_count():
			var q := RenderingServer.mesh_get_surface(g.mesh.get_rid(), i); var far: PackedStringArray = []; var wide := 2 if q.vertex_count <= 65536 else 4
			for l: Dictionary in q.get("lods", []): far.append("%d from %.3f" % [l.index_data.size() / wide / 3, l.edge_length])
			print("%s %s: %d triangles; %s" % [id, g.name, q.index_count / 3, ", ".join(far)])
func place(gap := 0.95) -> void:
	for i in there.size(): var p := there[i]; p.global_position = at + way * (i - (there.size() - 1) * 0.5) * gap; p.global_position.y = main._floor(p.global_position.x, p.global_position.z).y; p.yaw = atan2(out.x, out.z); p.rotation.y = p.yaw; pose(p, "stand", 0.6)
func pose(p: Person, clip: String, t: float) -> void: p.play(clip, 0.0); p.ap.seek(t, true); p.ap.advance(0.0)


func hour(q: String) -> void:
	main.world.mood.current = "hour"; Save.state.settings.mood = "hour"
	for i in 2: main.world.mood.show_hour(HOURS[q], true)
	for i in 45: await get_tree().process_frame		# the light of the sky comes a little later than the sky
func snap(name_: String, from: Vector3, to: Vector3, fov := 30.0, settle := 8) -> void:
	main.camera.view({ "from": from, "to": to, "fov": fov }); main.camera._blend = 1.0; main.camera.cam.fov = fov; main.camera.cam.look_at_from_position(from, to)
	for i in settle: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(into + name_ + ".png")


## All of them in a row, with somebody grown up beside them.
func pic_row() -> void:
	for q: String in ["day", "evening"]: await hour(q); await snap("row_" + q, at + out * 7.5 + Vector3.UP * 1.1, at + Vector3.UP * 0.72, 34.0, 20)
	await hour("day"); await snap("row_side", at + out * 5.0 + way * 5.0 + Vector3.UP * 1.3, at + Vector3.UP * 0.65, 34.0, 12); await snap("row_back", at - out * 7.0 + Vector3.UP * 1.3, at + Vector3.UP * 0.65, 34.0, 12)
func pic_night() -> void: await hour("night"); await snap("row_night", at + out * 7.5 + Vector3.UP * 1.1, at + Vector3.UP * 0.72, 34.0, 20)


## Face to face, from the front, from the side, and the whole of him.
func pic_close() -> void:
	for q: String in ["day", "evening"]:
		await hour(q)
		for p in there:
			if p.face == null: continue
			var m := p.global_position + Vector3.UP * p.tall * 0.76; var id := String(p.d.who); await snap("close_%s_%s" % [id, q], m + out * 2.0 + Vector3.UP * 0.02, m, 24.0, 10)
			for i: float in [1.0, -1.0]: var f := p.face._head.global_basis.z.slide(Vector3.UP).normalized(); var c := p.face._head.global_transform * Vector3(0, 0.13, 0.06); await snap("%s_%s_%s" % ["left" if i > 0.0 else "right", id, q], c + f.rotated(Vector3.UP, i * 0.8) * 1.45, c, 24.0, 6)		# from both sides of where he looks
			if q == "day": await snap("top_%s" % id, m + out * 1.35 + Vector3.UP * 1.05, m + Vector3.UP * 0.05, 26.0, 6); await snap("topback_%s" % id, m - out * 1.25 + Vector3.UP * 1.05, m + Vector3.UP * 0.05, 26.0, 6)		# as somebody taller sees them
			if q == "day": await snap("side_%s" % id, m + (out + way * 0.9).normalized() * 2.0 + Vector3.UP * 0.05, m, 24.0, 6); await snap("body_%s" % id, p.global_position + out * 3.6 + way * 0.7 + Vector3.UP * 0.95, p.global_position + Vector3.UP * p.tall * 0.51, 24.0, 6); await snap("back_%s" % id, m - out * 2.0 + way * 0.5 + Vector3.UP * 0.05, m, 24.0, 6)


## The movements in which something could go wrong with a head this large.
func pic_poses() -> void:
	await hour("day")
	for p in there:
		if p.face == null: continue
		var id := String(p.d.who); var k := 0
		for c: Array in [["stand", 1.0], ["wait", 3.0], ["look", 2.5], ["talk", 2.0], ["talk", 5.5], ["wave", 0.4], ["wave", 0.9], ["laugh", 1.5], ["laugh_big", 2.0], ["happy", 1.5], ["walk_happy", 0.25], ["walk_happy", 0.75], ["run", 0.2], ["sit", 1.0], ["dance_chicken", 2.0], ["dance_chicken", 5.0], ["scared", 1.5], ["get_up", 2.0], ["phone", 1.5], ["sip_coffee", 1.5]]:
			pose(p, c[0], c[1]); await snap("pose_%s_%02d_%s" % [id, k, c[0]], p.global_position + out * 3.6 + way * 1.3 + Vector3.UP * 1.0, p.global_position + Vector3.UP * 0.62, 26.0, 3); k += 1
		pose(p, "stand", 0.6)


## What they hold in their hands.
const THINGS := { "ciaran": ["wand"], "dax": ["pad"], "roland": ["comb", "scissors"], "otto": ["lollipop"], "turtle": ["shell"] }
func pic_things() -> void:
	await hour("day")
	for p in there:
		var id := String(p.d.who); if not THINGS.has(id): continue
		for t: String in THINGS[id]:
			var left := t in ["pad", "shell"]; var o := FriendHand.give(p, t, left); print("%s holds %s: %s" % [id, t, o != null]); var k := 0
			for c: Array in [["stand", 1.0], ["wait", 3.0], ["talk", 2.0], ["wave", 0.6]]:
				pose(p, c[0], c[1]); await snap("thing_%s_%s_%d" % [id, t, k], p.global_position + out * 2.7 + (way if left else -way) * 1.2 + Vector3.UP * 0.95, p.global_position + Vector3.UP * 0.62, 28.0, 4); k += 1
			var f := o.global_position; await snap("thing_%s_%s_near" % [id, t], f + out * 0.9 + (way if left else -way) * 0.35 + Vector3.UP * 0.3, f, 30.0, 4); FriendHand.take(p, left)
		pose(p, "stand", 0.6)


## In a shop, where most of them work: only the lamp of the room, and what comes in at the door.
func pic_inside() -> void:
	var r: NibbleShops.Room = main.muse_city.fun.shops.shop("barber"); var was := [at, way, out]; h.put(r.global_transform * Vector3(0, 0.1, -r.deep * 0.3)); await ticks(20)
	for i in 600: if r.look == null: await get_tree().physics_frame
	for q: String in ["day", "night"]:
		await hour(q); await ticks(40); at = r.global_transform * Vector3(0, 0.02, -r.deep * 0.55); out = r.global_basis.z; way = Vector3.UP.cross(out); var kids := there.filter(func(p: Person) -> bool: return p.face != null)
		for p in there: p.visible = p.face != null
		for i in kids.size(): var p: Person = kids[i]; p.global_position = at + way * (i - (kids.size() - 1) * 0.5) * minf(0.72, (r.wide - 1.2) / maxf(kids.size() - 1, 1)); p.yaw = atan2(out.x, out.z); p.rotation.y = p.yaw; pose(p, "stand", 0.6 + i * 0.7)
		await snap("inside_%s" % q, r.global_transform * Vector3(0, 1.25, -0.25), at + Vector3.UP * 0.85, 48.0, 30)
		for p: Person in kids: var m := p.global_position + Vector3.UP * p.tall * 0.76; await snap("inside_%s_%s" % [q, p.d.who], m + out * 1.5 + Vector3.UP * 0.25, m, 30.0, 6)
	for p in there: p.visible = true
	at = was[0]; way = was[1]; out = was[2]; h.put(at - out * 24.0 + Vector3.UP * 0.1); place(); await ticks(10)


## Every face he can make.
func pic_faces() -> void:
	await hour("day")
	for p in there:
		if p.face == null: continue
		var m := p.global_position + Vector3.UP * p.tall * 0.76; var id := String(p.d.who); var f := p.face; f.rest()
		for s: String in f._at: f.rest(); f.skin.set_blend_shape_value(f._at[s], 1.0); await snap("face_%s_%s" % [id, s], m + out * 1.7, m, 24.0, 3); f.skin.set_blend_shape_value(f._at[s], 0.0)
		for s: String in FriendFace.MOODS:
			f.rest(); f.mood(s, 99.0); f._blink = 50.0
			for i in 40: f.live(0.03, false, m + out * 2.0)
			await snap("mood_%s_%s" % [id, s], m + out * 1.7, m, 24.0, 3)
		f.mood("")
		for i in 30: f.live(0.03, true, m + out * 2.0)
		await snap("mood_%s_talks" % id, m + out * 1.7, m, 24.0, 3); f.rest()
