extends "res://tests/v20_review/base.gd"
## A player's car leaves the asphalt at a chosen angle (--angle, degrees off the road direction) and tries to come back.
func _ready() -> void:
	await boot("TRENCH"); var p := main.human; var c := MuseCityConfig.CENTER; var angle := float(arg("--angle", "20")); var ew := flag("--ew")
	var car: MuseRoadCar = parked()[2]
	if not await board_car(p, car): expect(false, "boarded"); done(); return
	# Road centre line, mid-block. The car is put on the road (as if driven there) and accelerates by itself, full throttle, no steering.
	var edge := 6.0 if ew else 7.0; var a := deg_to_rad(angle); var mid := c.z + 25.0 if not ew else c.x + 30.0
	var along := cos(a); var across := sin(a); var gap := edge - 0.93 + 4.5; var run_up := minf(gap / maxf(across, 0.02), 30.0)
	if ew: car.global_position = Vector3(mid - along * run_up, 3.36, c.z + 50.0 + edge - 0.93 - across * run_up); car.rotation.y = -PI / 2.0 - a		# drives +x, drifts to +z
	else: car.global_position = Vector3(c.x - 60.0 + edge - 0.93 - across * run_up, 3.36, mid + along * run_up); car.rotation.y = -a		# drives -z, drifts to +x
	car.speed = 0.0; car.velocity = Vector3.ZERO; car.reset_physics_interpolation(); await ticks(10); p.puppet = {"drive": Vector2(0, -1)}
	var off := func() -> float: return (car.global_position.z - c.z - 50.0) if ew else (car.global_position.x - c.x + 60.0)
	var top := 0.0; var low := 99.0; var hit_speed := -1.0; var was := 0.0; var stop := -1.0; var log := []
	for i in 600:
		await get_tree().physics_frame; top = maxf(top, car.speed); low = minf(low, car.global_position.y)
		if was - car.speed > 1.5 and hit_speed < 0.0 and absf(off.call()) < edge + 3.0: hit_speed = was; stop = off.call(); log.append("t %.2f s: %.1f -> %.1f m/s in one tick, %.2f m from road centre, y %.2f" % [i / 120.0, was, car.speed, stop, car.global_position.y])
		was = car.speed
		if i % 60 == 59: log.append("t %.1f s off %.2f y %.2f v %.1f" % [(i + 1) / 120.0, off.call(), car.global_position.y, car.speed])
		if i > 300 and absf(car.speed) < 0.15: break
	say("angle %.0f%s" % [angle, " E/W" if ew else " N/S"], "top speed %.1f, lowest y %.2f, ends %.2f m from road centre at %.1f m/s, pitch %.0f" % [top, low, off.call(), car.speed, rad_to_deg(car.rotation.x)]); for l: String in log.slice(0, 8): say("   ", l)
	expect(hit_speed < 0.0, "leaving the asphalt at %.0f degrees does not stop the car dead" % angle, "" if hit_speed < 0.0 else "from %.1f m/s, %.2f m from the road centre (asphalt ends at %.1f)" % [hit_speed, stop, edge])
	if absf(off.call()) < edge - 0.9: say("still on the road", ""); done(); return
	if absf(off.call()) > edge + 6.0: say("drove on over the pavement and the lot", "%.0f m from the road centre" % absf(off.call())); done(); return
	var back := func() -> bool: return absf(off.call()) < edge - 1.4 and car.global_position.y > 3.27
	var tries := []; var out := false
	for w: Array in [["reverse", Vector2(0, 1)], ["forward left", Vector2(-1, -1)], ["reverse right", Vector2(1, 1)], ["forward left", Vector2(-1, -1)], ["reverse left", Vector2(-1, 1)], ["forward right", Vector2(1, -1)], ["reverse", Vector2(0, 1)], ["forward", Vector2(0, -1)]]:
		var from := car.global_position; p.puppet = {"drive": w[1]}
		for i in 300:
			await get_tree().physics_frame
			if back.call(): out = true; break
		tries.append("%s: moved %.1f m, off %.2f, y %.2f" % [w[0], car.global_position.distance_to(from), off.call(), car.global_position.y])
		if out: break
	expect(out, "the car can get back on the road", "%s" % [tries]); done()
