extends RefCounted
## Builds the look of the menus: white lettering straight on the darkened view, no boxes,
## an amber mark beside whatever is chosen.

const CHOSEN := Color(1.0, 1.0, 1.0, 0.085)


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = Type.label()
	theme.default_font_size = 15
	theme.set_color(&"font_color", &"Label", HudStyle.WHITE)

	_label(theme, &"Title", 58, HudStyle.WHITE, Type.sign())
	_label(theme, &"Heading", 38, HudStyle.WHITE, Type.sign())
	_label(theme, &"Section", 14, HudStyle.AMBER, Type.caps())
	_label(theme, &"Value", 17, HudStyle.WHITE, Type.number())
	_label(theme, &"Hint", 13, Color(HudStyle.DIM, 0.8), Type.label())

	# A plain button: words with a rule under them when chosen.
	_button(theme, &"Button", 15, Type.caps(), HORIZONTAL_ALIGNMENT_CENTER, 12.0, 7.0)
	_button(theme, &"MenuItem", 27, Type.sign(), HORIZONTAL_ALIGNMENT_LEFT, 18.0, 6.0)
	theme.set_type_variation(&"MenuItem", &"Button")
	_button(theme, &"Quiet", 13, Type.label(), HORIZONTAL_ALIGNMENT_CENTER, 4.0, 2.0)
	theme.set_type_variation(&"Quiet", &"Button")
	_take(theme)
	_tabs(theme)

	var track := _box(Color(1.0, 1.0, 1.0, 0.16))
	track.content_margin_top = 1.0
	track.content_margin_bottom = 1.0
	var filled := _box(Color(HudStyle.WHITE, 0.85))
	filled.content_margin_top = 1.0
	filled.content_margin_bottom = 1.0
	var lit := filled.duplicate() as StyleBoxFlat
	lit.bg_color = HudStyle.AMBER
	theme.set_stylebox(&"slider", &"HSlider", track)
	theme.set_stylebox(&"grabber_area", &"HSlider", filled)
	theme.set_stylebox(&"grabber_area_highlight", &"HSlider", lit)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color(HudStyle.AMBER, 0.55)
	ring.set_border_width_all(1)
	ring.set_corner_radius_all(3)
	ring.set_expand_margin_all(4.0)
	theme.set_stylebox(&"focus", &"HSlider", ring)
	theme.set_icon(&"grabber", &"HSlider", preload("res://ui/icons/grabber.svg"))
	theme.set_icon(&"grabber_highlight", &"HSlider", preload("res://ui/icons/grabber_hover.svg"))

	var bare := StyleBoxEmpty.new()
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		theme.set_stylebox(state, &"CheckButton", bare)
	theme.set_stylebox(&"focus", &"CheckButton", ring)
	theme.set_icon(&"checked", &"CheckButton", preload("res://ui/icons/switch_on.svg"))
	theme.set_icon(&"unchecked", &"CheckButton", preload("res://ui/icons/switch_off.svg"))

	var thumb := _box(Color(1.0, 1.0, 1.0, 0.22))
	thumb.content_margin_left = 2.0
	thumb.content_margin_right = 2.0
	var channel := _box(Color(1.0, 1.0, 1.0, 0.04))
	channel.content_margin_left = 2.0
	channel.content_margin_right = 2.0
	theme.set_stylebox(&"scroll", &"VScrollBar", channel)
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		theme.set_stylebox(state, &"VScrollBar", thumb)

	var line := StyleBoxLine.new()
	line.color = Color(HudStyle.WHITE, 0.14)
	theme.set_stylebox(&"separator", &"HSeparator", line)
	return theme


## The armoury's classes along the top: quiet words, the open one underlined.
static func _tabs(theme: Theme) -> void:
	for name: StringName in [&"Tab", &"TabPicked"]:
		_button(theme, name, 14, Type.caps(), HORIZONTAL_ALIGNMENT_CENTER, 11.0, 6.0)
		theme.set_type_variation(name, &"Button")
	theme.set_stylebox(&"normal", &"TabPicked", theme.get_stylebox(&"hover", &"TabPicked"))
	theme.set_color(&"font_color", &"TabPicked", Color.WHITE)
	theme.set_color(&"font_color", &"Tab", Color(HudStyle.DIM, 0.75))


## The one solid button, for taking a gun.
static func _take(theme: Theme) -> void:
	_button(theme, &"Take", 21, Type.sign(), HORIZONTAL_ALIGNMENT_CENTER, 16.0, 8.0)
	theme.set_type_variation(&"Take", &"Button")
	for entry: Array in [[&"normal", HudStyle.WHITE], [&"hover", HudStyle.AMBER.lightened(0.15)],
			[&"pressed", HudStyle.AMBER.darkened(0.15)], [&"disabled", Color(1.0, 1.0, 1.0, 0.07)]]:
		var box := _box(entry[1])
		box.set_corner_radius_all(2)
		theme.set_stylebox(entry[0], &"Take", box)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		theme.set_color(state, &"Take", HudStyle.INK)
	theme.set_color(&"font_disabled_color", &"Take", Color(HudStyle.DIM, 0.75))


static func _label(theme: Theme, name: StringName, size: int, colour: Color, font: Font) -> void:
	theme.set_type_variation(name, &"Label")
	theme.set_font(&"font", name, font)
	theme.set_font_size(&"font_size", name, size)
	theme.set_color(&"font_color", name, colour)
	theme.set_color(&"font_shadow_color", name, Color(0.0, 0.0, 0.0, 0.45))
	theme.set_constant(&"shadow_offset_y", name, 2 if size > 30 else 1)
	theme.set_constant(&"shadow_offset_x", name, 0)


static func _box(colour: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	return box


static func _button(theme: Theme, name: StringName, size: int, font: Font, align: HorizontalAlignment, pad_x: float, pad_y: float) -> void:
	var clear := _box(Color(0.0, 0.0, 0.0, 0.0))
	var chosen := _box(CHOSEN)
	if align == HORIZONTAL_ALIGNMENT_LEFT:
		chosen.border_width_left = 3
	else:
		chosen.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		chosen.border_width_bottom = 2
	chosen.border_color = HudStyle.AMBER
	var pressed := chosen.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(1.0, 1.0, 1.0, 0.16)
	for box: StyleBoxFlat in [clear, chosen, pressed]:
		box.content_margin_left = pad_x
		box.content_margin_right = pad_x
		box.content_margin_top = pad_y
		box.content_margin_bottom = pad_y
	theme.set_stylebox(&"normal", name, clear)
	theme.set_stylebox(&"hover", name, chosen)
	theme.set_stylebox(&"pressed", name, pressed)
	theme.set_stylebox(&"hover_pressed", name, pressed)
	theme.set_stylebox(&"disabled", name, clear)
	# Keyboard and mouse share one mark: hovering takes the focus.
	theme.set_stylebox(&"focus", name, chosen if align == HORIZONTAL_ALIGNMENT_LEFT else chosen.duplicate())
	theme.set_font(&"font", name, font)
	theme.set_font_size(&"font_size", name, size)
	theme.set_constant(&"align_to_largest_stylebox", name, 1)
	theme.set_color(&"font_color", name, Color(HudStyle.WHITE, 0.72))
	for state: StringName in [&"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		theme.set_color(state, name, Color.WHITE)
	theme.set_color(&"font_disabled_color", name, Color(HudStyle.DIM, 0.3))
	theme.set_color(&"icon_normal_color", name, Color(1.0, 1.0, 1.0, 0.7))
	theme.set_color(&"icon_hover_color", name, Color.WHITE)
	theme.set_color(&"icon_disabled_color", name, Color(1.0, 1.0, 1.0, 0.0))
