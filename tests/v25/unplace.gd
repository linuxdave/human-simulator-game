extends "res://tests/run_tests.gd"
## The Unplace, played: in through the door in the woods, all five jobs with tongue and hands, two players in two places, and out again.
##   Godot --headless --fixed-fps 60 --path . res://tests/v25/unplace.tscn -- --test-save [--only door,jobs,tuesdays,moon,sky,ride,pets,join,kept]
## They do not depend on each other and can run side by side, each with a HOME of its own.

var u: Unplace:
	get: return main.unplace
var guest: Human:
	get: return main.duo.guest
func there(p: Vector3) -> Vector3: return Unplace.AT + p
func here(x: Human) -> Vector3: return x.global_position - Unplace.AT
func on_land(x: float, z: float, up := 0.10) -> Vector3: return there(u.scenery.land.at(x, z, up))
func still(x: Human) -> void: x.puppet = { "move": Vector3.ZERO }
## Everything about one player's picture that is different in there.
func sees_inside(x: Human) -> bool: var c := x.camera.cam; return c.environment == u.env and c.cull_mask & Unplace.OWN != 0 and c.cull_mask & Unplace.DAY == 0 and c.far == Unplace.FAR
func sees_bay(x: Human) -> bool: var c := x.camera.cam; return c.environment == null and c.cull_mask & Unplace.OWN == 0 and c.cull_mask & Unplace.DAY != 0 and c.far == 3000.0 and c.attributes.auto_exposure_enabled
## Walks one of them straight through a door that has been opened by hand. True when they have come out somewhere else.
func through(x: Human, d: UnDoor) -> bool:
	var z := d.global_basis.z; x.put(d.global_position + z * 2.0 + Vector3.UP * 0.15, atan2(-z.x, -z.z)); still(x); await ticks(30); x.puppet["use"] = 2; await ticks(3); x.puppet["use"] = 0
	if d.want < 0.5: main.use(x)
	await ticks(130); x.puppet = { "move": -z }; var from := x.global_position
	for i in 700: await ticks(1); if x.global_position.distance_to(from) > 12.0: break
	still(x); await ticks(40); return x.global_position.distance_to(d.twin.global_position) < 4.0
## The tongue goes out to a place until something has happened, a few times if need be. As anybody would, they wait until it is in sight.
func lick(x: Human, what: Callable, done: Callable, tries := 6, patience := 60) -> bool:
	for i in tries:
		for k in patience: x.puppet = { "aim": what.call(), "move": Vector3.ZERO }; await ticks(1); var g: Dictionary = x.tongue.aim(); if k > 8 and g.get("kind") == "thing" and (g.point as Vector3).distance_to(what.call()) < 0.4: break
		for k in 90:
			x.puppet = { "aim": what.call(), "move": Vector3.ZERO, "tongue": 2 if k < 3 else 0 }; await ticks(1); if done.call(): x.tongue.let_go(); still(x); return true
	still(x); return done.call()
## Every place on the open ground, a metre apart, from where a tongue gets there. The nearest come first.
func seen_from(p: Vector3) -> Array:
	var space := main.get_world_3d().direct_space_state; var all := []
	for i in range(-11, 12): for k in range(-11, 12):
		var x := p.x - Unplace.AT.x + i; var z := p.z - Unplace.AT.z + k; if u.scenery.land.normal(x, z).y < 0.78: continue
		var g := on_land(x, z, 0.0); var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3.UP * 1.9, g + Vector3.DOWN * 0.5, 1)); if top.is_empty() or absf(top.position.y - g.y) > 0.3: continue
		var mouth := g + Vector3.UP * 1.45; if mouth.distance_to(p) < 11.0 and space.intersect_ray(PhysicsRayQueryParameters3D.create(mouth, p, 1)).is_empty(): all.append(g)
	all.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(p) < b.distance_squared_to(p)); return all
## Some places from where a tongue gets there: one can stand on them, they are not too far, and nothing is between. The flattest come first. on_ground: only what one can simply walk to.
func spots_for(p: Vector3, own: Array = [], on_ground := false) -> Array:
	var space := main.get_world_3d().direct_space_state; var all := []
	for r: float in [3.0, 4.5, 6.0, 7.5, 9.0, 10.5]:
		for i in 24:
			var a := TAU * i / 24.0; var q := p + Vector3(cos(a) * r, 0, sin(a) * r); var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 6.0, q + Vector3.DOWN * 16.0, 1)); if hit.is_empty() or hit.normal.y < 0.80 or on_ground and absf(hit.position.y - Unplace.AT.y - u.scenery.land.height(q.x - Unplace.AT.x, q.z - Unplace.AT.z)) > 0.3: continue
			var mouth: Vector3 = hit.position + Vector3.UP * 1.45; if mouth.distance_to(p) > 11.0: continue
			var see := PhysicsRayQueryParameters3D.create(mouth, p, 1); see.exclude = own; if space.intersect_ray(see).is_empty(): all.append([hit.normal.y - 0.01 * r, hit.position])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); return all.map(func(a: Array) -> Vector3: return a[1]).slice(0, 40)
## From one of them after the other, until it works. -> from where it did
func get_it(x: Human, spots: Array, what: Callable, done: Callable) -> Vector3:
	for i in range(0, mini(spots.size(), 40), 5):
		x.put(spots[i] + Vector3.UP * 0.1); still(x); await ticks(40); if await lick(x, what, done, 2): return spots[i] - Unplace.AT
	return Vector3.INF


func test_unplace_door() -> void:
	var door := u.woods.door; await put(-131.5, 12.0, -90.0); ok(not u.place.visible and sees_bay(h), "nobody is in there"); main.duo.start(); await ticks(20); ok(sees_bay(guest), "the other one sees the bay as well"); guest.put(main._on_ground(Main.START_AT.x, Main.START_AT.z)); still(guest); main.duo.stay = true; await ticks(10)
	ok(await through(h, door), "through the door in the woods (now at %s)" % str(here(h))); ok(u.inside(h) and sees_inside(h) and h.is_on_floor(), "inside, with its own air and light, and on the ground"); ok(not u.inside(guest) and sees_bay(guest), "the other one is still in the bay and sees nothing of it")
	ok(Save.state.areas.has("unplace"), "it is on the list of what one has seen"); await ticks(720); var at: Array = Save.state.at; ok(Vector3(at[0], at[1], at[2]).distance_to(u.woods.doorstep()) < 0.5, "the game remembers the door, not the inside (%s)" % str(at)); ok(not u.inside(guest) and u.inside(h), "nobody has been fetched")
	ok(await through(guest, door), "the second one follows"); ok(sees_inside(guest) and sees_inside(h), "both see it"); ok(await through(h, u.life.doors.foyer), "the first one goes back (%s)" % str(h.global_position)); ok(sees_bay(h) and sees_inside(guest) and u.place.visible, "and leaves the other one's surroundings alone"); ok(h.global_position.distance_to(door.global_position) < 4.0, "beside the door in the woods")
	guest.rescue(); await ticks(30); ok(u.inside(guest), "a rescue in there stays in there"); main.duo.home(1); await ticks(30); ok(sees_bay(guest) and not u.place.visible and u._lit.is_empty(), "sent home from inside: everything is as before"); main.duo.stop(); await ticks(5)


func test_unplace_every_door() -> void:
	h.put(on_land(0, 140)); still(h); await ticks(20); var n := 0
	for id: String in ["wings", "sky", "herd", "tea", "choir", "bed"]: var d: UnDoor = u.life.doors[id]; if ok(await through(h, d), "%s leads to %s (at %s)" % [id, d.twin.id, str(here(h))]): n += 1; ok(u.inside(h) and h.is_on_floor(), "%s: one stands on something behind it" % id)
	for id: String in ["sky_out", "tea_out"]: h.put(on_land(0, 140)); await ticks(5); ok(await through(h, u.life.doors[id]) and not u.inside(h) and sees_bay(h), "%s leads to the woods" % id); n += 1
	note("%d doors" % n)


func test_unplace_jobs() -> void:
	main.duo.start(); await ticks(10); h.put(on_land(96, -6)); await ticks(20); ok(Save.state.items.size() < 20, "a new game")
	# five mouths, licked awake from where one can stand
	for m: UnChoir.UnMouth in u.life.choir.mouths:
		var from := await get_it(h, spots_for(m.lick_point(Vector3.ZERO), [m.get_rid()], true), func() -> Vector3: return m.lick_point(Vector3.ZERO), func() -> bool: return m.awake); ok(from.is_finite(), m.d_name() + " can be woken from the ground")
	ok(UnStory.done(UnStory.CUE) and Save.has("hat_horn") and Save.state.home.given.has("un_cue"), "the Cue: a hat, and a bell on the lawn at home")
	# three calves: one is walked all the way, by the second player, who gets the hat for it
	var strays: Array = u.life.get_node("Herd").chairs.filter(func(c: UnChair) -> bool: return c.stray != ""); ok(strays.size() == 3, "three of them are missing")
	for c: UnChair in strays:
		var who: Human = guest if c.title == "Toffee" else h; var other := h if who == guest else guest; other.put(on_land(0, 140)); still(other); who.put(c.global_position + Vector3(1.0, 0.4, 0)); still(who); await ticks(30); ok(c.can_use(who), "one can call " + c.title); c.use(who); await ticks(20); ok(c.state == Beast.FOLLOW, c.title + " comes along")
		var home := there(UnHerd.HOME); var left := 60.0; var slow := 0; var side := 0.0
		if c.title != "Toffee": who.put(on_land(-84.0, 16.0)); c.global_position = on_land(-81.0, 18.0, 0.3)		# the way itself is walked once
		while c.stray != "" and left > 0.0:
			var d := home - who.global_position; d.y = 0.0; var gap := who.global_position.distance_to(c.global_position); slow = slow + 1 if gap < 6.0 and Vector2(who.velocity.x, who.velocity.z).length() < 0.8 else 0; if slow > 6: slow = 0; side = 1.4 if side <= 0.0 else -1.4
			side = move_toward(side, 0.0, 0.05); who.puppet = { "move": (d.normalized().rotated(Vector3.UP, side) if gap < 6.0 else Vector3.ZERO) if d.length() > 2.0 else Vector3.ZERO }; await ticks(6); left -= 0.05
		still(who); ok(c.stray == "", "%s is home (%.0f s left, %.0f m away)" % [c.title, left, (c.global_position - home).length()])
	ok(UnStory.done(UnStory.CALVES) and Save.has("hat_stool") and Save.state.home.given.has("un_calves"), "the calves: a hat, and a stool on the lawn"); main.duo.stop()
	# three lumps of sugar, out of the air
	h.put(there(UnScenery.TABLE + Vector3(2.0, 5.0, 8.0))); still(h); await ticks(180); ok(h.is_on_floor(), "one can stand on the table"); await ticks(400); ok(UnStory.count(UnStory.TEA) == 0, "none of them goes into the tea by itself")
	for i in 3: var s: Node3D = u.life.get_node("Aunts/Lump%d" % i); ok(s.visible and await lick(h, func() -> Vector3: return s.global_position, func() -> bool: return s.state != 0, 4, 2400), "lump %d is caught" % i); await ticks(200)
	ok(UnStory.done(UnStory.TEA) and Save.has("hat_cosy") and Save.state.home.given.has("un_tea"), "the tea: a hat, and a pot on the lawn"); ok(UnStory.ready(), "everything is ready for the opening")


func test_unplace_tuesdays() -> void:
	var jars := {}; for q: Node in u.life.find_children("Tuesday_*", "Area3D", true, false): jars[q.id] = q
	h.put(on_land(0, 140)); still(h); await ticks(30); ok(jars.size() == 6, "six of them stand about (%s)" % str(jars.keys())); var glad := u.life.choir.mouths[4]
	for id: String in ["sky", "head", "shell", "tea", "bed"]:
		var j: UnDay = jars[id]; var p := j.lick_point(Vector3.ZERO); h.put(p + Vector3.UP * 4.0); await ticks(8); var spots := seen_from(p) if id in ["head", "shell", "bed"] else spots_for(p); if id in ["head", "shell", "bed"]: ok(spots.size() > 30, "the one in %s can be seen from the ground, from %d places" % [id, spots.size()])
		var jar := j.get_instance_id(); var from := await get_it(h, spots, func() -> Vector3: return (instance_from_id(jar) as UnDay).lick_point(Vector3.ZERO) if is_instance_id_valid(jar) else h.mouth(), func() -> bool: return UnStory.has(UnStory.DAYS, id)); ok(from.is_finite(), "one can get the one in " + id); note("%s from %s" % [id, str(from.snappedf(0.1))])
	h.put((spots_for(glad.lick_point(Vector3.ZERO), [glad.get_rid()], true)[0] as Vector3) + Vector3.UP * 0.1); still(h); await ticks(20); ok(glad.can_use(h), "one can ask Gladys"); glad.awake = true; glad.use(h); await ticks(400); var j: UnDay = jars["choir"]; ok(is_instance_valid(j) and j.monitoring, "she has let go of it")
	if is_instance_valid(j): h.put(j.global_position + Vector3(0.2, 0.4, 0.2)); still(h); await ticks(40)
	ok(UnStory.has(UnStory.DAYS, "choir"), "and one can have it"); var queue: UnQueue = u.life.get_node("Queue"); h.put(there(queue.spot(5.0)) + Vector3.UP * 0.1); still(h); await ticks(2400); ok(UnStory.has(UnStory.DAYS, "queue"), "whoever queues gets one"); ok(UnStory.done(UnStory.DAYS) and Save.has("hat_tuesday") and Save.state.home.given.has("un_tuesdays"), "a whole week: a hat, and a jar on the lawn (%s)" % str(UnStory.kept().un_tuesdays))


func test_unplace_moon() -> void:
	var m := u.life.moon; h.put(on_land(-19.6, 25.6)); still(h); await ticks(30); var rope: Node = m.rope.get_node("Pull"); ok(rope.can_use(h), "the rope can be reached"); rope.use(h); await ticks(200); ok(m.to == 0.0 and UnStory.count(UnStory.OPENING) == 0, "nothing happens before everything is ready")
	for q: Array in [["un_cue", ["doh", "ray", "me", "far", "gladys"]], ["un_calves", ["pip", "button", "toffee"]], ["un_tea", ["lump0", "lump1", "lump2"]]]: for w: String in q[1]: UnStory.add(q[0], w, h)
	for i in 3: rope.use(h); await ticks(240)
	ok(m.to == 1.0 and UnStory.done(UnStory.OPENING) and Save.has("hat_moon") and Save.state.home.given.has("un_opening"), "three pulls: it gets up; a hat, and a moon on the lawn"); var most := 0.0; var was: float = u.scenery.sun.light_energy
	for i in 3400: await ticks(1); most = maxf(most, absf(u.scenery.sun.light_energy - was)); was = u.scenery.sun.light_energy
	ok(m.high == 1.0 and is_equal_approx(u.scenery.dusk, 1.0), "it is up, and it is evening"); ok(most < 0.004, "it gets dark very slowly (%.4f at most in a hundredth of a second)" % most)
	# and it goes to bed again, while somebody stands in the bed
	h.put(there(Vector3(1.0, 9.0, 2.0))); still(h); await ticks(200); var low := here(h).y; m.pull(h); var under := 0
	for i in 3400: await ticks(1); var p := here(h); if p.y < 0.5: under += 1
	ok(m.high == 0.0 and u.scenery.dusk < 0.001, "it is in bed again, and it is afternoon"); ok(under == 0 and here(h).y > low + 2.0 and h.is_on_floor(), "whoever stood in the bed stands on the blanket now (%.1f, then %.1f)" % [low, here(h).y])


func test_unplace_sky() -> void:
	for a: float in [90.0, 200.0, 300.0]:
		var d := Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))); h.put(on_land(d.x * 208.0, d.y * 208.0)); still(h); await ticks(20); h.puppet = { "move": Vector3(d.x, 0, d.y), "run": 1 }; await ticks(500); var p := here(h); ok(Vector2(p.x, p.z).length() < 215.6, "nobody gets through the sky at %d degrees (%.1f m)" % [int(a), Vector2(p.x, p.z).length()])
	var s := Vector2(cos(UnBehind.SLIT), sin(UnBehind.SLIT)); h.put(on_land(s.x * 207.0, s.y * 207.0)); still(h); await ticks(20); h.puppet = { "move": Vector3(s.x, 0, s.y) }; await ticks(600); still(h); var b := here(h); ok(Vector2(b.x, b.z).length() > 221.0 and h.is_on_floor(), "but through the slit one does, and stands behind it (%.1f m, %.1f high)" % [Vector2(b.x, b.z).length(), b.y])
	h.put(on_land(30, 30)); still(h); await ticks(120); h.global_position = there(Vector3(30, -52, 30)); await ticks(200); ok(u.inside(h) and here(h).y > -16.0, "whoever falls out of it is put back in it (%s)" % str(here(h))); h.put(on_land(0, -100, 2.0)); still(h); await ticks(300); ok(h.state == Human.SWIM, "one swims in the milk (state %d at %.2f)" % [h.state, here(h).y])


func test_unplace_ride() -> void:
	h.put(on_land(-98, 0)); still(h); await ticks(20); var c: UnChair = null; for q: UnChair in u.life.get_node("Herd").chairs: if q.title == "Marjorie": c = q
	h.put(c.global_position + Vector3(0.9, 0.3, 0.9)); await ticks(10); ok(c.can_use(h), "one can sit on her"); c.use(h); await ticks(20); ok(h.state == Human.MOUNT and h.mount == c, "and is carried"); var from := c.global_position; h.puppet = { "move": Vector3(0.6, 0, 0.8) }; await ticks(480); ok(c.global_position.distance_to(from) > 8.0, "at a walk that a wardrobe would envy (%.1f m)" % c.global_position.distance_to(from)); still(h); h.puppet["use"] = 2; await ticks(3)
	if h.mount: main.use(h)
	await ticks(60); ok(h.mount == null and h.is_on_floor(), "and gets up again")


func test_unplace_pets() -> void:
	var id: String = main.pets.keys()[0]; if not Save.state.pets.has(id): Save.state.pets.append(id)
	await put(-131.5, 12.0, -90.0); main.company(id, true); await ticks(60); var p: Pet = main.pets[id]; ok(p.global_position.distance_to(h.global_position) < 12.0, "%s is here" % id); ok(await through(h, u.woods.door), "in"); await ticks(240); ok(Unplace.holds(p.global_position) and p.global_position.distance_to(h.global_position) < 26.0, "%s has come along (%.1f m)" % [id, p.global_position.distance_to(h.global_position)])
	ok(p.find_children("*", "GeometryInstance3D", true, false).all(func(g: GeometryInstance3D) -> bool: return g.layers == Unplace.OWN), "and stands in the light of that place"); ok(await through(h, u.life.doors.foyer), "out"); await ticks(240); ok(not Unplace.holds(p.global_position) and p.global_position.distance_to(h.global_position) < 26.0, "%s is out again as well" % id); ok(u._lit.is_empty() and p.find_children("*", "GeometryInstance3D", true, false).all(func(g: GeometryInstance3D) -> bool: return g.layers & Unplace.OWN == 0), "in the light of the bay"); main.company(id, false)


func test_unplace_join() -> void:
	h.put(on_land(-4, 100)); still(h); await ticks(20); main.duo.start(); await ticks(30); ok(u.inside(guest) and sees_inside(guest) and guest.global_position.distance_to(h.global_position) < 3.0, "whoever joins in is beside the other one, inside"); main.duo.stop(); await ticks(10); ok(u.place.visible and sees_inside(h), "one leaves the game: the other one notices nothing")
	main.duo.start(); await ticks(10); ok(sees_inside(guest), "and may come back"); main.duo.home(0); await ticks(30); ok(sees_bay(h) and sees_inside(guest) and u.place.visible, "the first one goes home by the menu"); main.duo.stop(); await ticks(10); ok(not u.place.visible and u._in.is_empty(), "and when the second one leaves the game, nobody is in there"); main.duo.start(); await ticks(20); ok(sees_bay(guest) and not u.inside(guest), "next time they begin beside the first one"); main.duo.stop()


func test_unplace_kept() -> void:
	Save.state.unplace = { "met": ["usher"], "un_cue": ["doh", "ray", "doh", 5, "a name that is far too long to be one of ours"], "un_tea": "no", "un_opening": [], "up": true, "nonsense": 3 }; var c := UnStory.clean(Save.state.unplace); ok(c.un_cue == ["doh", "ray"] and c.un_tea == [] and c.met == ["usher"] and c.up == false and not c.has("nonsense"), "only what makes sense is kept (%s)" % str(c))
	Save.state.unplace = c; Save.touch(); await ticks(240); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://test-saves/game.json")); ok(d.get("unplace", {}).get("un_cue", []) == ["doh", "ray"], "it is in the file"); var back := Save.clean(d); ok(back.unplace.un_cue == ["doh", "ray"], "and comes out of it again"); d.erase("unplace"); ok(Save._whole(d) and UnStory.clean(Save.clean(d).get("unplace")) == UnStory.fresh(), "a save from before this place is whole, and begins in there from the beginning")
	Save.state.unplace = UnStory.fresh()


## With what people really have in their hands: the first one has the keyboard, the second one a gamepad. No strings attached.
func stick(axis: JoyAxis, v: float, d: int) -> void: var e := InputEventJoypadMotion.new(); e.axis = axis; e.axis_value = v; e.device = d; Input.parse_input_event(e); Input.flush_buffered_events()
func button(b: JoyButton, on: bool, d: int) -> void: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = on; e.device = d; Input.parse_input_event(e); Input.flush_buffered_events()
func key(k: Key, on: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
func test_unplace_hands() -> void:
	Controls.pretend.assign([0, 1]); main.duo.start(); await ticks(20); ok(Controls.hands[1].pad == 1, "the second one has a gamepad"); var door := u.woods.door; var z := door.global_basis.z; var way := atan2(-z.x, -z.z)
	h.put(door.global_position + z * 4.4 + Vector3.UP * 0.3, way); guest.put(door.global_position + z * 2.0 + Vector3.UP * 0.15, way)
	for x: Human in [h, guest]: x.puppet = {}; x.camera.yaw = way + PI
	await ticks(90); button(JOY_BUTTON_X, true, 1); await ticks(6); button(JOY_BUTTON_X, false, 1); await ticks(130); ok(door.want > 0.5, "X opens it"); stick(JOY_AXIS_LEFT_Y, -1.0, 1); var left := 700
	while left > 0 and not u.inside(guest): left -= 1; await ticks(1)
	stick(JOY_AXIS_LEFT_Y, 0.0, 1); await ticks(120); ok(u.inside(guest) and sees_inside(guest) and not u.inside(h) and sees_bay(h), "the stick takes them through it, and nobody else"); var was := guest.global_position; stick(JOY_AXIS_LEFT_Y, -1.0, 1); await ticks(120); stick(JOY_AXIS_LEFT_Y, 0.0, 1); ok(guest.global_position.distance_to(was) > 2.0, "and takes them on in there")
	key(KEY_E, true); await ticks(6); key(KEY_E, false); await ticks(130); if door.want < 0.5: key(KEY_W, true); await ticks(50); key(KEY_W, false); key(KEY_E, true); await ticks(6); key(KEY_E, false); await ticks(130)
	key(KEY_W, true); left = 900
	while left > 0 and not u.inside(h): left -= 1; await ticks(1)
	key(KEY_W, false); await ticks(120); ok(u.inside(h) and sees_inside(h) and sees_inside(guest), "E and W do the same for the first one")
	button(JOY_BUTTON_A, true, 1); await ticks(12); ok(not guest.is_on_floor() and h.is_on_floor(), "A jumps, and only the one who pressed it"); button(JOY_BUTTON_A, false, 1); await ticks(120); stick(JOY_AXIS_TRIGGER_LEFT, 1.0, 1); await ticks(8); ok(guest.tongue.state != 0 and h.tongue.state == 0, "the trigger sticks the tongue out, and only theirs"); stick(JOY_AXIS_TRIGGER_LEFT, 0.0, 1); await ticks(60)
	Controls.pretend.clear(); main.duo.stop(); await ticks(5); ok(u.inside(h) and sees_inside(h), "one goes, one stays"); main.duo.home(0); await ticks(30); ok(sees_bay(h) and not u.place.visible, "and goes home by the menu")
