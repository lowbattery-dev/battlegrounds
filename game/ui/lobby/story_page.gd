extends Control
## The page "Story": the five missions of Dead Reckoning as cards over the chosen one's picture, with
## Continue or Start, Start again, the difficulty, and a switch that opens every mission that is built.

signal start_wanted(number: int, resume: bool)
signal back_wanted

const StoryCard := preload("res://ui/lobby/story_card.gd")
const SetupRow := preload("res://ui/match/setup_row.gd")
const LEFT := 40.0
const GAP := 14.0
const CARD_TOP := 162.0
const CARD_TALL := 368.0
## Where and when each mission is, and the line that sells it.
const ABOUT: Array[Dictionary] = [
	{"place": "Tessaly harbour  ·  05:40", "line": "Land at low water and free the woman who keeps the harbour lamps."},
	{"place": "Rail depot  ·  11:50", "line": "Corvane's diesel leaves at one. Two tank cars have to burn first."},
	{"place": "The ridge  ·  17:00", "line": "Hold the signal station until dark, with snow on the way."},
	{"place": "Research gardens  ·  05:30", "line": "Thick fog over the glasshouses, and Corvane keeps good records."},
	{"place": "The breakwater  ·  00:40", "line": "A full storm, and a ferry with 214 aboard steering by a lie."},
]
## A story crew's own picture of its mission, else a view of the map.
const PICTURES: Array[String] = ["res://art/story/cards/level%d.jpg", "res://art/story/cards/level%d_view.jpg"]

## Where the game is kept; tests point it elsewhere.
var save_path := "user://story.cfg"
var campaign: Campaign
var chosen: int = 1

var _cards: Array[StoryCard] = []
var _back_picture := TextureRect.new()
var _veil := Control.new()
var _words := Control.new()
var _row := HBoxContainer.new()
var _go: Button
var _again: Button
var _difficulty := SetupRow.new("DIFFICULTY")
var _all := CheckButton.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_back_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_back_picture.self_modulate = Color(0.34, 0.36, 0.4)
	for part: Control in [_back_picture, _veil, _words]:
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	_veil.draw.connect(_draw_veil)
	_words.draw.connect(_draw_words)
	for i in Campaign.LEVELS.size():
		_build_card(i + 1)
	_build_row()
	_all.text = "Play any mission"
	_all.mouse_entered.connect(_all.grab_focus)
	_all.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	_all.toggled.connect(func(on: bool) -> void:
		if on != campaign.open_all:
			Sfx.play(&"ui_select")
			campaign.open_all = on
			campaign.save()
			refresh())
	add_child(_all)
	resized.connect(_layout)
	_layout()


func _build_card(number: int) -> void:
	var card := StoryCard.new()
	card.number = number
	card.title = Campaign.LEVELS[number - 1].title
	card.place = ABOUT[number - 1].place
	card.line = ABOUT[number - 1].line
	card.picture = picture_of(number)
	card.focus_entered.connect(func() -> void:
		Sfx.play(&"ui_move")
		_choose(number))
	card.pressed.connect(_play.bind(number, true))
	card.play_wanted.connect(_play.bind(number, true))
	add_child(card)
	_cards.append(card)


static func picture_of(number: int) -> Texture2D:
	for path in PICTURES:
		if ResourceLoader.exists(path % number):
			return load(path % number)
	return null


func _build_row() -> void:
	_row.add_theme_constant_override(&"separation", 14)
	add_child(_row)
	_go = _button("START", &"Take", 270.0, func() -> void: _play(chosen, true))
	_again = _button("START AGAIN", &"Button", 150.0, func() -> void: _play(chosen, false))
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(space)
	_difficulty.custom_minimum_size.x = 232.0
	_difficulty.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	_difficulty.turned.connect(func(by: int) -> void:
		Sfx.play(&"ui_select")
		campaign.difficulty = posmod(campaign.difficulty + by, MatchSetup.DIFFICULTIES.size())
		campaign.save()
		_difficulty.show_value(MatchSetup.DIFFICULTIES[campaign.difficulty]))
	_row.add_child(_difficulty)
	var back := _button("BACK  (Esc)", &"Button", 150.0, back_wanted.emit)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _button(text: String, variation: StringName, wide: float, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = Vector2(wide, 54.0 if variation == &"Take" else 40.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	button.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		action.call())
	_row.add_child(button)
	return button


## Read the save afresh and put every card right. Picks the mission the player is on.
func open() -> void:
	campaign = Campaign.new(save_path)
	chosen = 1
	for i in Campaign.LEVELS.size():
		if campaign.ready_to_play(i + 1) and i + 1 <= campaign.unlocked:
			chosen = i + 1
	refresh()
	_cards[chosen - 1].grab_focus()


func refresh() -> void:
	for card in _cards:
		_show_card(card)
	_all.set_pressed_no_signal(campaign.open_all)
	_difficulty.show_value(MatchSetup.DIFFICULTIES[campaign.difficulty])
	_choose(chosen)


func _show_card(card: StoryCard) -> void:
	var number := card.number
	card.missing = not campaign.built(number)
	card.open = campaign.ready_to_play(number)
	card.status_colour = HudStyle.DIM
	if card.missing:
		card.status = "IN THE MAKING"
	elif campaign.checkpoints.has(number):
		card.status = "CHECKPOINT SAVED"
		card.status_colour = HudStyle.AMBER
	elif campaign.done.has(number):
		var won: Dictionary = campaign.done[number]
		card.status = "DONE  ·  %d:%02d" % [int(won.seconds) / 60, int(won.seconds) % 60]
		card.status_colour = HudStyle.GAIN
	elif card.open:
		card.status = "READY"
		card.status_colour = HudStyle.WHITE
	else:
		card.status = "WIN MISSION %d FIRST" % (number - 1)
	card.queue_redraw()


func _choose(number: int) -> void:
	chosen = number
	var open_now := campaign.ready_to_play(number)
	var resume := campaign.checkpoints.has(number)
	for card in _cards:
		card.chosen = card.number == number
	_back_picture.texture = _cards[number - 1].picture
	_wire_keys(open_now)
	_go.disabled = not open_now
	_go.focus_mode = Control.FOCUS_ALL if open_now else Control.FOCUS_NONE
	_again.visible = open_now and resume
	if open_now:
		_go.text = "%s MISSION %d" % ["CONTINUE" if resume else "START", number]
	else:
		_go.text = "IN THE MAKING" if not campaign.built(number) else "WIN MISSION %d FIRST" % (number - 1)


## The arrows go along the cards, down to the buttons and back up to the chosen card.
func _wire_keys(open_now: bool) -> void:
	var under: Control = _go if open_now else _difficulty
	for i in _cards.size():
		var card := _cards[i]
		card.focus_neighbor_left = card.get_path_to(_cards[maxi(i - 1, 0)])
		card.focus_neighbor_right = card.get_path_to(_cards[mini(i + 1, _cards.size() - 1)])
		card.focus_neighbor_bottom = card.get_path_to(under)
	for part: Node in _row.get_children():
		if part is Button:
			(part as Button).focus_neighbor_top = part.get_path_to(_cards[chosen - 1])


func _play(number: int, resume: bool) -> void:
	if not campaign.ready_to_play(number):
		return
	Sfx.play(&"ui_select")
	start_wanted.emit(number, resume and campaign.checkpoints.has(number))


func _layout() -> void:
	var wide := (size.x - LEFT * 2.0 - GAP * (_cards.size() - 1)) / _cards.size()
	for i in _cards.size():
		_cards[i].position = Vector2(LEFT + i * (wide + GAP), CARD_TOP)
		_cards[i].size = Vector2(wide, CARD_TALL)
	_row.position = Vector2(LEFT, CARD_TOP + CARD_TALL + 22.0)
	_row.size = Vector2(size.x - LEFT * 2.0, 58.0)
	_all.position = Vector2(LEFT - 4.0, CARD_TOP + CARD_TALL + 96.0)
	_veil.queue_redraw()
	_words.queue_redraw()


## Darker at the top and bottom, where the words are.
func _draw_veil() -> void:
	var dark := Color(HudStyle.INK, 0.86)
	var clear := Color(HudStyle.INK, 0.12)
	for band: Array in [[0.0, size.y * 0.34, dark, clear], [size.y * 0.34, size.y * 0.66, clear, clear], [size.y * 0.66, size.y, clear, dark]]:
		_veil.draw_polygon(PackedVector2Array([Vector2(0, band[0]), Vector2(size.x, band[0]), Vector2(size.x, band[1]), Vector2(0, band[1])]),
				PackedColorArray([band[2], band[2], band[3], band[3]]))


func _draw_words() -> void:
	HudStyle.text(_words, Vector2(LEFT, 52.0), "STORY", 14, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	HudStyle.text(_words, Vector2(LEFT, 108.0), "DEAD RECKONING", 58, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	_words.draw_rect(Rect2(LEFT, 122.0, 420.0, 2.0), Color(HudStyle.AMBER, 0.8))
	HudStyle.text(_words, Vector2(LEFT, 146.0), "Tessaly Reach, 1994. The ships' positions are being faked. Your team takes the signal back.", 15, HudStyle.DIM)
	HudStyle.text(_words, Vector2(size.x - LEFT, size.y - 22.0), "Enter  play      Arrows  choose      Esc  back", 13, Color(HudStyle.DIM, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
