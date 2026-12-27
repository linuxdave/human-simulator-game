extends Node3D
## Independent Ocean Leviathan (~84m) Encounter State Machine (per-player).
## Stages:
##   IDLE -> DISTANT_SILHOUETTE -> SWELL_AND_APPROACH -> GULP_BREACH -> SPIT_RELEASE -> COOLDOWN
##   (With meaningful RETREAT if player swims away from the Leviathan, returns toward
##    shore/shallows, boards a vehicle, host becomes busy, or player opts out/cancels.)

const LeviathanRigScript := preload("res://expansions/giants/scripts/leviathan_rig.gd")

enum State {
	IDLE,
	DISTANT_SILHOUETTE,
	SWELL_AND_APPROACH,
	GULP_BREACH,
	SPIT_RELEASE,
	RETREAT,
	COOLDOWN,
}

const STATE_NAMES := {
	State.IDLE: "IDLE",
	State.DISTANT_SILHOUETTE: "DISTANT_SILHOUETTE",
	State.SWELL_AND_APPROACH: "SWELL_AND_APPROACH",
	State.GULP_BREACH: "GULP_BREACH",
	State.SPIT_RELEASE: "SPIT_RELEASE",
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
var _water_level: float = 0.0
var _water_depth: float = 11.4
var _captured_prop: Node3D = null
var _captured_companions: Array[Node3D] = []
var _start_player_pos: Vector3 = Vector3.ZERO
var _safe_release_xf: Transform3D = Transform3D.IDENTITY
var _swell_intensity: float = 0.0
var _distance_m: float = 999.0
var _warning_level: float = 0.0
var _retreat_direction: Vector3 = Vector3.ZERO
var _gulp_from: float = 62.0
var _spit_from: Vector3 = Vector3.ZERO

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
	if not bool(cfg.get("ocean_enabled", cfg.get("enable_ocean", true))):
		return {"eligible": false, "reason": "ocean_disabled"}
	if host == null or not host.is_valid():
		return {"eligible": false, "reason": "invalid_host"}
	if not host.has_ocean_callbacks():
		return {"eligible": false, "reason": "missing_ocean_callbacks"}
	if host.is_busy():
		return {"eligible": false, "reason": "host_busy"}
	if host.is_in_vehicle():
		return {"eligible": false, "reason": "in_vehicle"}
	if not host.is_swimming():
		return {"eligible": false, "reason": "not_swimming"}

	var pos: Vector3 = host.get_player_position()
	var w: Dictionary = host.query_water(pos)
	var zone: String = str(w.get("zone", "")).strip_edges().to_lower()
	var depth: float = float(w.get("depth", 0.0))
	var offshore: float = float(w.get("offshore", 0.0))

	if zone == "":
		return {"eligible": false, "reason": "empty_zone"}

	if bool(w.get("near_land", false)):
		return {"eligible": false, "reason": "near_land"}
	if w.has("land_distance") and float(w["land_distance"]) < float(cfg.get("min_land_distance", 45.0)):
		return {"eligible": false, "reason": "near_land"}

	var disallowed: Array = cfg.get("disallowed_ocean_zones", [])
	for d in disallowed:
		if zone == str(d).strip_edges().to_lower():
			return {"eligible": false, "reason": "disallowed_zone"}

	var allowed: Array = cfg.get("ocean_zones", [])
	if not allowed.is_empty():
		var matched := false
		for a in allowed:
			if zone == str(a).strip_edges().to_lower():
				matched = true
				break
		if not matched:
			return {"eligible": false, "reason": "zone_not_allowed"}

	if depth < float(cfg.get("min_ocean_depth", 8.5)):
		return {"eligible": false, "reason": "too_shallow"}
	if offshore < float(cfg.get("min_offshore_distance", 55.0)):
		return {"eligible": false, "reason": "too_close_to_shore"}

	return {"eligible": true, "reason": "ok", "water": w}


func step(delta: float, host, cfg: Dictionary, rng: RandomNumberGenerator, can_start_new: bool) -> void:
	if cooldown_remaining > 0.0:
		cooldown_remaining = maxf(0.0, cooldown_remaining - delta)
		if state == State.COOLDOWN and cooldown_remaining <= 0.0:
			_set_state(State.IDLE, "cooldown_finished")

	# Hard safety guard if host became invalid while active
	if is_active() and (host == null or not host.is_valid()):
		cancel(host, "host_invalid", cfg)
		return

	match state:
		State.IDLE:
			_warning_level = 0.0
			_swell_intensity = 0.0
			_distance_m = 999.0
			if not can_start_new:
				eligible_dwell = 0.0
				return
			var elig := check_eligibility(host, cfg)
			if bool(elig["eligible"]):
				eligible_dwell += delta
				if eligible_dwell >= float(cfg.get("ocean_eligible_dwell_s", 2.0)):
					start_encounter(host, cfg, rng, elig.get("water", {}))
			else:
				eligible_dwell = 0.0

		State.DISTANT_SILHOUETTE:
			state_time += delta
			var check := check_eligibility(host, cfg)
			if not bool(check["eligible"]):
				_begin_retreat(host, cfg, "player_retreated_" + str(check["reason"]))
				return
			var ppos: Vector3 = host.get_player_position()
			_retreat_direction = (-_approach_dir).normalized()
			var away_dist := _compute_retreat_progress(ppos)
			if away_dist >= float(cfg.get("ocean_retreat_escape_dist_m", 18.0)):
				_begin_retreat(host, cfg, "player_swam_away")
				return
			var dur := float(cfg.get("ocean_silhouette_duration_s", 5.5))
			var t := clampf(state_time / maxf(0.01, dur), 0.0, 1.0)
			var w: Dictionary = check.get("water", {})
			_water_level = float(w.get("level", _water_level))
			_water_depth = maxf(0.0, float(w.get("depth", _water_depth)))
			var dist := lerpf(float(cfg.get("ocean_silhouette_dist_m", 128.0)), float(cfg.get("ocean_approach_dist_m", 76.0)) + 16.0, t) + maxf(0.0, away_dist * 0.45)
			_distance_m = dist
			_warning_level = lerpf(0.18, 0.50, t)
			_swell_intensity = lerpf(0.10, 0.35, t)
			_position_rig_approaching(ppos, dist, -2.4 + sin(state_time * 0.8) * 0.65, 0.05, cfg)
			_rig.update_swell_ring(Vector3(ppos.x, _water_level + 0.12, ppos.z), _swell_intensity)
			_rig.step_animation(delta)
			if state_time >= dur:
				_set_state(State.SWELL_AND_APPROACH, "leviathan_surfacing_eyes_and_fin")
				_rig.play_call()

		State.SWELL_AND_APPROACH:
			state_time += delta
			var check := check_eligibility(host, cfg)
			if not bool(check["eligible"]):
				_begin_retreat(host, cfg, "player_retreated_" + str(check["reason"]))
				return
			var ppos: Vector3 = host.get_player_position()
			_retreat_direction = (-_approach_dir).normalized()
			var away_dist := _compute_retreat_progress(ppos)
			if away_dist >= float(cfg.get("ocean_retreat_escape_dist_m", 18.0)):
				_begin_retreat(host, cfg, "player_swam_away")
				return
			var dur := float(cfg.get("ocean_approach_duration_s", 5.5))
			var t := clampf(state_time / maxf(0.01, dur), 0.0, 1.0)
			var w: Dictionary = check.get("water", {})
			_water_level = float(w.get("level", _water_level))
			_water_depth = maxf(0.0, float(w.get("depth", _water_depth)))
			var dist := lerpf(float(cfg.get("ocean_approach_dist_m", 76.0)) + 16.0, float(cfg.get("ocean_gulp_start_dist_m", 62.0)), t) + maxf(0.0, away_dist * 0.45)
			_gulp_from = dist
			_distance_m = dist
			_warning_level = lerpf(0.50, 0.95, t)
			_swell_intensity = lerpf(0.35, 0.95, t)
			_position_rig_approaching(ppos, dist, -0.9 + sin(state_time * 1.5) * 0.75, lerpf(0.1, 0.45, t), cfg)
			_rig.update_swell_ring(Vector3(ppos.x, _water_level + 0.15, ppos.z), _swell_intensity)
			var rumble_s := float(cfg.get("camera_rumble_scale", 1.0)) * 0.04 * t
			host.apply_camera_rumble(sin(state_time * 19.0) * rumble_s, cos(state_time * 15.0) * rumble_s)
			_rig.step_animation(delta)
			if state_time >= dur:
				_begin_gulp(host, cfg)

		State.GULP_BREACH:
			# Safe mid-capture interruption handling
			if host.is_busy():
				cancel(host, "interrupted_host_busy", cfg)
				return
			if host.is_in_vehicle():
				cancel(host, "interrupted_in_vehicle", cfg)
				return
			state_time += delta
			var dur := float(cfg.get("ocean_gulp_duration_s", 4.4))
			var t := clampf(state_time / maxf(0.01, dur), 0.0, 1.0)
			_warning_level = 1.0
			_swell_intensity = 1.0
			# It comes, opens its mouth, closes it round them two thirds of the way through, rises and dives, and keeps its heading all the while.
			# It used to look at the place where they had been swimming: when it passed over that, it swung round by half a turn within a few frames, and the picture with it.
			var forward_shift := lerpf(_gulp_from, 8.0, smoothstep(0.0, 1.0, t))
			var height := -0.9 + 2.4 * smoothstep(0.35, 0.72, t) + 1.6 * smoothstep(0.62, 0.80, t) - 6.6 * smoothstep(0.80, 1.0, t)
			var nose := 11.0 * smoothstep(0.45, 0.78, t) - 17.0 * smoothstep(0.80, 1.0, t)
			_hold_course(_start_player_pos, forward_shift, height, nose, cfg)
			_rig.set_jaw_open(lerpf(0.45, 1.0, smoothstep(0.1, 0.45, t)) if t < 0.67 else 0.0)
			_distance_m = maxf(0.0, absf(forward_shift))
			_rig.set_vortex_active(t > 0.40 and t < 0.92, 0.72)
			_rig.step_animation(delta)

			var min_ent_y := _get_min_entity_y(cfg)
			var pocket: Vector3 = _rig.get_mouth_pocket_world_position()
			pocket.y = maxf(pocket.y, min_ent_y)
			var p: Node3D = host.get_player()
			if p != null:
				var p_pos := _start_player_pos.lerp(pocket, smoothstep(0.55, 0.70, t))
				p_pos.y = maxf(p_pos.y, min_ent_y)
				host.place_player(Transform3D(p.global_transform.basis, p_pos))
			for idx in range(_captured_companions.size()):
				var comp := _captured_companions[idx]
				if comp != null and is_instance_valid(comp):
					var ang := state_time * 3.2 + float(idx) * 2.1
					var c_pos := pocket + Vector3(cos(ang) * 2.0, 0.6, sin(ang) * 2.0)
					c_pos.y = maxf(c_pos.y, min_ent_y)
					comp.global_position = c_pos
			if _captured_prop != null and is_instance_valid(_captured_prop):
				var prop_pos := pocket + Vector3(0.0, 1.4, 0.0)
				prop_pos.y = maxf(prop_pos.y, min_ent_y)
				_captured_prop.global_position = prop_pos

			var rumble_s := float(cfg.get("camera_rumble_scale", 1.0)) * 0.06 * sin(t * PI)
			host.apply_camera_rumble(sin(state_time * 24.0) * rumble_s, cos(state_time * 21.0) * rumble_s)
			host.show_scene("gulp", state_time, t, {"site": _start_player_pos, "way": _approach_dir, "level": _water_level, "rig": _rig})

			if state_time >= dur:
				_begin_spit_release(host, cfg)

		State.SPIT_RELEASE:
			if host.is_busy():
				cancel(host, "interrupted_host_busy", cfg)
				return
			if host.is_in_vehicle():
				cancel(host, "interrupted_in_vehicle", cfg)
				return
			state_time += delta
			var dur := float(cfg.get("ocean_spit_duration_s", 3.2))
			var t := clampf(state_time / maxf(0.01, dur), 0.0, 1.0)
			_warning_level = lerpf(0.8, 0.0, t)
			_swell_intensity = lerpf(0.9, 0.0, t)
			# Meanwhile it backs away out there and is gone before anybody could see it vanish.
			_rig.set_jaw_open(0.0)
			_rig.set_vortex_active(false)
			_hold_course(_start_player_pos, 8.0 + 9.0 * state_time, -4.5, lerpf(-6.0, 0.0, smoothstep(0.0, 0.4, t)), cfg)
			_rig.set_fade(smoothstep(0.10, 0.70, t))
			_rig.update_swell_ring(Vector3(_safe_release_xf.origin.x, _water_level + 0.12, _safe_release_xf.origin.z), _swell_intensity * 0.6)
			_rig.step_animation(delta)

			var min_ent_y := _get_min_entity_y(cfg)
			if state_time <= delta * 1.5:
				_spit_from = host.get_spit_origin(_safe_release_xf, _rig.get_mouth_pocket_world_position())
			var pocket := _spit_from
			pocket.y = maxf(pocket.y, min_ent_y)
			var flight: Vector2 = cfg.get("ocean_spit_flight", Vector2(0.0, 1.0))
			var k := clampf((t - flight.x) / maxf(0.01, flight.y - flight.x), 0.0, 1.0)
			var arc_h := sin(k * PI) * 9.5
			var cur_pos := pocket.lerp(_safe_release_xf.origin, k) + Vector3(0.0, arc_h, 0.0)
			cur_pos.y = maxf(cur_pos.y, min_ent_y)
			host.place_player(Transform3D(_safe_release_xf.basis, cur_pos))
			for idx in range(_captured_companions.size()):
				var comp := _captured_companions[idx]
				if comp != null and is_instance_valid(comp):
					var offset := Vector3(cos(float(idx) * 1.8) * 2.2, 0.4, sin(float(idx) * 1.8) * 2.2)
					var c_pos := cur_pos + offset
					c_pos.y = maxf(c_pos.y, min_ent_y)
					comp.global_position = c_pos
			if _captured_prop != null and is_instance_valid(_captured_prop):
				var prop_pos := cur_pos + Vector3(1.6, 0.8, -1.2)
				prop_pos.y = maxf(prop_pos.y, min_ent_y)
				_captured_prop.global_position = prop_pos
			host.show_scene("spit", state_time, t, {"landing": _safe_release_xf, "from": _spit_from, "flight": flight, "level": _water_level, "rig": _rig})

			if state_time >= dur:
				_finish_spit_release(host, cfg)

		State.RETREAT:
			state_time += delta
			var dur := float(cfg.get("ocean_retreat_duration_s", 3.0))
			var t := clampf(state_time / maxf(0.01, dur), 0.0, 1.0)
			_warning_level = lerpf(0.4, 0.0, t)
			_swell_intensity = lerpf(0.4, 0.0, t)
			if _rig != null:
				var next_pos := _rig.global_position + _approach_dir * (14.0 * delta) + Vector3(0, -1.6 * delta, 0)
				next_pos.y = maxf(next_pos.y, _get_min_rig_y(cfg))
				_rig.global_position = next_pos
				_rig.rotation_degrees.x = lerpf(_rig.rotation_degrees.x, -8.0, clampf(delta * 2.5, 0.0, 1.0))
				_rig.set_jaw_open(0.0)
				_rig.set_vortex_active(false)
				_rig.set_fade(smoothstep(0.35, 0.95, t))
				_rig.update_swell_ring(_rig.global_position, _swell_intensity)
				_rig.step_animation(delta)
			if state_time >= dur:
				_cleanup_rig()
				host.restore_camera_offset()
				cooldown_remaining = float(cfg.get("ocean_retreat_cooldown_s", 12.0))
				_set_state(State.COOLDOWN, "retreat_complete")
				encounter_ended.emit("ocean", "retreated")

		State.COOLDOWN:
			_warning_level = 0.0
			_swell_intensity = 0.0


func start_encounter(host, cfg: Dictionary, rng: RandomNumberGenerator, water_info: Dictionary = {}) -> void:
	eligible_dwell = 0.0
	_encounter_anchor_pos = host.get_player_position()
	_water_level = float(water_info.get("level", _encounter_anchor_pos.y))
	_water_depth = maxf(0.0, float(water_info.get("depth", float(cfg.get("min_ocean_depth", 8.5)) + 2.9)))
	var angle := rng.randf_range(0.0, TAU)
	_approach_dir = Vector3(cos(angle), 0.0, sin(angle)).normalized()
	var direction: Variant = cfg.get("ocean_approach_direction", Vector3.ZERO)
	if direction is Vector3 and direction.length() > 0.1: _approach_dir = direction.normalized()
	_retreat_direction = (-_approach_dir).normalized()
	_ensure_rig(cfg)
	_position_rig_approaching(_encounter_anchor_pos, float(cfg.get("ocean_silhouette_dist_m", 128.0)), -2.4, 0.05, cfg)
	_rig.play_call()
	_set_state(State.DISTANT_SILHOUETTE, "distant_silhouette_spotted")
	encounter_started.emit("ocean")


func _begin_gulp(host, cfg: Dictionary) -> void:
	var p: Node3D = host.get_player()
	var safe_res: Dictionary = host.get_safe_transform("ocean_release")
	if not bool(safe_res.get("ok", false)):
		_begin_retreat(host, cfg, "invalid_safe_transform")
		return
	_start_player_pos = p.global_position if p != null else Vector3.ZERO
	_safe_release_xf = safe_res["transform"] as Transform3D
	var release_min_y := _get_min_entity_y(cfg)
	if _safe_release_xf.origin.y < release_min_y:
		_safe_release_xf.origin.y = release_min_y

	# Lock ONLY this player & claim/snapshot player, companions, and held prop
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

	_rig.set_jaw_open(1.0)
	_rig.play_splash()
	_set_state(State.GULP_BREACH, "non_graphic_gulp_breach")


func _begin_spit_release(_host, _cfg: Dictionary) -> void:
	_rig.play_splash()
	_set_state(State.SPIT_RELEASE, "spit_release_geyser")


func _finish_spit_release(host, cfg: Dictionary) -> void:
	var min_ent_y := _get_min_entity_y(cfg)
	var final_xf := _safe_release_xf
	final_xf.origin.y = maxf(final_xf.origin.y, min_ent_y)
	host.place_player(final_xf)
	for idx in range(_captured_companions.size()):
		var comp := _captured_companions[idx]
		if comp != null and is_instance_valid(comp):
			var offset := Vector3(cos(float(idx) * 1.8) * 2.4, 0.25, sin(float(idx) * 1.8) * 2.4)
			var c_pos := final_xf.origin + offset
			c_pos.y = maxf(c_pos.y, min_ent_y)
			comp.global_position = c_pos
	if _captured_prop != null and is_instance_valid(_captured_prop):
		var prop_pos := final_xf.origin + Vector3(1.8, 0.5, -1.2)
		prop_pos.y = maxf(prop_pos.y, min_ent_y)
		_captured_prop.global_position = prop_pos

	host.restore_all_snapshots(true, false)
	host.restore_camera_offset()
	host.set_locked(false)
	host.camera_snap()
	host.show_scene("end", 0.0, 1.0)

	_captured_prop = null
	_captured_companions.clear()
	_cleanup_rig()
	cooldown_remaining = float(cfg.get("ocean_cooldown_s", 45.0))
	_set_state(State.COOLDOWN, "spit_complete_safe_restore")
	encounter_ended.emit("ocean", "completed")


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
		if was_active:
			host.show_scene("cancel", 0.0, 1.0)
	_captured_prop = null
	_captured_companions.clear()
	_cleanup_rig()
	eligible_dwell = 0.0
	_warning_level = 0.0
	_swell_intensity = 0.0
	_distance_m = 999.0
	state_time = 0.0
	last_event = reason
	if was_active:
		var cd := float(cfg.get("ocean_cancel_cooldown_s", cfg.get("ocean_retreat_cooldown_s", 12.0)))
		if cd > 0.0:
			cooldown_remaining = maxf(cooldown_remaining, cd)
			state = State.COOLDOWN
		else:
			state = State.IDLE
		state_changed.emit("ocean", get_state_name())
		encounter_ended.emit("ocean", reason)
	elif state != State.COOLDOWN:
		state = State.IDLE


func get_symptoms() -> Dictionary:
	return {
		"state": get_state_name(),
		"warning_level": _warning_level,
		"distance_m": _distance_m,
		"retreat_direction": _retreat_direction,
		"swell_intensity": _swell_intensity,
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
	_rig = LeviathanRigScript.new()
	_rig.name = "PelagicLeviathanRig"
	add_child(_rig)
	_rig.ensure_built()
	_rig.set_audio_enabled(bool(cfg.get("audio_enabled", true)))


func _cleanup_rig() -> void:
	if _rig != null and is_instance_valid(_rig):
		_rig.queue_free()
	_rig = null


func _get_seabed_y() -> float:
	return _water_level - maxf(0.0, _water_depth)


func _get_min_rig_y(cfg: Dictionary) -> float:
	var clearance := float(cfg.get("ocean_seabed_clearance_m", 1.2))
	var draft := float(cfg.get("ocean_hull_draft_m", 5.5))
	return _get_seabed_y() + draft + clearance


func _get_min_entity_y(cfg: Dictionary) -> float:
	var clearance := float(cfg.get("ocean_seabed_clearance_m", 1.2))
	return _get_seabed_y() + clearance


func _position_rig_approaching(target_pos: Vector3, dist: float, y_offset: float, jaw: float, cfg: Dictionary = {}) -> void:
	if _rig == null:
		return
	var rig_y := maxf(_water_level + y_offset, _get_min_rig_y(cfg))
	var pos := Vector3(target_pos.x, rig_y, target_pos.z) + _approach_dir * dist
	_rig.global_position = pos
	var look_target := Vector3(target_pos.x, maxf(_water_level + y_offset * 0.4, rig_y - 0.5), target_pos.z)
	if pos.distance_squared_to(look_target) > 0.01:
		_rig.look_at(look_target, Vector3.UP)
	_rig.set_jaw_open(jaw)


## At `dist` from there on the way it came, level or with its nose up (degrees), always towards where they were at first.
func _hold_course(target_pos: Vector3, dist: float, y_offset: float, nose_up: float, cfg: Dictionary = {}) -> void:
	if _rig == null:
		return
	var at := Vector3(target_pos.x, maxf(_water_level + y_offset, _get_min_rig_y(cfg)), target_pos.z) + _approach_dir * dist
	_rig.global_transform = Transform3D(Basis.looking_at(-_approach_dir, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(nose_up)), at)


func _set_state(new_state: int, event_name: String) -> void:
	state = new_state
	state_time = 0.0
	last_event = event_name
	state_changed.emit("ocean", get_state_name())
