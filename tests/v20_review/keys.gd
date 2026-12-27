extends "res://tests/v20_review/base.gd"
## Real keyboard events through the real InputMap, no puppets. Alone; two people on one keyboard; keyboard plus the only gamepad.
func key(h: Human, a: String, down: bool) -> void:
	for e: InputEvent in InputMap.action_get_events(h.act(a)):
		if e is InputEventKey: var k := InputEventKey.new(); k.physical_keycode = e.physical_keycode; k.keycode = e.keycode; k.pressed = down; Input.parse_input_event(k); return
	say("NO KEY for", h.act(a))
func pad(h: Human, a: String, down: bool) -> void:
	for e: InputEvent in InputMap.action_get_events(h.act(a)):
		if e is InputEventJoypadButton: var b := InputEventJoypadButton.new(); b.device = e.device; b.button_index = e.button_index; b.pressed = down; b.pressure = 1.0 if down else 0.0; Input.parse_input_event(b); return
	say("NO PAD BUTTON for", h.act(a))
func tap(h: Human, a: String, by_pad := false) -> void:
	if by_pad: pad(h, a, true); await ticks(8); pad(h, a, false)
	else: key(h, a, true); await ticks(8); key(h, a, false)
	await ticks(8)
func _ready() -> void:
	await boot("KEYS"); var a := main.human; var ca: MuseRoadCar = parked()[0]; var cb: MuseRoadCar = parked()[2]; await to_car(a, ca); a.puppet = {}; await ticks(5); await tap(a, "use"); await ticks(90); expect(ca.driver == a, "alone: the Use key boards", "")
	key(a, "forward", true); await ticks(150); var v := ca.speed; var yaw := ca.rotation.y; key(a, "left", true); await ticks(30); key(a, "left", false); key(a, "forward", false); expect(v > 5.0 and ca.rotation.y > yaw + 0.05, "alone: W drives and A steers left", "%.1f m/s, turned %.2f rad" % [v, ca.rotation.y - yaw]); key(a, "back", true); await ticks(260); expect(ca.speed < -2.0, "alone: S brakes and then reverses", "%.1f m/s" % ca.speed); key(a, "back", false); await ticks(150); await tap(a, "use"); await ticks(120); expect(a.city_car == null, "alone: the Use key gets out", "")
	main.duo.start(); await ticks(20); var b := main.duo.guest; ca = parked()[4]; say("two people, no gamepad", Controls.who_has().replace("\n", " ")); await to_car(a, ca); await to_car(b, cb); a.puppet = {}; b.puppet = {}; await ticks(5); await tap(a, "use"); await tap(b, "use"); await ticks(90); expect(ca.driver == a and cb.driver == b, "one keyboard: both board their own car", "%s / %s" % [ca.driver, cb.driver]); key(a, "forward", true); key(b, "forward", true); await ticks(120); expect(ca.speed > 4.0 and cb.speed > 4.0, "one keyboard: W and Up drive both cars at once", "%.1f / %.1f m/s" % [ca.speed, cb.speed]); key(a, "forward", false); key(b, "forward", false); await ticks(260)
	await tap(a, "use"); await tap(b, "use"); await ticks(120); Controls.pretend = [0]; Input.joy_connection_changed.emit(0, true); await ticks(10); say("two people, one gamepad", Controls.who_has().replace("\n", " ")); ca = parked()[6]; await to_car(a, ca); await place(b, ca.global_transform * Vector3(4.0, 0.4, 0.2)); a.puppet = {}; b.puppet = {}; await ticks(5); await tap(a, "use"); await ticks(90); await place(b, ca._door_pos(b) + Vector3.UP * 0.35); b.puppet = {}; await ticks(5); await tap(b, "use", true); await ticks(90); expect(ca.driver == a and ca.passenger == b, "keyboard drives, gamepad boards as passenger", "driver %s passenger %s" % [ca.driver == a, ca.passenger == b]); done()
