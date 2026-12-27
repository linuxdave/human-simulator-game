extends Node3D
## 3D Visual & Animation Rig for the ~82m Pelagic Baleen Leviathan ("Tidecrown").
## Loads the original sculpted GLB (pelagic_leviathan.glb), animates articulated
## jaw/pectorals/tail segments, drives custom water swell ring + bioluminescent
## vortex/geyser VFX, and plays procedural 3D whale-song & splash audio.

const AssetLoader := preload("res://expansions/giants/scripts/giants_asset_loader.gd")
const SWELL_SHADER := preload("res://expansions/giants/shaders/water_swell_ring.gdshader")
const VORTEX_SHADER := preload("res://expansions/giants/shaders/vortex_aura.gdshader")

var _model_root: Node3D = null
var _head_upper: Node3D = null
var _lower_jaw: Node3D = null
var _pec_left: Node3D = null
var _pec_right: Node3D = null
var _tail_seg1: Node3D = null
var _tail_seg2: Node3D = null
var _tail_fluke: Node3D = null

var _swell_ring: MeshInstance3D = null
var _swell_mat: ShaderMaterial = null
var _vortex_disc: MeshInstance3D = null
var _vortex_mat: ShaderMaterial = null
var _geyser_particles: CPUParticles3D = null
var _biolum_light: OmniLight3D = null
var _audio_call: AudioStreamPlayer3D = null
var _audio_splash: AudioStreamPlayer3D = null

var _anim_time: float = 0.0
var _jaw_open_target: float = 0.0
var _jaw_open_current: float = 0.0
var _swim_speed: float = 1.0
var _audio_enabled: bool = true
var _there: float = 1.0


func _ready() -> void:
	_build_rig()


func ensure_built() -> void:
	if _model_root == null:
		_build_rig()


func _build_rig() -> void:
	if _model_root != null:
		return

	_model_root = AssetLoader.load_glb_scene("pelagic_leviathan.glb")
	if _model_root == null:
		# Graceful fallback geometry if asset file is ever moved
		_model_root = Node3D.new()
		var fallback_mesh := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 7.5
		cap.height = 80.0
		fallback_mesh.mesh = cap
		fallback_mesh.rotation_degrees.x = 90.0
		_model_root.add_child(fallback_mesh)
	_model_root.name = "ModelRoot"
	add_child(_model_root)

	_head_upper = _find_node_by_name(_model_root, "HeadUpper")
	_lower_jaw = _find_node_by_name(_model_root, "LowerJaw")
	_pec_left = _find_node_by_name(_model_root, "PectoralLeft")
	_pec_right = _find_node_by_name(_model_root, "PectoralRight")
	_tail_seg1 = _find_node_by_name(_model_root, "TailSeg1")
	_tail_seg2 = _find_node_by_name(_model_root, "TailSeg2")
	_tail_fluke = _find_node_by_name(_model_root, "TailFluke")

	# Bioluminescent warm-cyan throat/palate glow light
	_biolum_light = OmniLight3D.new()
	_biolum_light.name = "BiolumGlow"
	_biolum_light.light_color = Color(0.28, 0.92, 1.0)
	_biolum_light.light_energy = 2.2
	_biolum_light.omni_range = 42.0
	_biolum_light.position = Vector3(0.0, 2.5, -20.0)
	add_child(_biolum_light)

	# Expanding surface water swell ring (positioned at water surface around player)
	_swell_ring = MeshInstance3D.new()
	_swell_ring.name = "WaterSwellRing"
	_swell_ring.top_level = true
	var ring_plane := PlaneMesh.new()
	ring_plane.size = Vector2(76.0, 76.0)
	ring_plane.subdivide_width = 32
	ring_plane.subdivide_depth = 32
	_swell_ring.mesh = ring_plane
	_swell_mat = ShaderMaterial.new()
	_swell_mat.shader = SWELL_SHADER
	_swell_mat.set_shader_parameter("intensity", 0.0)
	_swell_ring.material_override = _swell_mat
	_swell_ring.visible = false
	add_child(_swell_ring)

	# Bioluminescent gulp vortex aura (non-graphic shimmering water pocket)
	_vortex_disc = MeshInstance3D.new()
	_vortex_disc.name = "GulpVortexAura"
	var vortex_plane := PlaneMesh.new()
	vortex_plane.size = Vector2(16.0, 16.0)
	_vortex_disc.mesh = vortex_plane
	_vortex_mat = ShaderMaterial.new()
	_vortex_mat.shader = VORTEX_SHADER
	_vortex_mat.set_shader_parameter("intensity", 0.0)
	_vortex_disc.material_override = _vortex_mat
	_vortex_disc.position = Vector3(0.0, -0.5, -22.0)
	_vortex_disc.rotation_degrees.x = 75.0
	_vortex_disc.visible = false
	add_child(_vortex_disc)

	# Sparkling geyser / breach spray particles
	_geyser_particles = CPUParticles3D.new()
	_geyser_particles.name = "GeyserSpray"
	_geyser_particles.emitting = false
	_geyser_particles.amount = 64
	_geyser_particles.lifetime = 1.25
	_geyser_particles.direction = Vector3(0, 1, -0.35)
	_geyser_particles.spread = 32.0
	_geyser_particles.initial_velocity_min = 7.0
	_geyser_particles.initial_velocity_max = 15.0
	_geyser_particles.gravity = Vector3(0, -14.0, 0)
	_geyser_particles.scale_amount_min = 0.8
	_geyser_particles.scale_amount_max = 2.4
	var spray_quad := QuadMesh.new()
	spray_quad.size = Vector2(1.6, 1.6)
	var spray_mat := StandardMaterial3D.new()
	spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spray_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spray_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	spray_mat.albedo_color = Color(0.84, 0.96, 1.0, 0.58)
	# White drops as big as a car: right in front of a camera, one after the other, each of them was a flash. Close by they are not drawn at all.
	spray_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	spray_mat.distance_fade_min_distance = 7.0
	spray_mat.distance_fade_max_distance = 18.0
	var mist_tex := AssetLoader.load_texture("spray_mist.png")
	if mist_tex != null:
		spray_mat.albedo_texture = mist_tex
	spray_quad.material = spray_mat
	_geyser_particles.mesh = spray_quad
	_geyser_particles.position = Vector3(0.0, 0.4, -27.5)
	add_child(_geyser_particles)

	# Procedural 3D audio
	_audio_call = AudioStreamPlayer3D.new()
	if AudioServer.get_bus_index("SFX") >= 0: _audio_call.bus = &"SFX"
	_audio_call.name = "LeviathanCallAudio"
	_audio_call.max_distance = 220.0
	_audio_call.unit_size = 35.0
	_audio_call.stream = AssetLoader.load_wav("leviathan_call.wav")
	add_child(_audio_call)

	_audio_splash = AudioStreamPlayer3D.new()
	if AudioServer.get_bus_index("SFX") >= 0: _audio_splash.bus = &"SFX"
	_audio_splash.name = "LeviathanSplashAudio"
	_audio_splash.max_distance = 200.0
	_audio_splash.unit_size = 30.0
	_audio_splash.stream = AssetLoader.load_wav("leviathan_gulp_splash.wav")
	add_child(_audio_splash)


func set_audio_enabled(on: bool) -> void:
	_audio_enabled = on


func set_jaw_open(fraction: float) -> void:
	_jaw_open_target = clampf(fraction, 0.0, 1.0)


func set_swim_speed(speed_mult: float) -> void:
	_swim_speed = clampf(speed_mult, 0.2, 3.0)


func update_swell_ring(world_pos: Vector3, intensity: float) -> void:
	if _swell_ring == null or _swell_mat == null:
		return
	var clamped := clampf(intensity, 0.0, 1.0)
	_swell_ring.visible = clamped > 0.02
	if _swell_ring.visible:
		_swell_ring.global_position = world_pos
		_swell_mat.set_shader_parameter("intensity", clamped)


func set_vortex_active(active: bool, intensity: float = 0.9) -> void:
	if _vortex_disc != null and _vortex_mat != null:
		_vortex_disc.visible = active
		_vortex_mat.set_shader_parameter("intensity", intensity if active else 0.0)
	if _geyser_particles != null:
		_geyser_particles.emitting = active


## 0: all there, 1: not to be seen any more.
func set_fade(gone: float) -> void:
	if _model_root == null:
		return
	for m in _model_root.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).transparency = clampf(gone, 0.0, 1.0)
		(m as GeometryInstance3D).visible = gone < 0.995
	_there = 1.0 - clampf(gone, 0.0, 1.0)


func play_call() -> void:
	if _audio_enabled and _audio_call != null and _audio_call.stream != null and is_inside_tree():
		_audio_call.play()


func play_splash() -> void:
	if _audio_enabled and _audio_splash != null and _audio_splash.stream != null and is_inside_tree():
		_audio_splash.play()


func get_mouth_pocket_world_position() -> Vector3:
	return to_global(Vector3(0.0, 0.8, -23.0))


func get_estimated_length_m() -> float:
	# Compute actual AABB span along Z of loaded GLB meshes
	if _model_root == null:
		return 0.0
	var bounds := _compute_local_aabb(_model_root)
	return bounds.size.z


func step_animation(delta: float) -> void:
	_anim_time += delta * _swim_speed
	_jaw_open_current = lerpf(_jaw_open_current, _jaw_open_target, clampf(delta * 4.5, 0.0, 1.0))

	if _lower_jaw != null:
		# Rotate lower jaw smoothly downward up to ~48 degrees for colossal water scoop
		_lower_jaw.rotation_degrees.x = -48.0 * _jaw_open_current
	if _head_upper != null:
		_head_upper.rotation_degrees.x = 12.0 * _jaw_open_current + sin(_anim_time * 0.9) * 1.6
	if _pec_left != null:
		_pec_left.rotation_degrees.z = -12.0 + sin(_anim_time * 1.15) * 16.0
		_pec_left.rotation_degrees.y = cos(_anim_time * 1.15) * 6.0
	if _pec_right != null:
		_pec_right.rotation_degrees.z = 12.0 - sin(_anim_time * 1.15) * 16.0
		_pec_right.rotation_degrees.y = -cos(_anim_time * 1.15) * 6.0
	if _tail_seg1 != null:
		_tail_seg1.rotation_degrees.x = sin(_anim_time * 1.45 - 0.6) * 9.5
		_tail_seg1.rotation_degrees.y = cos(_anim_time * 0.72) * 3.5
	if _tail_seg2 != null:
		_tail_seg2.rotation_degrees.x = sin(_anim_time * 1.45 - 1.4) * 13.0
	if _tail_fluke != null:
		_tail_fluke.rotation_degrees.x = sin(_anim_time * 1.45 - 2.1) * 16.0
	if _biolum_light != null:
		_biolum_light.light_energy = (3.2 + 2.8 * _jaw_open_current + 0.8 * sin(_anim_time * 2.2)) * _there


func _find_node_by_name(root: Node, target: String) -> Node3D:
	if root.name == target and root is Node3D:
		return root as Node3D
	for child in root.get_children():
		var found := _find_node_by_name(child, target)
		if found != null:
			return found
	return null


func _compute_local_aabb(node: Node) -> AABB:
	var has_any := false
	var combined := AABB()
	var stack: Array = [[node, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var pair = stack.pop_back()
		var n: Node = pair[0]
		var xf: Transform3D = pair[1]
		if n is Node3D and n != node:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var aabb := xf * (n as MeshInstance3D).mesh.get_aabb()
			if not has_any:
				combined = aabb
				has_any = true
			else:
				combined = combined.merge(aabb)
		for c in n.get_children():
			stack.append([c, xf])
	return combined
