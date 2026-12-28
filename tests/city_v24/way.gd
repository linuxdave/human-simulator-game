extends "res://tests/city_v24/base.gd"
## The ways of New Nibbling, really walked and really driven, both players at once: from the old town over the bridge to the plaza, from there to every corner of the city, and over the truck bridge to the landfill and back.
func _init() -> void: tag = "CITY_WAY"
func every() -> String: return "home,corners,truck"


## The walk over the crossings, as places one after the other.
func _spots(from: Vector3, to: Vector3) -> Array: return Town.on_foot(from, to).map(func(q: Array) -> Vector3: return q[0])


func part_home() -> void:
	var p := main.human; main.duo.start(); await ticks(10); var g := main.duo.guest; var pet: Pet = main.pets["gnome"]; pet.join(); var n := MuseBridge.PATH.size(); var over := []; for i in n: over.append(MuseBridge.edge(mini(i, n - 1), 1.0, 5.0))
	var plaza := Town.heart() + Vector3(0, 0, 14.0); var town := _spots(over[-1], plaza); var row := [Vector3(30.0, 0.3, -58.0)] + over + town; check(town.size() > 8, "there is a way on foot from the bridge to the plaza", "%d places, %.0f m" % [town.size(), _long(town)])
	await place(p, Vector3(29.0, 0.6, -55.0)); await place(g, Vector3(27.5, 0.6, -54.0)); await ticks(60); var low := [INF]
	var r := await stroll({p: row, g: row.map(func(q: Vector3) -> Vector3: return q)}, 0.9, func(h: Human) -> void: low[0] = minf(low[0], h.global_position.y)); await until(func() -> bool: return pet.global_position.distance_to(p.global_position) < 6.0, 720)
	check(r[p].stuck == "" and r[g].stuck == "" and low[0] > -0.2, "two people and the gnome walk from the old town over the bridge to the plaza", "%.0f m in %.0f s; %s %s; the lowest place %.2f m; round something at %s" % [_long(row), r[p].seconds, r[p].stuck, r[g].stuck, low[0], r[p].round + r[g].round])
	check(pet.global_position.distance_to(p.global_position) < 8.0 and absf(pet.global_position.y - p.global_position.y) < 1.0, "and the gnome is still with them", Town.round_(pet.global_position - p.global_position))
	var back := row.duplicate(); back.reverse(); r = await stroll({p: back, g: back}); await until(func() -> bool: return p.is_on_floor() and g.is_on_floor(), 240); check(r[p].stuck == "" and r[g].stuck == "" and [p, g].all(func(h: Human) -> bool: return h.state == Human.WALK and h.is_on_floor() and h.global_position.distance_to(row[0]) < 3.0), "and home again", "%.0f s; %s %s, at %s and %s, states %d %d" % [r[p].seconds, r[p].stuck, r[g].stuck, Town.round_(p.global_position), Town.round_(g.global_position), p.state, g.state]); main.duo.stop()


## Every place worth going to, and the furthest pavements: half of them for each player.
func part_corners() -> void:
	var from := Town.heart() + Vector3(0, 0, 14.0); var goals := {}; var P := Town.plan(); for q: Dictionary in P.piers: goals["the %s jetty" % q.name] = Vector3(q.from[0], Town.WALK, q.from[1])
	goals["the hall"] = Vector3(P.hall[0], Town.WALK, P.hall[1] + 12.0); goals["the beach"] = Vector3(P.beach[3][2], Town.WALK, -302.0); goals["the truck bridge"] = Vector3(Landfill.ROAD, Town.WALK, -296.0); for i in P.gates.size(): goals["park gate %d" % i] = Vector3(P.gates[i][0], Town.WALK, P.gates[i][1])
	MuseCrowd.lay_ways(); for i in range(0, 28, 3): goals["the pavement of block %d" % i] = MuseCrowd.ways[i].at(MuseCrowd.ways[i].long * 0.5)
	var rows := []; var none := []
	for name_: String in goals:
		var row := _spots(from, goals[name_]); if row.is_empty(): none.append(name_)
		else: rows.append([name_, row, _long(row)])
	check(none.is_empty(), "there is a way on foot from the plaza to every one of %d places" % goals.size(), none); rows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	main.duo.start(); await ticks(10); var p := main.human; var g := main.duo.guest; var bad_ := []; var round_ := []; var metres := 0.0; var mine := []; for i in rows.size(): if mine_(i / 2): mine.append(rows[i])
	for i in range(0, mine.size(), 2):
		var a: Array = mine[i]; var b: Array = mine[mini(i + 1, mine.size() - 1)]; await place(p, a[1][0] + Vector3.UP * 0.3); await place(g, b[1][0] + Vector3.UP * 0.3); var r := await stroll({p: a[1], g: b[1]}); metres += a[2] + b[2]; round_.append_array(r[p].round + r[g].round)
		if r[p].stuck != "": bad_.append("P1 to %s: %s" % [a[0], r[p].stuck])
		if r[g].stuck != "": bad_.append("P2 to %s: %s" % [b[0], r[g].stuck])
	check(bad_.is_empty(), "walked from the plaza to %d of them, %.0f m, over crossings and past everything on the pavements" % [mine.size(), metres], bad_ if bad_ else "round something %d times: %s" % [round_.size(), round_.slice(0, 40)]); main.duo.stop()


## The truck bridge: from the pavement of the city to the gate of the landfill, on foot and in a car, there and back.
func part_truck() -> void:
	var p := main.human; main.duo.start(); await ticks(10); var g := main.duo.guest; var x: float = Landfill.ROAD; var road: Array = main.landfill.plan.roads.gate.way; var city := _spots(Town.heart() + Vector3(0, 0, 14.0), Vector3(x - 8.0, Town.WALK, -297.0)); var near: Vector3 = city[-1]
	var there := [near, Vector3(x - 3.2, 3.4, -298.0), Vector3(x - 3.2, 3.4, -290.0), Vector3(x - 3.2, 3.3, -262.0), Vector3(x - 3.2, 3.2, -236.0), Vector3(x - 1.0, 3.3, float(road[-1][1]) - 2.0)]; await place(p, near + Vector3.UP * 0.3); await place(g, near + Vector3(-1.2, 0.3, -0.6)); var low := [INF]; var look := func(h: Human) -> void: low[0] = minf(low[0], h.global_position.y)
	var r := await stroll({p: there, g: there}, 0.9, look); var gone := p.global_position; var back := there.duplicate(); back.reverse(); var r2 := await stroll({p: back, g: back}, 0.9, look)
	check([r[p], r[g], r2[p], r2[g]].all(func(q: Dictionary) -> bool: return q.stuck == "") and low[0] > 2.8, "two people walk from the pavement of the city over the truck bridge to the landfill and back", "to %s in %.0f s, back in %.0f s, never below %.2f m; %s; round something at %s" % [Town.round_(gone), r[p].seconds, r2[p].seconds, low[0], [r[p].stuck, r[g].stuck, r2[p].stuck, r2[g].stuck], r[p].round + r[g].round + r2[p].round + r2[g].round])
	Town.hush(main.muse_city.traffic); var down := Town.side("Garden Avenue", true); down = down.slice(-60); var up_ := Town.side("Garden Avenue").slice(0, 60); var aside := absf(down[-1].x - x); down = down.filter(func(q: Vector2) -> bool: return q.y < -300.0); up_ = up_.filter(func(q: Vector2) -> bool: return q.y < -300.0)
	for z: float in [-292.0, -280.0, -262.0, -240.0, -220.0, float(road[-1][1]) - 4.0]: down.append(Vector2(x - aside, z))
	var home: Array[Vector2] = []; for z: float in [float(road[-1][1]) - 4.0, -220.0, -240.0, -262.0, -280.0, -292.0]: home.append(Vector2(x + aside, z))
	home.append_array(up_); var car := car_at(Vector3(down[0].x, 3.4, down[0].y)); await sit(p, car); var d := (down[1] - down[0]).normalized(); await set_down(car, Vector3(down[0].x, 3.4, down[0].y), atan2(-d.x, -d.y)); g.put(car._door_pos(g) + Vector3.UP * 0.35); still(g); await until(func() -> bool: return car.can_use(g), 240); press(g); await until(func() -> bool: return g.city_car == car and car._entry.is_empty(), 240)
	var a := await drive(p, car, down); check(a.there and a.jolts.is_empty() and a.low > 2.6 and g.city_car == car, "a car with both of them drives down Garden Avenue and over the truck bridge to the landfill", a)
	d = (home[1] - home[0]).normalized(); await set_down(car, Vector3(home[0].x, car.global_position.y + 0.1, home[0].y), atan2(-d.x, -d.y)); a = await drive(p, car, home); check(a.there and a.jolts.is_empty() and a.low > 2.6 and a.at.y > 3.2, "and back into the city", a); main.duo.stop()
