extends "res://tests/v20_review/base.gd"
## Does a stick, a button or a key that is held down while the hands are dealt afresh ever come up again?
func stick(d: int, v: float) -> void: var m := InputEventJoypadMotion.new(); m.device = d; m.axis = JOY_AXIS_LEFT_Y; m.axis_value = v; Input.parse_input_event(m); await ticks(4)
func a_button(d: int, down: bool) -> void: var b := InputEventJoypadButton.new(); b.device = d; b.button_index = JOY_BUTTON_A; b.pressed = down; Input.parse_input_event(b); await ticks(4)
func w_key(down: bool) -> void: var k := InputEventKey.new(); k.physical_keycode = KEY_W; k.pressed = down; Input.parse_input_event(k); await ticks(4)
func held() -> String: return ", ".join(["forward", "2_forward", "jump", "2_jump"].filter(func(a: String) -> bool: return InputMap.has_action(a) and Input.is_action_pressed(a)))
func fresh() -> void: for a: String in InputMap.get_actions(): Input.action_release(a)
func _ready() -> void:
	await boot("STICK"); Controls.pretend = [0, 1]
	await stick(0, -1.0); main.duo.start(); await ticks(4); await stick(0, 0.0); expect(held() == "", "a stick held while the second one joins comes up again", "still held: " + held()); fresh()
	await stick(0, -1.0); Controls.swap(); await ticks(4); await stick(0, 0.0); expect(held() == "", "a stick held while they swap comes up again", "still held: " + held()); fresh()
	await a_button(0, true); Controls.swap(); await ticks(4); await a_button(0, false); expect(held() == "", "a button held while they swap comes up again", "still held: " + held()); fresh()
	await stick(0, -1.0); main.duo.stop(); await ticks(4); await stick(0, 0.0); expect(held() == "", "a stick held while the second one leaves comes up again", "still held: " + held()); fresh()
	await w_key(true); main.duo.start(); await ticks(4); await w_key(false); expect(held() == "", "a key held while the second one joins comes up again", "still held: " + held()); fresh()
	var car: MuseRoadCar = parked()[2]; var g := main.duo.guest; await to_car(g, car); press_use(g); await ticks(90); g.puppet = {}; await stick(1, -1.0); await ticks(110); var v := car.speed		# it has not reached the street yet, where others drive
	Input.joy_connection_changed.emit(1, false); await ticks(4); if main.ui.menu: main.ui.close()
	await ticks(360); expect(absf(car.speed) < 1.0 and v > 5.0, "a car whose driver's gamepad has gone rolls to a stop", "from %.1f to %.1f m/s, still held: %s" % [v, car.speed, held()]); done()
