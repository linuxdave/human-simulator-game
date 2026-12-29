extends Node
## Takes the pictures that hang in the doors of The Unplace. It runs the real game, stands in every door in turn, looks out of its front, and keeps 140 by 100 degrees of what it sees (see shaders/un_door.gdshader).
## Godot --windowed --path . res://tools/unplace/views.tscn -- --test-save [name name ...]
const FACE := 1536
const SIZE := Vector2i(2048, 1464)
const SIDES := [Vector3.ZERO, Vector3(0, -PI / 2, 0), Vector3(0, PI / 2, 0), Vector3(PI / 2, 0, 0), Vector3(-PI / 2, 0, 0)]		# ahead, right, left, up, down
const LAY := "shader_type canvas_item; uniform sampler2D f0 : filter_linear; uniform sampler2D f1 : filter_linear; uniform sampler2D f2 : filter_linear; uniform sampler2D f3 : filter_linear; uniform sampler2D f4 : filter_linear;
vec2 on(float x, float y) { return vec2(x, -y) * 0.5 + 0.5; }
void fragment() { float a = radians((UV.x - 0.5) * 140.0), b = radians((0.5 - UV.y) * 100.0); vec3 d = vec3(sin(a) * cos(b), sin(b), -cos(a) * cos(b)), m = abs(d); vec3 c;
	if (m.z >= m.x && m.z >= m.y) c = texture(f0, on(d.x / -d.z, d.y / -d.z)).rgb; else if (m.x >= m.y) c = d.x > 0.0 ? texture(f1, on(d.z / d.x, d.y / d.x)).rgb : texture(f2, on(-d.z / -d.x, d.y / -d.x)).rgb; else c = d.y > 0.0 ? texture(f3, on(d.x / d.y, d.z / d.y)).rgb : texture(f4, on(d.x / -d.y, -d.z / -d.y)).rgb;
	COLOR = vec4(c, 1.0); }"
var main: Main
var eye := SubViewport.new()
var cam := Camera3D.new()


func _ready() -> void:
	Save.folder = "user://test-saves/views"; Save.state = Save.fresh(); Save.dirty = false		# a new game each time, and nobody's save is read or written
	Save.state.settings.snow = "off"; Save.state.settings.mood = "morning"; Quality.hold = true; Quality.level = "high"; main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame
	while not main.ready_to_play: await get_tree().process_frame
	main.play(); main.ui.visible = false; main.human.visible = false; for p: Pet in main.pets.values(): p.visible = false
	eye.size = Vector2i(FACE, FACE); eye.msaa_3d = Viewport.MSAA_4X; eye.render_target_update_mode = SubViewport.UPDATE_ALWAYS; eye.positional_shadow_atlas_size = 4096; add_child(eye); eye.add_child(cam); cam.fov = 90.0; cam.near = 0.05; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cam.current = true
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--")); var all := main.unplace.life.doors.duplicate(); all["woods"] = main.unplace.woods.door
	for id: String in ["foyer", "wings", "sky", "herd", "tea", "choir", "bed", "woods"]: if only.is_empty() or only.has(id): await _take(id, all[id])
	if only.is_empty() or only.has("tomorrow"): await _tomorrow()
	get_tree().quit()


## The picture on Madame Undercoat's easel: the first evening there is ever going to be, as it looks from the opening. Nobody has seen it yet; that is why it hangs there.
func _tomorrow() -> void:
	var u := main.unplace; main.human.put(Unplace.AT + Vector3(6, 16.3, 130), PI); main.human.visible = false; u.life.moon.to = 1.0; u.life.moon.high = 1.0; u.scenery.evening(1.0); for i in 260: await get_tree().physics_frame
	eye.size = Vector2i(1024, 1216); cam.fov = 60.0; cam.environment = u.env; cam.far = Unplace.FAR; cam.cull_mask = main.camera.cam.cull_mask; cam.look_at_from_position(Unplace.AT + Vector3(-3, 24, 112), Unplace.AT + Vector3(6.0, 62.0, -100.0)); for k in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var im := eye.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var to := ProjectSettings.globalize_path("res://assets/unplace/tomorrow.webp"); im.save_webp(to, true, 0.92); print("VIEW tomorrow  %d KB" % (FileAccess.get_file_as_bytes(to).size() / 1024))


func _take(id: String, d: UnDoor) -> void:
	var out := id == "woods"; var at := d.global_transform; main.human.put(at * Vector3(0, 0.2, 0.9), at.basis.get_euler().y); main.human.visible = false; d.visible = false; for i in 30: await get_tree().physics_frame
	var e: Environment = (main.world.mood.env if out else main.unplace.env).duplicate(); e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; e.tonemap_exposure = 0.5; e.tonemap_white = 1.0; e.adjustment_enabled = false; e.glow_enabled = false; e.ssao_enabled = false; e.ssil_enabled = false; e.ssr_enabled = false; e.sdfgi_enabled = false; e.volumetric_fog_enabled = false
	cam.environment = e; cam.far = main.camera.cam.far; cam.cull_mask = main.camera.cam.cull_mask; var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = LAY; var ahead := at.basis.orthonormalized() * Basis(Vector3.UP, PI)
	for i in 5:
		cam.global_transform = Transform3D(ahead * Basis.from_euler(SIDES[i]), at * Vector3(0, 1.6, 0)); for k in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw; m.set_shader_parameter("f%d" % i, ImageTexture.create_from_image(eye.get_texture().get_image()))
	var lay := SubViewport.new(); lay.size = SIZE; lay.disable_3d = true; lay.render_target_update_mode = SubViewport.UPDATE_ALWAYS; var r := ColorRect.new(); r.size = SIZE; r.material = m; lay.add_child(r); add_child(lay); for k in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var im := lay.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var sum := 0.0; for i in 4000: var c := im.get_pixel(randi() % SIZE.x, randi() % SIZE.y).srgb_to_linear(); sum += c.get_luminance() * 2.0
	var to := ProjectSettings.globalize_path("res://assets/unplace/view_%s.webp" % id); im.save_webp(to, true, 0.92); print("VIEW ", id, "  mean brightness %.3f  %d KB" % [sum / 4000.0, FileAccess.get_file_as_bytes(to).size() / 1024]); lay.queue_free(); d.visible = true
