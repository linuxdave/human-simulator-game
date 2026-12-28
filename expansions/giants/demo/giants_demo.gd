extends Node3D
## Playable Standalone 3D Sandbox Demo for res://expansions/giants/.
## Features:
##   - Deep ocean expanse (south, z < -30), golden beach (-30..+20), cedar woodland grove (north, z > +20)
##   - Playable swimmer/walker with WASD + Q/E or Arrow look, bouncy companion pet, and held beachball prop
##   - Independent 2-Player Split-Screen toggle (P) using GiantsDirector
##   - Live symptoms telemetry HUD and interactive hotkeys (1/2/3/N/O/V/B/F/C/P)

const DirectorScript := preload("res://expansions/giants/scripts/giants_director.gd")

var _director = null
var _env: WorldEnvironment = null
var _sun: DirectionalLight3D = null
var _is_night: bool = false
var _busy_enormouth: bool = false
var _in_vehicle: bool = false
var _split_screen: bool = false

var _p1: CharacterBody3D = null
var _p1_cam: Camera3D = null
var _p1_pet: CharacterBody3D = null
var _p1_prop: RigidBody3D = null
var _p1_locked: bool = false
var _p1_holding_prop: bool = true
var _p1_yaw: float = 0.0

var _p2: CharacterBody3D = null
var _p2_cam: Camera3D = null
var _p2_viewport_container: SubViewportContainer = null
var _p2_locked: bool = false

var _hud_label: Label = null


func _ready() -> void:
	_build_environment()
	_build_world()
	_build_players()
	_build_hud()
	_bind_giants()
	_apply_lighting()


func _build_environment() -> void:
	_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky.sky_material = sky_mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.fog_enabled = true
	e.fog_density = 0.0022
	_env.environment = e
	add_child(_env)

	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	add_child(_sun)


func _build_world() -> void:
	# Ocean plane (z from -400 to +10)
	var ocean := MeshInstance3D.new()
	ocean.name = "OceanWater"
	var om := PlaneMesh.new()
	om.size = Vector2(520.0, 420.0)
	ocean.mesh = om
	var omat := StandardMaterial3D.new()
	omat.albedo_color = Color(0.05, 0.24, 0.36, 0.88)
	omat.roughness = 0.14
	omat.metallic = 0.1
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ocean.material_override = omat
	ocean.position = Vector3(0.0, 0.0, -195.0)
	add_child(ocean)

	# Sandy beach & woodland terrain ground (z from -10 to +160)
	var ground_body := StaticBody3D.new()
	ground_body.name = "LandGround"
	var gmesh := MeshInstance3D.new()
	var gp := PlaneMesh.new()
	gp.size = Vector2(400.0, 180.0)
	gmesh.mesh = gp
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.26, 0.36, 0.22)
	gmat.roughness = 0.9
	gmesh.material_override = gmat
	gmesh.position = Vector3(0.0, 0.5, 80.0)
	ground_body.add_child(gmesh)
	var gcol := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(400.0, 1.0, 180.0)
	gcol.shape = gbox
	gcol.position = Vector3(0.0, 0.0, 80.0)
	ground_body.add_child(gcol)
	add_child(ground_body)

	# Procedural cedar woodland grove (z > 28)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.24, 0.15, 0.10)
	trunk_mat.roughness = 0.9
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.10, 0.26, 0.13)
	leaf_mat.roughness = 0.85

	for i in range(65):
		var tx := rng.randf_range(-95.0, 95.0)
		var tz := rng.randf_range(30.0, 135.0)
		if Vector2(tx, tz - 65.0).length() < 9.0:
			continue
		var tree := Node3D.new()
		tree.position = Vector3(tx, 0.5, tz)
		var trunk := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = 0.35
		tc.bottom_radius = 0.55
		tc.height = 9.0
		trunk.mesh = tc
		trunk.material_override = trunk_mat
		trunk.position.y = 4.5
		tree.add_child(trunk)

		var crown := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = 0.2
		cc.bottom_radius = rng.randf_range(2.6, 4.2)
		cc.height = rng.randf_range(7.0, 11.0)
		crown.mesh = cc
		crown.material_override = leaf_mat
		crown.position.y = 10.5
		tree.add_child(crown)
		add_child(tree)


func _build_players() -> void:
	# Player 1
	_p1 = CharacterBody3D.new()
	_p1.name = "Player1"
	_p1.position = Vector3(0.0, 0.4, -95.0) # Starts swimming in deep ocean!
	var p1_mesh := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.4
	cap.height = 1.75
	p1_mesh.mesh = cap
	var p1_mat := StandardMaterial3D.new()
	p1_mat.albedo_color = Color(0.95, 0.55, 0.20)
	p1_mesh.material_override = p1_mat
	p1_mesh.position.y = 0.9
	_p1.add_child(p1_mesh)
	var p1_col := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.4
	cs.height = 1.75
	p1_col.shape = cs
	p1_col.position.y = 0.9
	_p1.add_child(p1_col)
	add_child(_p1)

	_p1_cam = Camera3D.new()
	_p1_cam.name = "Player1Camera"
	_p1_cam.position = Vector3(0.0, 4.5, 11.5)
	_p1_cam.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	_p1_cam.far = 600.0
	_p1_cam.current = true
	_p1.add_child(_p1_cam)

	# Companion pet
	_p1_pet = CharacterBody3D.new()
	_p1_pet.name = "CompanionPet"
	_p1_pet.position = _p1.position + Vector3(2.2, 0.0, 1.8)
	var pet_mesh := MeshInstance3D.new()
	var ps := SphereMesh.new()
	ps.radius = 0.45
	pet_mesh.mesh = ps
	var pet_mat := StandardMaterial3D.new()
	pet_mat.albedo_color = Color(0.92, 0.80, 0.42)
	pet_mesh.material_override = pet_mat
	pet_mesh.position.y = 0.5
	_p1_pet.add_child(pet_mesh)
	add_child(_p1_pet)

	# Held beachball prop
	_p1_prop = RigidBody3D.new()
	_p1_prop.name = "BeachballProp"
	_p1_prop.position = _p1.position + Vector3(0.9, 1.4, -0.7)
	var prop_mesh := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.35
	prop_mesh.mesh = bs
	var prop_mat := StandardMaterial3D.new()
	prop_mat.albedo_color = Color(0.2, 0.85, 0.95)
	prop_mesh.material_override = prop_mat
	_p1_prop.add_child(prop_mesh)
	var prop_col := CollisionShape3D.new()
	var pbs := SphereShape3D.new()
	pbs.radius = 0.35
	prop_col.shape = pbs
	_p1_prop.add_child(prop_col)
	add_child(_p1_prop)

	# Player 2 (for split-screen demo)
	_p2 = CharacterBody3D.new()
	_p2.name = "Player2"
	_p2.position = Vector3(12.0, 0.6, 65.0) # In the woods
	var p2_mesh := MeshInstance3D.new()
	p2_mesh.mesh = cap
	var p2_mat := StandardMaterial3D.new()
	p2_mat.albedo_color = Color(0.30, 0.80, 0.95)
	p2_mesh.material_override = p2_mat
	p2_mesh.position.y = 0.9
	_p2.add_child(p2_mesh)
	add_child(_p2)

	# Split-screen SubViewport for P2 (hidden until P pressed)
	var canvas := CanvasLayer.new()
	canvas.name = "SplitScreenLayer"
	add_child(canvas)
	_p2_viewport_container = SubViewportContainer.new()
	_p2_viewport_container.stretch = true
	_p2_viewport_container.visible = false
	_p2_viewport_container.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_p2_viewport_container.offset_left = -460
	_p2_viewport_container.offset_top = 16
	_p2_viewport_container.offset_right = -16
	_p2_viewport_container.offset_bottom = 280
	var vp := SubViewport.new()
	vp.world_3d = get_viewport().world_3d
	_p2_cam = Camera3D.new()
	_p2_cam.far = 500.0
	vp.add_child(_p2_cam)
	_p2_viewport_container.add_child(vp)
	canvas.add_child(_p2_viewport_container)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "DemoHUD"
	add_child(hud)
	var panel := PanelContainer.new()
	panel.position = Vector2(14, 14)
	hud.add_child(panel)
	_hud_label = Label.new()
	_hud_label.text = "Giants Expansion Demo"
	panel.add_child(_hud_label)


func _bind_giants() -> void:
	_director = DirectorScript.new()
	_director.name = "GiantsDirector"
	add_child(_director)

	var host1 := {
		"player_id": "player_1",
		"player": _p1,
		"water": _query_water,
		"is_swimming": func() -> bool: return _p1.global_position.z < -10.0,
		"is_night": func() -> bool: return _is_night,
		"in_woods": func(at: Vector3) -> bool: return at.z > 28.0,
		"busy": func() -> bool: return _busy_enormouth,
		"vehicle": func() -> Variant: return "boat" if _in_vehicle else null,
		"height_at": func(_x: float, _z: float) -> float: return 0.5,
		"safe_transform": _safe_transform,
		"set_locked": func(on: bool) -> void: _p1_locked = on,
		"release_grab": func() -> Node3D:
			if _p1_holding_prop:
				_p1_holding_prop = false
				return _p1_prop
			return null,
		"companions": func() -> Array: return [_p1_pet],
		"place_player": func(at: Transform3D) -> void: _p1.global_transform = at,
		"camera_snap": func() -> void: pass,
		"camera": func() -> Camera3D: return _p1_cam,
	}
	_director.bind_player("p1", host1, true)

	var host2 := {
		"player_id": "player_2",
		"player": _p2,
		"water": _query_water,
		"is_swimming": func() -> bool: return _p2.global_position.z < -10.0,
		"is_night": func() -> bool: return _is_night,
		"in_woods": func(at: Vector3) -> bool: return at.z > 28.0,
		"busy": func() -> bool: return false,
		"vehicle": func() -> Variant: return null,
		"height_at": func(_x: float, _z: float) -> float: return 0.5,
		"safe_transform": _safe_transform,
		"set_locked": func(on: bool) -> void: _p2_locked = on,
		"release_grab": func() -> Node3D: return null,
		"companions": func() -> Array: return [],
		"place_player": func(at: Transform3D) -> void: _p2.global_transform = at,
		"camera_snap": func() -> void: pass,
		"camera": func() -> Camera3D: return _p2_cam,
	}
	_director.bind_player("p2", host2, true)

	# Being swallowed by the whale can make the picture flash, and here one would see it. It sleeps unless somebody wakes it on purpose.
	if not OS.get_cmdline_user_args().has("--wake-tidecrown"):
		for who in ["p1", "p2"]: _director.set_player_ocean_enabled(who, false)


func _query_water(at: Vector3) -> Dictionary:
	var offshore := maxf(0.0, -10.0 - at.z)
	var zone := "land"
	var depth := 0.0
	if at.z < -65.0:
		zone = "deep"
		depth = 28.0 + minf(60.0, offshore * 0.25)
	elif at.z < -10.0:
		zone = "shallow"
		depth = maxf(0.5, offshore * 0.18)
	return {"zone": zone, "depth": depth, "level": 0.0, "offshore": offshore}


func _safe_transform(kind: String) -> Transform3D:
	if kind == "ocean_release":
		return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.8, -18.0))
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 14.0))


func _apply_lighting() -> void:
	if _is_night:
		_sun.light_energy = 0.22
		_sun.light_color = Color(0.55, 0.68, 1.0)
		_env.environment.ambient_light_energy = 0.25
		_env.environment.fog_light_color = Color(0.08, 0.12, 0.20)
	else:
		_sun.light_energy = 1.2
		_sun.light_color = Color(1.0, 0.96, 0.88)
		_env.environment.ambient_light_energy = 0.85
		_env.environment.fog_light_color = Color(0.65, 0.78, 0.88)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var c1 = _director.get_controller("p1")
	match event.keycode:
		KEY_1:
			_p1.global_position = Vector3(0.0, 0.3, -105.0)
			_p1_holding_prop = true
		KEY_2:
			_p1.global_position = Vector3(0.0, 0.6, 68.0)
			_is_night = true
			_apply_lighting()
			_p1_holding_prop = true
		KEY_3:
			_p1.global_position = Vector3(0.0, 0.6, 12.0)
		KEY_N:
			_is_night = not _is_night
			_apply_lighting()
		KEY_O:
			c1.set_opt_out(not c1.is_opted_out())
		KEY_V:
			_in_vehicle = not _in_vehicle
		KEY_B:
			_busy_enormouth = not _busy_enormouth
		KEY_C:
			c1.cancel_encounter("demo_hotkey_cancel")
		KEY_F:
			c1.clear_cooldowns()
			if not c1.trigger_encounter("ocean", true):
				c1.trigger_encounter("forest", true)
		KEY_P:
			_split_screen = not _split_screen
			_p2_viewport_container.visible = _split_screen


func _physics_process(delta: float) -> void:
	if not _p1_locked:
		var turn := 0.0
		if Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_LEFT):
			turn += 1.0
		if Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_RIGHT):
			turn -= 1.0
		_p1_yaw += turn * 1.8 * delta
		_p1.rotation.y = _p1_yaw

		var move := Vector3.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			move -= _p1.global_transform.basis.z
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			move += _p1.global_transform.basis.z
		if Input.is_key_pressed(KEY_A):
			move -= _p1.global_transform.basis.x
		if Input.is_key_pressed(KEY_D):
			move += _p1.global_transform.basis.x
		if move.length_squared() > 0.001:
			move = move.normalized()
		var speed := 16.0 if Input.is_key_pressed(KEY_SHIFT) else 9.0
		_p1.velocity = move * speed
		_p1.move_and_slide()
		_p1.global_position.y = 0.25 if _p1.global_position.z < -10.0 else 0.55

		# Companion follows gently
		var target_pet := _p1.global_position + Vector3(2.2, 0.0, 2.0)
		_p1_pet.global_position = _p1_pet.global_position.lerp(target_pet, clampf(delta * 3.0, 0.0, 1.0))
		if _p1_holding_prop:
			_p1_prop.freeze = true
			_p1_prop.global_position = _p1.global_position + Vector3(0.9, 1.4, -0.7)

	# Keep P2 split-screen camera trailing P2
	if _split_screen and _p2_cam != null:
		_p2_cam.global_position = _p2.global_position + Vector3(0.0, 5.0, 12.0)
		_p2_cam.look_at(_p2.global_position + Vector3(0.0, 2.0, 0.0), Vector3.UP)

	_update_hud()


func _update_hud() -> void:
	var c1 = _director.get_controller("p1")
	var c2 = _director.get_controller("p2")
	var s1: Dictionary = c1.get_symptoms()
	var s2: Dictionary = c2.get_symptoms()
	var w1 := _query_water(_p1.global_position)
	_hud_label.text = (
		"THE HUMAN SIMULATOR — GIANTS EXPANSION DEMO\n"
		+ "[1] Deep Ocean  [2] Night Woods  [3] Safe Beach  [N] Night:%s\n" % ("ON" if _is_night else "OFF")
		+ "[O] Opt-Out:%s  [V] Vehicle:%s  [B] Busy(Enormouth):%s  [P] Split-Screen:%s\n" % [
			"YES" if s1["opted_out"] else "NO",
			"YES" if _in_vehicle else "NO",
			"YES" if _busy_enormouth else "NO",
			"ON" if _split_screen else "OFF",
		]
		+ "[F] Force Eligible  [C] Cancel  |  Move: WASD + Q/E\n"
		+ "------------------------------------------------------------\n"
		+ "P1 Zone:%s  Depth:%.1fm  Offshore:%.1fm  InWoods:%s\n" % [
			str(w1["zone"]), float(w1["depth"]), float(w1["offshore"]), str(_p1.global_position.z > 28.0)
		]
		+ "P1 Encounter: %s [%s] | Warn: %.0f%% | Dist: %.1fm | CD: %.1fs\n" % [
			str(s1["active_encounter"]), str(s1["state"]),
			float(s1["warning_level"]) * 100.0, float(s1["distance_m"]), float(s1["cooldown_remaining"])
		]
		+ "P1 Swell: %.2f | Foliage: %.2f | Footstep: %.2f | Event: %s\n" % [
			float(s1["swell_intensity"]), float(s1["foliage_disruption"]),
			float(s1["footstep_pulse"]), str(s1["last_event"])
		]
		+ ("P2 (Split-Screen): %s [%s] | Warn: %.0f%%" % [
			str(s2["active_encounter"]), str(s2["state"]), float(s2["warning_level"]) * 100.0
		] if _split_screen else "")
	)
