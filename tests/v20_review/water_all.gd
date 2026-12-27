extends "res://tests/v20_review/base.gd"
## Drive off the city in different places, at different speeds: where does the recovery put the driver?
func _ready() -> void:
	await boot("WATERALL"); var p := main.human; var c := MuseCityConfig.CENTER; var half := MuseCityConfig.SIZE * 0.5; var bad := 0; var n := 0; var car: MuseRoadCar = parked()[2]; var only := int(arg("--side", "-1"))
	for w: Array in [["south", Vector3(c.x + 60, 3.4, c.z + half.y - 20), PI, 1.0], ["south slow", Vector3(c.x + 60, 3.4, c.z + half.y - 7), PI, 0.35], ["north", Vector3(c.x + 60, 3.4, c.z - half.y + 20), 0.0, 1.0], ["west", Vector3(c.x - half.x + 20, 3.4, c.z + 50), PI / 2.0, 1.0], ["east", Vector3(c.x + half.x - 20, 3.4, c.z + 50), -PI / 2.0, 1.0], ["bridge, open first span", Vector3(28.0, 0.9, -95.0), -PI / 2.0, 1.0]]:
		p.put(Main.START_AT + Vector3.UP); await ticks(80); if not await board_car(p, car): say("could not board", w[0]); continue
		car.global_position = w[1]; car.rotation.y = w[2]; car.speed = 0.0; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2(0, -w[3])}; var t := 0; var low := 99.0; var edge := Vector3.ZERO
		while p.city_car and t < 1500 and not (low < main.world.terrain.sea - 0.4 and p.global_position.y > low + 2.0): await get_tree().physics_frame; t += 1; low = minf(low, p.global_position.y); if p.global_position.y > 0.5 and low > 0.5: edge = p.global_position
		var at := p.global_position; await ticks(180); var held := p.global_position; still(p); await ticks(200); n += 1; var wet := p.state == Human.SWIM or p.global_position.y < main.world.surface(p.global_position); if wet: bad += 1
		say(w[0], "in the water after %.1f s; put back at %s, %.0f m from the edge; pedal still down for 1.5 s: %s; then %s, %s; car is %.0f m away" % [t / 120.0, at.snapped(Vector3.ONE * 0.1), at.distance_to(edge), held.snapped(Vector3.ONE * 0.1), p.global_position.snapped(Vector3.ONE * 0.1), "IN THE SEA" if wet else "dry", p.global_position.distance_to(car.global_position)])
	expect(bad == 0, "driving into the water puts the driver back on dry land", "%d of %d ended up swimming" % [bad, n]); done()
