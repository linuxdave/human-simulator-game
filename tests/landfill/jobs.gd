extends "res://tests/v20_review/base.gd"
## The three jobs and the toys of the dump, played: tongue, aim and the button, nothing else. Both players, saving and loading.
## -- --test-save [--only feed|sort|plunge|toys|save]
var land: Landfill


func _ready() -> void:
	await boot("JOBS"); land = main.landfill; var only := arg("--only", ""); await ticks(120)
	if only in ["", "feed"]: await _feed()
	if only in ["", "sort"]: await _sort()
	if only in ["", "plunge"]: await _plunge()
	if only in ["", "toys"]: await _toys()
	if only in ["", "save"]: await _saving()
	done()


## Presses the button on whatever is next to this player, the way Main does it.
func press(h: Human) -> String: var text := offer(h); var it := offered(h); press_use(h); await ticks(2); return "%s: '%s'" % [it.name if it else &"nothing", text]


func to(h: Human, at: Vector3, near := 0.7, most := 1400) -> bool:
	var n := 0
	while n < most:
		var d := at - h.global_position; d.y = 0.0; if d.length() < near: break
		h.puppet = {"move": d.normalized(), "run": 1 if d.length() > 4.0 else 0}; await get_tree().physics_frame; n += 1
	still(h); await ticks(6); return n < most


## Takes something with the tongue and throws it at a place. One attempt.
func throw(h: Human, p: Prop, at: Vector3, from: Vector3) -> bool:
	var away := (h.global_position - p.global_position); away.y = 0.0; if away.length() > 5.0 or away.length() < 1.2: await to(h, p.global_position + (away.normalized() if away.length() > 0.5 else Vector3.RIGHT) * 2.2, 0.5)
	h.puppet = {"aim": p.global_position}; h.heading = atan2(p.global_position.x - h.global_position.x, p.global_position.z - h.global_position.z); await ticks(6)
	h.puppet = {"aim": p.global_position, "tongue": 2}; await ticks(2); var n := 0
	while h.tongue.holding() != p and n < 90: h.puppet = {"aim": p.global_position, "tongue": 1}; await get_tree().physics_frame; n += 1
	if h.tongue.holding() != p: still(h); await ticks(20); return false
	n = 0
	while h.global_position.distance_to(Vector3(from.x, h.global_position.y, from.z)) > 0.45 and n < 1500 and h.tongue.holding() == p: var d := from - h.global_position; d.y = 0.0; h.puppet = {"move": d.normalized() * (1.0 if d.length() > 1.5 else 0.5), "tongue": 1, "aim": h.mouth() + d.normalized() * 4.0}; await get_tree().physics_frame; n += 1
	var aim := at + Vector3.UP * 0.2; for i in 100: h.puppet = {"tongue": 1, "aim": aim}; h.heading = atan2(at.x - h.global_position.x, at.z - h.global_position.z); await get_tree().physics_frame
	h.puppet = {"aim": aim, "tongue": 0}; await ticks(4); still(h); await until(func() -> bool: return land.loose.out(p), 230); await ticks(10); return true


func _feed() -> void:
	var h := main.human; var j := land.jobs; await place(h, Vector3(-414.4, 3.6, -156.4), -PI / 2.0); var said := await press(h); expect(j.doing(0) == "feed", "the board starts the job", said); var hop := land.works.spot("hopper"); var from := hop * Vector3(0, 0.0, 3.6); var tries := 0
	while j.count(0, "feed") < 4 and tries < 14:
		var best: Prop = null; for p in land.loose.all: if p.kind == "dookie" and not land.loose.out(p) and (best == null or p.global_position.distance_to(h.global_position) < best.global_position.distance_to(h.global_position)): best = p
		tries += 1; await throw(h, best, hop.origin, from)
	expect(j.count(0, "feed") >= 4, "poops thrown with the tongue go in and count", "%d in %d throws; needle at %.2f; lying in wait %d" % [j.count(0, "feed"), tries, land.muncher.level, land.loose.away.size()])
	expect(j.count(1, "feed") == 0, "only for whoever threw them")
	# the lever
	await place(h, land.muncher.lever.global_position + Vector3(1.2, -1.0, -0.9), PI); var pipe := land.works.spot("spout").origin; var at_pipe := func(p: Prop) -> bool: return DumpLoose.poop(p) and p.visible and not land.loose.out(p) and p.global_position.distance_to(pipe) < 4.0
	var there := land.loose.all.filter(at_pipe); var where := {}; for one in land.loose.all: where[one] = [land.loose.out(one), h.global_position.distance_to(one.global_position)]
	said = await press(h); await ticks(150); var fresh := land.loose.all.filter(func(p: Prop) -> bool: return at_pipe.call(p) and not there.has(p)); expect(fresh.size() == 1 and (where[fresh[0]][0] or where[fresh[0]][1] > 24.0), "the lever brings a new one", "%s; %s" % [said, fresh.map(func(p: Prop) -> String: return "a %s that %s" % [p.kind, "waited" if where[p][0] else "lay %.0f m away" % where[p][1]])])
	# what is no poop comes back
	var cone := land.loose.all.filter(func(p: Prop) -> bool: return p.kind == "sort_soda")[0] as Prop; var had := j.count(0, "feed"); cone.global_position = hop * Vector3(0, 2.4, 0); cone.linear_velocity = Vector3.ZERO; cone.sleeping = false; cone.reset_physics_interpolation(); await ticks(240); expect(cone.global_position.distance_to(hop.origin) > 2.2 and cone.visible and j.count(0, "feed") == had, "a can is spat out", "ends %.1f m away" % cone.global_position.distance_to(hop.origin))
	await place(h, hop * Vector3(0, 1.6, 0.2), 0.0); await ticks(260); var out := (hop.affine_inverse() * h.global_position); expect(maxf(absf(out.x), absf(out.z)) > 1.7 and h.is_on_floor(), "so is a player", "stands at %s of it" % out.snapped(Vector3.ONE * 0.1))
	# the rest: dropped in from above, thrown by the second player as well
	main.duo.start(); await ticks(30); main.duo.stay = true; var g := main.duo.guest; await place(g, hop * Vector3(2.6, 0.4, 3.0), PI)
	while j.count(1, "feed") < 3: await drop(g, "dookie", hop); 
	expect(j.count(1, "feed") >= 3 and j.count(0, "feed") == had, "the other player has a count of their own", "P1 %d, P2 %d" % [j.count(0, "feed"), j.count(1, "feed")])
	var n := 0; while not j.won(0, "feed") and n < 20: await drop(h, "dookie" if n % 3 else "nugget", hop); n += 1
	expect(j.won(0, "feed") and Save.state.items.has("hat_dookie") and Save.state.outfit.hat == "hat_dookie", "ten: the crown is on P1's head", "hat %s, P2 wears '%s'" % [Save.state.outfit.hat, Save.state.outfit2.hat])
	expect(land.muncher.shows > 0 or land.muncher.level > 0.6, "the needle has gone up", "level %.2f, shows %d" % [land.muncher.level, land.muncher.shows]); n = 0
	while land.muncher.shows == 0 and n < 12: await drop(g, "dookie_big", hop); n += 1
	expect(land.muncher.shows > 0, "at the top there is a show"); await _wait_and_see(800, hop); var back := _eaten.filter(func(p: Prop) -> bool: return not land.loose.out(p) and p.global_position.distance_to(hop.origin) < 15.0)
	var inside := _eaten.filter(func(p: Prop) -> bool: return land.loose.out(p)); expect(inside.size() <= 2 and back.size() >= 4 and _highest > 5.0, "and the Muncher gives back what it has had", "%d of the %d it had now lie round it, thrown up to %.1f m, %d are in it again or still" % [back.size(), _eaten.size(), _highest, inside.size()])
	expect(back.all(func(p: Prop) -> bool: return p.global_position.y > 2.9), "and they lie on the ground"); expect(land.muncher.level < 0.5 and land.muncher.shows == 1, "and then the needle is down again", "%.2f" % land.muncher.level)
	var away_ := land.loose.all.filter(func(p: Prop) -> bool: return not p.global_position.is_finite() or p.global_position.y < 2.0).size(); expect(away_ == 0, "nothing has fallen through anything", "%d lost" % away_); main.duo.stop(); await ticks(20)


## Dropped into the mouth from above, after this player had it on the tongue.
func drop(h: Human, k: String, hop: Transform3D) -> void:
	var list := land.loose.all.filter(func(p: Prop) -> bool: return p.kind == k and not land.loose.out(p)); if list.is_empty(): list = land.loose.all.filter(func(p: Prop) -> bool: return p.kind == k); land.loose.appear(list[0], hop * Vector3(0, 2.6, 0))
	var p: Prop = list[0]; land.loose.appear(p, hop * Vector3(0, 2.6, 0.1)); p.set_meta("by", h.player); await _wait_and_see(130, hop)
## Waits, and keeps in mind what the Muncher had in it when the show began and how high that has flown since.
var _eaten: Array = []
var _highest := 0.0
func _wait_and_see(n: int, hop: Transform3D) -> void:
	for i in n:
		if land.muncher.shows == 0: _eaten = land.loose.away.duplicate()
		else: for p: Prop in _eaten: if not land.loose.out(p): _highest = maxf(_highest, p.global_position.y - hop.origin.y)
		await get_tree().physics_frame


func _sort() -> void:
	var h := main.human; var j := land.jobs; await place(h, Vector3(-374.6, 3.6, -177.2), PI); var said := await press(h); expect(j.doing(0) == "sort", "the board starts the job", said)
	var skip := {}; for q in land.toys._in_skip: skip[q.takes] = q.at
	var tries := 0; var seen := {}
	for p in land.loose.all:
		var what := DumpLoose.sort(p); if what == "" or seen.size() >= 4 and j.count(0, "sort") >= 5: continue
		var t: Transform3D = skip[what]; var was := j.count(0, "sort"); for i in 3: tries += 1; await throw(h, p, t.origin + Vector3(0, 1.0, 0.6), t.origin + Vector3(0, 0, 5.6)); if j.count(0, "sort") > was or j.won(0, "sort"): seen[what] = true; break
	expect(j.count(0, "sort") >= 4 or j.won(0, "sort"), "things thrown into the right skip count", "%d in %d throws, kinds %s" % [j.count(0, "sort") + (DumpJobs.NEED.sort if j.won(0, "sort") else 0), tries, seen.keys()])
	var had := j.count(0, "sort"); var tin := land.loose.all.filter(func(p: Prop) -> bool: return p.kind == "sort_tin")[0] as Prop; if land.loose.out(tin): await ticks(1200)
	var blue: Transform3D = skip.paper; land.loose.appear(tin, blue.origin + Vector3(0, 2.8, 0)); await ticks(420); var off := blue.affine_inverse() * tin.global_position; expect((absf(off.x) > 1.2 or absf(off.z) > 2.8) and j.count(0, "sort") == had, "a tin among the paper is spat out", "lies at %s of the skip" % off.snapped(Vector3.ONE * 0.1))
	var n := 0; while not j.won(0, "sort") and n < 14: await _pop(h, n, skip); n += 1
	expect(j.won(0, "sort") and Save.state.items.has("top_binman"), "eight: the Bin Boss jacket", "%s" % Save.state.outfit.top); await ticks(1300)
	var gone := land.loose.all.filter(func(p: Prop) -> bool: return DumpLoose.sort(p) != "" and land.loose.out(p)).size(); expect(gone == 0, "everything is back to be sorted again", "%d still away" % gone)
	# nobody gets stuck in a skip
	await place(h, (skip.rest as Transform3D).origin + Vector3(0, 0.6, -1.0), 0.0); var n2 := 0
	while h.global_position.z < -180.6 and n2 < 700: h.puppet = {"move": Vector3(0, 0, 1), "run": 1, "jump": 2 if n2 % 80 == 40 else 1}; await get_tree().physics_frame; n2 += 1
	still(h); expect(n2 < 700, "one can jump out of a skip again", "%.1f s" % (n2 / 120.0))


func _pop(h: Human, n: int, skip: Dictionary) -> void:
	var list := land.loose.all.filter(func(p: Prop) -> bool: return DumpLoose.sort(p) != "" and not land.loose.out(p)); var p: Prop = list[n % list.size()]; land.loose.appear(p, (skip[DumpLoose.sort(p)] as Transform3D).origin + Vector3(0, 2.6, 0)); p.set_meta("by", h.player); await ticks(200)


func _plunge() -> void:
	var h := main.human; var j := land.jobs; await place(h, Vector3(-394.0, 3.6, -217.0), PI / 2.0); var said := await press(h); expect(j.doing(0) == "plunge", "the board starts the job", said)
	expect(await to(h, land.works.spot("stand", 0).origin, 1.6), "the first one is next to it"); await ticks(20); expect(j.has(0, "gate") and j.count(0, "plunge") == 1, "touched is found"); await ticks(30); expect(j.count(0, "plunge") == 1, "and only once")
	# up the stairs of the hall and along the belt
	var c := land.works.spot("conveyor"); await place(h, c * Vector3(3.2, 0.4, 3.6), PI / 2.0); var ok := true
	for q: Vector3 in [Vector3(3.4, 0, 1.55), Vector3(8.8, 0, 1.55), Vector3(17.4, 0, 1.55)]: ok = ok and await to(h, c * q, 0.5)
	await ticks(20); expect(ok and j.has(0, "belt"), "up the stairs and along the belt", "at %s" % (c.affine_inverse() * h.global_position).snapped(Vector3.ONE * 0.1))
	# over the arm of the green tank, which turns meanwhile
	var arm: AnimatableBody3D = land.life.arms[1]; await place(h, arm.global_transform * Vector3(12.0, 1.9, 0), 0.0); await ticks(60); var rides := h.is_on_floor(); var n := 0; var at0 := h.global_position; await ticks(120); var carried := h.global_position.distance_to(at0)
	while n < 900 and not j.has(0, "tank"): var d := arm.global_position - h.global_position; d.y = 0.0; h.puppet = {"move": d.normalized(), "jump": 2 if n % 100 == 99 and d.length() < 2.4 else 1}; await get_tree().physics_frame; n += 1
	still(h); expect(j.has(0, "tank"), "along the arm to the middle of the tank", "stood on it %s, carried %.2f m in a second, %.1f s" % [rides, carried, n / 120.0])
	# through the green pond to the raft
	await place(h, Vector3(-446, 3.8, -94.5), 0.0); n = 0; var swam := false
	while n < 1500 and not j.has(0, "raft"): var d := Vector3(-446, 0, -81) - h.global_position; d.y = 0.0; swam = swam or h.state == Human.SWIM; h.puppet = {"move": d.normalized(), "run": 1, "jump": 2 if n % 90 == 89 and d.length() < 2.2 else 1}; await get_tree().physics_frame; n += 1
	still(h); expect(j.has(0, "raft") and swam, "a swim in the green pond to the raft", "swam %s, %.1f s" % [swam, n / 120.0])
	# the stairs of the eggs: 13 metres
	var e := land.works.spot("eggs"); await place(h, e * Vector3(1.55, 0.4, 4.2), 0.0); ok = true; var stairs := [Vector3(1.55, 0, 2.6), Vector3(1.55, 0, -2.8), Vector3(3.05, 0, -2.8), Vector3(3.05, 0, 2.8), Vector3(1.55, 0, 2.8), Vector3(1.55, 0, -2.8), Vector3(3.05, 0, -2.8), Vector3(3.05, 0, 2.8), Vector3(1.55, 0, 2.8), Vector3(1.55, 0, -2.8), Vector3(0.0, 0, -2.8), Vector3(0.0, 0, 9.6)]
	for q: Vector3 in stairs: ok = ok and await to(h, e * q, 0.4)
	await ticks(20); expect(ok and j.has(0, "eggs"), "up the stairs to the top of the eggs", "at %s of them" % (e.affine_inverse() * h.global_position).snapped(Vector3.ONE * 0.1))
	# up Old Smelly, over the rubbish
	await place(h, Vector3(-456, main.world.terrain.height_at(-456, 34) + 0.4, 34), PI); n = 0; var stuck := 0; var best := 99.0
	while n < 4800 and not j.has(0, "smelly"):
		var d := Vector3(-456, 0, -14) - h.global_position; d.y = 0.0; if d.length() < best - 0.05: best = d.length(); stuck = 0
		else: stuck += 1
		var go := d.normalized(); if stuck > 60: go = go.rotated(Vector3.UP, 1.1 if (stuck / 120) % 2 else -1.1)
		h.puppet = {"move": go, "run": 1, "jump": 2 if stuck % 70 == 69 else 1}; await get_tree().physics_frame; n += 1
	still(h); expect(j.has(0, "smelly"), "up Old Smelly on foot", "%.1f s, nearest %.1f m" % [n / 120.0, best])
	# the stacked cars
	var s := land.works.spot("stand", 6).origin; await place(h, Vector3(-347.6, main.world.terrain.height_at(-347.6, 52.4) + 0.4, 52.4), 0.0); n = 0
	while n < 1800 and not j.has(0, "cars"):
		var goal := Vector3(-346.3, 0, 55.4) if h.global_position.y < s.y - 3.0 and not (h.global_position.x > -345.6 and h.global_position.y > 4.4) else Vector3(-343.6, 0, 55.4) if h.global_position.y < s.y - 1.7 and h.global_position.x < -342.6 else s; var d := goal - h.global_position; d.y = 0.0
		h.puppet = {"move": d.normalized(), "run": 1, "jump": 2 if n % 60 in [0, 22] else 1}; await get_tree().physics_frame; n += 1
	still(h); expect(j.has(0, "cars"), "up the stack of cars", "%.1f s, at %s" % [n / 120.0, h.global_position.snapped(Vector3.ONE * 0.1)])
	expect(j.won(0, "plunge") and Save.state.items.has("hat_plunger") and j.count(1, "plunge") == 0, "seven: the Brainstormer", "found %d, hat %s; P2 %d" % [j.count(0, "plunge"), Save.state.outfit.hat, j.count(1, "plunge")]); expect(j.target(0).is_empty(), "nothing left to point at")
	main.duo.start(); await ticks(30); main.duo.stay = true; await place(main.duo.guest, land.works.spot("stand", 0).origin + Vector3(3, 0.3, 0), 0.0); await to(main.duo.guest, land.works.spot("stand", 0).origin, 1.6); await ticks(20); expect(j.has(1, "gate") and j.count(1, "plunge") == 1, "the other player finds them again"); expect(not j.target(1).is_empty() and j.target(1).pos.distance_to(land.works.spot("stand", 0).origin) > 5.0, "and is shown the next one", str(j.target(1))); main.duo.stop(); await ticks(10)


func _toys() -> void:
	var h := main.human; var t := land.toys
	# the throne: 130 metres, into the pond
	var th := land.works.spot("throne"); await place(h, th * Vector3(0, 0.9, 2.2), PI); var said := await press(h); var top := 0.0; var n := 0; var flew := 0; expect(t.flying(h), "one sits down and flushes", said)
	while n < 1200 and t.flying(h): top = maxf(top, h.global_position.y); flew += 1; await get_tree().physics_frame; n += 1
	await ticks(150); var goo := land.goo.pool(h.global_position); expect(goo.get("id", "") == "pond", "and lands in the green pond", "%.1f s, up to %.0f m high, ends at %s, state %d" % [flew / 120.0, top, h.global_position.snapped(Vector3.ONE * 0.1), h.state]); expect(land.whiff.of(h) > 0.4, "which one can smell", "%.2f" % land.whiff.of(h))
	n = 0; while n < 1500 and not (h.is_on_floor() and h.global_position.y > 3.0): h.puppet = {"move": Vector3(0.2, 0, -1).normalized(), "run": 1}; await get_tree().physics_frame; n += 1
	still(h); expect(n < 1500, "and can walk out of it again", "%.1f s" % (n / 120.0))
	# the shower
	await place(h, land.works.spot("shower") * Vector3(0, 0.3, 0.1), PI); land.whiff.add(h, 1.0); said = await press(h); await ticks(400); expect(land.whiff.of(h) <= 0.0, "the shower takes it off", said)
	# the loos
	await place(h, land.works.spot("loo", 1) * Vector3(0, 0.2, 1.6), PI); said = await press(h); var door: StaticBody3D = t._loos[1].door; expect(t._loos[1].busy, "somebody is in there", said); await ticks(1000); expect(door.collision_layer == 0, "the door opens"); await to(h, land.works.spot("loo", 1).origin, 0.35); await ticks(900); expect(door.collision_layer == 0, "and does not shut on anybody"); await to(h, land.works.spot("loo", 1) * Vector3(0, 0, 2.6), 0.5); await ticks(400); expect(door.collision_layer == 1, "only when they are out again", "at %s" % (land.works.spot("loo", 1).affine_inverse() * h.global_position).snapped(Vector3.ONE * 0.1))
	# valves, king, scale
	await place(h, Vector3(-487.6, 3.6, -180.5), -PI / 2.0); said = await press(h); expect(t._wheels[0].busy > 0.0, "a wheel turns", said)
	await place(h, land.works.spot("king") * Vector3(0, 0.6, 3.3), PI); said = await press(h); expect(said.contains("King"), "the King talks", said); var up := 0.0; await place(h, land.works.spot("king") * Vector3(0, 7.2, 0.4), 0.0); await ticks(60); for i in 160: up = maxf(up, h.velocity.y); await get_tree().physics_frame
	expect(up > 8.0, "and is springy", "thrown up at %.1f m/s" % up)
	await place(h, land.works.spot("weigh").origin + Vector3(0, 0.5, 0), 0.0); await ticks(90); expect(t.weight() == 62, "the scale knows", "%d kg, board says %s" % [t.weight(), land.boards.weight.get_meta("says", [])])
	# the bag of spare toots: up on it from the ground by oneself, and off again
	var bag := land.works.spot("gas_bag").origin; await place(h, bag + Vector3(10.5, 0.4, 0), -PI / 2.0); up = 0.0; n = 0; var high := 0.0
	while n < 900: h.puppet = {"move": Vector3(bag.x - h.global_position.x, 0, bag.z - h.global_position.z).limit_length(1.0), "run": 1, "jump": 2 if h.is_on_floor() and Vector2(h.global_position.x - bag.x, h.global_position.z - bag.z).length() < 8.4 else 0}; up = maxf(up, h.velocity.y); high = maxf(high, h.global_position.y); await get_tree().physics_frame; n += 1
	expect(up > 9.0 and t._toots >= 2, "one jumps on to the gas bag and it throws one up", "%.1f m/s, %.1f m above the ground, %d toots" % [up, high - bag.y, t._toots])
	n = 0; while n < 1200 and not (h.is_on_floor() and Vector2(h.global_position.x - bag.x, h.global_position.z - bag.z).length() > 8.0): h.puppet = {"move": Vector3(1, 0, 0.3).normalized(), "run": 1}; await get_tree().physics_frame; n += 1
	still(h); expect(n < 1200, "and one gets off again", "%.1f s" % (n / 120.0))
	# manholes: whoever stands on one goes up, what lies on one too, and the lid comes back
	for i in t._holes.size():
		var q: Dictionary = t._holes[i]; var o: Vector3 = (q.home as Transform3D).origin; q.t = -1.0; q.next = 30.0; var p := Prop.make("dookie", Transform3D(Basis(), o + Vector3(0.55, 0.35, 0))); main.world.props.add_child(p); await place(h, o + Vector3(-0.2, 0.15, 0), 0.0); up = 0.0; var poop := 0.0; n = 0
		while n < 700:
			up = maxf(up, h.velocity.y); if is_instance_valid(p): poop = maxf(poop, p.linear_velocity.y)
			if up > 10.0: h.puppet = {"move": Vector3(-0.6, 0, 0.8), "run": 1} if Vector2(h.global_position.x - o.x, h.global_position.z - o.z).length() < 3.0 else {}
			await get_tree().physics_frame; n += 1
		still(h)
		expect(up > 10.0 and poop > 5.0 and (q.lid as Node3D).transform.origin.distance_to(o) < 0.02, "manhole %d burps" % i, "player %.1f m/s, poop %.1f m/s, down again at %s, %s" % [up, poop, h.global_position.snapped(Vector3.ONE * 0.1), "on the floor" if h.is_on_floor() else "in the air"]); if is_instance_valid(p): p.queue_free()


func _saving() -> void:
	var j := land.jobs; j._have = [{"feed": 4, "plunge": ["gate", "raft"]}, {"sort": 6}]; j._won = [["sort"], []]; j._now = ["feed", "sort"]; j.keep(); var kept: Dictionary = JSON.parse_string(JSON.stringify(Save.state)); var clean: Dictionary = Save.clean(kept); expect(clean.has("landfill"), "kept through saving and reading"); j.load_data({}); expect(j.count(0, "feed") == 0, "wiped"); j.load_data(clean.landfill); expect(j.count(0, "feed") == 4 and j.count(0, "plunge") == 2 and j.count(1, "sort") == 6 and j.won(0, "sort") and j.doing(1) == "sort" and not j.won(1, "sort"), "and back again", str(j.save_data()))
	j.load_data({"0": {"have": {"feed": 9999, "plunge": ["gate", "gate", 7, "nonsense"], "sort": "x"}, "won": "no", "now": 3}, "1": 5}); expect(j.count(0, "feed") == 9 and j.count(0, "plunge") == 1 and j.count(0, "sort") == 0, "nonsense in the file does no harm", str(j.save_data()))
	var old: Dictionary = Save.clean({"version": Save.fresh().get("version", 0)}); expect(not old.has("landfill"), "an old save has none and needs none"); j.load_data(old.get("landfill", {})); expect(j.target(0).is_empty(), "nothing to do")
