class_name InputSetup
## Default keys, added in code so they are easy to read and to change later.

const KEYS := {
	&"move_forward": [KEY_W, KEY_UP],
	&"move_back": [KEY_S, KEY_DOWN],
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"jump": [KEY_SPACE],
	&"sprint": [KEY_SHIFT],
	&"crouch": [KEY_CTRL, KEY_C],
	&"prone": [KEY_Z],
	&"reload": [KEY_R],
	&"interact": [KEY_F],
	&"melee": [KEY_V],
	&"grenade": [KEY_G],
	&"tactical": [KEY_Q],
	&"gadget": [KEY_X],
	&"streak_1": [KEY_4],
	&"streak_2": [KEY_5],
	&"streak_3": [KEY_6],
	&"underbarrel": [KEY_E],
	&"scoreboard": [KEY_TAB],
	&"weapon_1": [KEY_1],
	&"weapon_2": [KEY_2],
	&"weapon_3": [KEY_3],
	&"armoury": [KEY_B],
	&"tuning": [KEY_F1],
	&"reset_range": [KEY_T],
	&"toggle_fps": [KEY_F3],
	&"pause": [KEY_ESCAPE],
}
const BUTTONS := {
	&"fire": MOUSE_BUTTON_LEFT,
	&"aim": MOUSE_BUTTON_RIGHT,
	&"weapon_next": MOUSE_BUTTON_WHEEL_UP,
	&"weapon_previous": MOUSE_BUTTON_WHEEL_DOWN,
	# The knife, on the wheel's button as well as on its key.
	&"melee": MOUSE_BUTTON_MIDDLE,
	&"weapon_last": MOUSE_BUTTON_XBUTTON1,
}


static func apply() -> void:
	for action: StringName in KEYS:
		_action(action)
		for code: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(action, event)
	for action: StringName in BUTTONS:
		if not KEYS.has(action):
			_action(action)
		var event := InputEventMouseButton.new()
		event.button_index = BUTTONS[action]
		InputMap.action_add_event(action, event)


## What to call the first key or button of an action on screen.
static func key_name(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key:
			if key.physical_keycode == KEY_NONE:
				return OS.get_keycode_string(key.keycode)
			# The letter printed on this keyboard at that place. Test runs without a screen have no keyboard to ask.
			if DisplayServer.get_name() == "headless":
				return OS.get_keycode_string(key.physical_keycode)
			return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode))
		var button := event as InputEventMouseButton
		if button:
			return {MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click", MOUSE_BUTTON_MIDDLE: "Middle click"}.get(button.button_index, "Mouse %d" % button.button_index)
	return "?"


static func _action(action: StringName) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action, 0.2)
