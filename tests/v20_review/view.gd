extends "res://tests/v20_review/base.gd"
## How much moving traffic does somebody see where the game sends him? Two minutes of real traffic, sampled 4 times a second.
func _ready() -> void:
	await boot("VIEW"); var c := MuseCityConfig.CENTER; var spots := {"bridge end": Vector3(-290, 3, -298), "mission boards": Vector3(-480, 3, -447), "plaza fountain": Vector3(c.x + 30, 3, c.z + 25), "Skyglass sign": Vector3(c.x + 90, 3, c.z + 55), "parked car 3": parked()[2].global_position}; var near := {}; var seen := {}; var n := 0
	main.human.put(Main.START_AT + Vector3.UP); still(main.human)
	for k in spots: near[k] = 1e9; seen[k] = 0
	for t in 480:
		await ticks(30); n += 1
		for k: String in spots:
			var d := 1e9; for car: MuseRoadCar in lanes(): d = minf(d, car.global_position.distance_to(spots[k]))
			near[k] = minf(near[k], d); if d < 40.0: seen[k] += 1
	for k: String in spots: say(k, "nearest a moving car ever comes %.0f m; a car within 40 m %.0f%% of the time" % [near[k], 100.0 * seen[k] / n])
	for a: Vector3 in [Vector3(-84, 4.2, -290), Vector3(-490, 3.5, -465), Vector3(-610, 120, -515), Vector3(-715, 3.8, -645), Vector3(28, 1, -90)]: say("place name at %s" % a, main.area_at(a).get("name", "(none)"))
	done()
