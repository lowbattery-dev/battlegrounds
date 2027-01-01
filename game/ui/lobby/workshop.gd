extends Control
## The workshop: one gun large under the studio's lamps, its places marked by small dots with thin lines
## to their names. Choosing a place glides the camera there and turns the gun so the part is well seen;
## moving over a part puts it on at once and the bars show what changes; a click keeps it.

signal closed

const Stage := preload("res://ui/lobby/stage.gd")
const Card := preload("res://ui/lobby/card.gd")
const Cards := preload("res://ui/lobby/kit_cards.gd")
const Places := preload("res://ui/lobby/places.gd")
const Figures := preload("res://ui/lobby/figures.gd")
const SightView := preload("res://ui/lobby/sight_view.gd")
const Thumbs := preload("res://ui/gun_thumbs.gd")
const EDGE := 40.0
const LEFT_WIDE := 236.0
const RIGHT_WIDE := 316.0
const TOP := 92.0
const FIGURES_TALL := 252.0
## For each place: the turn of the gun from side on, its tilt, and how far off the camera stands, for a
## gun of a rifle's length.
const VIEWS := {&"sight": [0.62, 0.2, 0.6], &"muzzle": [-0.5, 0.1, 0.55], &"barrel": [-0.3, 0.08, 0.72],
	&"under": [0.25, -0.24, 0.66], &"side": [0.3, 0.06, 0.6], &"magazine": [0.34, -0.04, 0.62],
	&"stock": [0.7, 0.14, 0.7], &"trigger": [0.4, 0.04, 0.5]}
## Names of places that hang below the gun in the overview; the rest stand above it.
const BELOW: Array[StringName] = [&"under", &"magazine", &"side", &"trigger"]

var slot: int = 0

var _gun: WeaponData
var _place: StringName = &""
## The part under the mouse or the keys, being tried on.
var _trying: Array[StringName] = []
var _stage := Stage.new()
var _over := Control.new()
var _left := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _figures := Figures.new()
var _sight := SightView.new()
var _thumbs := Thumbs.new()
var _look: Button
var _done: Button
var _place_cards := {}
var _part_cards: Array[Card] = []
var _dragging := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	add_child(_over)
	add_child(_thumbs)
	_thumbs.made.connect(func(_key: StringName) -> void: _show_pictures())
	_left.add_theme_constant_override(&"separation", 3)
	add_child(_left)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 3)
	_scroll.add_child(_list)
	add_child(_figures)
	_look = _button("LOOK THROUGH THE SIGHT", look_through)
	_done = _button("DONE  (Esc)", func() -> void: closed.emit())
	_sight.visible = false
	add_child(_sight)
	resized.connect(_layout)
	_layout()


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"Button"
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	button.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		action.call())
	add_child(button)
	return button


# ---------------------------------------------------------------- opening and going back

## Work on the primary (0) or secondary (1) gun of the chosen kit.
func open(for_slot: int) -> void:
	slot = for_slot
	_sight.visible = false
	_sight.shut()
	_place = &""
	_gun = _fitted()
	_trying = _gun.fitted.duplicate()
	_stage.show_gun(_gun)
	_build_places()
	_fill_parts()
	_layout()
	_view_place()
	_refresh()
	# The keys start at the first place; the camera stays on the whole gun until a place is chosen.
	if not _place_cards.is_empty():
		(_place_cards.values()[0] as Card).grab_focus()
		_pick_place(&"")


## One step back: out of the sight, out of the parts, out of the workshop.
func back() -> void:
	if _sight.visible:
		_sight.visible = false
		_sight.shut()
		_look.grab_focus()
	elif get_viewport().gui_get_focus_owner() in _part_cards:
		(_place_cards[_place] as Card).grab_focus()
	elif _place != &"":
		var was := _place
		_pick_place(&"")
		(_place_cards[was] as Card).grab_focus()
		_pick_place(&"")
	else:
		closed.emit()


func look_through() -> void:
	_sight.visible = true
	_sight.open(_gun)


func _fitted() -> WeaponData:
	var kit := Loadout.current()
	return kit.second() if slot == 1 else kit.first()


# ---------------------------------------------------------------- places and parts

func _build_places() -> void:
	for card: Card in _place_cards.values():
		_left.remove_child(card)
		card.queue_free()
	_place_cards.clear()
	for place in Places.of(_bare()):
		var card := Card.new(50.0)
		card.title_size = 18
		card.looked_at.connect(_pick_place.bind(place))
		card.pressed.connect(func() -> void:
			_pick_place(place)
			_to_parts())
		_place_cards[place] = card
		_left.add_child(card)


func _bare() -> WeaponData:
	return Arsenal.data(_gun.id)


func _pick_place(place: StringName) -> void:
	if place == _place:
		return
	_place = place
	_try(_gun.fitted)
	_fill_parts()
	_view_place()
	_refresh()


## The camera to where this place is seen well, or back to the whole gun.
func _view_place() -> void:
	var shift := Vector2(-0.035, 0.035)
	if _place == &"":
		# A little lower than the close looks, or the picture would end below the front edge of the bench.
		_stage.look_whole((size.x - LEFT_WIDE - RIGHT_WIDE - 190.0) / maxf(size.x, 1.0), Vector2(shift.x, -0.058), false)
		return
	var view: Array = VIEWS.get(_place, VIEWS[&"trigger"])
	var point := Places.point(_bare(), _place)
	var long := Viewmodel.model_for(_bare()).parts[&"body"].get_aabb().size.z
	var turn: float = view[0]
	# What sits on the left of the gun is looked at from its left.
	var from := Stage.SIDE + turn
	if point.x < -0.015:
		from = Stage.SIDE + PI - turn
	_stage.look_at_part(point, from, view[1], view[2] * clampf(long / 0.8, 0.62, 1.25), shift)


func _fill_parts() -> void:
	for card in _part_cards:
		_list.remove_child(card)
		card.queue_free()
	_part_cards.clear()
	if _place == &"":
		return
	var parts := Places.parts(_bare(), _place)
	_thumbs.want_parts(_gun, parts)
	var offered: Array[StringName] = [&""]
	offered.append_array(parts)
	var here := Places.at(_bare(), _gun.fitted, _place)
	for part in offered:
		var card := Card.new(48.0)
		card.title_size = 18
		card.picture_wide = 92.0
		card.set_meta(&"part", part)
		card.picked = part == here
		card.looked_at.connect(func() -> void: _try(Places.with(_bare(), _gun.fitted, _place, part)))
		card.pressed.connect(_keep.bind(part))
		_part_cards.append(card)
		_list.add_child(card)
	_show_pictures()
	_wire()


## Right goes from a place into its parts, left comes back.
func _wire() -> void:
	var from: Card = _place_cards[_place]
	for card in _part_cards:
		card.focus_neighbor_left = card.get_path_to(from)
		if card.picked:
			from.focus_neighbor_right = from.get_path_to(card)


func _to_parts() -> void:
	for card in _part_cards:
		if card.picked:
			card.grab_focus()


## Put these parts on the gun on show, without keeping them.
func _try(parts: Array[StringName]) -> void:
	if parts == _trying:
		return
	_trying = parts.duplicate()
	_stage.show_gun(Arsenal.fitted(_gun.id, _trying))
	_refresh()


func _keep(part: StringName) -> void:
	var parts := Places.with(_bare(), _gun.fitted, _place, part)
	var kit := Loadout.current()
	if slot == 1:
		kit.secondary_parts = parts
	else:
		kit.primary_parts = parts
	Loadout.save()
	Sfx.fit(_place)
	_gun = _fitted()
	_try(_gun.fitted)
	_stage.show_gun(_gun)
	for card in _part_cards:
		card.picked = card.get_meta(&"part") == Places.at(_bare(), _gun.fitted, _place)
		card.queue_redraw()
	_wire()
	_refresh()


func _show_pictures() -> void:
	for card in _part_cards:
		var part: StringName = card.get_meta(&"part")
		if part == &"":
			card.picture_wide = 0.0
			card.say("NONE")
		else:
			card.say(Attachments.title(part).to_upper(), "", Thumbs.part_picture(_gun.id, part))


func _refresh() -> void:
	for place: StringName in _place_cards:
		var card: Card = _place_cards[place]
		var here := Places.at(_bare(), _gun.fitted, place)
		card.tag = Places.title(place).to_upper()
		card.picked = place == _place
		card.say("NONE" if here == &"" else Attachments.title(here).to_upper())
	var shown := Arsenal.fitted(_gun.id, _trying)
	var part := Places.at(_bare(), _trying, _place) if _place != &"" else &""
	if _place == &"":
		_figures.show_change(shown, _bare(), _gun.display_name, Cards.parts_words(_gun.fitted), "Bars compare with the bare gun")
	elif part == &"":
		_figures.show_change(shown, _gun, "Nothing", "Leave the %s as it is." % Places.title(_place).to_lower(), "")
	else:
		_figures.show_change(shown, _gun, Attachments.title(part), Attachments.line(part), "")
	_look.disabled = _gun.fitted.has(&"akimbo")
	_over.queue_redraw()


# ---------------------------------------------------------------- the dots, and turning the gun

func _process(_delta: float) -> void:
	if is_visible_in_tree() and not _sight.visible:
		_over.queue_redraw()


## Where each place's dot and name are on the screen.
func _marks() -> Dictionary:
	var out := {}
	if _gun == null:
		return out
	var free := Rect2(EDGE + LEFT_WIDE + 16.0, TOP, size.x - 2.0 * EDGE - LEFT_WIDE - RIGHT_WIDE - 32.0, size.y - TOP - 56.0)
	var rows := {true: [], false: []}
	for place: StringName in _place_cards:
		if _place != &"" and place != _place:
			continue
		var at := _stage.on_screen(Places.point(_bare(), place))
		if not free.has_point(at):
			continue
		var low := place in BELOW
		var label := at + Vector2(0.0, 150.0 if low else -130.0)
		if _place != &"":
			label = at + Vector2(-90.0, 130.0 if low else -120.0)
		label.y = clampf(label.y, free.position.y + 20.0, free.end.y - 10.0)
		out[place] = {"dot": at, "label": label, "low": low}
		rows[low].append(place)
	# Names on the same row move apart until none covers another.
	for low: bool in rows:
		var names: Array = rows[low]
		names.sort_custom(func(a: StringName, b: StringName) -> bool: return out[a].dot.x < out[b].dot.x)
		var next := free.position.x
		for i in names.size():
			var mark: Dictionary = out[names[i]]
			var wide := HudStyle.width(Places.title(names[i]).to_upper(), 13, Type.caps()) + 18.0
			mark.label.x = clampf(maxf(mark.label.x, next + wide * 0.5), free.position.x + wide * 0.5, free.end.x - wide * 0.5)
			next = mark.label.x + wide * 0.5 + 6.0
	return out


func _draw_over() -> void:
	HudStyle.text(_over, Vector2(EDGE, 52.0), _gun.display_name.to_upper() if _gun else "", 40, HudStyle.WHITE,
			HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	HudStyle.text(_over, Vector2(EDGE, 74.0), "ATTACHMENTS  \u00b7  AS MANY PLACES AS YOU LIKE", 13, HudStyle.AMBER,
			HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	HudStyle.text(_over, Vector2(size.x * 0.5, size.y - 18.0), "Click a dot or a place     Drag to turn     Arrows and Enter     Esc back",
			13, Color(HudStyle.DIM, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	if not _stage.is_still():
		return
	var marks := _marks()
	for place: StringName in marks:
		var mark: Dictionary = marks[place]
		var chosen := place == _place
		var colour := HudStyle.AMBER if chosen else Color(HudStyle.WHITE, 0.75)
		var words := Places.title(place).to_upper()
		var wide := HudStyle.width(words, 13, Type.caps()) + 18.0
		var label: Vector2 = mark.label
		var join := label + Vector2(0.0, -14.0 if mark.low else 10.0)
		_over.draw_line(mark.dot, join, Color(colour, 0.55), 1.0, true)
		_over.draw_circle(mark.dot, 7.5, Color(HudStyle.INK, 0.5))
		_over.draw_arc(mark.dot, 6.5, 0.0, TAU, 28, colour, 1.5, true)
		_over.draw_circle(mark.dot, 2.6, colour)
		var box := Rect2(label.x - wide * 0.5, label.y - 14.0, wide, 24.0)
		_over.draw_rect(box, Color(0.0, 0.0, 0.0, 0.6))
		_over.draw_rect(Rect2(box.position.x, box.end.y - 2.0, box.size.x, 2.0), Color(colour, 0.8 if chosen else 0.35))
		HudStyle.text(_over, Vector2(label.x, label.y + 3.0), words, 13, colour, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			var marks := _marks()
			for place: StringName in marks:
				var label: Vector2 = marks[place].label
				if button.position.distance_to(marks[place].dot) < 18.0 or Rect2(label - Vector2(50.0, 14.0), Vector2(100.0, 24.0)).has_point(button.position):
					(_place_cards[place] as Card).grab_focus()
					_pick_place(place)
					_to_parts()
					return
		_dragging = button.pressed
		accept_event()
	var motion := event as InputEventMouseMotion
	if motion and _dragging:
		_stage.turn(motion.relative)
		accept_event()


func _layout() -> void:
	_left.position = Vector2(EDGE, TOP)
	_left.size.x = LEFT_WIDE
	_scroll.position = Vector2(size.x - EDGE - RIGHT_WIDE, TOP)
	_scroll.size = Vector2(RIGHT_WIDE, size.y - TOP - FIGURES_TALL - 40.0)
	_figures.position = Vector2(size.x - EDGE - RIGHT_WIDE, size.y - FIGURES_TALL - 36.0)
	_figures.size = Vector2(RIGHT_WIDE, FIGURES_TALL)
	_look.position = Vector2(EDGE, size.y - 104.0)
	_look.size = Vector2(LEFT_WIDE, 34.0)
	_done.position = Vector2(EDGE, size.y - 62.0)
	_done.size = Vector2(LEFT_WIDE, 34.0)
