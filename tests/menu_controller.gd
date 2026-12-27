extends Node
## Test through actual Input.parse_input_event and native Control focus events.
var main: Main
var total := 0
var bad := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if not OS.get_cmdline_user_args().has("--test-save"):
		get_tree().quit(2)
		return
	Save.folder = "user://controller-menu-qa"
	Save.state = Save.fresh()
	Save.state.settings.fullscreen = false
	Save.state.settings.snow = "off"
	Save.state.settings.mood = "morning"
	Controls.pretend = [0,1]
	Controls.share(false)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	while not main or not main.ready_to_play: await get_tree().process_frame
	main.play()
	await frames(10)
	await press(JOY_BUTTON_START)
	check(main.ui.menu != null and get_tree().paused and text() == "Carry on","START opens paused native menu with focus")
	check(icons_present(9),"all nine single-player pause buttons including paint house have visible pictograms")
	check(focus().icon.get_width() == 64 and focus().icon.resource_path.ends_with(".png"),"designer PNG pictogram imported to valid 64px texture")
	await press(JOY_BUTTON_DPAD_DOWN)
	check(text() == "Wardrobe","D-pad Down moves focus to Wardrobe")
	await press(JOY_BUTTON_DPAD_UP)
	check(text() == "Carry on","D-pad Up moves focus to Carry on")
	await press(JOY_BUTTON_DPAD_DOWN)
	await emit_button(JOY_BUTTON_A,0,true)
	check(main.ui.menu != null and not get_tree().paused and focus().has_meta("style_item"),"A down opens wardrobe")
	var first := focus()
	var before: Dictionary = Save.state.outfit.duplicate()
	await emit_button(JOY_BUTTON_A,0,true)
	await emit_button(JOY_BUTTON_A,0,false)
	check(focus() == first and Save.state.outfit == before,"held/repeated A and release don't activate the next screen")
	check(wardrobe_icons(),"wardrobe category and item rows have pictograms, color swatches have visible color")
	check(await find_meta("none",0,JOY_BUTTON_DPAD_UP),"D-pad Up navigates to explicit None")
	await press(JOY_BUTTON_A)
	check(Save.state.outfit.top == "","A removes currently worn top")
	check(await find_meta("top_red",0),"D-pad navigates to owned top")
	await press(JOY_BUTTON_A)
	check(Save.state.outfit.top == "top_red","A puts top back on")
	# From a scrolling item row, navigate back into the picture category grid
	# using only directional controller input (no grab_focus or test shortcut).
	for i in 12:
		if focus() and focus().has_meta("style_tab"): break
		await press(JOY_BUTTON_DPAD_UP)
	check(focus() != null and focus().has_meta("style_tab"), "D-pad Up reaches picture category grid from an item")
	for i in 5:
		if not focus() or not focus().has_meta("style_tab"): break
		var index: int = StylePalette.SLOTS.find(focus().get_meta("style_tab"))
		if index < 3: break
		await press(JOY_BUTTON_DPAD_UP)
	for i in 3:
		if not focus() or not focus().has_meta("style_tab"): break
		var index: int = StylePalette.SLOTS.find(focus().get_meta("style_tab"))
		if index % 3 == 0: break
		await press(JOY_BUTTON_DPAD_LEFT)
	check(focus() != null and focus().get_meta("style_tab","") == "top", "D-pad navigates picture grid to Shirts")
	await press(JOY_BUTTON_DPAD_RIGHT)
	check(focus() != null and focus().get_meta("style_tab","") == "bottom", "D-pad Right highlights Shorts / trousers")
	await press(JOY_BUTTON_A)
	check(focus() != null and focus().get_meta("style_item","") == "bot_green", "A opens shorts category with equipped style highlighted")
	for i in 25:
		if focus() and focus().has_meta("style_swatch"): break
		await press(JOY_BUTTON_DPAD_DOWN)
	check(focus() != null and focus().has_meta("style_swatch"), "D-pad Down reaches visual color swatches")
	if focus() and focus().get_meta("style_swatch","") == "": await press(JOY_BUTTON_DPAD_RIGHT)
	var chosen: String = focus().get_meta("style_swatch","") if focus() else ""
	check(chosen != "" and StylePalette.COLORS.has(chosen), "D-pad highlights a color without reading")
	await press(JOY_BUTTON_A)
	check(Save.dye_for("bot_green",0) == chosen and chosen != "", "A directly changes shorts color using only D-pad navigation")
	await press(JOY_BUTTON_B)
	check(main.ui.menu == null and not get_tree().paused,"B closes wardrobe and resumes game")
	await frames(15)
	check(main.human.state != Human.FLOP,"B used in menu does not flop")
	await press(JOY_BUTTON_START)
	check(await find_text("Settings",0),"D-pad navigates to Settings")
	await press(JOY_BUTTON_A)
	check(text().begins_with("Picture:") and get_tree().paused,"A opens Settings")
	check(icons_present(17),"all Settings actions including giant opt-outs have pictograms")
	check(await find_prefix("Tidecrown, giant whale:",0),"D-pad reaches ocean giant setting")
	check(text().ends_with("Fast asleep, for now"),"the menu says that Tidecrown does not come in this version")
	await press(JOY_BUTTON_A)
	check(text().ends_with("Fast asleep, for now") and Save.state.settings.giant_ocean == "awake","A cannot wake it, and what was chosen before is kept")
	GiantsHost.woken_by_a_test = DisplayServer.get_name() == "headless"		# as it will be when it may come again; nobody sees this
	main.ui.settings()
	await frames(4)
	check(await find_prefix("Tidecrown, giant whale:",0),"D-pad reaches it again")
	await press(JOY_BUTTON_A)
	check(Save.state.settings.giant_ocean == "asleep","A disables giant whale")
	await press(JOY_BUTTON_A)
	check(Save.state.settings.giant_ocean == "awake","A re-enables giant whale")
	GiantsHost.woken_by_a_test = false
	check(await find_prefix("Night woods guardian:",0),"D-pad reaches forest giant setting")
	await press(JOY_BUTTON_A)
	check(Save.state.settings.giant_forest == "asleep","A disables woods guardian")
	await press(JOY_BUTTON_A)
	check(Save.state.settings.giant_forest == "awake","A re-enables woods guardian")
	check(await find_prefix("Music:",0),"D-pad navigates to Music setting")
	var music: float = Save.state.settings.music
	await emit_button(JOY_BUTTON_A,0,true)
	var changed: float = Save.state.settings.music
	check(changed != music,"one A press changes focused Music option")
	await emit_button(JOY_BUTTON_A,0,true)
	await emit_button(JOY_BUTTON_A,0,false)
	check(Save.state.settings.music == changed,"held A changes setting only once")
	await press(JOY_BUTTON_DPAD_LEFT)
	check(Save.state.settings.music == music,"D-pad left reverses selected setting once")
	await press(JOY_BUTTON_DPAD_RIGHT)
	check(Save.state.settings.music == changed,"D-pad right increments selected setting once")
	check(await find_text("Back",0),"navigate to explicit Back action")
	await press(JOY_BUTTON_A)
	check(text() == "Carry on" and get_tree().paused,"A on Back returns to pause")
	check(await find_text("Things to do",0),"D-pad navigates to Things to do")
	await press(JOY_BUTTON_A)
	check(text() == "Back" and focus().icon != null,"A opens mission journal with picture Back button")
	await press(JOY_BUTTON_A)
	check(text() == "Carry on","A returns from journal")
	check(await find_text("Who made what",0),"navigate to Credits")
	await press(JOY_BUTTON_A)
	check(text() == "Back" and main.ui.credits.is_visible_in_tree(),"A opens credits")
	await press(JOY_BUTTON_A)
	check(text() == "Carry on","A returns from credits")
	var jumps: int = Save.state.stats.jumps
	await emit_button(JOY_BUTTON_A,0,true)
	check(main.ui.menu == null and not get_tree().paused,"A on Carry on resumes game")
	await frames(20)
	await emit_button(JOY_BUTTON_A,0,false)
	await frames(10)
	check(Save.state.stats.jumps == jumps, "held A after closing does not jump")
	# Second controller enters native menus and can use its own wardrobe.
	main.duo.start()
	await frames(12)
	await press(JOY_BUTTON_START,1)
	check(main.ui.menu != null and text() == "Carry on","second controller opens pause")
	check(icons_present(10),"two-player pause has distinct one-person, swap and house icons")
	await press(JOY_BUTTON_DPAD_DOWN,1)
	check(text() == "Wardrobe","second controller D-pad focuses Wardrobe")
	await press(JOY_BUTTON_A,1)
	check(focus().has_meta("style_item") and not get_tree().paused,"second controller A opens wardrobe")
	await press(JOY_BUTTON_B,1)
	check(main.ui.menu == null,"second controller B closes menu")
	await press(JOY_BUTTON_Y,1)
	check(main.ui.menu != null and focus().has_meta("style_item"),"second controller direct Y opens its wardrobe")
	var p1_top: String = Save.state.outfit.top
	check(await find_meta("none",1,JOY_BUTTON_DPAD_UP),"second controller D-pad navigates to None")
	await press(JOY_BUTTON_A,1)
	check(Save.state.outfit2.top == "" and Save.state.outfit.top == p1_top,"second controller changes its own clothes only")
	check(await find_meta("top_red",1),"second controller D-pad finds owned top")
	await press(JOY_BUTTON_A,1)
	await press(JOY_BUTTON_B,1)
	check(main.ui.menu == null and Save.state.outfit2.top == "top_red","second controller A restores top then B closes")
	await emit_button(JOY_BUTTON_START,1,true)
	await emit_button(JOY_BUTTON_START,1,false)
	await press(JOY_BUTTON_START,1)
	check(main.ui.menu == null,"START toggling back still works")
	# Keyboard default accept remains unchanged.
	main.duo.stop()
	await frames(5)
	await press_key(KEY_ESCAPE)
	check(main.ui.menu != null and text() == "Carry on","keyboard Esc opens pause")
	await press_key(KEY_DOWN)
	check(text() == "Wardrobe","keyboard down focus")
	await press_key(KEY_ENTER)
	check(main.ui.menu != null and focus().has_meta("style_item"),"keyboard Enter still selects wardrobe")
	await press_key(KEY_ESCAPE)
	check(main.ui.menu == null,"keyboard Esc closes wardrobe")
	await as_from_a_device()
	check(main.ui.version.get_theme_font_size("font_size") == 15,"tiny build version unchanged in HUD")
	check(main.ui.version.text == "v" + str(ProjectSettings.get_setting("application/config/version")),"HUD shows exact current build version")
	print("MENU_CONTROLLER: %d/%d checks passed" % [total-bad,total])
	main.queue_free()
	await frames(4)
	get_tree().quit(1 if bad else 0)

func focus() -> Button: return get_viewport().gui_get_focus_owner() as Button
func text() -> String: return focus().text if focus() else ""
func icons_present(minimum: int) -> bool:
	var b := main.ui.menu.find_children("*","Button",true,false)
	return b.size() >= minimum and b.all(func(k: Button) -> bool: return k.icon != null and k.icon.get_width() > 0 and k.icon.resource_path.ends_with(".png") and k.text.length() > 0)
func wardrobe_icons() -> bool:
	var tabs := 0
	var items := 0
	var swatches := 0
	for b: Button in main.ui.menu.find_children("*","Button",true,false):
		if b.has_meta("style_tab"):
			tabs += 1
			if b.icon == null or not b.icon.resource_path.ends_with(".png") or b.text.is_empty(): return false
		elif b.has_meta("style_item"):
			items += 1
			if b.icon == null or not b.icon.resource_path.ends_with(".png") or b.text.is_empty(): return false
		elif b.has_meta("style_swatch"):
			swatches += 1
			var key: String = b.get_meta("style_swatch")
			if key != "" and (b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color != StylePalette.color(key): return false
	return tabs >= 10 and items >= 2 and swatches >= 13


func find_meta(id: String,d: int,direction := JOY_BUTTON_DPAD_DOWN) -> bool:
	for i in 32:
		if focus() and focus().get_meta("style_item","") == id: return true
		await press(direction,d)
	return false
func find_text(t: String,d: int) -> bool:
	for i in 24:
		if text() == t: return true
		await press(JOY_BUTTON_DPAD_DOWN,d)
	return false
func find_prefix(t: String,d: int) -> bool:
	for i in 24:
		if text().begins_with(t): return true
		await press(JOY_BUTTON_DPAD_DOWN,d)
	return false
## The same as it really happens. A keyboard or gamepad hands its events over before a picture begins, and until that picture is over the engine counts the key as just pressed.
## press() and press_key() hand them over in the middle of a picture, when the game has already looked. So they cannot show whether the key that closes one menu opens the next.
const CLOSING := {"Esc":KEY_ESCAPE,"P":KEY_P,"Backspace":KEY_BACKSPACE,"Tab":KEY_TAB,"Start":JOY_BUTTON_START,"B":JOY_BUTTON_B,"Y":JOY_BUTTON_Y}
const PAD := ["Start","A","B","Y"]
func as_from_a_device() -> void:
	var menus := {"the pause menu":func() -> void: main.ui.pause(),"the wardrobe":func() -> void: main.ui.wardrobe(0),"the message about a lost gamepad":func() -> void: main.ui._pad_gone(0)}
	for what: String in menus:
		var odd := []
		for way: String in CLOSING:
			if not await closes(menus[what],way,CLOSING[way]): odd.append(way)
		check(odd.is_empty(),"%s closes and stays closed: Esc, P, Backspace, Tab, Start, B, Y%s" % [what," (not with %s)" % ", ".join(odd) if odd else ""])
	var held := []
	for way: String in ["Esc","P","Tab"]:
		for what: String in ["the pause menu","the wardrobe"]:
			if not await closes(menus[what],way,CLOSING[way],true): held.append("%s, %s" % [what,way])
	check(held.is_empty(),"nor does it come back while the key is held down%s" % (" (but: %s)" % "; ".join(held) if held else ""))
	# with more pictures than physics ticks, as on a fast PC
	var ticks := Engine.physics_ticks_per_second
	var stats: Dictionary = Save.state.stats
	var before := [stats.jumps,stats.flops]
	Engine.physics_ticks_per_second = 20
	for i in 6:
		await frames(i)
		await closes(menus["the pause menu"],"A",JOY_BUTTON_A)
		await closes(menus["the pause menu"],"B",JOY_BUTTON_B)
	Engine.physics_ticks_per_second = ticks
	check(before == [stats.jumps,stats.flops] and main.human.state == Human.WALK,"and the button that closed it does nothing else: nobody jumps or flops (%d and %d times)" % [stats.jumps-before[0],stats.flops-before[1]])
func closes(open: Callable,way: String,code: int,hold := false) -> bool:
	open.call()
	await get_tree().create_timer(1.4).timeout		# the message about a gamepad cannot be closed at once
	hand_over(way,code,true)
	await frames(8)
	if hold:
		for i in 12:
			hand_over(way,code,true,true)
			await frames(2)
	hand_over(way,code,false)
	await frames(8)
	var gone := main.ui.menu == null and not get_tree().paused and not main.human.asleep
	if main.ui.menu:
		main.ui.close()
		await frames(8)
	return gone
func hand_over(way: String,code: int,on: bool,again := false) -> void:
	if way in PAD:
		var b := InputEventJoypadButton.new()
		b.device = 0
		b.button_index = code as JoyButton
		b.pressed = on
		b.pressure = 1.0 if on else 0.0
		Input.parse_input_event(b)
		return
	var k := InputEventKey.new()
	k.keycode = code as Key
	k.physical_keycode = code as Key
	k.pressed = on
	k.echo = again
	Input.parse_input_event(k)
func press(b: JoyButton,d := 0) -> void:
	await emit_button(b,d,true)
	await emit_button(b,d,false)
func press_key(k: Key) -> void:
	for on in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = on
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await frames(4)
func emit_button(b: JoyButton,d: int,on: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device=d
	e.button_index=b
	e.pressed=on
	e.pressure=1.0 if on else 0.0
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await frames(4)
func frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func check(ok: bool,s: String) -> void:
	total += 1
	if not ok: bad += 1
	print("PASS " if ok else "FAIL ",s)
