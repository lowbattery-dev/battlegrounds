extends MarginContainer
## Every setting as a slider or switch in plain English, down the left side so the middle of the
## view stays clear. Changes take effect as you make them.

signal closed

const WIDTH := 384.0
## In from the screen's left edge and top.
const EDGE := 48.0

## Section title, then for each setting: key, name, explanation.
## Switches the Fast button turns off, and the few only the Best button turns on. A new one is one line.
const FAST_OFF: Array[StringName] = [&"shadows", &"smooth_edges", &"grade", &"clouds", &"sun_beams", &"lens", &"aim_blur",
	&"reflections", &"water_refraction", &"weather_detail"]
const BEST_ON: Array[StringName] = [&"sea_reflections", &"fine_edges"]
## Picture sharpness for Fast, Balanced and Best.
const SHARPNESS := {"Fast": 0.55, "Balanced": 0.67, "Best": 1.0}

const SECTIONS := [
	["MOUSE AND CONTROLS", [
		[&"mouse_sensitivity", "Mouse speed", "How far you turn when you move the mouse."],
		[&"aim_sensitivity", "Mouse speed while aiming", "Compared with normal. Lower is steadier."],
		[&"invert_y", "Upside-down mouse", "Push the mouse forward to look down."],
		[&"hold_to_aim", "Hold to aim", "Off: click once to aim, click again to stop."],
		[&"hold_to_crouch", "Hold to crouch", "Off: press once to crouch, again to stand."],
	]],
	["HOW IT FEELS", [
		[&"fov", "Field of view", "How much you see at the sides."],
		[&"recoil", "Gun kick", "How far your aim is thrown when you fire."],
		[&"view_bob", "Head movement when walking", "0% keeps the view perfectly still."],
	]],
	["SOUND", [
		[&"volume_master", "Overall volume", "Everything you hear."],
		[&"volume_weapons", "Gun volume", "Shots and reloading."],
		[&"volume_world", "World volume", "Footsteps, bullet impacts and surroundings."],
		[&"volume_ui", "Hit and menu sounds", "The tick when you hit, and menu clicks."],
		[&"volume_voices", "Voices", "Your team's radio, and everyone in the story."],
		[&"volume_music", "Music volume", "The menu, the countdown, the last minute and the end."],
		[&"menu_music", "Menu music", "Three to choose between by ear, or off."],
	]],
	["PICTURE AND SPEED", [
		[&"render_scale", "Picture sharpness", "Lower is faster."],
		[&"fullscreen", "Full screen", "Off: play in a window."],
		[&"water_refraction", "Clear water", "See into the harbour water. Off is faster."],
		[&"shadows", "Shadows", "Off is faster."],
		[&"smooth_edges", "Smooth edges", "Softens jagged lines. Off is a little faster."],
		[&"fine_edges", "Finest edges", "Draws every edge twice. Much slower."],
		[&"steady_picture", "Steady speed", "Draws a little softer for a moment when the laptop falls behind."],
		[&"grade", "Film look", "Contrast, tint, grain and blur when aiming. Off is faster."],
		[&"aim_blur", "Soft gun when aiming", "The near parts of the gun go soft, as in a camera. Off is faster."],
		[&"clouds", "Clouds", "Drifting clouds and their shadows. Off shows a still sky."],
		[&"sun_beams", "Sun beams", "Shafts of light from the sun. Off is faster."],
		[&"lens", "Cinema lens", "Streaks from bright lights and a slight curve at the edges."],
		[&"reflections", "Reflections", "Water and wet floors mirror the world. Off is faster."],
		[&"weather_detail", "Weather detail", "Bouncing sparks, embers, leaves, dust and splashes. Off is faster."],
		[&"blood", "Blood", "Off: a hit throws only dust."],
		[&"vsync", "Steady picture", "Off: quicker response, but the picture can tear."],
		[&"show_fps", "Show frames per second", "The speed counter, top right. Also F3."],
	]],
]
## How each slider moves and how its number reads. "percent" shows 0.8 as 80%.
const SLIDERS := {
	&"mouse_sensitivity": [0.1, "%.1f"],
	&"aim_sensitivity": [0.05, "percent"],
	&"fov": [1.0, "%d\u00b0"],
	&"recoil": [0.05, "percent"],
	&"view_bob": [0.05, "percent"],
	&"volume_master": [0.05, "percent"],
	&"volume_weapons": [0.05, "percent"],
	&"volume_world": [0.05, "percent"],
	&"volume_voices": [0.05, "percent"],
	&"volume_music": [0.05, "percent"],
	&"menu_music": [1.0, "tune"],
	&"volume_ui": [0.05, "percent"],
	&"render_scale": [0.01, "percent"],
}

## Per key: the function that copies the stored value back into its controls.
var _refresh := {}
var _close: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	offset_left = EDGE
	offset_right = EDGE + WIDTH
	offset_top = HudStyle.MARGIN - 6.0
	offset_bottom = -HudStyle.MARGIN + 6.0
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	add_child(column)
	column.add_child(_label("SETTINGS", &"Heading"))
	column.add_child(_label("Changes apply at once and are saved.", &"Hint"))
	column.add_child(HSeparator.new())
	column.add_child(_build_list())
	column.add_child(HSeparator.new())
	column.add_child(_build_footer())
	Settings.changed.connect(_on_setting)


func set_close_text(text: String) -> void:
	_close.text = text


func _build_list() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override(&"margin_right", 16)
	margin.add_theme_constant_override(&"margin_left", 6)
	margin.add_theme_constant_override(&"margin_top", 4)
	scroll.add_child(margin)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 15)
	margin.add_child(list)
	for section: Array in SECTIONS:
		list.add_child(_label(section[0], &"Section"))
		if section[0] == "PICTURE AND SPEED":
			list.add_child(_build_presets())
		for entry: Array in section[1]:
			if Settings.values.has(entry[0]):
				list.add_child(_build_setting(entry[0], entry[1], entry[2]))
	_add_unlisted(list)
	return scroll


## One button for all the picture switches at once.
func _build_presets() -> HBoxContainer:
	var row := HBoxContainer.new()
	for preset: String in SHARPNESS:
		var button := _button(preset.to_upper(), &"")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			Sfx.play(&"ui_select")
			apply_preset(preset))
		row.add_child(button)
	return row


static func apply_preset(preset: String) -> void:
	Settings.put(&"render_scale", SHARPNESS[preset])
	for key: StringName in FAST_OFF + BEST_ON:
		var on: bool = Settings.SWITCHES.get(key, false)
		if preset == "Fast":
			on = false
		elif preset == "Best":
			on = true
		Settings.put(key, on)


## A setting added to the game later still gets a control, under its own name.
func _add_unlisted(list: VBoxContainer) -> void:
	for key: StringName in Settings.values:
		if not _refresh.has(key):
			list.add_child(_build_setting(key, String(key).capitalize(), ""))


func _build_footer() -> HBoxContainer:
	var footer := HBoxContainer.new()
	var reset := _button("RESET ALL", &"")
	reset.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		Settings.reset())
	footer.add_child(reset)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(gap)
	_close = _button("CLOSE", &"")
	_close.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		closed.emit())
	footer.add_child(_close)
	return footer


func _build_setting(key: StringName, title: String, explanation: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 1)
	var top := HBoxContainer.new()
	box.add_child(top)
	var name_label := _label(title, &"")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	var reset := _button("", &"Quiet")
	reset.icon = preload("res://ui/icons/reset.svg")
	reset.tooltip_text = "Back to default"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		Settings.put(key, _default(key)))
	if Settings.RANGES.has(key):
		_add_slider(key, box, top, reset, explanation)
	else:
		_add_switch(key, box, top, reset, explanation)
	_refresh[key].call()
	return box


func _add_slider(key: StringName, box: VBoxContainer, top: HBoxContainer, reset: Button, explanation: String) -> void:
	var value := _label("", &"Value")
	top.add_child(value)
	top.add_child(reset)
	if not explanation.is_empty():
		box.add_child(_hint(explanation))
	var style: Array = SLIDERS.get(key, [0.01, "%.2f"])
	var slider := HSlider.new()
	slider.min_value = Settings.RANGES[key][1]
	slider.max_value = Settings.RANGES[key][2]
	slider.step = style[0]
	# The wheel scrolls the list; it must not change values by accident.
	slider.scrollable = false
	slider.custom_minimum_size.y = 18.0
	slider.mouse_entered.connect(slider.grab_focus)
	slider.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	slider.value_changed.connect(func(amount: float) -> void: Settings.put(key, amount))
	slider.drag_ended.connect(func(_changed: bool) -> void: Sfx.play(&"ui_move"))
	box.add_child(slider)
	_refresh[key] = func() -> void:
		var amount := Settings.num(key)
		slider.set_value_no_signal(amount)
		value.text = _reading(String(style[1]), amount)
		reset.disabled = is_equal_approx(amount, _default(key))


## A slider's number in words: a share as percent, a menu tune by its number or "Off".
func _reading(style: String, amount: float) -> String:
	match style:
		"percent":
			return "%d%%" % roundi(amount * 100.0)
		"tune":
			return "Off" if amount < 0.5 else "Tune %d" % roundi(amount)
	return style % amount


func _add_switch(key: StringName, box: VBoxContainer, top: HBoxContainer, reset: Button, explanation: String) -> void:
	var switch := CheckButton.new()
	switch.toggled.connect(func(pressed: bool) -> void:
		Sfx.play(&"ui_select")
		Settings.put(key, pressed))
	top.add_child(switch)
	top.add_child(reset)
	if not explanation.is_empty():
		box.add_child(_hint(explanation))
	_refresh[key] = func() -> void:
		switch.set_pressed_no_signal(Settings.on(key))
		reset.disabled = Settings.on(key) == _default(key)


func _default(key: StringName) -> Variant:
	return Settings.RANGES[key][0] if Settings.RANGES.has(key) else Settings.SWITCHES[key]


func _on_setting(key: StringName) -> void:
	if _refresh.has(key):
		_refresh[key].call()


func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	return label


func _hint(text: String) -> Label:
	var label := _label(text, &"Hint")
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(text: String, variation: StringName) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.mouse_entered.connect(Sfx.play.bind(&"ui_move"))
	return button
