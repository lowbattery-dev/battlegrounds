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
	&"reload": [KEY_R],
	&"interact": [KEY_F],
	&"tuning": [KEY_F1],
	&"reset_range": [KEY_T],
	&"toggle_fps": [KEY_F3],
	&"pause": [KEY_ESCAPE],
}
const BUTTONS := {
	&"fire": MOUSE_BUTTON_LEFT,
	&"aim": MOUSE_BUTTON_RIGHT,
}


static func apply() -> void:
	for action: StringName in KEYS:
		_action(action)
		for code: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(action, event)
	for action: StringName in BUTTONS:
		_action(action)
		var event := InputEventMouseButton.new()
		event.button_index = BUTTONS[action]
		InputMap.action_add_event(action, event)


static func _action(action: StringName) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action, 0.2)
