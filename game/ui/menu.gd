extends Control
## The pause menu, the tuning panel and the armoury. F1 tunes and B changes guns while the
## game runs; Esc pauses it. All free the mouse, and give it back with no keys stuck down when they close.

signal opened(view: View)

enum View { CLOSED, TUNING, PAUSE, PAUSE_SETTINGS, ARMOURY, PAUSE_ARMOURY }

const TuningPanel := preload("res://ui/tuning_panel.gd")
const Armoury := preload("res://ui/armoury.gd")
const BUTTON_WIDTH := 280.0

var player: Player:
	set(value):
		player = value
		_armoury.player = value
var view := View.CLOSED

var _dim := ColorRect.new()
var _pause_list := VBoxContainer.new()
var _tuning: TuningPanel
var _armoury := Armoury.new()
var _was_frozen := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = preload("res://ui/menu_theme.gd").build()
	# Darkens the game and stops clicks reaching it while the pause list is up.
	_dim.color = Color(HudStyle.INK, 0.45)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_build_pause_list()
	_tuning = TuningPanel.new()
	_tuning.closed.connect(_back)
	add_child(_tuning)
	_armoury.closed.connect(_back)
	_armoury.visible = false
	add_child(_armoury)
	Settings.changed.connect(_on_setting)
	_show(View.CLOSED)


func _build_pause_list() -> void:
	_pause_list.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_pause_list.offset_left = 80.0
	_pause_list.offset_right = 80.0 + BUTTON_WIDTH
	_pause_list.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause_list.add_theme_constant_override(&"separation", 8)
	add_child(_pause_list)
	var title := Label.new()
	title.text = "PAUSED"
	title.theme_type_variation = &"Title"
	_pause_list.add_child(title)
	_add_button("Continue", close)
	_add_button("Armoury", func() -> void: _show(View.PAUSE_ARMOURY))
	_add_button("Settings", func() -> void: _show(View.PAUSE_SETTINGS))
	_add_button("Restart range", _restart)
	_add_button("Quit game", func() -> void: get_tree().quit())


func _add_button(label: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label.to_upper()
	button.theme_type_variation = &"MenuButtonLarge"
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_entered.connect(func() -> void: Sfx.play(&"ui_move"))
	button.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		action.call())
	_pause_list.add_child(button)


func press_escape() -> void:
	match view:
		View.CLOSED: pause()
		View.TUNING, View.PAUSE, View.ARMOURY: close()
		View.PAUSE_SETTINGS, View.PAUSE_ARMOURY: _show(View.PAUSE)


func press_tuning() -> void:
	match view:
		View.CLOSED: _open(View.TUNING)
		View.TUNING: close()
		View.PAUSE: _show(View.PAUSE_SETTINGS)
		View.PAUSE_SETTINGS: _show(View.PAUSE)


func press_armoury() -> void:
	match view:
		View.CLOSED: _open(View.ARMOURY)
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
	if view == View.PAUSE_SETTINGS or view == View.PAUSE_ARMOURY:
		_show(View.PAUSE)
	else:
		close()


func _show(to: View) -> void:
	view = to
	_dim.visible = view == View.PAUSE
	_pause_list.visible = view == View.PAUSE
	_tuning.visible = view == View.TUNING or view == View.PAUSE_SETTINGS
	_tuning.set_close_text("CLOSE  (F1)" if view == View.TUNING else "BACK  (Esc)")
	_armoury.visible = view == View.ARMOURY or view == View.PAUSE_ARMOURY
	opened.emit(view)


## Draws the armoury once behind the loading cover.
func rehearse(step: int) -> void:
	_armoury.rehearse(step)


func end_rehearsal() -> void:
	_armoury.end_rehearsal()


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
