extends Node3D
## Multi-Player Split-Screen Director for res://expansions/giants/.
## Spawns one completely independent giants_player_controller per player (e.g. for Human.all),
## with independent RNG seeds, opt-out flags, cooldowns, and encounter state machines.
## No autoload, no class_name, no global camera hijack.

const ControllerScript := preload("res://expansions/giants/scripts/giants_player_controller.gd")

var _controllers: Dictionary = {} # player_key -> Node3D (giants_player_controller)
var _base_seed: int = 20261226


func bind_player(player_key: Variant, host: Dictionary, auto_process: bool = true) -> Node3D:
	unbind_player(player_key)
	var ctrl := ControllerScript.new()
	ctrl.name = "GiantsController_%s" % str(player_key)
	ctrl.auto_process = auto_process
	add_child(ctrl)
	# Deterministic unique seed per player slot so split-screen players never mirror identically
	var key_hash := hash(str(player_key))
	ctrl.set_seed(_base_seed ^ key_hash)
	ctrl.bind_host(host)
	_controllers[player_key] = ctrl
	return ctrl


func unbind_player(player_key: Variant) -> void:
	if not _controllers.has(player_key):
		return
	var ctrl = _controllers[player_key]
	_controllers.erase(player_key)
	if ctrl != null and is_instance_valid(ctrl):
		ctrl.unbind_host()
		ctrl.queue_free()


func get_controller(player_key: Variant) -> Node3D:
	return _controllers.get(player_key, null)


func get_all_controllers() -> Array:
	return _controllers.values()


func set_player_opt_out(player_key: Variant, opted_out: bool) -> void:
	var ctrl = get_controller(player_key)
	if ctrl != null and is_instance_valid(ctrl):
		ctrl.set_opt_out(opted_out)


func set_player_ocean_enabled(player_key: Variant, on: bool) -> void:
	var ctrl = get_controller(player_key)
	if ctrl != null and is_instance_valid(ctrl):
		ctrl.set_ocean_enabled(on)


func set_player_forest_enabled(player_key: Variant, on: bool) -> void:
	var ctrl = get_controller(player_key)
	if ctrl != null and is_instance_valid(ctrl):
		ctrl.set_forest_enabled(on)


func cancel_all(reason: String = "director_cancel_all") -> void:
	for ctrl in _controllers.values():
		if ctrl != null and is_instance_valid(ctrl):
			ctrl.cancel_encounter(reason)


func step_all(delta: float) -> void:
	for ctrl in _controllers.values():
		if ctrl != null and is_instance_valid(ctrl):
			ctrl.step(delta)
