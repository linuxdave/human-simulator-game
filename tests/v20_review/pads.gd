extends "res://tests/v20_review/base.gd"
## Two gamepads, real InputEvents through the real InputMap, no puppets: enter, drive, brake, get out, swap, unplug.
func send(h: Human, a: String, v: float) -> void:
	for e: InputEvent in InputMap.action_get_events(h.act(a)):
		if e is InputEventJoypadMotion: var m := InputEventJoypadMotion.new(); m.device = e.device; m.axis = e.axis; m.axis_value = v * signf(e.axis_value); Input.parse_input_event(m); return
		if e is InputEventJoypadButton: var b := InputEventJoypadButton.new(); b.device = e.device; b.button_index = e.button_index; b.pressed = v > 0.5; b.pressure = v; Input.parse_input_event(b); return
	say("no pad event for", h.act(a))
func tap(h: Human, a: String) -> void: send(h, a, 1.0); await ticks(8); send(h, a, 0.0); await ticks(8)
func devs(h: Human) -> String:
	var s := []; for a in ["forward", "use", "flop"]: s.append("%s:%s" % [a, InputMap.action_get_events(h.act(a)).map(func(e: InputEvent) -> String: return "pad%d" % e.device if e is InputEventJoypadButton or e is InputEventJoypadMotion else "key")])
	return ", ".join(s)
func _ready() -> void:
	await boot("PADS"); Controls.pretend = [0, 1]; main.duo.start(); var a := main.human; var b := main.duo.guest; var ca: MuseRoadCar = parked()[0]; var cb: MuseRoadCar = parked()[2]; say("P1", devs(a)); say("P2", devs(b)); say("who has what", Controls.who_has())
	await to_car(a, ca); await to_car(b, cb); a.puppet = {}; b.puppet = {}; await ticks(10); await tap(a, "use"); await ticks(90); expect(ca.driver == a and cb.driver == null, "pad 0 'use' boards P1 only", ""); await tap(b, "use"); await ticks(90); expect(cb.driver == b, "pad 1 'use' boards P2", "")
	send(a, "forward", 1.0); await ticks(120); expect(ca.speed > 3.0 and absf(cb.speed) < 0.1, "P1's stick drives only P1's car", "%.1f / %.1f m/s" % [ca.speed, cb.speed]); send(b, "forward", 1.0); await ticks(60); var yaw := ca.rotation.y; var yb := cb.rotation.y; send(b, "right", 1.0); await ticks(40); expect(absf(ca.rotation.y - yaw) < 0.01 and absf(cb.rotation.y - yb) > 0.05, "P2's steering stays with P2", "%.2f / %.2f rad" % [ca.rotation.y - yaw, cb.rotation.y - yb]); send(b, "right", 0.0)
	say("prompt while driving", "P1 '%s' / P2 '%s'" % [offer(a), offer(b)]); send(a, "forward", 0.0); send(a, "flop", 1.0); await ticks(140); expect(absf(ca.speed) < 0.3, "flop button brakes", "%.2f" % ca.speed); send(a, "flop", 0.0)
	# pad 1 goes away while P2 holds full throttle
	var v := cb.speed; Controls.pretend = [0]; Input.joy_connection_changed.emit(1, false); await ticks(4); expect(not "pad0" in str(devs(b)) and "pad0" in str(devs(a)), "player one's gamepad stays with player one", "P1 %s | P2 %s" % [devs(a), devs(b)])
	if main.ui.menu: say("the game stops and says", " ".join(main.ui.menu.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))); main.ui.close()
	await ticks(240); say("P2's pad unplugged at %.1f m/s with the stick held" % v, "2 s later %.1f m/s; P2 now %s; who has what: %s" % [cb.speed, devs(b), Controls.who_has()]); expect(cb.speed < v - 1.0 or cb.speed < 1.0, "a car does not keep full throttle when its driver's pad goes away", "%.1f m/s" % cb.speed)
	Controls.pretend = [0, 1]; Input.joy_connection_changed.emit(1, true); await ticks(30); if main.ui.menu: main.ui.close(); await ticks(10)
	say("pad back", "P1 %s | P2 %s | %s" % [devs(a), devs(b), Controls.who_has()])
	var spot := ca.global_position; await tap(a, "use"); await ticks(120); expect(a.city_car == null, "P1 gets out with pad 'use'", "%s" % [a.global_position.distance_to(spot)]); done()
