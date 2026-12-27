extends "res://tests/v20_review/base.gd"
## Where can a car go at the old-town end of the bridge?
func _ready() -> void:
	await boot("TOWNEND"); var p := main.human; var car: MuseRoadCar = parked()[2]; await board_car(p, car); var far := {}
	for deg in [0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330]:
		car.global_position = Vector3(25.4, 0.6, -63.0); car.rotation.y = deg_to_rad(deg); car.speed = 0.0; car.velocity = Vector3.ZERO; car.reset_physics_interpolation(); await ticks(20); p.puppet = {"drive": Vector2(0, -1)}; var was := 0.0; var note := ""
		for i in 420:
			await get_tree().physics_frame; if p.city_car == null: note = "fell in the sea"; break
			if was - car.speed > 2.0 and note == "": var c := car.get_last_slide_collision(); note = "%.0f -> %.0f m/s against %s, contact %.2f m above the wheels" % [was, car.speed, (c.get_collider() as Node).name if c else "?", c.get_position().y - car.global_position.y if c else 0.0]
			was = car.speed
		far[deg] = "%.0f m, %s" % [Vector2(car.global_position.x - 25.4, car.global_position.z + 63.0).length(), note if note != "" else "free"]
		if p.city_car == null: await ticks(60); p.put(Main.START_AT + Vector3.UP); await ticks(80); await board_car(p, car)
	for d in far: say("heading %d" % d, far[d])
	done()
