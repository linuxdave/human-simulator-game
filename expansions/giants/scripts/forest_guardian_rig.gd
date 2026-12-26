extends Node3D
## 3D Visual & Animation Rig for the ~17.5m Night Forest Guardian ("Briarstride").
## Loads the original sculpted GLB (forest_guardian.glb), animates towering
## root-strider footsteps, swaying willow arms, glowing lantern eyes/heartwood,
## foliage disruption leaf bursts, drifting golden spores, and woodland audio.

const AssetLoader := preload("res://expansions/giants/scripts/giants_asset_loader.gd")
const VORTEX_SHADER := preload("res://expansions/giants/shaders/vortex_aura.gdshader")

var _model_root: Node3D = null
var _torso: Node3D = null
var _head: Node3D = null
var _arm_left: Node3D = null
var _arm_right: Node3D = null
var _leg_left: Node3D = null
var _leg_right: Node3D = null

var _lantern_light: OmniLight3D = null
var _spore_particles: CPUParticles3D = null
var _leaf_particles: CPUParticles3D = null
var _tumble_vortex: MeshInstance3D = null
var _tumble_mat: ShaderMaterial = null
var _audio_step: AudioStreamPlayer3D = null
var _audio_chime: AudioStreamPlayer3D = null

var _anim_time: float = 0.0
var _stride_intensity: float = 0.0
var _playful_sweep: float = 0.0
var _step_phase_prev: float = 0.0
var _audio_enabled: bool = true

signal footstep_impact(intensity: float)


func _ready() -> void:
	_build_rig()


func ensure_built() -> void:
	if _model_root == null:
		_build_rig()


func _build_rig() -> void:
	if _model_root != null:
		return

	_model_root = AssetLoader.load_glb_scene("forest_guardian.glb")
	if _model_root == null:
		_model_root = Node3D.new()
		var fallback := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.6
		cyl.bottom_radius = 2.2
		cyl.height = 17.0
		fallback.mesh = cyl
		fallback.position.y = 8.5
		_model_root.add_child(fallback)
	_model_root.name = "ModelRoot"
	add_child(_model_root)

	_torso = _find_node_by_name(_model_root, "Torso")
	_head = _find_node_by_name(_model_root, "Head")
	_arm_left = _find_node_by_name(_model_root, "ArmLeft")
	_arm_right = _find_node_by_name(_model_root, "ArmRight")
	_leg_left = _find_node_by_name(_model_root, "LegLeft")
	_leg_right = _find_node_by_name(_model_root, "LegRight")

	# Warm amber heartwood & lantern glow
	_lantern_light = OmniLight3D.new()
	_lantern_light.name = "GuardianLanternLight"
	_lantern_light.light_color = Color(1.0, 0.78, 0.30)
	_lantern_light.light_energy = 3.8
	_lantern_light.omni_range = 30.0
	_lantern_light.position = Vector3(0.0, 10.6, -2.6)
	add_child(_lantern_light)

	# Soft warm front fill so carved spirit mask & glowing eyes read clearly at night
	var face_fill := OmniLight3D.new()
	face_fill.name = "GuardianFaceFillLight"
	face_fill.light_color = Color(1.0, 0.84, 0.52)
	face_fill.light_energy = 1.05
	face_fill.omni_range = 16.0
	face_fill.position = Vector3(0.0, 13.6, -3.4)
	add_child(face_fill)

	# Drifting golden woodland spores
	_spore_particles = CPUParticles3D.new()
	_spore_particles.name = "GoldenSpores"
	_spore_particles.emitting = true
	_spore_particles.amount = 36
	_spore_particles.lifetime = 3.2
	_spore_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spore_particles.emission_box_extents = Vector3(4.5, 6.0, 4.5)
	_spore_particles.direction = Vector3(0, 1, 0)
	_spore_particles.spread = 45.0
	_spore_particles.initial_velocity_min = 0.4
	_spore_particles.initial_velocity_max = 1.4
	_spore_particles.gravity = Vector3(0, 0.25, 0)
	var spore_quad := QuadMesh.new()
	spore_quad.size = Vector2(0.45, 0.45)
	var spore_mat := StandardMaterial3D.new()
	spore_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spore_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spore_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spore_mat.albedo_color = Color(1.0, 0.88, 0.42, 0.9)
	var spore_tex := AssetLoader.load_texture("spore_glow.png")
	if spore_tex != null:
		spore_mat.albedo_texture = spore_tex
	spore_quad.material = spore_mat
	_spore_particles.mesh = spore_quad
	_spore_particles.position = Vector3(0.0, 9.0, 0.0)
	add_child(_spore_particles)

	# Foliage disruption leaf bursts around stride path
	_leaf_particles = CPUParticles3D.new()
	_leaf_particles.name = "FoliageDisruptionLeaves"
	_leaf_particles.emitting = false
	_leaf_particles.amount = 54
	_leaf_particles.lifetime = 2.0
	_leaf_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_leaf_particles.emission_sphere_radius = 5.5
	_leaf_particles.direction = Vector3(0, 1, -0.3)
	_leaf_particles.spread = 80.0
	_leaf_particles.initial_velocity_min = 2.0
	_leaf_particles.initial_velocity_max = 6.5
	_leaf_particles.gravity = Vector3(0, -3.5, 0)
	var leaf_quad := QuadMesh.new()
	leaf_quad.size = Vector2(0.65, 0.65)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	leaf_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	leaf_mat.albedo_color = Color(0.86, 0.78, 0.36, 0.95)
	var leaf_tex := AssetLoader.load_texture("leaf_particle.png")
	if leaf_tex != null:
		leaf_mat.albedo_texture = leaf_tex
	leaf_quad.material = leaf_mat
	_leaf_particles.mesh = leaf_quad
	_leaf_particles.position = Vector3(0.0, 5.5, -1.0)
	add_child(_leaf_particles)

	# Playful leaf-whirlwind tumble aura
	_tumble_vortex = MeshInstance3D.new()
	_tumble_vortex.name = "PlayfulLeafWhirlwind"
	_tumble_vortex.top_level = true
	var vp := PlaneMesh.new()
	vp.size = Vector2(10.0, 10.0)
	_tumble_vortex.mesh = vp
	_tumble_mat = ShaderMaterial.new()
	_tumble_mat.shader = VORTEX_SHADER
	_tumble_mat.set_shader_parameter("primary_color", Color(0.35, 0.85, 0.42, 0.85))
	_tumble_mat.set_shader_parameter("secondary_color", Color(1.0, 0.80, 0.25, 0.85))
	_tumble_mat.set_shader_parameter("intensity", 0.0)
	_tumble_vortex.material_override = _tumble_mat
	_tumble_vortex.visible = false
	add_child(_tumble_vortex)

	# Procedural 3D audio
	_audio_step = AudioStreamPlayer3D.new()
	if AudioServer.get_bus_index("SFX") >= 0: _audio_step.bus = &"SFX"
	_audio_step.name = "GuardianFootstepAudio"
	_audio_step.max_distance = 110.0
	_audio_step.unit_size = 18.0
	_audio_step.stream = AssetLoader.load_wav("guardian_footstep.wav")
	add_child(_audio_step)

	_audio_chime = AudioStreamPlayer3D.new()
	if AudioServer.get_bus_index("SFX") >= 0: _audio_chime.bus = &"SFX"
	_audio_chime.name = "GuardianChimeAudio"
	_audio_chime.max_distance = 110.0
	_audio_chime.unit_size = 18.0
	_audio_chime.stream = AssetLoader.load_wav("guardian_chime_whoosh.wav")
	add_child(_audio_chime)


func set_audio_enabled(on: bool) -> void:
	_audio_enabled = on


func set_stride_intensity(val: float) -> void:
	_stride_intensity = clampf(val, 0.0, 1.0)
	if _leaf_particles != null:
		_leaf_particles.emitting = _stride_intensity > 0.15


func set_playful_sweep(val: float) -> void:
	_playful_sweep = clampf(val, 0.0, 1.0)


func update_tumble_vortex(world_pos: Vector3, active: bool, intensity: float = 0.9) -> void:
	if _tumble_vortex == null or _tumble_mat == null:
		return
	_tumble_vortex.visible = active
	if active:
		_tumble_vortex.global_position = world_pos + Vector3(0, 0.25, 0)
		_tumble_mat.set_shader_parameter("intensity", intensity)


func play_chime_whoosh() -> void:
	if _audio_enabled and _audio_chime != null and _audio_chime.stream != null and is_inside_tree():
		_audio_chime.play()


func get_estimated_height_m() -> float:
	if _model_root == null:
		return 0.0
	var bounds := _compute_local_aabb(_model_root)
	return bounds.size.y


func step_animation(delta: float) -> void:
	var stride_rate := 1.85
	_anim_time += delta
	var cycle := _anim_time * stride_rate
	var s := sin(cycle)
	var c := cos(cycle)

	# Detect heavy footstep zero-crossings for audio & camera micro-rumble
	if _stride_intensity > 0.2:
		var phase_half := fposmod(cycle, PI)
		if phase_half < _step_phase_prev:
			if _audio_enabled and _audio_step != null and _audio_step.stream != null and is_inside_tree():
				_audio_step.pitch_scale = 0.92 + 0.16 * absf(s)
				_audio_step.play()
			footstep_impact.emit(_stride_intensity)
		_step_phase_prev = phase_half

	if _leg_left != null:
		_leg_left.rotation_degrees.x = s * 22.0 * _stride_intensity
	if _leg_right != null:
		_leg_right.rotation_degrees.x = -s * 22.0 * _stride_intensity
	if _torso != null:
		_torso.position.y = 6.4 + absf(c) * 0.42 * _stride_intensity
		_torso.rotation_degrees.z = s * 3.8 * _stride_intensity
		_torso.rotation_degrees.x = 6.0 * _stride_intensity + 14.0 * _playful_sweep
	if _head != null:
		_head.rotation_degrees.y = sin(_anim_time * 0.7) * 10.0
		_head.rotation_degrees.x = -8.0 * _playful_sweep + cos(_anim_time * 1.1) * 3.5
	if _arm_left != null:
		_arm_left.rotation_degrees.x = -s * 18.0 * _stride_intensity - 42.0 * _playful_sweep
		_arm_left.rotation_degrees.z = -8.0 - 24.0 * _playful_sweep
	if _arm_right != null:
		_arm_right.rotation_degrees.x = s * 18.0 * _stride_intensity - 42.0 * _playful_sweep
		_arm_right.rotation_degrees.z = 8.0 + 24.0 * _playful_sweep
	if _lantern_light != null:
		_lantern_light.light_energy = 3.0 + 1.8 * _playful_sweep + 0.6 * sin(_anim_time * 2.6)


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
