extends Control
## The page for rewards: the ten of them with their picture, the kills each needs and one line. Three are
## picked; picking a fourth takes the place of the one chosen longest ago.

signal closed

const Card := preload("res://ui/lobby/card.gd")
const EDGE := 44.0
const WIDE := 560.0
const TALL := 92.0

var _cards: Array[Card] = []
var _back: Button
var _grid := GridContainer.new()
var _face := Control.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)
	_grid.columns = 2
	_grid.add_theme_constant_override(&"h_separation", 10)
	_grid.add_theme_constant_override(&"v_separation", 6)
	add_child(_grid)
	for i in StreakList.IDS.size():
		var id := StreakList.IDS[i]
		var card := Card.new(TALL)
		card.custom_minimum_size.x = WIDE
		card.title_size = 21
		card.icon_tall = 40.0
		card.pressed.connect(_pick.bind(id))
		_cards.append(card)
		_grid.add_child(card)
	_back = Button.new()
	_back.text = "BACK  (Esc)"
	_back.theme_type_variation = &"Button"
	_back.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		closed.emit())
	add_child(_back)
	resized.connect(_layout)
	_layout()


func open(_slot: int = 0) -> void:
	_refresh()
	_layout()
	var first := Loadout.current().streaks
	_cards[maxi(StreakList.IDS.find(first[0]), 0) if not first.is_empty() else 0].grab_focus()


## Esc goes back to the kit.
func back() -> void:
	closed.emit()


func _pick(id: StringName) -> void:
	var picks := Loadout.current().streaks
	if picks.has(id):
		picks.erase(id)
	else:
		picks.append(id)
		while picks.size() > StreakList.PICKS:
			picks.pop_front()
	Loadout.save()
	_refresh()


func _refresh() -> void:
	var picks := Loadout.current().streaks
	for i in _cards.size():
		var id := StreakList.IDS[i]
		var about: Dictionary = StreakList.ABOUT[id]
		var slot := picks.find(id)
		var card := _cards[i]
		card.picked = slot >= 0
		card.tag = "%d KILLS" % about.kills + ("     PICKED  \u00b7  KEY %s" % InputSetup.key_name(StreakCall.KEYS[slot]) if slot >= 0 else "")
		card.say((about.title as String).to_upper(), about.line, StreakList.icon(id))
	_face.queue_redraw()


func _layout() -> void:
	_grid.position = Vector2((size.x - WIDE * 2.0 - 10.0) * 0.5, 112.0)
	_back.position = Vector2(size.x - EDGE - 130.0, size.y - 50.0)
	_back.size = Vector2(130.0, 34.0)
	_face.queue_redraw()


func _draw_face() -> void:
	_face.draw_rect(Rect2(Vector2.ZERO, size), Color(0.028, 0.033, 0.04, 0.95))
	HudStyle.text(_face, Vector2(EDGE, 52.0), "KILLSTREAKS", 30, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	var count := Loadout.current().streaks.size()
	HudStyle.text(_face, Vector2(EDGE, 82.0), "Kills in one life earn them. Pick three.   %d of %d picked." % [count, StreakList.PICKS], 15,
			HudStyle.AMBER if count < StreakList.PICKS else HudStyle.DIM)
