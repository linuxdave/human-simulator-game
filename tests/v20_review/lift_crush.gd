extends "res://tests/v20_review/base.gd"
## The cabin comes down on a player who stands in the open shaft at street level.
func _ready() -> void:
	await boot("CRUSH"); var p := main.human; var e: MuseElevator = lifts()[int(arg("--lift", "11"))]; main.duo.start(); var p2 := main.duo.guest
	# P2 takes the lift up; P1 then walks into the empty shaft from the street, with his own feet.
	await place(p2, e._street_exit + Vector3.UP * 0.3); press_use(p2)
	if p2.city_lift == null: await until(func() -> bool: return e.phase == MuseElevator.Phase.OPEN, 1500); press_use(p2)
	await until(func() -> bool: return e.at_roof and p2.city_lift == null, 6000); await place(p, e._ground + Vector3(0, 0.3, 5.0)); var gap := await walk(p, e._ground, 400, false, 0.2)
	expect(gap > 1.6, "something keeps people out of the shaft while the cabin is up", "walked to %.2f m from its middle, y %.2f" % [gap, p.global_position.y])
	await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 900); say("P1's prompt while standing under the lift", offer(p)); press_use(p)
	await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.OPEN, 6000); await ticks(30); var y := p.global_position.y
	expect(y > e._ground.y - 0.4, "the player is not pressed into the ground", "y %.2f, street %.2f, on floor %s, state %d" % [y, e._ground.y, p.is_on_floor(), p.state])
	var free := false; var best := -99.0
	for s in 30:
		var a := s * TAU / 8.0; p.puppet = {"move": Vector3(sin(a), 0, cos(a)), "run": 1, "jump": 2 if s % 2 else 0, "flop": 2 if s % 7 == 6 else 0}
		for i in 100: await get_tree().physics_frame; best = maxf(best, p.global_position.y)
		if p.global_position.y > e._ground.y - 0.4 and Vector2(p.global_position.x - e._ground.x, p.global_position.z - e._ground.z).length() > 3.0: free = true; break
	expect(free, "the player can walk out again", "after 25 s of trying: %s, highest y %.2f, state %d, prompt '%s'" % [p.global_position, best, p.state, offer(p)])
	main.ui.call("go_home", 0) if main.ui.has_method("go_home") else main.ui._home(); still(p); await ticks(60); say("menu > Go home", p.global_position); done()
