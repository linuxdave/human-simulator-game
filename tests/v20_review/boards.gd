extends "res://tests/v20_review/base.gd"
## Mission board pressed twice; pause menu from player two's pad; loading a save whose position is now occupied by a V20 car or lift.
func _ready() -> void:
	await boot("BOARDS"); var p := main.human; var ms: Node = main.muse_city.missions
	var boards := get_tree().get_nodes_in_group("usable").filter(func(n: Node) -> bool: return n is Node3D and n.global_position.distance_to(Vector3(-480, 4, -447)) < 9.0 and n.has_method("use_text")); say("boards", boards.map(func(n: Node) -> String: return n.use_text()))
	for b: Node3D in boards:
		await place(p, b.global_position + Vector3(0, 0.2, 1.2)); say("prompt", offer(p)); press_use(p); await ticks(10); var id := String(ms.active_mission.get(0, "")); if id == "": continue
		ms.progress[0][id] = 2
		say("mission '%s' at 2 done, prompt" % id, offer(p)); press_use(p); await ticks(10); expect(int(ms.progress[0][id]) == 2, "pressing the board again keeps the progress", "2 done before, now %s" % [ms.progress[0]]); break
	Controls.pretend = [0, 1]; main.duo.start(); await ticks(20); p.puppet = {}; main.duo.guest.puppet = {}
	for a in ["pause", "2_pause"]: say("InputMap %s" % a, InputMap.action_get_events(a).map(func(e: InputEvent) -> String: return "pad%d" % e.device if e is InputEventJoypadButton else e.as_text()) if InputMap.has_action(a) else "does not exist")
	var e := InputEventJoypadButton.new(); e.device = 1; e.button_index = JOY_BUTTON_START; e.pressed = true; Input.parse_input_event(e); await ticks(8); expect(main.ui.menu != null, "player two can open the pause menu (the only way out of the lift and the sea)", ""); if main.ui.menu: main.ui.close()
	main.duo.stop(); get_tree().paused = false
	for w: Array in [["parked car", parked()[2].global_position], ["lift cabin at the street", lifts()[3]._ground], ["traffic lane", Vector3(lanes()[2].global_position)]]:
		p.put(w[1] + Vector3.UP * 0.05); still(p); await ticks(240); say("spawned inside a %s" % w[0], "2 s later %s, moved %.1f m, on floor %s, state %d" % [p.global_position, p.global_position.distance_to(w[1]), p.is_on_floor(), p.state])
	done()
