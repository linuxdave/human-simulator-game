extends Node3D
## Standalone Deterministic Automated Test Suite for res://expansions/giants/.
## Run headless:
##   godot --headless --path <project_dir> res://expansions/giants/tests/test_giants_suite.tscn

const ControllerScript := preload("res://expansions/giants/scripts/giants_player_controller.gd")
const DirectorScript := preload("res://expansions/giants/scripts/giants_director.gd")
const LeviathanRigScript := preload("res://expansions/giants/scripts/leviathan_rig.gd")
const GuardianRigScript := preload("res://expansions/giants/scripts/forest_guardian_rig.gd")

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


class MockPlayerHarness:
	var root: Node3D
	var player: CharacterBody3D
	var companion: CharacterBody3D
	var prop: RigidBody3D
	var cam: Camera3D

	var swimming: bool = false
	var night: bool = false
	var woods: bool = false
	var busy_flag: bool = false
	var vehicle_obj: Variant = null
	var water_info: Dictionary = {"zone": "deep", "depth": 30.0, "level": 0.0, "offshore": 120.0}
	var locked: bool = false
	var lock_history: Array[bool] = []
	var snap_count: int = 0
	var grab_released: bool = false
	var ocean_safe_xf: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 10.0))
	var forest_safe_xf: Transform3D = Transform3D(Basis.IDENTITY, Vector3(25.0, 1.0, 25.0))

	func _init(parent: Node, label: String) -> void:
		root = Node3D.new()
		root.name = "Harness_" + label
		parent.add_child(root)

		player = CharacterBody3D.new()
		player.name = "Player_" + label
		player.collision_layer = 5
		player.collision_mask = 7
		player.velocity = Vector3(1.5, 0.0, -2.0)
		root.add_child(player)

		companion = CharacterBody3D.new()
		companion.name = "Pet_" + label
		companion.collision_layer = 3
		companion.collision_mask = 9
		companion.velocity = Vector3(0.5, 0.0, 0.5)
		root.add_child(companion)

		prop = RigidBody3D.new()
		prop.name = "Prop_" + label
		prop.collision_layer = 4
		prop.collision_mask = 6
		prop.freeze = false
		prop.linear_velocity = Vector3(0.2, 0.1, -0.3)
		root.add_child(prop)

		cam = Camera3D.new()
		cam.name = "Cam_" + label
		cam.h_offset = 0.0
		cam.v_offset = 0.0
		player.add_child(cam)

	func make_host_dict(id_str: String) -> Dictionary:
		return {
			"player_id": id_str,
			"player": player,
			"water": func(_at: Vector3) -> Dictionary: return water_info,
			"is_swimming": func() -> bool: return swimming,
			"is_night": func() -> bool: return night,
			"in_woods": func(_at: Vector3) -> bool: return woods,
			"busy": func() -> bool: return busy_flag,
			"vehicle": func() -> Variant: return vehicle_obj,
			"height_at": func(_x: float, _z: float) -> float: return 0.0,
			"safe_transform": func(kind: String) -> Transform3D:
				return ocean_safe_xf if kind == "ocean_release" else forest_safe_xf,
			"set_locked": func(on: bool) -> void:
				locked = on
				lock_history.append(on),
			"release_grab": func() -> Node3D:
				grab_released = true
				return prop,
			"companions": func() -> Array:
				return [companion],
			"place_player": func(at: Transform3D) -> void:
				player.global_transform = at,
			"camera_snap": func() -> void:
				snap_count += 1,
			"camera": func() -> Camera3D:
				return cam,
		}

	func cleanup() -> void:
		if root != null and is_instance_valid(root):
			root.queue_free()


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		printerr("This suite wakes the whale, and nobody may see that: run it with --headless.")
		get_tree().quit(2)
		return
	print("=== GIANTS EXPANSION STANDALONE TEST SUITE ===")
	_run_all_tests()
	print("=== SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	if _failed > 0:
		for msg in _failures:
			printerr("FAIL: ", msg)
		get_tree().quit(1)
	else:
		print("ALL TESTS PASSED")
		get_tree().quit(0)


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] ", label)
	else:
		_failed += 1
		_failures.append(label)
		printerr("[FAIL] ", label)


func _fast_cfg(seed_val: int = 4242) -> Dictionary:
	return {
		"audio_enabled": false,
		"deterministic_seed": seed_val,
		"ocean_eligible_dwell_s": 0.2,
		"ocean_silhouette_duration_s": 0.5,
		"ocean_approach_duration_s": 0.5,
		"ocean_gulp_duration_s": 0.4,
		"ocean_spit_duration_s": 0.3,
		"ocean_retreat_duration_s": 0.3,
		"ocean_cooldown_s": 5.0,
		"ocean_retreat_cooldown_s": 2.0,
		"forest_eligible_dwell_s": 0.2,
		"forest_lurk_duration_s": 0.5,
		"forest_stalk_duration_s": 0.5,
		"forest_tumble_duration_s": 0.4,
		"forest_teleport_duration_s": 0.3,
		"forest_retreat_duration_s": 0.3,
		"forest_cooldown_s": 5.0,
		"forest_retreat_cooldown_s": 2.0,
	}


func _step_for(ctrl, total_s: float, dt: float = 0.05) -> void:
	var steps := int(ceil(total_s / dt))
	for _i in range(steps):
		ctrl.step(dt)


func _run_all_tests() -> void:
	_test_01_glb_models_and_dimensions()
	_test_02_ocean_eligible_warning_and_retreat()
	_test_03_ocean_blocked_near_land_vehicle_busy()
	_test_04_ocean_full_gulp_spit_and_restore()
	_test_05_forest_daylight_no_night_emergence()
	_test_06_forest_warning_retreat_on_dawn_and_leave_woods()
	_test_07_forest_blocked_vehicle_and_busy()
	_test_08_forest_full_tumble_teleport_and_restore()
	_test_09_two_players_independent_and_one_at_a_time()
	_test_10_safe_restore_on_cancel_opt_out_disable()
	_test_11_missing_partial_and_freed_host_safety()
	_test_12_deterministic_reproducibility()
	_test_13_module_hygiene_no_class_name_no_network()
	_test_14_meaningful_retreat_by_moving_away()
	_test_15_mid_capture_interruptions_busy_vehicle_daylight()
	_test_16_multiplayer_capture_isolation_and_facing()
	_test_17_shallow_lane_11_4m_and_seabed_clearance()
	_test_18_per_player_ocean_and_forest_toggles()
	_test_19_forest_dry_woodland_clearings()
	_test_20_friend_npc_exclusion_and_spray_mist_fix()


func _test_01_glb_models_and_dimensions() -> void:
	var lev := LeviathanRigScript.new()
	add_child(lev)
	lev.ensure_built()
	var lev_len: float = lev.get_estimated_length_m()
	_assert(lev_len >= 70.0 and lev_len <= 95.0, "Leviathan GLB length is ~70-95m (got %.1fm)" % lev_len)
	lev.queue_free()

	var guard := GuardianRigScript.new()
	add_child(guard)
	guard.ensure_built()
	var guard_h: float = guard.get_estimated_height_m()
	_assert(guard_h >= 15.0 and guard_h <= 20.0, "Forest Guardian GLB height is ~15-20m (got %.1fm)" % guard_h)
	guard.queue_free()


func _test_02_ocean_eligible_warning_and_retreat() -> void:
	var h := MockPlayerHarness.new(self, "T2")
	h.swimming = true
	h.water_info = {"zone": "deep", "depth": 35.0, "level": 0.0, "offshore": 140.0}

	var ctrl := ControllerScript.new()
	ctrl.auto_process = false
	add_child(ctrl)
	ctrl.bind_host(h.make_host_dict("p_t2"))
	ctrl.set_config(_fast_cfg(1002))

	_step_for(ctrl, 0.35)
	var sym1: Dictionary = ctrl.get_symptoms()
	_assert(sym1["active_encounter"] == "ocean" and sym1["state"] == "DISTANT_SILHOUETTE", "Ocean enters DISTANT_SILHOUETTE when eligible")
	_assert(float(sym1["warning_level"]) > 0.1 and float(sym1["swell_intensity"]) > 0.05, "Ocean warning & swell symptoms active")

	# Player swims back into shallow shore water -> meaningful retreat
	h.water_info = {"zone": "shallow", "depth": 3.0, "level": 0.0, "offshore": 15.0}
	_step_for(ctrl, 0.1)
	_assert(ctrl.get_symptoms()["state"] == "RETREAT", "Ocean transitions to RETREAT when player returns to shallows")
	_step_for(ctrl, 0.4)
	_assert(ctrl.get_active_encounter() == "none" and float(ctrl.get_symptoms()["ocean_cooldown"]) > 0.0, "Ocean completes retreat into cooldown")

	ctrl.queue_free()
	h.cleanup()


func _test_03_ocean_blocked_near_land_vehicle_busy() -> void:
	var h := MockPlayerHarness.new(self, "T3")
	h.swimming = true
	var ctrl := ControllerScript.new()
	ctrl.auto_process = false
	add_child(ctrl)
	ctrl.bind_host(h.make_host_dict("p_t3"))
	ctrl.set_config(_fast_cfg(1003))

	# Near land flag
	h.water_info = {"zone": "deep", "depth": 25.0, "level": 0.0, "offshore": 90.0, "near_land": true}
	_assert(not bool(ctrl.check_ocean_eligibility()["eligible"]), "Ocean blocked when near_land is true")

	# Offshore too close to shore
	h.water_info = {"zone": "deep", "depth": 25.0, "level": 0.0, "offshore": 20.0}
	_assert(not bool(ctrl.check_ocean_eligibility()["eligible"]), "Ocean blocked when offshore < min_offshore_distance")

	# Existing Enormouth zone excluded
	h.water_info = {"zone": "enormouth", "depth": 35.0, "level": 0.0, "offshore": 150.0}
	_assert(not bool(ctrl.check_ocean_eligibility()["eligible"]), "Ocean blocked in disallowed 'enormouth' zone")

	# Vehicle active
	h.water_info = {"zone": "deep", "depth": 35.0, "level": 0.0, "offshore": 150.0}
	h.vehicle_obj = Node3D.new()
	_assert(not bool(ctrl.check_ocean_eligibility()["eligible"]), "Ocean blocked when player is in a vehicle")
	h.vehicle_obj.free()
	h.vehicle_obj = null

	# Host busy
	h.busy_flag = true
	_assert(not bool(ctrl.check_ocean_eligibility()["eligible"]), "Ocean blocked when host busy() is true")

	ctrl.queue_free()
	h.cleanup()


func _test_04_ocean_full_gulp_spit_and_restore() -> void:
	var h := MockPlayerHarness.new(self, "T4")
	h.swimming = true
	h.player.global_position = Vector3(120.0, 0.0, -180.0)
	h.water_info = {"zone": "deep", "depth": 40.0, "level": 0.0, "offshore": 160.0}

	var ctrl := ControllerScript.new()
	ctrl.auto_process = false
	add_child(ctrl)
	ctrl.bind_host(h.make_host_dict("p_t4"))
	ctrl.set_config(_fast_cfg(1004))

	# Step through dwell (0.2) + silhouette (0.5) + approach (0.5) + gulp (0.4) + spit (0.3)
	_step_for(ctrl, 2.2)

	_assert(ctrl.get_active_encounter() == "none", "Ocean gulp-and-spit sequence completes cleanly")
	_assert(h.grab_released, "Ocean gulp called release_grab()")
	_assert(not h.locked and h.lock_history.size() >= 2 and h.lock_history[0] == true and h.lock_history[-1] == false, "Ocean locked then unlocked player")
	_assert(h.snap_count >= 1, "Ocean spit called camera_snap()")
	_assert(h.player.global_position.distance_to(h.ocean_safe_xf.origin) < 0.05, "Player placed safely at safe_transform('ocean_release')")
	_assert(h.companion.global_position.distance_to(h.ocean_safe_xf.origin) < 4.0, "Companion safely placed near ocean_release")
	_assert(h.prop.global_position.distance_to(h.ocean_safe_xf.origin) < 4.0, "Held prop safely placed near ocean_release")
	_assert(h.player.collision_layer == 5 and h.player.collision_mask == 7, "Player collision restored after ocean spit")
	_assert(h.companion.collision_layer == 3 and h.companion.collision_mask == 9, "Companion collision restored after ocean spit")
	_assert(h.prop.collision_layer == 4 and h.prop.collision_mask == 6 and not h.prop.freeze, "Prop collision & freeze restored after ocean spit")
	_assert(float(ctrl.get_symptoms()["ocean_cooldown"]) > 0.0, "Ocean cooldown active after completion")

	ctrl.queue_free()
	h.cleanup()


func _test_05_forest_daylight_no_night_emergence() -> void:
	var h := MockPlayerHarness.new(self, "T5")
	h.woods = true
	h.night = false

	var ctrl := ControllerScript.new()
	ctrl.auto_process = false
	add_child(ctrl)
	ctrl.bind_host(h.make_host_dict("p_t5"))
	ctrl.set_config(_fast_cfg(1005))

	_step_for(ctrl, 3.0)
	_assert(ctrl.get_active_encounter() == "none", "Forest Guardian NEVER emerges in daylight (is_night == false)")
	_assert(not ctrl.trigger_encounter("forest", true), "Forest trigger_encounter respects daylight block")

	# Switch to night -> should emerge!
	h.night = true
	_step_for(ctrl, 0.35)
	_assert(ctrl.get_active_encounter() == "forest" and ctrl.get_symptoms()["state"] == "LURK_SILHOUETTE", "Forest Guardian emerges at night in woods")

	ctrl.queue_free()
	h.cleanup()


func _test_06_forest_warning_retreat_on_dawn_and_leave_woods() -> void:
	var h := MockPlayerHarness.new(self, "T6")
	h.woods = true
	h.night = true

	var ctrl := ControllerScript.new()
	ctrl.auto_process = false
	add_child(ctrl)
	ctrl.bind_host(h.make_host_dict("p_t6"))
	ctrl.set_config(_fast_cfg(1006))

	_step_for(ctrl, 0.4)
	_assert(ctrl.get_symptoms()["state"] == "LURK_SILHOUETTE" and float(ctrl.get_symptoms()["foliage_disruption"]) > 0.2, "Forest Guardian lurks with foliage disruption")

	# Dawn breaks mid-lurk -> guardian must retreat!
	h.night = false
	_step_for(ctrl, 0.1)
	_assert(ctrl.get_symptoms()["state"] == "RETREAT", "Forest Guardian retreats immediately when dawn breaks")
	_step_for(ctrl, 0.4)
	_assert(ctrl.get_active_encounter() == "none", "Forest Guardian finishes dawn retreat")

	# Clear cooldown, re-enter at night, then step out of woods -> retreat!
	ctrl.clear_cooldowns()
	h.night = true
	h.woods = true
	_step_for(ctrl, 0.35)
	_assert(ctrl.get_active_encounter() == "forest", "Forest Guardian re-emerges at night")
	h.woods = false
	_step_for(ctrl, 0.1)
	_assert(ctrl.get_symptoms()["state"] == "RETREAT", "Forest Guardian retreats when player leaves woods")

	ctrl.queue_free()
	h.cleanup()


func _test_07_forest_blocked_vehicle_and_busy() -> void:
	var h := MockPlayerHarness.new(self, "T7")
	h.woods = true
	h.night = true
	var ctrl := ControllerScript.new()
	ctrl.auto_process = false
	add_child(ctrl)
	ctrl.bind_host(h.make_host_dict("p_t7"))
	ctrl.set_config(_fast_cfg(1007))

	h.vehicle_obj = Node3D.new()
	_assert(not bool(ctrl.check_forest_eligibility()["eligible"]), "Forest Guardian blocked in vehicle")
	h.vehicle_obj.free()
	h.vehicle_obj = null

	h.busy_flag = true
	_assert(not bool(ctrl.check_forest_eligibility()["eligible"]), "Forest Guardian blocked when host busy()")

	ctrl.queue_free()
	h.cleanup()


func _test_08_forest_full_tumble_teleport_and_restore() -> void:
	var h := MockPlayerHarness.new(self, "T8")
	h.woods = true
	h.night = true
	h.player.global_position = Vector3(-40.0, 0.0, -50.0)

	var ctrl := ControllerScript.new()
	ctrl.auto_process = false
	add_child(ctrl)
	ctrl.bind_host(h.make_host_dict("p_t8"))
	ctrl.set_config(_fast_cfg(1008))

	_step_for(ctrl, 2.2)
	_assert(ctrl.get_active_encounter() == "none", "Forest tumble-and-teleport completes cleanly")
	_assert(h.player.global_position.distance_to(h.forest_safe_xf.origin) < 0.05, "Player placed safely at safe_transform('forest_clear')")
	_assert(h.snap_count >= 1 and not h.locked, "Forest teleport called camera_snap() and unlocked player")
	_assert(h.player.collision_layer == 5 and h.companion.collision_layer == 3 and h.prop.collision_layer == 4 and not h.prop.freeze, "Forest restored player/pet/prop collision & freeze")

	ctrl.queue_free()
	h.cleanup()


func _test_09_two_players_independent_and_one_at_a_time() -> void:
	var dir := DirectorScript.new()
	add_child(dir)

	var h1 := MockPlayerHarness.new(self, "P1")
	h1.swimming = true
	h1.water_info = {"zone": "deep", "depth": 35.0, "level": 0.0, "offshore": 140.0}

	var h2 := MockPlayerHarness.new(self, "P2")
	h2.woods = true
	h2.night = true

	var c1 = dir.bind_player("p1", h1.make_host_dict("p1"), false)
	var c2 = dir.bind_player("p2", h2.make_host_dict("p2"), false)
	c1.set_config(_fast_cfg(2001))
	c2.set_config(_fast_cfg(2002))

	# Step both independently
	for _i in range(8):
		dir.step_all(0.05)

	_assert(c1.get_active_encounter() == "ocean" and c2.get_active_encounter() == "forest", "Split-screen P1 (ocean) and P2 (forest) run independently")

	# Enforce one-at-a-time per player
	_assert(not c1.trigger_encounter("forest", false), "P1 cannot start a second encounter while ocean is active")
	_assert(not c2.trigger_encounter("ocean", false), "P2 cannot start a second encounter while forest is active")

	# Opting out P1 must NOT cancel P2!
	dir.set_player_opt_out("p1", true)
	_assert(c1.get_active_encounter() == "none" and c2.get_active_encounter() == "forest", "Opting out P1 leaves P2 encounter untouched")

	# Locking P2 mid-tumble must NOT lock P1 or modify P1's camera!
	for _i in range(22):
		dir.step_all(0.05)
	_assert(not h1.locked and is_zero_approx(h1.cam.h_offset) and is_zero_approx(h1.cam.v_offset), "P2 encounter never locks P1 or modifies P1 camera")

	dir.queue_free()
	h1.cleanup()
	h2.cleanup()


func _test_10_safe_restore_on_cancel_opt_out_disable() -> void:
	for kind in ["ocean", "forest"]:
		for mode in ["cancel", "opt_out", "disable"]:
			var h := MockPlayerHarness.new(self, "T10_%s_%s" % [kind, mode])
			if kind == "ocean":
				h.swimming = true
				h.water_info = {"zone": "deep", "depth": 35.0, "level": 0.0, "offshore": 140.0}
				h.player.global_position = Vector3(12.0, 0.0, -40.0)
			else:
				h.woods = true
				h.night = true
				h.player.global_position = Vector3(-15.0, 0.5, 45.0)
			h.companion.global_position = h.player.global_position + Vector3(2.0, 0.0, 1.0)
			h.prop.global_position = h.player.global_position + Vector3(-1.5, 0.5, 0.0)

			var orig_p_xf := h.player.global_transform
			var orig_c_xf := h.companion.global_transform
			var orig_prop_xf := h.prop.global_transform
			var orig_p_vel := h.player.velocity
			var orig_c_vel := h.companion.velocity
			var orig_prop_vel := h.prop.linear_velocity

			var ctrl := ControllerScript.new()
			ctrl.auto_process = false
			add_child(ctrl)
			ctrl.bind_host(h.make_host_dict("p_t10_%s_%s" % [kind, mode]))
			ctrl.set_config(_fast_cfg(3010))

			# Advance into capture stage (GULP_BREACH or PLAYFUL_TUMBLE)
			_step_for(ctrl, 1.35)
			var expected_state := "GULP_BREACH" if kind == "ocean" else "PLAYFUL_TUMBLE"
			_assert(ctrl.get_symptoms()["state"] == expected_state and h.locked, "Entered %s before testing %s" % [expected_state, mode])

			if mode == "cancel":
				ctrl.cancel_encounter("test_abort")
			elif mode == "opt_out":
				ctrl.set_opt_out(true)
			else:
				ctrl.set_enabled(false)

			var sym := ctrl.get_symptoms()
			_assert(ctrl.get_active_encounter() == "none" and not h.locked, "%s '%s' unlocked player and cleared active state" % [kind, mode])
			_assert(float(sym["cooldown_remaining"]) > 0.0, "%s '%s' started cooldown after cancellation" % [kind, mode])
			_assert(h.player.global_position.distance_to(orig_p_xf.origin) < 0.05, "%s '%s' restored player original transform" % [kind, mode])
			_assert(h.companion.global_position.distance_to(orig_c_xf.origin) < 0.05, "%s '%s' restored companion original transform" % [kind, mode])
			_assert(h.prop.global_position.distance_to(orig_prop_xf.origin) < 0.05, "%s '%s' restored prop original transform" % [kind, mode])
			_assert(h.player.visible and h.player.collision_layer == 5 and h.player.collision_mask == 7 and h.player.velocity == orig_p_vel, "%s '%s' preserved player visibility/collision/velocity" % [kind, mode])
			_assert(h.companion.visible and h.companion.collision_layer == 3 and h.companion.collision_mask == 9 and h.companion.velocity == orig_c_vel, "%s '%s' preserved companion visibility/collision/velocity" % [kind, mode])
			_assert(h.prop.visible and h.prop.collision_layer == 4 and h.prop.collision_mask == 6 and not h.prop.freeze and h.prop.linear_velocity == orig_prop_vel, "%s '%s' preserved prop visibility/collision/freeze/velocity" % [kind, mode])
			_assert(is_zero_approx(h.cam.h_offset) and is_zero_approx(h.cam.v_offset), "%s '%s' restored camera offsets" % [kind, mode])

			ctrl.queue_free()
			h.cleanup()


func _test_11_missing_partial_and_freed_host_safety() -> void:
	var ctrl := ControllerScript.new()
	ctrl.auto_process = false
	add_child(ctrl)

	# Unbound step
	_step_for(ctrl, 0.3)
	_assert(not ctrl.is_host_valid() and ctrl.get_active_encounter() == "none", "Unbound controller steps safely without crash")

	# Empty dict host
	_assert(not ctrl.bind_host({}), "Empty host dictionary rejected safely")
	_step_for(ctrl, 0.2)

	# Partial host missing required core callbacks MUST fail closed
	var h := MockPlayerHarness.new(self, "T11_FailClosed")
	h.swimming = true
	h.woods = true
	h.night = true
	for missing_key in ["busy", "vehicle", "safe_transform", "place_player", "set_locked"]:
		var bad_host := h.make_host_dict("bad_" + missing_key)
		bad_host.erase(missing_key)
		_assert(not ctrl.bind_host(bad_host) and not ctrl.is_host_valid(), "Missing required callback '%s' fails closed" % missing_key)
		_assert(not bool(ctrl.check_ocean_eligibility()["eligible"]) and not bool(ctrl.check_forest_eligibility()["eligible"]), "Missing '%s' blocks both encounters" % missing_key)

	# Empty ocean zone must be rejected
	h.water_info = {"zone": "", "depth": 40.0, "level": 0.0, "offshore": 160.0}
	_assert(ctrl.bind_host(h.make_host_dict("empty_zone")), "Valid full host binds cleanly")
	var ez := ctrl.check_ocean_eligibility()
	_assert(not bool(ez["eligible"]) and str(ez["reason"]) == "empty_zone", "Empty ocean zone rejected with reason 'empty_zone'")

	# Freed player detected cleanly without crash
	var temp_player := h.player
	temp_player.free()
	_step_for(ctrl, 0.2)
	_assert(not ctrl.is_host_valid(), "Freed player detected cleanly without crash")

	ctrl.queue_free()
	h.cleanup()


func _test_12_deterministic_reproducibility() -> void:
	var traces: Array[Dictionary] = []
	for run_idx in range(2):
		var h := MockPlayerHarness.new(self, "Det_" + str(run_idx))
		h.swimming = true
		h.player.global_position = Vector3(10.0, 0.0, 20.0)
		h.water_info = {"zone": "deep", "depth": 35.0, "level": 0.0, "offshore": 130.0}

		var ctrl := ControllerScript.new()
		ctrl.auto_process = false
		add_child(ctrl)
		ctrl.bind_host(h.make_host_dict("det"))
		ctrl.set_config(_fast_cfg(77777))
		_step_for(ctrl, 0.85)
		traces.append(ctrl.get_symptoms())
		ctrl.queue_free()
		h.cleanup()

	_assert(
		traces[0]["state"] == traces[1]["state"]
		and is_equal_approx(float(traces[0]["distance_m"]), float(traces[1]["distance_m"]))
		and (traces[0]["creature_position"] as Vector3).is_equal_approx(traces[1]["creature_position"] as Vector3),
		"Identical seed & inputs produce bit-consistent deterministic encounter state & creature position"
	)


func _test_13_module_hygiene_no_class_name_no_network() -> void:
	var scripts_dir := "res://expansions/giants/scripts"
	var d := DirAccess.open(scripts_dir)
	var clean := true
	if d != null:
		d.list_dir_begin()
		var fname := d.get_next()
		while fname != "":
			if fname.ends_with(".gd"):
				var content := FileAccess.get_file_as_string(scripts_dir + "/" + fname)
				if content.find("
class_name ") != -1 or content.begins_with("class_name "):
					clean = false
					printerr("Found forbidden class_name in ", fname)
				if content.find("HTTPRequest") != -1 or content.find("HTTPClient") != -1:
					clean = false
					printerr("Found forbidden network call in ", fname)
			fname = d.get_next()
		d.list_dir_end()
	_assert(clean, "Module hygiene verified: zero class_name declarations and zero network calls")


func _test_14_meaningful_retreat_by_moving_away() -> void:
	# 1. Ocean: swim away while STILL in eligible deep water
	var ho := MockPlayerHarness.new(self, "T14_OceanAway")
	ho.swimming = true
	ho.water_info = {"zone": "deep", "depth": 40.0, "level": 0.0, "offshore": 200.0}
	ho.player.global_position = Vector3(0.0, 0.0, -100.0)
	var co := ControllerScript.new()
	co.auto_process = false
	add_child(co)
	co.bind_host(ho.make_host_dict("t14_ocean"))
	co.set_config(_fast_cfg(4014))
	_step_for(co, 0.35)
	_assert(co.get_symptoms()["state"] == "DISTANT_SILHOUETTE", "Ocean entered DISTANT_SILHOUETTE before swim-away retreat")
	var o_retreat_dir: Vector3 = co.get_symptoms()["retreat_direction"]
	ho.player.global_position += o_retreat_dir * 22.0
	_step_for(co, 0.15)
	var o_sym := co.get_symptoms()
	_assert(o_sym["state"] == "RETREAT" and str(o_sym["last_event"]) == "player_swam_away", "Swimming away in deep ocean triggers meaningful RETREAT before reaching shore")
	co.queue_free()
	ho.cleanup()

	# 2. Forest: run away while STILL in eligible night woods
	var hf := MockPlayerHarness.new(self, "T14_ForestAway")
	hf.woods = true
	hf.night = true
	hf.player.global_position = Vector3(0.0, 0.5, 60.0)
	var cf := ControllerScript.new()
	cf.auto_process = false
	add_child(cf)
	cf.bind_host(hf.make_host_dict("t14_forest"))
	cf.set_config(_fast_cfg(4015))
	_step_for(cf, 0.35)
	_assert(cf.get_symptoms()["state"] == "LURK_SILHOUETTE", "Forest entered LURK_SILHOUETTE before run-away retreat")
	var f_retreat_dir: Vector3 = cf.get_symptoms()["retreat_direction"]
	hf.player.global_position += f_retreat_dir * 18.0
	_step_for(cf, 0.15)
	var f_sym := cf.get_symptoms()
	_assert(f_sym["state"] == "RETREAT" and str(f_sym["last_event"]) == "player_ran_away", "Running away in night woods triggers meaningful RETREAT before leaving woods")
	cf.queue_free()
	hf.cleanup()


func _test_15_mid_capture_interruptions_busy_vehicle_daylight() -> void:
	# 1. Ocean interrupted mid-GULP_BREACH by busy()
	var h1 := MockPlayerHarness.new(self, "T15_OceanBusy")
	h1.swimming = true
	h1.water_info = {"zone": "deep", "depth": 35.0, "level": 0.0, "offshore": 140.0}
	h1.player.global_position = Vector3(5.0, 0.0, -50.0)
	var orig1 := h1.player.global_position
	var c1 := ControllerScript.new()
	c1.auto_process = false
	add_child(c1)
	c1.bind_host(h1.make_host_dict("t15_ob"))
	c1.set_config(_fast_cfg(5015))
	_step_for(c1, 1.35)
	_assert(c1.get_symptoms()["state"] == "GULP_BREACH" and h1.locked, "Ocean entered GULP_BREACH before busy interruption")
	h1.busy_flag = true
	_step_for(c1, 0.10)
	_assert(c1.get_active_encounter() == "none" and not h1.locked and h1.player.global_position.distance_to(orig1) < 0.05, "Ocean busy() mid-capture cancels cleanly and restores player transform")
	c1.queue_free()
	h1.cleanup()

	# 2. Ocean interrupted mid-GULP_BREACH by vehicle()
	var h2 := MockPlayerHarness.new(self, "T15_OceanVeh")
	h2.swimming = true
	h2.water_info = {"zone": "deep", "depth": 35.0, "level": 0.0, "offshore": 140.0}
	h2.player.global_position = Vector3(-8.0, 0.0, -55.0)
	var orig2 := h2.player.global_position
	var c2 := ControllerScript.new()
	c2.auto_process = false
	add_child(c2)
	c2.bind_host(h2.make_host_dict("t15_ov"))
	c2.set_config(_fast_cfg(5016))
	_step_for(c2, 1.35)
	h2.vehicle_obj = "boat"
	_step_for(c2, 0.10)
	_assert(c2.get_active_encounter() == "none" and not h2.locked and h2.player.global_position.distance_to(orig2) < 0.05, "Ocean vehicle() mid-capture cancels cleanly and restores player transform")
	c2.queue_free()
	h2.cleanup()

	# 3. Forest interrupted mid-PLAYFUL_TUMBLE by dawn (is_night -> false)
	var h3 := MockPlayerHarness.new(self, "T15_ForestDawn")
	h3.woods = true
	h3.night = true
	h3.player.global_position = Vector3(14.0, 0.5, 52.0)
	var orig3 := h3.player.global_position
	var c3 := ControllerScript.new()
	c3.auto_process = false
	add_child(c3)
	c3.bind_host(h3.make_host_dict("t15_fd"))
	c3.set_config(_fast_cfg(5017))
	_step_for(c3, 1.35)
	_assert(c3.get_symptoms()["state"] == "PLAYFUL_TUMBLE" and h3.locked, "Forest entered PLAYFUL_TUMBLE before daylight interruption")
	h3.night = false
	_step_for(c3, 0.10)
	_assert(c3.get_active_encounter() == "none" and not h3.locked and h3.player.global_position.distance_to(orig3) < 0.05, "Forest daylight mid-capture cancels cleanly and restores player transform")
	c3.queue_free()
	h3.cleanup()


func _test_16_multiplayer_capture_isolation_and_facing() -> void:
	var dir := DirectorScript.new()
	add_child(dir)

	var h1 := MockPlayerHarness.new(self, "T16_P1")
	h1.swimming = true
	h1.water_info = {"zone": "deep", "depth": 35.0, "level": 0.0, "offshore": 150.0}
	h1.player.global_position = Vector3(0.0, 0.0, -80.0)

	var h2 := MockPlayerHarness.new(self, "T16_P2")
	h2.woods = true
	h2.night = true
	h2.player.global_position = Vector3(0.0, 0.5, 70.0)

	# Share P1's companion & prop with P2, AND deliberately include the other player in companions()
	var shared_pet := h1.companion
	var shared_prop := h1.prop
	var host1 := h1.make_host_dict("t16_p1")
	host1["companions"] = func() -> Array: return [shared_pet, h2.player]
	var host2 := h2.make_host_dict("t16_p2")
	host2["companions"] = func() -> Array: return [shared_pet, h1.player]
	host2["release_grab"] = func() -> Node3D: return shared_prop

	var c1 = dir.bind_player("t16_p1", host1, false)
	var c2 = dir.bind_player("t16_p2", host2, false)
	c1.set_config(_fast_cfg(6016))
	c2.set_config(_fast_cfg(6017))

	# Step into approach first & verify BOTH creatures face their target players (-Z forward)
	for _i in range(10):
		dir.step_all(0.05)
	var o_rig: Node3D = c1._ocean.get_rig()
	var f_rig: Node3D = c2._forest.get_rig()
	var o_to_p := (h1.player.global_position - o_rig.global_position)
	o_to_p.y = 0.0
	var o_fwd := -o_rig.global_transform.basis.z
	o_fwd.y = 0.0
	_assert(o_fwd.normalized().dot(o_to_p.normalized()) > 0.9, "Pelagic Leviathan faces target player during approach")

	var f_to_p := (h2.player.global_position - f_rig.global_position)
	f_to_p.y = 0.0
	var f_fwd := -f_rig.global_transform.basis.z
	f_fwd.y = 0.0
	_assert(f_fwd.normalized().dot(f_to_p.normalized()) > 0.9, "Forest Guardian faces target player during approach")

	# Advance P1 into GULP_BREACH first so P1 claims shared_pet & shared_prop
	for _i in range(18):
		c1.step(0.05)
	_assert(c1.get_symptoms()["state"] == "GULP_BREACH", "P1 entered GULP_BREACH and claimed shared companion/prop")
	_assert(h2.player.collision_layer == 5, "P1 never captured P2 even when P2 was in companions()")

	# Now advance P2 into PLAYFUL_TUMBLE — P2 must NOT hijack shared_pet, shared_prop, or P1!
	var pet_pos_p1 := shared_pet.global_position
	for _i in range(18):
		c2.step(0.05)
	_assert(c2.get_symptoms()["state"] == "PLAYFUL_TUMBLE", "P2 entered PLAYFUL_TUMBLE independently")
	_assert(shared_pet.global_position.distance_to(pet_pos_p1) < 0.05, "P2 did not hijack shared companion already captured by P1")
	_assert(c2._forest._captured_prop == null, "P2 did not hijack shared prop already captured by P1")

	# Cancel P1 -> metadata lock on shared_pet & shared_prop is released cleanly
	c1.cancel_encounter("done")
	_assert(not shared_pet.has_meta("_giants_captured_by_owner") and not shared_prop.has_meta("_giants_captured_by_owner"), "Entity capture metadata locks released cleanly after P1 cancel")

	dir.queue_free()
	h1.cleanup()
	h2.cleanup()


func _test_17_shallow_lane_11_4m_and_seabed_clearance() -> void:
	# Dedicated mainland southeast lane: depth max 11.4m, offshore 115m, radius 245m
	var h := MockPlayerHarness.new(self, "T17_ShallowLane")
	h.swimming = true
	h.player.global_position = Vector3(120.0, 0.0, -115.0)
	h.water_info = {"zone": "se_lane", "depth": 11.4, "level": 0.0, "offshore": 115.0}
	# Intentionally test a dangerously deep release transform to verify seabed clearance clamping
	h.ocean_safe_xf = Transform3D(Basis.IDENTITY, Vector3(110.0, -12.0, -110.0))

	var ctrl := ControllerScript.new()
	ctrl.auto_process = false
	add_child(ctrl)
	ctrl.bind_host(h.make_host_dict("t17_lane"))
	ctrl.set_config(_fast_cfg(7001))

	var elig_lane: Dictionary = ctrl.check_ocean_eligibility()
	_assert(bool(elig_lane["eligible"]), "Ocean eligible at 11.4m depth, offshore 115m in dedicated 'se_lane'")

	# Still reject genuinely shallow water (5.0m) and land (0.0m)
	h.water_info = {"zone": "se_lane", "depth": 5.0, "level": 0.0, "offshore": 115.0}
	var elig_shallow: Dictionary = ctrl.check_ocean_eligibility()
	_assert(not bool(elig_shallow["eligible"]) and str(elig_shallow["reason"]) == "too_shallow", "Ocean still rejects genuinely shallow 5.0m water")

	h.water_info = {"zone": "land", "depth": 0.0, "level": 0.0, "offshore": 0.0}
	var elig_land: Dictionary = ctrl.check_ocean_eligibility()
	_assert(not bool(elig_land["eligible"]), "Ocean still rejects land")

	# Restore 11.4m lane and step full encounter, asserting zero seabed clipping on every frame
	h.water_info = {"zone": "se_lane", "depth": 11.4, "level": 0.0, "offshore": 115.0}
	var seabed_y := -11.4
	var min_keel_allowed := seabed_y + 1.2 - 0.05
	var min_ent_allowed := seabed_y + 1.2 - 0.05
	var min_keel_seen := 999.0
	var min_player_y_seen := 999.0
	var min_pet_y_seen := 999.0
	var min_prop_y_seen := 999.0
	for _i in range(95):
		ctrl.step(0.05)
		var rig: Node3D = ctrl._ocean.get_rig()
		if rig != null and is_instance_valid(rig):
			var keel_y := rig.global_position.y - 5.5
			min_keel_seen = minf(min_keel_seen, keel_y)
		min_player_y_seen = minf(min_player_y_seen, h.player.global_position.y)
		min_pet_y_seen = minf(min_pet_y_seen, h.companion.global_position.y)
		min_prop_y_seen = minf(min_prop_y_seen, h.prop.global_position.y)

	_assert(ctrl.get_active_encounter() == "none" and ctrl.get_symptoms()["ocean_cooldown"] > 0.0, "11.4m lane full ocean encounter completed cleanly")
	_assert(min_keel_seen >= min_keel_allowed, "Leviathan keel never clipped 11.4m seabed (min keel %.2fm >= %.2fm)" % [min_keel_seen, min_keel_allowed])
	_assert(min_player_y_seen >= min_ent_allowed, "Player never clipped 11.4m seabed (min y %.2fm >= %.2fm)" % [min_player_y_seen, min_ent_allowed])
	_assert(min_pet_y_seen >= min_ent_allowed and min_prop_y_seen >= min_ent_allowed, "Companion & prop never clipped 11.4m seabed")
	_assert(h.player.global_position.y >= min_ent_allowed, "Release clamped above 11.4m seabed even when safe_transform was underwater")

	# Also verify RETREAT at 11.4m never plunges below seabed
	ctrl.clear_cooldowns()
	h.player.global_position = Vector3(120.0, 0.0, -115.0)
	_step_for(ctrl, 0.35)
	_assert(ctrl.get_symptoms()["state"] == "DISTANT_SILHOUETTE", "Re-entered silhouette at 11.4m before retreat clearance check")
	h.water_info = {"zone": "shallow", "depth": 3.0, "level": 0.0, "offshore": 15.0}
	var min_retreat_keel := 999.0
	for _i in range(30):
		ctrl.step(0.05)
		var rig: Node3D = ctrl._ocean.get_rig()
		if rig != null and is_instance_valid(rig):
			min_retreat_keel = minf(min_retreat_keel, rig.global_position.y - 5.5)
	_assert(min_retreat_keel >= min_keel_allowed, "Retreat dive stayed above 11.4m seabed (min keel %.2fm)" % min_retreat_keel)

	ctrl.queue_free()
	h.cleanup()


func _test_18_per_player_ocean_and_forest_toggles() -> void:
	var dir := DirectorScript.new()
	add_child(dir)

	var h1 := MockPlayerHarness.new(self, "T18_P1")
	h1.swimming = true
	h1.water_info = {"zone": "se_lane", "depth": 11.4, "level": 0.0, "offshore": 115.0}
	h1.player.global_position = Vector3(10.0, 0.0, -115.0)
	var orig_p1 := h1.player.global_position

	var h2 := MockPlayerHarness.new(self, "T18_P2")
	h2.swimming = true
	h2.water_info = {"zone": "se_lane", "depth": 11.4, "level": 0.0, "offshore": 115.0}
	h2.player.global_position = Vector3(-40.0, 0.0, -120.0)

	var c1 = dir.bind_player("t18_p1", h1.make_host_dict("t18_p1"), false)
	var c2 = dir.bind_player("t18_p2", h2.make_host_dict("t18_p2"), false)
	c1.set_config(_fast_cfg(8001))
	c2.set_config(_fast_cfg(8002))

	# Step both into ocean GULP_BREACH
	for _i in range(27):
		dir.step_all(0.05)
	_assert(c1.get_symptoms()["state"] == "GULP_BREACH" and c2.get_symptoms()["state"] == "GULP_BREACH", "Both players entered ocean GULP_BREACH")

	# Disabling forest_enabled on P1 must NOT cancel P1's active ocean encounter!
	c1.forest_enabled = false
	_assert(c1.get_active_encounter() == "ocean" and c1.get_symptoms()["state"] == "GULP_BREACH", "Disabling forest_enabled leaves active ocean encounter untouched")

	# Disabling ocean_enabled on P1 immediately cancels P1's ocean encounter & restores state, leaving P2 untouched!
	dir.set_player_ocean_enabled("t18_p1", false)
	_assert(c1.get_active_encounter() == "none" and not h1.locked and h1.player.global_position.distance_to(orig_p1) < 0.05, "ocean_enabled = false immediately cancels active ocean & restores P1")
	_assert(not c1.ocean_enabled and not bool(c1.get_symptoms()["ocean_enabled"]), "P1 ocean_enabled reflected in property & symptoms")
	_assert(c2.ocean_enabled and c2.get_active_encounter() == "ocean", "Disabling P1 ocean_enabled leaves P2 ocean encounter untouched")
	_assert(not c1.trigger_encounter("ocean", false), "trigger_encounter('ocean') blocked while ocean_enabled == false")

	# Re-enable forest_enabled on P1, move P1 to night woods -> forest works while ocean stays disabled
	c1.clear_cooldowns()
	c1.forest_enabled = true
	h1.swimming = false
	h1.woods = true
	h1.night = true
	h1.player.global_position = Vector3(12.0, 0.5, 62.0)
	var orig_f1 := h1.player.global_position
	_step_for(c1, 1.35)
	_assert(c1.get_active_encounter() == "forest" and c1.get_symptoms()["state"] == "PLAYFUL_TUMBLE", "Forest works independently while ocean_enabled == false")

	# Disabling ocean_enabled again (already false) or toggling ocean_enabled = true leaves forest intact
	c1.ocean_enabled = true
	_assert(c1.get_active_encounter() == "forest", "Toggling ocean_enabled leaves active forest encounter untouched")

	# Disabling forest_enabled immediately cancels active forest & restores P1
	c1.forest_enabled = false
	_assert(c1.get_active_encounter() == "none" and not h1.locked and h1.player.global_position.distance_to(orig_f1) < 0.05, "forest_enabled = false immediately cancels active forest & restores P1")
	_assert(not c1.trigger_encounter("forest", false), "trigger_encounter('forest') blocked while forest_enabled == false")

	dir.queue_free()
	h1.cleanup()
	h2.cleanup()


func _test_19_forest_dry_woodland_clearings() -> void:
	var h := MockPlayerHarness.new(self, "T19_DryClearing")
	h.night = true
	h.woods = true
	h.swimming = false
	h.water_info = {"zone": "land", "depth": 0.0, "level": 0.0, "offshore": 0.0}
	h.player.global_position = Vector3(45.0, 1.2, 85.0)
	h.forest_safe_xf = Transform3D(Basis.IDENTITY, Vector3(38.0, 1.2, 72.0))

	var ctrl := ControllerScript.new()
	ctrl.auto_process = false
	add_child(ctrl)
	ctrl.bind_host(h.make_host_dict("t19_dry"))
	ctrl.set_config(_fast_cfg(9001))

	var elig: Dictionary = ctrl.check_forest_eligibility()
	_assert(bool(elig["eligible"]), "Forest Guardian eligible in dry woodland clearing at night when in_woods() returns true")

	_step_for(ctrl, 4.5)
	_assert(ctrl.get_active_encounter() == "none" and ctrl.get_symptoms()["forest_cooldown"] > 0.0, "Forest Guardian completes full encounter in dry woodland clearing")
	_assert(h.player.global_position.distance_to(h.forest_safe_xf.origin) < 0.5, "Player placed safely on clear ground after dry clearing encounter")

	ctrl.queue_free()
	h.cleanup()


func _test_20_friend_npc_exclusion_and_spray_mist_fix() -> void:
	# Build 5 friendly NPCs with different tagging mechanisms + 1 player pet
	var npcs: Array[CharacterBody3D] = []
	var npc_orig_positions: Array[Vector3] = []
	for i in range(5):
		var npc := CharacterBody3D.new()
		npc.name = "FriendNPC_%d" % i
		npc.collision_layer = 9
		npc.collision_mask = 9
		npc.velocity = Vector3(0.5, 0.0, 0.0)
		add_child(npc)
		npc.global_position = Vector3(5.0 + float(i) * 3.0, 0.5, -100.0)
		npcs.append(npc)
		npc_orig_positions.append(npc.global_position)

	npcs[0].set_meta("is_friend_npc", true)
	npcs[1].set_meta("giants_exclude", true)
	npcs[2].add_to_group("friend_npc")
	npcs[3].add_to_group("npc")
	npcs[4].set_meta("owner_id", "some_other_player")

	# --- Part A: Ocean encounter must NEVER affect any friend NPC ---
	var ho := MockPlayerHarness.new(self, "T20_OceanNPC")
	ho.swimming = true
	ho.water_info = {"zone": "se_lane", "depth": 11.4, "level": 0.0, "offshore": 115.0}
	ho.player.global_position = Vector3(0.0, 0.0, -115.0)
	ho.companion.set_meta("giants_companion", true)
	ho.companion.set_meta("owner_id", "t20_ocean")
	var host_o := ho.make_host_dict("t20_ocean")
	var mixed_list: Array = [ho.companion]
	for n in npcs:
		mixed_list.append(n)
	host_o["companions"] = func() -> Array: return mixed_list

	var co := ControllerScript.new()
	co.auto_process = false
	add_child(co)
	co.bind_host(host_o)
	co.set_config(_fast_cfg(10001))

	_step_for(co, 1.35)
	_assert(co.get_symptoms()["state"] == "GULP_BREACH", "Ocean entered GULP_BREACH with mixed pet + friend NPCs")
	_assert(co._ocean._captured_companions.size() == 1 and co._ocean._captured_companions[0] == ho.companion, "Ocean captured ONLY player's own pet, zero friend NPCs")
	var ocean_npcs_untouched := true
	for i in range(npcs.size()):
		if npcs[i].global_position.distance_to(npc_orig_positions[i]) > 0.001 or npcs[i].collision_layer != 9 or not npcs[i].visible:
			ocean_npcs_untouched = false
	_assert(ocean_npcs_untouched, "All 5 friend NPCs completely untouched during Ocean GULP_BREACH")
	co.cancel_encounter("done")
	co.queue_free()
	ho.cleanup()

	# --- Part B: Forest encounter must NEVER affect any friend NPC ---
	var hf := MockPlayerHarness.new(self, "T20_ForestNPC")
	hf.night = true
	hf.woods = true
	hf.swimming = false
	hf.player.global_position = Vector3(10.0, 0.5, 65.0)
	hf.companion.set_meta("is_pet", true)
	hf.companion.set_meta("owner_id", "t20_forest")
	var host_f := hf.make_host_dict("t20_forest")
	var mixed_list_f: Array = [hf.companion]
	for n in npcs:
		mixed_list_f.append(n)
	host_f["companions"] = func() -> Array: return mixed_list_f

	var cf := ControllerScript.new()
	cf.auto_process = false
	add_child(cf)
	cf.bind_host(host_f)
	cf.set_config(_fast_cfg(10002))

	_step_for(cf, 1.35)
	_assert(cf.get_symptoms()["state"] == "PLAYFUL_TUMBLE", "Forest entered PLAYFUL_TUMBLE with mixed pet + friend NPCs")
	_assert(cf._forest._captured_companions.size() == 1 and cf._forest._captured_companions[0] == hf.companion, "Forest captured ONLY player's own pet, zero friend NPCs")
	var forest_npcs_untouched := true
	for i in range(npcs.size()):
		if npcs[i].global_position.distance_to(npc_orig_positions[i]) > 0.001 or npcs[i].collision_layer != 9 or not npcs[i].visible:
			forest_npcs_untouched = false
	_assert(forest_npcs_untouched, "All 5 friend NPCs completely untouched during Forest PLAYFUL_TUMBLE")
	cf.cancel_encounter("done")

	# --- Part C: Strict require_companion_opt_in & is_capturable_companion callback ---
	var plain_entity := CharacterBody3D.new()
	add_child(plain_entity)
	cf.clear_cooldowns()
	var opt_cfg := _fast_cfg(10003)
	opt_cfg["require_companion_opt_in"] = true
	cf.set_config(opt_cfg)
	host_f["companions"] = func() -> Array: return [hf.companion, plain_entity]
	cf.bind_host(host_f)
	cf.set_config(opt_cfg)
	_step_for(cf, 1.35)
	_assert(cf._forest._captured_companions.size() == 1 and cf._forest._captured_companions[0] == hf.companion, "require_companion_opt_in captures only explicitly opted-in pet")
	cf.cancel_encounter("done")

	# Custom host filter callback
	cf.clear_cooldowns()
	host_f["is_capturable_companion"] = func(_n: Node3D) -> bool: return false
	cf.bind_host(host_f)
	cf.set_config(_fast_cfg(10004))
	_step_for(cf, 1.35)
	_assert(cf._forest._captured_companions.size() == 0, "Host is_capturable_companion callback can explicitly exclude companions")
	cf.cancel_encounter("done")

	cf.queue_free()
	hf.cleanup()
	plain_entity.queue_free()
	for n in npcs:
		n.queue_free()

	# --- Part D: Verify spray_mist.png exists & leviathan_rig uses spray_mist (no hollow foam_ring geyser) ---
	_assert(FileAccess.file_exists("res://expansions/giants/assets/textures/spray_mist.png"), "spray_mist.png asset exists")
	var rig_src := FileAccess.get_file_as_string("res://expansions/giants/scripts/leviathan_rig.gd")
	_assert(rig_src.contains("spray_mist.png") and not rig_src.contains("foam_ring.png"), "leviathan_rig.gd uses spray_mist.png instead of hollow foam_ring.png")
