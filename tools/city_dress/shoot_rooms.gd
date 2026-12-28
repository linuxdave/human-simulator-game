extends Node3D
## Takes the pictures of the shops that are seen behind the panes of New Nibbling: the walls (rooms.webp), and what stands before them, people and lamps (stock.webp, laid over with its alpha multiplied in).
## Built by pieces_room.py, packed by pack_pieces.gd. 256 points a metre; shaders/city_shops.gdshaderinc puts each picture back where it stood.
## Godot --path . --windowed --resolution 320x200 res://tools/city_dress/shoot_rooms.tscn [-- see out.jpg]
const KINDS := ["books", "jars", "boxes", "kitchen", "green", "clothes", "gallery", "laundry", "fine", "workshop", "music", "bakery", "curios", "fish", "barber", "wool", "toys", "pets"]
const LAMPS := ["tin", "ball", "straw", "paper", "crown", "factory", "shade", "bulbs"]
const WIDE := 2048
const WALL := 848					# 3.3125 m
const STAND := 512					# 2 m, six centimetres of it below the floor
const FINE := 2						# taken twice as large
const FROM := "res://.godot/city_build/rooms/room_%s.res"
## Behind the counter: what they do, how far into it, and which way they look. Then those who have come to buy something, most of them seen from behind.
const DOES := [["talk", 0.8, 0.0], ["wait", 1.2, 0.1], ["listen", 0.6, -0.1], ["laugh", 0.9, 0.2], ["talk", 2.1, -0.2], ["look", 1.0, 0.15], ["wait", 3.0, -0.15], ["listen", 2.0, 0.0],
	["look", 0.5, 2.7], ["wait", 0.4, 3.3], ["phone", 1.4, 2.2], ["listen", 1.1, 4.0], ["look", 1.7, 3.0], ["wait", 2.4, 2.4], ["talk", 1.5, 1.7], ["listen", 2.6, -1.7],
	["phone", 2.8, 3.9], ["look", 2.6, 3.5], ["wait", 1.9, 2.9], ["talk", 0.4, 2.0], ["listen", 0.2, 2.6], ["wait", 3.6, 3.4], ["look", 2.1, -2.6], ["listen", 3.1, 3.7]]
var view := SubViewport.new()
var cam := Camera3D.new()
var env := Environment.new()
var mats := {}
var stage := Node3D.new()


func _ready() -> void:
	RenderingServer.global_shader_parameter_set("snow", 0.0); RenderingServer.global_shader_parameter_set("lights_on", 1.0); view.own_world_3d = true; view.msaa_3d = Viewport.MSAA_4X; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.positional_shadow_atlas_size = 8192; add_child(view); view.add_child(stage); view.add_child(cam)
	env.background_mode = Environment.BG_CLEAR_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(1.0, 0.98, 0.95); env.ambient_light_energy = 0.50; env.sky = Sky.new(); var over := ProceduralSkyMaterial.new(); over.sky_top_color = Color(0.95, 0.93, 0.90); over.sky_horizon_color = Color(0.62, 0.60, 0.57); over.ground_horizon_color = Color(0.44, 0.40, 0.36); over.ground_bottom_color = Color(0.20, 0.17, 0.15); over.sun_angle_max = 0.0; env.sky.sky_material = over; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; env.ssao_enabled = true; env.ssao_radius = 0.5; env.ssao_intensity = 2.2
	var we := WorldEnvironment.new(); we.environment = env; view.add_child(we); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.near = 0.05; cam.far = 14.0; var black := ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGB8))
	for part: String in ["book", "leaf", "print"]: var m: ShaderMaterial = DressCells.material(part).duplicate(); m.set_shader_parameter("lamp_map", black); mats[part] = m
	for i in 7: _bulb(Vector3(-4.8 + 1.6 * i, 2.86, 1.55), 1.15, 5.5, true)
	for i in 4: _bulb(Vector3(-4.5 + 3.0 * i, 1.0, 5.0), 1.9, 9.0, false)
	var t := Time.get_ticks_msec(); var walls := Image.create_empty(WIDE, WALL * KINDS.size(), false, Image.FORMAT_RGB8); var stock := Image.create_empty(WIDE, STAND * (KINDS.size() + 4), false, Image.FORMAT_RGBA8)
	view.transparent_bg = false; _aim(WALL, 0.0, 0.0)
	for i in KINDS.size(): _clear(); _place("wall_" + KINDS[i], 0.0); var im := await _take(WALL); im.convert(Image.FORMAT_RGB8); walls.blit_rect(im, Rect2i(0, 0, WIDE, WALL), Vector2i(0, i * WALL))
	view.transparent_bg = true; env.ambient_light_energy = 0.52; _aim(STAND, 8.0, -0.06)
	for i in KINDS.size(): _clear(); _place("desk_" + KINDS[i], -2.0); _place("isle_" + KINDS[i] + "_a", 1.0); _place("isle_" + KINDS[i] + "_b", 3.0); stock.blit_rect(await _take(STAND), Rect2i(0, 0, WIDE, STAND), Vector2i(0, i * STAND))
	RenderingServer.global_shader_parameter_set("lights_on", 0.0)
	for row in 3:
		_clear(); for i in 8: _somebody(row * 8 + i, -3.5 + i)
		stock.blit_rect(await _take(STAND), Rect2i(0, 0, WIDE, STAND), Vector2i(0, (KINDS.size() + row) * STAND))
	RenderingServer.global_shader_parameter_set("lights_on", 1.0); _aim(STAND, 0.0, 0.0); _clear(); for i in LAMPS.size(): _place("lamp_" + LAMPS[i], -3.5 + i)
	stock.blit_rect(await _take(STAND), Rect2i(0, 0, WIDE, STAND), Vector2i(0, (KINDS.size() + 3) * STAND))
	walls.save_webp("res://assets/city_dress/rooms.webp", true, 0.92); stock.save_webp("res://assets/city_dress/stock.webp", true, 0.92); var a := OS.get_cmdline_user_args(); var s := a.find("see")
	if s >= 0:
		var w := walls.duplicate() as Image; w.resize(WIDE / 2, walls.get_height() / 2); w.save_jpg(a[s + 1] + "_walls.jpg", 0.9); var g := Image.create_empty(WIDE, stock.get_height(), false, Image.FORMAT_RGBA8); g.fill(Color(0.45, 0.44, 0.42)); g.blend_rect(stock, Rect2i(Vector2i(), stock.get_size()), Vector2i()); g.convert(Image.FORMAT_RGB8); g.resize(WIDE / 2, stock.get_height() / 2); g.save_jpg(a[s + 1] + "_stock.jpg", 0.9)
	print("ROOMS | %d walls, %d rows of things, %d ms" % [KINDS.size(), KINDS.size() + 4, Time.get_ticks_msec() - t]); get_tree().quit()


func _bulb(at: Vector3, force: float, reach: float, shadow: bool) -> void: var o := OmniLight3D.new(); o.position = at; o.light_energy = force; o.omni_range = reach; o.omni_attenuation = 1.1; o.light_color = Color(1.0, 0.97, 0.92); o.shadow_enabled = shadow; o.shadow_blur = 1.6; o.light_size = 0.06; o.light_specular = 0.6; view.add_child(o)


## high: points of the picture; down: how many degrees the camera looks down; low: where its lower edge is.
func _aim(high: int, down: float, low: float) -> void:
	view.size = Vector2i(WIDE, high) * FINE; cam.size = high / 256.0; var a := deg_to_rad(down); cam.rotation = Vector3(-a, 0, 0); cam.position = Vector3(0, low + high / 512.0, 0) * Vector3(0, 1.0 / cos(a), 0) + cam.basis.z * 7.0


func _clear() -> void: for n in stage.get_children(): n.free()


func _place(what: String, x: float) -> void:
	var m: ArrayMesh = load(FROM % what); if m == null: push_error("no " + what); return
	for i in m.get_surface_count(): m.surface_set_material(i, mats[m.surface_get_name(i)])
	var o := MeshInstance3D.new(); o.mesh = m; o.position.x = x; o.lod_bias = 64.0; stage.add_child(o)


func _somebody(i: int, x: float) -> void:
	var c: Array = MuseCrowd.CAST[(i * 7 + 3) % MuseCrowd.CAST.size()]; var crowd := MuseCrowd.new(); var size: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/people.json")); crowd.eyes = Marker3D.new(); stage.add_child(crowd.eyes); var p := MuseCitizen.new(); p.process_mode = Node.PROCESS_MODE_DISABLED; stage.add_child(p); var does: Array = DOES[i]
	p.setup(crowd, { "who": c[0], "name": c[1], "walk": c[2], "do": MuseCitizen.OFTEN, "k": c[8] }, size[c[0]]); crowd._dress(p, c, i); p.position = Vector3(x, 0, 0); p.rotation.y = does[2]; p.ap.play(does[0] if p.ap.has_animation(does[0]) else "wait"); p.ap.advance(does[1]); crowd.free()


func _take(high: int) -> Image:
	for f in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var im := view.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(WIDE, high, Image.INTERPOLATE_LANCZOS); return im
