extends Node3D
## Photographs what lies about, from above: five metres by five (pieces_drop.py), 2048 points across, with nothing behind it. drops.py makes a layer of the ground's book of it.
## Godot --path . --windowed --resolution 320x200 res://tools/city_dress/shoot_drops.tscn
const SIDE := 5.0
const WIDE := 2048

func _ready() -> void:
	RenderingServer.global_shader_parameter_set("snow", 0.0); RenderingServer.global_shader_parameter_set("lights_on", 0.0); var view := SubViewport.new(); view.own_world_3d = true; view.msaa_3d = Viewport.MSAA_4X; view.transparent_bg = true; view.size = Vector2i.ONE * WIDE * 2; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.positional_shadow_atlas_size = 4096; add_child(view)
	var env := Environment.new(); env.background_mode = Environment.BG_CLEAR_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color.WHITE; env.ambient_light_energy = 0.62; env.sky = Sky.new(); env.sky.sky_material = ProceduralSkyMaterial.new(); env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; env.ssao_enabled = true; env.ssao_radius = 0.08; env.ssao_intensity = 1.6; var we := WorldEnvironment.new(); we.environment = env; view.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-62, 35, 0); sun.light_energy = 0.42; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 12.0; view.add_child(sun); var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = SIDE; cam.near = 0.05; cam.far = 8.0; cam.position = Vector3(0, 4, 0); cam.rotation_degrees = Vector3(-90, 0, 0); view.add_child(cam)
	var black := ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGB8)); var m: ArrayMesh = load("res://.godot/city_build/rooms/room_drop.res")
	for i in m.get_surface_count(): var mat: ShaderMaterial = DressCells.material(m.surface_get_name(i)).duplicate(); mat.set_shader_parameter("lamp_map", black); m.surface_set_material(i, mat)
	for x in [-1, 0, 1]: for z in [-1, 0, 1]: var o := MeshInstance3D.new(); o.mesh = m; o.position = Vector3(x * SIDE, 0, z * SIDE); o.lod_bias = 64.0; view.add_child(o)
	for f in 8: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var im := view.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(WIDE, WIDE, Image.INTERPOLATE_LANCZOS); im.save_png("res://.godot/city_build/drops.png"); print("DROPS | photographed"); get_tree().quit()
