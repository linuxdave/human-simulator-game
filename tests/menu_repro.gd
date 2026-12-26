extends Node
var main: Main
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Save.state = Save.fresh()
	Save.state.settings.fullscreen = false
	Save.state.settings.snow = "off"
	Save.state.settings.mood = "morning"
	Controls.pretend = [0,1]
	Controls.share(false)
	print("ui_accept mapping: ",InputMap.action_get_events("ui_accept"))
	print("menu_ok mapping: ",InputMap.action_get_events("menu_ok"))
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	while not main or not main.ready_to_play: await get_tree().process_frame
	main.play()
	await frames(5)
	await button(JOY_BUTTON_START,0,true)
	await button(JOY_BUTTON_START,0,false)
	print("start ",focus())
	await button(JOY_BUTTON_DPAD_DOWN,0,true)
	await button(JOY_BUTTON_DPAD_DOWN,0,false)
	print("dpad ",focus())
	await button(JOY_BUTTON_A,0,true)
	print("A down ",focus(),", paused ",get_tree().paused)
	await button(JOY_BUTTON_A,0,false)
	print("A up ",focus(),", paused ",get_tree().paused)
	get_tree().quit()
func frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func button(b: JoyButton,d: int,on: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = d
	e.button_index = b
	e.pressed = on
	e.pressure = 1.0 if on else 0.0
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await frames(4)
func focus() -> String:
	var f := get_viewport().gui_get_focus_owner()
	return f.text if f is Button else str(f)
