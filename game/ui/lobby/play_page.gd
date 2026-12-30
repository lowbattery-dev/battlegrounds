extends Control
## The lobby, where Play leads: the match on the left with a large start button, the soldier in the
## middle (drawn by the stage behind), the chosen kit on the right and the five kits along the bottom.
## The fourth mode, "Story", puts the match and the kits away and leads to the page of the missions.

signal start_wanted
signal back_wanted
signal story_wanted
## Open the kit page, at this place of it ("" for its start).
signal kit_wanted(place: StringName)
signal kit_changed

const Card := preload("res://ui/lobby/card.gd")
const Cards := preload("res://ui/lobby/kit_cards.gd")
const KitTabs := preload("res://ui/lobby/kit_tabs.gd")
const Thumbs := preload("res://ui/gun_thumbs.gd")
const SetupRow := preload("res://ui/match/setup_row.gd")
const MapPlan := preload("res://ui/match/map_plan.gd")
const StoryPage := preload("res://ui/lobby/story_page.gd")
const EDGE := 44.0
const LEFT_WIDE := 292.0
const RIGHT_WIDE := 336.0
const TOP := 126.0
## Each mode in two lines, in the order of MatchSetup.MODES.
const RULES: Array = [
	["100 points a kill. You come back after three seconds.", "First side to the kill limit, or ahead on time."],
	["Carry the charge to A or B, or stop it. One life a round.", "Hold F to plant or defuse. Sides swap halfway."],
	["Stand in the zone with no enemy there: a point a second.", "It moves every minute; the next shows 10 s early."],
]
const STORY_RULES: Array = ["Dead Reckoning: five missions, told with voices.", "Your team and your guns come with each mission."]

var setup: MatchSetup
## The mode row stands on "Story".
var story: bool = false
## Where the player is in the story, shown on the right while "Story" is chosen.
var _next := 1
var _next_picture: Texture2D

var _plan := MapPlan.new()
var _rows: Array[SetupRow] = []
var _left := VBoxContainer.new()
var _right := VBoxContainer.new()
var _tabs := KitTabs.new()
var _thumbs := Thumbs.new()
var _start: Button
var _primary := Card.new(78.0)
var _secondary := Card.new(70.0)
var _knife := Card.new(52.0)
var _lethal := Card.new(52.0)
var _tactical := Card.new(52.0)
var _gadget := Card.new(52.0)
var _perks: Array[Card] = [Card.new(40.0), Card.new(40.0), Card.new(40.0)]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_thumbs)
	_thumbs.made.connect(func(_key: StringName) -> void: _show_kit())
	_build_match()
	_build_kit()
	add_child(_tabs)
	_plan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plan)
	_tabs.picked.connect(func() -> void:
		_show_kit()
		kit_changed.emit())
	resized.connect(_layout)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh())
	_layout()


func _build_match() -> void:
	_left.add_theme_constant_override(&"separation", 6)
	add_child(_left)
	_row("Mode", _turn_mode, func() -> String: return "Story" if story else MatchSetup.MODES[setup.mode])
	_row("Map", func(by: int) -> void: setup.map = MatchMaps.step(setup.map, by),
			func() -> String: return MatchMaps.LIST[setup.map].title)
	_row("Difficulty", func(by: int) -> void: setup.difficulty = posmod(setup.difficulty + by, MatchSetup.DIFFICULTIES.size()),
			func() -> String: return MatchSetup.DIFFICULTIES[setup.difficulty])
	_row("Team size", func(by: int) -> void: setup.team_size = posmod(setup.team_size - 1 + by, 6) + 1,
			func() -> String: return "%d v %d" % [setup.team_size, setup.team_size])
	_row("Length", func(by: int) -> void: setup.length = posmod(setup.length + by, MatchSetup.LENGTHS.size()),
			func() -> String: return MatchSetup.LENGTHS[setup.length])
	var space := Control.new()
	space.custom_minimum_size.y = 8.0
	_left.add_child(space)
	_start = _button("START", &"Take", func() -> void:
		if story:
			story_wanted.emit()
		else:
			start_wanted.emit())
	_start.custom_minimum_size.y = 58.0
	_button("BACK  (Esc)", &"Button", back_wanted.emit)


## The three match modes and then the story, round and round.
func _turn_mode(by: int) -> void:
	var count := MatchSetup.MODES.size() + 1
	var at := posmod((count - 1 if story else setup.mode) + by, count)
	story = at == count - 1
	if not story:
		setup.mode = at
	_show_story()


## With the story chosen there is no map, side or kit to set: only the way in.
func _show_story() -> void:
	for row in _rows.slice(1):
		row.visible = not story
	for part: Control in [_right, _tabs, _plan]:
		part.visible = not story
	_start.text = "OPEN THE STORY" if story else "START"
	if story:
		_next = Campaign.new().unlocked
		if not Campaign.new().built(_next):
			_next = 1
		_next_picture = StoryPage.picture_of(_next)
	queue_redraw()


## The mission the player would play next, as a picture with its name.
func _draw_next() -> void:
	var at := Vector2(size.x - EDGE - RIGHT_WIDE, 66.0)
	var tall := RIGHT_WIDE * 9.0 / 16.0
	draw_rect(Rect2(at - Vector2.ONE, Vector2(RIGHT_WIDE, tall) + Vector2.ONE * 2.0), Color(HudStyle.AMBER, 0.7))
	if _next_picture:
		draw_texture_rect(_next_picture, Rect2(at, Vector2(RIGHT_WIDE, tall)), false)
	var y := at.y + tall + 22.0
	HudStyle.text(self, Vector2(at.x, y), "NEXT: MISSION %d" % _next, 13, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	HudStyle.text(self, Vector2(at.x, y + 36.0), str(Campaign.LEVELS[_next - 1].title).to_upper(), 34, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	HudStyle.text(self, Vector2(at.x, y + 58.0), StoryPage.ABOUT[_next - 1].place, 14, HudStyle.DIM)


func _button(text: String, variation: StringName, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	button.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		action.call())
	_left.add_child(button)
	return button


func _row(label: String, change: Callable, words: Callable) -> void:
	var row := SetupRow.new(label.to_upper())
	_left.add_child(row)
	_rows.append(row)
	row.set_meta(&"words", words)
	row.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	row.turned.connect(func(by: int) -> void:
		Sfx.play(&"ui_select")
		change.call(by)
		row.show_value(words.call())
		queue_redraw()
		_plan.queue_redraw())


func _build_kit() -> void:
	_right.add_theme_constant_override(&"separation", 4)
	add_child(_right)
	var cards := {&"primary": _primary, &"secondary": _secondary, &"knife": _knife, &"lethal": _lethal,
			&"tactical": _tactical, &"gadget": _gadget}
	for place: StringName in cards:
		var card: Card = cards[place]
		card.pressed.connect(kit_wanted.emit.bind(place))
		_right.add_child(card)
	_knife.fixed = true
	for i in 3:
		var card := _perks[i]
		card.title_size = 18
		card.pressed.connect(kit_wanted.emit.bind(StringName("perk%d" % i)))
		_right.add_child(card)
	var change := Button.new()
	change.text = "CHANGE THIS KIT"
	change.theme_type_variation = &"Take"
	change.mouse_entered.connect(change.grab_focus)
	change.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	change.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		kit_wanted.emit(&""))
	_right.add_child(change)


func refresh() -> void:
	for row in _rows:
		row.show_value((row.get_meta(&"words") as Callable).call())
	_tabs.refresh()
	_show_kit()
	queue_redraw()
	_plan.setup = setup
	_plan.queue_redraw()


func take_focus() -> void:
	_start.grab_focus()


func _show_kit() -> void:
	var kit := Loadout.current()
	var guns: Array[WeaponData] = [kit.first(), kit.second()]
	_thumbs.want(guns)
	Cards.gun(_primary, "PRIMARY", guns[0])
	Cards.gun(_secondary, "SECONDARY", guns[1])
	Cards.knife(_knife)
	Cards.thing(_lethal, "GRENADE", kit.lethal, false)
	Cards.thing(_tactical, "TACTICAL", kit.tactical, false)
	Cards.thing(_gadget, "GADGET", kit.gadget, false)
	for i in 3:
		_perks[i].icon_tall = 24.0
		var about := Gear.about(kit.perks[i])
		_perks[i].say((about.get("title", "Nothing") as String).to_upper(), "", Gear.icon(kit.perks[i]))
	queue_redraw()


func _layout() -> void:
	_left.position = Vector2(EDGE, TOP)
	_left.size.x = LEFT_WIDE
	_right.position = Vector2(size.x - EDGE - RIGHT_WIDE, 66.0)
	_right.size.x = RIGHT_WIDE
	_tabs.size = Vector2(minf(size.x - 2.0 * EDGE, 880.0), 44.0)
	_tabs.position = Vector2((size.x - _tabs.size.x) * 0.5, size.y - 58.0)
	# Between the soldier and the kit, clear of both.
	_plan.position = Vector2(size.x - EDGE - RIGHT_WIDE - 214.0, size.y - 236.0)
	_plan.size = Vector2(196.0, 144.0)
	queue_redraw()


func _draw() -> void:
	var mode := setup.mode if setup else 0
	var heading: String = "STORY" if story else MatchSetup.MODES[mode].to_upper()
	HudStyle.text(self, Vector2(EDGE, 66.0), heading, 40, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	for i in 2:
		HudStyle.text(self, Vector2(EDGE, 90.0 + i * 18.0), STORY_RULES[i] if story else RULES[mode][i], 14, HudStyle.DIM)
	if story:
		_draw_next()
		return
	HudStyle.text(self, Vector2(size.x - EDGE, 52.0), "YOUR KIT:  %s" % Loadout.current().title.to_upper(), 20, HudStyle.WHITE,
			HORIZONTAL_ALIGNMENT_RIGHT, Type.sign())
	if setup:
		var map: Dictionary = MatchMaps.LIST[setup.map]
		HudStyle.text(self, Vector2(EDGE, size.y - 90.0), "%s. %s." % [map.title, map.about], 14, HudStyle.DIM)
		HudStyle.text(self, Vector2(EDGE, size.y - 70.0), setup.goal_words(), 14, HudStyle.DIM)
