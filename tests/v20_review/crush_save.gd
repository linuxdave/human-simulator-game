extends "res://tests/v20_review/base.gd"
## --stage 1: get pressed into the ground by the lift, let the normal 5 s autosave run, store. --stage 2: a new process loads that save the normal way.
func _ready() -> void:
	if arg("--stage", "1") == "1":
		await boot("CRUSHSAVE1"); var p := main.human; var e: MuseElevator = lifts()[11]
		await place(p, e._ground + Vector3(0, 0.3, 7)); await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 1500); e._request(p, true); await until(func() -> bool: return e.at_roof and e.phase == MuseElevator.Phase.CLOSED, 6000)
		await walk(p, e.global_position, 600, false, 1.0); say("prompt", offer(p)); press_use(p); await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.OPEN, 6000); await ticks(800)
		say("crushed at", "%s; last_safe %s; Save.state.at %s; stored %s to %s" % [p.global_position, p.last_safe, Save.state.at, Save.store(), Save.path()]); done(); return
	tag = "CRUSHSAVE2"; Quality.hold = true; say("loaded from disk", "at %s" % [Save.state.at]); main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); add_child(main)
	while not main.ready_to_play: await get_tree().process_frame
	main.play(); var p := main.human; still(p); await ticks(240); var from := p.global_position; var far := 0.0; var high := p.global_position.y; say("2 s after loading", from)
	for s in 16:
		var a := s * TAU / 8.0; p.puppet = {"move": Vector3(sin(a), 0, cos(a)), "run": 1, "jump": 2 if s % 2 else 0}
		for i in 90: await get_tree().physics_frame; far = maxf(far, Vector2(p.global_position.x - from.x, p.global_position.z - from.z).length()); high = maxf(high, p.global_position.y)
	expect(high > 3.0, "after restarting the game the player can play on", "12 s of running and jumping: at most %.2f m from the spot, highest y %.2f, street is y 3.25, city floor 3.0" % [far, high]); done()
