extends HBoxContainer
## The player's five kits side by side: one click, or its number key, chooses it.

signal picked

const Card := preload("res://ui/lobby/card.gd")

var _cards: Array[Card] = []


func _ready() -> void:
	add_theme_constant_override(&"separation", 6)
	for i in Loadout.COUNT:
		var card := Card.new(44.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.title_size = 19
		card.pressed.connect(choose.bind(i))
		_cards.append(card)
		add_child(card)
	refresh()


func choose(index: int) -> void:
	if index == Loadout.chosen():
		return
	Loadout.select(index)
	refresh()
	picked.emit()


func refresh() -> void:
	for i in _cards.size():
		_cards[i].picked = i == Loadout.chosen()
		_cards[i].say("%d   %s" % [i + 1, Loadout.kits()[i].title.to_upper()])


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not is_visible_in_tree():
		return
	var number := key.physical_keycode - KEY_1
	if number >= 0 and number < _cards.size():
		Sfx.play(&"ui_select")
		choose(number)
		get_viewport().set_input_as_handled()
