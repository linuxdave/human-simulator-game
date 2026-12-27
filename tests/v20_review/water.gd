extends "res://tests/v20_review/base.gd"
## Two people drive off the quay. Same city, on foot, for comparison: see quay.gd.
func _ready() -> void:
	await boot("WATER"); var p := main.human; var c := MuseCityConfig.CENTER; main.duo.start(); var g := main.duo.guest; var car: MuseRoadCar = parked()[2]; await board_car(p, car); await place(g, car._door_pos(g) + Vector3.UP * 0.35); press_use(g); await ticks(90)
	say("aboard", "driver %s passenger %s" % [car.driver == p, car.passenger == g]); var toasts := []; Bus.toast.connect(func(t: String, _i: String) -> void: toasts.append(t))
	car.global_position = Vector3(c.x + 120.0, 3.4, c.z + 150.0); car.rotation.y = PI; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2(0, -1)}; var t := 0
	var low := 99.0
	while p.city_car and t < 1800 and not (low < -3.0 and p.global_position.y > low + 2.0): await get_tree().physics_frame; t += 1; low = minf(low, p.global_position.y)
	say("recovered after", "%.1f s; P1 %s P2 %s, %.2f m apart; car now at %s; messages %s" % [t / 120.0, p.global_position, g.global_position, p.global_position.distance_to(g.global_position), car.global_position, toasts])
	still(p); still(g); await ticks(240); say("2 s later", "P1 %s state %d; P2 %s state %d" % [p.global_position, p.state, g.global_position, g.state]); expect(p.state in [Human.WALK, Human.CITY_CAR] and g.state in [Human.WALK, Human.CITY_CAR] and p.global_position.y > 2.9 and g.global_position.y > 2.9, "both are on dry land again, beside or in the car", ""); expect(p.global_position.distance_to(car.global_position) < 40.0, "the car is where they are", "%.0f m away" % p.global_position.distance_to(car.global_position)); done()
