extends Button
## One mission on the page "Story": its picture, number, title, place and time, a line that makes one want
## to play it, and where it stands. The page says which card is chosen.

## A second click: play it now.
signal play_wanted

const PAD := 14.0
const PICTURE_TALL := 186.0

var number: int = 1
var title := ""
var place := ""
var line := ""
## "Checkpoint saved", "Done 9:14", "In the making" and so on.
var status := ""
var status_colour := HudStyle.DIM
## Shown in grey: there is nothing to play yet.
var missing: bool = false
var open: bool = false
var chosen: bool = false:
	set(value):
		chosen = value
		queue_redraw()
var picture: Texture2D


func _init() -> void:
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## One click chooses, a second (or a double click) plays; the keys choose by moving and play with Enter.
func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
		return
	accept_event()
	if (chosen and has_focus()) or click.double_click:
		play_wanted.emit()
	else:
		grab_focus()


func _draw() -> void:
	var lit := chosen or is_hovered()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.042, 0.052, 0.94 if lit else 0.86))
	var frame := Rect2(0.0, 0.0, size.x, PICTURE_TALL)
	if picture:
		# The middle of the wide picture, filling the frame.
		var from := picture.get_size()
		var wide := minf(from.x, from.y * frame.size.x / frame.size.y)
		var shade := Color.WHITE if chosen else (Color(0.82, 0.82, 0.84) if lit else Color(0.6, 0.62, 0.66))
		if missing:
			shade = Color(0.44, 0.46, 0.5)
		draw_texture_rect_region(picture, frame, Rect2((from.x - wide) * 0.5, 0.0, wide, from.y), shade)
	# The picture sinks into the card.
	var foot := PackedVector2Array([Vector2(0, PICTURE_TALL - 46.0), Vector2(size.x, PICTURE_TALL - 46.0),
			Vector2(size.x, PICTURE_TALL), Vector2(0, PICTURE_TALL)])
	var under := Color(0.035, 0.042, 0.052, 0.94 if lit else 0.86)
	draw_polygon(foot, PackedColorArray([Color(under, 0.0), Color(under, 0.0), under, under]))
	var dim := 1.0 if not missing else 0.55
	var y := PICTURE_TALL + 4.0
	HudStyle.text(self, Vector2(PAD, y), "MISSION %d" % number, 12, Color(HudStyle.AMBER, dim), HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	var letters := 28
	while letters > 18 and HudStyle.width(title, letters, Type.sign()) > size.x - PAD * 2.0:
		letters -= 1
	HudStyle.text(self, Vector2(PAD, y + 30.0), title, letters, Color(HudStyle.WHITE, dim), HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	HudStyle.text(self, Vector2(PAD, y + 50.0), place, 13, Color(HudStyle.DIM, 0.9 * dim), HORIZONTAL_ALIGNMENT_LEFT)
	draw_rect(Rect2(PAD, y + 62.0, 30.0, 1.0), Color(HudStyle.AMBER, 0.6 * dim))
	draw_multiline_string(Type.label(), Vector2(PAD, y + 84.0), line, HORIZONTAL_ALIGNMENT_LEFT, size.x - PAD * 2.0, 14, 4,
			Color(HudStyle.WHITE, 0.82 * dim))
	HudStyle.text(self, Vector2(PAD, size.y - 14.0), status, 12, status_colour, HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	if has_focus():
		draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), HudStyle.AMBER, false, 2.0)
	elif chosen:
		draw_rect(Rect2(Vector2.ONE * 0.5, size - Vector2.ONE), Color(HudStyle.AMBER, 0.6), false, 1.0)
	elif is_hovered():
		draw_rect(Rect2(Vector2.ONE * 0.5, size - Vector2.ONE), Color(1.0, 1.0, 1.0, 0.3), false, 1.0)
