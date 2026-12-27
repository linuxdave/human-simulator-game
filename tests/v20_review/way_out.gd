extends "res://tests/v20_review/base.gd"
## What gets a stranded player out again today? --case cabin (shut in the lift at the roof) | ground (pressed under the street) | sea (off the quay)
func press(words: String) -> bool:
	await get_tree().process_frame; await get_tree().process_frame
	for b: Button in main.ui.find_children("*", "Button", true, false):
		if b.text.strip_edges() == words and b.is_visible_in_tree(): b.pressed.emit(); return true
	return false
func go_home() -> void:		# the real pause menu, the real buttons. While two are playing it asks who goes, since 0.21.0
	main.ui.pause(); if not await press("Go home"): say("no 'Go home' button found")
	if await press("Blue"): say("asked who goes home", "Blue")
func _ready() -> void:
	await boot("WAYOUT"); var p := main.human; var e: MuseElevator = lifts()[11]; var what := arg("--case", "cabin")
	if what == "sea":
		var c := MuseCityConfig.CENTER; var car: MuseRoadCar = parked()[0]; await board_car(p, car); car.global_position = Vector3(c.x + 120.0, 3.4, c.z + 150.0); car.rotation.y = PI; car.reset_physics_interpolation()
		p.puppet = {"drive": Vector2(0, -1)}; await until(func() -> bool: return p.city_car == null, 1800); still(p); await ticks(400)
	else:
		main.duo.start(); var g := main.duo.guest; still(g); await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 1500); e._request(g, true); await until(func() -> bool: return e.at_roof and e.phase == MuseElevator.Phase.CLOSED, 6000)
		if what == "ground": await place(p, e._ground + Vector3(0.0, 0.3, 7.0)); await walk(p, e.global_position, 600, false, 0.8); press_use(p); await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.CLOSED, 6000)
		else: p.put(e.cabin.global_position + Vector3.UP * 0.25, 0.0); still(p); await ticks(120)
	say("stranded", "case %s: at %s, state %d (2 = swimming), prompt '%s'" % [what, p.global_position, p.state, offer(p)])
	if what == "cabin":		# somebody else, already down in the street, presses Use there
		var g := main.duo.guest; await place(g, e._street_exit + Vector3.UP * 0.3); say("second player in the street is offered", offer(g)); press_use(g); await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.OPEN, 6000)
		await walk(p, e._street_exit, 300); expect(p.global_position.distance_to(e._street_exit) < 1.5, "a second player in the street can fetch them down", "at %s, %.1f m from the street door" % [p.global_position, p.global_position.distance_to(e._street_exit)])
		main.duo.stop() if main.duo.has_method("stop") else null; await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 1500); p.put(e.cabin.global_position + Vector3.UP * 0.25, 0.0); still(p); await ticks(120); say("shut in again", "at %s" % p.global_position)
	await go_home(); await ticks(360)
	expect(p.state == Human.WALK and p.is_on_floor() and Vector2(p.global_position.x - Main.START_AT.x, p.global_position.z - Main.START_AT.z).length() < 6.0, "Pause, Go home gets them out", "at %s, state %d, on the floor %s" % [p.global_position, p.state, p.is_on_floor()]); done()
