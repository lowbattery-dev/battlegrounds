extends Button
## One choice on the match set-up screen: its name, and the value between two arrows. A click or right
## arrow takes the next value, a right click or left arrow the one before.

signal turned(by: int)

var value_words := ""


func _init(label: String) -> void:
	text = label
	theme_type_variation = &"MenuItem"
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size = Vector2(470.0, 0.0)
	button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	mouse_entered.connect(grab_focus)


func show_value(words: String) -> void:
	value_words = words
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var arrow := click.position.x > size.x - 240.0 and click.position.x < size.x - 200.0
		turned.emit(-1 if click.button_index == MOUSE_BUTTON_RIGHT or arrow else 1)
		accept_event()
	elif event.is_action_pressed(&"ui_left", true):
		turned.emit(-1)
		accept_event()
	elif event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"ui_accept"):
		turned.emit(1)
		accept_event()


func _draw() -> void:
	var middle := size.y * 0.5 + 7.0
	HudStyle.text(self, Vector2(size.x - 116.0, middle), value_words, 20, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var lit := HudStyle.AMBER if has_focus() else Color(HudStyle.DIM, 0.6)
	HudStyle.text(self, Vector2(size.x - 220.0, middle), "\u2039", 26, lit, HORIZONTAL_ALIGNMENT_CENTER)
	HudStyle.text(self, Vector2(size.x - 12.0, middle), "\u203a", 26, lit, HORIZONTAL_ALIGNMENT_CENTER)
