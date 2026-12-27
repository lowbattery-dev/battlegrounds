extends Button
## One gun in the armoury's lists: its picture, its name and a small line under it.

const Thumbs := preload("res://ui/gun_thumbs.gd")
const PICTURE := Vector2(112.0, 44.8)

## Set to mark the gun the player is looking at.
var picked := false:
	set(value):
		picked = value
		queue_redraw()
## A short line under the name, amber when marked is true.
var note := "":
	set(value):
		note = value
		queue_redraw()
var marked := false:
	set(value):
		marked = value
		queue_redraw()
var gun: WeaponData:
	set(value):
		gun = value
		queue_redraw()


func _init(shown: WeaponData, height: float) -> void:
	gun = shown
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size.y = height
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var wash := 0.15 if picked else (0.07 if is_hovered() else 0.0)
	if wash > 0.0:
		var corners := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)])
		var near := Color(1.0, 1.0, 1.0, wash)
		var far := Color(1.0, 1.0, 1.0, wash * 0.15)
		draw_polygon(corners, PackedColorArray([near, far, far, near]))
	if picked:
		draw_rect(Rect2(0.0, 0.0, 3.0, size.y), HudStyle.AMBER)
	draw_rect(Rect2(0.0, size.y - 1.0, size.x, 1.0), Color(HudStyle.WHITE, 0.06))
	if gun == null:
		return
	var picture := Thumbs.picture(gun.id)
	var tall := minf(PICTURE.y, size.y - 4.0)
	var frame := Rect2(8.0, (size.y - tall) * 0.5, tall * PICTURE.x / PICTURE.y, tall)
	if picture:
		var light := 1.25 if picked or is_hovered() else 1.05
		draw_texture_rect(picture, frame, false, Color(light, light, light))
	var x := frame.end.x + 10.0
	var middle := size.y * 0.5
	var named := gun.display_name.to_upper()
	var letters := 19
	while letters > 12 and HudStyle.width(named, letters, Type.sign()) > size.x - x - 6.0:
		letters -= 1
	HudStyle.text(self, Vector2(x, middle + (2.0 if not note.is_empty() else 7.0)), named, letters,
		HudStyle.WHITE if picked or is_hovered() else Color(HudStyle.WHITE, 0.78), HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	if not note.is_empty():
		HudStyle.text(self, Vector2(x, middle + 16.0), note, 13,
			HudStyle.AMBER if marked else Color(HudStyle.DIM, 0.6), HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
