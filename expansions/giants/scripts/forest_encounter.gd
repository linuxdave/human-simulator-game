extends Node3D
## Independent Night Forest Guardian (~17.5m) Encounter State Machine (per-player).
## STRICTLY NIGHT-ONLY (is_night() == true) AND WOODS-ONLY (in_woods(pos) == true).
## Stages:
##   IDLE -> LURK_SILHOUETTE -> STALK_APPROACH -> PLAYFUL_TUMBLE -> TELEPORT_CLEAR_GROUND -> COOLDOWN
##   (With meaningful RETREAT if player runs away from the Guardian, leaves woods,
##    dawn breaks, boards vehicle, host becomes busy, or cancels.)

const GuardianRigScript := preload("res://expansions/giants/scripts/forest_guardian_rig.gd")

enum State {
	IDLE,
	LURK_SILHOUETTE,
	STALK_APPROACH,
	PLAYFUL_TUMBLE,
	TELEPORT_CLEAR_GROUND,
	RETREAT,
	COOLDOWN,
}

const STATE_NAMES := {
	State.IDLE: "IDLE",
	State.LURK_SILHOUETTE: "LURK_SILHOUETTE",
	State.STALK_APPROACH: "STALK_APPROACH",
	State.PLAYFUL_TUMBLE: "PLAYFUL_TUMBLE",
	State.TELEPORT_CLEAR_GROUND: "TELEPORT_CLEAR_GROUND",
	State.RETREAT: "RETREAT",
	State.COOLDOWN: "COOLDOWN",
}

var state: int = State.IDLE
var state_time: float = 0.0
var eligible_dwell: float = 0.0
var cooldown_remaining: float = 0.0
var last_event: String = ""

var _rig: Node3D = null
var _approach_dir: Vector3 = Vector3.FORWARD
var _encounter_anchor_pos: Vector3 = Vector3.ZERO
var _captured_prop: Node3D = null
var _captured_companions: Array[Node3D] = []
var _start_player_pos: Vector3 = Vector3.ZERO
var _safe_clear_xf: Transform3D = Transform3D.IDENTITY
var _footstep_pulse: float = 0.0
var _foliage_disruption: float = 0.0
var _distance_m: float = 999.0
var _warning_level: float = 0.0
var _retreat_direction: Vector3 = Vector3.ZERO

signal encounter_started(kind: String)
signal encounter_ended(kind: String, reason: String)
signal state_changed(kind: String, new_state: String)


func is_active() -> bool:
	return state != State.IDLE and state != State.COOLDOWN


func get_state_name() -> String:
	return STATE_NAMES.get(state, "UNKNOWN")


func get_rig() -> Node3D:
	return _rig


func check_eligibility(host, cfg: Dictionary) -> Dictionary:
	if not bool(cfg.get("enabled", true)):
		return {"eligible": false, "reason": "disabled"}
	if bool(cfg.get("opted_out", false)):
		return {"eligible": false, "reason": "opted_out"}
	if not bool(cfg.get("forest_enabled", cfg.get("enable_forest", true))):
		return {"eligible": false, "reason": "forest_disabled"}
	if host == null or not host.is_valid():
		return {"eligible": false, "reason": "invalid_host"}
	if not host.has_forest_callbacks():
		return {"eligible": false, "reason": "missing_forest_callbacks"}
	if not host.is_night():
		return {"eligible": false, "reason": "daylight"}
	if host.is_busy():
		return {"eligible": false, "reason": "host_busy"}
	if host.is_in_vehicle():
		return {"eligible": false, "reason": "in_vehicle"}
	if host.is_swimming():
		return {"eligible": false, "reason": "swimming"}

	var pos: Vector3 = host.get_player_position()
	if not host.in_woods(pos):
		return {"eligible": false, "reason": "not_in_woods"}

	return {"eligible": true, "reason": "ok"}


func step(delta: float, host, cfg: Dictionary, rng: RandomNumberGenerator, can_start_new: bool) -> void:
	if cooldown_remaining > 0.0:
		cooldown_remaining = maxf(0.0, cooldown_remaining - delta)
		if state == State.COOLDOWN and cooldown_remaining <= 0.0:
			_set_state(State.IDLE, "cooldown_finished")

	_footstep_pulse = maxf(0.0, _footstep_pulse - delta * 2.5)

	if is_active() and (host == null or not host.is_valid()):
		cancel(host, "host_invalid", cfg)
		return

	match state:
		State.IDLE:
			_warning_level = 0.0
			_foliage_disruption = 0.0
			_distance_m = 999.0
			if not can_start_new:
				eligible_dwell = 0.0
				return
			var elig := check_eligibility(host, cfg)
			if bool(elig["eligible"]):
				eligible_dwell += delta
				if eligible_dwell >= float(cfg.get("forest_eligible_dwell_s", 2.0)):
					start_encounter(host, cfg, rng)
			else:
				eligible_dwell = 0.0

		State.LURK_SILHOUETTE:
			state_time += delta
			var check := check_eligibility(host, cfg)
			if not bool(check["eligible"]):
				_begin_retreat(host, cfg, "retreat_" + str(check["reason"]))
				return
			var ppos: Vector3 = host.get_player_position()
			_retreat_direction = (-_approach_dir).normalized()
			var away_dist := _compute_retreat_progress(ppos)
			if away_dist >= float(cfg.get("forest_retreat_escape_dist_m", 14.0)):
				_begin_retreat(host, cfg, "player_ran_away")
				return
			var dur := float(cfg.get("forest_lurk_duration_s", 5.0))
			var t := clampf(state_time / maxf(0.01, dur), 0.0, 1.0)
			var dist := lerpf(float(cfg.get("forest_lurk_dist_m", 46.0)), float(cfg.get("forest_stalk_dist_m", 18.0)) + 10.0, t) + maxf(0.0, away_dist * 0.45)
			_distance_m = dist
			_warning_level = lerpf(0.20, 0.55, t)
			_foliage_disruption = lerpf(0.25, 0.60, t)
			_position_guardian(host, ppos, dist)
			_rig.set_stride_intensity(0.55)
			_rig.set_playful_sweep(0.0)
			_rig.step_animation(delta)
			if _footstep_pulse > 0.05:
				var rs := float(cfg.get("camera_rumble_scale", 1.0)) * 0.03 * _footstep_pulse
				host.apply_camera_rumble(sin(state_time * 28.0) * rs, _footstep_pulse * rs)
			if state_time >= dur:
				_set_state(State.STALK_APPROACH, "guardian_emerging_from_trees")

		State.STALK_APPROACH:
			state_time += delta
			var check := check_eligibility(host, cfg)
			if not bool(check["eligible"]):
				_begin_retreat(host, cfg, "retreat_" + str(check["reason"]))
				return
			var ppos: Vector3 = host.get_player_position()
			_retreat_direction = (-_approach_dir).normalized()
			var away_dist := _compute_retreat_progress(ppos)
			if away_dist >= float(cfg.get("forest_retreat_escape_dist_m", 14.0)):
				_begin_retreat(host, cfg, "player_ran_away")
				return
			var dur := float(cfg.get("forest_stalk_duration_s", 5.0))
			var t := clampf(state_time / maxf(0.01, dur), 0.0, 1.0)
			var dist := lerpf(float(cfg.get("forest_stalk_dist_m", 18.0)) + 10.0, 7.5, t) + maxf(0.0, away_dist * 0.45)
			_distance_m = dist
			_warning_level = lerpf(0.55, 0.95, t)
			_foliage_disruption = lerpf(0.60, 1.0, t)
			_position_guardian(host, ppos, dist)
			_rig.set_stride_intensity(0.95)
			_rig.set_playful_sweep(t * 0.35)
			_rig.step_animation(delta)
			if _footstep_pulse > 0.05:
				var rs := float(cfg.get("camera_rumble_scale", 1.0)) * 0.055 * _footstep_pulse
				host.apply_camera_rumble(sin(state_time * 32.0) * rs, _footstep_pulse * rs)
			if state_time >= dur:
				_begin_playful_tumble(host, cfg)

		State.PLAYFUL_TUMBLE:
			# Safe mid-capture interruption handling (dawn, busy, or vehicle)
			if not host.is_night():
				cancel(host, "interrupted_daylight", cfg)
				return
			if host.is_busy():
				cancel(host, "interrupted_host_busy", cfg)
				return
			if host.is_in_vehicle():
				cancel(host, "interrupted_in_vehicle", cfg)
				return
			state_time += delta
			var dur := float(cfg.get("forest_tumble_duration_s", 2.4))
			var t := clampf(state_time / maxf(0.01, dur), 0.0, 1.0)
			_warning_level = 1.0
			_foliage_disruption = 1.0
			_rig.set_stride_intensity(0.15)
			_rig.set_playful_sweep(sin(t * PI))
			_rig.update_tumble_vortex(_start_player_pos, true, 0.85)
			_rig.step_animation(delta)

			var spin_ang := t * TAU * 2.2
			var lift := sin(t * PI) * 4.8
			var orbit_r := 1.4 * sin(t * PI)
			var tumble_pos := _start_player_pos + Vector3(cos(spin_ang) * orbit_r, lift, sin(spin_ang) * orbit_r)
			var p: Node3D = host.get_player()
			if p != null:
				var tumble_basis := Basis.from_euler(Vector3(0.0, spin_ang, sin(t * PI) * 0.45))
				host.place_player(Transform3D(tumble_basis, tumble_pos))
			for idx in range(_captured_companions.size()):
				var comp := _captured_companions[idx]
				if comp != null and is_instance_valid(comp):
					var c_ang := spin_ang + float(idx + 1) * 1.9
					comp.global_position = _start_player_pos + Vector3(cos(c_ang) * 2.2, lift * 0.85 + 0.3, sin(c_ang) * 2.2)
			if _captured_prop != null and is_instance_valid(_captured_prop):
				_captured_prop.global_position = tumble_pos + Vector3(0.0, 1.5, 0.0)

			if state_time >= dur:
				_begin_teleport(host, cfg)

		State.TELEPORT_CLEAR_GROUND:
			if not host.is_night():
				cancel(host, "interrupted_daylight", cfg)
				return
			if host.is_busy():
				cancel(host, "interrupted_host_busy", cfg)
				return
			if host.is_in_vehicle():
				cancel(host, "interrupted_in_vehicle", cfg)
				return
			state_time += delta
			var dur := float(cfg.get("forest_teleport_duration_s", 1.2))
			var t := clampf(state_time / maxf(0.01, dur), 0.0, 1.0)
			_warning_level = lerpf(0.6, 0.0, t)
			_foliage_disruption = lerpf(0.8, 0.0, t)
			_rig.update_tumble_vortex(_safe_clear_xf.origin, true, 1.0 - t)
			_rig.step_animation(delta)
			var settle_pos := _safe_clear_xf.origin + Vector3(0.0, (1.0 - t) * 1.8, 0.0)
			host.place_player(Transform3D(_safe_clear_xf.basis, settle_pos))
			for idx in range(_captured_companions.size()):
				var comp := _captured_companions[idx]
				if comp != null and is_instance_valid(comp):
					var off := Vector3(cos(float(idx) * 2.0) * 2.1, 0.15, sin(float(idx) * 2.0) * 2.1)
					comp.global_position = settle_pos + off
			if _captured_prop != null and is_instance_valid(_captured_prop):
				_captured_prop.global_position = settle_pos + Vector3(1.5, 0.4, -1.0)

			if state_time >= dur:
				_finish_teleport(host, cfg)

		State.RETREAT:
			state_time += delta
			var dur := float(cfg.get("forest_retreat_duration_s", 2.5))
			var t := clampf(state_time / maxf(0.01, dur), 0.0, 1.0)
			_warning_level = lerpf(0.4, 0.0, t)
			_foliage_disruption = lerpf(0.5, 0.0, t)
			if _rig != null:
				_rig.global_position += _approach_dir * (8.5 * delta)
				_rig.scale = Vector3.ONE * maxf(0.05, 1.0 - t * 0.85)
				_rig.set_stride_intensity(0.6 * (1.0 - t))
				_rig.update_tumble_vortex(Vector3.ZERO, false)
				_rig.step_animation(delta)
			if state_time >= dur:
				_cleanup_rig()
				host.restore_camera_offset()
				cooldown_remaining = float(cfg.get("forest_retreat_cooldown_s", 10.0))
				_set_state(State.COOLDOWN, "guardian_vanished")
				encounter_ended.emit("forest", "retreated")

		State.COOLDOWN:
			_warning_level = 0.0
			_foliage_disruption = 0.0


func start_encounter(host, cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	eligible_dwell = 0.0
	_encounter_anchor_pos = host.get_player_position()
	var angle := rng.randf_range(0.0, TAU)
	_approach_dir = Vector3(cos(angle), 0.0, sin(angle)).normalized()
	_retreat_direction = (-_approach_dir).normalized()
	_ensure_rig(cfg)
	_position_guardian(host, _encounter_anchor_pos, float(cfg.get("forest_lurk_dist_m", 46.0)))
	_set_state(State.LURK_SILHOUETTE, "guardian_lurking_in_woods")
	encounter_started.emit("forest")


func _begin_playful_tumble(host, cfg: Dictionary) -> void:
	var p: Node3D = host.get_player()
	var safe_res: Dictionary = host.get_safe_transform("forest_clear")
	if not bool(safe_res.get("ok", false)):
		_begin_retreat(host, cfg, "invalid_safe_transform")
		return
	_start_player_pos = p.global_position if p != null else Vector3.ZERO
	_safe_clear_xf = safe_res["transform"] as Transform3D

	host.set_locked(true)
	if p != null:
		if host.snapshot_entity(p, "player"):
			host.suspend_entity_physics(p)

	_captured_prop = null
	var prop: Node3D = host.release_grab()
	if prop != null and host.snapshot_entity(prop, "prop"):
		host.suspend_entity_physics(prop)
		_captured_prop = prop

	var require_opt_in := bool(cfg.get("require_companion_opt_in", false))
	_captured_companions.clear()
	for comp in host.get_companions():
		if host.snapshot_entity(comp, "companion", require_opt_in):
			host.suspend_entity_physics(comp)
			_captured_companions.append(comp)

	_rig.play_chime_whoosh()
	_set_state(State.PLAYFUL_TUMBLE, "playful_leaf_tumble")


func _begin_teleport(_host, _cfg: Dictionary) -> void:
	_rig.play_chime_whoosh()
	_set_state(State.TELEPORT_CLEAR_GROUND, "teleport_to_clear_ground")


func _finish_teleport(host, cfg: Dictionary) -> void:
	host.place_player(_safe_clear_xf)
	for idx in range(_captured_companions.size()):
		var comp := _captured_companions[idx]
		if comp != null and is_instance_valid(comp):
			var off := Vector3(cos(float(idx) * 2.0) * 2.2, 0.15, sin(float(idx) * 2.0) * 2.2)
			comp.global_position = _safe_clear_xf.origin + off
	if _captured_prop != null and is_instance_valid(_captured_prop):
		_captured_prop.global_position = _safe_clear_xf.origin + Vector3(1.5, 0.4, -1.0)

	host.restore_all_snapshots(true, false)
	host.restore_camera_offset()
	host.set_locked(false)
	host.camera_snap()

	_captured_prop = null
	_captured_companions.clear()
	_cleanup_rig()
	cooldown_remaining = float(cfg.get("forest_cooldown_s", 45.0))
	_set_state(State.COOLDOWN, "teleported_safe_restore")
	encounter_ended.emit("forest", "completed")


func _begin_retreat(host, _cfg: Dictionary, reason: String) -> void:
	host.restore_camera_offset()
	_set_state(State.RETREAT, reason)


func cancel(host, reason: String = "cancelled", cfg: Dictionary = {}) -> void:
	var was_active := is_active()
	if host != null:
		host.restore_all_snapshots(false, true)
		host.restore_camera_offset()
		if host.is_locked_by_us():
			host.set_locked(false)
	_captured_prop = null
	_captured_companions.clear()
	_cleanup_rig()
	eligible_dwell = 0.0
	_warning_level = 0.0
	_foliage_disruption = 0.0
	_footstep_pulse = 0.0
	_distance_m = 999.0
	state_time = 0.0
	last_event = reason
	if was_active:
		var cd := float(cfg.get("forest_cancel_cooldown_s", cfg.get("forest_retreat_cooldown_s", 10.0)))
		if cd > 0.0:
			cooldown_remaining = maxf(cooldown_remaining, cd)
			state = State.COOLDOWN
		else:
			state = State.IDLE
		state_changed.emit("forest", get_state_name())
		encounter_ended.emit("forest", reason)
	elif state != State.COOLDOWN:
		state = State.IDLE


func get_symptoms() -> Dictionary:
	return {
		"state": get_state_name(),
		"warning_level": _warning_level,
		"distance_m": _distance_m,
		"retreat_direction": _retreat_direction,
		"footstep_pulse": _footstep_pulse,
		"foliage_disruption": _foliage_disruption,
		"cooldown_remaining": cooldown_remaining,
		"creature_position": _rig.global_position if (_rig != null and is_instance_valid(_rig)) else Vector3.ZERO,
		"last_event": last_event,
	}


func _compute_retreat_progress(ppos: Vector3) -> float:
	var delta_xz := Vector3(ppos.x - _encounter_anchor_pos.x, 0.0, ppos.z - _encounter_anchor_pos.z)
	return delta_xz.dot(_retreat_direction)


func _ensure_rig(cfg: Dictionary) -> void:
	if _rig != null and is_instance_valid(_rig):
		return
	_rig = GuardianRigScript.new()
	_rig.name = "ForestGuardianRig"
	add_child(_rig)
	_rig.ensure_built()
	_rig.set_audio_enabled(bool(cfg.get("audio_enabled", true)))
	_rig.footstep_impact.connect(_on_footstep_impact)


func _on_footstep_impact(intensity: float) -> void:
	_footstep_pulse = clampf(intensity, 0.0, 1.0)


func _cleanup_rig() -> void:
	if _rig != null and is_instance_valid(_rig):
		_rig.queue_free()
	_rig = null


func _position_guardian(host, target_pos: Vector3, dist: float) -> void:
	if _rig == null:
		return
	var pos := target_pos + _approach_dir * dist
	pos.y = host.get_height_at(pos.x, pos.z, target_pos.y)
	_rig.global_position = pos
	var look_pt := Vector3(target_pos.x, pos.y, target_pos.z)
	if pos.distance_squared_to(look_pt) > 0.01:
		_rig.look_at(look_pt, Vector3.UP)


func _set_state(new_state: int, event_name: String) -> void:
	state = new_state
	state_time = 0.0
	last_event = event_name
	state_changed.emit("forest", get_state_name())
