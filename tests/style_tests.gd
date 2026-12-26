extends Node
## Start actual native Main, exercise UI and rendered object materials; only
## use an isolated test-only Godot custom dir when running alongside other tests.
var failures := 0
var checks := 0
var main: Main
func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("%s %s" % ["PASS" if ok else "FAIL", note])


func ticks(n := 4) -> void:
	for i in n: await get_tree().process_frame


func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--test-save"):
		get_tree().quit(2); return
	Save.state = Save.fresh()
	_migrate()
	Save.reset()
	Controls.pretend = [0,1]
	Controls.share(false)
	Save.state.settings.mood = "morning"
	Save.state.settings.snow = "off"
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await ticks()
	while not main.ready_to_play: await ticks()
	main.play(); await ticks(20)
	var h := main.human
	check(Data.items.size() >= 61, "all 49 original items plus twelve styles")
	check(Save.state.items.size() == Save.START.size() and Save.has("style_tee_dots") and Save.has("style_trousers") and Save.has("style_beanie") and Save.has("style_sunnies") and Save.has("style_shoes"), "five categories have immediate starter items")
	check(h.rig.parts.top_red.visible and h.rig.parts.bot_green.visible, "original outfit still visible at startup")
	Save.wear("hat", "style_tee_dots"); check(Save.state.outfit.hat == "", "wrong slot cannot be worn")
	Save.wear("top", "top_cow"); check(Save.state.outfit.top == "top_red", "locked original still locked")
	Save.wear("top", "style_tee_dots"); Save.wear("bottom", "style_trousers")
	Save.wear("hat", "style_beanie"); Save.wear("face", "style_sunnies"); Save.wear("shoes", "style_shoes")
	await ticks()
	check(h.rig.parts.top_red.visible and h.rig.parts.bot_green.visible and h.rig._trouser_legs.visible, "full outfit and separate actual skinned trousers visible")
	check(h.rig._trouser_legs.skin != null and h.rig._trouser_legs.mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS].size() > 0, "pants are skinned to moving legs")
	check(h.rig.worn.has("hat") and h.rig.worn.has("face") and h.rig.worn.has("shoes") and h.rig.worn.shoes.size() == 2, "hat, glasses and both shoes physically attached")
	var old_base: Color = h.rig.parts.top_red.material_override.get_shader_parameter("base")
	check(Save.dye("style_tee_dots", "mint", 0) and Save.dye("style_trousers", "purple", 0), "custom dyes accepted")
	check((h.rig.parts.top_red.material_override as ShaderMaterial).get_shader_parameter("base") == StylePalette.color("mint") and old_base != StylePalette.color("mint"), "shirt shader uses actual selected colour")
	check((h.rig._trouser_legs.material_override as ShaderMaterial).get_shader_parameter("base") == StylePalette.color("purple"), "trouser shader uses selected colour")
	var hat_mesh := h.rig.worn.hat[0].find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var old_hat: Color = (hat_mesh.get_active_material(0) as StandardMaterial3D).albedo_color
	check(Save.dye("style_beanie", "pink", 0), "hat dye accepted")
	await ticks()
	hat_mesh = h.rig.worn.hat[0].find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	check((hat_mesh.get_active_material(0) as StandardMaterial3D).albedo_color != old_hat, "hat uses own actual material override")
	check(Save.dye("body", "sky", 0) and h.rig.parts.body.material_override.albedo_color == StylePalette.color("sky"), "body color applied to actual model")
	check(not Save.dye("top_cow", "red", 0) and not Save.dye("style_tee_dots", "unsupported", 0), "invalid or locked dyes rejected")
	main.duo.start(); await ticks(8)
	var g := main.duo.guest
	Save.wear("top", "style_tee_dots", 1); Save.wear("bottom", "style_short_check", 1)
	Save.dye("style_tee_dots", "yellow", 1)
	check(g.rig.parts.top_red.material_override.get_shader_parameter("base") == StylePalette.color("yellow") and h.rig.parts.top_red.material_override.get_shader_parameter("base") == StylePalette.color("mint"), "two players independently dye same shirt")
	check(g.rig.parts.top_red.material_override != h.rig.parts.top_red.material_override, "player materials never alias across dye")
	check(Save.dye("style_tee_dots", "", 1) and Save.dye_for("style_tee_dots", 0) == "mint", "one player's reset leaves other untouched")
	Save.wear("bottom", "style_short_plain"); check(not h.rig._trouser_legs.visible, "shorts replace long trousers")
	Save.wear("top", "style_tee_sun"); Save.wear("top", "style_tee_dots"); check(h.rig.parts.top_red.material_override.get_shader_parameter("base") == StylePalette.color("mint"), "clothing color remembered between item swaps")
	Save.state.missions.round_houses = {"done":true,"count": 4,"best":0.0}; Bus.mission_changed.emit("round_houses")
	check(Save.has("style_tee_rainbow") and Save.state.outfit.top == "style_tee_dots", "mission unlocks extra style without overwriting current outfit")
	Bus.mission_changed.emit("round_houses"); check(Save.state.items.count("style_tee_rainbow") == 1, "bonus clothing reward idempotent")
	var house := main.house
	check(house._coats.has("siding") and house._coats.has("roof") and house._coats.has("trim") and house._coats.has("door") and house._paint != null, "house has distinct actual material zones")
	var roof: StandardMaterial3D = house._coats.roof[0].material
	var normal := roof.normal_texture; var map := roof.albedo_texture
	var original: Color = house._coats.roof[0].original
	check(house.paint_choice("roof", "blue") and roof.albedo_color != original and roof.normal_texture == normal and roof.albedo_texture == map, "roof recolors without losing PBR maps")
	check(house.paint_choice("siding", "pink") and house.paint_choice("trim", "yellow") and house.paint_choice("door", "mint"), "independent exterior surface swatches")
	check(house.paint_choice("inside", "purple") and house._paint.albedo_color == StylePalette.color("purple"), "real interior wall material updates immediately")
	house.paint(h); await ticks(45)
	check(not Save.state.home.palette.has("inside") and Save.state.home.wall == house.wall, "lick wall still cycles legacy color after palette")
	check(house.paint_choice("inside", "sky"), "can pick paint again after licking")
	check(Save.store(), "customized save writes")
	var clean := Save.clean(JSON.parse_string(FileAccess.get_file_as_string(Save.path())))
	check(clean.dyes.style_tee_dots == "mint" and clean.dyes2.is_empty() and clean.outfit2.bottom == "style_short_check", "both independent outfits and dyes persist")
	check(clean.home.palette.roof == "blue" and clean.home.palette.inside == "sky" and clean.home.palette.door == "mint", "house zones persist alongside gifts")
	check(house.paint_choice("roof", "") and roof.albedo_color == original, "roof reset restores original material color")
	# Real menu input: controller START, D-pad and A; no direct pressed signals.
	var controller := main.ui.has_method("_controller_accept")
	if controller:
		await pad_press(JOY_BUTTON_START)
		check(main.ui.menu != null and get_tree().paused and (get_viewport().gui_get_focus_owner() as Button).text == "Carry on", "controller Start opens pause in live Main")
		await pad_press(JOY_BUTTON_DPAD_DOWN)
		check((get_viewport().gui_get_focus_owner() as Button).text == "Wardrobe", "D-pad Down highlights wardrobe")
	else: main.ui.pause(); await ticks()
	var wardrobe := _text_button("Wardrobe")
	check(wardrobe != null, "wardrobe exposed in pause menu")
	if wardrobe:
		if controller:
			await pad_event(JOY_BUTTON_A, 0, true)
			var outfit: Dictionary = Save.state.outfit.duplicate(true)
			await pad_event(JOY_BUTTON_A, 0, true)
			await pad_event(JOY_BUTTON_A, 0, false)
			check(Save.state.outfit == outfit, "held A does not inadvertently change outfit after menu opens")
		else: await select(wardrobe)
		check(main.ui.menu != null and main.duo.shown == 0 and _meta_button("style_tab", "top") != null, "wardrobe opens as visible native preview and pictorial category tabs")
		check(fits_viewport(), "actual wardrobe panel fits viewport")
		var shoe := _meta_button("style_tab", "shoes")
		if shoe: await select(shoe)
		check(_meta_button("style_item", "style_shoes") != null, "category keyboard navigation reaches shoes")
		var item := _meta_button("style_item", "style_shoes")
		if item: await select(item)
		var swatch := _meta_button("style_swatch", "orange")
		check(swatch != null and swatch.get_theme_stylebox("normal").bg_color == StylePalette.color("orange"), "swatch is actual visible color, not text")
		if swatch: await select(swatch)
		check(Save.dye_for("style_shoes") == "orange", "selecting swatch updates save via actual GUI event")
		var player := _text_button("Player 2")
		if player: await select(player)
		check(main.duo.shown == 1, "second player preview available by switching")
		if controller: await pad_press(JOY_BUTTON_B, 1)
		else: main.ui.close(); await ticks()
		check(main.duo.shown == -1 and not h.asleep and not g.asleep, "closing restores normal split view")
	if controller:
		await pad_press(JOY_BUTTON_Y, 1)
		check(main.ui.menu != null and main.duo.shown == 1, "second controller Y directly opens own wardrobe")
		var second_shoes := _meta_button("style_tab", "shoes")
		if second_shoes: await select(second_shoes, 1)
		var trainer := _meta_button("style_item", "style_shoes")
		if trainer: await select(trainer, 1)
		var second_blue := _meta_button("style_swatch", "blue")
		if second_blue: await select(second_blue, 1)
		check(Save.dye_for("style_shoes", 1) == "blue" and Save.dye_for("style_shoes", 0) == "orange", "controller two changes only own shoe colour")
		await pad_press(JOY_BUTTON_B, 1)
		check(main.ui.menu == null and g.state != Human.FLOP, "B returns from wardrobe without flopping")
		await pad_press(JOY_BUTTON_START)
		await pad_press(JOY_BUTTON_DPAD_DOWN); await pad_press(JOY_BUTTON_DPAD_DOWN)
		check((get_viewport().gui_get_focus_owner() as Button).text == "Paint house", "D-pad navigates to house color menu")
	else: main.ui.pause(); await ticks()
	var paint := _text_button("Paint house")
	check(paint != null, "house paint button present")
	if paint:
		if controller: await pad_press(JOY_BUTTON_A)
		else: await select(paint)
	check(_meta_button("style_tab", "roof") != null, "house paint menu opens via actual pause menu")
	check(fits_viewport(), "actual paint panel fits viewport")
	var tab := _meta_button("style_tab", "roof")
	if tab: await select(tab)
	var blue := _meta_button("style_swatch", "blue")
	check(blue != null, "house swatch shown in roof category")
	if blue: await select(blue)
	check(Save.state.home.palette.get("roof", "") == "blue" and roof.albedo_color != original, "house preview swatch applies actual material and save")
	if controller:
		await pad_press(JOY_BUTTON_B)
		check(main.ui.menu == null and not get_tree().paused and main.duo.shown == -1, "B closes house paint and restores game")
	else: main.ui.close(); await ticks()
	main.duo.stop(); main.queue_free(); await ticks(20)
	print("STYLE RESULT: %d/%d passed" % [checks - failures, checks])
	get_tree().quit(1 if failures else 0)


func fits_viewport() -> bool:
	if main.ui.menu == null: return false
	var panel := main.ui.menu.get_child(0) as Control
	var rect := panel.get_global_rect()
	var viewport := get_viewport().get_visible_rect()
	print("LAYOUT panel=%s, viewport=%s" % [rect, viewport])
	return viewport.grow(1.0).encloses(rect)


func _meta_button(key: String, value: String) -> Button:
	if main.ui.menu == null: return null
	for item: Button in main.ui.menu.find_children("*", "Button", true, false):
		if item.get_meta(key, "") == value: return item
	return null
func _text_button(prefix: String) -> Button:
	if main.ui.menu == null: return null
	for item: Button in main.ui.menu.find_children("*", "Button", true, false):
		if item.text.begins_with(prefix): return item
	return null
func select(b: Button, device := 0) -> void:
	b.grab_focus(); await ticks()
	for active in [true,false]:
		var event: InputEvent
		if main.ui.has_method("_controller_accept"):
			var pad := InputEventJoypadButton.new(); pad.button_index = JOY_BUTTON_A; pad.device = device; event = pad
		else:
			var key := InputEventKey.new(); key.physical_keycode = KEY_ENTER; key.keycode = KEY_ENTER; event = key
		event.pressed = active; Input.parse_input_event(event); Input.flush_buffered_events(); await ticks()


func pad_event(button_index: JoyButton, device: int, down: bool) -> void:
	var event := InputEventJoypadButton.new(); event.button_index = button_index; event.device = device; event.pressed = down
	Input.parse_input_event(event); Input.flush_buffered_events(); await ticks(5)


func pad_press(button_index: JoyButton, device := 0) -> void:
	await pad_event(button_index, device, true)
	await pad_event(button_index, device, false)


func _migrate() -> void:
	var folder := Save.folder; var root := Save.root
	Save.root = "user://wardrobe-migration-qa"; Save.folder = Save.root + "/0.18.0"
	for version: String in ["0.17.0", "0.17.1", "0.18.0"]:
		DirAccess.make_dir_recursive_absolute(Save.root + "/" + version)
		for suffix: String in ["", ".bak", ".new"]:
			var file := Save.root + "/" + version + "/game.json" + suffix
			if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	var old := Save.fresh(); old.erase("dyes"); old.erase("dyes2"); old.home.erase("palette")
	old.items = ["top_red","bot_green","hat_cone","future_item"]; old.outfit.hat = "hat_cone"; old.home.wall = 3; old.pets = ["gnome"]; old.missions.round_houses = {"done":true,"count": 4,"best":0.0}
	var p := Save.root + "/0.17.0/game.json"; var f := FileAccess.open(p, FileAccess.WRITE); var original := JSON.stringify(old); f.store_string(original); f.close()
	Save.load_game()
	check(Save.has("future_item") and Save.has("hat_cone") and Save.state.outfit.hat == "hat_cone" and Save.state.home.wall == 3 and Save.has("style_tee_rainbow") and Save.state.pets.has("gnome"), "V17.0 migration preserves progress, grants starter and already achieved mission style")
	check(FileAccess.get_file_as_string(p) == original and not FileAccess.file_exists(Save.path()), "migration does not write or mutate old save")
	var p1 := Save.root + "/0.17.1/game.json"; old.outfit.hat = ""; old.items.append("hat_gnome"); f = FileAccess.open(p1, FileAccess.WRITE); var newer := JSON.stringify(old); f.store_string(newer); f.close()
	Save.load_game(); check(Save.has("hat_gnome") and Save.state.outfit.hat == "", "prefer valid V17.1 when V18 absent")
	f = FileAccess.open(p1, FileAccess.WRITE); f.store_string(JSON.stringify({"space":Save.SPACE,"v":Save.VERSION,"items":[]})); f.close()
	Save.load_game(); check(Save.has("hat_cone") and Save.state.outfit.hat == "hat_cone", "bad V17.1 schema falls back to valid V17.0")
	f = FileAccess.open(p1, FileAccess.WRITE); f.store_string(newer); f.close()
	Save.load_game()
	Save.store(); Save.state = Save.fresh(); Save.load_game()
	check(Save.has("hat_gnome") and FileAccess.get_file_as_string(p1) == newer and FileAccess.get_file_as_string(p) == original, "V18 save persists without modifying previous versions")
	Save.folder = folder; Save.root = root
