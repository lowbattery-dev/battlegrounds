extends Button
## One thing in the lobby's lists: a small amber word above, its name, a line under it and its picture.
## The same card shows a kit's guns and gear, the choices for a place, and the parts in the workshop.

## The mouse or the keys came to it.
signal looked_at

const PAD := 12.0
const SMALL := 13

var tag := ""
var title := ""
var line := ""
var picture: Texture2D
## Icons are drawn this tall; gun pictures this wide.
var icon_tall := 0.0
var picture_wide := 0.0
## The one that is in the kit, or the place being worked on.
var picked := false
var title_size := 20
## Shown, but nothing to choose.
var fixed := false


func _init(height: float = 52.0) -> void:
	custom_minimum_size.y = height
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(grab_focus)
	focus_entered.connect(func() -> void:
		Sfx.play(&"ui_move")
		looked_at.emit()
		queue_redraw())
	focus_exited.connect(queue_redraw)
	pressed.connect(Sfx.play.bind(&"ui_select"))


## Put new words and a new picture on it.
func say(new_title: String, new_line: String = "", new_picture: Texture2D = null) -> void:
	title = new_title
	line = new_line
	picture = new_picture
	queue_redraw()


func _draw() -> void:
	var lit := has_focus() and not fixed
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.34))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, 0.11 if lit else (0.075 if picked else 0.028)))
	if picked:
		draw_rect(Rect2(0.0, 0.0, 3.0, size.y), HudStyle.AMBER)
	if lit:
		draw_rect(Rect2(Vector2.ONE * 0.75, size - Vector2.ONE * 1.5), Color(HudStyle.AMBER, 0.9), false, 1.5)
	var room := size.x - PAD * 2.0
	if picture and icon_tall > 0.0:
		var shape := Vector2(picture.get_width(), picture.get_height()) * (icon_tall / picture.get_height())
		draw_texture_rect(picture, Rect2(Vector2(size.x - PAD - shape.x, (size.y - shape.y) * 0.5), shape), false,
				Color(1.0, 1.0, 1.0, 0.92))
		room -= shape.x + 8.0
	elif picture_wide > 0.0:
		var tall := picture_wide * 0.4
		if picture:
			draw_texture_rect(picture, Rect2(size.x - 4.0 - picture_wide, (size.y - tall) * 0.5, picture_wide, tall), false,
					Color(1.15, 1.15, 1.15))
		room -= picture_wide - 6.0
	var rows := (1 if tag != "" else 0) + 1 + (1 if line != "" else 0)
	var tall_of := (15.0 if tag != "" else 0.0) + title_size + (17.0 if line != "" else 0.0)
	var y := (size.y - tall_of) * 0.5 - (1.0 if rows > 1 else 2.0)
	if tag != "":
		HudStyle.text(self, Vector2(PAD, y + 11.0), tag, SMALL, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
		y += 15.0
	var letters := title_size
	while letters > 15 and HudStyle.width(title, letters, Type.sign()) > room:
		letters -= 1
	HudStyle.text(self, Vector2(PAD, y + letters * 0.9), title, letters, HudStyle.WHITE if picked or lit else Color(HudStyle.WHITE, 0.82),
			HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	y += title_size
	if line != "":
		var words := line
		while words.length() > 4 and HudStyle.width(words, SMALL) > room:
			words = words.left(words.length() - 4) + "..."
		HudStyle.text(self, Vector2(PAD, y + 14.0), words, SMALL, Color(HudStyle.DIM, 0.85))
