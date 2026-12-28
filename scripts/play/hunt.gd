class_name Hunt extends "res://expansions/ocean/scripts/ocean_encounter.gd"
## One player, and what is after them. The signs, the rules and the staging come from the Enormouth module (expansions/ocean, unchanged).
## This connects them with the game, and puts a belly in between. Each player has a hunt of their own, with a monster of its own, and neither knows anything of the other's.

const INSIDE := &"inside"
const HEEL := 8.5				# metres by which the dark shape stays further away than in the module: its nose ends at the swimmer
var deep: Deep
var h: Human
var site := Vector3.ZERO		# where it happened
var since := 0.0				# seconds inside
var fate := &""					# what the body is doing meanwhile: startled, ride, stuck, fly, flop
var shine: Shine
var _dt := 1.0 / 60.0


func setup(d: Deep, who: Human) -> void:
	deep = d; h = who; name = "Hunt%d" % who.player; min_depth = 7.5; min_offshore = Deep.SHORE; settle_seconds = 3.0; omen_seconds = 15.0; retreat_distance = 9.0; cooldown_seconds = 40.0; retreat_cooldown = 7.0; freeze_player = false; player_faces = 1; player_height = 1.62; camera_shake = 0.6
	d.add_child(self); shine = Shine.under(self); water_color = Color(0.012, 0.085, 0.115); dress()
	bind_host({ "player": h, "water": deep.water, "is_swimming": _swims, "vehicle": _rides, "busy": _busy, "safe_transform": func() -> Transform3D: return deep.landing(h).at, "set_locked": func(_on: bool) -> void: pass, "release_grab": func() -> Node3D: return null, "companions": func() -> Array: return deep.friends(h), "camera": func() -> Camera3D: return h.camera.cam, "pose": func(id: StringName) -> void: fate = id })


func dress() -> void: set_quality(deep.fineness()); camera_shake = 0.6 if Save.state.settings.shake else 0.0


func _swims() -> bool: return h.state == Human.SWIM and h.global_position.y < 100.0
func _rides() -> bool: return h.aboard != null or h.state in [Human.RIDE, Human.DRIVE, Human.HELM, Human.MOUNT, Human.SLIDE, Human.BEHIND, Human.HELICOPTER]
func _busy() -> bool: return away() or not deep.awake() or not h.playing() or deep.main.ui.menu != null or (deep.main.drains != null and deep.main.drains.inside) or h.giant_locked or (not _in_omen() and deep.stage_taken(self)) or (not _in_omen() and deep.main.giants != null and deep.main.giants.reserves_lane(h))
## In its mouth, in its belly, or on the way out.
func away() -> bool: return _phase == INSIDE or is_showing()
func inside() -> bool: return _phase == INSIDE
func noticed() -> bool: return _in_omen()
## It is up there, for everybody to see.
func on_stage() -> bool: return _in_omen() or _phase in [&"rise", &"gulp"]


func _physics_process(dt: float) -> void:
	if inside(): since += dt; return
	super(dt)


func _process(dt: float) -> void:
	_dt = maxf(dt, 0.001)
	if inside(): fx.tick(dt); shine.paint(dt); return
	if is_showing() and _show and not _show._skipping and _swallowed > 0 and _show.total > 1.2 and (h.pressed("jump") or h.pressed("use")): skip()
	super(dt); shine.paint(dt); if _phase in [&"hush", &"rise", &"gulp"]: deep.look_on(self)


## The last sign is the dark shape that comes straight at the swimmer. In the module it does not stop before its head is eight metres past them, and here that is right under the camera, which hangs low over the water:
## the lower half of the picture went dark, light, dark and light again within a second. So it comes as far as the swimmer, and no further.
func _paint_omen(dt: float) -> void:
	super(dt); if _presence <= 0.0 or not _omen.has("last") or float(_omen.dread) < 0.775: return
	var by: Vector3 = _omen.view * (1.0 - pow(1.0 - clampf((float(_omen.dread) - 0.785) / 0.20, 0.0, 1.0), 1.5)) * HEEL * creature_scale; var l: Array = _omen.last; l[0] += by
	fx.shape(l[0], l[1], l[2], l[3], l[4], (fx._values.shape as Vector4).w); var g: Vector4 = fx._values.glow; fx.glow(Vector3(g.x, 0.0, g.y) + by, g.z, g.w)


## Deep water all round, and nothing floating in it: not the ship, not Mildred, no pier.
func _is_clear() -> bool:
	if not deep.room_for_it(h): return false
	var at := h.global_position; for i in 16: var a := TAU * i / 16.0; if deep.water(at + Vector3(cos(a), 0, sin(a)) * clear_radius * (0.55 if i % 2 else 1.0)).depth < 5.0: return false
	var ball := SphereShape3D.new(); ball.radius = clear_radius * 0.6; var q := PhysicsShapeQueryParameters3D.new(); q.shape = ball; q.transform = Transform3D(Basis(), Vector3(at.x, float(_sea.level) + ball.radius - 1.5, at.z)); q.collision_mask = obstacle_mask; q.exclude = _own_rids(); return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func _pick_safe() -> bool: _taken_safe = deep.landing(h).at; return true
func _warn(_text: String) -> void: pass


# ---- taking and giving back ----------------------------------------------------------------------------------------------
func _snapshot(n: Node3D) -> Dictionary:
	var d := super(n); if n is Human: d.transform = Transform3D(Basis(Vector3.UP, n.heading), n.global_position)
	return d
func _snapshot_all(list: Array) -> Array: return list.map(func(n: Node3D) -> Dictionary: return _snapshot(n))


func _ghost(n: Node3D, stop: bool) -> void:
	super(n, stop)
	if n is Human: n.tongue.let_go(); n.aboard = null; n.tumble = Basis(Vector3.UP, n.heading); n.state = Human.PREY; n.pull = Vector3.ZERO


func _unghost(d: Dictionary, at: Transform3D) -> void:
	if not is_instance_valid(d.node): return
	var yaw := atan2(at.basis.z.x, at.basis.z.z)
	if d.node is Human: var who: Human = d.node; who.visible = d.visible; who.physics_interpolation_mode = d.interpolation; who.collision_layer = 2 | 8; who.collision_mask = 1 | 4 | 16; who.state = Human.WALK; fate = &""; who.put(at.origin, yaw); return
	super(d, Transform3D(d.transform.basis.orthonormalized(), at.origin) if d.node is RigidBody3D else at)
	if d.node is Pet: d.node.home(at.origin, yaw); d.node.follow(true)


func _commit() -> void:
	site = h.global_position; var list := deep.friends(h); var held := h.tongue.holding(); h.tongue.let_go()
	if held is Prop and not list.has(held): list.append(held)
	_taken = { "player": _snapshot(h), "prop": null, "friends": _snapshot_all(list), "at": h.global_position, "safe": Transform3D(Basis(), h.global_position), "first": _swallowed == 0 }
	_ghost(h, false); for n: Node3D in list: _ghost(n, true)
	committed.emit(h); _set_phase(&"rise"); if not is_showing(): return		# somebody listening has already called it off
	_show = HuntShow.new(); _show.begin(self, _taken, _swallowed > 0 and quick_repeats)


## The body goes where the show wants it, and the arms and legs follow as they please.
func carry(to: Transform3D) -> void: h.velocity = ((to.origin - h.global_position) / _dt).limit_length(16.0); h.global_position = to.origin; h.tumble = to.basis.orthonormalized()


func quiet_water(at: Vector3) -> void:
	fx.dome(at, 0.0, 8.0); fx.collar(3.7, 1.5, 0.0); for k: String in ["shape", "glow", "boil", "noose"]: _fade_out(k)
	for k: String in ["bubbles", "drips", "trail"]: fx.stream(k, at, 1.0, 0.0)


## Swallowed. From here on it is an ordinary game again, only somewhere else.
func arrive() -> void:
	var t := _taken; _taken = {}; _show.drop(); _show = null; _swallowed += 1; since = 0.0; _set_dread(0.0); _set_phase(INSIDE); deep.belly.take_in(self, t)


## Without being swallowed: a second player who joins in while the first is in there.
func drop_in() -> void: site = deep.hunt(deep.main.human).site; since = 0.0; _set_phase(INSIDE); deep.belly.take_in(self, { "player": _snapshot(h), "friends": [] })


## Out again. Everything that came along comes along.
func spit() -> void:
	if not inside(): return
	var landing := deep.landing(h); var list := deep.belly.let_out(self)
	if landing.has("drains"): _set_phase(&"rest"); _rest_now(); deep.down_the_drain(self, list); return
	_taken = { "player": _snapshot(h), "prop": null, "friends": _snapshot_all(list), "at": site, "safe": landing.at, "first": _swallowed == 1 }
	_ghost(h, false); for n: Node3D in list: _ghost(n, true); n.visible = false
	for d: Dictionary in _taken.friends: d.visible = true
	h.visible = false; _show = HuntShow.new(); _show.begin_shore(self, _taken, _swallowed > 1 and quick_repeats, landing); _set_phase(&"dark")


## Put down on a ship that is under way, one is as fast as she is from the first moment, and not twice as fast.
func _along_with(who: Human, deck: Deck) -> void: var v := deck.going(who.global_position); who.aboard = deck; who.velocity = Vector3(v.x, 0.0, v.z); who._deck = who.velocity


func _rest_now() -> void: _cooldown = cooldown_seconds; _needs_shore = must_touch_shore; _shore_time = 0.0; _settle = 0.0; _blockers = ["cooldown"]; _set_dread(0.0)


## The one place where everything is returned, whatever happened before.
func _give_back(outcome: StringName, reason: StringName = &"") -> void:
	if _taken.is_empty(): return
	var t := _taken; _taken = {}; var safe: Transform3D = t.safe; var early := outcome == &"aborted" and reason != &"timeout"; var deck: Deck = _show.carrier if _show else null; var n := 0
	if early or (_show and _show.stage == &"sea"): var l := deep.landing(h); safe = l.at; deck = l.get("deck")
	elif is_instance_valid(deck): safe.origin = deck.global_transform * _show.place
	_unghost(t.player, safe); if not is_instance_valid(deck): deck = null
	if deck: _along_with(h, deck)
	for f: Dictionary in t.friends: _unghost(f, Transform3D(safe.basis, _beside(safe, n))); n += 1; if deck and f.node is RigidBody3D: f.node.linear_velocity = deck.going(f.node.global_position)
	if _show and not _show.hand_over(outcome == &"washed_ashore"): _show = null
	_rest_now(); if outcome != &"washed_ashore": _end_quietly()
	_set_phase(&"rest"); washed_ashore.emit(h, safe); finished.emit({ "outcome": outcome, "reason": reason, "first_time": t.first, "count": _swallowed, "at": safe })


## The other one has gone down into the drains, and nothing is drawn up here any more: on with it, to where something is.
func below() -> void:
	if _show == null: return
	if _show.stage == &"sea": skip(); return
	var t := _taken; _taken = {}; _show.drop(); _show = null; _end_quietly(); if t.is_empty(): return
	var list := []; _unghost(t.player, Transform3D(Basis(), h.global_position)); for f: Dictionary in t.friends: _unghost(f, Transform3D(Basis(), h.global_position)); list.append(f.node)
	_rest_now(); _set_phase(&"rest"); deep.down_the_drain(self, list)


## Called off without a word, because the player is needed somewhere else: the menu's way home, the drains, or one player less.
func quit() -> void:
	if inside(): _set_phase(&"rest"); var list := deep.belly.let_out(self); deep.send_home(h, list); _rest_now()
	elif is_showing():
		var t := _taken; _taken = {}; if _show: _show.drop(); _show = null
		var l := deep.landing(h); var at: Vector3 = l.at.origin; _unghost(t.player, Transform3D(Basis(Vector3.UP, h.heading), at)); if l.has("deck"): _along_with(h, l.deck)
		for f: Dictionary in t.friends: _unghost(f, Transform3D(Basis(), at))
		deep.send_home(h, t.friends.map(func(d: Dictionary) -> Node3D: return d.node)); _rest_now(); _set_phase(&"rest")
	elif _in_omen(): _end_omen(&"host")
	h.camera.cut(); deep.main.ui.no_curtain(h.player); _end_quietly()
