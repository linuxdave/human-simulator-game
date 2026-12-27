extends "res://tests/v20_review/base.gd"
## A car that has come over the bridge stands on the 8 m quay strip round the city. Can it get on to any road? Straight at a road end, full throttle.
func _ready() -> void:
	await boot("ENTRY"); var p := main.human; var c := MuseCityConfig.CENTER; var car: MuseRoadCar = parked()[2]; await board_car(p, car); var space := main.get_world_3d().direct_space_state; var ok := 0; var n := 0
	var ground := func(x: float, z: float) -> float: var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 9, z), Vector3(x, -3, z), 1, [car.get_rid(), p.get_rid()])); return r.position.y if not r.is_empty() else NAN
	say("bridge end, quay strip, road end", "y %.2f, %.2f, %.2f" % [ground.call(-285.0, -295.8), ground.call(-284.0, -340.0), ground.call(-292.0, -340.0)])
	var runs := []
	for i in range(-3, 4): runs.append(["E end of the E/W road at z %.0f" % (c.z + i * 50.0), Vector3(c.x + 237.0, 3.05, c.z + i * 50.0), PI / 2.0]); runs.append(["S end of the N/S road at x %.0f" % (c.x + i * 60.0), Vector3(c.x + i * 60.0, 3.05, c.z + 197.0), 0.0])
	for r: Array in runs.slice(0, 14, 2) + runs.slice(1, 14, 2):
		car.global_position = r[1]; car.rotation.y = r[2]; car.speed = 0.0; car.velocity = Vector3.ZERO; car.reset_physics_interpolation(); await ticks(6); p.puppet = {"drive": Vector2(0, -1)}; await ticks(150); n += 1
		var up := car.global_position.y > 3.27 and car.global_position.distance_to(r[1]) > 5.0; ok += int(up); if n in [7, 14] or up: say(r[0], "after 1.25 s of full throttle: moved %.1f m, y %.2f, speed %.1f" % [car.global_position.distance_to(r[1]), car.global_position.y, car.speed])
	expect(ok == n, "a car can drive from the quay strip on to the road network", "%d of %d road ends can be climbed" % [ok, n])
	# the other way round: leaving is possible
	car.global_position = Vector3(c.x + 215.0, 3.36, c.z + 150.0); car.rotation.y = -PI / 2.0; car.speed = 0.0; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2(0, -0.5)}; await ticks(330); say("driving off the road end on to the strip", "at %s, driver aboard %s" % [car.global_position, p.city_car == car]); done()
