extends "res://tests/v20_review/base.gd"
## Nobody stays stuck.
## --part pens     a hole is built round them: small, narrow, deep, a whole yard, a closed box, one with a gap; on foot, on the scooter, in the water
##        two      both players at once, one of the two, and hops that something interrupts
##        calm     what one can push against for a long time without being in a hole [--lane 0/2]
##        start    a saved game that begins where the older world had its traps
##        pockets  --list <file of traps.gd> [--lane 0/4]: a real body dropped into every place without a way out that the search found
##        places   --list <file of traps.gd> [--lane 0/4]: none of the good places may be taken for a hole
##        saved    --list <file of traps.gd, made in an older world> [--lane 0/4]: wherever the game was saved in there, it begins on firm ground with a way out,
##                 and right there if one can still stand there
const SECONDS := 20.0		# the longest anybody may sit in a hole
const LAWN := Vector3(96.8, 13.4, 50.6)
## The biggest traps of 0.21.0: inside the hollow cliffs of the headland, and the pit in the northern hill. Whoever saved the game in there wakes up here.
const OLD_TRAPS := [[144.5, -0.48, 159.5], [138.5, -1.63, 101.5], [123.0, -0.84, 12.0], [134.5, 1.3, 111.5], [163.0, -1.32, 190.5], [150.0, -1.38, 168.0], [115.5, 1.82, 6.0], [150.0, 2.04, 58.5], [108.5, 9.15, 30.5], [138.0, 2.57, 93.5], [136.0, -1.59, 131.0], [137.5, 6.37, 158.0], [134.0, 2.01, 116.5], [137.0, -0.62, 138.5], [146.0, -0.45, 39.5], [146.5, 6.0, 58.0], [-105.2, 29.5, -141.4], [130.0, 5.55, 123.6], [66.4, 0.66, 58.2]]
var walls: Array[Node] = []
var toasts := []


func _ready() -> void:
	var part := arg("--part", "pens"); if part == "start": await boot("OUT", OLD_TRAPS[int(arg("--from", "0"))] + [0.0])
	else: await boot("OUT")
	await ticks(30); Bus.toast.connect(func(t: String, _k: String) -> void: toasts.append(t)); if part != "start": still(main.human)
	await call("part_" + part); done()


## Four walls round a place, `wide` metres apart inside; `gap` leaves one out, `lid` puts a roof on.
func pen(at: Vector3, wide := 2.0, high := 5.0, gap := false, lid := false) -> void:
	for i in (5 if lid else 4):
		if gap and i == 1: continue
		var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(wide + 0.8, high + 8.0, 0.4) if i < 4 else Vector3(wide + 0.8, 0.4, wide + 0.8); c.shape = s; b.add_child(c); main.world.add_child(b)
		b.global_transform = Transform3D(Basis(Vector3.UP, i * PI / 2.0), at + Vector3(sin(i * PI / 2.0), 0, cos(i * PI / 2.0)) * (wide * 0.5 + 0.2) + Vector3.UP * (high * 0.5 - 4.0)) if i < 4 else Transform3D(Basis(), at + Vector3.UP * (high + 0.2)); walls.append(b)
func clear() -> void:
	for w in walls: w.queue_free()
	walls.clear()


## A gutter four metres long between an upright wall and one that leans back thirty degrees, and a floor beside it one and a half metres up.
func trench(at: Vector3) -> void:
	for q: Array in [[Vector3(-0.2, 0.75, 0), 0.0, Vector3(0.4, 1.5, 4.0)], [Vector3.ZERO, -1.0, Vector3(0.4, 2.03, 4.0)], [Vector3(-2.2, 1.3, 0), 0.0, Vector3(4.0, 0.4, 6.0)], [Vector3(2.87, 1.3, 0), 0.0, Vector3(4.0, 0.4, 6.0)], [Vector3(0, 0.75, 2.2), 0.0, Vector3(3.0, 1.5, 0.4)], [Vector3(0, 0.75, -2.2), 0.0, Vector3(3.0, 1.5, 0.4)]]:
		var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = q[2]; c.shape = s; b.add_child(c); main.world.add_child(b); walls.append(b)
		if q[1] != 0.0: var tilt := Basis(Vector3.BACK, deg_to_rad(float(q[1]) * 30.0)); b.global_transform = Transform3D(tilt, at + Vector3.UP * 0.6 + tilt * Vector3(float(q[1]) * -0.2, 0.715, 0))
		else: b.global_transform = Transform3D(Basis(), at + Vector3.UP * 0.6 + (q[0] as Vector3))


## Somebody small who wants to get out: runs this way and that, and jumps now and then.
func fret(h: Human, n: int) -> void: var a := float(n / 90) * 2.4 + h.player; h.puppet = {"move": Vector3(sin(a), 0, cos(a)), "run": 1 if n / 90 % 2 else 0, "jump": 2 if n % 70 == 20 else 1 if n % 70 < 50 and n % 70 > 20 else 0}
func walk_here(h: Human, at: Vector3, from := 7.0) -> void:		# they come from somewhere: a few steps, so that there is something to go back to
	h.put(at + Vector3(-from, 0.3, 0)); h.puppet = {"move": Vector3.RIGHT}
	for i in 400:
		if h.global_position.x > at.x - 0.15: break
		await get_tree().physics_frame
	still(h); await ticks(20)
func outside(h: Human, at: Vector3, wide: float) -> bool: var d := h.global_position - at; return absf(d.x) > wide * 0.5 + 0.3 or absf(d.z) > wide * 0.5 + 0.3
func whole(h: Human, state := Human.WALK) -> bool: return h.state == state and h.collision_layer == (2 | 8) and h.collision_mask == (1 | 4 | (16 if state == Human.WALK else 0)) and h._leap.is_empty()
func near_enough(h: Human) -> bool: return h.camera.cam.global_position.distance_to(h.global_position) < 14.0


func part_pens() -> void:
	var p := main.human
	for q: Array in [["a small one", 2.0, 5.0, false], ["a narrow one", 0.8, 5.0, false], ["a deep one", 2.6, 8.0, false], ["a whole yard", 9.0, 5.0, false], ["a closed box", 3.0, 3.0, true]]:
		await walk_here(p, LAWN); var at := p.global_position; pen(at, q[1], q[2], false, q[3]); toasts.clear(); var n := 0; var top := 0.0; var most := 0.0; var was := at; var hop := 0; var began := -1
		while n < SECONDS * 120.0 and not (outside(p, at, q[1]) and p.state != Human.HOP and p.is_on_floor()):
			fret(p, n); await get_tree().physics_frame; n += 1; top = maxf(top, p.global_position.y - at.y); most = maxf(most, p.global_position.distance_to(was)); was = p.global_position; hop += 1 if p.state == Human.HOP else 0
			if p.way_out.looking and began < 0: began = n
		still(p); await ticks(30); await until(p.is_on_floor, 240); expect(outside(p, at, q[1]) and whole(p) and p.is_on_floor() and near_enough(p) and toasts.size() == 1, "out of a hole: %s" % q[0], "looked round after %.1f s, out after %.1f s, now %s from it, state %d, %s" % [began / 120.0, n / 120.0, (p.global_position - at).snappedf(0.1), p.state, toasts])
		expect(most < 0.5 and hop > 90 and (top > float(q[2]) - 1.0 or q[3]), "and in full view, over the top", "at most %.2f m in one tick, %.1f s in the air, %.1f m up" % [most, hop / 120.0, top]); clear(); await ticks(3)
	# a notch between two walls too steep to stand on, closed at both ends: one jump, without anybody's help
	await walk_here(p, LAWN); var mid := p.global_position; trench(mid); p.put(mid + Vector3(0.4, 2.2, 0)); still(p); await ticks(120); var stuck := not p.is_on_floor() and p.hung > 0.2; var low := p.global_position; toasts.clear(); var m := 0; var leapt := false
	while m < 240 and not (p.is_on_floor() and p.global_position.x > mid.x + 1.2): p.puppet = {"move": Vector3.RIGHT if m > 10 and p.global_position.x < mid.x + 2.4 else Vector3.ZERO, "jump": 2 if m == 10 else 1 if m > 10 and m < 50 else 0}; await get_tree().physics_frame; m += 1; leapt = leapt or p.state == Human.HOP
	expect(stuck and m < 240 and not leapt and p.global_position.y > low.y + 0.6, "caught in a notch one pushes off, and one jump leads out", "hung there %s, out after %.1f s, %.1f m higher, %s" % [stuck, m / 120.0, p.global_position.y - low.y, toasts]); still(p); await ticks(3)
	# and in the air there is nothing to push off from: one jump and one flap, no third
	p.put(mid + Vector3(0.4, 2.2, 0)); still(p); await ticks(120); var floor_ := p.global_position.y; var high := 0.0; for i in 200: p.puppet = {"move": Vector3.ZERO, "jump": 2 if i % 12 == 0 else 1}; await get_tree().physics_frame; high = maxf(high, p.global_position.y - floor_)
	expect(high > 1.8 and high < 4.0, "one jump and one flap from there, and no third", "%.2f m up at most" % high); still(p); clear(); await ticks(3)
	# one side open: nothing happens to whoever pushes the wrong way
	await walk_here(p, LAWN); var here := p.global_position; pen(here, 2.0, 5.0, true); toasts.clear(); var flew := false
	for i in 2400: p.puppet = {"move": Vector3.LEFT, "jump": 2 if i % 80 == 0 else 1 if i % 80 < 30 else 0}; await get_tree().physics_frame; flew = flew or p.state == Human.HOP
	expect(not flew and not outside(p, here, 2.0) and toasts.is_empty(), "with one side open nobody is carried out, however long they push the wrong way", toasts); clear(); still(p); await ticks(3)
	# on the scooter, which comes along
	await walk_here(p, LAWN); var s := Scooter.park(p.global_position + Vector3(0.6, 0.1, 0), 0.0); main.world.props.add_child(s); await ticks(30); s.mount(p); await ticks(20); here = p.global_position; pen(here, 3.0, 5.0); var k := 0
	while k < SECONDS * 120.0 and not (outside(p, here, 3.0) and p.state != Human.HOP and p.is_on_floor()): var a := float(k / 200) * 2.1; p.puppet = {"move": Vector3(sin(a), 0, cos(a))}; await get_tree().physics_frame; k += 1
	still(p); await ticks(30); await until(p.is_on_floor, 240); expect(outside(p, here, 3.0) and whole(p, Human.DRIVE) and s.rider == p and s.global_position.distance_to(p.global_position) < 0.3, "out of a hole on the scooter, and still sitting on it", "after %.1f s, now %s from it, state %d, layers %d and %d, rider %s, scooter %.2f m away" % [k / 120.0, (p.global_position - here).snappedf(0.1), p.state, p.collision_layer, p.collision_mask, s.rider == p, s.global_position.distance_to(p.global_position)]); s.leave(); clear(); await ticks(60)
	# swimming, between walls that go down to the ground
	await place(p, Vector3(300.0, -2.6, 130.0)); here = p.global_position
	if p.state != Human.SWIM: expect(false, "in the water", p.global_position)
	else:
		pen(here, 2.0, 6.0); var j := 0; while j < SECONDS * 120.0 and not (outside(p, here, 2.0) and p.state != Human.HOP): fret(p, j); await get_tree().physics_frame; j += 1
		still(p); await ticks(60); expect(outside(p, here, 2.0) and p._leap.is_empty() and p.collision_layer == (2 | 8) and p.collision_mask & 5 == 5 and p.state in [Human.WALK, Human.SWIM], "out of a hole in the water", "after %.1f s, now at %s, state %d" % [j / 120.0, p.global_position.snappedf(0.1), p.state]); clear(); await ticks(3)
	# under the ground
	p.put(LAWN + Vector3.DOWN * 2.6)
	for i in 600:
		await get_tree().physics_frame; if p.is_on_floor() and p.global_position.y > LAWN.y - 0.6: break
	expect(absf(p.global_position.y - main.world.terrain.height_at(p.global_position.x, p.global_position.z)) < 0.4 and p.is_on_floor(), "whoever gets under the ground is put on top of it", p.global_position.snappedf(0.1))


func part_two() -> void:
	var p := main.human; main.duo.start(); await ticks(10); var g := main.duo.guest; var there := LAWN + Vector3(4, 0, 9)
	await walk_here(p, LAWN); await walk_here(g, there); var a1 := p.global_position; var a2 := g.global_position; pen(a1, 2.0, 5.0); pen(a2, 2.0, 7.0); var t := [0, 0]
	for i in int(SECONDS * 120.0):
		for who in 2:
			var h := main.duo.human(who); if t[who] > 0: continue
			fret(h, i); if outside(h, [a1, a2][who], 2.0) and h.state != Human.HOP and h.is_on_floor(): t[who] = i; still(h)
		await get_tree().physics_frame
	expect(t[0] > 0 and t[1] > 0 and whole(p) and whole(g) and near_enough(p) and near_enough(g), "two players, two holes, and both come out", "after %.1f and %.1f s" % [t[0] / 120.0, t[1] / 120.0]); clear(); await ticks(3)
	# only one of them is in a hole: the other is left alone
	await walk_here(p, LAWN); await walk_here(g, there); a2 = g.global_position; pen(a2, 2.0, 5.0); var calm := p.global_position; var out := 0
	for i in int(SECONDS * 120.0):
		fret(g, i); await get_tree().physics_frame; if outside(g, a2, 2.0) and g.state != Human.HOP and g.is_on_floor(): out = i; break
	expect(out > 0 and p.global_position.distance_to(calm) < 0.2 and p.state == Human.WALK, "one of the two is in a hole: the other stays where they are", "after %.1f s, the other moved %.2f m" % [out / 120.0, p.global_position.distance_to(calm)]); clear(); await ticks(3)
	# taken away in the middle of the hop
	for q: Array in [["sent home", func(h: Human) -> void: main.duo.home(h.player)], ["put somewhere", func(h: Human) -> void: h.put(LAWN + Vector3(3, 0.2, 0))], ["rescued", func(h: Human) -> void: h.rescue()]]:
		await walk_here(g, there); g.leap(g.global_position + Vector3(-6, 0, 0)); await ticks(40); var up := g.state == Human.HOP; q[1].call(g); await ticks(90); expect(up and whole(g) and g.is_on_floor(), "%s in the middle of the hop, one is solid again" % q[0], "%s, state %d, layer %d" % [up, g.state, g.collision_layer])
	await walk_here(g, there); g.leap(g.global_position + Vector3(-6, 0, 0)); await ticks(40); main.duo.stop(); await ticks(5); main.duo.start(); await ticks(90); g = main.duo.guest; expect(whole(g) and g.is_on_floor(), "the second one leaves in the middle of the hop and comes back whole", "state %d, layer %d" % [g.state, g.collision_layer])
	# a pause in the middle of it
	await walk_here(p, LAWN); p.leap(p.global_position + Vector3(-6, 0, 0)); await ticks(40); var held := p.global_position; get_tree().paused = true; for i in 60: await get_tree().process_frame
	var kept := p.global_position.distance_to(held); get_tree().paused = false; await ticks(240); expect(kept < 0.2 and whole(p) and p.is_on_floor(), "a pause in the middle of the hop: it waits, and goes on", "moved %.2f m in the pause" % kept)


## Pushing against things that are not holes, this way and that, jumping: nobody is ever carried off.
func part_calm() -> void:
	var p := main.human; var bad := []; var n := 0; var most := 0; var lane := arg("--lane", "0/1").split("/")
	var spots := { "the lawn": LAWN, "the cave": Vector3(133.5, 1.6, 106.7), "the mouth of the cave": Vector3(144.0, 0.0, 99.0), "the upper end of the cave": Vector3(129.3, 7.2, 118.9), "the coast under the cliffs": Vector3(153.3, -2.6, 70.2), "the town": Vector3(13.5, 0.3, 18.0), "a street of the town": Vector3(44.0, 1.0, 20.0), "the harbour": Vector3(46.0, 1.0, 0.0), "the open sea": Vector3(300.0, -2.6, 130.0), "the farm": Vector3(619.0, 2.4, 20.5), "the farmyard": Vector3(594.0, 4.0, 12.0), "the jungle": Vector3(330.0, 3.0, -420.0), "the jungle temple": Vector3(321.5, 2.0, -506.5), "the northern hill": Vector3(-105.2, 40.0, -141.4), "the castle hill": Vector3(-9.6, 53.0, 156.6), "a roof of the city": main.muse_city.gen.elevators[1].roof_pos + Vector3.UP * 0.6, "the quay of the city": MuseCrowd.ways[28].at(40.0) + Vector3.UP * 0.6, "the mission boards": Vector3(-484.0, 4.0, -444.5), "the lobby of the Skyglass": MuseCityPlan.world(MuseCityPlan.read().hall, 4.0), "a hill in the park": Vector3(-579.0, 11.6, -565.0), "the pond in the park": Vector3(-501.0, 3.5, -560.0), "the bridge": Vector3(-220.0, 12.0, -300.0) }
	for k: String in spots:
		n += 1; if n % int(lane[1]) != int(lane[0]): continue
		p.put(spots[k]); still(p); await ticks(150); toasts.clear(); var began := p.global_position; if not WayOut.new(p).has_one(began, p.state == Human.SWIM): bad.append([k, "is itself a hole"])
		var flew := false; var looks := 0; var looked := false; var last := began
		for i in 2400:
			var a := float(i / 600) * PI / 2.0 + 0.3; p.puppet = {"move": Vector3(sin(a), 0, cos(a)), "jump": 2 if i % 100 == 0 else 1 if i % 100 < 40 else 0}; await get_tree().physics_frame; flew = flew or p.state == Human.HOP or toasts.any(func(t: String) -> bool: return t in ["Hup! Out you come.", "Home again.", "Up again."])
			if p.state == Human.HOP and toasts.size() < 9: say("CARRIED OFF", "after %.1f s from %s, on its way to %s" % [i / 120.0, last.snappedf(0.01), (p._leap.to as Vector3).snappedf(0.1)]); await until(func() -> bool: return p.state != Human.HOP, 600)
			last = p.global_position; looks += 1 if p.way_out.looking and not looked else 0; looked = p.way_out.looking
		most = maxi(most, looks); say("calm", "%s: from %s to %s, looked round %d times" % [k, began.snappedf(0.1), p.global_position.snappedf(0.1), looks]); if flew: bad.append([k, toasts.duplicate()])
	expect(bad.is_empty(), "twenty seconds of pushing and jumping in each place, and nobody is carried off", "looked round at most %d times; %s" % [most, bad])


## The first place comes out of the saved game itself, through Main. The others are asked for one by one.
func part_start() -> void:
	var p := main.human; var bad := []; var far := 0.0
	expect(p.is_on_floor() and p.global_position.y > main.world.bed(p.global_position) - 0.3 and p.way_out.has_one(p.global_position), "a game saved in an old trap begins on firm ground with a way out", "saved at %s, begins at %s" % [OLD_TRAPS[int(arg("--from", "0"))], p.global_position.snappedf(0.1)])
	for t: Array in OLD_TRAPS:
		var at := Vector3(t[0], t[1], t[2]); var q := p.way_out.good(at); far = maxf(far, q.distance_to(at)); p.put(q + Vector3.UP * 0.05); still(p); await ticks(60)
		say("saved", "%s begins at %s, %.1f m away" % [at, p.global_position.snappedf(0.1), p.global_position.distance_to(at)]); if not p.is_on_floor() or p.global_position.y < main.world.bed(p.global_position) - 0.3 or p.global_position.distance_to(q) > 1.5: bad.append([at, q, p.global_position])
	expect(bad.is_empty() and far < 26.0, "the same for each of the %d old traps, and never far away" % OLD_TRAPS.size(), "at most %.1f m; %s" % [far, bad])
	var moved := []; for at: Vector3 in [LAWN, Vector3(144.0, -2.9, 99.0), Vector3(133.5, 1.45, 106.7), Vector3(12.2, 0.0, 18.6), Vector3(594.0, 3.0, 12.0), Vector3(330.0, 1.0, -420.0), main.muse_city.gen.elevators[1].roof_pos + Vector3.UP * 0.35, Vector3(-484.0, 3.5, -444.0), MuseCrowd.ways[0].at(20.0) + Vector3.UP * 0.05]:
		if p.way_out.good(at) != at: moved.append(at)
	expect(moved.is_empty(), "good places are left as they are", moved)


## A real body in every pocket that the search of traps.gd found, up to a dozen spots in each, in this world or in an older one.
func part_pockets() -> void:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(arg("--list", ""))); var lane := arg("--lane", "0/1").split("/"); var p := main.human; var bad := []; var alone := 0; var hops := 0; var worst := 0.0; var n := 0
	var all := []; for q: Dictionary in list: for s: Array in q.get("spots", [q.at]): all.append({"at": s, "way_in": q.get("way_in", [])})
	for i in all.size():
		if i % int(lane[1]) != int(lane[0]): continue
		var q: Dictionary = all[i]; var way: Array = q.get("way_in", []); p.put(LAWN); p.way_out.crumbs.clear()
		for s: Array in way: if s[3]: p.way_out.crumbs.append(Vector3(s[0], s[1], s[2]))		# the way they would have come
		p.global_position = Vector3(q.at[0], float(q.at[1]) + 0.35, q.at[2]); p.reset_physics_interpolation(); p.way_out.forget(); var t := 0; var hop := false; var free := false; n += 1
		while t < SECONDS * 120.0:
			fret(p, t); await get_tree().physics_frame; t += 1; hop = hop or p.state == Human.HOP
			if t % 12 == 0 and p.state in [Human.WALK, Human.SWIM] and (p.is_on_floor() or p.state == Human.SWIM) and (hop or Vector2(p.global_position.x - float(q.at[0]), p.global_position.z - float(q.at[2])).length() > 1.2) and WayOut.new(p).has_one(p.global_position, p.state == Human.SWIM): free = true; break
		if hop: hops += 1
		else: alone += 1 if free else 0
		worst = maxf(worst, t / 120.0); if not free or not p._leap.is_empty() or p.collision_layer != (2 | 8) or p.collision_mask & 5 != 5: bad.append("%s: %.1f s, now at %s, state %d" % [q.at, t / 120.0, p.global_position.snappedf(0.1), p.state])
	expect(bad.is_empty() and n > 0, "a real body comes out of every one of %d pockets" % n, "%d by themselves, %d with a hop, the slowest after %.1f s; still in: %s" % [alone, hops, worst, bad])


## The places of an older world, those with a way out (*.good) or the traps (*.json): this is where the last game may have ended. A real body is put wherever the game
## would not begin at the very same place, and at every eighth of the others. If it slides into a notch from there, the game has to get it out like anybody else.
func part_saved() -> void:
	var file := arg("--list", ""); var at := PackedVector3Array(); var lane := arg("--lane", "0/1").split("/"); var all := not file.ends_with(".good")
	if all: for q: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(file)): for s: Array in q.get("spots", [q.at]): at.append(Vector3(s[0], s[1], s[2]))
	else: at = FileAccess.open(file, FileAccess.READ).get_var()
	var p := main.human; var w := p.way_out; var bad := []; var needless := []; var helped := []; var moved := 0; var far := 0.0; var n := 0; var t0 := Time.get_ticks_msec(); var out_of_time := false
	for i in range(int(lane[0]), at.size(), int(lane[1])):
		p.global_position = at[i] + Vector3.UP * 0.3; await get_tree().physics_frame		# the land there has to be up
		var q := w.good(at[i]); n += 1; if q != at[i]: moved += 1; far = maxf(far, q.distance_to(at[i]))
		if all or q != at[i] or n % 8 == 0:
			await _let_down(q, 8.0); var here := p.global_position; var swims := p.state == Human.SWIM
			if not _awning(q) and (not (p.is_on_floor() or swims) or here.y < main.world.bed(here) - 0.3 or not w.has_one(here, swims)):
				w.forget(); var t := 0
				while t < SECONDS * 120.0:
					fret(p, t); await get_tree().physics_frame; t += 1
					if t % 12 == 0 and p.state in [Human.WALK, Human.SWIM] and (p.is_on_floor() or p.state == Human.SWIM) and p.global_position.distance_to(here) > 1.2 and WayOut.new(p).has_one(p.global_position, p.state == Human.SWIM): break
				if t < SECONDS * 120.0: helped.append([at[i].snappedf(0.1), here.snappedf(0.1), snappedf(t / 120.0, 0.1)])
				else: bad.append([at[i].snappedf(0.1), q.snappedf(0.1), here.snappedf(0.1), p.global_position.snappedf(0.1)])
		if q != at[i]:
			await _let_down(at[i], 0.8); var here := p.global_position
			if (p.is_on_floor() or p.state == Human.SWIM) and here.distance_to(at[i]) < 0.3 and here.y > main.world.bed(here) - 0.4 and w.has_one(here, p.state == Human.SWIM) and w.good(here) != here: needless.append([here.snappedf(0.1), q.snappedf(0.1)])
		if Time.get_ticks_msec() - t0 > 150000: out_of_time = true; break
	expect(bad.is_empty() and n > 0, "a game saved at any of %d places of the older world begins on firm ground with a way out" % n, "%d begin somewhere else, at most %.1f m away; %d slide into a notch and get out again: %s; bad: %d %s%s" % [moved, far, helped.size(), helped, bad.size(), bad.slice(0, 8), ", OUT OF TIME" if out_of_time else ""])
	if all: say("one could still stand, in a notch or on an edge, at", "%d of these old traps: %s" % [needless.size(), needless.slice(0, 8)])
	else: expect(needless.size() * 500 <= n, "and at the very same place if somebody can still stand there, but for one in five hundred at most", "%d would be moved for nothing: %s" % [needless.size(), needless.slice(0, 8)])


## On an awning one never comes to rest.
func _awning(q: Vector3) -> bool: var hit := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.5, q + Vector3.DOWN * 3.0, 1)); return not hit.is_empty() and hit.collider.name.begins_with("Bouncy")


## Puts them there and waits until they have come to rest, for so many seconds at most.
func _let_down(q: Vector3, seconds: float) -> void:
	var p := main.human; p.put(q + Vector3.UP * 0.05); still(p); var rests := 0
	for k in int(seconds * 120.0):
		await get_tree().physics_frame; rests = rests + 1 if (p.is_on_floor() or p.state == Human.SWIM) and p.velocity.length() < 0.2 else 0
		if rests > 12: break


## Every good place out of a list of traps.gd: none of them may be taken for a hole.
func part_places() -> void:
	var f := FileAccess.open(arg("--list", ""), FileAccess.READ); var at := f.get_var() as PackedVector3Array; var w := WayOut.new(main.human); var bad := []; var most := 0; var t0 := Time.get_ticks_msec(); var n := 0; var hollow := 0; var lane := arg("--lane", "0/1").split("/")
	for i in range(int(lane[0]), at.size(), int(lane[1])):
		if DressPark.inside(at[i].x, at[i].z) > 1.0 and at[i].y < DressPark.height(at[i].x, at[i].z) - 0.6: hollow += 1; continue		# the hills of the park are hollow, and a floor lies under the grass: nobody stays there, the game lifts them out (WayOut.tick, tests/city_v24/park.gd "fall")
		w.look_from(at[i], at[i].y < main.world.terrain.sea - 0.5); var r := 0; var k := 0
		while r == 0: r = w.look_on(); k += 1
		most = maxi(most, k); n += 1; if r < 0: bad.append(at[i])
		if Time.get_ticks_msec() - t0 > 80000: say("out of time", n); break
	# The list has its places a few centimetres above the ground. Under a low roof that is too high to fit in, so somebody has to go and stand there.
	var worse := []; var p := main.human; for q: Vector3 in bad: await _let_down(q, 4.0); if not w.has_one(p.global_position, p.state == Human.SWIM): worse.append([q.snappedf(0.1), p.global_position.snappedf(0.1)])
	expect(n > 100 and bad.size() * 200 < n and worse.is_empty(), "none of %d places that have a way out is taken for a hole" % n, "%d looked at with a real body %s, of those still: %s; %d more lie inside the hills of the park; the longest look took %d ticks, all of them %.0f s" % [bad.size(), bad.slice(0, 12).map(func(q: Vector3) -> Vector3: return q.snappedf(0.1)), worse.slice(0, 12), hollow, most, (Time.get_ticks_msec() - t0) / 1000.0])
