extends Button
## One choice about the match: its name, and under it the value between two arrows. A click or right
## arrow takes the next value, a right click or left arrow the one before.

signal turned(by: int)

const ARROW := 34.0

var value_words := ""
var _name := ""


func _init(label: String) -> void:
	_name = label
	custom_minimum_size = Vector2(0.0, 54.0)
	button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func show_value(words: String) -> void:
	value_words = words
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		turned.emit(-1 if click.button_index == MOUSE_BUTTON_RIGHT or click.position.x < ARROW else 1)
		accept_event()
	elif event.is_action_pressed(&"ui_left", true):
		turned.emit(-1)
		accept_event()
	elif event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"ui_accept"):
		turned.emit(1)
		accept_event()


func _draw() -> void:
	var lit := has_focus()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.34))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, 0.11 if lit else 0.028))
	if lit:
		draw_rect(Rect2(Vector2.ONE * 0.75, size - Vector2.ONE * 1.5), Color(HudStyle.AMBER, 0.9), false, 1.5)
	HudStyle.text(self, Vector2(size.x * 0.5, 19.0), _name, 13, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	HudStyle.text(self, Vector2(size.x * 0.5, 43.0), value_words, 22, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	var arrow := HudStyle.AMBER if lit else Color(HudStyle.DIM, 0.55)
	HudStyle.text(self, Vector2(ARROW * 0.5, 37.0), "\u2039", 28, arrow, HORIZONTAL_ALIGNMENT_CENTER)
	HudStyle.text(self, Vector2(size.x - ARROW * 0.5, 37.0), "\u203a", 28, arrow, HORIZONTAL_ALIGNMENT_CENTER)
