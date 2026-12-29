class_name GameUI extends CanvasLayer
## Every screen: loading, title, the few things shown while playing, the wardrobe, and the pause menu with its settings.

var main: Main
var skin: Theme
var root: Control
var hud: Control
var menu: Control			# the open menu, if any
var toasts: VBoxContainer
var toasts2: VBoxContainer		# in the second player's half
var place: Label
var place_sub: Label
var hint: PanelContainer
var hint_label: Label
var task: PanelContainer
var task_label: Label
var task_dots: Label
var ring: Control
var ring2: Control
var hint2: PanelContainer		# for the second player, in the middle of their half
var hint2_label: Label
var info: Label
var minimaps: Array[HumanMinimap] = []
var version: Label			# small, in the corner while playing: which build this is
var load_bar: ProgressBar
var load_label: Label
var loader: Control
var titler: Control
var credits: RichTextLabel
const NIGHT := Color(0.035, 0.075, 0.14, 0.82)
const SUN := Color(1.0, 0.80, 0.28)
# High-contrast picture buttons for younger players. All text stays intact.
const MENU_PICTURES := {"Carry on":"play", "Wardrobe":"wardrobe", "Two can play":"two", "One is enough":"one", "Swap what you hold":"swap", "Things to do":"quests", "Settings":"settings", "Go home":"home", "Who made what":"credits", "Save and leave":"exit", "Back":"back", "Bring things over from the browser game":"import", "Start all over":"restart", "No, never mind":"no", "Yes, from the first day":"yes", "Paste":"paste", "Bring it in":"import"}
const SETTING_PICTURES := {"quality":"display", "edges":"edges", "mood":"sun", "snow":"snow", "goats":"goat", "deep":"whale", "giant_ocean":"whale", "giant_forest":"forest", "sensitivity":"stick", "invert_y":"updown", "shake":"camera", "fullscreen":"fullscreen", "music":"music", "sfx":"sound"}
const WARDROBE_PICTURES := {"hat":"hat","hair":"hair","face":"face","top":"wardrobe","bottom":"bottom","shoes":"shoes","hand":"hand","extra":"extra"}
var _menu_accept_down: Dictionary = {}


func _ready() -> void:
	menu = null; process_mode = PROCESS_MODE_ALWAYS; skin = _theme(); root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.theme = skin; root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root); _loader(); _hud()
	Bus.toast.connect(toast); Bus.area_entered.connect(_place); Bus.prompt.connect(func(t: String) -> void: hint.visible = t != "" and menu == null and main.playing; hint_label.text = t); Bus.mission_changed.connect(_task)
	Bus.prompt2.connect(func(t: String) -> void: hint2.visible = t != "" and menu == null and main.playing; hint2_label.text = t); Bus.pair_changed.connect(_pair)
	Input.joy_connection_changed.connect(func(device: int, connected: bool) -> void: if not connected: _menu_accept_down.erase(device))
	Controls.pad_gone.connect(_pad_gone); Controls.pad_back.connect(_pad_back); Bus.pair_changed.connect(func(_on: bool) -> void: _lost.clear())


static func _tag(n: String) -> int: return TextServerManager.get_primary_interface().name_to_tag(n)


static func box(c: Color, r := 16, pad := 14, edge := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_content_margin_all(pad); s.anti_aliasing = true; s.corner_detail = 10; if edge.a > 0.0: s.border_color = edge; s.set_border_width_all(3)
	return s


func _theme() -> Theme:
	var t := Theme.new(); var f := FontVariation.new(); f.base_font = load("res://assets/ui/fredoka.woff2"); f.variation_opentype = { _tag("wght"): 500 }; t.default_font = f; t.default_font_size = 24
	t.set_stylebox("panel", "PanelContainer", box(NIGHT, 20, 18)); t.set_stylebox("normal", "Button", box(Color(1, 1, 1, 0.07), 12, 10)); t.set_stylebox("hover", "Button", box(Color(1, 1, 1, 0.16), 12, 10)); t.set_stylebox("pressed", "Button", box(Color(1, 0.8, 0.28, 0.9), 12, 10)); t.set_stylebox("focus", "Button", box(Color(1, 0.8, 0.28, 0.20), 12, 10, SUN)); t.set_stylebox("disabled", "Button", box(Color(1, 1, 1, 0.03), 12, 10))
	t.set_color("font_color", "Button", Color.WHITE); t.set_color("font_focus_color", "Button", Color.WHITE); t.set_color("font_hover_color", "Button", Color.WHITE); t.set_color("font_pressed_color", "Button", Color(0.1, 0.1, 0.1)); t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.42)); t.set_constant("separation", "VBoxContainer", 8)
	t.set_stylebox("background", "ProgressBar", box(Color(1, 1, 1, 0.14), 8, 0)); t.set_stylebox("fill", "ProgressBar", box(SUN, 8, 0)); t.set_stylebox("normal", "LineEdit", box(Color(1, 1, 1, 0.10), 10, 10)); t.set_stylebox("focus", "LineEdit", box(Color(1, 1, 1, 0.10), 10, 10, SUN)); return t


func label(t: String, size := 24, c := Color.WHITE, weight := 500) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); if weight != 500: var f := FontVariation.new(); f.base_font = load("res://assets/ui/fredoka.woff2"); f.variation_opentype = { _tag("wght"): weight }; l.add_theme_font_override("font", f)
	return l


static func shadow(l: Label, size := 8) -> Label: l.add_theme_color_override("font_shadow_color", Color(0, 0.03, 0.10, 0.55)); l.add_theme_constant_override("shadow_offset_y", 3); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_outline_size", size); return l


func _loader() -> void:
	loader = ColorRect.new(); loader.color = Color(0.05, 0.09, 0.15); loader.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(loader); var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.custom_minimum_size.x = 520; loader.add_child(v)
	var a := label("THE HUMAN SIMULATOR", 46, Color.WHITE, 700); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(a); load_label = label("Finding the bay", 22, Color(1, 1, 1, 0.7)); load_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(load_label); load_bar = ProgressBar.new(); load_bar.show_percentage = false; load_bar.custom_minimum_size = Vector2(520, 12); load_bar.max_value = 1.0; v.add_child(load_bar)


func loading(t: String, k: float) -> void: load_label.text = t; load_bar.value = k


func title() -> void:
	main.camera.view({ "from": Vector3(121, 19.6, 55), "to": Vector3(78, 8.5, 8), "fov": 58.0 }); main.camera._blend = 1.0; var t := create_tween(); t.tween_property(loader, "modulate:a", 0.0, 0.9); t.tween_callback(loader.hide); titler = Control.new(); titler.set_anchors_preset(Control.PRESET_FULL_RECT); titler.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(titler); root.move_child(loader, -1)
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_CENTER_LEFT); v.position = Vector2(90, 0); v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.add_theme_constant_override("separation", -8); titler.add_child(v); v.add_child(shadow(label("THE", 44, Color.WHITE, 600), 12)); v.add_child(shadow(label("HUMAN", 128, Color.WHITE, 700), 18)); v.add_child(shadow(label("SIMULATOR", 78, SUN, 700), 16)); var g := Control.new(); g.custom_minimum_size.y = 34; v.add_child(g)
	var p := shadow(label("Press anything to be a human", 30), 10); v.add_child(p); var q := p.create_tween().set_loops(); q.tween_property(p, "modulate:a", 0.45, 0.8); q.tween_property(p, "modulate:a", 1.0, 0.8); v.add_child(shadow(label("Press 2 if there are two of you", 20, Color(1, 1, 1, 0.85)), 8)); var n := shadow(label("Native build %s  ·  a private work in progress" % ProjectSettings.get_setting("application/config/version"), 16, Color(1, 1, 1, 0.8)), 6); n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24); titler.add_child(n)
	Music.begin(); if not Music.now.is_empty(): n.text = "Music: %s, by %s\n%s" % [Music.now.title, Music.now.credit, n.text]; n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)


func _input(e: InputEvent) -> void:
	if titler and main.ready_to_play and ((e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed) or (e is InputEventJoypadButton and e.pressed)): 
		get_viewport().set_input_as_handled(); main.play(); if e is InputEventKey and e.physical_keycode == KEY_2: main.duo.start()
		return
	if main.playing and menu == null and not (e is InputEventKey and e.echo):
		for h: Human in Human.all:
			if h.player < minimaps.size():
				if e.is_action_pressed(h.act("map_zoom")): minimaps[h.player].cycle(); get_viewport().set_input_as_handled(); return
				if e.is_action_pressed(h.act("map_toggle")): minimaps[h.player].toggle_map(); get_viewport().set_input_as_handled(); return
	if e.is_action_pressed("readout"): info.visible = not info.visible
	if e.is_action_pressed("mute") and not get_viewport().gui_get_focus_owner() is LineEdit: toast("Music off.  M  brings it back." if Music.hush() else "Music on", "")
	if e.is_action_pressed("screenshot"): var d := DateTimeName.now(); get_viewport().get_texture().get_image().save_png("user://human_%s.png" % d); toast("Picture saved", "")
	# Device-independent menu_ok is intentionally distinct from Godot's
	# keyboard-only ui_accept mapping; D-pad focus remains engine-managed.
	if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A and _controller_accept(e):
		return
	if menu and (e.is_action_pressed("menu_back") or e.is_action_pressed("pause")) and not (_asking and _go_on.disabled):
		get_viewport().set_input_as_handled()
		_release_overlapping_play_actions(e)
		close()


## Handle one select per physical button press. Consume its release even if the
## selected option changes or closes the screen; no accidental second selection.
func _controller_accept(e: InputEventJoypadButton) -> bool:
	if _menu_accept_down.has(e.device):
		get_viewport().set_input_as_handled()
		_release_overlapping_play_actions(e)
		if not e.pressed: _menu_accept_down.erase(e.device)
		return true
	if menu == null or not e.is_action("menu_ok"):
		return false
	get_viewport().set_input_as_handled()
	_release_overlapping_play_actions(e)
	if not e.pressed: return true
	_menu_accept_down[e.device] = true
	var focused := get_viewport().gui_get_focus_owner()
	if focused is Button and menu.is_ancestor_of(focused) and focused.is_visible_in_tree() and not focused.disabled:
		focused.pressed.emit()
	return true


## UI consumption does not undo Input singleton action state. Explicitly clear
## only gameplay actions that share the consumed key, so a held A/B when
## resuming the game can't also trigger Jump/Flop or reopen Pause.
## Not for a key: the keyboard repeats one that is held down, and after a release that would count as pressed once more.
func _release_overlapping_play_actions(e: InputEvent) -> void:
	if e is InputEventKey: return
	for action: String in ["jump", "2_jump", "flop", "2_flop", "wardrobe", "2_wardrobe", "pause"]:
		if InputMap.has_action(action) and e.is_action(action): Input.action_release(action)


## Black (or some other colour) for a moment, while everything behind it changes. who: only in the part of this player.
func cut(change: Callable, colour := Color.BLACK, slow := 0.14, who := -1) -> void:
	var c := ColorRect.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); if who >= 0: _fit(c, who)
	c.color = Color(colour, 0.0); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); var t := create_tween(); t.tween_property(c, "color:a", 1.0, slow); await t.finished; change.call(); await get_tree().process_frame; await get_tree().process_frame; var o := create_tween(); o.tween_property(c, "color:a", 0.0, maxf(0.45, slow)); o.tween_callback(c.queue_free)


func playing() -> void:
	if titler: var t := create_tween(); t.tween_property(titler, "modulate:a", 0.0, 0.5); t.tween_callback(titler.queue_free); titler = null
	hud.visible = true; if Save.state.stats.seconds < 60.0: _lessons()
	if Save.notice != "": tell(0, Save.notice, 12.0); Save.notice = ""


func _lessons() -> void:
	for l: Array in [["%s to walk,  mouse to look" % "W A S D" if not Controls.pad else "Left stick to walk,  right stick to look", 5.0], ["Hold  %s  to stick your tongue out. Let go to fling." % Controls.label("tongue"), 6.0], ["That gnome is standing suspiciously still.", 5.0], ["Is somebody sitting next to you?  Press  %s  and two can play." % ("2" if not Controls.pad else "2, or View on the gamepad,"), 7.0]]:
		await get_tree().create_timer(1.2).timeout
		if main.human and main.human.state not in [Human.CITY_CAR,Human.CITY_LIFT]:toast(l[0],"help",l[1])
		await get_tree().create_timer(l[1]).timeout


func _hud() -> void:
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.visible = false; root.add_child(hud); ring = AimRing.new(); ring.ui = self; ring.set_anchors_preset(Control.PRESET_FULL_RECT); ring.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(ring); ring2 = AimRing.new(); ring2.ui = self; ring2.who = 1; ring2.set_anchors_preset(Control.PRESET_FULL_RECT); ring2.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(ring2)
	for i in 2:
		var m := HumanMinimap.new(); hud.add_child(m); m.setup(self,i); minimaps.append(m)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); v.offset_top = 70; v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.add_theme_constant_override("separation", -4); hud.add_child(v); place = shadow(label("", 58, Color.WHITE, 700), 14); place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(place); place_sub = shadow(label("", 24, SUN), 8); place_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(place_sub); place.modulate.a = 0; place_sub.modulate.a = 0
	hint = PanelContainer.new(); hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); hint.offset_top = -150; hint.offset_bottom = -100; hint.grow_horizontal = Control.GROW_DIRECTION_BOTH; hint.add_theme_stylebox_override("panel", box(NIGHT, 26, 14)); hint_label = label("", 26); hint.add_child(hint_label); hint.visible = false; hud.add_child(hint)
	hint2 = hint.duplicate(); hud.add_child(hint2); hint2_label = hint2.get_child(0); hint2.anchor_left = 0.75; hint2.anchor_right = 0.75
	toasts = VBoxContainer.new(); toasts.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT); toasts.position = Vector2(34, 34); hud.add_child(toasts)
	toasts2 = VBoxContainer.new(); toasts2.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT); toasts2.anchor_left = 0.5; toasts2.offset_left = 34; toasts2.offset_top = 34; hud.add_child(toasts2)
	task = PanelContainer.new(); task.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); task.offset_left = -390; task.offset_right = -34; task.offset_top = 34; var w := VBoxContainer.new(); task.add_child(w); task_label = label("", 24, SUN, 600); w.add_child(task_label); task_dots = label("", 20); task_dots.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; task_dots.custom_minimum_size.x = 310; w.add_child(task_dots); task.visible = false; hud.add_child(task)
	info = label("", 16, Color(1, 1, 1, 0.9)); info.position = Vector2(20, 16); shadow(info, 4); info.visible = false; root.add_child(info)
	version = shadow(label("v%s" % ProjectSettings.get_setting("application/config/version"), 15, Color(1, 1, 1, 0.8)), 2); version.add_theme_constant_override("shadow_offset_y", 1); version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 10); version.grow_horizontal = Control.GROW_DIRECTION_BEGIN; version.grow_vertical = Control.GROW_DIRECTION_BEGIN; hud.add_child(version)


## Each player's prompt belongs in the middle of their own picture.
func _pair(two: bool) -> void:
	hint.anchor_left = 0.25 if two else 0.5; hint.anchor_right = hint.anchor_left
	for h: Control in [hint, hint2]: h.offset_left = 0; h.offset_right = 0
	hint2.visible = false; for n in toasts2.get_children(): n.queue_free()
	if two: toast2(Controls.how(1), 14.0, true)


## A wide prompt in half a picture stands next to the map, not across it.
func _beside_map(h: Control, map: Control) -> void:
	if not h.visible: return
	var half := h.get_combined_minimum_size().x * 0.5; var middle := h.anchor_left * hud.size.x; var end := part(1 if h == hint2 else 0).y * hud.size.x
	var over := map.position.x + map.size.x + 10.0 - (middle - half) if map.visible else 0.0
	var by := clampf(over, 0.0, maxf(end - 8.0 - middle - half, 0.0)); h.offset_left = by; h.offset_right = by		# it grows both ways from there


func _place(_id: String, n: String) -> void:
	place.text = n; place_sub.text = "Great Nibbling Bay"; for l: Label in [place, place_sub]: var t := l.create_tween(); t.tween_property(l, "modulate:a", 1.0, 0.5); t.tween_interval(2.0); t.tween_property(l, "modulate:a", 0.0, 0.9)


## For the second player only: narrow, because the task has the other corner.
func toast2(t: String, secs := 4.0, tutorial:=false) -> void:
	var p := PanelContainer.new(); p.set_meta("walk_tutorial",tutorial); p.add_theme_stylebox_override("panel", box(NIGHT, 24, 13)); var l := label(t, 22); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 330; p.add_child(l); toasts2.add_child(p); while toasts2.get_child_count() > 2: toasts2.remove_child(toasts2.get_child(0))
	var w := p.create_tween(); w.tween_interval(secs); w.tween_property(p, "modulate:a", 0.0, 0.5); w.tween_callback(p.queue_free)


func toast(t: String, kind: String, secs := 4.0) -> void:
	var p := PanelContainer.new(); p.set_meta("walk_tutorial",kind=="help"); p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; p.add_theme_stylebox_override("panel", box(Color(0.55, 0.36, 0.02, 0.88) if kind in ["item", "mission"] else NIGHT, 24, 13)); p.add_child(label(t, 25)); toasts.add_child(p); while toasts.get_child_count() > 3: toasts.remove_child(toasts.get_child(0))
	p.modulate.a = 0.0; var w := p.create_tween(); w.tween_property(p, "modulate:a", 1.0, 0.2); w.tween_interval(secs); w.tween_property(p, "modulate:a", 0.0, 0.5); w.tween_callback(p.queue_free)


func new_item(id: String) -> void: var i: Dictionary = Data.items[id]; toast("%s!  %s" % [i.name, i.joke], "item", 5.0)


var focus := ""		# the task shown in the corner; a race takes its place while it runs


func _task(id: String) -> void:
	if Data.missions[id].kind != "race": focus = id
	_show_task()


func _race() -> Node3D:
	for r: Node3D in [main.race, main.post, main.jungle.regatta if main.jungle else null]: if r and r.running: return r
	return null


func _show_task() -> void:
	var r := _race(); if r: task_label.text = Data.missions[r.id].name; task.visible = true; return
	if focus == "": task.visible = false; return
	var m: Dictionary = Data.missions[focus]; var s: Dictionary = Save.state.missions.get(focus, { "count": 0, "done": false }); task_label.text = m.name; task_dots.text = "%s\n%s" % [m.ask, ("● ".repeat(s.count) + "○ ".repeat(maxi(int(m.count) - int(s.count), 0))) if int(m.count) <= 20 else "%d of %d" % [s.count, m.count]]; task.visible = not s.done
	if not s.done: return
	focus = ""; for id: String in Save.state.missions: if Data.missions.has(id) and Data.missions[id].kind != "race" and not Save.state.missions[id].get("done", false): focus = id		# back to whatever is not finished yet
	if focus != "": get_tree().create_timer(2.5).timeout.connect(_show_task)


func _process(_dt: float) -> void:
	# Old walking/tongue tutorial panels are irrelevant while seated or being
	# carried by a physical lift. Keep rewards/mission toasts visible.
	if main.ready_to_play:
		for h:Human in Human.all:
			if h.state in [Human.CITY_CAR,Human.CITY_LIFT]:
				var stack:=toasts if h.player==0 else toasts2
				for n in stack.get_children():
					if n.get_meta("walk_tutorial",false):n.hide()
	var q := _race() if task.visible else null
	if q: task_dots.text = q.line()
	for who in minimaps.size(): _beside_map([hint, hint2][who], minimaps[who])
	if info.visible: var r := RenderingServer; info.text = "%d fps   %.1f ms   %s   %s %dx%d @ %.0f%%\n%d draws   %.1f M triangles   %d MB video memory\nat %.1f  %.1f  %.1f" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1), Quality.level, r.get_video_adapter_name(), get_window().size.x, get_window().size.y, get_viewport().scaling_3d_scale * 100.0, r.get_rendering_info(r.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), r.get_rendering_info(r.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, r.get_rendering_info(r.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, main.human.global_position.x if main.human else 0.0, main.human.global_position.y if main.human else 0.0, main.human.global_position.z if main.human else 0.0]


# ---- one player's own part of the picture ------------------------------------------------------------------------------
## What happens to one player is told and hidden in their own half. The other half goes on as if nothing had happened.
var _curtains := {}
var _boxes := {}
func part(who: int) -> Vector2: return Vector2(0.0, 1.0) if main.duo == null or not main.duo.on() or main.duo.shown == who else Vector2.ZERO if main.duo.shown >= 0 else Vector2(0.5 * who, 0.5 + 0.5 * who)
func _fit(c: Control, who: int) -> void: var p := part(who); c.anchor_left = p.x; c.anchor_right = p.y


## Dark water that closes over the picture of one player, and opens again. 1: open.
func curtain(who: int) -> ShaderMaterial:
	if not _curtains.has(who): var c := ColorRect.new(); c.name = "Curtain%d" % who; c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = preload("res://expansions/ocean/shaders/iris.gdshader"); m.set_shader_parameter("bubble_map", preload("res://expansions/ocean/assets/fx/bubble_atlas.png")); c.material = m; c.visible = false; root.add_child(c); root.move_child(c, 0); _curtains[who] = c
	return _curtains[who].material
func draw_curtain(who: int, open: float) -> void: var m := curtain(who); var c: ColorRect = _curtains[who]; c.visible = open < 0.999; m.set_shader_parameter("open", clampf(open, 0.0, 1.0)); _fit(c, who); m.set_shader_parameter("aspect", c.size.x / maxf(c.size.y, 1.0))
var _opening := {}
func no_curtain(who: int) -> void:
	if _opening.has(who): _opening[who].kill(); _opening.erase(who)
	if _curtains.has(who): draw_curtain(who, 1.0)
func open_curtain(who: int, secs := 0.9) -> void: no_curtain(who); draw_curtain(who, 0.0); var t := create_tween(); _opening[who] = t; t.tween_interval(0.15); t.tween_method(func(k: float) -> void: draw_curtain(who, k * k * (3.0 - 2.0 * k)), 0.0, 1.0, secs)
func closed(who: int) -> float: return 1.0 - float(curtain(who).get_shader_parameter("open")) if _curtains.has(who) and _curtains[who].visible else 0.0


## For one player's ears only.
func tell(who: int, t: String, secs := 4.0) -> void:
	if who == 1: toast2(t, secs); return
	toast(t, "", secs); if t.length() > 46: var l: Label = toasts.get_child(-1).get_child(0); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 400 if main.duo.on() else 560		# long ones stay in their own half


## What is left to do, and how long it has taken: in the lower corner of one player's part, while they are somewhere else.
func note(who: int, t: String) -> void:
	if not _boxes.has(who):
		if t == "": return
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", box(NIGHT, 22, 12)); p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); p.grow_vertical = Control.GROW_DIRECTION_BEGIN; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(label("", 21)); hud.add_child(p); _boxes[who] = p
	var c: PanelContainer = _boxes[who]; c.visible = t != ""; var q := part(who); c.anchor_left = q.x; c.anchor_right = q.x; var words: Label = c.get_child(0); if words.text != t: words.text = t; c.reset_size()
	c.offset_left = 34; c.offset_right = 34 + c.size.x; c.offset_bottom = -34; c.offset_top = -34 - c.size.y
func noted(who: int) -> String: return (_boxes[who].get_child(0) as Label).text if _boxes.has(who) and _boxes[who].visible else ""


# ---- menus -------------------------------------------------------------------------------------------------------
func _open(width: float, side := Control.PRESET_CENTER_LEFT) -> VBoxContainer:
	if menu: menu.hide(); menu.queue_free()
	_asking = false
	menu = Control.new(); menu.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(menu); var p := PanelContainer.new(); p.custom_minimum_size = Vector2(width, 0); p.add_theme_stylebox_override("panel", box(NIGHT, 26, 26)); menu.add_child(p); p.set_anchors_and_offsets_preset(side, Control.PRESET_MODE_MINSIZE, 60); p.grow_vertical = Control.GROW_DIRECTION_BOTH; if side == Control.PRESET_CENTER: p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new(); p.add_child(v); for h in Human.all: h.asleep = true
	hud.visible = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; return v


func close() -> void:
	if menu == null: return
	if _asking: _asking = false; _lost.clear()
	menu.queue_free(); menu = null; main.camera.view({}); if main.duo.on(): main.duo.rig.view({}); main.duo.only(-1)
	get_tree().paused = false; hud.visible = true; Save.store(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# The key that has closed it counts as just pressed until this picture is over, and in the next physics tick as well. Whoever woke up before that would open the next menu with it, or flop.
	var tick := Engine.get_physics_frames(); await get_tree().process_frame; await get_tree().process_frame
	while Engine.get_physics_frames() == tick: await get_tree().process_frame
	if menu: return		# something else has been opened meanwhile, and wakes them when it closes
	for h in Human.all: h.asleep = false
	if _lost.size(): _ask_pad()		# it dropped out while something else was open


## A gamepad has dropped out in the middle of the game: everything stops, and the words say whose it was and how to go on.
var _lost: Array[int] = []		# seats (left or right of the keyboard) whose player still has to be told
var _asking := false			# it is this menu that is open
var _go_on: Button
func _pad_gone(who: int) -> void:
	if not main.playing: return
	if not _lost.has(Controls.seat(who)): _lost.append(Controls.seat(who))
	if menu == null or _asking: _ask_pad()
func _pad_back(who: int) -> void:
	_lost.erase(Controls.seat(who)); if _asking: _ask_pad()
	elif main.playing and menu == null: tell(who, "There is your gamepad again.")
func _ask_pad() -> void:
	var say := func(t: String, c: Color) -> Label: var l := label(t, 22, c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 560; return l
	var v := _open(620, Control.PRESET_CENTER); _asking = true; get_tree().paused = true; v.add_child(label("Where has it gone?" if _lost.size() else "There it is again", 38, SUN, 700)); var two := main.duo.on()
	for who: int in _lost.map(Controls.seat):
		v.add_child(say.call(("%s's gamepad" % ["Blue", "Orange"][who] if two else "Your gamepad") + " is not answering. Switch it on again, or plug it in.", HumanMinimap.BLUE if who == 0 else HumanMinimap.ORANGE))
		v.add_child(say.call("Or carry on without it: %s %s." % [["Blue has", "Orange has"][who] if two else "you have", Controls.holds(who)], Color(1, 1, 1, 0.8)))
	if _lost.is_empty(): v.add_child(say.call("Everybody ready?", Color(1, 1, 1, 0.8)))
	# Not at once: whoever was just jumping about with the other gamepad would press it away before anybody has read it.
	var a := button("Carry on", close); a.disabled = true; v.add_child(a); a.grab_focus(); _go_on = a; var wait := a.create_tween(); wait.tween_interval(1.2 if _lost.size() else 0.4)
	wait.tween_callback(func() -> void: a.disabled = false; a.grab_focus())


func button(t: String, f: Callable, size := 24) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(f)
	b.mouse_entered.connect(b.grab_focus)
	if MENU_PICTURES.has(t): _icon(b, MENU_PICTURES[t])
	return b


func _icon(b: Button, picture: String) -> void:
	var path := "res://assets/ui/menu/%s.png" % picture
	if not ResourceLoader.exists(path): path = "res://assets/ui/menu/%s.svg" % picture
	if not ResourceLoader.exists(path): return
	b.icon = load(path)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 30)
	b.add_theme_constant_override("h_separation", 12)


## A toy-box wardrobe: picture tabs, actual equipped model in the other half
## of the screen, clear lock hints, and a row of direct color choices.
func _style_picture(b: Button, id: String, size := 29) -> void:
	var path := "res://assets/ui/style/%s.png" % id
	if not ResourceLoader.exists(path): path = "res://assets/ui/style/%s.svg" % id
	if ResourceLoader.exists(path): b.icon = load(path)
	b.add_theme_constant_override("icon_max_width", size)
	b.add_theme_constant_override("h_separation", 10)


func _style_button(t: String, pic: String, action: Callable, size := 18) -> Button:
	var b := button(t, action, size)
	_style_picture(b, pic)
	b.custom_minimum_size.y = 44
	return b


func _style_tabs(parent: VBoxContainer, labels: Dictionary, icons: Dictionary, keys: Array, picked: String, action: Callable) -> Dictionary:
	var grid := GridContainer.new(); grid.columns = 3; grid.add_theme_constant_override("h_separation", 5); grid.add_theme_constant_override("v_separation", 5); parent.add_child(grid)
	var tabs := {}
	for key: String in keys:
		var b := _style_button(labels[key], icons[key], action.bind(key), 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if key == picked: b.add_theme_stylebox_override("normal", box(Color(0.24, 0.38, 0.48, 0.9), 12, 8, SUN))
		b.set_meta("style_tab", key); grid.add_child(b); tabs[key] = b
	return tabs


func _swatches(parent: VBoxContainer, selected: String, action: Callable) -> Dictionary:
	var grid := GridContainer.new(); grid.columns = 7; grid.add_theme_constant_override("h_separation", 5); grid.add_theme_constant_override("v_separation", 5); parent.add_child(grid)
	var result := {}
	var keys: Array = [""]; keys.append_array(StylePalette.COLORS.keys())
	for key: String in keys:
		var b := button("✓" if key == selected else "", action.bind(key), 26)
		b.tooltip_text = StylePalette.name_of(key)
		b.custom_minimum_size = Vector2(75, 43); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		if key == "":
			_style_picture(b, "original", 29)
		else:
			var color := StylePalette.color(key)
			b.icon = null
			var ink := Color.BLACK if color.get_luminance() > 0.42 else Color.WHITE
			b.add_theme_color_override("font_color", ink); b.add_theme_color_override("font_hover_color", ink); b.add_theme_color_override("font_pressed_color", ink); b.add_theme_color_override("font_focus_color", ink)
			b.add_theme_stylebox_override("normal", box(color, 11, 5, Color.WHITE if key == selected else Color(0, 0, 0, 0)))
			b.add_theme_stylebox_override("hover", box(color.lightened(0.14), 11, 5, Color.WHITE))
			b.add_theme_stylebox_override("pressed", box(color.darkened(0.15), 11, 5, SUN))
		b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), 11, 5, SUN))
		b.set_meta("style_swatch", key); grid.add_child(b); result[key] = b
	return result


func _style_view(who: int) -> void:
	if main.duo.on(): main.duo.only(who)
	var h := main.duo.human(who); var rig := main.duo.camera(who); var f := h.facing()
	var side := Vector3(f.z, 0, -f.x); var o := h.global_position
	var clear := rig._free(o + Vector3.UP * 1.3, f * 2.9)
	var from := o + f * maxf(clear - 0.15, 1.3) + Vector3.UP * 1.3
	rig.view({ "from": from, "to": o + Vector3.UP * 0.92 - side * 1.0, "fov": 51.0 })


func wardrobe(who := 0, category := "top", focus_id := "") -> void:
	if who == 1 and not main.duo.on(): who = 0
	if not StylePalette.SLOTS.has(category): category = "top"
	get_tree().paused = false
	var worn: Dictionary = Save.state.outfit if who == 0 else Save.state.outfit2
	_dresser = worn
	var v := _open(630)
	v.add_child(label("Wardrobe   ·   Player %d" % (who + 1), 34, SUN, 700))
	if main.duo.on():
		var switcher := HBoxContainer.new(); v.add_child(switcher)
		for player in 2:
			var b := _style_button("Player %d%s" % [player + 1, " ✓" if player == who else ""], "body", wardrobe.bind(player, category), 20)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; switcher.add_child(b)
	var tabs := _style_tabs(v, StylePalette.LABELS, StylePalette.SLOT_ICONS, StylePalette.SLOTS, category, func(slot: String) -> void: wardrobe(who, slot))
	var choices := {}
	var about := label("", 20, Color(1, 1, 1, 0.9)); about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; about.custom_minimum_size = Vector2(570, 50)
	if category not in ["body"]:
		var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(570, 188); sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var list := VBoxContainer.new(); list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(list); v.add_child(sc)
		if category == "company":
			for id: String in Save.state.pets:
				if not Data.pets.has(id): continue
				var b := _style_button(_dress_name("pet:" + id), "pet", func() -> void: main.company(id, not Save.state.company.has(id)); wardrobe(who, category, "pet:" + id), 21)
				b.focus_entered.connect(func() -> void: about.text = Data.pets[id].does)
				list.add_child(b); choices["pet:" + id] = b
			if choices.is_empty(): list.add_child(label("Find pets around the world!", 22))
		else:
			var ids := Data.in_slot(category)
			var sorted: Array = ids.filter(func(id: String) -> bool: return Save.has(id))
			sorted.append_array(ids.filter(func(id: String) -> bool: return not Save.has(id)))
			var none := _style_button("None" + (" ✓" if worn[category] == "" else ""), "original", func() -> void: Save.wear(category, "", who); wardrobe(who, category, "none"), 21)
			none.focus_entered.connect(func() -> void: about.text = "Take this off.")
			none.set_meta("style_item", "none"); list.add_child(none); choices["none"] = none
			for id: String in sorted:
				var i: Dictionary = Data.items[id]; var owned := Save.has(id)
				var b := _style_button(_dress_name(id), StylePalette.SLOT_ICONS[category] if owned else "lock", func() -> void:
					if owned: Save.wear(category, id, who); wardrobe(who, category, id)
					else: about.text = "Find it first: " + i.hint, 21)
				if not owned: b.modulate = Color(1, 1, 1, 0.56)
				elif i.wear.has("cloth"):
					var c: Array = i.wear.cloth.base
					var dyed := Save.dye_for(id, who)
					var tone := StylePalette.color(dyed) if dyed != "" else Color(c[0], c[1], c[2])
					b.add_theme_color_override("icon_normal_color", tone.lightened(0.3))
					b.add_theme_color_override("icon_focus_color", tone.lightened(0.3))
					b.add_theme_color_override("icon_hover_color", tone.lightened(0.3))
				b.focus_entered.connect(func() -> void: about.text = i.joke if owned else "Find it first: " + i.hint)
				b.set_meta("style_item", id); list.add_child(b); choices[id] = b
	v.add_child(about)
	var dye_id: String = "body" if category == "body" else worn.get(category, "")
	var swatches := {}
	if dye_id != "" and StylePalette.dyeable(dye_id):
		v.add_child(label("Pick a colour  ·  " + StylePalette.name_of(Save.dye_for(dye_id, who)), 20, SUN, 600))
		swatches = _swatches(v, Save.dye_for(dye_id, who), func(key: String) -> void:
			if Save.dye(dye_id, key, who): wardrobe(who, category, "dye:" + key))
	elif category not in ["company"]: v.add_child(label("Choose a piece to try it on.", 19, Color(1, 1, 1, 0.65)))
	var footer := HBoxContainer.new(); v.add_child(footer)
	var done := _style_button("Done", "original", close, 24); footer.add_child(done)
	footer.add_child(label("%d/%d found  ·  A/Enter choose  ·  B/Esc back" % [Data.items.keys().filter(func(k: String) -> bool: return Save.has(k)).size(), Data.items.size()], 17, Color(1, 1, 1, 0.68)))
	if focus_id.begins_with("dye:") and swatches.has(focus_id.trim_prefix("dye:")): swatches[focus_id.trim_prefix("dye:")].grab_focus()
	elif choices.has(focus_id): choices[focus_id].grab_focus()
	elif choices.has(worn.get(category, "")): choices[worn[category]].grab_focus()
	elif not choices.is_empty(): choices.values()[0].grab_focus()
	else: tabs[category].grab_focus()
	_style_view(who)


var _dresser := {}		# whose clothes the wardrobe is showing
func _dress_name(id: String) -> String:
	if id.begins_with("pet:"): var p := id.trim_prefix("pet:"); return "%s  %s" % ["●" if Save.state.company.has(p) else "○", Data.pets[p].full]
	if not Save.has(id): return "?" if not Data.items.has(id) else "Locked  ·  " + Data.items[id].name
	return "%s  %s" % ["●" if _dresser[Data.items[id].slot] == id else "○", Data.items[id].name]


## Paint the real house, not a separate thumbnail. Its existing wall-lick
## action still works inside. Both players share the same house.
func house_colors(part := "siding", focus := "") -> void:
	if not is_instance_valid(main.house): return
	if not StylePalette.HOUSE_PARTS.has(part): part = "siding"
	get_tree().paused = false
	var v := _open(630); v.add_child(label("Paint your house", 37, SUN, 700))
	var tabs := _style_tabs(v, StylePalette.HOUSE_PARTS, StylePalette.PART_ICONS, StylePalette.HOUSE_PARTS.keys(), part, func(key: String) -> void: house_colors(key))
	var selected: String = Save.state.home.palette.get(part, "")
	v.add_child(label("Pick a colour  ·  " + StylePalette.name_of(selected), 22, SUN, 600))
	var swatches := _swatches(v, selected, func(key: String) -> void:
		if main.house.paint_choice(part, key): house_colors(part, "dye:" + key))
	var tip := label("Lick an inside wall for a surprise colour, too!", 20, Color(1, 1, 1, 0.75)); tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tip.custom_minimum_size = Vector2(550, 54); v.add_child(tip)
	v.add_child(_style_button("Done", "original", close, 24))
	if focus.begins_with("dye:") and swatches.has(focus.trim_prefix("dye:")): swatches[focus.trim_prefix("dye:")].grab_focus()
	else: tabs[part].grab_focus()
	if main.duo.on(): main.duo.only(0)
	var at: Transform3D = main.house.at
	if part == "inside":
		main.camera.view({"from": at * Vector3(2.9, 1.8, 3.7), "to": at * Vector3(-1.4, 1.6, -2.4), "fov": 64.0})
	else:
		var center := at * Vector3(0, 2.6, 0)
		var from := at * Vector3(8.4, 6.4, 12.6)
		var f := (from - center).normalized()
		var right := Vector3(f.z, 0, -f.x)
		main.camera.view({"from": from, "to": center - right * 3.1, "fov": 56.0})


func pause() -> void:
	var v := _open(460); get_tree().paused = true; v.add_child(label("Having a rest", 40, SUN, 700)); var a := button("Carry on", close); v.add_child(a); var two := main.duo.on()
	v.add_child(button("Wardrobe", func() -> void: get_tree().paused = false; wardrobe()))
	if main.house: v.add_child(_style_button("Paint house", "house", house_colors, 24))
	v.add_child(button("One is enough" if two else "Two can play", _two))
	if two: v.add_child(button("Swap what you hold", func() -> void: Controls.swap(); pause())); v.add_child(_small(Controls.who_has(), Color(1, 1, 1, 0.6), 400))
	v.add_child(button("Things to do", things_to_do)); v.add_child(button("Settings", settings)); v.add_child(button("Go home", _home)); v.add_child(button("Who made what", show_credits)); v.add_child(button("Save and leave", func() -> void: Save.store(); get_tree().quit())); v.add_child(label("A / Enter: select      B / Esc: back", 17, Color(1, 1, 1, 0.7))); a.grab_focus()


func _two() -> void:
	close()
	if main.duo.on(): main.duo.stop()
	else: main.duo.start()


func _home() -> void:
	if not main.duo.on(): go_home(0); return
	var v := _open(460); get_tree().paused = true; v.add_child(label("Who goes home?", 40, SUN, 700)); var first: Button
	for q: Array in [["Blue", HumanMinimap.BLUE, 0], ["Orange", HumanMinimap.ORANGE, 1], ["Both", Color.WHITE, 2]]:
		var b := button(q[0], go_home.bind(q[2])); _icon(b, "home"); b.add_theme_color_override("font_color", q[1]); b.add_theme_color_override("font_focus_color", q[1]); v.add_child(b); if first == null: first = b
	v.add_child(_small("Whoever does not go stays where they are.", Color(1, 1, 1, 0.6), 400)); v.add_child(button("Back", pause)); first.grab_focus()


## 0 for the first, 1 for the second, 2 for both.
func go_home(who: int) -> void:
	close(); main.duo.home(who)
	if main.duo.on() and who < 2: tell(1 - who, "%s has gone home. Stay as long as you like." % ["Blue", "Orange"][who], 6.0)


## What there is to do, how far you are, and who you have met: one long list, laid out in four columns like a newspaper.
func things_to_do() -> void:
	const WIDE := 326; const COLUMNS := 4
	var v := _open(1450, Control.PRESET_CENTER); get_tree().paused = true; v.add_child(label("Things to do", 38, SUN, 700)); var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 26); v.add_child(row); var list := _everything(); var cols: Array[VBoxContainer] = []
	for i in COLUMNS: var c := VBoxContainer.new(); c.custom_minimum_size.x = WIDE; row.add_child(c); cols.append(c)
	var total := 0.0; for q: Array in list: total += _tall(q)
	var each := total / COLUMNS + 26.0; var at := 0; var used := 0.0
	for i in list.size():
		var q: Array = list[i]; var need := _tall(q) + (_tall(list[i + 1]) if q[0] and i + 1 < list.size() else 0.0); if used > 0.0 and used + need > each and at < COLUMNS - 1: at += 1; used = 0.0
		used += _tall(q)
		if q[0]: cols[at].add_child(label(q[1], 19, Color(0.62, 0.80, 1.0), 600)); continue
		cols[at].add_child(label(q[1], 21, SUN if q[3] else Color.WHITE, 600)); if q[2] != "": cols[at].add_child(_small(q[2], Color(1, 1, 1, 0.6), WIDE))
	var b := button("Back", pause); v.add_child(b); b.grab_focus()


## Each line of it: whether it is a heading, what it says, the small print, and whether it is done.
func _everything() -> Array:
	var out := []; var under: bool = Save.state.areas.has("drains")
	for q: Array in [["bay", "In and around town"], ["mooring", "The farm island, in the east"], ["sweltering", "The jungle island, in the north"], ["drains", "Under the town" if under else "Somewhere else"], ["deep", "Out past the buoys"], ["city", "New Nibbling"], ["landfill", "Mount Stinkmore and the Number Two Works"], ["unplace", "Somewhere that has not happened yet"]]:
		if q[0] == "unplace" and not Save.state.areas.has("unplace"): continue		# nobody is told about this one
		out.append([true, q[1], "", false])
		for id: String in Data.missions:
			var m: Dictionary = Data.missions[id]; var s: Dictionary = Save.state.missions.get(id, {}); var done: bool = s.get("done", false); if m.get("place", "bay") != q[0] or (q[0] == "drains" and not under and not m.get("always", false)) or (q[0] == "deep" and not Save.state.areas.has("belly") and not m.get("always", false)) or (m.get("winter", false) and not Winter.now.on and not done): continue
			var far := "done" if done else "%d of %d" % [s.get("count", 0), m.count]
			if m.kind == "race": far = "best %.1f s" % s.best if s.get("best", 0.0) > 0.0 else "not yet"
			out.append([false, "%s  %s    %s" % ["●" if done else "○", m.name, far], m.where if not done else (Data.items[m.reward].name + " is yours." if m.reward != "" else m.get("after", "She has seen it now.")), done])
		if q[0] == "bay": var met: Array = Save.state.animals; var a: Dictionary = Data.read("people").animals; out.append([false, "People who have been animals    %d of %d" % [met.size(), a.size()], ",  ".join(a.keys().filter(func(k: String) -> bool: return met.has(k)).map(func(k: String) -> String: return a[k][0])), met.size() == a.size()])
		if q[0] == "drains" and not under: out.append([false, "○  ?", "Somebody is knocking on a manhole cover in the old street. From below.", false])
	out.append([true, "Everywhere", "", false]); var found: int = Save.state.crates.size(); var all: int = Data.crates.size(); out.append([false, "Parcels    %s" % ("all of them" if found >= all else "%d of %d" % [found, all]), "Lick them open. The wardrobe has a hint for each one.", found >= all])
	var up: Array = Save.state.ridden; out.append([false, "Animals ridden    %d of %d" % [up.size(), Beast.kinds.values().filter(func(k: Dictionary) -> bool: return k.has("ride")).size()], ",  ".join(up), false])
	var there: Array = Save.state.pets.filter(func(p: String) -> bool: return Data.pets.has(p)); out.append([false, "Company    %d of %d" % [there.size(), Data.pets.size()], "\n".join(Data.pets.keys().map(func(k: String) -> String: return Data.pets[k].full if there.has(k) else Data.pets[k].hint)), there.size() == Data.pets.size()]); return out


## About how high that will be.
func _tall(q: Array) -> float:
	if q[0]: return 34.0
	var n := 0; if q[2] != "": for part: String in String(q[2]).split("\n"): n += ceili(part.length() / 43.0)
	return 32.0 + 23.0 * n


func _small(t: String, c: Color, wide: float) -> Label: var l := label(t, 16, c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = wide; return l


func settings() -> void:
	var v := _open(640); get_tree().paused = true; var s: Dictionary = Save.state.settings; v.add_child(label("Settings", 40, SUN, 700)); var first: Button = null
	var done := func() -> void: Bus.settings_changed.emit(); Save.touch()
	var picks := { "Picture": ["quality", [["auto", "Automatic (now %s)" % (Quality.level if Quality.automatic() else Quality.guess())], ["low", "Low"], ["medium", "Medium"], ["high", "High"], ["ultra", "Ultra"]]], "Edges": ["edges", [["fsr2", "FSR 2, out of several frames"], ["msaa", "MSAA, every frame by itself"]]], "Time of day": ["mood", [["passes", "It passes"]] + main.world.mood.list.keys().map(func(k: String) -> Array: return [k, main.world.mood.list[k].name])], "Snow": ["snow", [["auto", "When it is winter"], ["on", "Always"], ["off", "Never"]]], "Goats": ["goats", [["cheeky", "Cheeky: they butt you now and then"], ["polite", "Polite: they never do"]]], "Something in the deep": ["deep", [["awake", "Awake, and hungry"], ["asleep", "Fast asleep"]]], "Tidecrown, giant whale": ["giant_ocean", [["awake", "Awake"], ["asleep", "Fast asleep"]]], "Night woods guardian": ["giant_forest", [["awake", "Awake"], ["asleep", "Fast asleep"]]], "Look speed": ["sensitivity", [[0.6, "Slow"], [1.0, "Normal"], [1.5, "Fast"], [2.1, "Very fast"]]], "Look up and down": ["invert_y", [[false, "Normal"], [true, "Upside down"]]], "Camera shake": ["shake", [[true, "On"], [false, "Off"]]], "Full screen": ["fullscreen", [[true, "On"], [false, "Off"]]], "Music": ["music", [[0.0, "Off"], [0.35, "Quiet"], [0.7, "Medium"], [1.0, "Loud"]]], "Sounds": ["sfx", [[0.0, "Off"], [0.4, "Quiet"], [0.8, "Medium"], [1.0, "Loud"]]] }
	if not GiantsHost.tidecrown_comes(): picks["Tidecrown, giant whale"][1] = [[s.giant_ocean, "Fast asleep, for now"]]		# there is nothing to choose, and what somebody chose before is kept
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(580, 520); sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var options := VBoxContainer.new(); options.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(options)
	for n: String in picks:
		var k: String = picks[n][0]; var o: Array = picks[n][1]; var b := button("", func() -> void: pass, 23); _icon(b, SETTING_PICTURES[k])
		var text := func() -> void:
			var t := "Custom"; for q: Array in o: if q[0] == s[k]: t = q[1]
			if k == "music" and s.mute: t += "  (muted, M)"
			b.text = "%s:   %s" % [n, t]
		text.call(); if k == "music": Bus.settings_changed.connect(text); b.tree_exiting.connect(func() -> void: Bus.settings_changed.disconnect(text))
		var step := func(d: int) -> void:
			var i := 0; for j in o.size(): if o[j][0] == s[k]: i = j
			s[k] = o[posmod(i + d, o.size())][0]; if k == "music": s.mute = false
			text.call(); done.call(); if k == "fullscreen": get_window().mode = Window.MODE_FULLSCREEN if s[k] else Window.MODE_WINDOWED
		var side_step := func(e: InputEvent) -> void:
			if e.is_action_pressed("menu_right"): step.call(1); b.accept_event()
			elif e.is_action_pressed("menu_left"): step.call(-1); b.accept_event()
		b.pressed.connect(step.bind(1)); b.gui_input.connect(side_step); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; options.add_child(b); if first == null: first = b
	v.add_child(button("Bring things over from the browser game", bring_in)); v.add_child(button("Start all over", start_over)); v.add_child(button("Back", pause)); first.grab_focus()


func start_over() -> void:
	var v := _open(640); get_tree().paused = true; v.add_child(label("Start all over?", 38, SUN, 700)); v.add_child(_small("Everything you found goes back to where it was, everybody forgets you, and your house is empty again. The settings stay as they are.", Color(1, 1, 1, 0.85), 580))
	var no := button("No, never mind", settings); v.add_child(no); v.add_child(button("Yes, from the first day", func() -> void: main.start_over())); no.grab_focus()


func bring_in() -> void:
	var v := _open(700); v.add_child(label("From the browser game", 38, SUN, 700)); var l := label("In the browser game, open Settings and copy the save code. Paste it here. It only adds things; nothing is taken from either game.", 21, Color(1, 1, 1, 0.85)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 640; v.add_child(l); var e := LineEdit.new(); e.placeholder_text = "HUMAN2. ..."; e.max_length = 200000; v.add_child(e); var r := label("", 21, SUN); r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; r.custom_minimum_size.x = 640
	v.add_child(button("Paste", func() -> void: e.text = DisplayServer.clipboard_get())); v.add_child(button("Bring it in", func() -> void: var o := Save.bring_in(e.text); r.text = "That code is damaged, or not one of ours." if not o.ok else "Done: %d clothes and %d pets came along. %d of them are waiting for their native outfits to be made." % [o.items, o.pets, o.waiting]; if o.ok and Save.state.pets.has("gnome") and not main.pet.following: main.pet.home(main.human.global_position + Vector3(1, 0, 1), 0.0); main.pet.follow(true))); v.add_child(r); v.add_child(button("Back", settings)); e.grab_focus()


func show_credits() -> void:
	var v := _open(900, Control.PRESET_CENTER); v.add_child(label("Who made what", 38, SUN, 700)); credits = RichTextLabel.new(); credits.custom_minimum_size = Vector2(840, 520); credits.focus_mode = Control.FOCUS_ALL; credits.text = FileAccess.get_file_as_string("res://data/credits.txt"); credits.add_theme_font_size_override("normal_font_size", 19); v.add_child(credits); var b := button("Back", pause); v.add_child(b); b.grab_focus()
