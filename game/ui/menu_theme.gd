extends RefCounted
## Builds the look of the menus: dark panels with cut corners and an orange accent.

const RAISED := Color(0.16, 0.19, 0.21, 0.95)
const HOVER := Color(0.24, 0.28, 0.31, 1.0)


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = HudStyle.font()
	theme.default_font_size = 14
	theme.set_color(&"font_color", &"Label", HudStyle.WHITE)

	_label(theme, &"Title", 40, HudStyle.WHITE)
	_label(theme, &"Heading", 22, HudStyle.WHITE)
	_label(theme, &"Section", 13, HudStyle.ORANGE)
	_label(theme, &"Value", 15, HudStyle.YELLOW)
	_label(theme, &"Hint", 12, HudStyle.DIM)

	var panel := _box(HudStyle.PANEL, 10)
	panel.set_content_margin_all(14.0)
	theme.set_stylebox(&"panel", &"PanelContainer", panel)

	_button(theme, &"Button", 13, HORIZONTAL_ALIGNMENT_CENTER, 8.0, 5.0)
	_button(theme, &"MenuButtonLarge", 20, HORIZONTAL_ALIGNMENT_LEFT, 18.0, 11.0)
	theme.set_type_variation(&"MenuButtonLarge", &"Button")
	_button(theme, &"Quiet", 13, HORIZONTAL_ALIGNMENT_CENTER, 3.0, 3.0)
	theme.set_type_variation(&"Quiet", &"Button")

	var track := _box(Color(0.3, 0.34, 0.36, 1.0), 0)
	track.content_margin_top = 2.0
	track.content_margin_bottom = 2.0
	var filled := _box(HudStyle.ORANGE, 0)
	filled.content_margin_top = 2.0
	filled.content_margin_bottom = 2.0
	theme.set_stylebox(&"slider", &"HSlider", track)
	theme.set_stylebox(&"grabber_area", &"HSlider", filled)
	theme.set_stylebox(&"grabber_area_highlight", &"HSlider", filled)
	theme.set_icon(&"grabber", &"HSlider", preload("res://ui/icons/grabber.svg"))
	theme.set_icon(&"grabber_highlight", &"HSlider", preload("res://ui/icons/grabber_hover.svg"))

	var bare := StyleBoxEmpty.new()
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
		theme.set_stylebox(state, &"CheckButton", bare)
	theme.set_icon(&"checked", &"CheckButton", preload("res://ui/icons/switch_on.svg"))
	theme.set_icon(&"unchecked", &"CheckButton", preload("res://ui/icons/switch_off.svg"))

	var thumb := _box(Color(0.45, 0.5, 0.53, 1.0), 2)
	thumb.content_margin_left = 3.0
	thumb.content_margin_right = 3.0
	var channel := _box(Color(0.0, 0.0, 0.0, 0.35), 2)
	channel.content_margin_left = 3.0
	channel.content_margin_right = 3.0
	theme.set_stylebox(&"scroll", &"VScrollBar", channel)
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		theme.set_stylebox(state, &"VScrollBar", thumb)

	var line := StyleBoxLine.new()
	line.color = Color(HudStyle.WHITE, 0.18)
	theme.set_stylebox(&"separator", &"HSeparator", line)
	return theme


static func _label(theme: Theme, name: StringName, size: int, colour: Color) -> void:
	theme.set_type_variation(name, &"Label")
	theme.set_font_size(&"font_size", name, size)
	theme.set_color(&"font_color", name, colour)


## One corner step turns a rounded box into a cut corner.
static func _box(colour: Color, cut: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(cut)
	box.corner_detail = 1
	return box


static func _button(theme: Theme, name: StringName, size: int, align: HorizontalAlignment, pad_x: float, pad_y: float) -> void:
	var normal := _box(RAISED, 6)
	var hover := _box(HOVER, 6)
	var pressed := _box(HudStyle.ORANGE, 6)
	var disabled := _box(Color(RAISED, 0.0), 6)
	for box: StyleBoxFlat in [normal, hover, pressed, disabled]:
		box.content_margin_left = pad_x
		box.content_margin_right = pad_x
		box.content_margin_top = pad_y
		box.content_margin_bottom = pad_y
	if align == HORIZONTAL_ALIGNMENT_LEFT:
		hover.border_width_left = 4
		hover.border_color = HudStyle.ORANGE
	theme.set_stylebox(&"normal", name, normal)
	theme.set_stylebox(&"hover", name, hover)
	theme.set_stylebox(&"pressed", name, pressed)
	theme.set_stylebox(&"hover_pressed", name, pressed)
	theme.set_stylebox(&"disabled", name, disabled)
	theme.set_stylebox(&"focus", name, StyleBoxEmpty.new())
	theme.set_font_size(&"font_size", name, size)
	theme.set_constant(&"align_to_largest_stylebox", name, 1)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		theme.set_color(state, name, HudStyle.WHITE)
	theme.set_color(&"font_disabled_color", name, Color(HudStyle.DIM, 0.25))
	for state: StringName in [&"icon_normal_color", &"icon_hover_color", &"icon_pressed_color"]:
		theme.set_color(state, name, HudStyle.WHITE)
	theme.set_color(&"icon_disabled_color", name, Color(1.0, 1.0, 1.0, 0.16))
