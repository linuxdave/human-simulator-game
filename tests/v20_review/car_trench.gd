extends "res://tests/v20_review/base.gd"
## A player's car leaves the asphalt at a chosen angle (--angle, degrees off the road direction) and tries to come back.
func _ready() -> void:
	await boot("TRENCH"); var p := main.human; var c := MuseCityConfig.CENTER; var angle := float(arg("--angle", "20")); var ew := flag("--ew")
	var car: MuseRoadCar = parked()[2]
	if not await board_car(p, car): expect(false, "boarded"); done(); return
	# Road centre line, mid-block. The car is put on the road (as if driven there) and accelerates by itself, full throttle, no steering.
	# Where that is depends on what stands beside the road: of all the streets and all the places along them, the first at which nothing solid is in the way from the start to three metres beyond the kerb. The other cars are taken off the roads, this is about the kerb.
	var kerb: MuseKerb = main.muse_city.traffic.kerb; for i in kerb.spaces.size(): if kerb.spaces[i].car == null and kerb.spaces[i].at.origin.distance_to(c) < 230.0: kerb._show(kerb.spaces[i], false)
	for other: MuseRoadCar in main.muse_city.traffic.cars: if other != car: other.collision_layer = 0; other.collision_mask = 0; other.visible = false
	var edge := 6.0 if ew else 7.0; var a := deg_to_rad(angle); var along := cos(a); var across := sin(a); var gap := edge - 0.93 + 4.5; var run_up := minf(gap / maxf(across, 0.02), 30.0); var road := 0.0; var found := false
	var shape := BoxShape3D.new(); shape.size = Vector3(1.9, 1.24, 4.3); var look := PhysicsShapeQueryParameters3D.new(); look.shape = shape; look.collision_mask = 1; look.exclude = [car.get_rid(), p.get_rid()]; await ticks(3)
	for n in 8 * 81:
		var k := n % 8 - 3; var q := (n / 8 - 40) * 4.5; var from := Vector3(c.x + q - along * run_up, 3.36, c.z + k * 50.0 + edge - 0.93 - across * run_up) if ew else Vector3(c.x + k * 60.0 + edge - 0.93 - across * run_up, 3.36, c.z + q + along * run_up)
		if k > 3: continue
		look.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0 - a if ew else -a), from + Vector3.UP * 0.8); look.motion = (Vector3(along, 0, across) if ew else Vector3(across, 0, -along)) * (run_up + 4.0 / maxf(across, 0.3)); var space := main.get_world_3d().direct_space_state
		if not space.intersect_shape(look, 1).is_empty() or space.cast_motion(look)[0] < 1.0 or space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP, from + Vector3.DOWN, 1)).is_empty(): continue
		road = c.z + k * 50.0 if ew else c.x + k * 60.0; car.global_position = from; car.rotation.y = -PI / 2.0 - a if ew else -a; found = true; say("tried at", from.snappedf(0.1)); break
	if not found: expect(false, "a free piece of kerb"); done(); return
	car.speed = 0.0; car.velocity = Vector3.ZERO; car.reset_physics_interpolation(); await ticks(10); p.puppet = {"drive": Vector2(0, -1)}
	var off := func() -> float: return (car.global_position.z - road) if ew else (car.global_position.x - road)
	var top := 0.0; var low := 99.0; var hit_speed := -1.0; var was := 0.0; var stop := -1.0; var log := []
	for i in 600:
		await get_tree().physics_frame; top = maxf(top, car.speed); low = minf(low, car.global_position.y)
		if was - car.speed > 1.5 and hit_speed < 0.0 and absf(off.call()) < edge + 3.0:
			for z in car.get_slide_collision_count(): var hit := car.get_slide_collision(z); say("ran into", "%s/%s at %s" % [hit.get_collider().get_parent().name, hit.get_collider().name, hit.get_position().snappedf(0.01)])
			hit_speed = was; stop = off.call(); log.append("t %.2f s: %.1f -> %.1f m/s in one tick, %.2f m from road centre, y %.2f" % [i / 120.0, was, car.speed, stop, car.global_position.y])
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
