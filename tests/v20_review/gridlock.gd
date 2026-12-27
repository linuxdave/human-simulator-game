extends "res://tests/v20_review/base.gd"
## A player leaves a car standing in the traffic lane and looks round on foot nearby.
func _ready() -> void:
	await boot("GRIDLOCK"); var p := main.human; var c := MuseCityConfig.CENTER; var car: MuseRoadCar = parked()[2]; await board_car(p, car)
	# in the northbound lane on the west side of the inner loop, wherever that runs
	var lane: MuseRoadCar = lanes()[7]; var west := Vector2(INF, 0.0); for s in range(0, int(lane.route_total), 2): var q: Vector2 = lane.point_at(s); if absf(q.y - c.z - 20.0) < 2.0 and q.x < west.x: west = q
	car.global_position = Vector3(west.x, 3.36, west.y); car.rotation.y = PI; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2.ZERO}; await ticks(20); press_use(p); await ticks(120); say("left the car", "%s at %s" % [car.driver == null, car.global_position])
	await place(p, Vector3(west.x + 5.6, 4.2, west.y + 21.5)); var inner := lanes().slice(7, 14); var at := []
	for k in 6:
		await ticks(1200); var stuck := inner.filter(func(q: MuseRoadCar) -> bool: return absf(q.speed) < 0.1).size(); at.append("%d s: %d/7" % [(k + 1) * 10, stuck])
	say("inner loop cars standing still while the player is %.0f m away" % p.global_position.distance_to(car.global_position), at)
	var jam := inner.filter(func(q: MuseRoadCar) -> bool: return absf(q.speed) < 0.1).size(); expect(jam < 3, "one abandoned car does not stop the whole loop", "%d of 7 cars stopped after 60 s" % jam)
	await place(p, Vector3(c.x + 30.0, 4.2, c.z + 25.0)); await ticks(5400); say("player went 150 m away for 45 s", "car %s, stuck now %d/7" % [car.global_position, inner.filter(func(q: MuseRoadCar) -> bool: return absf(q.speed) < 0.1).size()]); done()
