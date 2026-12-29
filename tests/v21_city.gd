extends Node
const Quay := preload("res://expansions/muse_city/scripts/quay.gd")
const Town := preload("res://tests/city_v24/town.gd")
## The city the way two people play it: the real main scene, Main.use, the real prompts and the ordinary movement code.
## Written for the grid of 0.21; since 0.24 it asks the plan of New Nibbling where everything is, and every lift is taken in its own frame, whichever way it is turned.
## Needs --test-save. "--only lifts,sea" runs those parts alone, so the parts can run side by side; without it all of them run one after the other.
var main: Main
var total := 0
var bad := 0
var part := ""
var tag := "V21_CITY"
func every() -> String: return "lifts,view,swim,sea,bridge,trip,cars,props,pads,boards,names,home,hands"


func check(ok: bool, what: String, detail: Variant = "") -> void:
	total += 1; if not ok: bad += 1
	print("%s %s %s: %s%s" % [tag, "PASS" if ok else "FAIL", part, what, "" if str(detail) == "" else " (%s)" % str(detail)])

func ticks(n: int) -> void: for i in n: await get_tree().physics_frame
func until(fn: Callable, n: int) -> bool:
	for i in n:
		if fn.call(): return true
		await get_tree().physics_frame
	return fn.call()
func still(h: Human) -> void: h.puppet = {"move": Vector3.ZERO}
func place(h: Human, p: Vector3, yaw := 0.0) -> void: h.put(p, yaw); still(h); await ticks(12); await until(func() -> bool: return h.is_on_floor(), 360)
## Straight ahead with the ordinary movement code. How far it still was from there in the end.
func walk(h: Human, to: Vector3, n: int, near := 0.5, extra := {}) -> float:
	for i in n:
		var d := to - h.global_position; d.y = 0.0
		if d.length() < near: break
		h.puppet = {"move": d.normalized()}.merged(extra); await get_tree().physics_frame
	still(h); var e := to - h.global_position; e.y = 0.0; return e.length()
func offer(h: Human) -> String: main._find_use(); return String(main._offer(h)[1])
func press(h: Human) -> void: main._find_use(); main.use(h)
## The cars that have been taken from the kerb and are out and about. Those that stand there are pictures, until somebody gets in: car_at makes a real one of the nearest, and it must not stand empty in its space for longer than three seconds.
func parked() -> Array: return main.muse_city.traffic.cars.filter(func(c: MuseRoadCar) -> bool: return c.route.is_empty())
func car_at(p: Vector3, nth := 0) -> MuseRoadCar: return Town.from_kerb(main.muse_city.traffic.kerb, p, nth)
## Is it back where it was taken from? Then it is one of those that stand at the kerb again.
func gone_home(car: Variant, space: MuseKerb.Space) -> bool: return (not is_instance_valid(car) or car.is_queued_for_deletion() or car.global_position.distance_to(space.at.origin) < 1.0) or space.car == null
## Gets in as the driver. Whoever still sits in there gets out first, because the door for a passenger is on the other side.
func sit(h: Human, car: MuseRoadCar) -> bool:
	if h.city_car: h.put(car._door_pos(h) + Vector3.UP * 0.35)
	await place(h, car._door_pos(h) + Vector3.UP * 0.35); await until(func() -> bool: return car.can_use(h), 120); press(h); return await until(func() -> bool: return h.city_car == car and car._entry.is_empty(), 240)
## After every part: nobody sits in a car any more, and all of them stand at the kerb again. So a part starts the same way on its own and after others.
func tidy() -> void:
	if main.duo.on(): main.duo.stop()
	for car: MuseRoadCar in parked():
		for h: Human in [car.driver, car.passenger]: if h: h.put(car._door_pos(h) + Vector3.UP * 0.35); still(h)
		if car.driver == null and car.passenger == null: main.muse_city.traffic.kerb.back(car)
	if not main.muse_city.traffic.is_physics_processing(): Town.hush(main.muse_city.traffic, false)
func set_down(car: MuseRoadCar, at: Vector3, yaw: float) -> void:
	if car.driver: car.driver.puppet = {"drive": Vector2.ZERO}
	car.global_position = at; car.rotation.y = yaw; car.speed = 0.0; car.velocity = Vector3.ZERO; car.reset_physics_interpolation(); await ticks(20)
## The bridge to the old town as it was before 0.25, for whoever has something else to look at there: no traffic, and nobody with a long neck for whom it opens. tests/v25/drive.gd is about those.
func quiet_bridge() -> void:
	var d := main.muse_city.drive; Town.hush(main.muse_city.traffic); d.boat._pause = 9999.0; await until(func() -> bool: d.draw.close(); return not d.boat.sails and d.draw.state == Drawbridge.SHUT, 15000); d.boat._pause = 9999.0
## Along a row of points as a person does it: looks a little ahead and lifts off for a bend. Whether it got there, and every jolt on the way.
func drive(h: Human, car: MuseRoadCar, pts: Array[Vector2], cap := 14.0) -> Dictionary:
	var k := 0; var t := 0; var was := 0.0; var jolts := []; var stuck := 0; var there := false; var low := INF
	while t < 9000 and h.city_car == car and stuck < 240:
		var q := Vector2(car.global_position.x, car.global_position.z); var run := pts[k + 1] - pts[k]; var s := clampf((q - pts[k]).dot(run.normalized()), 0.0, run.length())
		if s > run.length() - 1.0:
			if k == pts.size() - 2: there = q.distance_to(pts[-1]) < 3.0; break
			k += 1; continue
		var ahead := s + 8.0; var j := k; var aim := pts[-1]
		while j < pts.size() - 1:
			var l := pts[j].distance_to(pts[j + 1])
			if ahead <= l: aim = pts[j].move_toward(pts[j + 1], ahead); break
			ahead -= l; j += 1
		var err := wrapf(atan2(q.x - aim.x, q.y - aim.y) - car.rotation.y, -PI, PI); var v := cap if absf(err) < 0.3 else 5.0
		h.puppet = {"drive": Vector2(clampf(-err * 2.2, -1.0, 1.0), clampf((car.speed - v) * 0.8, -1.0, 1.0))}; await get_tree().physics_frame; t += 1; low = minf(low, car.global_position.y)
		if was - car.speed > 1.5: jolts.append("%.1f to %.1f m/s at %s" % [was, car.speed, car.global_position.snapped(Vector3.ONE * 0.1)])
		was = car.speed; stuck = stuck + 1 if absf(car.speed) < 0.2 and t > 120 else 0
	h.puppet = {"drive": Vector2.ZERO}; return {"there": there, "seconds": snappedf(t / 120.0, 0.1), "jolts": jolts, "at": car.global_position.snapped(Vector3.ONE * 0.1), "low": low}
## The ground itself. Since 0.25 the traffic goes over the bridge as well, and a car on the deck is no hump in it.
func ground(p: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 5.0, p + Vector3.DOWN * 5.0, 1); var r := main.get_world_3d().direct_space_state.intersect_ray(q)
	while r and r.collider is MuseRoadCar: q.exclude = q.exclude + ([r.rid] as Array[RID]); r = main.get_world_3d().direct_space_state.intersect_ray(q)
	return r
func dry(h: Human) -> bool: return h.is_on_floor() and h.global_position.y > MuseCityConfig.SEA_LEVEL + 0.5


func _ready() -> void:
	var args := OS.get_cmdline_user_args(); if not args.has("--test-save"): print("refusing to run without --test-save"); get_tree().quit(2); return
	Save.state = Save.fresh(); var s: Dictionary = Save.state.settings; s.mood = "morning"; s.snow = "off"; s.music = 0.0; s.giant_ocean = "asleep"; s.giant_forest = "asleep"; Save.state.stats.seconds = 100.0; Quality.hold = true
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); add_child(main)
	while not main.ready_to_play: await get_tree().process_frame
	main.play(); await ticks(30)
	var parts := (args[args.find("--only") + 1] if args.has("--only") else every()).split(",")
	for p in parts:
		part = p; await call("part_" + p); tidy()
	print("%s_RESULT %d/%d" % [tag, total - bad, total]); get_tree().quit(1 if bad or total == 0 else 0)


# ---- lifts -------------------------------------------------------------------------------------------------------
func lift_at(e: MuseElevator, roof: bool) -> void:
	if e.at_roof != roof: e.calls.assign([roof])
	await until(func() -> bool: return e.at_roof == roof and e.phase == MuseElevator.Phase.CLOSED and e.calls.is_empty(), 4000)
## Calls it if it is not there, and gets in.
func board(h: Human, e: MuseElevator, roof: bool) -> bool:
	press(h); if h.city_lift == null: await until(func() -> bool: return e.at_roof == roof and e.phase == MuseElevator.Phase.OPEN, 3000); press(h)
	return h.city_lift == e
func part_lifts() -> void:
	var lifts := main.muse_city.gen.elevators; var e := lifts[11]; var p := main.human; var inwards := e.yaw + PI; var street := e._street_exit + Vector3.UP * 0.2; var roof := e._roof_exit + Vector3.UP * 0.2
	# the gates
	for up: bool in [false, true]:
		await lift_at(e, not up); await place(p, roof if up else street); var y := p.global_position.y; var inside := false
		for k: Array in [[-1.1, {}], [-0.4, {"run": 1}], [0.5, {"run": 1, "jump": 1}], [1.1, {"run": 1, "flop": 2}]]:		# each at a place of its own along the gate
			await walk(p, e._ground + e._way(Vector3(k[0], 0, 0)), 150, 0.4, k[1]); inside = inside or absf(e._in(p.global_position - e._ground).z) < 1.6
			await place(p, roof if up else street)
		check(not inside and p.global_position.y > y - 1.0, "%s gate keeps people out while the cabin is away: walking, running, jumping, flopping" % ["roof" if up else "street"]); check(offer(p).contains("Call the lift"), "and the button there offers to call it", offer(p))
	# the whole ride, from the street to the roof and back
	await lift_at(e, true); await place(p, street, inwards); press(p); check(offer(p).contains("coming"), "the prompt says that it is coming", offer(p))
	check(await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.OPEN, 2000) and offer(p).contains("Ride up"), "it comes, opens and offers the ride", offer(p)); p.tongue.state = Tongue.STUCK; press(p)
	check(p.city_lift == e and p.tongue.state == Tongue.IN and p.last_safe.distance_to(e._street_exit) < 0.1, "riding: the tongue is put away and the place to be saved is the landing")
	await until(func() -> bool: return e.phase == MuseElevator.Phase.TRAVEL, 600); check(offer(p).contains("m to go"), "a rider reads how far it still is", offer(p))
	check(await until(func() -> bool: return p.city_lift == null, 2000) and p.global_position.y > e._top.y - 0.1 and e._in(p.global_position - e._top).z < -2.2, "puts its rider down outside the roof gate", e._in(p.global_position - e._top))
	check(await walk(p, e.roof_pos, 900) < 0.6 and dry(p), "from there one walks on to the roof"); check(await walk(p, e._roof_exit, 900) < 0.6 and dry(p), "and back to the gate")
	# getting out again before it leaves
	press(p); if p.city_lift == null: await until(func() -> bool: return e.at_roof and e.phase == MuseElevator.Phase.OPEN, 600); press(p)
	check(p.city_lift == e and offer(p).contains("Step out"), "a rider may still step out", offer(p)); press(p); check(await until(func() -> bool: return p.city_lift == null, 400) and dry(p) and e.at_roof, "and stands at the landing again")
	# simply walking in
	await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 900); await place(p, roof); press(p); await until(func() -> bool: return e.phase == MuseElevator.Phase.OPEN, 400); await walk(p, e._top, 300, 0.3); var shut := false
	for i in 1200: shut = shut or e.phase != MuseElevator.Phase.OPEN; await get_tree().physics_frame
	check(not shut and offer(p).contains("Ride down"), "nobody is shut in: the doors stay open for 10 s round somebody who only stands there", offer(p)); check(await walk(p, e._roof_exit, 300) < 0.6, "who can walk out again")
	# two people
	main.duo.start(); var g := main.duo.guest; await walk(p, e._top, 300, 0.3); await place(g, street, inwards); press(g); var carried := await until(func() -> bool: return p.city_lift == e, 900)
	check(carried and await until(func() -> bool: return p.city_lift == null and not e.at_roof, 2000) and dry(p) and p.global_position.distance_to(e._street_exit) < 1.5, "called away from under somebody: they come along as a rider and get out below", p.global_position - e._ground)
	await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 1200); await place(p, roof); await place(g, street, inwards); press(p); press(g); check(e.calls.size() == 2, "two calls at once are both kept", e.calls)
	check(await until(func() -> bool: return e.at_roof and e.phase == MuseElevator.Phase.OPEN, 1200) and await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.OPEN, 2400), "and both answered, the first one first")
	await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 1200); await place(p, street, inwards); await place(g, street + e._way(Vector3(0.7, 0, 0)), inwards); var both := await board(p, e, false); press(g)
	check(both and g.city_lift == e and absf(e._board[p].seat - e._board[g].seat) > 1.0, "two get in together, each with a place of their own"); check(await until(func() -> bool: return p.city_lift == null and g.city_lift == null, 2400) and dry(p) and dry(g) and e.at_roof, "and get out together on the roof")
	# joining and leaving in the middle of a ride; the tallest lift gives time for it
	main.duo.stop(); var t := lifts[4]; await lift_at(t, false); await place(p, t._street_exit + Vector3.UP * 0.2, t.yaw + PI); await board(p, t, false); await until(func() -> bool: return t.cabin.global_position.y > t._ground.y + 30.0, 1500)
	main.duo.start(); g = main.duo.guest; still(g); await ticks(2); check(g.city_lift == t and absf(g.global_position.y - p.global_position.y) < 0.1, "who joins during a ride stands in the same cabin", g.global_position - p.global_position)
	await ticks(120); main.duo.stop(); check(t.passengers.size() == 1 and p.city_lift == t, "leaving it again leaves the other rider alone"); await ticks(60); main.duo.start(); g = main.duo.guest; still(g)
	check(await until(func() -> bool: return p.city_lift == null and g.city_lift == null, 3600) and dry(p) and dry(g) and p.global_position.y > t._top.y - 0.2 and g.global_position.y > t._top.y - 0.2, "both get out on the roof", [p.global_position - t._top, g.global_position - t._top])
	await board(p, t, true); await until(func() -> bool: return t.phase == MuseElevator.Phase.TRAVEL, 900); await ticks(240); p.put(Vector3(96.8, 14.0, 50.6)); check(p.city_lift == null and t.passengers.is_empty() and p.collision_layer == (2 | 8), "going home in the middle of a ride works"); check(await until(func() -> bool: return t.phase == MuseElevator.Phase.CLOSED and not t.at_roof, 4000), "and the empty cabin finishes its trip")
	# somebody under the cabin after all
	await lift_at(e, true); await place(p, e._ground + Vector3(0.3, 0.2, 0.2)); check(await until(func() -> bool: return absf(e._in(p.global_position - e._ground).z) > 2.4 and p.city_lift == null, 400) and dry(p) and p.global_position.y > e._ground.y - 0.2, "somebody inside the shaft is shown out to the street", p.global_position - e._ground)
	# the hall and its lift
	var sky := lifts[15]; var hall := Vector3(Town.plan().hall[0], 3.6, Town.plan().hall[1]); await place(p, hall + Vector3(0, 0, 12.0), PI); check(await walk(p, hall + Vector3(0, 0, 1.0), 900) < 0.6 and dry(p), "one walks from the street into the Skyglass Lobby", p.global_position - hall); await walk(p, hall + Vector3(0, 0, 9.5), 600)
	check(await walk(p, sky._street_exit, 600) < 0.6 and await board(p, sky, false) and await until(func() -> bool: return p.city_lift == null, 2400) and await walk(p, sky.roof_pos, 700) < 0.6 and dry(p), "and rides up to its terrace", p.global_position - sky.roof_pos)


# ---- what one sees in a lift --------------------------------------------------------------------------------------
var eye := {}		# whose camera is being watched, and what it has done so far
func _process(_dt: float) -> void:
	if eye.is_empty(): return
	var h: Human = eye.who; var head := h.get_global_transform_interpolated().origin + Vector3.UP * CameraRig.HIGH; var at := h.camera.cam.global_position; var away := at - head
	if eye.n > 0: eye.step = maxf(eye.step, (away - eye.away).length())
	eye.n += 1; eye.away = away; eye.near = minf(eye.near, away.length()); eye.far = maxf(eye.far, away.length())
	var q := PhysicsRayQueryParameters3D.create(head, at, 1 | CameraRig.SCREENS); q.exclude = eye.glass; if main.get_world_3d().direct_space_state.intersect_ray(q): eye.hidden += 1
## A whole ride, and a few steps on. `step` is the furthest that the camera has moved from one picture to the next, seen from its Human.
func ride(h: Human, e: MuseElevator, roof: bool, pitch: float, watched: Human) -> Dictionary:
	await place(h, (e._roof_exit if roof else e._street_exit) + Vector3.UP * 0.2, e.yaw + (0.0 if roof else PI)); h.camera.snap(); h.camera.pitch = pitch; var on := await board(h, e, roof)
	if watched != h: watched.put((e._roof_exit if roof else e._street_exit) + e._way(Vector3(0.8, 0.1, 0)), h.heading); still(watched); await ticks(4); press(watched); watched.camera.snap(); await ticks(4)
	var glass: Array[RID] = [h.get_rid(), watched.get_rid()]; glass.append_array(e.solids); await get_tree().process_frame; process_priority = 1000; eye = {"who": watched, "glass": glass, "n": 0, "away": Vector3.ZERO, "step": 0.0, "near": INF, "far": 0.0, "hidden": 0}
	var off := await until(func() -> bool: return h.city_lift == null and watched.city_lift == null, 4000); await walk(watched, watched.global_position + e._way(Vector3(0, 0, 3.0 if roof else -3.0)), 150); await ticks(60); var r := eye; eye = {}; r.ok = on and off; for k: String in ["who", "glass", "away"]: r.erase(k)
	return r
func calm(r: Dictionary) -> bool: return r.ok and r.n > 200 and r.step < 0.32 and r.near > 1.1 and r.far < 4.6 and r.hidden == 0
func part_view() -> void:
	var p := main.human; var lifts := main.muse_city.gen.elevators; var bad_ones := []
	# the way of every cabin: nothing solid in it, and nothing drawn
	var drawn: Array[Node] = main.muse_city.gen.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null); var looked := 0
	for i in lifts.size():
		var e := lifts[i]; var frame := Transform3D(Basis(Vector3.UP, e.yaw), e._ground); var way := AABB(Vector3(-1.5, 0.1, -1.45), Vector3(3.0, e._top.y - e._ground.y + 2.5, 2.9)); var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = way.size; q.shape = b; q.transform = frame * Transform3D(Basis(), way.get_center()); q.exclude = e.solids; q.collision_mask = 1 | CameraRig.SCREENS
		for r in main.get_world_3d().direct_space_state.intersect_shape(q): if r.collider != e.plates: bad_ones.append([i, "solid", Town.what(main.muse_city.gen, r, e._ground)])
		for m: MeshInstance3D in drawn:
			if e.is_ancestor_of(m) or e.other.is_ancestor_of(m) or not way.intersects(frame.affine_inverse() * m.global_transform * m.get_aabb()): continue
			looked += 1; var meets := Town.boxes_meet(frame, way, m.global_transform, m.get_aabb()) if m.mesh is BoxMesh else Town.faces_in(m.mesh, m.global_transform, frame, way) > 0
			if meets: bad_ones.append([i, "drawn", String(m.get_path()).right(60), m.global_position.snappedf(0.1)])
		for kind: String in main.muse_city.gen.cells.stands: for p_: Vector3 in main.muse_city.gen.cells.stands[kind]: var l := e._in(p_ - e._ground); if absf(l.x) < 1.6 and absf(l.z) < 1.6 and l.y > -1.0 and l.y < way.size.y: bad_ones.append([i, "stands there", kind, Town.round_(p_)])
	check(lifts.size() == 16 and bad_ones.is_empty(), "nothing reaches into the way of any of the 16 cabins, neither a wall nor an awning", bad_ones if bad_ones else "%d meshes looked into" % looked)
	# the picture: with a wide foot of the building behind it, a shop window, an open courtyard, the hall
	for q: Array in [[10, -0.16, "in front of a building with a wide base"], [1, -0.55, "close to a shop window, seen from higher up"], [8, -0.16, "in front of a courtyard"], [15, -0.35, "in the Skyglass Lobby"]]:
		for roof: bool in [false, true]:
			await lift_at(lifts[q[0]], roof); var r := await ride(p, lifts[q[0]], roof, q[1], p); check(calm(r), "%s, %s: the picture never jumps, and nothing gets in between" % [q[2], "down" if roof else "up"], r)
	main.duo.start(); var g := main.duo.guest; still(g); await lift_at(lifts[10], true); var both := await ride(p, lifts[10], true, -0.16, g); check(calm(both), "nor does the second player's", both)
	# looking straight down on the way, and up from below
	var t := lifts[8]; await lift_at(t, false); await place(p, t._street_exit + Vector3.UP * 0.2, t.yaw + PI); await board(p, t, false); await until(func() -> bool: return t.phase == MuseElevator.Phase.TRAVEL, 600); var clear := true
	for pitch: float in [-1.2, 0.7]:
		p.camera.pitch = pitch; await ticks(60)
		for i in 40: await get_tree().process_frame; var y := p.camera.cam.global_position.y - t.cabin.global_position.y; var d := t._in(p.camera.cam.global_position - t.cabin.global_position); clear = clear and (absf(d.z) > 1.55 or absf(d.x) > 1.65 or (y > 0.1 and y < 2.6))
	check(clear, "looking up or down as well: never through the floor or the ceiling"); await until(func() -> bool: return p.city_lift == null, 2400)
	# a gate that shuts behind somebody pushes the camera aside, but gently
	main.duo.stop(); await lift_at(lifts[1], false); await place(p, lifts[1]._street_exit + Vector3.UP * 0.2, lifts[1].yaw + PI); await board(p, lifts[1], false); await until(func() -> bool: return p.city_lift == null, 2400); eye = {"who": p, "glass": [p.get_rid()] as Array[RID], "n": 0, "away": Vector3.ZERO, "step": 0.0, "near": INF, "far": 0.0, "hidden": 0}
	var shut := await until(func() -> bool: return lifts[1].phase == MuseElevator.Phase.CLOSED, 1200); await ticks(120); var s := eye; eye = {}; check(shut and s.step < 0.32 and s.near < 1.5 and absf(lifts[1]._in(p.camera.cam.global_position - lifts[1]._ground).z) > 1.8, "a gate that shuts behind somebody pushes the camera before it, gently", [s.step, s.near, lifts[1]._in(p.camera.cam.global_position - lifts[1]._ground).z])


# ---- the sea -----------------------------------------------------------------------------------------------------
## Into the water at that place; then swims to the nearest ring and walks up beside it, with ordinary movement only.
func ashore(h: Human, from: Vector3) -> String:
	h.put(from, 0.0); still(h); await until(func() -> bool: return h.state == Human.SWIM, 500); var w := Quay.nearest(h.global_position); var foot: Vector3 = w.feet[0]
	for q: Vector3 in w.feet: if Vector2(q.x - from.x, q.z - from.z).length() < Vector2(foot.x - from.x, foot.z - from.z).length(): foot = q
	for g: Vector3 in [foot, w.landing, w.top]: if await walk(h, g, 3600, 0.7) > 0.8: return "stuck at %s on the way to %s" % [h.global_position.snapped(Vector3.ONE * 0.1), g.snapped(Vector3.ONE * 0.1)]
	await ticks(20); return "" if dry(h) and h.state == Human.WALK and h.global_position.y > w.top.y - 0.3 else "ended at %s, state %d" % [h.global_position, h.state]
func part_swim() -> void:
	var p := main.human; var bad := []; var n := 0
	var stairs: Array = Quay.flights("wall") + Quay.flights("out")		# four of those in the city; tests/city_v24/sea.gd takes every one of them
	for k: int in [1, 7, 13, 21]:
		var f: Transform3D = stairs[k]; var from := Vector3.INF; for x: float in [16.0, -16.0, 12.0, -12.0, 7.0, -7.0]: if from == Vector3.INF and MuseCityConfig.shore(f * Vector3(x, 0, 9.0)) < -4.0: from = f * Vector3(x, 0, 9.0)
		var r := await ashore(p, Vector3(from.x, 1.0, from.z)) if from != Vector3.INF else "no water beside it"; n += 1; if r != "": bad.append("quay %d: %s" % [k, r])
	for k in Quay.piers().size(): var f: Transform3D = Quay.piers()[k]; var r := await ashore(p, f * Vector3(20.0 if k % 2 else -20.0, 1.0, 6.0)); n += 1; if r != "": bad.append("pier %d: %s" % [k, r])
	check(bad.is_empty(), "%d swims to the nearest ring, one on each side of the city and at every pier of the bridge, all end on dry ground" % n, bad if bad else "")
	var off := Quay.ways().filter(func(w: Dictionary) -> bool: var g := ground(w.top); return g.is_empty() or absf(g.position.y - w.top.y) > 0.12); check(off.is_empty(), "beside every way out the ground is dry and level with its top step", off.map(func(w: Dictionary) -> Vector3: return Town.round_(w.top)))
func part_sea() -> void:
	var p := main.human; var edges := Town.plunges(main.get_world_3d().direct_space_state); check(edges.size() >= 3, "there are places where nothing stands between the road and the sea", edges.map(func(t: Transform3D) -> Vector3: return Town.round_(t.origin))); if edges.is_empty(): return
	# off the edge with two aboard, the pedal held down all the time
	Town.hush(main.muse_city.traffic); var quay: Transform3D = edges[0]; var yaw := quay.basis.get_euler().y; var rim := quay * Vector3(0, 0, -15.0); var car := car_at(quay.origin); await sit(p, car); await set_down(car, quay.origin + Vector3.UP * 0.1, yaw); main.duo.start(); var g := main.duo.guest; await set_down(car, quay.origin + Vector3.UP * 0.1, yaw); p.puppet = {"drive": Vector2(0, -1)}; still(g)
	var fell := await until(func() -> bool: return car.global_position.y < MuseCityConfig.SEA_LEVEL, 900); var back := await until(func() -> bool: return car.global_position.y > 3.1 and car.is_on_floor(), 600); await ticks(120); var at := car.global_position
	check(fell and back and p.city_car == car and g.city_car == car and MuseCityAdapter.outside(at) < -5.0 and at.distance_to(rim) < 45.0, "a car that drives off the quay stands on dry land again a moment later, a little way back, with both still in it", "%s, %.1f m from the edge" % [at, -MuseCityAdapter.outside(at)])
	check(p.last_safe.y > 3.0 and g.last_safe.y > 3.0 and MuseCityAdapter.outside(p.last_safe) < 0.0, "and what would be saved for them is dry as well"); p.puppet = {"drive": Vector2.ZERO}; await ticks(30); p.puppet = {"drive": Vector2(0, 0.6)}; await ticks(60); check(car.speed < -0.5, "it drives on as soon as the pedal has been let go")
	main.duo.stop(); p.puppet = {"drive": Vector2.ZERO}; await ticks(60); press(p); await until(func() -> bool: return p.city_car == null, 240)
	# nobody in it
	var space: MuseKerb.Space = main.muse_city.traffic.kerb.spaces[car.place]; await set_down(car, Town.off_quay(9.0, 3.4), yaw); car._at_rest = false; var sank := await until(func() -> bool: return not is_instance_valid(car) or car.global_position.y < MuseCityConfig.SEA_LEVEL, 600)
	check(sank and await until(func() -> bool: return gone_home(car, space), 1200), "an empty car that falls in turns up in its space at the kerb again"); await until(func() -> bool: return space.car == null, 600); check(space.car == null and space.shown.visible, "and is one of those that stand there")
	# where a saved game goes on
	var city := main.muse_city; var lift: MuseElevator = main.muse_city.gen.elevators[3]; var stands := func(q: Vector3) -> bool: var r := ground(q); return not r.is_empty() and absf(r.position.y - q.y) < 0.35 and city._room(q + Vector3.UP * 0.02)
	for s: Array in [["over the water just off the quay", Town.off_quay(2.2, 3.62, 1)], ["in the sea beside the quay", Town.off_quay(14.0, -3.6, 3)], ["in a lift shaft at roof height", Vector3(lift.lobby_pos.x, lift._top.y, lift.lobby_pos.z)], ["at the bottom of a lift shaft", lift.lobby_pos], ["inside a tower", main.muse_city.gen.blocks.filter(func(b: MuseBlock) -> bool: return b.plan.tower and b.plan.h > 40.0)[0].plan.at + Vector3.UP * 0.4]]:
		var q: Vector3 = city.safe_start(s[1]); check(stands.call(q) and MuseCityAdapter.outside(q) < 0.0 and q.y > 3.0, "a save %s goes on on dry, free ground" % s[0], q.snapped(Vector3.ONE * 0.1))
	for s: Array in [["on the bridge", Vector3(-120.0, 4.2, -290.0), 0.3], ["where 0.20.0 put people after a plunge: over the water then, on the truck bridge since 0.22.0", Vector3(-400.0, 3.62, -287.87), 0.1], ["on the pavement as low as it used to be", MuseCrowd.ways[0].p[3] + Vector3.DOWN * 0.39, 0.45], ["at home", Main.START_AT, 0.1], ["on the promenade", Vector3(25.0, 0.1, -58.0), 0.3], ["on a roof", lift.roof_pos, 0.4]]:
		var q: Vector3 = city.safe_start(s[1]); check(q.distance_to(s[1]) < s[2], "a save %s goes on right there" % s[0], q)


# ---- cars, and what is in their way ------------------------------------------------------------------------------
## At full speed into something that stands 36 m ahead: how fast the car was, how slow it got, and how far the other one went.
func ram(p: Human, car: MuseRoadCar, body: Node3D) -> Dictionary:
	var at := body.global_position; var fast := 0.0; var least := INF; var far := 0.0; var met := false
	p.puppet = {"drive": Vector2(0, -1)}
	for i in 600:
		await get_tree().physics_frame; var d := body.global_position.distance_to(at); far = maxf(far, d)
		if not met: met = d > 0.12; fast = maxf(fast, car.speed)
		if met: least = minf(least, car.speed)
		if (car.global_position - at).dot(car._front()) > 30.0: break
	p.puppet = {"drive": Vector2.ZERO, "flop": 1}; await ticks(150); p.puppet = {"drive": Vector2.ZERO}
	return {"met": met, "fast": snappedf(fast, 0.1), "least": snappedf(least, 0.1), "far": snappedf(far, 0.1)}
## What a car would bump into there. A place whose ground laps over the kerb is one entry.
func lies(p: Vector3, there: Dictionary) -> void:
	for mat: Vector3 in main.muse_city.gen.cells.stands.get("doormat", []): if Town.flat(p).distance_to(Town.flat(mat)) < 5.5 and is_equal_approx(p.y, MuseCityConfig.STREET_Y): p.y += 0.08		# the big one at the gate belongs there, and is no higher than this: one drives over it
	var r := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p + Vector3.DOWN * 0.05, 1))
	if r and r.collider is StaticBody3D and not r.collider.get_parent() is MuseKerb and r.position.y > p.y + 0.02: var k := "%s near %s" % [r.collider.name, Vector2(snappedf(p.x, 20.0), snappedf(p.z, 20.0))]; var e: Array = there.get_or_add(k, [0, 0.0, 0.0]); e[0] += 1; e[1] = maxf(e[1], snappedf(r.position.y - p.y, 0.01)); e[2] = maxf(e[2], snappedf(-MuseCityConfig.kerb(p), 0.01))
func part_cars() -> void:
	# nothing lies on any road, wherever one drives
	var asphalt := MuseCityConfig.STREET_Y; var there := {}; var looks := 0
	for i in int(MuseCityConfig.SIZE.x * 2.0):
		for k in int(MuseCityConfig.SIZE.y * 2.0):
			var x := MuseCityConfig.FROM.x + i * 0.5; var z := MuseCityConfig.FROM.y + k * 0.5
			if MuseCityConfig.field(MuseCityConfig.KERB, x, z) < -0.05 and MuseCityConfig.field(MuseCityConfig.SHORE, x, z) > 0.5: looks += 1; lies(Vector3(x, asphalt, z), there)
	check(there.is_empty() and looks > 150000, "nothing lies on any road of the city: neither a square nor a pavement reaches into it", "spots, how high, how far in from the kerb: %s" % there if there else looks)
	# the parked cars stand in their spaces, off the lanes, and none in another
	var traffic := main.muse_city.traffic; var row: Array = traffic.kerb.spaces; var over := []
	for s: MuseKerb.Space in row:
		var lane := Town.off_lane(traffic, s.at.origin); var half: Vector3 = MuseCars.boxes(s.kind[0])[0][1] * 0.5; var beside := INF; for v: Array in MuseCars.boxes(s.kind[0]): beside = minf(beside, lane - (v[1] as Vector3).x * 0.5)
		var on := true; for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]: on = on and MuseCityConfig.kerb(s.at * Vector3(corner.x * half.x, 0, corner.y * half.z)) < 0.12
		if beside < 1.15 or not on or row.any(func(q: MuseKerb.Space) -> bool: return q != s and q.at.origin.distance_to(s.at.origin) < 4.6): over.append([Town.round_(s.at.origin), snappedf(beside, 0.01), on])
	check(row.size() > Town.plan().spaces.size() * 0.6 and over.is_empty(), "%d parked cars stand in their painted spaces, off the lanes" % row.size(), over)
	# a straight piece of street, with the traffic out of the way: from `start` the car has 36 m to `road`, and as many again behind it
	Town.hush(traffic); var street: Transform3D = Town.straights(80.0)[0]; var yaw := street.basis.get_euler().y; var road := street * Vector3(0, 0.05, -38.0); var start := street * Vector3(0, 0.05, -2.0); var ahead := -street.basis.z; var p := main.human; var car := car_at(road); await sit(p, car)
	# somebody joins while the first one is driving
	await set_down(car, start, yaw); p.puppet = {"drive": Vector2(0, -1)}; await ticks(150); var v := car.speed; main.duo.start(); var g := main.duo.guest; still(g); await ticks(2)
	check(g.city_car == car and car.passenger == g and car.speed >= v - 0.1 and v > 5.0, "who joins during a drive sits beside the driver, and the car just goes on", "%.1f, then %.1f m/s" % [v, car.speed])
	p.puppet = {}; Input.action_press("wardrobe"); await ticks(8); Input.action_release("wardrobe"); await ticks(8); check(main.ui.menu == null and not get_tree().paused, "the wardrobe stays shut in the car"); main.ui.close(); p.puppet = {"drive": Vector2.ZERO, "flop": 1}; await ticks(200)
	# the driver gets out, the passenger goes on
	press(p); await until(func() -> bool: return p.city_car == null, 240); still(p); await ticks(60); var words := offer(g); press(g); await ticks(60); g.puppet = {"drive": Vector2(0, -1)}; await ticks(150)
	check(words.contains("Take the wheel") and car.driver == g and car.passenger == null and car.speed > 4.0, "when the driver has got out, the passenger can take the wheel and drive on", "\"%s\", %.1f m/s" % [words, car.speed])
	g.puppet = {"drive": Vector2.ZERO, "flop": 1}; await ticks(200); still(g); words = offer(g); press(g); check(words.contains("Get out") and await until(func() -> bool: return g.city_car == null and dry(g), 300), "and get out again")
	# too far behind, outside the city: fetched, and on to the free seat
	await sit(p, car); await place(g, Main.START_AT + Vector3.UP * 0.3); await set_down(car, Vector3(43.0, 0.5, -30.0), 0.0); check(await until(func() -> bool: return g.city_car == car, 600), "who is left far behind is fetched on to the free seat")
	await set_down(car, start, yaw); g.put(street * Vector3(9.0, 0.6, -8.0)); still(g)
	# what stands in the way
	for kind: String in ["chair", "scooter"]:
		var o: Prop
		if kind == "scooter": o = Scooter.park(road + street.basis * Vector3(0.2, 0.1, 0), yaw + 0.6)
		else: o = Prop.make(kind, Transform3D(street.basis, road + street.basis * Vector3(0.2, 0.1, 0)))
		main.world.props.add_child(o); await set_down(car, start, yaw); await ticks(60); var r := await ram(p, car, o)
		check(r.met and r.fast > 12.0 and r.least > 9.0 and r.far > 3.0, "a %s in the way flies off, and the car hardly slows down" % kind, r); o.queue_free()
	await place(g, road + street.basis * Vector3(0.4, 0.2, 0)); await set_down(car, start, yaw); var hit := await ram(p, car, g)
	check(hit.met and hit.least > 3.0 and hit.far > 1.5 and hit.far < 14.0, "who is hit tumbles out of the way, not far, and the car is not stopped dead", hit)
	check(await until(func() -> bool: return g.state == Human.WALK and dry(g), 360) and await walk(g, g.global_position - ahead * 4.0, 480) < 0.8, "and walks on as if nothing had happened", g.global_position.snapped(Vector3.ONE * 0.1))
	var sc := Scooter.park(road + street.basis * Vector3(-0.3, 0.1, 0), yaw + PI / 2.0); main.world.props.add_child(sc); await ticks(30); await place(g, road + street.basis * Vector3(-0.3, 0.2, 1.0)); press(g); await ticks(40); var on := g.state == Human.DRIVE; await set_down(car, start, yaw); hit = await ram(p, car, g)
	check(on and hit.met and hit.least > 3.0 and hit.far < 16.0 and await until(func() -> bool: return g.state == Human.WALK and dry(g), 480), "off a scooter as well", hit); sc.queue_free()
	var who: Person = main.crowd.people[0]; who.global_position = road + street.basis * Vector3(0.3, -0.05, 0); who._go(Person.PAUSE, 60.0); await set_down(car, start, yaw); hit = await ram(p, car, who)
	check(hit.met and hit.least > 3.0 and hit.far > 1.0, "somebody from the town takes it the same way", hit); who._home_again()
	# standing right in front of a car that wants to go
	await set_down(car, start, yaw); await place(g, car.global_position + street.basis * Vector3(0.1, 0.2, -2.9)); p.puppet = {"drive": Vector2(0, -1)}; await ticks(360); var got := (car.global_position - start).dot(ahead)
	check(got > 8.0 and await until(func() -> bool: return g.state == Human.WALK and dry(g), 480), "nobody can hold a car up by standing in front of it", "%.1f m in 3 s" % got); p.puppet = {"drive": Vector2.ZERO, "flop": 1}; await ticks(200)
	# the traffic: somebody beside the middle of the lane, a chair in the lane, an empty car in the lane
	main.duo.stop(); await set_down(car, street * Vector3(3.0, 0.05, -4.0), yaw); press(p); await until(func() -> bool: return p.city_car == null, 240); var place_: MuseKerb.Space = traffic.kerb.spaces[car.place]; car._recover(true); Town.hush(traffic, false); await ticks(30)
	var lanes := traffic.cars.filter(func(q: MuseRoadCar) -> bool: return q.ai); var nearest := INF; var boards := MuseCityAdapter.BOARDS + Vector2(4.0, 0.0); for lane in traffic.lanes: for s in range(0, int(lane.total), 2): nearest = minf(nearest, lane.at(s).distance_to(boards))
	check(lanes.size() >= MuseTraffic.MANY - 8 and lanes.size() <= MuseTraffic.MANY + 8 and traffic.lanes.all(func(l: MuseTraffic.Lane) -> bool: return l.going.size() > 0) and nearest < 30.0, "cars go round in every lane, and some of them past the plaza with the mission boards", "%d cars in %d lanes, %.1f m" % [lanes.size(), traffic.lanes.size(), nearest])
	# one with nobody ahead of it for a while, or it would only draw up behind that one, and no crossing or bend on the next stretch
	var open := func(q: MuseRoadCar) -> bool: return not q.lane.outside(q.distance_along) and not q.lane.outside(q.distance_along + 60.0) and q.speed > 6.5 and q.ahead > 40.0 and q.lane.stop_after(q.distance_along).x > 44.0 and q.point_at(q.distance_along + 40.0).distance_to(q.point_at(q.distance_along)) > 39.0
	await until(func() -> bool: return lanes.any(open), 7200); var first: Array = lanes.filter(open); var ai: MuseRoadCar = first[0] if first else lanes[8]; check(first.size() > 0, "one of them has a clear road before it"); var way := ai.point_at(ai.distance_along + 26.0); var dir := (ai.point_at(ai.distance_along + 27.0) - way).normalized(); var aside := way + Vector2(-dir.y, dir.x) * 1.0
	await place(p, Vector3(aside.x, 3.6, aside.y)); var gap := INF; var hard := false; var was := ai.speed; var up := 0.0
	for i in 900:
		for q: MuseRoadCar in lanes: up = maxf(up, absf(q.global_position.y - q.lane.road(q.distance_along).x))
		await get_tree().physics_frame; var d := ai.global_transform.affine_inverse() * p.global_position; gap = minf(gap, Vector2(maxf(absf(d.x) - 0.925, 0.0), maxf(absf(d.z) - 2.16, 0.0)).length() - 0.28); hard = hard or was > 1.0 and ai.speed == 0.0; was = ai.speed
	check(gap > 0.4 and gap < 6.0 and not hard, "a traffic car stops for somebody one metre beside the middle of its lane", "%.1f m away" % gap); check(up < 0.02, "and the traffic keeps to the asphalt, past the plaza as well", "%.3f m" % up)
	# from the pavement, some metres off, where the car still has a body for them
	# (and not at a crossing, where it would wait for them)
	var beside := func(from: float) -> Vector3:
		var best := Vector3.INF; var free := 0.0
		for m in range(0, 24, 2):
			var at := ai.point_at(from + m); var w := MuseCrowd.nearest(Vector3(at.x, 3.39, at.y), 30.0); if w.is_empty(): continue
			var q := MuseCrowd.ways[w[0]].at(w[1]); var off := INF; for z: Dictionary in Town.plan().zebras: off = minf(off, Vector2(q.x - z.at[0], q.z - z.at[1]).length() - float(z.half))
			if off > free: free = off; best = q + Vector3.UP * 0.4
		return best
	p.put(beside.call(ai.distance_along + 34.0)); still(p); await until(func() -> bool: return ai.speed > 6.5, 1200); var s0 := ai.distance_along + 24.0; way = ai.point_at(s0); var chair := Prop.make("chair", Transform3D(Basis(), Vector3(way.x, 3.45, way.y))); main.world.props.add_child(chair)
	var by := await until(func() -> bool: return fposmod(ai.distance_along - s0, ai.route_total) < 60.0 and fposmod(ai.distance_along - s0, ai.route_total) > 8.0, 5400); check(by and chair.global_position.distance_to(Vector3(way.x, 3.4, way.y)) > 0.8, "a chair in the lane is pushed aside and the traffic goes on", [by, chair.global_position.distance_to(Vector3(way.x, 3.4, way.y)), chair.global_position.snapped(Vector3.ONE * 0.1), snappedf(ai.speed, 0.1), ai.global_position.snapped(Vector3.ONE * 0.1)]); chair.queue_free()
	# where one looks on from: far enough for the car to dare, near enough for the traffic behind it to have a body
	var left_at := ai.distance_along + 20.0; while ai.lane.stop_after(left_at).x < 14.0: left_at += 10.0
	var spot := ai.point_at(left_at); var nose := (ai.point_at(left_at + 1.0) - spot).normalized(); var look := Vector3.INF; for w in MuseCrowd.ways: if w.kind == "block": for q: Vector3 in w.p: var d := Vector2(q.x, q.z).distance_to(spot); if d > 16.0 and d < 30.0 and main.muse_city.people.room(q): look = q
	car = car_at(Vector3(spot.x, 3.3, spot.y)); place_ = traffic.kerb.spaces[car.place]; await sit(p, car); await set_down(car, Vector3(spot.x, 3.36, spot.y), atan2(-nose.x, -nose.y)); press(p); await until(func() -> bool: return p.city_car == null, 240); await place(p, look + Vector3.UP * 0.4); var left := car.global_position; var far_ := left.distance_to(place_.at.origin)
	check(look != Vector3.INF and far_ > 1.5 and await until(func() -> bool: return gone_home(car, place_), 6000), "a car left in the lane goes back to its space when others wait behind it", "%.0f m from there" % far_); await ticks(1200)
	check(lanes.filter(func(q: MuseRoadCar) -> bool: return q.speed < 0.1).size() < 4, "and then the traffic flows again", lanes.filter(func(q: MuseRoadCar) -> bool: return q.speed < 0.1).size())


# ---- trees, posts and walls one cannot walk through ---------------------------------------------------------------
func part_props() -> void:
	var p := main.human; var gen := main.muse_city.gen; var space := main.get_world_3d().direct_space_state; var tried := 0
	# The nearest of its kind to the plaza that one can walk up to from one side: a tree and a lamp of every kind there is; and the fountain.
	var what := {"the fountain": [Town.heart(3.6), 4.2, Vector3.RIGHT]}
	for kind: String in gen.cells.stands:
		var r := 0.12 if kind.contains("streetlight_01") else 0.21 if kind.begins_with("trees/oak") else 0.18 if kind.begins_with("trees/") else 0.0; if r == 0.0: continue
		var all: Array = Array(gen.cells.stands[kind]); all.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(Town.heart()) < b.distance_squared_to(Town.heart()))
		for at: Vector3 in all.slice(0, 40):
			if Town.inside("park", at) or what.has(kind): continue
			for k in 8:
				var way := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0); var from := at - way * (r + 1.9); var feet := Vector3(from.x, MuseCityConfig.WALK_Y, from.z); if MuseCityConfig.kerb(feet) < 0.4 or not Town.fits(space, feet, 0.32, 1.6): continue
				var clear := true; for m: float in [0.4, 0.8, 1.2]: clear = clear and Town.fits(space, feet + way * m, 0.30, 1.6)
				if clear: what[kind] = [Vector3(at.x, 3.6, at.z), r, way]; break
	for kind: String in what:
		var at: Vector3 = what[kind][0]; var r: float = what[kind][1]; var way: Vector3 = what[kind][2]; await place(p, at - way * (r + 1.6)); var began := p.global_position; var near := INF; p.puppet = {"move": way}; tried += 1
		for i in 200: await get_tree().physics_frame; var d := p.global_position - at; near = minf(near, Vector2(d.x, d.z).length())
		still(p); check(near > r + 0.10 and near < r + 1.0 and Vector2(began.x - at.x, began.z - at.z).length() > r + 1.2, "%s is solid" % kind, "%.2f m from the middle" % near)
	check(tried >= 4, "a lamp, trees and the fountain were there to walk into", what.keys())
	# and one can climb on to the edge of the fountain, where a golden star floats
	await place(p, Town.heart(3.6) + Vector3(-5.4, 0, 0)); p.puppet = {"move": Vector3.RIGHT, "jump": 2}; await ticks(2); p.puppet = {"move": Vector3.RIGHT}; await ticks(140); still(p); await ticks(60)
	check(p.global_position.y > 4.3 and dry(p), "one jump, and one stands on the fountain", p.global_position.snapped(Vector3.ONE * 0.1))


# ---- the bridge and the way into town ----------------------------------------------------------------------------
func part_bridge() -> void:
	var p := main.human; var path := MuseBridge.PATH; var n := path.size(); var space := main.get_world_3d().direct_space_state; var holes := []; var steps := []
	# along lines that keep their distance from the middle, round the bends as well
	for k2 in range(-12, 12):
		var lane := k2 * 0.5 + 0.25; var was := NAN
		for i in n - 1:
			var a := MuseBridge.edge(i, signf(lane), absf(lane)); var b := MuseBridge.edge(i + 1, signf(lane), absf(lane)); var m := ceili(a.distance_to(b) / 0.25)
			for k in m:
				var q := a.lerp(b, (k + 0.5) / m); if i == 0 and a.distance_to(q) < 2.5: continue		# there it comes out from under the pavement of the promenade
				var r := ground(q); var kerb := absf(lane) > 5.0 and MuseCityConfig.shore(q) > -1.5		# where it lies on the quay, the kerb of the street begins under its rail
				if r.is_empty() or absf(r.position.y - q.y) > (0.11 if kerb else 0.08): holes.append(q.snapped(Vector3.ONE * 0.1))
				elif not is_nan(was) and absf(r.position.y - was) > (0.10 if kerb else 0.02): steps.append(q.snapped(Vector3.ONE * 0.1))
				was = r.position.y if not r.is_empty() else NAN
	check(holes.is_empty() and steps.is_empty(), "the whole deck is closed and even, in the bends too", "holes %s, edges %s" % [holes.slice(0, 4), steps.slice(0, 4)] if holes or steps else "")
	# beside it a rail, as long as there is water below
	var open := []
	for i in n - 1:
		for side: float in [-1.0, 1.0]:
			for k in 40:
				var f := (k + 0.5) / 40.0; var from := path[i].lerp(path[i + 1], f); var to := MuseBridge.edge(i, side, 7.2).lerp(MuseBridge.edge(i + 1, side, 7.2), f)
				if (i == 0 and to.z > (-71.0 if side < 0.0 else -79.5)) or (i == n - 2 and to.x < (-283.0 if side < 0.0 else -279.8)): continue
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.2, to + Vector3.UP * 0.2, 1)).is_empty(): open.append(to.snapped(Vector3.ONE * 0.1))
	check(open.is_empty(), "a rail or a yellow kerb runs along both sides from shore to shore", open.slice(0, 6) if open else "")
	# nothing in the way: a body as big as a car, moved along both lanes from the promenade to the end
	var box := BoxShape3D.new(); box.size = Vector3(2.2, 1.6, 4.4); var q := PhysicsShapeQueryParameters3D.new(); q.shape = box; q.collision_mask = 1; q.exclude = main.muse_city.traffic.cars.map(func(k: MuseRoadCar) -> RID: return k.get_rid()); var blocked := {}
	for side: float in [-1.0, 1.0]:
		var line: Array[Vector3] = [Vector3(25.4 + side * 3.0, 0.1, -58.0)]; for i in n: line.append(MuseBridge.edge(i, side, 3.0))
		for i in line.size() - 1:
			var d := line[i + 1] - line[i]; var m := ceili(d.length() / 1.5)
			for k in m: q.transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), line[i] + d * k / m + Vector3.UP * 1.25); for r in space.intersect_shape(q, 4): blocked[str((r.collider as Node).get_path()).right(60)] = (q.transform.origin as Vector3).snapped(Vector3.ONE * 0.1)
	check(blocked.is_empty(), "nothing stands on either lane, from the promenade to the quay", blocked if blocked else "")
	var car := car_at(path[-1]); await sit(p, car)
	await set_down(car, Vector3(-150.0, 4.6, -290.0), 0.0); p.puppet = {"drive": Vector2(0, -1)}; await ticks(240); check(absf(car.global_position.z + 290.0) < 4.5 and car.global_position.y < 4.4, "a car does not get over the rail", car.global_position)
	await set_down(car, Vector3((path[8].x + path[9].x) * 0.5, 4.5, -290.0), 0.0); p.puppet = {"drive": Vector2(0, -1)}; await ticks(240); check(absf(car.global_position.z + 290.0) < 4.5 and car.global_position.y < 4.4, "nor over the yellow kerb at a pier", car.global_position)
func part_trip() -> void:
	# there and back at full speed, keeping right, from the promenade over the bridge, round the roundabout and down the widest street of the city, and home again
	var p := main.human; var n := MuseBridge.PATH.size(); await quiet_bridge(); var car := car_at(MuseBridge.PATH[-1]); await sit(p, car); var out: Array[Vector2] = [Vector2(28.4, -57.0)]; for i in n - 1: var e := MuseBridge.edge(i, 1.0, 3.0); out.append(Vector2(e.x, e.z))
	out.append_array(Town.into_town(120.0)); await set_down(car, Vector3(28.4, 0.5, -57.0), 0.0); var r := await drive(p, car, out)
	check(r.there and r.jolts.is_empty() and r.at.y > 3.25, "a car drives from the old town over the bridge into the city without a jolt", r)
	var home: Array[Vector2] = Town.out_of_town(120.0); for i in range(n - 2, -1, -1): var e := MuseBridge.edge(i, -1.0, 3.0); home.append(Vector2(e.x, e.z))
	home.append(Vector2(22.4, -59.0)); var d := (home[1] - home[0]).normalized(); await set_down(car, Vector3(home[0].x, 3.45, home[0].y), atan2(-d.x, -d.y)); r = await drive(p, car, home); check(r.there and r.jolts.is_empty() and r.at.y < 0.6, "and back again on the other side", r)
	# off the road on to whatever lies beside it: the plaza, the promenade by the sea; but not up a wall
	var slow := []; var rises := {}; var heart := Town.heart(); var z := Town.zebra_near(heart); var from_ := Town.at_kerb(z, 1.0, -3.0); var to := Town.at_kerb(z, 1.0, 3.0); rises["plaza"] = [from_, to - from_]
	var row := Town.even(Town.road("Crust Road").line, 1.0); for i in range(20, row.size() - 20, 15):
		if rises.size() >= 9: break
		var t := (row[i + 1] - row[i - 1]).normalized(); var o := Vector2(-t.y, t.x); if MuseCityConfig.shore(Town.up(row[i] + o * 9.0)) > MuseCityConfig.shore(Town.up(row[i] - o * 9.0)): o = -o
		var a := Town.up(row[i] + o * 3.0, 3.4); var free := MuseCityConfig.shore(Town.up(row[i] + o * 15.0)) > 2.0; for m in 12: free = free and Town.fits(main.get_world_3d().direct_space_state, Town.up(row[i] + o * (3.5 + m), MuseCityConfig.WALK_Y), 1.25, 2.4, 0.1)
		if free: rises["promenade at %s" % Town.round_(a)] = [a, Town.up(o)]
	for k: String in rises:
		var way: Vector3 = rises[k][1]; await set_down(car, (rises[k][0] as Vector3) + Vector3.UP * 0.05, atan2(-way.x, -way.z)); var from := car.global_position; p.puppet = {"drive": Vector2(0, -1)}; await ticks(210); var went := Vector2(car.global_position.x - from.x, car.global_position.z - from.z).length(); p.puppet = {"drive": Vector2.ZERO}
		if went < 7.0 or car.global_position.y < 3.35: slow.append("%s: %.1f m, y %.2f" % [k, went, car.global_position.y])
	check(rises.size() >= 3 and slow.is_empty(), "it gets over the kerbs, on to the plaza and the promenade", slow if slow else "%d places" % rises.size())


## Up, across and down again with the pilot's ordinary buttons. Whether it stood on the pad in the end.
func fly(p: Human, heli: MuseHelicopter, to: Vector3, high := 182.0) -> bool:
	var n := 0; var landed := []
	var hear := func(pad: Variant, _a: Variant) -> void: landed.append(str(pad))
	heli.landed_on_pad.connect(hear)
	while n < 12000 and landed.is_empty() and p.helicopter == heli:
		var d := to - heli.global_position; d.y = 0.0; var v := Vector3(heli.velocity.x, 0, heli.velocity.z); var over := d.length() < 1.2 and v.length() < 1.0
		var push := {"move": (d * 0.5 - v * 0.75).limit_length(1.0)}
		if heli.phase != MuseHelicopter.Phase.AIRBORNE or (heli.global_position.y < high and not over and d.length() > 4.0): push.jump = 1
		elif over or (d.length() < 4.0 and heli.global_position.y < high - 6.0): push.flop = 1
		if heli.global_position.y < minf(high, to.y + 12.0) and d.length() > 9.0: push.move = Vector3.ZERO
		p.puppet = push; await get_tree().physics_frame; n += 1
	heli.landed_on_pad.disconnect(hear); still(p)
	return landed.size() == 1 and Vector2(heli.global_position.x - to.x, heli.global_position.z - to.z).length() < 4.0

func part_pads() -> void:
	var gen := main.muse_city.gen; var buried := []; var street := []; var stood_on := []; var space := main.get_world_3d().direct_space_state
	for pad: Node3D in get_tree().get_nodes_in_group("helipad"):
		var at := pad.global_position
		for o: Vector3 in [Vector3(3, 0, 3), Vector3(-3, 0, 3), Vector3(3, 0, -3), Vector3(-6, 0, 0)]:
			var g := ground(at + o + Vector3.DOWN * 3.5); if g.is_empty() or absf(g.position.y - at.y - 0.06) > 0.02: buried.append([pad.name, g.get("position", null)])
		if at.y < 6.0 and MuseCityConfig.in_bounds(at, 0.0) and MuseCityConfig.shore(at) > -7.0 and MuseCityConfig.kerb(at) < 7.0: street.append([pad.name, snappedf(MuseCityConfig.kerb(at), 0.1)])
		var q := PhysicsShapeQueryParameters3D.new(); var tube := CylinderShape3D.new(); tube.radius = 6.0; tube.height = 4.0; q.shape = tube; q.collision_mask = 1; q.transform = Transform3D(Basis(), at + Vector3.UP * 2.2)
		for hit: Dictionary in space.intersect_shape(q, 8): stood_on.append([pad.name, hit.collider.name])
	check(get_tree().get_nodes_in_group("helipad").size() == gen.helipads.size() and buried.is_empty(), "every pad lies on top of its roof or pavement, and one stands on it", buried)
	check(street.is_empty(), "no pad on a street", street); check(stood_on.is_empty(), "nothing stands on a pad", stood_on)
	var off := main.muse_city.helis.map(func(h: MuseHelicopter) -> float: var g := ground(h.global_position + Vector3(0, -3.0, 0)); return snappedf(h.global_position.y + MuseHelicopter.SKID - g.position.y, 0.01))
	check(off.all(func(x: float) -> bool: return absf(x) < 0.03), "the helicopters stand on their skids", off)
	# From the quay on foot to the one in the east, both of them get in, and away over the roofs.
	var pier: Dictionary = Town.plan().piers.filter(func(q: Dictionary) -> bool: return q.name == "East")[0]; var over := Vector3(pier.at[0] - pier.from[0], 0, pier.at[1] - pier.from[1]).normalized()
	var p := main.human; var heli: MuseHelicopter = main.muse_city.helis.filter(func(h: MuseHelicopter) -> bool: return h.global_position.distance_to(Vector3(pier.at[0], 4.0, pier.at[1])) < 6.0)[0]; await place(p, Vector3(pier.from[0], 3.6, pier.from[1]) - over * 6.0); await walk(p, Vector3(pier.from[0], 0, pier.from[1]) + over * 2.0, 900, 0.6); var gap := await walk(p, heli.global_position + Vector3(-2.6, 0, 0), 900, 0.6)
	check(gap < 0.7 and p.is_on_floor() and offer(p).ends_with("Fly helicopter"), "one walks from the quay over the gangway to the helicopter in the east", "%.1f m short, %s" % [gap, offer(p)])
	main.duo.start(); await ticks(10); var g := main.duo.guest; press(p); await place(g, heli.global_position + Vector3(2.8, 0.6, 0)); press(g); await ticks(10); check(p.helicopter == heli and g.helicopter == heli, "both are aboard")
	for n: String in ["Tower30", "Tower24", "Tower4"]:
		var pad: Dictionary = gen.helipads.filter(func(d: Dictionary) -> bool: return d.name == n)[0]; var t := Engine.get_physics_frames(); var there := await fly(p, heli, pad.pos); var secs := (Engine.get_physics_frames() - t) / 120.0; await ticks(60)
		check(there and heli._landed_pad_name == "Helipad_" + n, "flown to %s with the ordinary buttons" % n, "%.0f s, %.1f m from its middle" % [secs, Vector2(heli.global_position.x - pad.pos.x, heli.global_position.z - pad.pos.z).length()])
		press(g); press(p); await ticks(90); var ok: bool = p.helicopter == null and g.helicopter == null and p.is_on_floor() and g.is_on_floor() and minf(p.global_position.y, g.global_position.y) > pad.pos.y - 1.0
		check(ok, "both get out onto the roof", "%s %s" % [p.global_position.snapped(Vector3.ONE * 0.1), g.global_position.snapped(Vector3.ONE * 0.1)]); await walk(p, heli.global_position + Vector3(-2.6, 0, 0), 300, 0.8); await walk(g, heli.global_position + Vector3(2.8, 0, 0), 600, 0.9); await place(g, heli.global_position + Vector3(2.8, 0.6, 0)); press(p); press(g); await ticks(10); if p.helicopter != heli or g.helicopter != heli: check(false, "back in", [offer(p), offer(g)]); break
	press(p); press(g); await ticks(20); main.duo.stop()
	# Set down close beside a wall, with the usual door towards it, and at the very edge of a roof: out on firm ground, with room to stand, and on the same level.
	var tower: Vector3 = gen.helipads[1].pos; var craft: MuseHelicopter = main.muse_city.helis[2]; var rim := 0.0
	while ground(tower + Vector3(-rim, -4.0, 0)).get("position", Vector3.ZERO).y > tower.y - 1.0 and rim < 20.0: rim += 0.1
	# a house front near the plaza with 9 m of free ground before it: 2.4 m from it, the door on the left towards it
	var wall := Transform3D(); var far := INF
	for b: MuseBlock in gen.blocks:
		for h: Dictionary in b.ring.houses:
			for f: Dictionary in h.fronts:
				var t: Transform3D = Transform3D(Basis(Vector3.UP, b.plan.yaw), b.plan.at) * (f.at as Transform3D); var mid := t * Vector3(0, 0, 4.0); if f.real < 5.0 or mid.distance_to(Town.heart()) > far: continue
				var box := PhysicsShapeQueryParameters3D.new(); var room := BoxShape3D.new(); room.size = Vector3(5.5, 2.4, 8.0); box.shape = room; box.collision_mask = 1; box.transform = Transform3D(t.basis, Vector3(mid.x, 5.0, mid.z) + t.basis.z * 0.8); if not space.intersect_shape(box, 1).is_empty(): continue
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(mid.x, 4.4, mid.z), Vector3(mid.x, 4.4, mid.z) - t.basis.z * 9.0, 1)); if hit: far = mid.distance_to(Town.heart()); wall = Transform3D(t.basis, hit.position)
	check(far < INF, "there is a house front with room before it", wall.origin.snapped(Vector3.ONE * 0.1)); var out_ := wall.basis.z
	var spots := {"a wall on the left": [Vector3(wall.origin.x, 3.45, wall.origin.z) + out_ * 2.4, atan2(-out_.z, out_.x)], "the edge of a roof": [tower + Vector3(1.9 - rim, -0.3, 0), 0.0]}
	for k: String in spots:
		var at: Vector3 = spots[k][0]; craft.rotation.y = spots[k][1]; craft.global_position = at; craft.velocity = Vector3.ZERO; craft.phase = MuseHelicopter.Phase.PARKED; craft.reset_physics_interpolation(); await ticks(5)
		var out := craft.safe_exit_position(); check(main.muse_city._room(out) and absf(out.y - at.y) < 1.2 and out.distance_to(at) < 6.5, "getting out beside %s" % k, "from %s to %s, room %s" % [at.snapped(Vector3.ONE * 0.1), out.snapped(Vector3.ONE * 0.1), main.muse_city._room(out)])
	craft.respawn()


func notice(key: String, primer := false) -> Node3D: return main.muse_city.boards.filter(func(b: Node3D) -> bool: return b.mission == key and (b.global_position.x > 0.0) == primer)[0]
## Whatever is said on a board's strip just now, inside the strip and no piece over another. In shares of the board.
func strip_fits(b: MeshInstance3D) -> bool:
	var id: String = b.get_meta("sign"); var full := Signs.size(id); var q: Array = Signs.ALL[id].strip; var m := b.get_surface_override_material(0) as ShaderMaterial; var spot: PackedVector4Array = m.get_shader_parameter("spot"); var n: int = m.get_shader_parameter("many")
	var room := Rect2(0.5 + (q[0] - q[2] * 0.5) / full.x, 0.5 - (q[1] + q[3] * 0.5) / full.y, q[2] / full.x, q[3] / full.y); var end := room.position.x
	for i in n:
		if spot[i].x < end - 0.0001 or spot[i].z > room.end.x or spot[i].y < room.position.y - 0.03 or spot[i].w > room.end.y + 0.03: return false
		end = spot[i].z
	return n > 0 and n == spot.size()
## Painted on both faces, and on the back one the letters run from left to right for whoever stands there as well.
func reads_from_behind(b: MeshInstance3D) -> bool:
	var a := b.mesh.surface_get_arrays(0); var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var way: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var many := [0, 0]; var wrong := 0
	for i in at.size():
		if absf(at[i].x) < 0.1: continue
		var side := signf(way[i].z); many[0 if side > 0.0 else 1] += 1; if signf(at[i].x * side) != signf(uv[i].x - 0.5) or signf(at[i].z) != side: wrong += 1
	return many[0] >= 4 and many[1] == many[0] and wrong == 0


func part_boards() -> void:
	var city := main.muse_city; var ms := city.missions; var p := main.human; var air := []; var wide := []
	for b: Node3D in city.boards:
		for z: float in [-0.5, 0.5]: var g := ground(b.global_position + Vector3(0, 0, z)); air.append(snappedf(b.global_position.y - 0.2 - g.position.y, 0.01))
		if not strip_fits(b.board) or b.find_children("*", "Label3D", true, false).size() > 0: wide.append([b.mission, b.board.get_meta("text")])
		check(b.board.get_meta("both") and reads_from_behind(b.board), "%s can be read from behind too" % b.mission)
	check(air.all(func(x: float) -> bool: return x < 0.03 and x > -0.3), "the posts stand on the ground", air); check(wide.is_empty(), "every line fits on its board", wide)
	# A lesson at the pad in the old town, by hand: start, one real landing, and the board pressed again.
	var school := notice("landing_school", true); await place(p, school.global_position + Vector3(0, 0.3, 1.6)); check(offer(p).ends_with("Start landing school"), "the board offers the lesson", offer(p)); press(p); await ticks(4)
	var heli := city.helis[0]; await place(p, heli.global_position + Vector3(-2.8, 0.5, 0)); press(p); p.puppet = {"jump": 1}; await until(func() -> bool: return heli.global_position.y > 9.0, 900); p.puppet = {"flop": 1}; await until(func() -> bool: return ms.done_so_far(0, "landing_school") == 1, 900); still(p); await ticks(150); press(p); await ticks(20)
	check(ms.done_so_far(0, "landing_school") == 1 and String(ms.current_target[0].label) == "Landing 2 of 3 · land at Tower 4", "one landing done, the next one named", ms.current_target.get(0, {}))
	check(main.ui.task.visible and main.ui.task_label.text == "Landing School" and main.ui.task_dots.text.count("●") == 1 and main.ui.task_dots.text.count("○") == 2, "the card in the corner counts along", main.ui.task_dots.text.replace("\n", " / "))
	await place(p, school.global_position + Vector3(0, 0.3, -1.6)); check(offer(p).ends_with("Where to? · 1 of 3 done"), "from behind, the board says how far one is", offer(p)); press(p); await ticks(4)
	check(ms.done_so_far(0, "landing_school") == 1 and int(Save.state.missions.city_landing.count) == 1 and school.board.get_meta("text") == "P1 star_on star_off star_off" and strip_fits(school.board), "pressed again, it takes nothing away", "%d, list %d, board %s" % [ms.done_so_far(0, "landing_school"), Save.state.missions.city_landing.count, school.board.get_meta("text")])
	# The hunt in between, a second player who begins the lesson too, and back to it.
	var hunt := notice("scavenger"); await place(p, hunt.global_position + Vector3(0, 0.3, 1.6)); press(p); await ticks(4); var label: String = ms.current_target[0].label; check(label == "Star 1 of 6 · fly there" and ms.current_target[0].fly, "the hunt says that one has to fly", label); var said := []
	for i in 6: said.append(ms.lift_to(ms.spots[i]) == city.gen.elevators.any(func(e: MuseElevator) -> bool: return e._roof_exit.distance_to(ms.spots[i]) < 16.0))
	var up := range(6).filter(func(i: int) -> bool: return ms.lift_to(ms.spots[i])).size(); check(hunt.board.get_meta("sign") == "skyline" and not said.has(false) and String(Signs.ALL.skyline.lines[1][0]).begins_with("%d of them have a lift" % up), "and which stars have a lift", "%s, %d with a lift, painted: %s" % [said, up, Signs.ALL.skyline.lines[1][0]])
	main.duo.start(); await ticks(10); var g := main.duo.guest; await place(g, notice("landing_school").global_position + Vector3(0, 0.3, 1.6)); press(g); await ticks(4); check(ms.done_so_far(1, "landing_school") == 0 and int(Save.state.missions.city_landing.count) == 1, "the second player's start does not turn the list back", Save.state.missions.city_landing)
	check(notice("landing_school").board.get_meta("text") == "P1 star_on star_off star_off P2 star_off star_off star_off" and strip_fits(notice("landing_school").board), "and both have their stars on the board", notice("landing_school").board.get_meta("text"))
	await place(p, notice("landing_school").global_position + Vector3(0, 0.3, -1.6)); check(offer(p).ends_with("Go on with landing school"), "it offers to go on", offer(p)); press(p); await ticks(4); check(ms.done_so_far(0, "landing_school") == 1 and ms.active_mission[0] == "landing_school", "and goes on at the second landing", ms.current_target[0].label)
	await ticks(3); check(city.beacons[0].visible and city.beacons[1].visible, "both have their mark in the sky"); var kept: Dictionary = JSON.parse_string(JSON.stringify(Save.clean(Save.state).muse_city)); main.duo.stop(); await ticks(5); check(city.beacons[0].visible and not city.beacons[1].visible, "the second one's goes when they go")
	ms.load_data(kept); check(ms.done_so_far(0, "landing_school") == 1 and ms.active_mission.get(0, "") == "landing_school" and ms.current_target[0].label == "Landing 2 of 3 · land at Tower 4", "saved and loaded, it is all still there", kept.progress)
	# Once finished, a second round is not called a new cap.
	var lines := []
	var hear := func(_who: int, t: String) -> void: lines.append(t)
	ms.hud_updated.connect(hear)
	for round_ in 2:
		ms.start_mission(0, "landing_school"); while ms.active_mission.has(0): ms.on_landed(0, ms.current_target[0].pos)
	ms.hud_updated.disconnect(hear); check(lines.filter(func(t: String) -> bool: return t.begins_with("Unlocked")).size() == 1 and lines[-1].begins_with("Landing school: all done again"), "a second round is called that", lines[-1])


func part_names() -> void:
	var city := main.muse_city; var p := main.human; var wrong := []
	for e: MuseElevator in city.gen.elevators: for at: Vector3 in [e._roof_exit, e._street_exit]: if main.area_at(at).get("id", "") != "muse_city": wrong.append(at)
	for pad: Dictionary in city.gen.helipads: if String(pad.name) != "Old Town" and main.area_at(pad.pos).get("id", "") != "muse_city": wrong.append(pad.name)
	for q: Array in Town.plan().shore: var at := Vector3(q[0], 3.4, q[1]); if main.area_at(at).get("id", "") != "muse_city" and not MuseCityConfig.is_bridge_safe(at.x, at.z): wrong.append(at)
	check(wrong.is_empty(), "every roof, every street door, every pad and the whole shore belong to the city", wrong); wrong.clear(); var named := {}
	for i in range(1, MuseBridge.PATH.size() - 1): for side: float in [-1.0, 0.0, 1.0]: var at: Vector3 = MuseBridge.edge(i, side, 5.0) if side != 0.0 else MuseBridge.PATH[i]; var n := String(main.area_at(at).get("id", "")); named[n] = int(named.get(n, 0)) + 1; if n != "city_bridge" and MuseCityConfig.shore(at) < -20.0: wrong.append([i, at, n])
	check(wrong.is_empty() and named.get("city_bridge", 0) > 20, "the bridge has its own name", wrong if wrong else named); check(main.area_at(Main.START_AT).get("id", "") != "city_bridge" and main.area_at(Vector3(45, 0.3, -45)).get("id", "") != "city_bridge", "the old town keeps its names", [main.area_at(Vector3(45, 0.3, -45)).get("name", "")])
	var seam := []; for i in 41: var id := String(main.area_at(MuseBridge.PATH[0].lerp(MuseBridge.PATH[1], i / 40.0) + Vector3.UP * 0.3).get("id", "")); if seam.is_empty() or seam[-1] != id: seam.append(id)
	check(seam == ["seafront", "city_bridge"], "from the seafront straight on to the bridge, with nothing in between", seam)
	var name_of := func(id: String) -> String: return String(Data.areas.filter(func(a: Dictionary) -> bool: return a.id == id)[0].name)
	await place(p, Vector3(30, 1.8, -120)); await ticks(120); check(main.area == "city_bridge" and main.ui.place.text == name_of.call("city_bridge"), "on the bridge the picture says so", main.ui.place.text)
	await place(p, city.gen.elevators[7]._roof_exit + Vector3.UP * 0.3); await ticks(120); check(main.area == "muse_city" and main.ui.place.text == name_of.call("muse_city"), "and on a roof 130 m up it says the name of the city", main.ui.place.text)
	# It was made under another name, which only the credits and the files keep. Nothing that anybody reads while playing may still say it.
	var old := []; var threads := []; var dirs: Array[String] = ["res://scripts", "res://scenes", "res://data", "res://expansions"]
	while dirs.size():
		var dir: String = dirs.pop_back(); for sub in DirAccess.get_directories_at(dir): dirs.append(dir.path_join(sub))
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() in ["gd", "json", "tscn"]: for l in FileAccess.get_file_as_string(dir.path_join(f)).split("\n"): if (l.containsn("muse city") or l.containsn("muse island")) and not l.strip_edges().begins_with("#"): old.append([f, l.strip_edges().left(90)])
			if f.get_extension() == "gd": var text := FileAccess.get_file_as_string(dir.path_join(f)); if text.contains("WorkerThreadPool") or text.contains("Thread.new("): threads.append(f)
	check(old.is_empty() and Signs.ALL.has("muse_city") and Save.fresh().has("muse_city"), "its old name is nowhere to be read, and its files, its signs and its saves still go by it", old)
	check(threads.is_empty(), "no script lays anything on several threads at once: now and then Godot 4.8 crashed over that while it loaded (see MuseBlock.stock)", threads)
	# The map: what stands still, what moves, and the way out of the water.
	var map: HumanMinimap = main.ui.minimaps[0]; if not map._ready_markers: map._make_markers()
	var lifts := map.fixed_markers.filter(func(m: Dictionary) -> bool: return m.kind == "lift"); check(lifts.size() == city.gen.elevators.size() and city.gen.elevators.all(func(e: MuseElevator) -> bool: return lifts.any(func(m: Dictionary) -> bool: return m.pos.distance_to(Vector2(e._street_exit.x, e._street_exit.z)) < 0.5)), "all lifts are on the map", lifts.size())
	var kinds := func() -> Dictionary:
		var o := {}
		for m: Dictionary in map._live_markers(p, city.missions.current_target.get(0, {})): o[m.kind] = o.get(m.kind, []) + [m]
		return o
	await place(p, Town.at_kerb(Town.zebra_near(Town.heart()), 1.0, 3.0) + Vector3.UP * 0.3); var car := car_at(p.global_position); var now: Dictionary = kinds.call(); var row := city.traffic.kerb.spaces; var at_kerb := func(m: Dictionary) -> bool: return row.any(func(s: MuseKerb.Space) -> bool: return s.car == null and Vector2(s.at.origin.x, s.at.origin.z).distance_to(m.pos) < 0.5)
	check(now.car.size() >= 3 and now.car.filter(func(m: Dictionary) -> bool: return not at_kerb.call(m)).size() == 1 and now.heli.size() == 3 and not now.has("steps"), "so are the helicopters, the cars that have been left somewhere, and the nearest of those at the kerb", "%d cars, %d helicopters" % [now.car.size(), now.heli.size()])
	await sit(p, car); now = kinds.call(); check(not now.has("car") or now.car.all(func(m: Dictionary) -> bool: return m.pos.distance_to(Vector2(car.global_position.x, car.global_position.z)) > 1.0), "one's own car is not among them"); p.puppet = {"drive": Vector2(0, -1)}; await ticks(300); p.puppet = {"drive": Vector2(0, 1)}; await until(func() -> bool: return absf(car.speed) < 0.2, 240); p.puppet = {"drive": Vector2.ZERO}; await ticks(30); await until(func() -> bool: return car.can_use(p), 240); press(p); await until(func() -> bool: return p.city_car == null, 240)
	now = kinds.call(); check(now.car.any(func(m: Dictionary) -> bool: return m.pos.distance_to(Vector2(car.global_position.x, car.global_position.z)) < 0.1), "a car one leaves somewhere is shown there")
	city.start_for(p, "landing_school"); now = kinds.call(); check(now.heli.filter(func(m: Dictionary) -> bool: return m.get("edge", false)).size() == 1, "whoever needs a helicopter is shown the way to the nearest")
	p.put(Quay.flights("wall")[9] * Vector3(18.0, -5.8, 9.0)); await until(func() -> bool: return p.state == Human.SWIM, 240); now = kinds.call(); check(now.has("steps") and now.steps[0].pos.distance_to(Vector2(p.global_position.x, p.global_position.z)) < 40.0, "a swimmer is shown the nearest steps", now.get("steps", []))


# ---- each on their own ---------------------------------------------------------------------------------------------
func menu_button(words: String) -> Button: return main.ui.menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == words and b.is_visible_in_tree())[0] if main.ui.menu else null
## Through the real pause menu.
func goes_home(who: String) -> void:
	main.ui.pause(); await get_tree().process_frame; menu_button("Go home").pressed.emit(); await get_tree().process_frame; menu_button(who).pressed.emit(); await ticks(30)
func at_home(h: Human) -> bool: return Vector2(h.global_position.x - Main.START_AT.x, h.global_position.z - Main.START_AT.z).length() < 3.0 and h.state == Human.WALK
func part_home() -> void:
	var p := main.human; main.duo.start(); await ticks(10); var g := main.duo.guest; var plaza := Town.heart(3.8) + Vector3(20, 0, 5)
	# In the city, on foot.
	await place(p, plaza); await place(g, plaza + Vector3(-6, 0, 4)); var was := g.global_position; main.ui.pause(); await get_tree().process_frame; menu_button("Go home").pressed.emit(); await get_tree().process_frame
	check(menu_button("Blue") != null and menu_button("Orange") != null and menu_button("Both") != null and get_tree().paused, "the menu asks who goes home"); menu_button("Blue").pressed.emit(); await ticks(480)
	check(at_home(p) and g.global_position.distance_to(was) < 0.3, "the first goes home, the second stays in the city", "%s, %s" % [p.global_position.snapped(Vector3.ONE * 0.1), g.global_position.snapped(Vector3.ONE * 0.1)])
	# Far apart on the islands there is no city to hold the leash: still nobody is fetched, until they have met again.
	await place(p, Vector3(594, 3.2, 12)); await place(g, Vector3(590, 3.2, 14)); was = g.global_position; await goes_home("Blue"); await ticks(480); check(at_home(p) and g.global_position.distance_to(was) < 1.0, "nor is anybody fetched from the farm island", "%.0f m apart" % p.global_position.distance_to(g.global_position))
	await place(g, p.global_position + Vector3(12, 1, 0)); await ticks(10); p.puppet = {"move": Vector3.ZERO}; await place(g, main._on_ground(p.global_position.x, p.global_position.z + 95.0)); var called := await until(func() -> bool: return g.global_position.distance_to(p.global_position) < 4.0, 600); check(called, "once they have met again, whoever is left behind is fetched as ever", "%.0f m" % g.global_position.distance_to(p.global_position))
	await place(p, Vector3(594, 3.2, 12)); await place(g, Vector3(590, 3.2, 14)); was = p.global_position; await goes_home("Orange"); await ticks(480); check(at_home(g) and p.global_position.distance_to(was) < 1.0, "the second can go home alone", g.global_position.snapped(Vector3.ONE * 0.1))
	await place(g, p.global_position + Vector3(2, 0.5, 0)); await goes_home("Both"); await ticks(60); check(at_home(p) and at_home(g), "or both", "%.1f m apart" % p.global_position.distance_to(g.global_position))
	# In one car: whoever stays sits in it still, and can take the wheel.
	var street: Transform3D = Town.straights(66.0)[0]; Town.hush(main.muse_city.traffic); var car := car_at(street.origin); await sit(p, car); await sit(g, car); await set_down(car, street * Vector3(2.7, 0.02, -2.0), street.basis.get_euler().y); p.puppet = {"drive": Vector2(0, -1)}; await ticks(260); var speed := car.speed; var from := car.global_position; await goes_home("Blue"); still(g)
	check(at_home(p) and g.city_car == car and car.passenger == g and car.driver == null, "the driver goes home at %.0f m/s, the passenger sits still" % speed, "%.1f m/s" % car.speed); await until(func() -> bool: return car.can_use(g), 480); var rolled := car.global_position.distance_to(from); check(rolled > 2.0 and rolled < 8.0 and absf(car.speed) < 1.5, "the car brakes by itself", "%.1f m" % rolled); check(offer(g).ends_with("Take the wheel"), "the car comes to rest and offers the wheel", offer(g)); press(g); await ticks(60); var spot := car.global_position; g.puppet = {"drive": Vector2(0, -1)}; await ticks(240); g.puppet = {"drive": Vector2(0, 1)}; check(car.driver == g and car.global_position.distance_to(spot) > 4.0, "and drives on", "%.1f m" % car.global_position.distance_to(spot)); await until(func() -> bool: return absf(car.speed) < 0.1, 300); still(g); await ticks(20)
	press(g); await until(func() -> bool: return g.city_car == null, 240); await place(p, car._door_pos(p) + Vector3.UP * 0.35); await sit(g, car); await sit(p, car); check(car.driver == g and car.passenger == p, "the other way round"); await goes_home("Blue"); check(at_home(p) and car.driver == g, "the passenger goes home, the driver drives on"); press(g); await until(func() -> bool: return g.city_car == null, 240)
	# In a lift, and in the air.
	var e: MuseElevator = main.muse_city.gen.elevators[2]; main.duo.stay = true; await lift_at(e, false); await place(p, e._street_exit + e._way(Vector3(-0.6, 0.3, 0))); await place(g, e._street_exit + e._way(Vector3(0.6, 0.3, 0))); await board(p, e, false); press(g); await until(func() -> bool: return e.phase == MuseElevator.Phase.TRAVEL, 1200); await ticks(120); var two := e.passengers.size(); await goes_home("Blue"); still(g)
	check(two == 2 and at_home(p) and g.city_lift == e, "out of a moving lift, the other rides on"); check(await until(func() -> bool: return g.city_lift == null and g.is_on_floor(), 6000) and absf(g.global_position.y - e.roof_pos.y) < 2.0, "and steps out on the roof", "%.1f m" % g.global_position.y)
	var heli := main.muse_city.helis[2]; await place(p, heli.global_position + Vector3(-2.6, 0.5, 0)); await place(g, heli.global_position + Vector3(2.8, 0.5, 0)); press(p); press(g); p.puppet = {"jump": 1}; await until(func() -> bool: return heli.global_position.y > 25.0, 1200); await goes_home("Blue"); still(g); await ticks(240)
	check(at_home(p) and g.helicopter == heli and heli.pilot_actor == g and heli.global_position.y > 20.0, "out of the air, the passenger has the stick and hovers", "%.1f m up" % heli.global_position.y); g.puppet = {"flop": 1}; check(await until(func() -> bool: return heli.phase in [MuseHelicopter.Phase.TOUCHDOWN, MuseHelicopter.Phase.PARKED], 1200), "and lands", heli.phase); still(g); await ticks(20); press(g); await ticks(60); check(g.helicopter == null and dry(g), "and gets out on firm ground", g.global_position.snapped(Vector3.ONE * 0.1))
	# Behind each other on a scooter, and out at sea.
	await place(p, plaza); await place(g, plaza + Vector3(2, 0, 0)); main.duo.stay = true; var s := Scooter.park(p.global_position + Vector3(0, 0, -1.2), PI); main.world.props.add_child(s); await ticks(20); s.mount(p); await ticks(5); g.hop_on(p); await ticks(5); var behind := g.state == Human.BEHIND; p.puppet = {"move": Vector3(0, 0, -1)}; await ticks(100); was = g.global_position; still(p); await goes_home("Blue"); still(g); await ticks(120)
	check(behind and at_home(p) and g.state == Human.WALK and dry(g) and g.global_position.distance_to(was) < 6.0, "off a scooter, whoever sat behind stays there", "%.1f m from where it was" % g.global_position.distance_to(was)); s.queue_free()
	var ship := main.ship; ship.state = Ship.SAIL; ship.at = Vector2(330, -60); ship.yaw = 0.6; ship.speed = 0.0; await ticks(4); p.put(ship.helm() + Vector3.UP * 0.1); g.put(ship.helm() + Vector3(1.0, 0.2, 0.6)); await ticks(40); ship.use(p); await ticks(200); var helm := p.state == Human.HELM; await goes_home("Blue"); still(g); await ticks(240)
	check(helm and at_home(p) and g.aboard == ship and g.state == Human.WALK, "off the bridge of the ship, the other one is still on deck", "state %d at %s" % [g.state, g.global_position.snapped(Vector3.ONE * 0.1)]); await place(g, ship.helm() + Vector3.UP * 0.1); check(ship.can_use(g), "and can take the helm"); await goes_home("Orange"); ship.at = ship._spot(0); ship.yaw = ship._turn(0); ship.speed = 0.0; ship.berth = 0; ship.state = Ship.MOORED; await ticks(4)
	main.duo.stop(); await ticks(10); main.ui.pause(); await get_tree().process_frame; await place(p, plaza); menu_button("Go home").pressed.emit(); await ticks(30); check(at_home(p) and main.ui.menu == null, "alone, nobody is asked")


# ---- gamepads that come and go -------------------------------------------------------------------------------------
func devices(action: String) -> Array: return InputMap.action_get_events(action).filter(func(e: InputEvent) -> bool: return e is InputEventJoypadButton).map(func(e: InputEventJoypadButton) -> int: return e.device)
func plug(d: int, here: bool) -> void: Input.joy_connection_changed.emit(d, here); await ticks(2)
func pad_press(d: int, b: JoyButton, n := 4) -> void:
	for down: bool in [true, false]: var e := InputEventJoypadButton.new(); e.device = d; e.button_index = b; e.pressed = down; Input.parse_input_event(e); await ticks(n)
func key_press(k: Key, n := 4) -> void:
	for down: bool in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e); await ticks(n)
func stick(d: int, v: float, axis := JOY_AXIS_LEFT_Y) -> void: var m := InputEventJoypadMotion.new(); m.device = d; m.axis = axis; m.axis_value = v; Input.parse_input_event(m); await ticks(4)
func words() -> String: return " ".join(main.ui.menu.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)) if main.ui.menu else ""
func ready_button() -> void:
	while is_instance_valid(main.ui._go_on) and main.ui._go_on.disabled: await get_tree().process_frame
func part_hands() -> void:
	var p := main.human; await place(p, main._on_ground(Main.START_AT.x, Main.START_AT.z)); Controls.pretend = [0, 1]; main.duo.start(); await ticks(10); var g := main.duo.guest; p.puppet = {}; g.puppet = {}; await pad_press(0, JOY_BUTTON_RIGHT_STICK); await pad_press(1, JOY_BUTTON_RIGHT_STICK)
	check(devices("use") == [0] and devices("2_use") == [1], "two gamepads, one each")
	await plug(1, false); check(get_tree().paused and "Orange's gamepad" in words() and "arrows" in words() and not "Blue" in words(), "the second one's drops out: everything stops, and the words say whose it was", words())
	check(devices("use") == [0] and not devices("2_use").has(0), "the first one's stays with the first", "%s %s" % [devices("use"), devices("2_use")])
	await pad_press(0, JOY_BUTTON_A); check(main.ui.menu != null, "whoever was just jumping does not press it away at once"); await ready_button(); await plug(1, true); check(main.ui.menu != null and get_tree().paused and "There it is again" in words(), "it comes back: the words say so, and wait", words()); await ready_button(); await pad_press(1, JOY_BUTTON_A); check(main.ui.menu == null and not get_tree().paused and devices("2_use") == [1], "and its A goes on")
	await plug(1, false); await ready_button(); menu_button("Carry on").pressed.emit(); await ticks(4); var y := g.global_position; await key_press(KEY_UP, 90); var far := Vector2(g.global_position.x - y.x, g.global_position.z - y.z).length()
	check(far > 1.0 and Controls.label("use", 1) == "." and Controls.label("use", 0) in ["X", "E"], "without it, the second walks with the arrows", "%.1f m, prompt says %s" % [far, Controls.label("use", 1)])
	await plug(4, true); check(main.ui.menu == null and devices("2_use") == [4] and devices("use") == [0] and Controls.label("use", 1) == "X", "another gamepad goes to the one who lost theirs", "%s %s" % [devices("use"), devices("2_use")])
	await pad_press(0, JOY_BUTTON_RIGHT_STICK); await plug(0, false); check("Blue's gamepad" in words() and devices("2_use") == [4] and not devices("use").has(4), "the first one's drops out: the second keeps theirs", words()); await plug(4, false); check("Blue's" in words() and "Orange's" in words(), "both at once are both named"); await plug(4, true); await plug(0, true); check(devices("use") == [0] and devices("2_use") == [4], "and each gets their own back", "%s %s" % [devices("use"), devices("2_use")]); await ready_button(); menu_button("Carry on").pressed.emit(); await ticks(4)
	# One that nobody has in their hands, and one that drops out behind an open menu.
	await key_press(KEY_W); await plug(0, false); check(main.ui.menu == null and not get_tree().paused and devices("2_use") == [4], "one that lies on the table may fall asleep"); await plug(0, true)
	main.ui.pause(); await get_tree().process_frame; await plug(4, false); check(menu_button("Settings") != null, "an open menu stays open"); main.ui.close(); await ticks(6); check("Orange's gamepad" in words() and get_tree().paused, "and then the words come", words()); await ready_button(); main.ui.close(); await ticks(4)
	main.ui.pause(); await get_tree().process_frame; await pad_press(0, JOY_BUTTON_RIGHT_STICK); await plug(4, true); await pad_press(4, JOY_BUTTON_RIGHT_STICK); await plug(4, false); Controls.swap(); main.ui.close(); await ticks(6); check("Blue's gamepad" in words() and not "Orange's" in words(), "swapped meanwhile, it is the other one who is told", words()); await ready_button(); main.ui.close(); await ticks(4); Controls.swap(); await plug(4, true); await pad_press(4, JOY_BUTTON_RIGHT_STICK)
	main.ui.pause(); await get_tree().process_frame; await plug(4, false); main.duo.stop(); main.ui.close(); await ticks(6); check(main.ui.menu == null and not get_tree().paused, "gone with the second player: nobody has to be told", words()); main.duo.start(); await ticks(4); g = main.duo.guest; g.puppet = {}
	# One gamepad for two is the second one's, and stays theirs when a second one is plugged in. Swapped, it is all the other way round.
	Controls.pretend = [2]; Controls.share(true); check(devices("2_use") == [2] and devices("use") == [], "one gamepad for two belongs to the second"); await plug(3, true); check(devices("2_use") == [2] and devices("use") == [3], "a second one goes to the first, and nobody's changes hands", "%s %s" % [devices("use"), devices("2_use")])
	Controls.swap(); check(devices("use") == [2] and devices("2_use") == [3], "swapped"); await pad_press(2, JOY_BUTTON_RIGHT_STICK); await plug(2, false); check("Blue's gamepad" in words() and devices("2_use") == [3], "swapped, the right one is named", words()); await plug(2, true); await ready_button(); main.ui.close(); await ticks(4); Controls.swap(); main.duo.stop(); await ticks(4)
	# Whatever is held down while things change hands comes up again when it is let go.
	Controls.pretend = [0, 1]; Controls.share(false); p.puppet = {}; var still_down := func() -> String: return ", ".join(InputMap.get_actions().filter(func(a: StringName) -> bool: return Input.is_action_pressed(a)))
	await stick(0, -1.0); await ticks(20); check(Input.is_action_pressed("forward") and p.velocity.length() > 1.0, "the first one walks"); main.duo.start(); await ticks(4); g = main.duo.guest; g.puppet = {}; await stick(0, 0.0); await ticks(30); check(still_down.call() == "" and p.velocity.length() < 0.2, "the second one joins in the middle of a step: the first one can stand still again", "%s %.1f m/s" % [still_down.call(), p.velocity.length()])
	await stick(0, -1.0); await pad_press(1, JOY_BUTTON_RIGHT_STICK); Controls.swap(); await stick(0, 0.0); check(still_down.call() == "", "nor does it stay down when they swap", still_down.call()); Controls.swap(); await stick(1, -1.0); main.duo.stop(); await stick(1, 0.0); check(still_down.call() == "", "nor when the second one leaves", still_down.call())
	main.duo.start(); await ticks(4); g = main.duo.guest; var street: Transform3D = Town.straights(66.0)[0]; Town.hush(main.muse_city.traffic); var car := car_at(street.origin); await sit(g, car); await set_down(car, street * Vector3(2.7, 0.02, -2.0), street.basis.get_euler().y); p.puppet = {}; g.puppet = {}; await pad_press(0, JOY_BUTTON_RIGHT_STICK); await stick(1, -1.0); await ticks(200); await stick(0, -1.0); var fast := car.speed; await plug(1, false); await ready_button(); main.ui.close(); await ticks(8)
	check(Input.is_action_pressed("forward"), "whoever still has theirs goes on walking"); await stick(0, 0.0); check(fast > 8.0 and await until(func() -> bool: return absf(car.speed) < 0.1, 480), "a car rolls to a stop when its driver's gamepad has gone", "%.1f to %.1f m/s" % [fast, car.speed]); await plug(1, true); await ready_button(); main.ui.close(); await ticks(4); main.duo.stop(); await ticks(4); still(p)
	Controls.pretend = []; await pad_press(5, JOY_BUTTON_RIGHT_STICK); await plug(6, false); check(main.ui.menu == null, "alone: another gamepad may go"); await plug(5, false); check("Your gamepad" in words() and get_tree().paused, "alone: the one in use stops the game too", words()); await plug(5, true); check("There it is again" in words(), "and is welcomed back"); await ready_button(); main.ui.close(); await ticks(4)
