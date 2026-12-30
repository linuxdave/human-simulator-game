extends "res://tests/run_tests.gd"
## What stands in the streets of New Nibbling can be knocked over: with a real car, driven with the stick. No picture is needed.
##   Godot --headless --fixed-fps 60 --path . res://tests/v26/clutter.tscn -- --test-save [--only clutter_bin]

const Town := preload("res://tests/city_v24/town.gd")
var all_: Array[MuseRoadCar] = []
var heard: Array = []			# what Rumble.knocked has told: [kind, who, where]

func rum() -> Rumble: return Rumble.now
func cells() -> DressCells: return rum().cells
func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call(): return true
		await ticks(1)
	return f.call()


## Who has nothing to do with it stands still meanwhile, so that time passes faster.
func quiet() -> void:
	for n: Node in [main.crowd, main.farm, main.jungle, main.get_node_or_null("Landfill"), main.world.get_node_or_null("Landfill"), main.muse_city.missions]: if n: n.process_mode = Node.PROCESS_MODE_DISABLED
	Town.hush(main.muse_city.traffic); if not rum().knocked.is_connected(_heard): rum().knocked.connect(_heard)
	heard.clear(); rum().whole()
func _heard(kind: String, who: Human, where: Vector3) -> void: heard.append([kind, who, where])
func people(on: bool) -> void: main.muse_city.people.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
func second() -> Human:
	if not main.duo.on(): main.duo.start(); await ticks(4)
	main.duo.guest.puppet = { "move": Vector3.ZERO }; return main.duo.guest


## A car from the kerb of the city with somebody at the wheel.
func car(who: Human, nth := 0) -> MuseRoadCar:
	while all_.size() <= nth: all_.append(null)
	if not is_instance_valid(all_[nth]): all_[nth] = Town.from_kerb(main.muse_city.traffic.kerb, MuseBridge.PATH[-1], nth)
	var c := all_[nth]; c._parked = false; c.set_physics_process(true)
	if who.city_car != c: who.puppet = { "move": Vector3.ZERO }; await ticks(4); who.put(c._door_pos(who) + Vector3.UP * 0.3); await until(func() -> bool: return c.can_use(who), 200); c.use(who); await until(func() -> bool: return who.city_car == c and c._entry.is_empty(), 400)
	return c
func set_down(c: MuseRoadCar, t: Transform3D) -> void: c.global_transform = t; c.speed = 0.0; c.velocity = Vector3.ZERO; c.nose = 0.0; c.bank = 0.0; c._idle = 0.0; c._against = 0; c.reset_physics_interpolation()
func floor_at(p: Vector3) -> float: var r := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 1.5, 1)); return NAN if r.is_empty() or r.normal.y < 0.9 else float(r.position.y)


## Which thing a solid shape belongs to that something has met; null if it cannot be knocked over.
var _owner := {}
func whose(r: Dictionary) -> DressCells.Thing:
	if _owner.is_empty(): for list: Array in cells()._near.values(): for th: DressCells.Thing in list: for o in th.owners: _owner[[th.body, o]] = th
	var b := r.collider as StaticBody3D; return _owner.get([b, b.shape_find_owner(r.shape)]) if b else null
## Things of a kind that a car can get at, with so many metres to gather speed, and so many beyond it where only such things are in the way as can be knocked over: [thing, where the car starts]. rough: other such things may stand in the way, too, and a wall right behind it.
func run_ups(kind: String, long: float, most := 1, beyond := 0.0, wants := Callable(), rough := false) -> Array:
	var out := []; var space := main.get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); var s := BoxShape3D.new(); s.size = Vector3(2.0, 0.8, 4.4); q.shape = s; q.collision_mask = 1 | 4
	for list: Array in cells()._near.values(): for th: DressCells.Thing in list:
		if th.kind != kind or th.gone or wants.is_valid() and not wants.call(th): continue
		for i in 24:
			var yaw := TAU * i / 24.0; var way := Vector3(-sin(yaw), 0, -cos(yaw)); var good := true; var foot := Vector3(th.mid.x, th.at.origin.y + 0.4, th.mid.z); var y0 := floor_at(foot - way * long); if is_nan(y0) or absf(y0 - th.at.origin.y) > 0.35: continue
			for k in range(-int(beyond), int(long) + 1):
				var p := foot - way * k; if absf(k) > 2: var y := floor_at(p); if is_nan(y) or absf(y - y0) > 0.22: good = false; break
				q.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y0 + 0.72, p.z)); if k > -1 and k < (2 if rough else 1): continue
				for r in space.intersect_shape(q, 12): var o := whose(r); if o == null or k > 0 and o != th and (not rough or k > int(long) - 1): good = false; break
				if not good: break
			if good: out.append([th, Transform3D(Basis(Vector3.UP, yaw), Vector3(th.mid.x, y0 + 0.04, th.mid.z) - way * long)]); break
		if out.size() >= most: return out
	return out


## Drives straight on, full on the gas, until something is true.
func drive_on(who: Human, f: Callable, most := 600) -> bool: who.puppet = { "drive": Vector2(0, -1) }; var r := await until(f, most); who.puppet = { "drive": Vector2.ZERO }; return r
func fallen(th: DressCells.Thing) -> Rumble.Fallen: return rum()._of.get(th)
func is_hit(th: DressCells.Thing) -> bool: var f := fallen(th); return f != null and f.touched
## With a window one can also ask the picture itself where it stands; without one there is no picture.
func seen_at(th: DressCells.Thing) -> Transform3D: return th.crowd.get_instance_transform(th.i) if DisplayServer.get_name() != "headless" else Transform3D()
func solid(th: DressCells.Thing, on: bool) -> bool: return Array(th.owners).all(func(o: int) -> bool: return th.body.is_shape_owner_disabled(o) != on)
## In how many ways one can ask something of it.
func asks(th: DressCells.Thing) -> int:
	var n := 0; for l: Array in main.muse_city.fun.talk._grid.values(): for t: NibbleTalk.Thing in l: if t.far > 0.0 and t.at.distance_to(th.mid) < 1.3: n += 1
	return n
## All of the street as it should be: nothing hidden, nothing twice, every body back on the heap.
func all_whole(what: String) -> void:
	var gone := 0; var open := 0; for list: Array in cells()._near.values(): for th: DressCells.Thing in list: if th.gone: gone += 1
	for list: Array in cells()._near.values(): for th: DressCells.Thing in list: if not solid(th, true): open += 1
	ok(gone == 0 and open == 0, "%s: %d things still gone, %d without their shapes" % [what, gone, open]); ok(rum().spare.size() == Rumble.BITS and rum().heap.all(func(b: RumbleBit) -> bool: return not b.used and not b.visible and b.collision_layer == 0), "%s: %d of %d bodies are back" % [what, rum().spare.size(), Rumble.BITS]); ok(rum().fallen.is_empty() and rum()._of.is_empty() and rum().litter.is_empty(), "%s: and nothing is remembered" % what)


## A bin: it flies, its lid too, and at least eight pieces of rubbish come out. Nobody can rummage in it meanwhile. Then it stands there again exactly as before.
func test_clutter_bin() -> void:
	quiet(); people(false); var c := await car(h); var up := run_ups("town/paris_trashcan_01a_1", 13.0); if not ok(up.size() > 0, "a bin one can get at"): return
	var th: DressCells.Thing = up[0][0]; var mine := seen_at(th); set_down(c, up[0][1]); await ticks(6); ok(not th.gone and solid(th, true), "it stands")
	var had := asks(th); var took: Array[int] = []; var gone_at := -1; var t0 := Time.get_ticks_usec(); h.puppet = { "drive": Vector2(0, -1) }; var hit := false
	for i in 500:
		await ticks(1); var now_ := Time.get_ticks_usec(); took.append(now_ - t0); t0 = now_; if gone_at < 0 and th.gone: gone_at = i
		if is_hit(th): hit = true; break
	h.puppet = { "drive": Vector2.ZERO }; await ticks(1); took.append(Time.get_ticks_usec() - t0); var usual := took.duplicate(); usual.sort(); if gone_at >= 0: note("a tick takes %d us as a rule, %d at the longest before, %d when it comes loose, %d and %d at the hit;" % [usual[usual.size() / 2], took.slice(10, maxi(gone_at - 2, 11)).max(), took.slice(maxi(gone_at - 1, 0), gone_at + 3).max(), took[-2], took[-1]])
	var f := fallen(th); if not ok(hit, "it has been hit, car at %.1f m/s, %.1f m away" % [c.speed, c.global_position.distance_to(th.mid)]): return
	note("hit at %.1f m/s, look %d us, hit %d us, swap %d us" % [c.speed, rum().spent.get("look", 0), rum().spent.get("hit", 0), rum().spent.get("swap", 0)])
	ok(th.gone and th.owners.size() > 0 and solid(th, false), "its picture and its solid shape are gone"); ok(DisplayServer.get_name() == "headless" or seen_at(th).basis.get_scale().x < 0.01, "not doubled"); ok(had > 0 and asks(th) < had, "nobody can rummage in it: %d, before %d" % [asks(th), had]); await ticks(20)
	for b in f.bits: note("%s %.1f kg goes %.1f m/s" % [b.part.name, b.mass, b.linear_velocity.length()])
	ok(f.bits.any(func(b: RumbleBit) -> bool: return b.linear_velocity.length() > 5.0), "it flies"); ok(heard.filter(func(q: Array) -> bool: return q[0] == th.kind and q[1] == h and q[2].distance_to(th.mid) < 2.0).size() == 1, "told once: %s" % [heard])
	await ticks(120); var n := rum().litter.size(); note("rubbish %d, moving %d" % [n, rum().moving]); ok(n >= 8, "at least eight pieces of rubbish")
	ok(rum().litter.all(func(b: RumbleBit) -> bool: return b.global_position.y > th.mid.y - th.half.y - 0.4), "none of it falls through the ground"); rum().whole(); ok(seen_at(th) == mine and not th.gone and solid(th, true) and asks(th) == had, "back exactly as before"); all_whole("bin")


## What is light flies, what is heavy is pushed, and the car feels the difference.
func test_clutter_weight() -> void:
	quiet(); people(false); var c := await car(h); var speeds := {}; var cost := {}
	for kind: String in ["cafe_a", "cones", "crates_b", "bench_long"]:
		var up := run_ups(kind, 14.0, 1, 5.0); if up.is_empty(): up = run_ups(kind, 14.0)
		if not ok(up.size() > 0, "%s: one can get at it" % kind): continue
		var th: DressCells.Thing = up[0][0]; set_down(c, up[0][1]); await ticks(6); var before := 0.0; h.puppet = { "drive": Vector2(0, -1) }
		for i in 500:
			if is_hit(th): break
			before = c.speed; await ticks(1)
		if not ok(is_hit(th), "%s has been hit, car at %.1f m/s, %.1f m away" % [kind, c.speed, c.global_position.distance_to(th.mid)]): continue
		await ticks(3); cost[kind] = before - c.speed; var most := 0.0; await ticks(20); h.puppet = { "drive": Vector2.ZERO }; for b in fallen(th).bits: if b.part.sort != "stay": most = maxf(most, b.linear_velocity.length())
		speeds[kind] = most; note("%s hit at %.1f, costs %.2f, fastest part %.1f;" % [kind, before, cost[kind], most]); await ticks(30); rum().whole(); ok(not th.gone, "%s is back" % kind)
	ok(speeds.get("cones", 0.0) > speeds.get("bench_long", 99.0), "a cone flies faster than a bench"); ok(cost.get("cones", 9.0) < 0.6 and cost.get("bench_long", 0.0) > cost.get("cones", 9.0), "and costs the car less"); all_whole("weight")


## A letter box full of letters and a market stall with everything that lies on it. The car feels both of them, and afterwards every single thing lies where it lay.
func test_clutter_market() -> void:
	quiet(); people(false); var c := await car(h)
	for q: Array in [["post_a", 3, 10], ["stall_odds", 30, 0]]:
		var kind: String = q[0]; var up := []; for w: Array in [[14.0, 4.0], [10.0, 0.0], [7.0, 0.0]]: up = run_ups(kind, w[0], 1, w[1]); if up.size(): break
		if not ok(up.size() > 0, "%s: one can get at it" % kind): continue
		var th: DressCells.Thing = up[0][0]; var t: Transform3D = up[0][1]; var mine := seen_at(th); set_down(c, t); c.speed = 8.0; c.velocity = -t.basis.z * 8.0; h.puppet = { "drive": Vector2(0, -1) }; var before := 8.0
		for i in 400:
			if is_hit(th): break
			before = c.speed; await ticks(1)
		if not ok(is_hit(th), "%s has been hit, car at %.1f m/s, %.1f m away" % [kind, c.speed, c.global_position.distance_to(th.mid)]): continue
		await ticks(4); var cost := before - c.speed; await ticks(90); h.puppet = { "drive": Vector2.ZERO }; await ticks(60); var went := fallen(th).bits.filter(func(b: RumbleBit) -> bool: return b.position.distance_to(b.home.origin) > 0.3).size(); var n := rum().litter.size()
		note("%s hit at %.1f, costs %.2f, %d of %d parts went elsewhere, %d came out;" % [kind, before, cost, went, fallen(th).bits.size(), n]); ok(cost > 0.3 and cost < before * 0.6, "%s: the car feels it, and drives on" % kind); ok(went >= int(q[1]), "%s comes apart" % kind); ok(n >= int(q[2]), "%s: letters everywhere" % kind)
		rum().whole(); ok(not th.gone and solid(th, true) and seen_at(th) == mine, "%s is back" % kind)
	all_whole("market")


## Somebody sits there and drinks coffee. They are up in time, nothing hits them, and nobody sits down on a chair that is not there. The other player, who sits there too, hops off it.
func test_clutter_cafe() -> void:
	quiet(); var folk := rum().folk; var c := await car(h); var g := await second(); var crowd := main.muse_city.people; crowd.settle(); people(true)
	var up := run_ups("cafe_a", 14.0, 1, 0.0, func(th: DressCells.Thing) -> bool: return th.seats.size() >= 2 and Array(th.seats).all(func(i: int) -> bool: return not folk._seat(i).is_empty())); if not ok(up.size() > 0, "a café table one can get at"): return
	var th: DressCells.Thing = up[0][0]; var a := folk._seat(th.seats[0]); var b := folk._seat(th.seats[1]); set_down(c, up[0][1]); await ticks(30); for s: Dictionary in [a, b]: if s.by is MuseCitizen: (s.by as MuseCitizen).vanish()
	var p: MuseCitizen = crowd.people.filter(func(q: Person) -> bool: return q is MuseCitizen and not FriendRoster.safe(q) and not q.d.has("own"))[0]; p.let_go(); p.turn_up(a.off, 0.0); p.sit(a, true); g.put(b.off + Vector3.UP * 0.1); await ticks(4)
	for l: Array in main.muse_city.fun.talk._grid.values(): for t: NibbleTalk.Thing in l: if t.kind == "seat" and t.at.distance_to(b.at) < 0.1: main.muse_city.fun.talk._sit(g, t)
	await ticks(10); ok(p.state == Person.SIT and g.state == Human.SIT, "both sit there: %d, %d" % [p.state, g.state]); var hit := await drive_on(h, func() -> bool: return is_hit(th), 500); if not ok(hit, "it has been hit, car at %.1f m/s, %.1f m away" % [c.speed, c.global_position.distance_to(th.mid)]): return
	note("%s, says \"%s\"; the other one: %d, up %.1f m/s" % [p.state, p._say.text if p._say else "", g.state, g.velocity.y]); ok(p.state in [Person.DODGE, Person.FLY] and a.by == rum(), "whoever sat there is up, and the chair is nobody's"); ok(g.state == Human.WALK and b.by == rum(), "the other player too, and the car has missed them"); await ticks(120); await until(func() -> bool: return g.state == Human.WALK and g.is_on_floor(), 600)
	note("then %s, %.1f m away; the player %s" % [p.state, p.global_position.distance_to(th.mid), g.state]); ok(p.state in [Person.WATCH, Person.PAUSE, Person.STROLL, Person.RISE], "they are well"); ok(g.state == Human.WALK, "and so is the player"); rum().whole(); ok(a.by == null and b.by == null, "one can sit there again"); all_whole("café"); main.duo.stop(); await ticks(4)


func on_the_move() -> int: return rum().heap.filter(func(b: RumbleBit) -> bool: return b.used and b.visible and not b.freeze and not b.sleeping and b.part.sort != "stay").size()
## Forty things at once, over and over: there is never more of it than there may be, and all of it is gone in the end.
func test_clutter_limits() -> void:
	quiet(); people(false); var worst := 0; var most := 0; var slow := 0; var n := 0; var spots: Array[Vector3] = []
	for list: Array in cells()._near.values(): if list.size() >= 5: spots.append((list[0] as DressCells.Thing).mid)
	var mid := Vector3.ZERO; var best := 0
	for p in spots: var k := spots.filter(func(q: Vector3) -> bool: return q.distance_to(p) < 110.0).size(); if k > best: best = k; mid = p
	spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(mid) < b.distance_to(mid)); h.put(mid + Vector3(0, 40, 0)); h.puppet = { "move": Vector3.ZERO }
	for i in mini(spots.size(), 70):		# one after the other, until it really are forty: how many come loose at once depends on what still flies about
		if heard.size() >= 42: break
		rum().blast(spots[i], 9.0, 14.0, h); for k in 24: await ticks(1); most = maxi(most, on_the_move()); var used := rum().heap.filter(func(b: RumbleBit) -> bool: return b.used).size(); worst = maxi(worst, used); n = maxi(n, rum().fallen.size())
	for i in 240:
		var t0 := Time.get_ticks_usec(); rum()._physics_process(1.0 / 120.0); slow = maxi(slow, Time.get_ticks_usec() - t0); await ticks(1); var used := rum().heap.filter(func(b: RumbleBit) -> bool: return b.used).size(); worst = maxi(worst, used); most = maxi(most, on_the_move()); n = maxi(n, rum().fallen.size())
	note("%d things down, %d told, %d bodies in use, up to %d on the move, slowest tick %d us" % [n, heard.size(), worst, most, slow]); ok(heard.size() >= 40, "forty things"); ok(worst <= Rumble.BITS and n <= Rumble.FALLEN and most <= Rumble.MOVING and rum().spare.size() + worst >= Rumble.BITS, "within the limits"); ok(rum().heap.filter(func(b: RumbleBit) -> bool: return b.used).size() + rum().spare.size() == Rumble.BITS, "every body is accounted for")
	rum().whole(); all_whole("limits")


## A car that only stands beside a chair, with somebody in it who does nothing, leaves the chair in peace.
func test_clutter_parked() -> void:
	quiet(); people(false); var c := await car(h); var up := run_ups("cafe_a", 9.0); if not ok(up.size() > 0, "a café"): return
	var th: DressCells.Thing = up[0][0]; var t: Transform3D = up[0][1]; var way := -t.basis.z; t.origin = Vector3(th.mid.x, t.origin.y, th.mid.z) - way * (2.1 + 0.02 + absf(th.at.basis.x.normalized().dot(way)) * th.half.x + absf(th.at.basis.z.normalized().dot(way)) * th.half.z)
	set_down(c, t); h.puppet = { "drive": Vector2.ZERO }; await ticks(1200); ok(not th.gone and heard.is_empty() and rum().fallen.is_empty(), "nothing has happened: %s" % [heard]); ok(absf(c.speed) < 0.05, "the car stands")


## Two players in two places, and what one of them does is nobody else's fault. When one of them goes, the street is whole.
func test_clutter_two() -> void:
	quiet(); people(false); var g := await second(); var c := await car(h); var d := await car(g, 1); var up := run_ups("cones", 13.0); var other := run_ups("cafe_a", 13.0); if not ok(up.size() > 0 and other.size() > 0, "a cone and a café"): return
	var a: DressCells.Thing = up[0][0]; var b: DressCells.Thing = other[0][0]; set_down(c, up[0][1]); set_down(d, other[0][1]); await ticks(6); h.puppet = { "drive": Vector2(0, -1) }; g.puppet = { "drive": Vector2(0, -1) }
	var both := await until(func() -> bool: return is_hit(a) and is_hit(b), 700); h.puppet = { "drive": Vector2.ZERO }; g.puppet = { "drive": Vector2.ZERO }; if not ok(both, "both have been hit"): return
	ok(fallen(a).who == h and fallen(b).who == g, "each by the one who drove there, %.0f m apart" % a.mid.distance_to(b.mid)); await ticks(30); c.speed = 0.0; d.speed = 0.0; main.duo.stop(); await ticks(6); ok(not a.gone and not b.gone, "somebody has gone: the street is whole"); all_whole("two")


## At a run one takes a chair along, and with a bang all of it goes.
func test_clutter_foot() -> void:
	quiet(); people(false); if h.city_car: var c := h.city_car; c.detach(h); await ticks(10)
	var up := run_ups("cafe_a", 7.0); if not ok(up.size() > 0, "a café"): return
	var th: DressCells.Thing = up[0][0]; var way: Vector3 = -(up[0][1] as Transform3D).basis.z; h.put((up[0][1] as Transform3D).origin + Vector3.UP * 0.1); await ticks(20); h.puppet = { "move": way, "run": 1 }; var hit := await until(func() -> bool: return is_hit(th), 300); note("on foot at %.1f m/s, %.1f m away" % [h.velocity.length(), h.global_position.distance_to(th.mid)]); ok(hit, "at a run"); h.puppet = { "move": Vector3.ZERO }
	if hit: ok(fallen(th).who == h, "and it was them"); await ticks(12); all_ok_fast(th, 1.5)
	await until(func() -> bool: return h.velocity.length() < 0.05 and h.is_on_floor(), 300); h.put(h.global_position - way * 3.0 + Vector3.UP * 0.1); await ticks(60)		# back where the ground is free, and a tin put down there
	var tin := rum().spill(RumbleParts.named("dump", "one_soda"), Transform3D(Basis(), h.global_position - way * 1.4 + Vector3.UP * 0.1), Vector3.ZERO); await until(func() -> bool: return tin.linear_velocity.length() < 0.02, 500); await ticks(30); var lay := tin.global_position; await ticks(60)
	ok(tin.global_position.distance_to(lay) < 0.03, "a tin lies still as long as nobody comes: %.2f m" % tin.global_position.distance_to(lay)); h.puppet = { "move": ((lay - h.global_position) * Vector3(1, 0, 1)).normalized() * 0.6 }; var near := await until(func() -> bool: return tin.global_position.distance_to(lay) > 0.05, 200); var gap := Vector2(h.global_position.x - lay.x, h.global_position.z - lay.z).length(); await ticks(90); h.puppet = { "move": Vector3.ZERO }
	note("kicks a tin %.1f m, from %.2f m away" % [tin.global_position.distance_to(lay), gap]); ok(near and gap < 0.9 and tin.global_position.distance_to(lay) > 0.5, "one can kick a tin")
	rum().whole(); heard.clear(); var n := rum().wake(th.mid, 1.0); await ticks(24); ok(n > 0 and th.gone and not is_hit(th), "it can be woken"); ok(fallen(th) != null and fallen(th).bits.all(func(b: RumbleBit) -> bool: return b.position.distance_to(b.home.origin) < 0.001 and b.freeze), "and stands as if nothing had happened"); await ticks(120); ok(not th.gone, "and nobody has noticed"); rum().blast(th.mid + Vector3(0.5, 0.1, 0.4), 6.0, 12.0, h); await ticks(6); ok(is_hit(th), "a bang takes it along"); all_ok_fast(th); rum().whole(); all_whole("on foot")
func all_ok_fast(th: DressCells.Thing, least := 4.0) -> void:
	var v := 0.0; if fallen(th): for b in fallen(th).bits: v = maxf(v, b.linear_velocity.length())
	note("fastest part %.1f m/s" % v); ok(v > least, "and they fly")


## Off its foot goes the hydrant, and up goes whoever steps into the water.
func test_clutter_water() -> void:
	quiet(); people(false); var c := await car(h); var up := run_ups("hydrant_a", 15.0, 1, 3.0); if up.is_empty(): up = run_ups("hydrant_b", 15.0)
	if not ok(up.size() > 0, "a hydrant one can get at"): return
	var th: DressCells.Thing = up[0][0]; set_down(c, up[0][1]); await ticks(6); var hit := await drive_on(h, func() -> bool: return is_hit(th), 500); if not ok(hit, "it has been hit, car at %.1f m/s" % c.speed): return
	note("hit at %.1f m/s" % c.speed); await ticks(60); if not ok(rum().waters.size() == 1, "there is water"): return
	c.detach(h); await ticks(10); h.put(rum().waters[0].global_position + Vector3(0.2, 0.3, 0.1)); h.puppet = { "move": Vector3.ZERO }; var high := 0.0; for i in 240: await ticks(1); high = maxf(high, h.global_position.y - th.mid.y)
	note("lifts %.1f m" % high); ok(high > 3.0, "it lifts"); rum().waters[0].t = RumbleWater.LONG + RumbleWater.DRY; await ticks(200); ok(rum().waters.is_empty() or not is_instance_valid(rum().waters[0]) or rum().waters[0].is_queued_for_deletion(), "somebody has turned it off"); ok(h.state == Human.WALK, "and down again"); rum().whole(); all_whole("water")


## Nobody is there to see it, and it has lain there long enough: it stands again. As long as somebody looks, it lies there.
func test_clutter_tidy() -> void:
	quiet(); people(false); var up := run_ups("cafe_a", 7.0); if not ok(up.size() > 0, "a café"): return
	if h.city_car: h.city_car.detach(h); await ticks(10)
	var th: DressCells.Thing = up[0][0]; h.put(th.mid + (up[0][1] as Transform3D).basis.z * 6.0 + Vector3.UP * 0.2); h.puppet = { "move": Vector3.ZERO }; await ticks(20); rum().blast(th.mid, 2.0, 5.0, h); await ticks(200); if not ok(is_hit(th), "it lies there"): return
	fallen(th).since -= Rumble.LATER + 100; await ticks(120); ok(is_hit(th), "somebody is near"); h.put(th.mid + Vector3(160, 30, 160)); await ticks(240); ok(not th.gone and fallen(th) == null, "nobody is there: it stands again"); rum().whole(); all_whole("tidy")


## Otto's friends are guests of honour. A street full of furniture flies past, and none of it stays with them, nor does any of it get into their shops.
func test_clutter_friends() -> void:
	quiet(); people(false); if h.city_car: h.city_car.detach(h); await ticks(10)
	var shops := FriendShops.now; if not ok(shops != null and shops.keepers.size() == 6, "six friends in six shops"): return
	for id: String in ["roland", "otto"]:
		var r: NibbleShops.Room = shops.rooms[id]; var k: FriendKeeper = shops.keepers[id]; var before := r.global_transform * Vector3(0, 0.1, 3.2); h.put(before); h.puppet = { "move": Vector3.ZERO }; await ticks(200); var stood := k.global_transform; var n := 0
		for i in 14: var p := RumbleParts.kind("cafe_a").parts[i % 3] if i % 2 else RumbleParts.rubbish(rum()._r); var b := rum().spill(p, r.global_transform * Transform3D(Basis(), Vector3(-1.6 + 0.24 * i, 1.0 + 0.1 * (i % 5), 1.6)), r.global_basis * Vector3(0, 2.0, -11.0)); if b: n += 1
		rum().folk.look_round(1.0); await ticks(300); var in_ := rum().litter.filter(func(b: RumbleBit) -> bool: return r.holds(b.global_position)).size(); note("%s: %d thrown at the door, %d inside" % [id, n, in_]); ok(in_ == 0, "%s's shop stays clear" % id); ok(k.global_position.distance_to(stood.origin) < 0.01 and k.state != Person.FLY, "%s has not even blinked" % id); rum().whole()
	var f := shops.keepers["roland"] as FriendKeeper; f.visible = true; rum().folk.look_round(1.0); ok(rum().folk.friends.has(f), "it knows them"); for i in 5: rum().spill(RumbleParts.rubbish(rum()._r), Transform3D(Basis(), f.global_position + Vector3(0.1 * i - 0.2, 1.9, 0.15)), Vector3.ZERO)
	await ticks(300); var on := rum().litter.filter(func(b: RumbleBit) -> bool: var d := b.global_position - f.global_position; return Vector2(d.x, d.z).length() < 0.5).size(); ok(on == 0, "nothing stays on them: %d" % on); rum().whole(); all_whole("friends")
