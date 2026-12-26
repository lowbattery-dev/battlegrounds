extends Button
## One line in the armoury's lists: a title, an optional second line and an optional tag.

const NOTE_SIZE := 10

## Set to mark the line the player is looking at.
var picked := false:
	set(value):
		picked = value
		queue_redraw()
var tag := "":
	set(value):
		tag = value
		queue_redraw()

var _title: String
var _note: String


func set_lines(title: String, note: String) -> void:
	_title = title
	_note = note
	queue_redraw()


func _init(title: String, note: String, height: float) -> void:
	_title = title
	_note = note
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size.y = height
	clip_contents = true
	theme_type_variation = &"ArmouryRow"


func _draw() -> void:
	if picked:
		draw_rect(Rect2(Vector2.ZERO, size), Color(HudStyle.ORANGE, 0.2))
		draw_rect(Rect2(0.0, 0.0, 4.0, size.y), HudStyle.ORANGE)
	var title_line := size.y * 0.5 + 5.0 if _note.is_empty() else 16.0
	HudStyle.text(self, Vector2(14.0, title_line), _title, 15, HudStyle.WHITE)
	if not _note.is_empty():
		# A long line wraps to a second, so nothing is cut off.
		draw_multiline_string(HudStyle.font(), Vector2(14.0, 30.0), _note, HORIZONTAL_ALIGNMENT_LEFT,
			size.x - 22.0, NOTE_SIZE, 2, HudStyle.DIM)
	if not tag.is_empty():
		var wide := HudStyle.width(tag, 10) + 12.0
		var box := Rect2(size.x - wide - 8.0, title_line - 12.0, wide, 15.0)
		draw_rect(box, HudStyle.ORANGE)
		HudStyle.text(self, Vector2(box.get_center().x, title_line), tag, 10, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
