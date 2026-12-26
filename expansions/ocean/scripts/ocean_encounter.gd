extends Node3D
## Deep Ocean Encounter. Something very large lives beyond the drop-off. Swim out far enough and it notices, circles, goes quiet,
## comes up underneath, swallows the swimmer, does not care for the taste, and spits them back onto the beach.
##
## This node owns the rules, the talk with the host and the promise that everything is put back afterwards.
## show.gd owns the staging. See INTEGRATION.md. No autoload, no class_name, no saving, no input, no sound.

## A new phase began: see PHASES.
signal phase_changed(phase: StringName)
## 0 nothing, 1 it is coming up. For music, controller rumble or a HUD.
signal dread_changed(amount: float)
## Silent hook for sound, rumble and captions. The ids are listed in manifest/ocean.json.
signal cue(id: StringName, at: Vector3, strength: float)
## Too late to turn back: the player is locked from here on.
signal committed(player: Node3D)
signal swallowed(player: Node3D)
signal washed_ashore(player: Node3D, at: Transform3D)
## Always sent once per committed encounter, after everything has been given back.
signal finished(result: Dictionary)
## The omens ended without an encounter: "retreated", "left_water", "disabled", "blocked", "host".
signal cancelled(reason: StringName)

const Show := preload("res://expansions/ocean/scripts/show.gd")
const Creature := preload("res://expansions/ocean/scenes/enormouth.tscn")
const WaterFx := preload("res://expansions/ocean/scripts/water_fx.gd")
const MANIFEST := preload("res://expansions/ocean/manifest/ocean.json")
const STATE_VERSION := 1
const GROUP := &"ocean_encounter"
const PHASES: Array[StringName] = [&"off", &"calm", &"glimmer", &"fin", &"hush", &"rise", &"gulp", &"dark", &"spit", &"ashore", &"rest"]
const REQUIRED := ["player", "water", "is_swimming", "safe_transform", "set_locked", "release_grab"]
const OPTIONAL := ["vehicle", "busy", "held", "companions", "place_player", "pose", "camera_snap", "camera", "prepare_destination"]
const STEP := 0.05
## Where it enters the picture and where it has left it, seen from the swimmer: radians to the left and to the right of the view.
## The fin sits behind the middle of the animal, so it is still outside when the middle is here.
const ENTRANCE := 0.85
const EXIT := 1.0

enum Fineness { LOW, MEDIUM, HIGH, ULTRA }

@export var enabled := true:
	set(v):
		enabled = v
		if not v and is_node_ready():
			cancel(&"disabled")
@export_group("When it notices")
## Metres of water that must be under the swimmer.
@export var min_depth := 7.0
## Metres from the shore.
@export var min_offshore := 45.0
## Seconds all conditions must hold before the first sign.
@export var settle_seconds := 4.0
## Seconds from the first sign to the point of no return, for somebody who keeps going or treads water.
@export var omen_seconds := 16.0
## Swimming this far back towards the shore ends it.
@export var retreat_distance := 8.0
## Deep, empty water needed all round the swimmer before it may come up.
@export var clear_radius := 17.0
## Physics layers of things it must not come up through: ferries, docks, rocks, buoys.
@export_flags_3d_physics var obstacle_mask := 1
## Seconds of peace after an encounter.
@export var cooldown_seconds := 150.0
## Seconds of peace after somebody got away.
@export var retreat_cooldown := 10.0
## After an encounter the player must have been out of deep water once before it can happen again.
@export var must_touch_shore := true
@export_group("The show")
## 1 is an animal of 33 metres.
@export_range(0.6, 1.6) var creature_scale := 1.0
## From the second time on, play the shorter version.
@export var quick_repeats := true
## Use the module's own camera. Off: the host's camera is never touched.
@export var use_own_camera := true
## Stop the player node (PROCESS_MODE_DISABLED) while it is being carried. Turn off when set_locked already stops all movement
## and you want your own animations to go on.
@export var freeze_player := true
## The player's origin is taken to be at the feet.
@export var player_height := 1.7
## Which way the player's model looks when it is not turned: Godot's habit is -Z.
@export_enum("-Z", "+Z") var player_faces := 0
## Bring the released prop ashore too. Off: it stays where release_grab left it.
@export var wash_prop_ashore := true
@export_range(0.0, 1.0) var camera_shake := 0.6
## Longest wait, behind the closed picture, for prepare_destination.
@export var destination_timeout := 6.0
@export_group("Looks")
@export var quality: Fineness = Fineness.HIGH:
	set(v):
		quality = v
		if fx:
			fx.set_quality(v)
			_apply_quality()
@export var water_color := Color(0.016, 0.105, 0.135):
	set(v):
		water_color = v
		if fx:
			fx.set_colors(water_color, foam_color)
@export var foam_color := Color(0.93, 0.97, 0.98):
	set(v):
		foam_color = v
		if fx:
			fx.set_colors(water_color, foam_color)

var creature: Node3D
var fx: Node3D
var player: Node3D
var _host := {}
var _phase: StringName = &"off"
var _dread := 0.0
var _sent_dread := 0.0
var _settle := 0.0
var _cooldown := 0.0
var _needs_shore := false
var _shore_time := 0.0
var _farthest := 0.0
var _last_shore := Vector3.INF
var _last_safe := Transform3D.IDENTITY
var _has_safe := false
var _sea := {"zone": &"land", "level": 0.0, "depth": 0.0, "offshore": 0.0}
var _acc := 0.0
var _clear_acc := 0.0
var _held_back := 0.0
var _room := false
var _show: RefCounted
var _presence := 0.0
var _omen := {"angle": 0.0, "clock": 0.0, "fin": 0.0}
var _taken := {}
var _taken_safe := Transform3D.IDENTITY
var _warned := {}
var _swallowed := 0
var _escaped := 0
var _blockers: PackedStringArray = ["no_host"]


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group(GROUP)
	fx = Node3D.new()
	fx.set_script(WaterFx)
	fx.name = "Water"
	fx.top_level = true
	add_child(fx)
	creature = Creature.instantiate()
	creature.top_level = true
	creature.visible = false
	add_child(creature)
	fx.set_quality(quality)
	fx.set_colors(water_color, foam_color)
	_apply_quality()


func _exit_tree() -> void:
	# The world is being taken down or the module removed in the middle of a show: give everything back now.
	if is_showing():
		_give_back(&"aborted", &"removed")
	elif _in_omen():
		_end_omen(&"host")
	_end_quietly()


# ---------------------------------------------------------------------------------------------------------------- host side

## Connects the game. contract is a Dictionary, every key is explained in INTEGRATION.md. Returns a list of problems; empty is good.
## Only a complete contract is accepted.
func bind_host(contract: Dictionary) -> PackedStringArray:
	var bad := check_contract(contract)
	for b in bad:
		if not b.begins_with("note:"):
			push_error("Ocean encounter: " + b)
	if _has_error(bad):
		return bad
	unbind_host()
	_host = contract.duplicate()
	player = contract.player
	_set_phase(&"calm")
	return bad


func _has_error(list: PackedStringArray) -> bool:
	for b in list:
		if not b.begins_with("note:"):
			return true
	return false


static func check_contract(c: Dictionary) -> PackedStringArray:
	var bad: PackedStringArray = []
	for k: String in REQUIRED:
		if not c.has(k):
			bad.append("contract is missing \"%s\"" % k)
	for k: Variant in c:
		var key := str(k)
		if key == "player":
			if not (is_instance_valid(c[k]) and c[k] is Node3D):
				bad.append("\"player\" must be a living Node3D")
		elif not (key in REQUIRED or key in OPTIONAL):
			bad.append("note: unknown key \"%s\" is ignored" % key)
		elif not (c[k] is Callable and (c[k] as Callable).is_valid()):
			bad.append("\"%s\" must be a valid Callable" % key)
	if bad.is_empty():
		var w: Variant = (c.water as Callable).call((c.player as Node3D).global_position if (c.player as Node3D).is_inside_tree() else Vector3.ZERO)
		if not (w is Dictionary and (w as Dictionary).has("zone") and (w as Dictionary).has("level")):
			bad.append("\"water\" must return a Dictionary with at least zone and level")
		elif not String(w.zone) in ["deep", "shallow", "land"]:
			bad.append("water zone must be deep, shallow or land, not \"%s\"" % w.zone)
	return bad


func unbind_host() -> void:
	if is_showing():
		_give_back(&"aborted", &"host")
	elif _in_omen():
		_end_omen(&"host")
	_host = {}
	player = null
	_dread = 0.0
	_settle = 0.0
	_has_safe = false
	_last_shore = Vector3.INF
	_set_phase(&"off")


func is_bound() -> bool:
	return not _host.is_empty() and is_instance_valid(player)


func get_phase() -> StringName:
	return _phase


func get_dread() -> float:
	return _dread


## True from the point of no return until the player has been given back.
func is_showing() -> bool:
	return not _taken.is_empty()


func get_cooldown_left() -> float:
	return _cooldown


## Why nothing is happening, in plain ids. Empty means it has noticed the swimmer.
func explain() -> PackedStringArray:
	return _blockers


## Ends the omens, a running show or the farewell at once. The player ends up ashore if the show had begun.
func cancel(reason: StringName = &"host") -> void:
	if is_showing():
		_give_back(&"aborted", reason)
	elif _in_omen():
		_end_omen(reason)
	elif _show:
		_end_quietly()


## Cuts a running show short: the picture closes and the player is ashore about a second later. Put it on any button.
func skip() -> void:
	if is_showing() and _show:
		_show.skip()


## For testing and for scripted moments. With ignore_rules the omens and the distance rules are passed over; the safe place and
## the vehicle rule still count.
func start_now(ignore_rules := false) -> bool:
	if not is_bound() or is_showing() or not player.is_inside_tree():
		return false
	_look()
	if ignore_rules:
		if _ask("vehicle", null) or _taken_elsewhere() or not _pick_safe():
			return false
	elif not _find_blockers(true).is_empty() or not _pick_safe():
		return false
	if _show:
		_end_quietly()
	_commit()
	return true


func set_quality(level: int) -> void:
	quality = clampi(level, 0, 3) as Fineness


func get_manifest() -> Dictionary:
	return (MANIFEST as JSON).data


## Counters only. The host may keep them; nothing here is ever written to disk.
func get_state() -> Dictionary:
	return {"version": STATE_VERSION, "swallowed": _swallowed, "escaped": _escaped}


func apply_state(state: Dictionary) -> void:
	if int(state.get("version", 0)) != STATE_VERSION:
		return
	_swallowed = maxi(0, int(state.get("swallowed", 0)))
	_escaped = maxi(0, int(state.get("escaped", 0)))


func reset_state() -> void:
	_swallowed = 0
	_escaped = 0


## Draws the creature and every effect once in a tiny hidden picture, so that nothing has to be prepared during play.
## Call it behind a loading screen; it takes a few frames.
func warm_up() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(64, 64)
	view.own_world_3d = true
	view.msaa_3d = get_viewport().msaa_3d
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.position = Vector3(0, 6, 40)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	view.add_child(sun)
	view.add_child(Creature.instantiate())
	var wet := Node3D.new()
	wet.set_script(WaterFx)
	view.add_child(wet)
	wet.place(Vector3.ZERO, 0.0)
	wet.shape(Vector3.ZERO, 0.0, 1.0, 0.5, 1.0)
	wet.splash(Vector3.ZERO, 0.5)
	wet.plume(Vector3.ZERO, Vector3.UP, 0.5)
	for k: String in ["bubbles", "drips", "trail"]:
		wet.stream(k, Vector3.ZERO, 2.0, 0.5)
	for i in 6:
		wet.wake(Vector3(i, 0, 0), Vector3.RIGHT, 1.0)
		wet.tick(0.05)
		await get_tree().process_frame
	view.queue_free()


# ------------------------------------------------------------------------------------------------------------------- rules

func _ask(key: String, fallback: Variant) -> Variant:
	if not _host.has(key):
		return fallback
	var c: Callable = _host[key]
	return c.call() if c.is_valid() else fallback


## Tells the host something, unless whoever wanted to hear it is gone.
func _tell(key: String, args: Array = []) -> void:
	var c: Callable = _host.get(key, Callable())
	if c.is_valid():
		c.callv(args)


## The host's answer about one spot of water, with the gaps filled in.
func sample(at: Vector3) -> Dictionary:
	var c: Callable = _host.water
	var w: Dictionary = c.call(at) if c.is_valid() else {}
	var zone := StringName(String(w.get("zone", "land")))
	var level := float(w.get("level", 0.0))
	var away := 0.0
	if w.has("offshore"):
		away = float(w.offshore)
	elif _last_shore.is_finite():
		away = Vector2(at.x - _last_shore.x, at.z - _last_shore.z).length()
	return {"zone": zone, "level": level, "depth": float(w.get("depth", INF if zone == &"deep" else 0.0)), "offshore": away}


func _look() -> void:
	_sea = sample(player.global_position)
	var wet := bool(_ask("is_swimming", false))
	if _sea.zone != &"deep" or not wet:
		if _sea.zone != &"deep":
			_last_shore = player.global_position
	if not wet and _sea.zone != &"deep" and _steady():
		_last_safe = _upright(player.global_transform)
		_has_safe = true


func _steady() -> bool:
	if player is CharacterBody3D:
		return (player as CharacterBody3D).is_on_floor()
	return true


func _find_blockers(thorough := false) -> PackedStringArray:
	var b: PackedStringArray = []
	if not enabled:
		b.append("disabled")
	if not bool(_ask("is_swimming", false)):
		b.append("not_swimming")
	if _sea.zone != &"deep":
		b.append("not_deep")
	elif float(_sea.depth) < min_depth:
		b.append("too_shallow")
	if float(_sea.offshore) < min_offshore:
		b.append("too_close_to_shore")
	if _ask("vehicle", null):
		b.append("in_vehicle")
	if bool(_ask("busy", false)) or _taken_elsewhere():
		b.append("busy")
	if _cooldown > 0.0:
		b.append("cooldown")
	if _needs_shore:
		b.append("needs_shore_visit")
	if thorough and b.is_empty() and not _is_clear():
		b.append("no_room")
	return b


## True while another copy of this module is carrying the same player.
func _taken_elsewhere() -> bool:
	for n in get_tree().get_nodes_in_group(GROUP):
		if n != self and n.has_method("is_showing") and n.is_showing() and n.player == player:
			return true
	return false


## Deep, empty water all round? The creature is big, and nobody wants it to come up through the ferry.
func _is_clear() -> bool:
	var at := player.global_position
	for ring: Array in [[0.55, 6], [1.0, 10]]:
		for i: int in ring[1]:
			var a := TAU * i / float(ring[1])
			var w := sample(at + Vector3(cos(a), 0, sin(a)) * clear_radius * ring[0])
			if w.zone != &"deep" or float(w.depth) < min_depth * 0.7:
				return false
	var shape := SphereShape3D.new()
	shape.radius = clear_radius * 0.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	# only what floats or stands in the water matters, not the sea bed below
	q.transform = Transform3D(Basis(), Vector3(at.x, float(_sea.level) + shape.radius - minf(1.5, min_depth * 0.25), at.z))
	q.collision_mask = obstacle_mask
	q.exclude = _own_rids()
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _own_rids() -> Array[RID]:
	var r: Array[RID] = []
	var list: Array = [player, _ask("held", null)]
	list.append_array(_ask("companions", []))
	for n: Variant in list:
		if is_instance_valid(n) and n is CollisionObject3D:
			r.append((n as CollisionObject3D).get_rid())
	return r


func _upright(t: Transform3D) -> Transform3D:
	var f := t.basis.z
	f.y = 0.0
	if f.length() < 0.01:
		f = Vector3.BACK
	return Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), t.origin)


## Takes the host's safe place, or the first good one of several. Falls back on the last dry spot this module has seen.
func _pick_safe() -> bool:
	var answer: Variant = _ask("safe_transform", null)
	var list: Array = answer if answer is Array else [answer]
	for t: Variant in list:
		if t is Transform3D and _is_dry(t):
			_taken_safe = _upright(t)
			return true
	if _has_safe:
		_warn("safe_transform gave no usable place, using the last dry spot of the player")
		_taken_safe = _last_safe
		return true
	_warn("there is no safe place to bring the player to, so nothing will happen")
	return false


## Once per approach is enough.
func _warn(text: String) -> void:
	if not _warned.has(text):
		_warned[text] = true
		push_warning("Ocean encounter: " + text)




## Land, or shallow water one can stand in. Over deep water only something solid above the surface counts: a dock, a jetty.
func _is_dry(t: Transform3D) -> bool:
	if not t.is_finite():
		return false
	var w := sample(t.origin)
	if t.origin.y < float(w.level) - player_height * 0.6:
		return false
	if w.zone != &"deep":
		return true
	var q := PhysicsRayQueryParameters3D.create(t.origin + Vector3.UP, t.origin + Vector3.DOWN * 1.5, obstacle_mask, _own_rids())
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and (hit.position as Vector3).y > float(w.level) - 0.1


func _in_omen() -> bool:
	return _phase == &"glimmer" or _phase == &"fin" or _phase == &"hush"


func _set_phase(p: StringName) -> void:
	if p == _phase:
		return
	_phase = p
	phase_changed.emit(p)


func _set_dread(v: float) -> void:
	_dread = clampf(v, 0.0, 1.0)
	if absf(_dread - _sent_dread) >= 0.01 or (_dread != _sent_dread and (_dread == 0.0 or _dread == 1.0)):
		_sent_dread = _dread
		dread_changed.emit(_dread)


func _physics_process(delta: float) -> void:
	if _host.is_empty():
		return
	if not is_instance_valid(player):
		# The host threw its player away. Nothing to give back, but do not leave our camera or a closed picture behind.
		if is_showing():
			_give_back(&"aborted", &"player_gone")
		_end_quietly()
		unbind_host()
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	if is_showing():
		if player.is_inside_tree():
			_show.guard(delta)
		else:
			_give_back(&"aborted", &"player_gone")
		return
	if _show:
		return
	_acc += delta
	if _acc < STEP or not player.is_inside_tree():
		return
	var dt := _acc
	_acc = 0.0
	var before := float(_sea.offshore)
	_look()
	if _needs_shore:
		_shore_time = _shore_time + dt if _sea.zone != &"deep" else 0.0
		if _shore_time > 0.5:
			_needs_shore = false
	_blockers = _find_blockers()
	if _phase == &"rest" and _cooldown <= 0.0 and not _needs_shore:
		_set_phase(&"calm")
	if _phase == &"calm":
		_settle = _settle + dt if _blockers.is_empty() else 0.0
		if _settle >= settle_seconds:
			_begin_omen()
	elif _in_omen():
		_step_omen(dt, (float(_sea.offshore) - before) / dt)


func _begin_omen() -> void:
	_warned.clear()
	_settle = 0.0
	_farthest = _sea.offshore
	_held_back = 0.0
	_clear_acc = 1.0
	_room = false
	_omen.erase("view")
	_omen.clock = 0.0
	_omen.fin = 0.0
	_omen.erase("last")
	_omen.erase("circling")
	_set_phase(&"glimmer")
	cue.emit(&"ocean.cue.glimmer", player.global_position, 0.3)


func _step_omen(dt: float, outward: float) -> void:
	_farthest = maxf(_farthest, _sea.offshore)
	if not _blockers.is_empty():
		var left := _blockers.has("not_swimming") or _blockers.has("in_vehicle")
		_end_omen(&"disabled" if _blockers.has("disabled") else (&"left_water" if left else (&"retreated" if _blockers.has("not_deep") or _blockers.has("too_shallow") or _blockers.has("too_close_to_shore") else &"blocked")))
		return
	if _farthest - float(_sea.offshore) >= retreat_distance:
		_end_omen(&"retreated")
		return
	# heading home calms it down quickly, going on makes it curious a little faster
	if outward < -0.4:
		_set_dread(_dread - dt / (omen_seconds * 0.4))
		if _dread <= 0.0 and _omen.clock > 2.0:
			_end_omen(&"retreated")
			return
	elif _dread < 0.985:
		_set_dread(minf(_dread + dt / omen_seconds * (1.0 + clampf(outward, 0.0, 4.0) * 0.06), 0.985))
	var p: StringName = &"glimmer" if _dread < 0.36 else (&"fin" if _dread < 0.74 else &"hush")
	if p != _phase:
		_set_phase(p)
		cue.emit(StringName("ocean.cue." + p), player.global_position, _dread)
	_clear_acc += dt
	if _dread > 0.6 and _clear_acc >= 0.4:
		_clear_acc = 0.0
		_room = _is_clear()
	if _dread >= 0.98:
		if _room and _is_clear() and _pick_safe():
			_set_dread(1.0)
			_commit()
			return
		_held_back += dt
		if _held_back > 10.0:
			_end_omen(&"blocked")


func _end_omen(reason: StringName) -> void:
	if reason == &"retreated" or reason == &"left_water":
		_escaped += 1
	_cooldown = maxf(_cooldown, retreat_cooldown)
	_settle = 0.0
	_set_dread(0.0)
	_set_phase(&"rest" if not _host.is_empty() else &"off")
	var at := player.global_position if is_instance_valid(player) and player.is_inside_tree() else Vector3.ZERO
	cue.emit(&"ocean.cue.sigh", at, 0.4)
	cancelled.emit(reason)
	if not is_inside_tree():
		_end_quietly()


## Nothing of this module is to be seen after this.
func _end_quietly() -> void:
	if _show:
		_show.drop()
		_show = null
	_presence = 0.0
	if is_instance_valid(creature):
		creature.visible = false
	if is_instance_valid(fx) and fx.is_node_ready():
		fx.clear()


# ----------------------------------------------------------------------------------------------- taking and giving back

func _commit() -> void:
	var at := player.global_position
	var held: Variant = _ask("held", null)
	var let_go: Variant = _ask("release_grab", null)
	var prop: Node3D = let_go if is_instance_valid(let_go) and let_go is Node3D else (held if is_instance_valid(held) and held is Node3D else null)
	var friends: Array = _ask("companions", [])
	if prop == player or prop in friends:
		prop = null          # a pet that was being carried travels as a pet
	_taken = {"player": _snapshot(player), "prop": null, "friends": [], "at": at, "safe": _taken_safe, "first": _swallowed == 0}
	_tell("set_locked", [true])
	_ghost(player, freeze_player)
	if prop:
		_taken.prop = {"node": prop, "visible": prop.visible}
	for f: Variant in friends:
		if is_instance_valid(f) and f is Node3D and f != player and f != prop:
			(_taken.friends as Array).append(_snapshot(f))
			_ghost(f, true)
	committed.emit(player)
	_set_phase(&"rise")
	if not is_showing():
		return          # somebody listening has already called it off
	_show = Show.new()
	_show.begin(self, _taken, _swallowed > 0 and quick_repeats)


func _snapshot(n: Node3D) -> Dictionary:
	var d := {"node": n, "transform": n.global_transform, "visible": n.visible, "process": n.process_mode, "interpolation": n.physics_interpolation_mode}
	if n is CollisionObject3D:
		d.layer = (n as CollisionObject3D).collision_layer
		d.mask = (n as CollisionObject3D).collision_mask
	if n is RigidBody3D:
		d.freeze = (n as RigidBody3D).freeze
		d.freeze_mode = (n as RigidBody3D).freeze_mode
	return d


## Out of reach of physics, triggers and its own scripts, so that it can be carried about.
func _ghost(n: Node3D, stop: bool) -> void:
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if n is CollisionObject3D:
		(n as CollisionObject3D).collision_layer = 0
		(n as CollisionObject3D).collision_mask = 0
	if n is RigidBody3D:
		(n as RigidBody3D).freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		(n as RigidBody3D).freeze = true
	_still(n)
	if stop:
		n.process_mode = Node.PROCESS_MODE_DISABLED


func _still(n: Node3D) -> void:
	if n is CharacterBody3D:
		(n as CharacterBody3D).velocity = Vector3.ZERO
	elif n is RigidBody3D:
		(n as RigidBody3D).linear_velocity = Vector3.ZERO
		(n as RigidBody3D).angular_velocity = Vector3.ZERO


func _unghost(d: Dictionary, at: Transform3D) -> void:
	if not is_instance_valid(d.node):
		return
	var n: Node3D = d.node
	n.process_mode = d.process
	n.visible = d.visible
	if n is RigidBody3D:
		(n as RigidBody3D).freeze_mode = d.freeze_mode
		(n as RigidBody3D).freeze = d.freeze
	if n.is_inside_tree():
		n.global_transform = Transform3D(at.basis.scaled_local((d.transform as Transform3D).basis.get_scale()), at.origin)
	_still(n)
	if n is CollisionObject3D:
		(n as CollisionObject3D).collision_layer = d.layer
		(n as CollisionObject3D).collision_mask = d.mask
	n.physics_interpolation_mode = d.interpolation
	if n.is_inside_tree():
		n.reset_physics_interpolation()


## The one place where everything is returned, whatever happened before. Safe to call at any moment; does its work once.
func _give_back(outcome: StringName, reason: StringName = &"") -> void:
	if _taken.is_empty():
		return
	var t := _taken
	_taken = {}
	var safe: Transform3D = t.safe
	var here: bool = is_instance_valid(player) and player == t.player.node
	if here:
		_unghost(t.player, safe)
		if player.is_inside_tree():
			_tell("place_player", [safe])
	var n := 0
	for f: Dictionary in t.friends:
		var spot := _beside(safe, n)
		_unghost(f, Transform3D(safe.basis, spot))
		n += 1
	if t.prop and is_instance_valid(t.prop.node):
		var p: Node3D = t.prop.node
		p.visible = t.prop.visible
		if wash_prop_ashore and p.is_inside_tree():
			p.global_position = _beside(safe, n) + Vector3.UP * 0.6
			_still(p)
			if p is RigidBody3D:
				(p as RigidBody3D).sleeping = false
			p.reset_physics_interpolation()
	if here:
		_tell("pose", [&""])
		if player.is_inside_tree():
			_tell("camera_snap")
	_tell("set_locked", [false])
	var seconds: float = _show.total if _show else 0.0
	if _show and not _show.hand_over(outcome == &"washed_ashore"):
		_show = null
	var first: bool = t.first
	_swallowed += 1
	_cooldown = cooldown_seconds
	_needs_shore = must_touch_shore
	_shore_time = 0.0
	_settle = 0.0
	_blockers = ["cooldown"]
	_set_dread(0.0)
	if outcome != &"washed_ashore":
		_end_quietly()
	if here:
		washed_ashore.emit(player, safe)
	_set_phase(&"rest")
	finished.emit({"outcome": outcome, "reason": reason, "first_time": first, "count": _swallowed, "seconds": seconds, "at": safe})


## Places for companions and the prop: left and right of the player, on the ground.
func _beside(safe: Transform3D, index: int) -> Vector3:
	var step := float(index / 2) + 1.0
	var at := safe.origin + safe.basis.x * (1.15 * step if index % 2 == 0 else -1.15 * step) + safe.basis.z * 0.25
	if not is_inside_tree():
		return at
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.4, at + Vector3.DOWN * 1.6, obstacle_mask, _own_rids())
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	# not under the dock, and not into the water next to it
	if hit and (hit.position as Vector3).y > maxf(safe.origin.y - 0.9, minf(safe.origin.y, float(sample(at).level)) - 0.3):
		return hit.position
	return safe.origin


# --------------------------------------------------------------------------------------------------------------- pictures

func _process(delta: float) -> void:
	if _host.is_empty() and _presence <= 0.0 and _show == null:
		return
	if _show:
		if not _show.advance(delta):
			_show = null
			_end_quietly()
	else:
		_paint_omen(delta)
	fx.tick(delta)
	if creature.visible:
		creature.pose(delta)


func _apply_quality() -> void:
	if creature == null:
		return
	creature.light.shadow_enabled = quality >= Fineness.ULTRA
	for m: MeshInstance3D in creature.meshes():
		m.lod_bias = [0.12, 0.4, 1.0, 2.0][quality]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality >= Fineness.MEDIUM else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Where the player is looking, flat on the water.
func _view_dir() -> Vector3:
	var c: Variant = _ask("camera", null)
	if not (is_instance_valid(c) and c is Camera3D):
		c = player.get_viewport().get_camera_3d()
	var d: Vector3 = -(c as Camera3D).global_basis.z if c else -player.global_basis.z
	d.y = 0.0
	return d.normalized() if d.length() > 0.05 else Vector3.FORWARD


## The slow part: a light in the deep, a fin, and then the shape that comes straight at the swimmer.
## All of it is a picture on the water; only for the fin the real animal comes up.
func _paint_omen(delta: float) -> void:
	var active := _in_omen() and is_instance_valid(player) and player.is_inside_tree()
	_presence = move_toward(_presence, 1.0 if active else 0.0, delta / (1.5 if active else 1.8))
	if _presence <= 0.0:
		if creature.visible or not fx.is_quiet():
			creature.visible = false
			fx.stream("bubbles", Vector3.ZERO, 1.0, 0.0)
			for k: String in ["shape", "glow", "boil", "noose"]:
				_fade_out(k)
		return
	_omen.clock += delta
	var view: Vector3 = _omen.get("view", Vector3.FORWARD)
	if active:
		_omen.at = Vector3(player.global_position.x, float(_sea.level), player.global_position.z)
		var now := _view_dir()
		if not _omen.has("view"):
			# the first light shows up at the edge of the picture
			view = now
			_omen.angle = atan2(now.z, now.x) - 0.62
		view = view.slerp(now, clampf(delta * 0.8, 0.0, 1.0)).normalized() if view.dot(now) > -0.98 else now
		_omen.view = view
	var at: Vector3 = _omen.at
	var level := at.y
	var d := _dread if active else float(_omen.get("dread", 0.0))
	_omen.dread = d
	var see := _presence * _presence
	var s := creature_scale
	fx.place(at, level)

	# First act: a light and a faint shape drift across the edge of the picture and sink again.
	# Second act: it comes up on the left, crosses in front, is gone for a moment, comes from the left again and goes under right ahead.
	var radius := (lerpf(16.5, 15.0, smoothstep(0.1, 0.5, d)) + (1.0 - _presence) * 14.0) * lerpf(1.0, s, 0.5)
	var pace := clampf(16.0 / maxf(omen_seconds, 0.1), 0.7, 1.8)
	var circling := d > 0.29
	var front := atan2(view.z, view.x)
	if circling != _omen.get("circling", false):
		_omen.circling = circling
		_omen.away = 0.0
		if circling:
			_omen.angle = front - ENTRANCE
	# away counts the time since it left the picture on the right; below zero it is fading in again
	var away: float = _omen.get("away", 0.0)
	if circling and (away < 0.0 or wrapf(float(_omen.angle) - front, -PI, PI) > EXIT):
		away = minf(away + delta * pace, 0.0) if away < 0.0 else away + delta * pace
		if away > 0.7:
			_omen.angle = front - ENTRANCE + 0.12
			away = -0.4
	_omen.away = away
	var there := 1.0 - smoothstep(0.25, 0.65, away) if away > 0.0 else smoothstep(-0.4, 0.0, away)
	if d < 0.775:
		_omen.angle += delta * lerpf(4.6, 9.0, smoothstep(0.30, 0.42, d)) * pace / radius
	var a: float = _omen.angle
	var out := Vector3(cos(a), 0, sin(a))
	var spot := at + out * radius
	var ahead := Vector3(-out.z, 0, out.x)
	var sunk := smoothstep(0.23, 0.28, d) * smoothstep(0.36, 0.30, d)
	var round_about := smoothstep(0.775, 0.73, d) * (1.0 - sunk) * there
	var fin := smoothstep(0.31, 0.38, d) * smoothstep(0.76, 0.70, d) * see * there
	_omen.fin = fin
	var strength := lerpf(0.22, 0.60, smoothstep(0.05, 0.42, d)) * round_about
	var blur := lerpf(5.0, 3.0, smoothstep(0.0, 0.45, d))
	var size := lerpf(0.66, 1.0, smoothstep(0.1, 0.42, d)) * s
	var bend := -0.6

	# third act: quiet, and then it comes from where the player is looking, growing all the way
	var under := clampf((d - 0.785) / 0.20, 0.0, 1.0)
	if d >= 0.775:
		var near := 1.0 - pow(1.0 - under, 1.5)
		ahead = -view
		spot = at + view * lerpf(66.0, 12.2 * s, near)
		strength = lerpf(0.0, 0.96, smoothstep(0.0, 0.35, under))
		blur = lerpf(4.2, 2.3, under)
		size = lerpf(0.62, 1.10, near) * s
		bend = sin(_omen.clock * 1.4) * 0.35 * (1.0 - under)
	var heading := atan2(-ahead.x, -ahead.z)
	fx.shape(spot, heading, size, strength * see, blur, bend)
	_omen.last = [spot, heading, size, strength * see, blur]
	var nose := spot + ahead * lerpf(9.0, 18.4, smoothstep(0.1, 0.4, d)) * size
	var shine := lerpf(1.35, 0.9, smoothstep(0.3, 0.5, d)) * round_about if d < 0.775 else 0.9 * smoothstep(0.0, 0.3, under) * smoothstep(0.80, 0.50, under)
	fx.glow(nose, lerpf(4.0, 2.0, under), shine * see * (0.86 + 0.14 * sin(_omen.clock * 2.3)))
	var fizz := smoothstep(0.04, 0.25, d) * round_about
	fx.boil(nose if d < 0.36 else spot, lerpf(2.6, 4.2, fizz), 0.85 * fizz * see * (0.7 + 0.3 * sin(_omen.clock * 0.9)))
	var tight := smoothstep(0.84, 0.97, d)
	fx.noose(lerpf(9.0, 5.6, tight), 1.05 * tight * see)
	fx.stream("bubbles", (nose if tight <= 0.0 else at) + Vector3.UP * 0.03, 2.2 if tight <= 0.0 else 5.7, maxf(fizz * 0.5, tight) * see)
	creature.visible = fin > 0.01
	if creature.visible:
		creature.global_transform = Transform3D(Basis.looking_at(ahead, Vector3.UP).scaled(Vector3.ONE * s), spot + Vector3.UP * (lerpf(-8.6, -3.05, fin) * s))
		creature.shade = 0.55
		creature.wet = 1.0
		creature.water_level = level
		creature.lantern = 0.5
		creature.lure_fold = 1.0
		creature.gaze_weight = 0.0
		creature.swim = 0.6
		creature.swim_speed = 0.7
		creature.curve = -16.0
		creature.arch = 0.0
		creature.jaw = 0.0
		creature.wave = 0.0
		if fin > 0.35:
			fx.wake(creature.anchor("fin"), ahead, fin)


func _fade_out(key: String) -> void:
	match key:
		"shape": fx.shape(Vector3.ZERO, 0.0, 1.0, 0.0, 4.0)
		"glow": fx.glow(Vector3.ZERO, 1.0, 0.0)
		"boil": fx.boil(Vector3.ZERO, 1.0, 0.0)
		"noose": fx.noose(6.0, 0.0)
