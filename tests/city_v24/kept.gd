extends "res://tests/city_v24/base.gd"
## A game that was saved in one of the twelve shops, on a bench, or up on a roof: the next time it goes on there, or on the pavement before the house, and both players get away from there on their own feet.
## Every one of these games is really written to the disk, closed and read again.
##   rooms    from wherever one can stand in a shop there is a way out into the street, and whoever runs against its back wall for a while is not carried off over the houses
##   shops    saved in the farthest corner of each shop
##   benches  saved while sitting, on one seat of every kind; and the places from which one sits down on any of them
##   roofs    saved on a roof with a lift, on one where helicopters land, on a low and on a high one with nothing; and every place on every roof, three metres apart
## --test-save [--only shops] [--part 1/3]
const GRID := 0.25


func _init() -> void: tag = "CITY_KEPT"
func every() -> String: return "rooms,shops,benches,roofs"
func space() -> PhysicsDirectSpaceState3D: return main.get_world_3d().direct_space_state
func shop_at(p: Vector3) -> NibbleShops.Room: return main.muse_city.fun.shops.room_of(p + Vector3.UP * 0.2)


## What is wrong with a place to begin at, or "": one fits in there, stands on something, is in the open or in a shop with its door open, and not at the other end of the town.
func wrong(q: Vector3, was: Vector3) -> String:
	var f := Town.floor_at(space(), q, 0.6, 1.2); if f.is_empty(): return "nothing under it"
	if not main.muse_city._room(f.position): return "inside something"
	var d := Town.flat(q).distance_to(Town.flat(was)); if d > 65.0: return "%.0f m away" % d
	if MuseCityConfig.wall(q) <= 0.35 or DressPark.inside(q.x, q.z) > 0.0 or shop_at(q) != null: return ""
	return "behind the houses" if q.y < 5.0 else "" if MuseCityConfig.landing(q) else "on a roof with no way down"
## The game writes down where player 1 is as it always does, is closed, and begins again. Afterwards `main` is the new one.
func again() -> Array:
	await ticks(130); main._save_in = 0.0; for i in 3: await get_tree().process_frame
	var at: Array = (Save.state.at as Array).duplicate(); var written := Save.store(); Quality.world = null; main.free(); await get_tree().process_frame
	Save.state = {}; Save.load_game(); main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); add_child(main)
	while not main.ready_to_play: await get_tree().process_frame
	main.play(); await ticks(40); return at if written and (Save.state.at as Array).size() == 4 else []
## Both of them, from where the game has put them. `out`: the way one walks from there, for somebody who is still in a shop.
func both_go(was: Vector3, out: Array[Vector3] = []) -> String:
	var h := main.human; main.duo.start(); await ticks(40); main.duo.stay = true; var g := main.duo.guest; still(g); still(h); await ticks(20)
	for who: Human in [h, g]:
		var p := who.global_position; var name_ := "player %d at %s: " % [who.player + 1, Town.round_(p)]
		if who.state != Human.WALK or not who.is_on_floor() or who.collision_layer == 0: return name_ + "does not stand there, state %d" % who.state
		var why := wrong(p, was); if why != "": return name_ + why
		if not who.way_out.has_one(p): return name_ + "no way out"
	for who: Human in [g, h]:		# the one who has come later goes first
		var from := who.global_position; var name_ := "player %d from %s: " % [who.player + 1, Town.round_(from)]
		if shop_at(from) != null:
			var near := 0; for i in out.size(): if out[i].distance_to(from) < out[near].distance_to(from): near = i
			for k in range(near, out.size(), 2): var e: float = await walk(who, out[k], 150, 0.3); if e > 0.6: return name_ + "stuck %.1f m before %s on the way out of the shop" % [e, Town.round_(out[k])]
			if shop_at(who.global_position) != null: return name_ + "is still in the shop, at %s" % Town.round_(who.global_position)
		elif from.y < 5.0:
			var w := MuseCrowd.nearest(from, 72.0); var least := INF
			if DressPark.inside(from.x, from.z) > 0.0 or w.is_empty(): least = 0.0; w = []
			for d: float in ([] if w.is_empty() else [7.0, -7.0]): if least > 1.0: least = await go(who, MuseCrowd.ways[w[0]].at(w[1] + d), 0.8, 14.0)
			if least > 1.0: return name_ + "does not get along the pavement, %.1f m short" % least
	return ""


# ---- the shops -----------------------------------------------------------------------------------------------------
func in_(r: NibbleShops.Room, c: Vector2i, y := 0.10) -> Vector3: return r.global_transform * Vector3(c.x * GRID, y, c.y * GRID)
## Where one can stand in there, with the way there from the street: cell -> the one before it. The farthest is the last.
func floor_of(r: NibbleShops.Room) -> Dictionary:
	var q := PhysicsShapeQueryParameters3D.new(); var body := CapsuleShape3D.new(); body.radius = 0.28; body.height = 1.5; q.shape = body; q.collision_mask = 1; var start := Vector2i(0, 8); var from := {start: start}; var high := {start: 0.0}; var todo: Array[Vector2i] = [start]; var i := 0
	while i < todo.size():
		var c := todo[i]; i += 1
		for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
			var o := c + d; if from.has(o) or absf(o.x * GRID) > r.wide * 0.5 or o.y > 9 or -o.y * GRID > r.deep: continue
			for y: float in [high[c], high[c] + 0.2, high[c] - 0.2]:
				if y < 0.0: continue
				q.transform = Transform3D(Basis(), in_(r, o, y + 0.87)); if not space().intersect_shape(q, 1).is_empty(): continue
				from[o] = c; high[o] = y; todo.append(o); break
	_high = high; return from
var _high := {}			# and how high one stands there, over the floor: there are low steps and stages
func way_from(r: NibbleShops.Room, from: Dictionary, c: Vector2i) -> Array[Vector3]:
	var out: Array[Vector3] = [in_(r, c)]
	while from[c] != c: c = from[c]; out.append(in_(r, c))
	return out


func part_rooms() -> void:
	var h := main.human; var w := h.way_out; var rooms := main.muse_city.fun.shops.rooms; check(rooms.size() == 12, "twelve shops stand open", rooms.size())
	for i in rooms.size():
		if not mine_(i): continue
		var r := rooms[i]; var cells := floor_of(r); var high := _high; var there := cells.keys().filter(func(c: Vector2i) -> bool: return r.holds(in_(r, c, 0.3))); var shut := []; var bad := []; var moved := 0.0
		for k in there.size():
			var p := in_(r, there[k], high[there[k]] + 0.05); if not w._fits(p + Vector3.UP * 0.06): p.y += 0.12		# the floor of a stage may lie between two steps of floor_of
			if k % 6 == 0 and not w.has_one(p): shut.append(there[k])
			var q: Vector3 = main.muse_city.safe_start(p); moved = maxf(moved, q.distance_to(p)); var why := wrong(q, p); if why == "" and k % 30 == 0 and w.good(q) == WayOut.HOME: why = "sent home"
			if why != "": bad.append("%s: %s" % [Town.round_(p), why])
		check(there.size() > 40 and shut.is_empty(), "%s: from everywhere in there is a way into the street" % r.trade, shut if shut else "%d places" % there.size())
		check(bad.is_empty(), "%s: and a game saved anywhere in there begins on free ground" % r.trade, bad if bad else "%.1f m from there at most" % moved)
		var gone := []
		for k: int in [there.size() / 3, there.size() * 2 / 3, there.size() - 1]:		# pressed against whatever is nearest, and in the last corner running and jumping against the back wall
			w.forget(); w.crumbs.clear(); await place(h, in_(r, there[k], high[there[k]] + 0.1), r.global_rotation.y + PI); var at := h.global_position; var dir := -r.global_basis.z; var least := INF; var wild := k == there.size() - 1
			for d in (0 if wild else 16): var o := Vector3(cos(TAU * d / 16.0), 0, sin(TAU * d / 16.0)); var free := w._cast(at + Vector3.UP * 0.1, o); if free < least: least = free; dir = o
			for n in 840: h.puppet = {"move": dir, "run": int(wild), "jump": 0 if not wild else 2 if n % 160 == 100 else 1 if n % 160 > 100 and n % 160 < 130 else 0}; await get_tree().physics_frame; if h.state == Human.HOP and gone.is_empty(): gone.append("carried off from %s after %.1f s" % [Town.round_(at), n / 120.0])
			still(h); await ticks(60); if h.state != Human.WALK or wild and shop_at(h.global_position) != r: gone.append("%s -> %s, state %d" % [Town.round_(at), Town.round_(h.global_position), h.state])		# whoever slides along it and out of the door has left on their own feet
		check(gone.is_empty(), "%s: whoever pushes against something in there for seven seconds is not carried out" % r.trade, gone)


func part_shops() -> void:
	for i in 12:
		if not mine_(i): continue
		var r := main.muse_city.fun.shops.rooms[i]; var trade := r.trade; var cells := floor_of(r); var last: Vector2i = cells.keys().filter(func(c: Vector2i) -> bool: return r.holds(in_(r, c, 0.3)))[-1]; var out := way_from(r, cells, last); var h := main.human
		await place(h, out[0], r.global_rotation.y); main.duo.start(); await ticks(30); main.duo.stay = true; await place(main.duo.guest, out[mini(4, out.size() - 1)], r.global_rotation.y); var was := h.global_position; var in_there := shop_at(was) == r and shop_at(main.duo.guest.global_position) == r
		var at: Array = await again(); var now := main.human.global_position; var r2 := shop_at(now); var bad: String = "not written down" if at.is_empty() else "written down %s" % str(at) if Vector3(at[0], at[1], at[2]).distance_to(was) > 0.4 else "were not in there" if not in_there else ""
		if bad == "": bad = await both_go(was, out)
		check(bad == "", "%s: saved in the farthest corner, both of them get out into the street the next time" % trade, bad if bad else "%s -> %s, %s" % [Town.round_(was), Town.round_(now), "in the shop" if r2 != null and r2.trade == trade else "%.1f m before its door" % now.distance_to(r2.global_position if r2 else main.muse_city.fun.shops.shop(trade).global_position)]); main.duo.stay = false; main.duo.stop()


# ---- the seats -----------------------------------------------------------------------------------------------------
var _kinds := []
func kind_of(at: Vector3) -> String:
	if shop_at(at) != null: return "in a shop"
	if _kinds.is_empty():
		var sets: Dictionary = Data.read("city_dress/things").sets; var pieces: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/city_dress/pieces.json"))
		for k: String in sets:
			if not k.contains("bench") and (pieces.get(k, {}).get("seats", []) as Array).is_empty(): continue
			var l: Array = sets[k]; for i in range(0, l.size(), 5): _kinds.append([k, Vector3(l[i], l[i + 1], l[i + 2])])
	var best := ["?", Vector3.INF]; for q: Array in _kinds: if (q[1] as Vector3).distance_squared_to(at) < (best[1] as Vector3).distance_squared_to(at): best = q
	return best[0]
func seat_things() -> Array[NibbleTalk.Thing]:
	var all: Array[NibbleTalk.Thing] = []; for l: Array in main.muse_city.fun.talk._grid.values(): for t: NibbleTalk.Thing in l: if t.kind == "seat": all.append(t)
	return all
## Somewhere one can stand and reach that seat from, or INF.
func before(t: NibbleTalk.Thing) -> Vector3:
	for q: Vector3 in [t.seat[2], t.at + t.out() * 0.9, t.at + t.out().cross(Vector3.UP) * 0.9, t.at - t.out().cross(Vector3.UP) * 0.9, t.at - t.out() * 1.0]:
		var f := Town.floor_at(space(), q, 0.7, 1.2); if not f.is_empty() and f.normal.y > 0.8 and Town.fits(space(), f.position, 0.28) and main.human.way_out.has_one(f.position): return f.position
	return Vector3.INF


func part_benches() -> void:
	var bad := []; var n := 0; var kinds := {}; var most := 0.0
	for t in seat_things():
		var p := before(t); if not p.is_finite(): continue
		n += 1; var q: Vector3 = main.muse_city.safe_start(p); var why := wrong(q, p); if why == "" and n % 20 == 0 and main.human.way_out.good(q) == WayOut.HOME: why = "sent home"
		most = maxf(most, q.distance_to(p)); if why != "": bad.append("%s %s -> %s: %s" % [kind_of(t.at), Town.round_(p), Town.round_(q), why])
		var k := kind_of(t.at) + (" on a roof" if p.y > 5.5 and DressPark.inside(p.x, p.z) <= 0.0 else ""); if not kinds.has(k): kinds[k] = [t.at, p]
	check(n > 300 and bad.is_empty(), "whoever saved while sitting begins on free ground, whatever seat it was", bad if bad else "%d seats of %d kinds, %.1f m from there at most" % [n, kinds.size(), most]); var i := -1
	for k: String in kinds:
		i += 1; if not mine_(i): continue
		var h := main.human; var at: Vector3 = kinds[k][0]; var p: Vector3 = kinds[k][1]; await place(h, p + Vector3.UP * 0.05, atan2(at.x - p.x, at.z - p.z)); await ticks(130); var stood := h.global_position; var t: NibbleTalk.Thing = null; for s in seat_things(): if s.at.distance_to(at) < 0.05: t = s
		var asked := offer(h); if asked.ends_with(main.muse_city.fun.talk.ask(t)): press(h)
		else: main.muse_city.fun.talk._sit(h, t)		# somebody or something else is nearer
		await ticks(60); var sat := h.state == Human.SIT; var got: Array = await again(); var q := main.human.global_position; var free := not Human.all.any(func(o: Human) -> bool: return o.state == Human.SIT)
		var why: String = "did not sit" if not sat else "not written down" if got.is_empty() else "%s written down, stood at %s" % [str(got), Town.round_(stood)] if Vector3(got[0], got[1], got[2]).distance_to(stood) > 1.6 else "still sits" if not free else ""; if why == "": why = await both_go(stood, _out_of(stood))
		check(why == "", "saved on a seat (%s): both of them stand beside it the next time, and walk away" % k, why if why else "%s -> %s" % [Town.round_(stood), Town.round_(q)]); main.duo.stay = false; main.duo.stop()
func _out_of(p: Vector3) -> Array[Vector3]:
	var r := shop_at(p); var none: Array[Vector3] = []; if r == null: return none
	var cells := floor_of(r); var best := Vector2i(0, 8); for c: Vector2i in cells: if in_(r, c).distance_to(p) < in_(r, best).distance_to(p): best = c
	return way_from(r, cells, best)


# ---- up on the roofs -----------------------------------------------------------------------------------------------
## Far from every lift and landing, and level for a step all round.
func _alone(p: Vector3) -> bool:
	for q in MuseCityConfig.landings: if Town.flat(q).distance_to(Town.flat(p)) < 40.0: return false
	for i in 8:
		var f := Town.floor_at(space(), p + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 0.8, 0.5, 0.5); if f.is_empty() or absf(f.position.y - p.y) > 0.06: return false
	return true
func part_roofs() -> void:
	var gen := main.muse_city.gen; var bad := []; var n := [0, 0]; var stays := 0; var low := Vector3.INF; var high := Vector3.INF; var most := 0.0
	for x in range(-820, -238, 3): for z in range(-752, -252, 3):
		var hit := space().intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 235, z), Vector3(x, 5.6, z), 1)); if hit.is_empty() or hit.normal.y < 0.97 or DressPark.inside(x, z) > 0.0 or not main.muse_city._room(hit.position): continue
		var p: Vector3 = hit.position; var top := MuseCityConfig.landing(p); n[int(top)] += 1; var q: Vector3 = main.muse_city.safe_start(p); var why := wrong(q, p); if why == "" and (n[0] + n[1]) % 25 == 0 and main.human.way_out.good(q) == WayOut.HOME: why = "sent home"
		stays += int(q.distance_to(p) < 0.3); most = maxf(most, Town.flat(q).distance_to(Town.flat(p))); if why != "": bad.append("%s -> %s: %s" % [Town.round_(p), Town.round_(q), why])
		if not top and (p.y < 14.0 and not low.is_finite() or p.y > 24.0 and not high.is_finite()) and _alone(p):
			if p.y < 14.0 and not low.is_finite(): low = p
			if p.y > 24.0 and not high.is_finite(): high = p
	check(n[0] > 200 and n[1] > 100 and bad.is_empty(), "whoever saved on a roof begins on free ground", bad if bad else "%d places on roofs with a lift or a landing, %d on others; %d go on where they were, the rest at most %.0f m to the side" % [n[1], n[0], stays, most])
	var gates := []; for i in gen.elevators.size(): await place(main.human, gen.elevators[i]._landing(true) + Vector3.UP * 0.1); var p := main.human.global_position; var q: Vector3 = main.muse_city.safe_start(p); if q.distance_to(p) > 0.3 or main.human.way_out.good(q).distance_to(p) > 0.3: gates.append("lift %d: %s -> %s" % [i, Town.round_(p), Town.round_(q)])
	check(gates.is_empty(), "whoever saved before the upper gate of a lift goes on there", gates if gates else "%d lifts" % gen.elevators.size())
	var e := gen.elevators[2]; var pads: Array = gen.helipads.filter(func(q: Dictionary) -> bool: return q.pos.y > 8.0); var cases := [["a roof with a lift", e._landing(true) + Vector3.UP * 0.1, true], ["the roof of the Skyglass Hall", gen.elevators[15].roof_pos, true], ["a roof where helicopters land", pads[0].pos + Vector3(2.5, 0, 1.0), true], ["a low flat roof", low, false], ["a high flat roof", high, false]]
	for i in cases.size():
		if not mine_(i): continue
		var c: Array = cases[i]; var h := main.human; if not (c[1] as Vector3).is_finite(): check(false, "there is " + c[0]); continue
		await place(h, (c[1] as Vector3) + Vector3.UP * 0.1); var was := h.global_position; var stood := h.is_on_floor() and was.distance_to(c[1]) < 1.0; var at: Array = await again(); var now := main.human.global_position; var why: String = "one does not stand there: %s" % Town.round_(was) if not stood else "not written down" if at.is_empty() else "%s written down" % str(at) if Vector3(at[0], at[1], at[2]).distance_to(was) > 0.4 else ""
		if why == "": why = await both_go(was)
		if why == "" and c[2] and absf(now.y - was.y) > 1.0: why = "one is no longer up there: %s" % Town.round_(now)
		if why == "" and i < 2:
			var lift := main.muse_city.gen.elevators[2 if i == 0 else 15]; var g := main.duo.guest; h = main.human
			for who: Human in [h, g]: var d := await go(who, lift._landing(true) + lift._way(Vector3(0.0 if who == h else 0.7, 0, 0)), 0.5, 20.0); if d > 0.9: why = "player %d does not get to the lift, %.1f m short" % [who.player + 1, d]
			if why == "": var on := await board(h, lift, true); press(g); await until(func() -> bool: return h.city_lift == null and g.city_lift == null, 6000); await ticks(30); if not on or h.global_position.y > 6.0 or g.global_position.y > 6.0: why = "the lift does not take them down: %s and %s" % [Town.round_(h.global_position), Town.round_(g.global_position)]
		check(why == "", "saved on %s: %s" % [c[0], "both go on up there" + (" and ride down" if i < 2 else "") if c[2] else "both go on before the house"], why if why else "%s -> %s" % [Town.round_(was), Town.round_(now)]); main.duo.stay = false; main.duo.stop()
