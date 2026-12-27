extends Control
## The pause menu, the tuning panel and the kit page. F1 tunes and B changes kit while the
## game runs; Esc pauses it. All free the mouse, and give it back with no keys stuck down when they close.

signal opened(view: View)

enum View { CLOSED, TUNING, PAUSE, PAUSE_SETTINGS, ARMOURY, PAUSE_ARMOURY, PAUSE_CONTROLS }

const TuningPanel := preload("res://ui/tuning_panel.gd")
const KitPage := preload("res://ui/lobby/kit_page.gd")
const ControlsPage := preload("res://ui/controls_page.gd")
const BACK := preload("res://ui/menu_back.gdshader")
const BUTTON_WIDTH := 300.0
## Seconds a pause screen takes to settle in.
const ARRIVE := 0.16

var player: Player
## Puts a kit changed on the kit page into the player's hands; a match says for itself when.
var take_kit: Callable = _take_kit_now
var view := View.CLOSED

var _dim := ColorRect.new()
var _back_material := ShaderMaterial.new()
var _pause_list := VBoxContainer.new()
var _first: Button
var _controls := ControlsPage.new()
## No tick for the focus the menu takes by itself.
var _quiet := false
var _tuning: TuningPanel
var _kits := KitPage.new()
## The chosen kit as it was when the kit page opened.
var _kit_was := {}
var _was_frozen := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = preload("res://ui/menu_theme.gd").build()
	# Softens the game behind the pause screens and stops clicks reaching it.
	_back_material.shader = BACK
	_dim.material = _back_material
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_build_pause_list()
	_tuning = TuningPanel.new()
	_tuning.closed.connect(_back)
	add_child(_tuning)
	_kits.closed.connect(_back)
	_kits.visible = false
	add_child(_kits)
	_controls.closed.connect(_back)
	add_child(_controls)
	Settings.changed.connect(_on_setting)
	_show(View.CLOSED)


func _build_pause_list() -> void:
	_pause_list.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_pause_list.offset_left = 62.0
	_pause_list.offset_right = 62.0 + BUTTON_WIDTH
	_pause_list.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause_list.add_theme_constant_override(&"separation", 3)
	add_child(_pause_list)
	_pause_list.add_child(_indented("FIRING RANGE", &"Section"))
	_pause_list.add_child(_indented("PAUSED", &"Title"))
	var space := Control.new()
	space.custom_minimum_size.y = 18.0
	_pause_list.add_child(space)
	_first = _add_button("Resume", close)
	_add_button("Change kit", func() -> void: _show(View.PAUSE_ARMOURY))
	_add_button("Settings", func() -> void: _show(View.PAUSE_SETTINGS))
	_add_button("Controls", func() -> void: _show(View.PAUSE_CONTROLS))
	_add_button("Restart range", _restart)
	_add_button("Quit game", func() -> void: get_tree().quit())


## A heading that lines up with the words inside the buttons under it.
func _indented(text: String, variation: StringName) -> Control:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override(&"margin_left", 18)
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	margin.add_child(label)
	return margin


func _add_button(label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label.to_upper()
	button.theme_type_variation = &"MenuItem"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(func() -> void:
		if not _quiet:
			Sfx.play(&"ui_move"))
	button.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		action.call())
	_pause_list.add_child(button)
	return button


func press_escape() -> void:
	match view:
		View.CLOSED: pause()
		View.TUNING, View.PAUSE, View.ARMOURY: close()
		View.PAUSE_SETTINGS, View.PAUSE_ARMOURY, View.PAUSE_CONTROLS: _show(View.PAUSE)


func press_tuning() -> void:
	match view:
		View.CLOSED: _open(View.TUNING)
		View.TUNING: close()
		View.PAUSE: _show(View.PAUSE_SETTINGS)
		View.PAUSE_SETTINGS: _show(View.PAUSE)


func press_armoury() -> void:
	match view:
		View.CLOSED:
			# Everything waits while the kit is picked.
			_open(View.ARMOURY)
			get_tree().paused = true
		View.TUNING: _show(View.ARMOURY)
		View.ARMOURY: close()
		View.PAUSE: _show(View.PAUSE_ARMOURY)
		View.PAUSE_ARMOURY: _show(View.PAUSE)


func pause() -> void:
	if view == View.CLOSED:
		_open(View.PAUSE)
	elif view == View.TUNING:
		_show(View.PAUSE)
	elif view == View.ARMOURY:
		_show(View.PAUSE_ARMOURY)
	get_tree().paused = true


func close() -> void:
	if view == View.CLOSED:
		return
	get_tree().paused = false
	if is_instance_valid(player):
		player.frozen = _was_frozen
	_release_keys()
	# Test runs never grab the real mouse.
	if not Settings.read_only:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_show(View.CLOSED)


func _open(to: View) -> void:
	if is_instance_valid(player):
		_was_frozen = player.frozen
		player.frozen = true
	_release_keys()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show(to)


## A panel's close button: back to where it was opened from.
func _back() -> void:
	if view in [View.PAUSE_SETTINGS, View.PAUSE_ARMOURY, View.PAUSE_CONTROLS]:
		_show(View.PAUSE)
	else:
		close()


func _show(to: View) -> void:
	var from := view
	view = to
	_dim.visible = view in [View.PAUSE, View.TUNING, View.PAUSE_SETTINGS, View.PAUSE_CONTROLS]
	# Settings tried over the running game must not blur it.
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE if view == View.TUNING else Control.MOUSE_FILTER_STOP
	_back_material.set_shader_parameter(&"softness", 0.0 if view == View.TUNING else 1.0)
	_back_material.set_shader_parameter(&"reach", 0.55 if view == View.PAUSE else (0.95 if view == View.PAUSE_CONTROLS else 0.4))
	_pause_list.visible = view == View.PAUSE
	_controls.visible = view == View.PAUSE_CONTROLS
	_tuning.visible = view == View.TUNING or view == View.PAUSE_SETTINGS
	_tuning.set_close_text("CLOSE  (F1)" if view == View.TUNING else "BACK  (Esc)")
	var on_kits := view in [View.ARMOURY, View.PAUSE_ARMOURY]
	var was_on_kits := from in [View.ARMOURY, View.PAUSE_ARMOURY]
	_kits.visible = on_kits
	if on_kits and not was_on_kits:
		_kit_was = Loadout.kit().store()
		_kits.open()
	if view == View.PAUSE:
		_quiet = true
		_first.grab_focus()
		_quiet = false
		_arrive(_pause_list, from == View.CLOSED)
	elif view == View.PAUSE_CONTROLS:
		_controls.grab()
	opened.emit(view)
	if was_on_kits and not on_kits and Loadout.kit().store() != _kit_was:
		take_kit.call()


## The list slides the last little way into place.
func _arrive(what: Control, fresh: bool) -> void:
	if not fresh:
		return
	what.modulate.a = 0.0
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(what, ^"modulate:a", 1.0, ARRIVE)


## On the range a new kit is in the hands at once, with no end of ammunition.
func _take_kit_now() -> void:
	if not is_instance_valid(player):
		return
	player.equip(Loadout.kit())
	for gun in player.weapons:
		gun.infinite_reserve = true


## What the kit page says about when a change takes effect.
func kit_note(words: String) -> void:
	_kits.note = words


## Draws the kit page once behind the loading cover.
func rehearse(step: int) -> void:
	_kits.rehearse(step)


func end_rehearsal() -> void:
	_kits.end_rehearsal()


func _release_keys() -> void:
	for action in InputMap.get_actions():
		if not action.begins_with("ui_"):
			Input.action_release(action)


func _restart() -> void:
	close()
	Fx.clear()
	get_tree().reload_current_scene()


## A paused player does not move its camera, so apply a new field of view for it.
func _on_setting(key: StringName) -> void:
	if key == &"fov" and get_tree().paused and is_instance_valid(player):
		var zoom := lerpf(1.0, player.current_zoom(), smoothstep(0.0, 1.0, player.aim))
		player.camera.fov = Player.vertical_fov(Settings.num(&"fov")) * zoom
