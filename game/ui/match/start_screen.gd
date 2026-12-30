extends Control
## The first screen: play a match (which leads to the lobby), the story, the firing range, the kits, settings, quit.
## The soldier with the chosen gun stands in the studio behind. The full main menu with ranks comes later;
## new entries go in _build_main.

signal play(setup: MatchSetup)
signal range_wanted
signal story_wanted(number: int, resume: bool)

enum Page { MAIN, SETUP, KITS, SETTINGS, STORY }

const Stage := preload("res://ui/lobby/stage.gd")
const PlayPage := preload("res://ui/lobby/play_page.gd")
const KitPage := preload("res://ui/lobby/kit_page.gd")
const TuningPanel := preload("res://ui/tuning_panel.gd")
const StoryPage := preload("res://ui/lobby/story_page.gd")
const LEFT := 62.0

var page: Page = Page.MAIN
var setup := MatchSetup.saved()

var _stage := Stage.new()
var _words := Control.new()
var _main := VBoxContainer.new()
var _lobby := PlayPage.new()
var _kits := KitPage.new()
var _story := StoryPage.new()
var _tuning: TuningPanel
## Where Back from the kit page and the story page leads.
var _kits_from: Page = Page.MAIN
var _story_from: Page = Page.MAIN


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = preload("res://ui/menu_theme.gd").build()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	# The boathouse is heard as long as the menus are up.
	add_child(LobbySound.new())
	_words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.draw.connect(_draw_words)
	add_child(_words)
	_build_main()
	_lobby.setup = setup
	_lobby.visible = false
	add_child(_lobby)
	_lobby.start_wanted.connect(func() -> void:
		setup.save()
		play.emit(setup.copy()))
	_lobby.back_wanted.connect(show_page.bind(Page.MAIN))
	_lobby.kit_wanted.connect(open_kits)
	_lobby.kit_changed.connect(_show_soldier)
	_lobby.story_wanted.connect(open_story)
	_story.visible = false
	add_child(_story)
	_story.back_wanted.connect(func() -> void: show_page(_story_from))
	_story.start_wanted.connect(func(number: int, resume: bool) -> void: story_wanted.emit(number, resume))
	_tuning = TuningPanel.new()
	_tuning.closed.connect(show_page.bind(Page.MAIN))
	add_child(_tuning)
	_tuning.set_close_text("BACK  (Esc)")
	_kits.visible = false
	_kits.closed.connect(func() -> void: show_page(_kits_from))
	add_child(_kits)
	resized.connect(_layout)
	_layout()
	show_page(Page.MAIN)


func _build_main() -> void:
	_main.add_theme_constant_override(&"separation", 3)
	add_child(_main)
	_item("Play", show_page.bind(Page.SETUP))
	_item("Story", open_story)
	_item("Firing range", range_wanted.emit)
	_item("Kits and guns", open_kits.bind(&""))
	_item("Settings", show_page.bind(Page.SETTINGS))
	_item("Quit", func() -> void: get_tree().quit())


func _item(label: String, action: Callable) -> void:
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
	_main.add_child(button)


func open_kits(place: StringName) -> void:
	_kits_from = Page.SETUP if page == Page.SETUP else Page.MAIN
	show_page(Page.KITS)
	_kits.open(place)


func open_story() -> void:
	_story_from = Page.SETUP if page == Page.SETUP else Page.MAIN
	show_page(Page.STORY)
	_story.open()


func show_page(to: Page) -> void:
	page = to
	_main.visible = page == Page.MAIN
	_lobby.visible = page == Page.SETUP
	_words.visible = page == Page.MAIN or page == Page.SETTINGS
	# The story page brings its own picture, so the studio behind it rests.
	_stage.visible = page != Page.KITS and page != Page.STORY
	_tuning.visible = page == Page.SETTINGS
	_kits.visible = page == Page.KITS
	_story.visible = page == Page.STORY
	if page != Page.KITS and page != Page.STORY:
		_show_soldier()
	if page == Page.MAIN:
		(_main.get_child(0) as Button).grab_focus()
	elif page == Page.SETUP:
		_lobby.take_focus()
	_words.queue_redraw()


## The soldier with the chosen gun, where each page has room for him.
func _show_soldier() -> void:
	# Off the middle on the pages with words down one side.
	var shift := {Page.MAIN: 0.17, Page.SETUP: -0.015, Page.SETTINGS: 0.2}.get(page, 0.0) as float
	_stage.pool(Vector2(0.5 + shift, 0.4))
	_stage.show_soldier(Loadout.primary(), shift)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and page != Page.MAIN and page != Page.KITS:
		Sfx.play(&"ui_select")
		show_page(_story_from if page == Page.STORY else Page.MAIN)
		get_viewport().set_input_as_handled()


func _layout() -> void:
	_main.position = Vector2(LEFT - 18.0, 250.0)
	_words.queue_redraw()


func _draw_words() -> void:
	HudStyle.text(_words, Vector2(LEFT, 118.0), "BATTLEGROUNDS", 72, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	_words.draw_rect(Rect2(LEFT, 136.0, 420.0, 2.0), Color(HudStyle.AMBER, 0.8))
	if page == Page.SETTINGS:
		return
	var right := size.x - LEFT
	var kit := Loadout.current()
	HudStyle.text(_words, Vector2(right, size.y - 110.0), "YOUR KIT:  %s" % kit.title.to_upper(), 13, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_RIGHT, Type.caps())
	HudStyle.text(_words, Vector2(right, size.y - 76.0), kit.first().display_name, 34, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, Type.sign())
	HudStyle.text(_words, Vector2(right, size.y - 52.0), "%s and the knife" % kit.second().display_name, 15, HudStyle.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	HudStyle.text(_words, Vector2(LEFT, size.y - 40.0), "Offline. You and your team against bots.", 14, Color(HudStyle.DIM, 0.8))
