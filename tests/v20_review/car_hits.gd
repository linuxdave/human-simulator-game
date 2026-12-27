extends "res://tests/v20_review/base.gd"
## What a player's car does to what it runs into, at speed. --what prop kind, or p2.
var c := MuseCityConfig.CENTER
func _ready() -> void:
	await boot("CARHIT"); var p := main.human; var car: MuseRoadCar = parked()[2]; var what := arg("--what", "chair"); var z := c.z + 20.0
	if not await board_car(p, car): expect(false, "boarded"); done(); return
	car.global_position = Vector3(c.x, 3.36, c.z + 60.0); car.rotation.y = 0.0; car.reset_physics_interpolation(); await ticks(10)
	var body: Node3D
	if what == "p2": main.duo.start(); await place(main.duo.guest, Vector3(c.x, 3.6, z)); body = main.duo.guest
	elif what == "scooter":
		body = main.find_children("*", "Scooter", true, false)[0]; body.global_position = Vector3(c.x, 3.6, z); body.reset_physics_interpolation()
	elif what != "nothing": body = Prop.make(what, Transform3D(Basis(), Vector3(c.x, 3.45, z))); main.world.props.add_child(body)
	await ticks(60); var at := body.global_position if body else Vector3.ZERO
	p.puppet = {"drive": Vector2(0, -1)}; var was := 0.0; var top := 0.0; var hit := -1.0; var after := []; var stopped := 0
	for i in 720:
		await get_tree().physics_frame; top = maxf(top, car.speed)
		if hit < 0.0 and was - car.speed > 1.5: hit = was; after = [car.speed, i / 120.0, car.global_position.z]
		if hit > 0.0 and absf(car.speed) < 0.3: stopped += 1
		was = car.speed
	var mass := "%.1f kg" % (body as RigidBody3D).mass if body is RigidBody3D else ""
	say("%s %s" % [what, mass], "top %.1f m/s; %s; standing still for %.1f s of the rest at full throttle; car travelled %.0f m; object moved %.2f m" % [top, "no sudden stop" if hit < 0.0 else "%.1f -> %.1f m/s in one tick" % [hit, after[0]], stopped / 120.0, c.z + 60.0 - car.global_position.z, body.global_position.distance_to(at) if body else 0.0])
	if body: expect(hit < 0.0 or stopped < 60, "a car at speed is not stopped dead by a %s" % what, "")
	if what == "p2": expect(main.duo.guest.global_position.distance_to(at) > 1.0, "the player who is hit reacts", "moved %.2f m, state %d" % [main.duo.guest.global_position.distance_to(at), main.duo.guest.state])
	done()
