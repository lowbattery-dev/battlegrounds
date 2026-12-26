extends Control
## The first screen: play a match, the firing range, the armoury, settings, quit. The full main menu with
## ranks comes later; new entries go in _build_main.

signal play(setup: MatchSetup)
signal range_wanted

enum Page { MAIN, SETUP, ARMOURY, SETTINGS }

const BACKDROP := preload("res://ui/backdrop.gdshader")
const GunView := preload("res://ui/gun_view.gd")
const Armoury := preload("res://ui/armoury.gd")
const TuningPanel := preload("res://ui/tuning_panel.gd")
const SetupRow := preload("res://ui/match/setup_row.gd")
const Puppet := preload("res://match/puppet.gd")
const LEFT := 62.0

var page: Page = Page.MAIN
var setup := MatchSetup.saved()

var _back := ShaderMaterial.new()
var _words := Control.new()
var _gun := GunView.new()
var _main := VBoxContainer.new()
var _setup := VBoxContainer.new()
var _rows: Array[SetupRow] = []
var _armoury := Armoury.new()
var _tuning: TuningPanel
var _holder: Player


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = preload("res://ui/menu_theme.gd").build()
	# Holds the chosen guns for the armoury; it is never seen.
	_holder = Puppet.make()
	_holder.visible = false
	add_child(_holder)
	var wall := ColorRect.new()
	_back.shader = BACKDROP
	_back.set_shader_parameter(&"spot", Vector2(0.7, 0.42))
	_back.set_shader_parameter(&"floor_at", 0.76)
	_back.set_shader_parameter(&"shadow", 1.0)
	wall.material = _back
	for part: Control in [wall, _words]:
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	_words.draw.connect(_draw_words)
	add_child(_gun)
	_build_main()
	_build_setup()
	_tuning = TuningPanel.new()
	_tuning.closed.connect(show_page.bind(Page.MAIN))
	add_child(_tuning)
	_tuning.set_close_text("BACK  (Esc)")
	_armoury.player = _holder
	_armoury.closed.connect(show_page.bind(Page.MAIN))
	_armoury.visible = false
	add_child(_armoury)
	resized.connect(_layout)
	_layout()
	_gun.show_gun(Loadout.primary())
	show_page(Page.MAIN)


func _build_main() -> void:
	_list(_main)
	_item(_main, "Play", show_page.bind(Page.SETUP))
	_item(_main, "Firing range", range_wanted.emit)
	_item(_main, "Armoury", show_page.bind(Page.ARMOURY))
	_item(_main, "Settings", show_page.bind(Page.SETTINGS))
	_item(_main, "Quit", func() -> void: get_tree().quit())


func _build_setup() -> void:
	_list(_setup)
	_row("Mode", func(_by: int) -> void: pass, func() -> String: return MatchSetup.MODES[setup.mode])
	_row("Map", func(by: int) -> void: setup.map = posmod(setup.map + by, MatchMaps.LIST.size()),
			func() -> String: return MatchMaps.LIST[setup.map].title)
	_row("Difficulty", func(by: int) -> void: setup.difficulty = posmod(setup.difficulty + by, MatchSetup.DIFFICULTIES.size()),
			func() -> String: return MatchSetup.DIFFICULTIES[setup.difficulty])
	_row("Team size", func(by: int) -> void: setup.team_size = posmod(setup.team_size - 1 + by, 6) + 1,
			func() -> String: return "%d v %d" % [setup.team_size, setup.team_size])
	_row("Length", func(by: int) -> void: setup.length = posmod(setup.length + by, MatchSetup.LENGTHS.size()),
			func() -> String: return MatchSetup.LENGTHS[setup.length])
	var space := Control.new()
	space.custom_minimum_size.y = 16.0
	_setup.add_child(space)
	_item(_setup, "Start match", func() -> void:
		setup.save()
		play.emit(setup.copy()))
	_item(_setup, "Back", show_page.bind(Page.MAIN))


func _list(list: VBoxContainer) -> void:
	list.add_theme_constant_override(&"separation", 3)
	add_child(list)


func _item(list: VBoxContainer, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label.to_upper()
	button.theme_type_variation = &"MenuItem"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.x = 300.0
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	button.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		action.call())
	list.add_child(button)
	return button


func _row(label: String, change: Callable, words: Callable) -> void:
	var row := SetupRow.new(label.to_upper())
	_setup.add_child(row)
	_rows.append(row)
	row.show_value(words.call())
	row.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	row.turned.connect(func(by: int) -> void:
		Sfx.play(&"ui_select")
		change.call(by)
		row.show_value(words.call())
		_words.queue_redraw())


func show_page(to: Page) -> void:
	page = to
	_main.visible = page == Page.MAIN
	_setup.visible = page == Page.SETUP
	_words.visible = page != Page.ARMOURY
	_gun.visible = page == Page.MAIN or page == Page.SETUP
	_tuning.visible = page == Page.SETTINGS
	_armoury.visible = page == Page.ARMOURY
	if page == Page.MAIN:
		_gun.show_gun(Loadout.primary())
		(_main.get_child(0) as Button).grab_focus()
	elif page == Page.SETUP:
		_rows[1].grab_focus()
	_words.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and page != Page.MAIN:
		Sfx.play(&"ui_select")
		show_page(Page.MAIN)
		get_viewport().set_input_as_handled()


func _layout() -> void:
	_back.set_shader_parameter(&"aspect", size.x / maxf(size.y, 1.0))
	_main.position = Vector2(LEFT - 18.0, 250.0)
	_setup.position = Vector2(LEFT - 18.0, 206.0)
	var from := 560.0
	_gun.position = Vector2(from, 170.0)
	_gun.size = Vector2(maxf(size.x - from - 40.0, 400.0), size.y - 330.0)
	_words.queue_redraw()


func _draw_words() -> void:
	HudStyle.text(_words, Vector2(LEFT, 118.0), "BATTLEGROUNDS", 72, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	_words.draw_rect(Rect2(LEFT, 136.0, 420.0, 2.0), Color(HudStyle.AMBER, 0.8))
	if page == Page.SETTINGS:
		return
	var right := size.x - LEFT
	var foot := size.y - 40.0
	if page == Page.MAIN:
		var carried := Loadout.primary()
		HudStyle.text(_words, Vector2(right, size.y - 110.0), "YOU CARRY", 12, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_RIGHT, Type.caps())
		HudStyle.text(_words, Vector2(right, size.y - 76.0), carried.display_name, 34, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, Type.sign())
		HudStyle.text(_words, Vector2(right, size.y - 52.0), "and the %s" % Loadout.secondary().display_name, 15, HudStyle.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		HudStyle.text(_words, Vector2(LEFT, foot), "Offline. You and your team against bots.", 14, Color(HudStyle.DIM, 0.8))
	else:
		var map: Dictionary = MatchMaps.LIST[setup.map]
		HudStyle.text(_words, Vector2(right, size.y - 110.0), "%d v %d  \u00b7  %s" % [setup.team_size, setup.team_size, MatchSetup.DIFFICULTIES[setup.difficulty].to_upper()], 12, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_RIGHT, Type.caps())
		HudStyle.text(_words, Vector2(right, size.y - 76.0), map.title, 34, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, Type.sign())
		HudStyle.text(_words, Vector2(right, size.y - 52.0), map.about, 15, HudStyle.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		HudStyle.text(_words, Vector2(LEFT, foot), "%s. First team there wins." % setup.length_words(), 14, Color(HudStyle.DIM, 0.9))
