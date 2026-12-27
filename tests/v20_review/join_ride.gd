extends "res://tests/v20_review/base.gd"
## Player two joins, and leaves, while player one is in a city vehicle.
func _ready() -> void:
	await boot("JOIN"); var p := main.human; var c := MuseCityConfig.CENTER; var mode := arg("--mode", "car")
	if mode == "car":
		var car: MuseRoadCar = parked()[2]; if not await board_car(p, car): expect(false, "boarded"); done(); return
		car.global_position = Vector3(c.x + 2.7, 3.36, c.z + 140.0); car.rotation.y = 0.0; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2(0, -1)}; await ticks(260)
		var v := car.speed; main.duo.start(); var g := main.duo.guest; await ticks(2); say("P2 joins while P1 drives at %.1f m/s" % v, "P2 at %s, state %d, %.1f m from the car, passenger seat free: %s" % [g.global_position, g.state, g.global_position.distance_to(car.global_position), car.passenger == null])
		still(g); await ticks(240); say("2 s later", "gap %.0f m, car %.1f m/s" % [g.global_position.distance_to(car.global_position), car.speed]); await ticks(360); var gap := g.global_position.distance_to(p.global_position)
		expect(car.passenger == g or gap < 45.0, "P2 is with P1 or is fetched when left behind", "%.0f m apart 5 s after joining; outside the city the leash fetches at %.0f m" % [gap, Duo.LEASH])
	elif mode == "lift":
		var e: MuseElevator = lifts()[4]; await place(p, e._street_exit + Vector3.UP * 0.3); press_use(p)
		if p.city_lift == null: await until(func() -> bool: return e.phase == MuseElevator.Phase.OPEN, 1500); press_use(p)
		await until(func() -> bool: return e.cabin.global_position.y > e._ground.y + 60.0, 6000); main.duo.start(); var g := main.duo.guest; still(g); await ticks(4)
		say("P2 joins while P1 rides a %.0f m lift" % (e._top.y - e._ground.y), "P2 at %s state %d, P1 at %s, passengers %d" % [g.global_position, g.state, p.global_position, e.passengers.size()]); var worst := 0.0
		for i in 240: await get_tree().physics_frame; worst = maxf(worst, p.global_position.y - g.global_position.y)
		say("2 s later", "P2 %.1f m below P1, furthest %.1f m" % [p.global_position.y - g.global_position.y, worst]); await until(func() -> bool: return p.city_lift == null, 6000); await ticks(500)
		say("P1 arrived", "P1 %s; P2 %s state %d; phase %s; P2 prompt '%s'" % [p.global_position, g.global_position, g.state, MuseElevator.Phase.keys()[e.phase], offer(g)])
		var d := g.global_position - e.cabin.global_position; expect(not (absf(d.x) < 1.7 and absf(d.z) < 1.65 and absf(d.y) < 2.6 and offer(g) == ""), "P2 ends up free", "in the shut cabin without a prompt: %s" % d)
	elif mode == "stop":
		var car: MuseRoadCar = parked()[2]; main.duo.start(); var g := main.duo.guest
		if not await board_car(g, car): expect(false, "boarded"); done(); return
		# P2 drives over the quay edge and leaves the game in the air: Duo.stop -> put -> detach
		car.global_position = Vector3(c.x + 120.0, 3.4, c.z + 170.0); car.rotation.y = PI; car.reset_physics_interpolation(); g.puppet = {"drive": Vector2(0, -1)}; await until(func() -> bool: return car.global_position.z > c.z + 201.5, 900); await ticks(12)
		var y := car.global_position.y; main.duo.stop(); await ticks(600); expect(car.global_position.y < y - 1.0 or car.global_position.distance_to(car.home.origin) < 1.0, "a car left in the air falls (or has been sent home)", "driver left at y %.2f; 5 s later the empty car is at %s" % [y, car.global_position])
	elif mode == "passenger":
		var car: MuseRoadCar = parked()[2]; main.duo.start(); var g := main.duo.guest; await board_car(p, car); await place(g, car._door_pos(g) + Vector3.UP * 0.35); press_use(g); await ticks(90); say("both aboard", "%s %s" % [car.driver == p, car.passenger == g])
		await ticks(60); press_use(p); await ticks(120); say("driver got out", "driver %s passenger %s prompt for the passenger '%s'" % [car.driver, car.passenger == g, offer(g)]); g.puppet = {"drive": Vector2(0, -1)}; await ticks(240)
		expect(absf(car.speed) > 1.0, "the passenger can drive on when the driver has left", "speed %.1f" % car.speed)
	done()
