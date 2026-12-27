extends "res://tests/v20_review/base.gd"
## Drive over the real bridge polyline (MuseBridge.PATH), steering like a person: aim 11 m ahead on its centre line. --back for city -> town, --lane metres right of the centre line.
func _ready() -> void:
	await boot("BRIDGE"); var p := main.human; var car: MuseRoadCar = parked()[2]; await board_car(p, car); var path: Array = MuseBridge.PATH.duplicate(); var lane := float(arg("--lane", "0"))
	if flag("--back"): path.reverse()
	var a: Vector3 = path[0]; var b: Vector3 = path[1]; var r0 := (b - a).normalized(); car.global_position = a.lerp(b, 0.12) + Vector3(-r0.z, 0, r0.x) * lane + Vector3.UP * 0.5; car.rotation.y = atan2(-(b.x - a.x), -(b.z - a.z)); car.reset_physics_interpolation(); p.puppet = {"drive": Vector2.ZERO}; await ticks(30)
	var total := 0.0; for i in path.size() - 1: total += (path[i + 1] as Vector3).distance_to(path[i])
	var seg := 0; var stops := []; var was := 0.0; var t := 0; var stuck := 0; var top := 0.0; var air := 0
	while t < 9000 and p.city_car == car:
		var q := Vector2(car.global_position.x, car.global_position.z); var A := Vector2(path[seg].x, path[seg].z); var B := Vector2(path[seg + 1].x, path[seg + 1].z); var l := A.distance_to(B); var s := clampf((q - A).dot(B - A) / l, 0.0, l)
		if s > l - 1.0:
			if seg == path.size() - 2: break
			seg += 1; continue
		var ahead := s + 11.0; var k := seg; var aim := Vector2.ZERO
		while true:
			var A2 := Vector2(path[k].x, path[k].z); var B2 := Vector2(path[k + 1].x, path[k + 1].z); var l2 := A2.distance_to(B2)
			if ahead <= l2 or k == path.size() - 2: var u := (B2 - A2) / l2; aim = A2 + u * ahead + Vector2(-u.y, u.x) * lane; break
			ahead -= l2; k += 1
		var err := wrapf(atan2(-(aim.x - q.x), -(aim.y - q.y)) - car.rotation.y, -PI, PI); p.puppet = {"drive": Vector2(clampf(-err * 2.2, -1, 1), -1)}; await get_tree().physics_frame; t += 1; top = maxf(top, car.speed)
		if was - car.speed > 1.0: stops.append("seg %d: %.1f->%.1f m/s at %s" % [seg, was, car.speed, car.global_position])
		was = car.speed; stuck = stuck + 1 if absf(car.speed) < 0.2 and t > 200 else 0; air += 0 if car.is_on_floor() else 1
		if stuck > 200: break
	var end: Vector3 = path[-1]; var left := Vector2(end.x - car.global_position.x, end.z - car.global_position.z).length()
	expect(left < 6.0 and p.city_car == car, "a car can drive the %.0f m bridge, lane %+.1f m, %s" % [total, lane, "city to town" if flag("--back") else "town to city"], "%.0f s, top %.1f m/s, %.0f m short, off the ground %.1f s, sudden stops %s" % [t / 120.0, top, left, air / 120.0, stops])
	# and off the end on to the ground that follows
	p.puppet = {"drive": Vector2(0, -1)}; var from := car.global_position; was = car.speed; var bumps := []
	for i in 240:
		await get_tree().physics_frame
		if was - car.speed > 1.0: bumps.append("%.1f->%.1f at %s" % [was, car.speed, car.global_position])
		was = car.speed
	say("straight on past the end for 2 s", "moved %.1f m, y %.2f -> %.2f, bumps %s, area '%s'" % [car.global_position.distance_to(from), from.y, car.global_position.y, bumps, main.area]); done()
