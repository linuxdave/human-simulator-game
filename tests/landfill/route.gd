extends "res://tests/v20_review/base.gd"
## From the city's street to the top of the dump: on foot, both players, and in a real city car. Follows the roads of data/landfill/plan.json, the ones the ground was shaped by.
## -- --test-save [--only walk|guest|drive|woods]
const Town := preload("res://tests/city_v24/town.gd")
var roads: Dictionary


func _ready() -> void:
	await boot("ROUTE"); roads = main.landfill.plan.roads; var only := arg("--only", "")
	if only in ["", "walk"]: await _walk(main.human, "P1 walks from the city street to the top", ["gate", "valley", "spiral"], 0.0)
	if only in ["", "guest"]: main.duo.start(); await ticks(20); main.duo.stay = true; await _walk(main.duo.guest, "P2 walks from the city street to the tipping face", ["gate", "face"], 1.2); main.duo.stop(); await ticks(10)
	if only in ["", "woods"]: await _walk(main.human, "P1 comes down from the woods", ["woods"], 0.0, true)
	if only in ["", "drive"]: await _drive(["gate", "valley", "spiral"], "the hill"); await _drive(["gate", "valley", "shore"], "the shore road")
	done()


## One line of places from the city street over the bridge and along these roads.
func _line(names: Array, back := false) -> Array[Vector3]:
	var out: Array[Vector3] = []; if names[0] == "gate": out = [Vector3(Landfill.ROAD, 3.4, -312.0), Vector3(Landfill.ROAD, 3.4, -292.0), Vector3(Landfill.ROAD, 3.4, -262.0)]
	for n: String in names:
		var way: Array = roads[n].way
		for i in way.size(): var p := Vector3(way[i][0], way[i][1 + 1], way[i][1]); if out.is_empty() or Vector2(p.x - out[-1].x, p.z - out[-1].z).length() > 3.0 and (n != "spiral" or i > 0 or true): out.append(p)
	if back: out.reverse()
	return out


## The valley is left where the next road begins.
func _joined(names: Array) -> Array[Vector3]:
	var all := _line(names); if not names.has("spiral"): return all
	var start := Vector3(roads.spiral.way[0][0], 0, roads.spiral.way[0][1]); var out: Array[Vector3] = []; var cut := false
	for p in all:
		if not cut and Vector2(p.x - start.x, p.z - start.z).length() < 4.0: cut = true; out.append(p); out.append_array(_line(["spiral"])); break		# the hill's road leaves the valley half way down
		out.append(p)
	return out


func _walk(h: Human, label: String, names: Array, side: float, back := false) -> void:
	var line := _joined(names) if not back else _line(names, true); var from := line[0]; await place(h, from + Vector3(side, 0.4, 0), 0.0); var t := 0; var worst := 0.0; var off := 0; var low := INF
	for q in line:
		var n := 0
		while n < 900:
			var d := q + Vector3(side, 0, 0) - h.global_position; d.y = 0.0; if d.length() < 1.2: break
			h.puppet = {"move": d.normalized(), "run": 1}; await get_tree().physics_frame; n += 1; t += 1; off += 0 if h.is_on_floor() else 1; low = minf(low, h.global_position.y)
		if n >= 900: still(h); expect(false, label, "stuck at %s on the way to %s, state %d" % [h.global_position.snapped(Vector3.ONE * 0.1), q.snapped(Vector3.ONE * 0.1), h.state]); return
		worst = maxf(worst, absf(h.global_position.y - q.y))
	still(h); await ticks(40); var end := line[-1]
	expect(h.is_on_floor() and absf(h.global_position.y - end.y) < 1.0 and h.state == Human.WALK, label, "%.0f s, ends at %s, never more than %.2f m from the road's height, %.1f s in the air, area '%s'" % [t / 120.0, h.global_position.snapped(Vector3.ONE * 0.1), worst, off / 120.0, main.area_at(h.global_position).get("name", "")])


func _drive(names: Array, label: String) -> void:
	var p := main.human; var car := p.city_car		# the second road with the same one. The first time they take one that stands at a kerb of the city: those are pictures until somebody wants to get in
	if car == null: await place(p, Vector3(-600.0, 3.6, -640.0)); car = Town.from_kerb(main.muse_city.traffic.kerb, p.global_position); if not await board_car(p, car): expect(false, "somebody gets into a car of the city"); return
	var line := _joined(names); car.global_position = line[0] + Vector3.UP * 0.5; car.rotation.y = PI; car.speed = 0.0; car.velocity = Vector3.ZERO; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2.ZERO}; await ticks(40)
	var k := 1; var t := 0; var stuck := 0; var top := 0.0; var air := 0; var stops := []; var was := 0.0
	while t < 14000 and p.city_car == car and k < line.size():
		var q := Vector2(car.global_position.x, car.global_position.z); while k < line.size() and q.distance_to(Vector2(line[k].x, line[k].z)) < 7.0: k += 1
		if k >= line.size(): break
		var aim := Vector2(line[k].x, line[k].z); var err := wrapf(atan2(-(aim.x - q.x), -(aim.y - q.y)) - car.rotation.y, -PI, PI); var gas := -1.0 if car.speed < 9.0 else 0.0
		p.puppet = {"drive": Vector2(clampf(-err * 2.2, -1, 1), gas)}; await get_tree().physics_frame; t += 1; top = maxf(top, car.speed); air += 0 if car.is_on_floor() else 1
		if was - car.speed > 1.0: stops.append("%.1f->%.1f at %s" % [was, car.speed, car.global_position.snapped(Vector3.ONE * 0.1)])
		was = car.speed; stuck = stuck + 1 if absf(car.speed) < 0.2 and t > 200 else 0; if stuck > 240: break
	expect(k >= line.size() and p.city_car == car, "a city car drives from the street to the end of " + label, "%.0f s, top %.1f m/s, at %s, off the ground %.1f s, sudden stops %s" % [t / 120.0, top, car.global_position.snapped(Vector3.ONE * 0.1), air / 120.0, stops])
