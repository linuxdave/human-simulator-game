extends RefCounted
## Safe, fail-closed wrapper around the per-player host contract Dictionary.
## - Fails closed when required host callbacks (busy, vehicle, safe_transform,
##   place_player, set_locked) are missing or invalid.
## - Prevents two players from capturing the same companion/prop or another player
##   using per-node metadata locks (no autoloads or global classes required).
## - Snapshots and restores full transforms, visibility, collision, freeze, and
##   velocity on cancellation, opt-out, disable, or interruption.
## - Never modifies global cameras or scene tree pause state.

const REQUIRED_CORE_CALLBACKS := [
	"busy",
	"vehicle",
	"safe_transform",
	"place_player",
	"set_locked",
]

const META_BOUND_PLAYER := "_giants_bound_player_owner"
const META_CAPTURED_BY := "_giants_captured_by_owner"

var _host: Dictionary = {}
var _bound: bool = false
var _bound_player_ref: Node3D = null
var _owner_token: String = ""
var _player_locked_by_us: bool = false
var _camera_baseline_saved: bool = false
var _camera_orig_h_offset: float = 0.0
var _camera_orig_v_offset: float = 0.0
var _snapshots: Array[Dictionary] = []


func _init() -> void:
	_owner_token = "giants_adapter_%d" % get_instance_id()


func bind(host: Dictionary) -> bool:
	unbind()
	if host == null or host.is_empty():
		return false
	_host = host.duplicate(false)
	_bound = true
	if not is_valid():
		_host.clear()
		_bound = false
		return false
	_bound_player_ref = _host.get("player", null) as Node3D
	if _bound_player_ref != null and is_instance_valid(_bound_player_ref):
		_bound_player_ref.set_meta(META_BOUND_PLAYER, _owner_token)
	return true


func unbind() -> void:
	restore_all_snapshots(false, true)
	restore_camera_offset()
	if _player_locked_by_us:
		set_locked(false)
	if _bound_player_ref != null and is_instance_valid(_bound_player_ref):
		if _bound_player_ref.has_meta(META_BOUND_PLAYER) and str(_bound_player_ref.get_meta(META_BOUND_PLAYER)) == _owner_token:
			_bound_player_ref.remove_meta(META_BOUND_PLAYER)
	_bound_player_ref = null
	_host.clear()
	_bound = false


func has_callable(key: String) -> bool:
	if not _bound:
		return false
	var cb = _host.get(key, null)
	return (cb is Callable) and cb.is_valid()


func has_ocean_callbacks() -> bool:
	return has_callable("water") and has_callable("is_swimming")


func has_forest_callbacks() -> bool:
	return has_callable("is_night") and has_callable("in_woods")


func is_valid() -> bool:
	if not _bound:
		return false
	var p = _host.get("player", null)
	if p == null or not is_instance_valid(p) or not (p is Node3D):
		return false
	for key in REQUIRED_CORE_CALLBACKS:
		if not has_callable(key):
			return false
	return true


func get_player() -> Node3D:
	if not is_valid():
		return null
	return _host.get("player", null) as Node3D


func get_player_id() -> String:
	if _host.has("player_id"):
		return str(_host["player_id"])
	var p := get_player()
	if p != null:
		return str(p.get_instance_id())
	return "unbound"


func get_player_position() -> Vector3:
	var p := get_player()
	if p == null:
		return Vector3.ZERO
	return p.global_position


func query_water(at: Vector3) -> Dictionary:
	var fallback := {"zone": "", "depth": 0.0, "level": 0.0, "offshore": 0.0}
	if has_callable("water"):
		var res = (_host["water"] as Callable).call(at)
		if res is Dictionary:
			return res
	return fallback


func is_swimming() -> bool:
	if has_callable("is_swimming"):
		return bool((_host["is_swimming"] as Callable).call())
	return false


func is_night() -> bool:
	if has_callable("is_night"):
		return bool((_host["is_night"] as Callable).call())
	return false


func in_woods(at: Vector3) -> bool:
	if has_callable("in_woods"):
		return bool((_host["in_woods"] as Callable).call(at))
	return false


## Fail-closed: if busy callback is missing or invalid, treat host as busy.
func is_busy() -> bool:
	if not has_callable("busy"):
		return true
	return bool((_host["busy"] as Callable).call())


func get_vehicle() -> Variant:
	if not has_callable("vehicle"):
		return true
	return (_host["vehicle"] as Callable).call()


## Fail-closed: if vehicle callback is missing or invalid, treat player as in vehicle.
func is_in_vehicle() -> bool:
	if not has_callable("vehicle"):
		return true
	var v = (_host["vehicle"] as Callable).call()
	if v == null:
		return false
	if v is bool:
		return v
	if v is Object:
		return is_instance_valid(v)
	return true


func get_height_at(x: float, z: float, fallback_y: float = 0.0) -> float:
	if has_callable("height_at"):
		var h = (_host["height_at"] as Callable).call(x, z)
		if h is float or h is int:
			return float(h)
	return fallback_y


func get_safe_transform(kind: String) -> Dictionary:
	if has_callable("safe_transform"):
		var res = (_host["safe_transform"] as Callable).call(kind)
		if res is Transform3D and (res as Transform3D).is_finite():
			return {"ok": true, "transform": res as Transform3D}
	return {"ok": false, "transform": Transform3D.IDENTITY}


func set_locked(on: bool) -> void:
	if has_callable("set_locked"):
		(_host["set_locked"] as Callable).call(on)
	_player_locked_by_us = on


func is_locked_by_us() -> bool:
	return _player_locked_by_us


func release_grab() -> Node3D:
	if has_callable("release_grab"):
		var prop = (_host["release_grab"] as Callable).call()
		if prop != null and is_instance_valid(prop) and (prop is Node3D):
			return prop as Node3D
	return null


func get_companions() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if has_callable("companions"):
		var arr = (_host["companions"] as Callable).call()
		if arr is Array:
			for item in arr:
				if item != null and is_instance_valid(item) and (item is Node3D):
					out.append(item as Node3D)
	return out


func place_player(at: Transform3D) -> void:
	if has_callable("place_player"):
		(_host["place_player"] as Callable).call(at)


func camera_snap() -> void:
	if has_callable("camera_snap"):
		(_host["camera_snap"] as Callable).call()


## Whether the host has room for one more giant of this kind just now. Hosts that do not care leave it out.
func may_start(kind: String) -> bool:
	return bool((_host["may_start"] as Callable).call(kind)) if has_callable("may_start") else true


## Tells the host how far a scene is ("gulp", "spit", "end", "cancel"; seconds into it and 0..1), so that it can show it from a quiet place.
## Without this, the player's own camera follows them into the mouth.
func show_scene(stage: String, seconds: float, t: float, info: Dictionary = {}) -> void:
	if has_callable("show_scene"):
		(_host["show_scene"] as Callable).call(stage, seconds, t, info)


## Where the player comes flying from: out of the mouth, or from wherever the host says.
func get_spit_origin(landing: Transform3D, mouth: Vector3) -> Vector3:
	if has_callable("spit_origin"):
		var at = (_host["spit_origin"] as Callable).call(landing, mouth)
		if at is Vector3 and (at as Vector3).is_finite():
			return at as Vector3
	return mouth


func get_camera() -> Camera3D:
	if has_callable("camera"):
		var c = (_host["camera"] as Callable).call()
		if c != null and is_instance_valid(c) and (c is Camera3D):
			return c as Camera3D
	return null


## Applies subtle per-player camera rumble ONLY to this player's bound Camera3D.
func apply_camera_rumble(offset_h: float, offset_v: float) -> void:
	var cam := get_camera()
	if cam == null:
		return
	if not _camera_baseline_saved:
		_camera_orig_h_offset = cam.h_offset
		_camera_orig_v_offset = cam.v_offset
		_camera_baseline_saved = true
	cam.h_offset = _camera_orig_h_offset + offset_h
	cam.v_offset = _camera_orig_v_offset + offset_v


func restore_camera_offset() -> void:
	if not _camera_baseline_saved:
		return
	var cam := get_camera()
	if cam != null:
		cam.h_offset = _camera_orig_h_offset
		cam.v_offset = _camera_orig_v_offset
	_camera_baseline_saved = false


const HARD_EXCLUDED_GROUPS := [
	"giants_exclude",
	"friend_npc",
	"friend_npcs",
	"friendly_npc",
	"friendly_npcs",
	"friends",
]

const SOFT_NPC_GROUPS := [
	"npc",
	"npcs",
]

const OPT_IN_COMPANION_GROUPS := [
	"giants_companion",
	"pet",
	"pets",
]

const EXCLUDED_ROLE_VALUES := [
	"friend",
	"friend_npc",
	"friendly_npc",
	"npc",
	"human_npc",
	"villager",
]


func _prop_is_true(node: Object, prop_name: String) -> bool:
	var v = node.get(prop_name)
	return (v is bool) and v


## Returns true if node is explicitly opted in as a player pet/companion.
func is_opted_in_companion(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node.has_meta("giants_companion") and bool(node.get_meta("giants_companion")):
		return true
	if node.has_meta("is_pet") and bool(node.get_meta("is_pet")):
		return true
	if _prop_is_true(node, "giants_companion") or _prop_is_true(node, "is_pet"):
		return true
	for grp in OPT_IN_COMPANION_GROUPS:
		if node.is_in_group(grp):
			return true
	return false


## Returns true if node is a friendly NPC or explicitly excluded from giant encounters.
func is_excluded_friend_npc(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node):
		return true
	if node.has_meta("giants_exclude") and bool(node.get_meta("giants_exclude")):
		return true
	if node.has_meta("giants_ignore") and bool(node.get_meta("giants_ignore")):
		return true
	if node.has_meta("is_friend_npc") and bool(node.get_meta("is_friend_npc")):
		return true
	if _prop_is_true(node, "giants_exclude") or _prop_is_true(node, "is_friend_npc"):
		return true
	for grp in HARD_EXCLUDED_GROUPS:
		if node.is_in_group(grp):
			return true
	for meta_key in ["role", "entity_type", "npc_type"]:
		if node.has_meta(meta_key):
			var val := str(node.get_meta(meta_key)).strip_edges().to_lower()
			if val in EXCLUDED_ROLE_VALUES:
				return true
	var opted_in := is_opted_in_companion(node)
	if not opted_in:
		if node.has_meta("is_npc") and bool(node.get_meta("is_npc")):
			return true
		if _prop_is_true(node, "is_npc"):
			return true
		for grp in SOFT_NPC_GROUPS:
			if node.is_in_group(grp):
				return true
	return false


## Returns true if companion metadata indicates it belongs to a different player.
func is_owned_by_other_player(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node.has_meta("owner_player"):
		var op = node.get_meta("owner_player")
		if op != null and op != get_player():
			return true
	if node.has_meta("owner_id"):
		var oid := str(node.get_meta("owner_id"))
		if oid != "" and oid != get_player_id():
			return true
	return false


## Returns true if this controller is allowed to capture node:
##   - Never another bound player
##   - Never a friendly NPC or explicitly excluded node
##   - Never a companion owned by another player
##   - Never an entity already captured by another player's active encounter
##   - Respects optional host callback is_capturable_companion(node) -> bool
##   - Respects optional require_companion_opt_in config flag
func can_claim_entity(node: Node3D, role: String, require_companion_opt_in: bool = false) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if role != "player":
		if node == get_player():
			return false
		if node.has_meta(META_BOUND_PLAYER):
			return false
		if is_excluded_friend_npc(node):
			return false
		if role == "companion":
			if is_owned_by_other_player(node):
				return false
			if has_callable("is_capturable_companion"):
				if not bool((_host["is_capturable_companion"] as Callable).call(node)):
					return false
			if require_companion_opt_in and not is_opted_in_companion(node):
				return false
	if node.has_meta(META_CAPTURED_BY):
		var owner := str(node.get_meta(META_CAPTURED_BY))
		if owner != "" and owner != _owner_token:
			return false
	return true


## Claims and snapshots transform, visibility, collision, freeze, and velocity for a Node3D.
## Returns false if the entity cannot be claimed (e.g. another player, friend NPC, or already captured).
func snapshot_entity(node: Node3D, role: String, require_companion_opt_in: bool = false) -> bool:
	if not can_claim_entity(node, role, require_companion_opt_in):
		return false
	for existing in _snapshots:
		if existing.get("node", null) == node:
			return true
	node.set_meta(META_CAPTURED_BY, _owner_token)
	var snap: Dictionary = {
		"node": node,
		"role": role,
		"global_transform": node.global_transform,
		"visible": node.visible,
		"has_collision": node is CollisionObject3D,
		"collision_layer": 0,
		"collision_mask": 0,
		"is_char": node is CharacterBody3D,
		"velocity": Vector3.ZERO,
		"is_rigid": node is RigidBody3D,
		"linear_velocity": Vector3.ZERO,
		"angular_velocity": Vector3.ZERO,
		"freeze": false,
	}
	if node is CollisionObject3D:
		var co := node as CollisionObject3D
		snap["collision_layer"] = co.collision_layer
		snap["collision_mask"] = co.collision_mask
	if node is CharacterBody3D:
		snap["velocity"] = (node as CharacterBody3D).velocity
	if node is RigidBody3D:
		var rb := node as RigidBody3D
		snap["linear_velocity"] = rb.linear_velocity
		snap["angular_velocity"] = rb.angular_velocity
		snap["freeze"] = rb.freeze
	_snapshots.append(snap)
	return true


func suspend_entity_physics(node: Node3D) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is CollisionObject3D:
		var co := node as CollisionObject3D
		co.collision_layer = 0
		co.collision_mask = 0
	if node is CharacterBody3D:
		(node as CharacterBody3D).velocity = Vector3.ZERO
	if node is RigidBody3D:
		var rb := node as RigidBody3D
		rb.freeze = true
		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO


func restore_all_snapshots(reset_velocity_to_zero: bool = false, restore_transforms: bool = false) -> void:
	var restored_player_transform := false
	for snap in _snapshots:
		var node = snap.get("node", null)
		if node == null or not is_instance_valid(node):
			continue
		var n3 := node as Node3D
		if restore_transforms and snap.has("global_transform"):
			var orig_xf: Transform3D = snap["global_transform"]
			if str(snap.get("role", "")) == "player":
				place_player(orig_xf)
				restored_player_transform = true
			else:
				n3.global_transform = orig_xf
		n3.visible = bool(snap.get("visible", true))
		if bool(snap.get("has_collision", false)) and (n3 is CollisionObject3D):
			var co := n3 as CollisionObject3D
			co.collision_layer = int(snap.get("collision_layer", 1))
			co.collision_mask = int(snap.get("collision_mask", 1))
		if bool(snap.get("is_char", false)) and (n3 is CharacterBody3D):
			(n3 as CharacterBody3D).velocity = Vector3.ZERO if reset_velocity_to_zero else snap.get("velocity", Vector3.ZERO)
		if bool(snap.get("is_rigid", false)) and (n3 is RigidBody3D):
			var rb := n3 as RigidBody3D
			rb.freeze = bool(snap.get("freeze", false))
			rb.linear_velocity = Vector3.ZERO if reset_velocity_to_zero else snap.get("linear_velocity", Vector3.ZERO)
			rb.angular_velocity = Vector3.ZERO if reset_velocity_to_zero else snap.get("angular_velocity", Vector3.ZERO)
		if n3.has_meta(META_CAPTURED_BY) and str(n3.get_meta(META_CAPTURED_BY)) == _owner_token:
			n3.remove_meta(META_CAPTURED_BY)
	_snapshots.clear()
	if restored_player_transform:
		camera_snap()


func has_snapshots() -> bool:
	return not _snapshots.is_empty()
