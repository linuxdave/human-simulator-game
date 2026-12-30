class_name Duo extends CanvasLayer
## Two people at one screen: a second Human with a camera of its own, and the picture cut in two.
## The game belongs to the first one. The second is a guest, who can do nearly everything, and who is fetched when left behind.

const LEASH := 75.0				# metres
var main: Main
var guest: Human
var rig: CameraRig
var row: HBoxContainer
var views: Array[SubViewport] = []
var eyes: Array[Camera3D] = []
var _kept: Human				# once made, the second Human is kept for next time: a goat may still be thinking of it
var _late := 0.0
var apart := false				# one of them has just been brought back by something large: nobody is fetched until they have met again
var stay := false				# one of them has gone home and the other has not: nobody is fetched until they have met again
var shown := -1					# who has the whole picture for a moment, or nobody
var _sore := 0.0


func setup(m: Main) -> void: main = m; layer = 0; process_priority = 200; process_physics_priority = 200; Bus.hands_changed.connect(func() -> void: if on(): main.ui.toast2(Controls.how(1), 14.0))


func on() -> bool: return guest != null
func human(who: int) -> Human: return main.human if who == 0 else guest
func camera(who: int) -> CameraRig: return main.camera if who == 0 else rig


func start() -> void:
	if guest or main.human == null: return
	Controls.share(true)
	if _kept == null:
		rig = CameraRig.new(); rig.name = "Camera2"; rig.second = true; main.add_child(rig); Unplace.blind(rig); guest = Human.new(); guest.name = "Guest"; guest.player = 1; guest.world = main.world; guest.camera = rig; main.add_child(guest); rig.target = guest; _kept = guest
	else:
		guest = _kept; rig = _kept.camera; Human.all.append(guest); guest.visible = true; guest.collision_layer = 2 | 8; for n: Node in [guest, rig]: n.process_mode = Node.PROCESS_MODE_INHERIT
	guest.asleep = main.human.asleep; guest.puppet = {}; stay = false
	beside(); if DisplayServer.get_name() != "headless": _cut()
	Fx.confetti(main.world, guest.global_position + Vector3.UP * 1.6); Bus.pair_changed.emit(true); Bus.toast.emit("Two of them. Now nobody is safe.", ""); Quality.pair(true)


func stop() -> void:
	if guest == null: return
	if main.giants: main.giants.unbind_player(guest)
	main.deep.leave(guest); guest.put(guest.global_position, guest.heading)		# off whatever it is sitting on
	for p: Pet in main.pets.values(): p.human = main.human
	Human.all.erase(guest); guest.visible = false; guest.collision_layer = 0; guest.asleep = true; for n: Node in [guest, rig]: n.process_mode = Node.PROCESS_MODE_DISABLED
	guest = null; rig = null; apart = false; _whole(); Controls.share(false); Bus.prompt2.emit(""); Bus.pair_changed.emit(false); Quality.pair(false)


## The gnome and the others follow the second one for a change, or come back.
func lend_pets() -> void:
	var to := guest if main.pet.human != guest else main.human; for p: Pet in main.pets.values(): p.human = to
	if Save.state.company.size(): Bus.toast.emit("%s would like a change." % Data.pets[Save.state.company[0]].name, "pet")


## Home to the lawn: 0 for the first, 1 for the second, 2 for both. Whoever does not go stays where they are, and in whatever they sit in.
func home(who: int) -> void:
	var at := main._on_ground(Main.START_AT.x, Main.START_AT.z); var turn := deg_to_rad(222.0); if who != 1: main.human.put(at, turn)
	if guest == null: return
	if who != 0: guest.put(at + Basis(Vector3.UP, turn) * Vector3(0.95, 0.12, -0.35), turn)
	stay = who < 2; _late = 0.0


## Puts the guest next to the first Human, wherever that is.
func beside() -> void:
	var h := main.human; if main.deep.away(h): main.deep.join(guest, h); _late = 0.0; return
	if main.deep.away(guest): return
	if h.helicopter:
		guest.put(h.helicopter.last_safe + Vector3.UP*0.6,h.heading); _late=0.0; return
	if h.city_lift: h.city_lift.ride_along(guest); _late = 0.0; return
	if h.city_car and h.city_car.ride_along(guest): _late = 0.0; return
	if h.state == Human.SLIDE: (main.landfill.flume if h.slide is DumpFlume else main.drains).slide_too(guest); return
	var at := _free(h)
	if h.state == Human.RIDE: at = h.global_position + Vector3.UP * 0.2
	if h.out(): at = (h.flight.under if is_instance_valid(h.flight) and h.flight.under.y > h.global_position.y - 15.0 else h.last_safe) + Vector3.UP * 0.12		# (crash) they fly through the air just now: on the ground below them
	if h.state == Human.HELM and h.ship: at = h.ship.global_transform * (Ship._v(Ship.spec.helm) + Vector3(1.1, 0.12, 0.7))
	if _walled(h, at): at = h.global_position + Vector3.UP * 0.12
	guest.put(at, h.heading); guest.aboard = h.aboard; _late = 0.0
## Room for somebody next to them: to the right, or, where a wall or a café table is, to the left, behind or before; on the same level first, then up on a bench or down a step. If there is none, they come out of the same spot.
func _free(h: Human) -> Vector3:
	var side := Basis(Vector3.UP, h.heading); var firm := h.is_on_floor() or h.state == Human.SIT; var other := Vector3.INF
	for o: Vector3 in [Vector3(0.95, 0.12, -0.35), Vector3(-0.95, 0.12, -0.35), Vector3(0, 0.12, -1.1), Vector3(0, 0.12, 1.1), Vector3(0.75, 0.12, 0.75), Vector3(-0.75, 0.12, 0.75)]:
		var at := h.global_position + side * o; if _walled(h, at): continue
		if not firm: return at
		var q := h.way_out.stand(at); if not q.is_finite(): continue
		q.y += 0.1; if absf(q.y - at.y) < 0.3: return q
		if not other.is_finite(): other = q
	return other if other.is_finite() else h.global_position + Vector3.UP * 0.12
func _walled(h: Human, at: Vector3) -> bool: return not guest.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(h.global_position + Vector3.UP * 0.9, at + Vector3.UP * 0.9, 1, [h.get_rid(), guest.get_rid()])).is_empty()


func _physics_process(dt: float) -> void:
	if guest == null or main.human == null: return
	_sore = maxf(_sore - dt, 0.0); var h := main.human; var d := guest.global_position - h.global_position; var far := d.length()
	if apart and far < 55.0 or far > 2.0 * LEASH: apart = false
	if far < 55.0: stay = false
	var apart_city := MuseCityConfig.is_safe_land(h.global_position.x,h.global_position.z) or MuseCityConfig.is_safe_land(guest.global_position.x,guest.global_position.z)
	_late = _late + dt if far > LEASH and not h.asleep and not apart and not stay and not apart_city and not main.unplace.inside(h) and not main.unplace.inside(guest) and guest.city_car == null and h.helicopter == null and guest.helicopter == null and not h.out() and not guest.out() and not Human.all.any(main.deep.hunted) and (main.giants == null or not main.giants.protect_duo()) else 0.0
	if _late > 1.2: beside(); Fx.dust(main.world, guest.global_position + Vector3.UP * 0.4); Bus.toast.emit("Wait for me!", ""); return
	if far < 1.3 and absf(d.y) < 1.2: _bump(h, guest, d, dt)


## Two Humans cannot stand in the same place. They can fall over each other.
func _bump(a: Human, b: Human, d: Vector3, dt: float) -> void:
	d.y = 0.0; var gap := d.length(); var way := d / gap if gap > 0.02 else a.facing()
	for p: Array in [[a, b, way], [b, a, -way]]:
		var hits: Human = p[0]; var hit: Human = p[1]; var to: Vector3 = p[2]; var v := hits.velocity; v.y = 0.0
		if _sore > 0.0 or hit.state != Human.WALK: continue
		if (hits.state == Human.FLOP or hits.out()) and v.dot(to) > 3.0 and gap < 1.0: _sore = 1.0; hit.flung(to * 4.3 + Vector3.UP * 4.3); hit.state = Human.FLOP; hit.flop_left = 0.9; hits.velocity = v * 0.12 + Vector3.UP * 2.6; Fx.dust(main.world, hit.global_position + Vector3.UP * 0.3); hit.camera.shake(0.5)
		elif hits.state == Human.WALK and v.dot(to) > 5.6 and gap < 0.62: _sore = 0.7; hit.flung(to * 4.6 + Vector3.UP * 2.6); hits.velocity *= 0.35; hits.rig.land(4.0); hit.camera.shake(0.25)
	if gap < 0.55 and a.state in [Human.WALK, Human.FLOP] and b.state in [Human.WALK, Human.FLOP]: var push := way * (0.55 - gap) * 0.5 * minf(dt * 12.0, 1.0); a.move_and_collide(-push); b.move_and_collide(push)


# ---- the picture -------------------------------------------------------------------------------------------------
func _cut() -> void:
	var root := get_viewport(); var black := ColorRect.new(); black.color = Color.BLACK; black.set_anchors_preset(Control.PRESET_FULL_RECT); black.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(black)
	row = HBoxContainer.new(); row.set_anchors_preset(Control.PRESET_FULL_RECT); row.add_theme_constant_override("separation", 4); row.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(row)
	for i in 2:
		var v := SubViewport.new(); v.gui_disable_input = true; v.handle_input_locally = false; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.positional_shadow_atlas_size = root.positional_shadow_atlas_size; v.positional_shadow_atlas_16_bits = root.positional_shadow_atlas_16_bits; for q in 4: v.set_positional_shadow_atlas_quadrant_subdiv(q, root.get_positional_shadow_atlas_quadrant_subdiv(q))
		add_child(v); var e := Camera3D.new(); e.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; v.add_child(e); e.current = true; views.append(v); eyes.append(e); RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
		var c := TextureRect.new(); c.texture = v.get_texture(); c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; c.stretch_mode = TextureRect.STRETCH_SCALE; c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(c)
	root.disable_3d = true; Quality.views.assign(views); _follow(); Quality.apply()


func _whole() -> void:
	for n in get_children(): n.queue_free()
	views.clear(); eyes.clear(); row = null; Quality.views.clear(); get_viewport().disable_3d = false; Quality.apply()


## For the wardrobe: one of the two gets the whole screen for a while. -1 for both.
func only(who: int) -> void:
	shown = who; if row: for i in 2: _half(i).visible = who < 0 or who == i; views[i].render_target_update_mode = SubViewport.UPDATE_ALWAYS if who < 0 or who == i else SubViewport.UPDATE_DISABLED


func _half(i: int) -> TextureRect: return row.get_child(i)
func _process(_dt: float) -> void: if row: _follow()
func _follow() -> void:
	var k := float(get_window().size.y) / maxf(get_viewport().get_visible_rect().size.y, 1.0); var both := _half(0).visible and _half(1).visible
	for i in 2:
		var c := camera(i).cam; var e := eyes[i]; e.global_transform = c.global_transform; e.near = c.near; e.far = c.far; e.attributes = c.attributes; e.environment = c.environment; e.cull_mask = c.cull_mask; e.h_offset = c.h_offset; e.v_offset = c.v_offset; e.fov = minf(c.fov * (1.12 if both else 1.0), 110.0)
		var px := Vector2i((_half(i).size * k).round()); if px.x > 8 and px.y > 8 and views[i].size != px: views[i].size = px; Quality._scale()


## A spot in the world, as a spot on the screen of one of the two. INF when it is behind them.
func on_screen(who: int, p: Vector3) -> Vector2:
	if row == null: return main.camera.cam.unproject_position(p) if not main.camera.cam.is_position_behind(p) else Vector2.INF
	var c := _half(who); if not c.visible or eyes[who].is_position_behind(p): return Vector2.INF
	return c.global_position + eyes[who].unproject_position(p) * c.size / Vector2(views[who].size)
