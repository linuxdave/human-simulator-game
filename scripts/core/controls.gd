extends Node
## Controls (autoload): every action with its keys and its gamepad buttons, in one table.

const TABLE := {
	"left": [[KEY_A, KEY_LEFT], [], ["axis", JOY_AXIS_LEFT_X, -1.0]], "right": [[KEY_D, KEY_RIGHT], [], ["axis", JOY_AXIS_LEFT_X, 1.0]],
	"forward": [[KEY_W, KEY_UP], [], ["axis", JOY_AXIS_LEFT_Y, -1.0]], "back": [[KEY_S, KEY_DOWN], [], ["axis", JOY_AXIS_LEFT_Y, 1.0]],
	"look_left": [[], [], ["axis", JOY_AXIS_RIGHT_X, -1.0]], "look_right": [[], [], ["axis", JOY_AXIS_RIGHT_X, 1.0]], "look_up": [[], [], ["axis", JOY_AXIS_RIGHT_Y, -1.0]], "look_down": [[], [], ["axis", JOY_AXIS_RIGHT_Y, 1.0]],
	"jump": [[KEY_SPACE], [JOY_BUTTON_A]], "run": [[KEY_SHIFT], [JOY_BUTTON_LEFT_STICK], ["axis", JOY_AXIS_TRIGGER_RIGHT, 1.0]],
	"tongue": [[KEY_F, KEY_T], [JOY_BUTTON_LEFT_SHOULDER], ["axis", JOY_AXIS_TRIGGER_LEFT, 1.0], ["mouse", MOUSE_BUTTON_LEFT], ["mouse", MOUSE_BUTTON_RIGHT]],
	"use": [[KEY_E], [JOY_BUTTON_X]], "flop": [[KEY_Q, KEY_C], [JOY_BUTTON_B]], "wardrobe": [[KEY_TAB, KEY_I], [JOY_BUTTON_Y]], "pause": [[KEY_ESCAPE, KEY_P], [JOY_BUTTON_START]], "camera": [[KEY_V], [JOY_BUTTON_RIGHT_STICK]],
	"pet": [[KEY_G], [JOY_BUTTON_RIGHT_SHOULDER]],
	"menu_up": [[KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP], ["axis", JOY_AXIS_LEFT_Y, -1.0]], "menu_down": [[KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], ["axis", JOY_AXIS_LEFT_Y, 1.0]], "menu_left": [[KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], ["axis", JOY_AXIS_LEFT_X, -1.0]], "menu_right": [[KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], ["axis", JOY_AXIS_LEFT_X, 1.0]],
	"menu_ok": [[KEY_ENTER, KEY_SPACE, KEY_E], [JOY_BUTTON_A]], "menu_back": [[KEY_ESCAPE, KEY_BACKSPACE, KEY_TAB], [JOY_BUTTON_B, JOY_BUTTON_Y]],
	"map_zoom": [[KEY_N], [JOY_BUTTON_DPAD_UP]], "map_toggle": [[KEY_B], [JOY_BUTTON_DPAD_DOWN]],
	"join": [[KEY_2, KEY_F2], [JOY_BUTTON_BACK]], "alone": [[KEY_1], []], "screenshot": [[KEY_F12], []], "readout": [[KEY_F3], []], "mute": [[KEY_M], []]
}
const NAMES := { "map_zoom": ["N", "D-pad ↑"], "map_toggle": ["B", "D-pad ↓"], "jump": ["Space", "A"], "tongue": ["Left mouse / F", "LT"], "use": ["E", "X"], "flop": ["Q", "B"], "wardrobe": ["Tab", "Y"], "pause": ["Esc", "Start"], "run": ["Shift", "RT"], "pet": ["G", "RB"], "camera": ["V", "R-stick click"] }
## What the second player has when there is no gamepad for them: the right-hand side of the keyboard.
const OTHER := { "left": [KEY_LEFT], "right": [KEY_RIGHT], "forward": [KEY_UP], "back": [KEY_DOWN], "jump": [KEY_ENTER, KEY_KP_ENTER], "tongue": [KEY_SLASH, KEY_KP_0], "use": [KEY_PERIOD, KEY_KP_PERIOD], "flop": [KEY_COMMA], "wardrobe": [KEY_L], "camera": [KEY_K], "pet": [], "map_zoom": [KEY_O], "map_toggle": [KEY_U] }
const OTHER_NAMES := { "map_zoom": "O", "map_toggle": "U", "jump": "Enter", "tongue": "/", "use": ".", "flop": ",", "wardrobe": "L", "pause": "Esc", "run": "", "pet": "", "camera": "K" }
const SHARED := ["pause", "join", "alone", "screenshot", "readout", "mute", "menu_up", "menu_down", "menu_left", "menu_right", "menu_ok", "menu_back"]
var pad := false		# true once a gamepad was the last thing touched
var two := false		# two people are playing
var swapped := false	# the other way round
var hands: Array[Dictionary] = [{ "keys": "all", "pad": -1, "mouse": true }]		# one for each player: which keys, which gamepad (-1 any, -2 none), and who has the mouse
var _pads := [false, false]
var pretend: Array[int] = []		# gamepads that tests say are there
var seats: Array[int] = [-2, -2]	# while two play: the gamepad that goes with the left of the keyboard, and the one that goes with the right
var gone: Array[int] = []			# seats whose gamepad has dropped out. It is waited for, and nobody is handed somebody else's instead
var _kinds := ["", ""]				# what those gamepads call themselves, to know them again
var _last := -1						# the gamepad that was touched last
signal pad_gone(who: int)			# only when that player really had it in their hands
signal pad_back(who: int)


func _enter_tree() -> void: _lay_out(); Input.joy_connection_changed.connect(_plugged)


## They share the keyboard: the first player has the left of it and the mouse, the second the right. With one gamepad, the second player has that too. With two, each has one.
func share(on: bool) -> void: two = on; _lay_out()
func seat(who: int) -> int: return 1 - who if swapped else who		# and the other way round: who sits there
func swap() -> void: swapped = not swapped; _hand_out(); if two: Bus.hands_changed.emit()


## Everything is given out afresh.
func _lay_out() -> void:
	var there := pretend if pretend.size() else Input.get_connected_joypads(); gone.clear()
	seats[0] = there[0] if there.size() > 1 else -2; seats[1] = there[1] if there.size() > 1 else there[0] if there.size() == 1 else -2
	for i in 2: _kinds[i] = _kind(seats[i])
	_hand_out(); if two: Bus.hands_changed.emit()


func _kind(d: int) -> String: return Input.get_joy_guid(d) if Input.get_connected_joypads().has(d) else ""


## A gamepad has come or gone while the game runs. A new one goes to whoever has lost theirs, or else to whoever has none; all others stay in the hands they are in.
func _plugged(d: int, here: bool) -> void:
	if not two:
		if here and gone.size(): gone.clear(); pad_back.emit(0)
		elif not here and pad and d == _last: gone.assign([0]); pad = false; pad_gone.emit(0)
		return
	var s := seats.find(d); var had := _pads.duplicate()
	if here:
		if s >= 0 and not gone.has(s): return
		var alike := gone.filter(func(i: int) -> bool: return _kinds[i] == _kind(d)); s = alike[0] if alike.size() == 1 else s if s >= 0 else gone[0] if gone.size() else seats.rfind(-2)
	if s < 0 or (not here and gone.has(s)): return
	var who := seat(s); var missed := gone.has(s); gone.erase(s)
	if here: seats[s] = d; _kinds[s] = _kind(d)
	else: gone.append(s)
	_hand_out(who); _pads[1 - who] = had[1 - who]; _pads[who] = here and (missed or who == 1)
	if not here:
		if had[who]: pad_gone.emit(who)
	elif missed: pad_back.emit(who)
	elif who == 1: Bus.hands_changed.emit()


## Whoever is given something else to hold lets go of everything first (only one of them, or both). The engine looks for a button where it was in the list when it went down; after this it is somewhere else, and would stay down for ever.
func _hand_out(only := -1) -> void:
	for a: String in TABLE: for who in 2: if not SHARED.has(a) and only != 1 - who and InputMap.has_action(("2_" if who else "") + a): Input.action_release(("2_" if who else "") + a)
	hands = [{ "keys": "all", "pad": -1, "mouse": true }]
	if two:
		hands = [{ "keys": "left", "pad": seats[0], "mouse": true }, { "keys": "right", "pad": seats[1], "mouse": false }]
		if swapped: hands.reverse()
		_pads = [hands[0].pad >= 0 and not hands[0].mouse, hands[1].pad >= 0 and not hands[1].mouse]
	for a: String in TABLE:
		for who in 2:
			var n := ("2_" if who else "") + a; if InputMap.has_action(n): InputMap.erase_action(n)
			if who >= hands.size() or (who == 1 and SHARED.has(a)): continue
			InputMap.add_action(n, 0.25); var h: Dictionary = hands[who] if not SHARED.has(a) else { "keys": "all", "pad": -1, "mouse": true }; var keys: Array = OTHER.get(a, []) if h.keys == "right" else TABLE[a][0].filter(func(k: Key) -> bool: return h.keys == "all" or not OTHER.values().any(func(o: Array) -> bool: return o.has(k)))
			for k: Key in keys: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(n, e)
			if h.pad > -2:
				for b: JoyButton in TABLE[a][1]: var e := InputEventJoypadButton.new(); e.button_index = b; e.device = h.pad; InputMap.action_add_event(n, e)
			for x: Array in TABLE[a].slice(2):
				if x[0] == "axis" and h.pad > -2: var e := InputEventJoypadMotion.new(); e.axis = x[1]; e.axis_value = x[2]; e.device = h.pad; InputMap.action_add_event(n, e)
				elif x[0] == "mouse" and h.mouse: var e := InputEventMouseButton.new(); e.button_index = x[1]; InputMap.action_add_event(n, e)


func _input(e: InputEvent) -> void:
	var joy := e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5)
	if joy: pad = true; _last = e.device
	elif e is InputEventKey or e is InputEventMouseButton: pad = false
	else: return
	if two: for i in 2: _pads[i] = _touched(i, e, joy)


## Whether a player had a gamepad in their hands last.
func _touched(i: int, e: InputEvent, joy: bool) -> bool:
	if joy: return true if hands[i].pad == e.device else _pads[i]
	var mine: bool = hands[i].mouse if not e is InputEventKey else (hands[i].keys == "right") == OTHER.values().any(func(o: Array) -> bool: return o.has(e.physical_keycode)); return false if mine else _pads[i]


## Who looks round with the mouse.
func mouse() -> int: return 1 if two and hands[1].mouse else 0


## What to press, in the words of whatever that player has in their hands.
func label(action: String, who := 0) -> String:
	if not two: return NAMES[action][1 if pad else 0]
	var h: Dictionary = hands[who]; if h.pad >= 0 and _pads[who]: return NAMES[action][1]
	return OTHER_NAMES[action] if h.keys == "right" else NAMES[action][0]


## Actual movement device used by the selected player; same InputMap as walking.
func drive_keys(who:=0) -> String:
	if not two: return "Left stick" if pad else "WASD"
	var h:Dictionary=hands[who]
	if h.pad>=0 and _pads[who]:return "Left stick"
	return "Arrows" if h.keys=="right" else "WASD"


## All of it in one line, for somebody who has just sat down.
func how(who: int) -> String:
	var h: Dictionary = hands[who] if two else hands[0]
	if h.pad >= 0 and two and _pads[who]: return "Left stick to walk.  A  to jump.  LT  to lick and hold.  X  to use things.  B  to flop.  Y  for the wardrobe."
	if h.keys == "right": return "Arrows to walk.  Enter  to jump.   /   to lick and hold.   .   to use things.   ,   to flop.  L  for the wardrobe."
	return "W A S D to walk, mouse to look.  Space  to jump.  Left mouse  to lick and hold.  E  to use things.  Q  to flop."


## Who has what, for the pause menu.
func who_has() -> String:
	if not two: return ""
	return "Blue has %s.\nOrange has %s." % [holds(0), holds(1)]
func holds(who: int) -> String: var h := hands[who]; return ("a gamepad, or " if h.pad >= 0 and not gone.has(seat(who)) else "") + ("W A S D and the mouse" if h.keys != "right" else "the arrows, Enter,  /  .  ,  and L")
