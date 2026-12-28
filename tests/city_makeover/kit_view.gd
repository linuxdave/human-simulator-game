extends Node3D
## A street of every house front and every shop front there is, under the light of the game, without the game. Pictures for the eye; nothing is judged here.
## godot --path . res://tests/city_makeover/kit_view.tscn -- --out <folder> [--hour 9.5] [--only designs,shops,...]
var out := ""
var mood: Mood
var tris := 0
var made := {}


func arg(name_: String, or_ := "") -> String: var a := OS.get_cmdline_user_args(); var i := a.find("--" + name_); return a[i + 1] if i >= 0 and i + 1 < a.size() else or_


func _ready() -> void:
	out = arg("out", "user://"); var w := World.new(); mood = Mood.new(); add_child(mood); mood.setup(w); mood.apply("morning"); mood.current = ""; mood.show_hour(float(arg("hour", "9.5")), true); mood.sun.rotation_degrees = Vector3(-42, float(arg("sun", "35")), 0)
	if arg("goods") != "": await _goods(); w.free(); get_tree().quit(); return
	if arg("cars") != "": await _cars(); w.free(); get_tree().quit(); return
	if arg("block") != "": await _block(arg("block")); w.free(); get_tree().quit(); return
	var t := Time.get_ticks_usec(); var x := 0.0; var i := 0; var designs: Array = MuseFronts.DESIGNS.keys(); var grounds := MuseShops.KINDS; var tones := [[Color("a8553c"), Color("d8cdb8"), Color("1f4a44"), Color("b23a2e")], [Color("8a4634"), Color("e4dccb"), Color("23365c"), Color("2f6b4f")], [Color("d9cdb6"), Color("e8e0d0"), Color("6b2430"), Color("7a1f2b")], [Color("e4e2d6"), Color("e4e2d6"), Color("203a34"), Color("c98a1f")], [Color("e0a63f"), Color("f1eadb"), Color("2f6b8a"), Color("c7472e")], [Color("d8cfc0"), Color("efe8da"), Color("12181c"), Color("b23a2e")], [Color("b9b3a8"), Color("d5d0c6"), Color("26313a"), Color("2f6b8a")], [Color("9a4b38"), Color("ece4d4"), Color("7d2f26"), Color("d9a02e")], [Color("6e3a30"), Color("cfc4b0"), Color("2c4a5c"), Color("3d6b3a")], [Color("c9bfa8"), Color("e0d8c4"), Color("3a2a1c"), Color("51336b")]]
	for d: String in designs:
		var g: String = grounds[i % grounds.size()]; var c: Array = tones[i]; var wide := 7.0; _house(Vector3(x + wide * 0.5, 0, 0), wide, d, 3 + i % 2, g, [-1, 0, 1][i % 3], ["striped", "", "plain", "round"][i % 4], c, i, false); x += wide; i += 1
	print("KIT | near: %d fronts, %d triangles, %d ms" % [i, tris, (Time.get_ticks_usec() - t) / 1000]); tris = 0; t = Time.get_ticks_usec(); x = 0.0; i = 0
	for d: String in designs: _house(Vector3(x + 3.5, 0, 40.0), 7.0, d, 3 + i % 2, grounds[i % grounds.size()], [-1, 0, 1][i % 3], ["striped", "", "plain", "round"][i % 4], tones[i], i, true); x += 7.0; i += 1
	print("KIT | far: %d fronts, %d triangles, %d ms" % [i, tris, (Time.get_ticks_usec() - t) / 1000]); var k := MuseKit.new(); k.use(MuseSkin.SETTS_ZIGZAG); k.face(Vector3(-30, 0, 4), Vector3(140, 0, 0), Vector3(0, 0, -6)); k.use(MuseSkin.ASHLAR); k.block(Vector3(-30, -0.12, 4), Vector3(110, 0.0, 4.3)); k.use(MuseSkin.DIRT, MuseSkin.OWN, Color(0.3, 0.3, 0.31)); k.face(Vector3(-30, -0.1, 34), Vector3(140, 0, 0), Vector3(0, 0, -30)); k.face(Vector3(-30, 0, 41), Vector3(140, 0, 0), Vector3(0, 0, -7)); var m := MeshInstance3D.new(); m.mesh = k.mesh(); m.set_instance_shader_parameter("own", 0.3); add_child(m); MuseSkin.material().set_shader_parameter("street", 0.0)
	var cam := Camera3D.new(); cam.far = 400.0; add_child(cam); cam.current = true; for q in 40: await get_tree().process_frame
	var shots := []; var only := arg("only", ""); for q in 10: shots.append(["shop_%d" % q, Vector3(q * 7.0 + 3.5 + 1.6, 1.7, 7.2), Vector3(q * 7.0 + 3.5, 2.35, 0), 62.0]); shots.append(["house_%d" % q, Vector3(q * 7.0 + 3.5 - 5.5, 6.5, 19.0), Vector3(q * 7.0 + 3.5, 8.2, 0), 50.0])
	shots.append(["street_a", Vector3(-4.0, 1.75, 5.2), Vector3(16, 4.6, 0.5), 65.0]); shots.append(["street_b", Vector3(74.0, 1.75, 5.2), Vector3(50, 4.6, 0.5), 65.0]); shots.append(["far", Vector3(35, 9, 78), Vector3(35, 8, 40), 60.0]); shots.append(["row", Vector3(35, 14, 46), Vector3(35, 8, 0), 60.0])
	for s: Array in shots:
		if only != "" and not Array(only.split(",")).any(func(p: String) -> bool: return String(s[0]).begins_with(p)): continue
		cam.fov = s[3]; cam.look_at_from_position(s[1], s[2]); for q in 12: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out.path_join(s[0] + ".png"))
	print("KIT | done"); MuseSkin.forget(); w.free(); get_tree().quit()


func _house(at: Vector3, w: float, design: String, floors: int, ground: String, door: int, awning: String, c: Array, n: int, far: bool) -> void:
	for k: MuseKit in [MuseShops.lay(ground, w, Vector2.ZERO, door, awning, far), MuseFronts.lay(design, w, floors, Vector2.ZERO, far)]:
		tris += k.idx.size() / 3 + k.gi.size() / 3; var m := MeshInstance3D.new(); m.mesh = k.mesh(); m.position = at; add_child(m); m.set_instance_shader_parameter("wall", c[0]); m.set_instance_shader_parameter("trim", c[1]); m.set_instance_shader_parameter("wood", c[2]); m.set_instance_shader_parameter("cloth", c[3]); m.set_instance_shader_parameter("shop", float(int(arg("first", "0")) + n)); m.set_instance_shader_parameter("own", n * 0.137)


## One block of the city with the tower in its middle, where it stands in the game: --block -1,0
func _block(id: String) -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = 20261226; var gen := MuseCityGenerator.new(); var plans := MuseCityPlan.blocks(dice, gen._district_at); gen.free(); var turns := {}; var it: MuseBlock
	for b in plans: var m := MuseBlock.make(b, turns); if b.id == id: it = m
	var t := Time.get_ticks_msec(); MuseBlock.stock([it] as Array[MuseBlock]); print("KIT | laid in %d ms" % (Time.get_ticks_msec() - t)); t = Time.get_ticks_msec(); it.stand(self); print("KIT | stands in %d ms, %d fronts, %d solids, %d windows to fill" % [Time.get_ticks_msec() - t, it.fronts().size(), it.solid.get_shape_owners().size(), it.slots.size()])
	var near := 0; for m: MeshInstance3D in it.get_node("Fronts").get_children(): for q in m.mesh.get_surface_count(): near += (m.mesh as ArrayMesh).surface_get_array_index_len(q) / 3
	for n: String in ["Ground", "Far"]: var c := 0; var m: Mesh = (it.get_node(n) as MeshInstance3D).mesh; for q in m.get_surface_count(): c += (m as ArrayMesh).surface_get_array_index_len(q) / 3; print("KIT | %s: %d triangles" % [n, c])
	print("KIT | near: %d triangles; %s" % [near, it.plan]); for h: Dictionary in it.ring.houses: print("KIT | house %d x%+.1f w%.1f %s %d floors, %s, %s, roof %.1f, core %s" % [h.side, h.x, h.w, h.design, h.floors, h.ground, MuseTrades.ALL[h.trade][MuseTrades.NAME], h.roof, MuseCityPlan.core(it.plan)])
	var b: Dictionary = it.plan; var core := MuseCityPlan.core(b); MuseSkin.tower(MuseTowers.skyline([b]))
	var road := MeshInstance3D.new(); var sheet := PlaneMesh.new(); sheet.size = Vector2(200, 200); road.mesh = sheet; road.material_override = MuseSkin.road(); road.position = Vector3(b.at.x, 3.31, b.at.z); add_child(road)
	var cam := Camera3D.new(); cam.far = 600.0; add_child(cam); cam.current = true; for q in 40: await get_tree().process_frame
	var only := arg("only", ""); var o: Vector3 = Vector3(b.at.x, 3.39, b.at.z)
	for s: Array in [["south_a", Vector3(-25, 1.65, 23.5), Vector3(2, 4.6, 14), 66.0], ["south_b", Vector3(25, 1.65, 23.5), Vector3(-2, 4.6, 14), 66.0], ["south_c", Vector3(0, 1.65, 28.0), Vector3(0, 5.0, 14), 72.0], ["east_a", Vector3(27.5, 1.65, 18), Vector3(18, 4.6, -3), 66.0], ["east_b", Vector3(28.0, 1.65, -18), Vector3(18, 4.6, 3), 66.0], ["north_a", Vector3(25, 1.65, -23.5), Vector3(-2, 4.6, -14), 66.0], ["north_b", Vector3(-25, 1.65, -23.5), Vector3(2, 4.6, -14), 66.0], ["west_a", Vector3(-27.5, 1.65, -18), Vector3(-18, 4.6, 3), 66.0], ["west_b", Vector3(-27.5, 1.65, 18), Vector3(-18, 4.6, -3), 66.0], ["corner_se", Vector3(31, 1.65, 27), Vector3(15, 5.5, 11), 60.0], ["corner_nw", Vector3(-31, 1.65, -27), Vector3(-15, 5.5, -11), 60.0], ["air_se", Vector3(42, 34, 44), Vector3(2, 8, 2), 55.0], ["air_nw", Vector3(-42, 34, -44), Vector3(-2, 8, -2), 55.0], ["far_se", Vector3(80, 25, 84), Vector3(2, 10, 2), 32.0], ["alley_w", Vector3(-21.5, 1.6, float(arg("alley", "0"))), Vector3(-10, 3.0, float(arg("alley", "0"))), 72.0], ["alley_e", Vector3(21.5, 1.6, float(arg("alley", "0"))), Vector3(10, 3.0, float(arg("alley", "0"))), 72.0]]:
		if only != "" and not Array(only.split(",")).any(func(p: String) -> bool: return String(s[0]).begins_with(p)): continue
		cam.fov = s[3]; cam.look_at_from_position(o + s[1], o + s[2]); for q in 12: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out.path_join(s[0] + ".png"))
	print("KIT | done"); MuseBlock.forget(); MuseSkin.forget()



## What lies in the windows, one kind after the other, on a plain stage: --goods all
func _goods() -> void:
	var kinds: Array[String] = []; for q: Array in MuseTrades.ALL: if q[MuseTrades.GOODS] != "" and not kinds.has(q[MuseTrades.GOODS]): kinds.append(q[MuseTrades.GOODS])
	var cam := Camera3D.new(); cam.fov = 50.0; add_child(cam); cam.current = true; var dice := RandomNumberGenerator.new(); var total := 0
	for i in kinds.size():
		var k := MuseKit.new(); k.use(MuseSkin.PLANKS, MuseSkin.OWN, Color(0.40, 0.28, 0.18)); k.block(Vector3(-1.3, -0.4, -0.5), Vector3(1.3, 0.0, 0.5)); k.use(MuseSkin.SMOOTH, MuseSkin.OWN, Color(0.40, 0.44, 0.46)); k.block(Vector3(-1.4, -0.4, -0.62), Vector3(1.4, 2.5, -0.52)); var was := k.idx.size(); dice.seed = i + 5; MuseGoods.fill(k, Transform3D(), 2.5, 0.88, 2.3, kinds[i], dice)
		var m := MeshInstance3D.new(); m.mesh = k.mesh(); m.position = Vector3(i * 6.0, 0, 0); add_child(m); total += (k.idx.size() - was) / 3; print("KIT | %s: %d triangles" % [kinds[i], (k.idx.size() - was) / 3])
	print("KIT | %d kinds, %d triangles" % [kinds.size(), total]); for q in 30: await get_tree().process_frame
	var only := arg("only", "")
	for i in kinds.size():
		if only != "" and not Array(only.split(",")).has(kinds[i]): continue
		cam.look_at_from_position(Vector3(i * 6.0 - 0.5, 1.45, 2.9), Vector3(i * 6.0, 0.95, 0)); for q in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out.path_join("goods_%02d_%s.png" % [i, kinds[i]]))
	print("KIT | done"); MuseSkin.forget()


## The cars of the city side by side on the road: --cars all
func _cars() -> void:
	var road := MeshInstance3D.new(); var sheet := PlaneMesh.new(); sheet.size = Vector2(80, 60); road.mesh = sheet; road.material_override = MuseSkin.road(); road.position = Vector3(0, 0, 0); add_child(road); var looks: Array[MuseCars.Look] = []
	for i in MuseCars.NAMES.size():
		var o := MuseCars.Look.build(i, Color(MuseCars.PAINTS[[0, 1, 3, 4, 5, 9, 2][i]]), Color("e8e0cc"), 12 if i == MuseCars.VAN else 3); o.position = Vector3((i - 3) * 3.4, 0.01, 0); add_child(o); looks.append(o); o.body.set_instance_shader_parameter("aboard", float(i + 1)); o.body.set_instance_shader_parameter("going", 1.0); o.roll(0.2, 0.25 if i % 2 else 0.0)
		var n := 0; for q in o.body.mesh.get_surface_count(): n += (o.body.mesh as ArrayMesh).surface_get_array_index_len(q) / 3
		print("KIT | %s: %d triangles, box %s" % [MuseCars.NAMES[i], n, o.body.mesh.get_aabb()])
	looks[1].swing(-1, -0.9); looks[5].swing(1, 0.9); var cam := Camera3D.new(); cam.far = 400.0; add_child(cam); cam.current = true; for q in 40: await get_tree().process_frame
	var shots := [["cars_front", Vector3(-6, 2.6, -11), Vector3(0, 0.6, 0), 60.0], ["cars_back", Vector3(7, 2.4, 11), Vector3(0, 0.6, 0), 60.0], ["cars_top", Vector3(0, 13, -9), Vector3(0, 0.5, 0), 60.0]]
	for i in 7: var x := (i - 3) * 3.4; shots.append(["car_%d" % i, Vector3(x - 3.0, 1.55, -4.6), Vector3(x + 0.1, 0.62, -0.3), 48.0]); shots.append(["rear_%d" % i, Vector3(x + 2.9, 1.7, 4.4), Vector3(x, 0.62, 0.3), 50.0])
	var only := arg("only", "")
	for s: Array in shots:
		if only != "" and not Array(only.split(",")).any(func(p: String) -> bool: return String(s[0]).begins_with(p)): continue
		for i in 7: looks[i].visible = not String(s[0]).begins_with("car_") and not String(s[0]).begins_with("rear_") or String(s[0]).ends_with(str(i))
		cam.fov = s[3]; cam.look_at_from_position(s[1], s[2]); for q in 12: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out.path_join(s[0] + ".png"))
	print("KIT | done"); MuseCars.forget(); MuseSkin.forget()
