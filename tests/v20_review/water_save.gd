extends "res://tests/v20_review/base.gd"
## --stage 1: drive off the quay, let the car rescue its driver and the normal 5 s autosave run, store. --stage 2: a new process loads that save the normal way. Same HOME for both.
func _ready() -> void:
	if arg("--stage", "1") == "1":
		await boot("WATERSAVE1"); var p := main.human; var c := MuseCityConfig.CENTER; var car: MuseRoadCar = parked()[2]; await board_car(p, car)
		car.global_position = Vector3(c.x + 120.0, 3.4, c.z + 150.0); car.rotation.y = PI; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2(0, -1)}; await until(func() -> bool: return p.city_car == null, 1800); still(p); await ticks(800)
		say("after driving off the quay", "driver at %s, state %d; last_safe %s; saved position %s; stored %s" % [p.global_position.snapped(Vector3.ONE * 0.01), p.state, p.last_safe.snapped(Vector3.ONE * 0.01), Save.state.at, Save.store()]); done(); return
	tag = "WATERSAVE2"; Quality.hold = true; say("loaded from disk", "at %s" % [Save.state.at]); main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); add_child(main)
	while not main.ready_to_play: await get_tree().process_frame
	main.play(); var p := main.human; still(p); await ticks(600); expect(p.state == Human.WALK and p.global_position.y > 2.5, "after a restart the player stands on land", "5 s after loading: %s, state %d (2 = swimming)" % [p.global_position.snapped(Vector3.ONE * 0.01), p.state]); done()
