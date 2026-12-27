extends "res://tests/v20_review/base.gd"
## One continuous drive, no teleports after getting in: parking bay -> road -> road end -> quay strip -> bridge -> old town, then turn round and try to get home.
var car: MuseRoadCar
func go(p: Human, pts: Array, cap: float, limit: int) -> Dictionary:
	var k := 0; var t := 0; var was := 0.0; var stops := []; var stuck := 0
	while k < pts.size() and t < limit and p.city_car == car:
		var q := Vector2(car.global_position.x, car.global_position.z); var to: Vector2 = pts[k]; var d := to - q; if d.length() < (3.5 if k < pts.size() - 1 else 2.5): k += 1; continue
		var err := wrapf(atan2(-d.x, -d.y) - car.rotation.y, -PI, PI); var v := cap if absf(err) < 0.25 else 4.0; var gas := clampf((v - car.speed) * 0.6, -1.0, 1.0)
		p.puppet = {"drive": Vector2(clampf(-err * 2.2, -1, 1), -gas)}; await get_tree().physics_frame; t += 1
		if was - car.speed > 1.5: stops.append("%.1f->%.1f m/s at %s" % [was, car.speed, car.global_position.snapped(Vector3.ONE * 0.1)])
		was = car.speed; stuck = stuck + 1 if absf(car.speed) < 0.15 else 0
		if stuck > 360: break
	return {"reached": k, "of": pts.size(), "seconds": snappedf(t / 120.0, 0.1), "at": car.global_position.snapped(Vector3.ONE * 0.1), "sudden_stops": stops.slice(0, 3), "aboard": p.city_car == car}
func _ready() -> void:
	await boot("TRIP"); var p := main.human; var c := MuseCityConfig.CENTER; car = parked()[4]; await board_car(p, car); var here := car.global_position
	# Straight on down the road that ends nearest the bridge, keeping clear of the helicopter that is parked in the junction at (c.x+185, c.z+145).
	var out := [Vector2(here.x, c.z + 101.0), Vector2(c.x + 120.0, c.z + 100.0), Vector2(c.x + 171.0, c.z + 102.0), Vector2(c.x + 175.0, c.z + 114.0), Vector2(c.x + 175.0, c.z + 136.0), Vector2(c.x + 175.0, c.z + 184.0), Vector2(c.x + 182.0, c.z + 195.5), Vector2(c.x + 204.0, c.z + 196.0), Vector2(c.x + 226.0, c.z + 196.0)]
	var r := await go(p, out, 8.0, 5400); expect(r.reached == r.of, "bay -> roads -> off the road end -> quay strip", r); if r.reached < r.of: done(); return
	var br := []; for i in range(MuseBridge.PATH.size() - 2, -1, -1): br.append(Vector2(MuseBridge.PATH[i].x, MuseBridge.PATH[i].z))
	r = await go(p, br, 12.0, 7200); expect(r.reached == r.of, "over the bridge to the old town", r); if r.reached < r.of: done(); return
	# turn round on the promenade: back out in two arcs, then the same way home
	for w in [[Vector2(1, -0.5), 260], [Vector2(-1, 0.8), 260], [Vector2(1, -0.5), 200], [Vector2(-1, 0.8), 200]]: p.puppet = {"drive": w[0]}; await ticks(w[1])
	var back := []; for i in range(0, MuseBridge.PATH.size() - 1): back.append(Vector2(MuseBridge.PATH[i].x, MuseBridge.PATH[i].z))
	r = await go(p, back, 12.0, 7200); expect(r.reached == r.of, "back over the bridge", r)
	if r.reached == r.of: r = await go(p, [Vector2(c.x + 224.0, c.z + 196.0), Vector2(c.x + 190.0, c.z + 196.0), Vector2(c.x + 181.0, c.z + 188.0), Vector2(c.x + 180.0, c.z + 176.0)], 8.0, 2400); expect(r.reached == r.of, "from the quay strip back on to a road", r)
	done()
