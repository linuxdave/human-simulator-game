extends "res://tests/run_tests.gd"
## Otto's six friends in their shops: that they stand there, and that what each of them does with you works from beginning to end. No picture is needed.
##   Godot --headless --fixed-fps 60 --path . res://tests/v26/shops.tscn -- --test-save [--only sour,hat]
const FRIENDS := { "otto": "sweets", "ciaran": "hats", "dax": "games", "roland": "barber", "turtle": "bakery", "ottobot": "robots" }


func fun() -> NibbleFun: return main.muse_city.fun
func room(id: String) -> NibbleShops.Room: return fun().shops.shop(FRIENDS[id])
func in_(r: NibbleShops.Room, x: float, z: float, y := 0.10) -> Vector3: return r.global_transform * Vector3(x, y, z)
func local(r: NibbleShops.Room, p: Vector3) -> Vector3: return r.global_transform.affine_inverse() * p
func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call(): return true
		await ticks(1)
	return f.call()
func go_in(r: NibbleShops.Room, who: Human, x := 0.0, z := 2.4) -> void:
	who.put(in_(r, x, maxf(z, 2.4)), r.global_rotation.y + PI); who.puppet = { "move": Vector3.ZERO }; await until(func() -> bool: return r.look != null, 900); who.put(in_(r, x, z), r.global_rotation.y + PI); await ticks(20)
func friends() -> FriendShops: return fun().friends
func role(id: String) -> FriendRole: return friends().roles[id]
func offered(who: Human) -> String: return String(main._offer(who)[1])
## With the stick, to a place in the room.
func step(who: Human, r: NibbleShops.Room, x: float, z: float, most := 300) -> bool:
	var there := await until(func() -> bool: var d := in_(r, x, z) - who.global_position; d.y = 0.0; who.puppet.move = d.normalized() * clampf(d.length() * 1.5, 0.25, 1.0) if d.length() > 0.12 else Vector3.ZERO; return d.length() < 0.16, most)
	who.puppet.move = Vector3.ZERO; await ticks(6); return there
## And the button.
func push(who: Human) -> void: main._find_use(); main.use(who); await ticks(4)
func two() -> Human:
	Controls.pretend = [0, 1]; if not main.duo.on(): main.duo.start()
	await ticks(10); main.duo.guest.puppet = { "move": Vector3.ZERO }; return main.duo.guest
func one() -> void:
	if main.duo.on(): main.duo.stop()
	Controls.pretend = []; await ticks(10)
## Before the friend, near enough to talk to them.
func meet(id: String, who: Human, aside := 0.0) -> NibbleShops.Room:
	var r := room(id); var s: Array = friends().facts[id].stand; await go_in(r, who, aside, 1.2); ok(await step(who, r, float(s[0]) * 0.6 + aside, float(s[1]) + 1.35), "%s: one gets to them, %s" % [id, local(r, who.global_position).snapped(Vector3.ONE * 0.1)]); return r


# ---- they are there ------------------------------------------------------------------------------------------------------
func test_there() -> void:
	ok(friends().keepers.size() == 6 and FriendRoster.all().keys().all(func(id: String) -> bool: return friends().keepers.has(id)), "all six of them")
	for id: String in FRIENDS:
		var k: FriendKeeper = friends().keepers[id]; ok(not k.visible and k.process_mode == Node.PROCESS_MODE_DISABLED or friends().rooms[id].look != null, "%s: asleep as long as nobody comes" % id); var r := room(id); await go_in(r, h, 0.0, -0.45); await ticks(110)
		ok(k.visible and r.holds(k.global_position) and FriendRoster.safe(k), "%s stands in the shop" % id); ok(k._say != null and k._said > 0.0, "%s says something" % id); ok(k._look.influence > 0.4, "%s looks at whoever comes" % id)
		var cam: Camera3D = h.camera.cam; var eye := k.global_position + Vector3.UP * k.tall * 0.87; main.camera.yaw = r.global_rotation.y; main.camera.pitch = -0.12; await ticks(50); var q := PhysicsRayQueryParameters3D.create(cam.global_position, eye, 1 | 2, [k.get_rid()]); var hit := k.get_world_3d().direct_space_state.intersect_ray(q); ok(cam.is_position_in_frustum(eye) and (hit.is_empty() or hit.position.distance_to(eye) < 0.4), "%s: one sees their face from the door%s" % [id, "" if hit.is_empty() else ", but for " + String(hit.collider.name)])
		var was := k.global_position; k.bowl(Vector3(9, 4, 9)); k.become("as_chicken"); ok(not k.licked(h), "%s lets go of the tongue" % id); await ticks(60); ok(k.global_position.distance_to(was) < 0.01 and not k.state in [Person.FLY, Person.RISE, Person.ANIMAL], "%s: nobody bowls them over or makes them a hen" % id)


# ---- the sour test -------------------------------------------------------------------------------------------------------
func test_sour() -> void:
	var o: RoleSour = role("otto"); var b := await two(); var r := await meet("otto", h, -0.35); b.put(in_(r, 0.95, -1.75), r.global_rotation.y + PI); await ticks(20)
	ok(offered(h).contains("sour drop") and offered(b).contains("sour drop"), "both are asked: '%s' '%s'" % [offered(h), offered(b)]); await push(h); await push(b)
	ok(await until(func() -> bool: return o.left[0][0] > 0.0 and o.left[1][0] > 0.0, 200), "both have one"); ok(o._hang[0] != null and o._hang[1] != null and h.tongue.mat.shader == RoleSour.LIME, "and a green tongue"); await ticks(60)
	await push(h); ok(await until(func() -> bool: return o.left[0][1] > 0.0, 240), "the red one"); await ticks(70); var top := -99.0; var floor_ := h.global_position.y; h.put(in_(r, 0.0, 4.0), r.global_rotation.y); await ticks(30); floor_ = h.global_position.y; h.puppet["jump"] = 2; for i in 100: await ticks(1); top = maxf(top, h.global_position.y - floor_)
	h.puppet["jump"] = 0; ok(top > 3.6, "jumps %.1f m" % top); await go_in(r, h, 0.0, -0.8); await step(h, r, 0.2, -1.9); await push(h); ok(await until(func() -> bool: return o.left[0][2] > 0.0, 240), "the blue one"); var hops := 0; var was := true; Sfx.heard["hiccup"] = 0
	for i in 700:
		await ticks(1); var on := h.is_on_floor(); hops += int(was and not on); was = on
	ok(hops >= 3 and int(Sfx.heard.get("hiccup", 0)) >= 3, "hiccups %d times" % hops); ok(o.brave[0] == 3 and o.brave[1] == 1 and o.best[0] == 3, "counted: %s" % str(o.brave)); await one(); ok(o._hang[1] == null and o.left[1].max() == 0.0, "nothing stays on whoever has left")
	for l: Array in o.left: for i in 3: l[i] = minf(l[i], 0.05)
	await ticks(20); ok(o._hang[0] == null and h.tongue.mat.shader == RoleSour.TONGUE and not o.going(), "and it ends"); ok(Save.state.friend_shops.otto.best[0] == 3 and friends().met.has("otto"), "kept in the save")


# ---- what is in the hat --------------------------------------------------------------------------------------------------
func trick(what: String, who: Human) -> void:
	var o: RoleHat = role("ciaran"); await until(func() -> bool: return o._left <= 0.0, 700); o.tricks = 0; o.bag.assign([what]); await push(who); await until(func() -> bool: return o.last == what and o._left < float(RoleHat.LASTS[what]), 200)
func test_hat() -> void:
	var o: RoleHat = role("ciaran"); var r := await meet("ciaran", h, 0.5); ok(offered(h).contains("in the hat") or offered(h).contains("Reach in"), "asked: '%s'" % offered(h)); Save.state.items.erase(RoleHat.KEEP); var was: String = Save.state.outfit.hat
	await trick("rabbit", h); await ticks(40); ok(float(r.m.up) > 0.6, "the rabbit looks out"); ok(offered(h) == "" or not offered(h).contains("hat"), "one trick at a time")
	await trick("doves", h); await ticks(60); ok(o._swarms.size() == 1, "doves"); ok(o._wing([0.0, 1.0, 2.3, 2.0, 8.0], 1.5, 2.6).z < -1.0 and o._wing([0.0, 1.0, 2.3, 2.0, 8.0], 3.6, 2.6).z > 2.0, "round the room and out of the door")
	var n := main.world.props.get_child_count(); await trick("three", h); await ticks(5); ok(main.world.props.get_child_count() == n + 3, "three things"); await trick("silk", h); await ticks(200); var near := 0; for g: Node3D in o._swarms[0].all: near += int(g.visible and Vector2(g.global_position.x - h.global_position.x, g.global_position.z - h.global_position.z).length() < 0.7)
	ok(near > 12, "%d handkerchiefs round and round" % near); await trick("soap", h); await ticks(190); var up := 0; for b: Dictionary in o._soap[0].all: up += int(b.on)
	var most := up; await step(h, r, 0.15, -1.45); await step(h, r, 1.3, -2.2); await step(h, r, 0.9, -1.5); var now_ := 0; for s: Dictionary in o._soap: for b: Dictionary in s.all: now_ += int(b.on)
	ok(most > 40 and now_ < most, "%d bubbles, and one can poke them: %d" % [most, now_]); var b := await two(); h.put(in_(r, -0.35, -1.45), r.global_rotation.y + PI); b.put(in_(r, 0.75, -1.4), r.global_rotation.y + PI); await ticks(20); Save.state.outfit.hat = ""; Save.state.outfit2.hat = ""; await trick("fish", b); ok(await until(func() -> bool: return h.rig.gape > 0.0 and b.rig.gape > 0.0, 120), "a fish for both")
	Save.state.outfit.hat = "hat_bun"; h.rig.dress(); await trick("own", b); ok(not h.rig.worn.has("hat"), "my hat is gone"); ok(await until(func() -> bool: return h.rig.worn.has("hat"), 300), "and there it is"); var pa := h.global_position; var pb := b.global_position; await trick("you", b); await ticks(3); ok(h.global_position.distance_to(pb) < 0.8 and b.global_position.distance_to(pa) < 0.8, "swapped"); await ticks(100); ok(h.state == Human.WALK and b.state == Human.WALK and r.holds(h.global_position) and r.holds(b.global_position), "both on their feet: %d at %s, %d at %s" % [h.state, local(r, h.global_position).snapped(Vector3.ONE * 0.1), b.state, local(r, b.global_position).snapped(Vector3.ONE * 0.1)])
	await one(); await step(h, r, 0.15, -1.5); await trick("you", h); await ticks(3); ok(h.global_position.y > r.global_position.y + 1.1, "out of the hat"); ok(await until(func() -> bool: return h.is_on_floor() and h.global_position.y < r.global_position.y + 0.4, 300), "and down again, %s" % local(r, h.global_position).snapped(Vector3.ONE * 0.1)); await step(h, r, 0.15, -1.5); await trick("hats", h); await trick("burp", h); await until(func() -> bool: return o._left <= 0.0, 700); o.tricks = 4; await push(h)
	ok(await until(func() -> bool: return Save.has(RoleHat.KEEP) and Save.state.outfit.hat == RoleHat.KEEP, 400), "one to keep"); ok(o.seen.size() >= 10, "%d kinds" % o.seen.size()); Save.state.outfit.hat = was; h.rig.dress()


## A car that stands at the kerb there.
func car_at(p: Vector3, nth := 0) -> MuseRoadCar:
	var kerb: MuseKerb = main.muse_city.traffic.kerb; var all := range(kerb.spaces.size()).filter(func(i: int) -> bool: return kerb.spaces[i].car == null)
	all.sort_custom(func(a: int, b: int) -> bool: return kerb.spaces[a].at.origin.distance_squared_to(p) < kerb.spaces[b].at.origin.distance_squared_to(p)); return kerb.take(all[nth])


## Behind the wheel of it, the way one gets there: from the pavement, by the button.
func behind_wheel(who: Human, c: MuseRoadCar) -> bool:
	who.puppet = { "move": Vector3.ZERO }; who.put(c.global_transform * Vector3(1.75, 0.15, 0.18), 0.0); await ticks(30); c.use(who); return await until(func() -> bool: return who.state == Human.CITY_CAR and c.driver == who, 400)


# ---- repairs -------------------------------------------------------------------------------------------------------------
func test_robot() -> void:
	var o: RoleRobot = role("ottobot"); var b := await two(); var r := await meet("ottobot", h, 0.5); b.put(in_(r, 1.6, -1.0), r.global_rotation.y + PI); await ticks(20); ok(offered(h).contains("dance"), "asked: '%s'" % offered(h)); var fallen := h.global_position.y
	await push(h); await ticks(150); ok(o._dancing.size() == 2 and o._swarms.filter(func(s: Dictionary) -> bool: return s.where == o._bot and s.all.size() == 8).size() == 1, "eight robots, for both"); h.puppet["jump"] = 2; await ticks(40); h.puppet["jump"] = 0; ok(o._bot_high(0) > 0.25 and o._bot_high(4) < 0.2, "blue's robots jump when blue does: %.2f, orange's do not: %.2f" % [o._bot_high(0), o._bot_high(4)])
	ok(await until(func() -> bool: return not o.going(), 2400), "it ends"); ok(o._swarms.is_empty(), "and they are gone"); await step(h, r, -0.1, -1.4); ok(offered(h).contains("Charge"), "then: '%s'" % offered(h)); await push(h); ok(await until(func() -> bool: return o.charged[0] > 0.0, 500), "charged"); ok(o._glow[0].size() == 2, "both hands glow"); await ticks(90)
	b.puppet = { "move": Vector3.ZERO }; ok(await until(func() -> bool: var d := h.global_position - b.global_position; d.y = 0.0; b.puppet.move = d.normalized(); return o.charged[1] > 0.0, 500), "and it jumps over"); b.puppet.move = Vector3.ZERO; ok(o.charged[0] == 0.0 and o._glow[0].is_empty(), "to the other one"); await one(); await ticks(5); ok(o.charged[1] == 0.0 and o._glow[1].is_empty(), "nothing stays when they leave")
func test_mending() -> void:
	var o: RoleRobot = role("ottobot"); var r := await meet("ottobot", h, 0.5); var k: FriendKeeper = friends().keepers.ottobot; var near := car_at(k.global_position); var far := near.global_position.distance_to(k.global_position); ok(far < 40.0, "a car %.0f m away" % far); if far > 40.0: return
	near.hurt(0.5, near.global_transform * Vector3(0.3, 0.6, 2.0), near.global_basis.z, null, 0.6); await ticks(5)
	ok(FriendShops.harm(near) > 0.4 and friends().dented(k.global_position, 40.0) == near, "with a dent"); await ticks(10); ok(offered(h).contains("Mend"), "asked: '%s'" % offered(h)); var was := o.fixed; await push(h); await ticks(100); ok(o.car == near and not h.camera.shot.is_empty(), "one sees it"); ok(await until(func() -> bool: return FriendShops.harm(near) < 0.01, 700), "it is mended"); ok(await until(func() -> bool: return o.car == null and h.camera.shot.is_empty(), 400), "and one is back"); ok(o.fixed == was + 1, "counted: %d" % o.fixed); ok(not offered(h).contains("Mend"), "and no more to do: '%s', %s" % [offered(h), friends().dented(k.global_position, 40.0)])
	near.hurt(1.0, near.global_transform * Vector3(-0.3, 0.6, -2.0), -near.global_basis.z, null, 1.0); await ticks(60); if not is_instance_valid(near): return
	ok(near.harm >= 1.0, "a wreck"); ok(offered(h).contains("Mend"), "he takes it on: '%s'" % offered(h)); await push(h); ok(await until(func() -> bool: return is_instance_valid(near) and near.harm < 0.01 and o.car == null, 1200), "and it drives again")


# ---- a haircut -----------------------------------------------------------------------------------------------------------
func test_haircut() -> void:
	var o: RoleBarber = role("roland"); var had: String = Save.state.outfit.hair; var hat: String = Save.state.outfit.hat; var b := await two(); var r := await meet("roland", h, -0.4); b.put(in_(r, -0.1, -2.9), r.global_rotation.y + PI); await ticks(20); Save.state.outfit.hat = "hat_bun"; h.rig.dress(); o._bag.assign(["hair_rooster", "hair_bowl", ""]); ok(offered(h).contains("haircut"), "asked: '%s'" % offered(h)); await push(h)
	ok(await until(func() -> bool: return o.sits(h) >= 0, 300), "in the chair"); await push(b); ok(await until(func() -> bool: return o.sits(b) >= 0 and o.sits(b) != o.sits(h), 300), "the other one in the other chair"); await ticks(100); ok(not h.rig.worn.has("hat") and not h.camera.shot.is_empty() and not b.camera.shot.is_empty(), "the hat is off, and both see themselves"); ok(o._along > 0.9 and friends().keepers.roland.global_position.distance_to(h.global_position) < 1.5, "he has rolled along")
	ok(await until(func() -> bool: return Save.state.outfit.hair == "hair_rooster" and Save.state.outfit2.hair == "hair_bowl", 900), "two new hairdos: %s, %s" % [Save.state.outfit.hair, Save.state.outfit2.hair]); ok(Save.has("hair_rooster") and h.rig.worn.has("hair"), "to keep"); ok(await until(func() -> bool: return h.camera.shot.is_empty() and b.camera.shot.is_empty(), 500), "the view comes back"); ok(await until(func() -> bool: return offered(h).contains("nother"), 100), "again? '%s'" % offered(h)); await push(h)
	ok(await until(func() -> bool: return Save.state.outfit.hair == "", 900), "none at all"); h.puppet["jump"] = 2; await ticks(5); h.puppet["jump"] = 0; await ticks(30); ok(h.state == Human.WALK and h.rig.worn.has("hat") and h.camera.shot.is_empty(), "up again, with the hat"); await one(); ok(await until(func() -> bool: return not o.going(), 500), "he is back at his place"); var k: FriendKeeper = friends().keepers.roland; ok(k.global_position.distance_to(o._home.origin) < 0.05, "%.2f m off" % k.global_position.distance_to(o._home.origin))
	await meet("roland", h, -0.4); o._bag.assign(["hair_one"]); await push(h); await until(func() -> bool: return o.sits(h) >= 0, 300); await ticks(120); h.puppet["jump"] = 2; await ticks(5); h.puppet["jump"] = 0; await ticks(30); ok(Save.state.outfit.hair == "" and h.camera.shot.is_empty() and not h.rig.worn.has("hair"), "whoever gets up in the middle keeps what they had"); Save.state.outfit.hair = had; Save.state.outfit.hat = hat; h.rig.dress()


# ---- bread for everybody -------------------------------------------------------------------------------------------------
func test_bread() -> void:
	var o: RoleBread = role("turtle"); var b := await two(); var r := await meet("turtle", h, 0.25); b.put(in_(r, 1.6, -0.9), r.global_rotation.y + PI); await ticks(20); ok(offered(h).contains("bread"), "asked: '%s'" % offered(h)); await push(h); ok(await until(func() -> bool: return o._basket.size() == 2, 900), "he wakes up, and both have a basket"); ok(o.left.size() == 5 and not o.left.has("turtle"), "five loaves"); await ticks(20); ok(main.ui.noted(0).contains("5 loaves") and not o.target(0).is_empty(), "%s, %s" % [main.ui.noted(0), str(o.target(0))])
	var first: String = o._next[0]; h.put(friends().rooms[first].global_transform * Vector3(0.6, 0.2, 5.0), 0.0); await ticks(30); ok(not o.left.has(first) and o.left.size() == 4 and o.warm == 1, "%s has bread" % first); var second := car_at(friends().rooms[o._nearest(b.global_position)].global_position); ok(await behind_wheel(b, second), "in a car"); await ticks(30)
	ok(b.state == Human.CITY_CAR and o._basket[1].global_position.y > second.global_position.y + 1.0, "the basket is on the roof"); var n := o.left.size(); var goal: String = o._nearest(second.global_position); second.global_position = friends().rooms[goal].global_transform * Vector3(0.0, 0.4, 7.5); await ticks(30); ok(o.left.size() == n - 1 and not o.left.has(goal), "out of the car: %s" % goal); var there: FriendKeeper = friends().keepers[goal]; await ticks(150); ok(there._said > 0.0 and there._say.text != "", "thank you: %s" % there._say.text)
	b.put(friends().rooms[goal].global_transform * Vector3(0, 0.2, 3.0), 0.0); Save.state.items.erase(RoleBread.PRIZE); while o.on and n > 0: n -= 1; h.put(friends().rooms[o._nearest(h.global_position)].global_transform * Vector3(0.6, 0.2, 5.0), 0.0); await ticks(30)
	ok(not o.on and o.rounds > 0 and o.best > 0.0 and o._basket.is_empty() and main.ui.noted(0) == "", "all five, %.0f s" % o.best); ok(Save.has(RoleBread.PRIZE), "and a bun for the head")
	await one(); await meet("turtle", h, 0.25); await push(h); await until(func() -> bool: return o._basket.size() == 1, 900); o.t = RoleBread.WARM + 1.0; await ticks(12); ok(main.ui.noted(0).contains("cold"), "cold: %s" % main.ui.noted(0)); h.put(friends().rooms.otto.global_transform * Vector3(0.6, 0.2, 5.0), 0.0); await ticks(30); ok(o.left.size() == 4 and o.warm == 0, "is taken too"); await meet("turtle", h, 0.25); ok(offered(h).contains("Enough"), "asked: '%s'" % offered(h)); await push(h); ok(not o.on and o._basket.is_empty() and o.target(0).is_empty() and main.ui.noted(0) == "", "and one may stop")


# ---- bin bowling ---------------------------------------------------------------------------------------------------------
## A parked car lets those go first who come along the lane, so it may take a while until it moves.
func test_bowling() -> void:
	var o: RoleBowling = role("dax"); var b := await two(); var r := await meet("dax", h, -0.3); b.put(in_(r, -0.9, -0.9), r.global_rotation.y + PI); await ticks(20); ok(offered(h).contains("bowling"), "asked: '%s'" % offered(h)); await push(h); await ticks(40); ok(o.on and not o.run_ and o.players.size() == 2, "both play"); ok(not o.target(0).is_empty() and main.ui.noted(0) != "", "a car: %s, '%s'" % [str(o.target(0)), main.ui.noted(0)]); await ticks(120); ok(not o.run_ and o.left < 150.0, "the clock waits")
	var c := car_at(r.global_position); ok(await behind_wheel(h, c), "in a car"); await ticks(32); ok(o.target(0).is_empty() or o._ball[0] == Vector3.INF, "found it"); h.puppet = { "drive": Vector2(0, -1) }; ok(await until(func() -> bool: return o.run_, 1500), "GO: %.1f m/s" % c.speed); h.puppet = { "drive": Vector2(0, 0) }; Rumble.now.knocked.emit("no such thing", h, h.global_position); Rumble.now.knocked.emit("no such thing", h, h.global_position); ok(o.score[0] == 30 and o.things[0] == 2, "ten, and twice ten: %d" % o.score[0])
	Rumble.now.knocked.emit("no such thing", b, b.global_position); ok(o.score[1] == 10, "each for themselves"); for i in 8: Rumble.now.knocked.emit("no such thing", h, h.global_position)
	ok(o.score[0] > 200, "it adds up: %d" % o.score[0]); Save.state.items.erase(RoleBowling.PRIZE); await ticks(10); ok(main.ui.noted(0).contains("points"), main.ui.noted(0)); o.left = 0.4; ok(await until(func() -> bool: return not o.on, 200), "over"); ok(o.top.size() == 2 and o.top[0][1] == 0 and o.top[1] == [10, 1] and Save.has(RoleBowling.PRIZE), "the table: %s" % str(o.top)); ok(not Rumble.now.knocked.is_connected(o._knocked) and main.ui.noted(0) == "", "nothing counts any more"); await one()
	var d: Variant = JSON.parse_string(JSON.stringify(o.save_data())); o.load_data(d); ok(o.top.size() == 2 and o.top[0][0] > 200, "kept"); o.load_data({ "top": [[1, 2, 3], "x", [NAN, 0], [50.0, 7.0]] }); ok(o.top == [[50, 1]], "and what is broken is left out: %s" % str(o.top)); h.puppet = { "move": Vector3.ZERO }


# ---- six coins, one cap --------------------------------------------------------------------------------------------------
func afresh() -> void:
	friends().load_data({}); Save.state.missions.erase(FriendShops.JOB); Save.state.items.erase(FriendShops.PRIZE); Save.state.home.given.erase(FriendShops.JOB); friends()._due = 0.0; friends()._told.clear()
func test_job() -> void:
	var f := friends(); var b := await two(); afresh(); var ids: Array = f.roles.keys(); ok(Data.missions[FriendShops.JOB].count == 6, "a job for six")
	var r := await meet("ottobot", h, 0.5); await push(h); ok(f.met == ["ottobot"] and Save.state.missions[FriendShops.JOB].count == 1 and Save.state.friend_shops.met == ["ottobot"], "the first coin, and it is kept at once"); ok(f.roles.ottobot.going(), "it flies"); f.stamp("ottobot", b); ok(f.met.size() == 1, "one from each"); await ticks(600)
	for id: String in ids: ok(not Save.has(FriendShops.PRIZE), "no cap yet"); f.stamp(id, h if ids.find(id) % 2 else b); await ticks(12)
	ok(await until(func() -> bool: return Save.has(FriendShops.PRIZE), 900), "after the sixth comes the cap"); ok(h.outfit().hat == FriendShops.PRIZE and b.outfit().hat == FriendShops.PRIZE and Save.state.missions[FriendShops.JOB].done and Save.state.home.given.count(FriendShops.JOB) == 1, "for both, and a cactus for the lawn"); ok(await until(func() -> bool: return ids.all(func(id: String) -> bool: return not f.roles[id].moving()), 2400), "and no coin is left hanging in the air")
	var n: int = Save.state.items.size(); f.stamp("otto", h); await ticks(600); ok(Save.state.items.size() == n, "never twice"); await one(); r = r
	Save.state.items.erase(FriendShops.PRIZE); f.load_data(JSON.parse_string(JSON.stringify(Save.state.friend_shops))); ok(Save.has(FriendShops.PRIZE) and f.met.size() == 6, "and it is never lost"); Save.state.outfit.hat = ""
func test_saves() -> void:
	var f := friends(); for d: Variant in [null, [], "x", 7, { "met": "otto" }, { "met": ["otto", "nobody", 3, "otto"], "otto": [1], "ciaran": "hat", "dax": { "top": 3 }, "roland": null, "turtle": { "best": "x", "rounds": -4 }, "ottobot": 7 }]: afresh(); f.load_data(d)
	ok(f.met == ["otto"], "what is broken is left out: %s" % str(f.met)); var back: Dictionary = JSON.parse_string(JSON.stringify(f.save_data())); f.load_data(back); ok(f.met == ["otto"], "and what is whole comes back")
	var old := Save.fresh(); old.erase("friend_shops"); old.v = "0.25.0"; old.areas.append("friend_hello:kieran"); old.missions[FriendVisitors.ID] = { "done": false, "count": 1, "best": 0.0 }; var was: Dictionary = Save.state; Save.state = Save.clean(JSON.parse_string(JSON.stringify(old))); ok(Save.state.get("friend_shops", {}) == {} and Save.state.areas.has("friend_hello:kieran"), "a save of V25 has no shops yet, and keeps its hellos")
	var v: FriendVisitors = main.world.get_node("FriendVisitors"); ok(v.visited("ciaran") and not v.visited("dax") and v._count() == 1, "whoever has been greeted then is greeted now"); f.load_data(Save.state.get("friend_shops")); ok(f.met.is_empty(), "and nobody has given a coin"); Save.state = was; afresh()
	var real_: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/0.23.0.json")); var d23: Dictionary = Save.clean(real_); ok(d23.get("friend_shops", {}) == {} and d23.items.size() > 0, "a real save of V23 as well")
func test_map() -> void:
	afresh(); var m: HumanMinimap = main.ui.minimaps[0]; await go_in(room("roland"), h, 0.0, 3.0); await ticks(40); var six := m.fixed_markers.filter(func(q: Dictionary) -> bool: return q.kind == "friend"); ok(six.size() == 6 and six.all(func(q: Dictionary) -> bool: return q.label == FriendRoster.called(q.id) and FriendShops.face_small(q.id).get_width() == 64), "six faces on the map"); ok(friends().nearest(h) == "roland", "the nearest: " + friends().nearest(h))
	for id: String in friends().rooms: note(friends().whereabouts(id)); ok(FriendAds.facts("hang_" + id).get("street", "") in ["", NibbleToys.street(friends().rooms[id].global_position)] or String(FriendAds.facts("ad_" + id).get("street", "")) == NibbleToys.street(friends().rooms[id].global_position), "%s: the street is the one on the boards" % id)
	h.put(in_(room("roland"), 9.0, 4.0), 0.0); friends()._told.clear(); await ticks(200); ok(friends()._told.has("0roland"), "and whoever comes by is told")


# ---- nobody gets stuck ---------------------------------------------------------------------------------------------------
## In the middle of it the second player goes, the first one gets into a car, and the room is let go: afterwards everybody is as they were.
func test_leaving() -> void:
	afresh(); var worn: Dictionary = h.outfit().duplicate(); var away: Vector3 = main.muse_city.gen.helipads[0].pos if not main.muse_city.gen.helipads.is_empty() else Vector3.ZERO
	for id: String in friends().roles:
		var o := role(id); var b := await two(); var r := await meet(id, h, 0.25 if id == "turtle" else 0.0); b.put(in_(r, 0.4, -0.95), r.global_rotation.y + PI); await ticks(20); friends().begin(h, id); await ticks(90); if o.offer(b) != "": friends().begin(b, id)
		await ticks(100); await one(); await ticks(30); ok(Human.all.size() == 1, "%s: the second player goes" % id); if o.offer(h) != "": friends().begin(h, id); await ticks(110)
		if h.state != Human.SIT and h.state != Human.HOP: var c := car_at(r.global_position); await behind_wheel(h, c); await ticks(60); ok(h.state == Human.CITY_CAR, "%s: and the first one drives off, state %d" % [id, h.state])
		h.puppet = { "move": Vector3.ZERO }; h.put(_far_from(r), 0.0); await until(func() -> bool: return r.look == null, 1500); await ticks(30); ok(r.look == null and not friends().keepers[id].visible, "%s: the room is let go" % id)
		if o is RoleBread: ok(o.nap <= 0.0, "nobody sleeps on"); o._over("")
		elif o is RoleBowling: ok(o.on, "the game goes on outside"); o._off("")
		ok(await until(func() -> bool: return not o.moving(), 12000 if id in ["otto", "ottobot"] else 700), "%s: and it is over" % id); ok(h.state == Human.WALK and main.ui.noted(0) == "" and h.visible, "%s: whoever was in it walks on, state %d, '%s'" % [id, h.state, main.ui.noted(0)]); h.put(_far_from(r), 0.0); await ticks(20)
	worn = worn
func _far_from(r: NibbleShops.Room) -> Vector3:
	var best := Vector3.ZERO; var far := 0.0; for s in main.muse_city.traffic.kerb.spaces: var d: float = s.at.origin.distance_to(r.global_position); if d > far and d < 260.0: far = d; best = s.at.origin
	return best + Vector3.UP * 0.4
