extends Node3D
## Standalone Per-Player Controller for res://expansions/giants/.
## Manages both independent encounters (Colossal ~82m Ocean Leviathan & Night Forest Guardian)
## for a single bound player, enforcing:
##   - Host contract via bind_host(Dictionary)
##   - Strictly one encounter at a time per player
##   - Per-player isolation (safe for split-screen / Human.all)
##   - Opt-out, enable/disable, cooldowns, safe state preservation & restore
##   - Live symptoms telemetry and deterministic test hooks
## No autoload, no class_name, no third-party network calls.

const ConfigScript := preload("res://expansions/giants/scripts/giants_config.gd")
const HostAdapterScript := preload("res://expansions/giants/scripts/giants_host_adapter.gd")
const OceanEncounterScript := preload("res://expansions/giants/scripts/ocean_encounter.gd")
const ForestEncounterScript := preload("res://expansions/giants/scripts/forest_encounter.gd")

@export var auto_process: bool = true

var ocean_enabled: bool:
	get:
		return is_ocean_enabled()
	set(value):
		set_ocean_enabled(value)

var forest_enabled: bool:
	get:
		return is_forest_enabled()
	set(value):
		set_forest_enabled(value)

var _cfg: Dictionary = {}
var _host = null
var _ocean = null
var _forest = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _active_encounter: String = "none"

signal encounter_started(player_id: String, kind: String)
signal encounter_ended(player_id: String, kind: String, reason: String)
signal state_changed(player_id: String, kind: String, new_state: String)


func _init() -> void:
	_cfg = ConfigScript.create_default()
	_host = HostAdapterScript.new()
	_rng.seed = int(_cfg.get("deterministic_seed", 20261226))


func _ready() -> void:
	_ensure_children()


func _exit_tree() -> void:
	cancel_encounter("controller_exited_tree")
	if _host != null:
		_host.unbind()


func _ensure_children() -> void:
	if _ocean == null:
		_ocean = OceanEncounterScript.new()
		_ocean.name = "OceanEncounter"
		add_child(_ocean)
		_ocean.encounter_started.connect(_on_sub_started)
		_ocean.encounter_ended.connect(_on_sub_ended)
		_ocean.state_changed.connect(_on_sub_state_changed)
	if _forest == null:
		_forest = ForestEncounterScript.new()
		_forest.name = "ForestEncounter"
		add_child(_forest)
		_forest.encounter_started.connect(_on_sub_started)
		_forest.encounter_ended.connect(_on_sub_ended)
		_forest.state_changed.connect(_on_sub_state_changed)


## Binds this controller to a single player's host callbacks Dictionary.
## Supported keys:
##   player: Node3D / CharacterBody3D
##   water: Callable(at: Vector3) -> Dictionary {zone, depth, level, offshore, [near_land], [land_distance]}
##   is_swimming: Callable() -> bool
##   is_night: Callable() -> bool
##   in_woods: Callable(at: Vector3) -> bool
##   busy: Callable() -> bool
##   vehicle: Callable() -> Variant
##   safe_transform: Callable(kind: String) -> Transform3D
##   set_locked: Callable(on: bool)
##   release_grab: Callable() -> Node3D
##   companions: Callable() -> Array
##   place_player: Callable(at: Transform3D)
##   camera_snap: Callable()
##   camera: Callable() -> Camera3D
## Optional keys:
##   player_id: String, height_at: Callable(x: float, z: float) -> float,
##   ocean_zones: Array, disallowed_ocean_zones: Array, config: Dictionary
func bind_host(host: Dictionary) -> bool:
	_ensure_children()
	cancel_encounter("rebind_host")
	if host == null:
		_host.unbind()
		return false
	if host.has("ocean_zones") and host["ocean_zones"] is Array:
		_cfg["ocean_zones"] = host["ocean_zones"]
	if host.has("disallowed_ocean_zones") and host["disallowed_ocean_zones"] is Array:
		_cfg["disallowed_ocean_zones"] = host["disallowed_ocean_zones"]
	if host.has("ocean_enabled"):
		set_ocean_enabled(bool(host["ocean_enabled"]))
	if host.has("forest_enabled"):
		set_forest_enabled(bool(host["forest_enabled"]))
	if host.has("config") and host["config"] is Dictionary:
		set_config(host["config"])
	return _host.bind(host)


func unbind_host() -> void:
	cancel_encounter("unbind_host")
	_host.unbind()


func is_host_valid() -> bool:
	return _host != null and _host.is_valid()


func set_config(overrides: Dictionary) -> void:
	_cfg = ConfigScript.merge(_cfg, overrides)
	if overrides.has("deterministic_seed"):
		set_seed(int(overrides["deterministic_seed"]))
	if bool(_cfg.get("opted_out", false)) or not bool(_cfg.get("enabled", true)):
		cancel_encounter("config_disabled_or_opted_out")
	else:
		if not is_ocean_enabled() and _ocean != null and _ocean.is_active():
			cancel_ocean_encounter("ocean_disabled")
		if not is_forest_enabled() and _forest != null and _forest.is_active():
			cancel_forest_encounter("forest_disabled")


func get_config() -> Dictionary:
	return _cfg.duplicate(true)


func set_seed(seed_value: int) -> void:
	_cfg["deterministic_seed"] = seed_value
	_rng.seed = seed_value


func set_opt_out(opted_out: bool) -> void:
	_cfg["opted_out"] = opted_out
	if opted_out:
		cancel_encounter("opted_out")


func is_opted_out() -> bool:
	return bool(_cfg.get("opted_out", false))


func set_enabled(on: bool) -> void:
	_cfg["enabled"] = on
	if not on:
		cancel_encounter("disabled")


func is_enabled() -> bool:
	return bool(_cfg.get("enabled", true))


func set_ocean_enabled(on: bool) -> void:
	_cfg["ocean_enabled"] = on
	_cfg["enable_ocean"] = on
	if not on and _ocean != null and _ocean.is_active():
		cancel_ocean_encounter("ocean_disabled")


func is_ocean_enabled() -> bool:
	return bool(_cfg.get("ocean_enabled", _cfg.get("enable_ocean", true)))


func set_forest_enabled(on: bool) -> void:
	_cfg["forest_enabled"] = on
	_cfg["enable_forest"] = on
	if not on and _forest != null and _forest.is_active():
		cancel_forest_encounter("forest_disabled")


func is_forest_enabled() -> bool:
	return bool(_cfg.get("forest_enabled", _cfg.get("enable_forest", true)))


func cancel_ocean_encounter(reason: String = "ocean_cancelled") -> void:
	if _ocean != null:
		_ocean.cancel(_host, reason, _cfg)
	if _active_encounter == "ocean":
		_active_encounter = "forest" if (_forest != null and _forest.is_active()) else "none"


func cancel_forest_encounter(reason: String = "forest_cancelled") -> void:
	if _forest != null:
		_forest.cancel(_host, reason, _cfg)
	if _active_encounter == "forest":
		_active_encounter = "ocean" if (_ocean != null and _ocean.is_active()) else "none"


func get_active_encounter() -> String:
	return _active_encounter


func cancel_encounter(reason: String = "cancelled") -> void:
	if _ocean != null:
		_ocean.cancel(_host, reason, _cfg)
	if _forest != null:
		_forest.cancel(_host, reason, _cfg)
	_active_encounter = "none"


func _process(delta: float) -> void:
	if auto_process:
		step(delta)


## Deterministic simulation step (also callable directly by automated tests with auto_process = false).
func step(delta: float) -> void:
	_ensure_children()
	if delta <= 0.0:
		return

	if not is_enabled() or is_opted_out():
		if _active_encounter != "none":
			cancel_encounter("disabled_or_opted_out")
		return

	if not is_host_valid():
		if _active_encounter != "none":
			cancel_encounter("host_invalid")
		return

	# Enforce strictly one encounter at a time per player
	var can_start_ocean: bool = (_active_encounter == "none") and not _forest.is_active() and _host.may_start("ocean")
	_ocean.step(delta, _host, _cfg, _rng, can_start_ocean)

	var can_start_forest: bool = (_active_encounter == "none") and not _ocean.is_active() and _host.may_start("forest")
	_forest.step(delta, _host, _cfg, _rng, can_start_forest)

	if _ocean.is_active():
		_active_encounter = "ocean"
	elif _forest.is_active():
		_active_encounter = "forest"
	else:
		_active_encounter = "none"


## Live symptoms telemetry dictionary for HUDs, audio mixers, host integration, and tests.
func get_symptoms() -> Dictionary:
	_ensure_children()
	var ocean_s: Dictionary = _ocean.get_symptoms()
	var forest_s: Dictionary = _forest.get_symptoms()

	var state_str := "IDLE"
	var warn := 0.0
	var dist := 999.0
	var retreat := Vector3.ZERO
	var creature_pos := Vector3.ZERO
	var last_ev := ""
	var cd := maxf(float(ocean_s["cooldown_remaining"]), float(forest_s["cooldown_remaining"]))

	if _active_encounter == "ocean":
		state_str = str(ocean_s["state"])
		warn = float(ocean_s["warning_level"])
		dist = float(ocean_s["distance_m"])
		retreat = ocean_s["retreat_direction"]
		creature_pos = ocean_s["creature_position"]
		last_ev = str(ocean_s["last_event"])
		cd = float(ocean_s["cooldown_remaining"])
	elif _active_encounter == "forest":
		state_str = str(forest_s["state"])
		warn = float(forest_s["warning_level"])
		dist = float(forest_s["distance_m"])
		retreat = forest_s["retreat_direction"]
		creature_pos = forest_s["creature_position"]
		last_ev = str(forest_s["last_event"])
		cd = float(forest_s["cooldown_remaining"])
	else:
		last_ev = str(ocean_s["last_event"]) if str(ocean_s["last_event"]) != "" else str(forest_s["last_event"])

	return {
		"player_id": _host.get_player_id() if _host != null else "unbound",
		"host_valid": is_host_valid(),
		"enabled": is_enabled(),
		"ocean_enabled": is_ocean_enabled(),
		"forest_enabled": is_forest_enabled(),
		"opted_out": is_opted_out(),
		"active_encounter": _active_encounter,
		"state": state_str,
		"warning_level": warn,
		"distance_m": dist,
		"retreat_direction": retreat,
		"swell_intensity": float(ocean_s["swell_intensity"]),
		"footstep_pulse": float(forest_s["footstep_pulse"]),
		"foliage_disruption": float(forest_s["foliage_disruption"]),
		"cooldown_remaining": cd,
		"ocean_cooldown": float(ocean_s["cooldown_remaining"]),
		"forest_cooldown": float(forest_s["cooldown_remaining"]),
		"creature_position": creature_pos,
		"last_event": last_ev,
	}


# --- Test & Integration Hooks ---

func check_ocean_eligibility() -> Dictionary:
	_ensure_children()
	return _ocean.check_eligibility(_host, _cfg)


func check_forest_eligibility() -> Dictionary:
	_ensure_children()
	return _forest.check_eligibility(_host, _cfg)


## Test hook: attempts to start an encounter immediately if eligible (respecting all safety rules).
func trigger_encounter(kind: String, respect_eligibility: bool = true) -> bool:
	_ensure_children()
	if _active_encounter != "none":
		return false
	if not is_enabled() or is_opted_out() or not is_host_valid():
		return false
	if kind == "ocean":
		if not is_ocean_enabled():
			return false
		var elig: Dictionary = _ocean.check_eligibility(_host, _cfg)
		if respect_eligibility and not bool(elig["eligible"]):
			return false
		_ocean.start_encounter(_host, _cfg, _rng, elig.get("water", {}))
		_active_encounter = "ocean"
		return true
	elif kind == "forest":
		if not is_forest_enabled():
			return false
		var elig: Dictionary = _forest.check_eligibility(_host, _cfg)
		if respect_eligibility and not bool(elig["eligible"]):
			return false
		_forest.start_encounter(_host, _cfg, _rng)
		_active_encounter = "forest"
		return true
	return false


func clear_cooldowns() -> void:
	_ensure_children()
	_ocean.cooldown_remaining = 0.0
	if _ocean.state == _ocean.State.COOLDOWN:
		_ocean.state = _ocean.State.IDLE
	_forest.cooldown_remaining = 0.0
	if _forest.state == _forest.State.COOLDOWN:
		_forest.state = _forest.State.IDLE


func get_debug_snapshot() -> Dictionary:
	_ensure_children()
	return {
		"symptoms": get_symptoms(),
		"ocean_eligibility": check_ocean_eligibility(),
		"forest_eligibility": check_forest_eligibility(),
		"locked_by_us": _host.is_locked_by_us() if _host != null else false,
		"has_snapshots": _host.has_snapshots() if _host != null else false,
	}


func _on_sub_started(kind: String) -> void:
	_active_encounter = kind
	encounter_started.emit(_host.get_player_id(), kind)


func _on_sub_ended(kind: String, reason: String) -> void:
	if _active_encounter == kind:
		_active_encounter = "none"
	encounter_ended.emit(_host.get_player_id(), kind, reason)


func _on_sub_state_changed(kind: String, new_state: String) -> void:
	state_changed.emit(_host.get_player_id(), kind, new_state)
