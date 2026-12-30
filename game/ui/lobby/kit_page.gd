extends Control
## The kit page: the places of the chosen kit down the left, the soldier in the middle, and on the right
## what can go into the place looked at. A gun place leads to the guns or to the workshop. Used from the
## start screen, and from the pause menu in a match and on the range.

signal closed

const Stage := preload("res://ui/lobby/stage.gd")
const Card := preload("res://ui/lobby/card.gd")
const Cards := preload("res://ui/lobby/kit_cards.gd")
const KitTabs := preload("res://ui/lobby/kit_tabs.gd")
const Picker := preload("res://ui/armoury.gd")
const Workshop := preload("res://ui/lobby/workshop.gd")
const StreakPage := preload("res://ui/lobby/streak_page.gd")
const GunCard := preload("res://ui/gun_card.gd")
const Thumbs := preload("res://ui/gun_thumbs.gd")
const EDGE := 44.0
const LEFT_WIDE := 300.0
const RIGHT_WIDE := 336.0
const TOP := 112.0
## Name of each place, in the order down the page, and how tall its card is.
const PLACES := {&"primary": 64.0, &"primary_parts": 42.0, &"secondary": 58.0, &"secondary_parts": 42.0, &"knife": 42.0,
	&"lethal": 43.0, &"tactical": 43.0, &"gadget": 43.0, &"perk0": 43.0, &"perk1": 43.0, &"perk2": 43.0, &"streaks": 43.0}

## Set in a match or on the range: says when a change takes effect.
var note := ""

var _stage := Stage.new()
var _main := Control.new()
var _left := VBoxContainer.new()
var _right := VBoxContainer.new()
var _gun_side := Control.new()
var _gun_picture := TextureRect.new()
var _gun_card := GunCard.new()
var _tabs := KitTabs.new()
var _thumbs := Thumbs.new()
var _picker := Picker.new()
var _workshop := Workshop.new()
var _streaks := StreakPage.new()
var _name := LineEdit.new()
var _rename: Button
var _back: Button
var _cards := {}
var _choices: Array[Card] = []
## The place whose choices are on the right.
var _place: StringName = &""
var _was_3d_off := false
var _rehearsing := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = preload("res://ui/menu_theme.gd").build()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main.draw.connect(_draw_words)
	add_child(_main)
	_main.add_child(_thumbs)
	_thumbs.made.connect(func(_key: StringName) -> void: _refresh())
	_build()
	_picker.visible = false
	_picker.closed.connect(_back_from.bind(_picker))
	add_child(_picker)
	_workshop.visible = false
	_workshop.closed.connect(_back_from.bind(_workshop))
	add_child(_workshop)
	_streaks.visible = false
	_streaks.closed.connect(_back_from.bind(_streaks))
	add_child(_streaks)
	resized.connect(_layout)
	visibility_changed.connect(_on_visibility)
	_layout()


func _build() -> void:
	_left.add_theme_constant_override(&"separation", 3)
	_main.add_child(_left)
	for place: StringName in PLACES:
		var card := Card.new(PLACES[place])
		card.title_size = 18
		card.looked_at.connect(_look.bind(place))
		card.pressed.connect(_press.bind(place))
		_cards[place] = card
		_left.add_child(card)
	_right.add_theme_constant_override(&"separation", 3)
	_main.add_child(_right)
	_gun_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main.add_child(_gun_side)
	_gun_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gun_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gun_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_gun_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gun_side.add_child(_gun_picture)
	_gun_side.add_child(_gun_card)
	_main.add_child(_tabs)
	_tabs.picked.connect(func() -> void:
		_refresh()
		_look(_place))
	_rename = _button("RENAME KIT", func() -> void:
		_name.text = Loadout.current().title
		_name.visible = true
		_name.grab_focus()
		_name.select_all())
	_name.max_length = Loadout.NAME_LENGTH
	_name.visible = false
	_name.text_submitted.connect(func(text: String) -> void: _end_rename(text))
	_name.focus_exited.connect(func() -> void: _name.visible = false)
	_main.add_child(_name)
	_back = _button("DONE  (Esc)", close)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"Button"
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	button.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		action.call())
	_main.add_child(button)
	return button


## Show the page, looking at this place ("" for the primary gun). A gun place opens straight away.
func open(place: StringName = &"") -> void:
	_picker.visible = false
	_workshop.visible = false
	_streaks.visible = false
	_main.visible = true
	_stage.visible = true
	_name.visible = false
	_tabs.refresh()
	_refresh()
	var at: StringName = place if _cards.has(place) else &"primary"
	(_cards[at] as Card).grab_focus()
	_look(at)


func close() -> void:
	closed.emit()


func _refresh() -> void:
	var kit := Loadout.current()
	var guns: Array[WeaponData] = [kit.first(), kit.second()]
	_thumbs.want(guns)
	Cards.gun(_cards[&"primary"], "PRIMARY", guns[0])
	Cards.gun(_cards[&"secondary"], "SECONDARY", guns[1])
	for slot in 2:
		var card: Card = _cards[[&"primary_parts", &"secondary_parts"][slot]]
		var count: int = guns[slot].fitted.size()
		card.title_size = 17
		card.say("ATTACHMENTS  (%d)  \u203a" % count if count else "ADD ATTACHMENTS  \u203a")
		card.fixed = Attachments.for_gun(Arsenal.data(guns[slot].id)).is_empty()
		if card.fixed:
			card.say("TAKES NO ATTACHMENTS")
	(_cards[&"primary"] as Card).title_size = 21
	(_cards[&"secondary"] as Card).title_size = 20
	for place: StringName in [&"primary", &"secondary"]:
		(_cards[place] as Card).line = ""
		(_cards[place] as Card).picture_wide = 120.0
	Cards.knife(_cards[&"knife"])
	(_cards[&"knife"] as Card).line = ""
	(_cards[&"knife"] as Card).tag = ""
	(_cards[&"knife"] as Card).title = "KNIFE  \u00b7  ALWAYS WITH YOU"
	(_cards[&"knife"] as Card).title_size = 16
	Cards.thing(_cards[&"lethal"], "GRENADE", kit.lethal, false)
	Cards.thing(_cards[&"tactical"], "TACTICAL", kit.tactical, false)
	Cards.thing(_cards[&"gadget"], "GADGET", kit.gadget, false)
	for i in 3:
		Cards.thing(_cards[StringName("perk%d" % i)], Cards.PERK_TAGS[i], kit.perks[i], false)
	var rewards: Card = _cards[&"streaks"]
	rewards.tag = ""
	rewards.title_size = 16
	rewards.say("KILLSTREAKS  \u203a   " + "  \u00b7  ".join(kit.streaks.map(StreakList.title)).to_upper())
	for card: Card in _cards.values():
		card.queue_redraw()
	# The big picture may have been asked for before it was made.
	if _gun_side.visible:
		var shown := kit.first() if String(_place).begins_with("primary") else kit.second()
		_gun_picture.texture = Thumbs.picture(shown.key)
	_main.queue_redraw()


# ---------------------------------------------------------------- the right side

## Fill the right side for this place.
func _look(place: StringName) -> void:
	if place == &"":
		return
	_place = place
	for name: StringName in _cards:
		(_cards[name] as Card).picked = name == place
		(_cards[name] as Card).queue_redraw()
	for card in _choices:
		_right.remove_child(card)
		card.queue_free()
	_choices.clear()
	_gun_side.visible = place in [&"primary", &"secondary", &"primary_parts", &"secondary_parts"]
	var kit := Loadout.current()
	if _gun_side.visible:
		var gun := kit.first() if String(place).begins_with("primary") else kit.second()
		_gun_picture.texture = Thumbs.picture(gun.key)
		# Bars show what the mounted parts change.
		_gun_card.show_gun(gun, Arsenal.data(gun.id) if not gun.fitted.is_empty() else null)
	elif place == &"lethal":
		_offer(Gear.LETHAL, kit.lethal, true)
	elif place == &"tactical":
		_offer(Gear.TACTICAL, kit.tactical, true)
	elif place == &"gadget":
		_offer(Gear.GADGETS.keys(), kit.gadget, true)
	elif String(place).begins_with("perk"):
		var group := int(String(place).right(1))
		var open_to: Array = Gear.PERK_GROUPS[group].filter(func(perk: StringName) -> bool: return perk not in Gear.WAITING)
		_offer(open_to, kit.perks[group], false)
	_wire(place)
	_main.queue_redraw()


func _offer(ids: Array, chosen: StringName, nothing: bool) -> void:
	var offered := ids.duplicate()
	if nothing:
		offered.append(&"")
	for id: StringName in offered:
		var card := Card.new(52.0 if id != &"" else 36.0)
		card.title_size = 19
		if id == &"":
			card.say("NOTHING")
		else:
			Cards.thing(card, "", id, true)
		card.picked = id == chosen
		card.pressed.connect(_choose.bind(id))
		_choices.append(card)
		_right.add_child(card)


## Right goes from a place into its choices, left comes back.
func _wire(place: StringName) -> void:
	var from: Card = _cards[place]
	if _choices.is_empty():
		from.focus_neighbor_right = NodePath()
		return
	var first := _choices[0]
	for card in _choices:
		if card.picked:
			first = card
		card.focus_neighbor_left = card.get_path_to(from)
	from.focus_neighbor_right = from.get_path_to(first)


func _choose(id: StringName) -> void:
	var kit := Loadout.current()
	match _place:
		&"lethal": kit.lethal = id
		&"tactical": kit.tactical = id
		&"gadget": kit.gadget = id
		_: kit.perks[int(String(_place).right(1))] = id
	Loadout.save()
	var at := _place
	_refresh()
	(_cards[at] as Card).grab_focus()
	_look(at)


# ---------------------------------------------------------------- pressing a place

func _press(place: StringName) -> void:
	match place:
		&"primary": _enter(_picker, 0)
		&"secondary": _enter(_picker, 1)
		&"primary_parts", &"secondary_parts":
			if not (_cards[place] as Card).fixed:
				_enter(_workshop, 0 if place == &"primary_parts" else 1)
		&"knife": pass
		&"streaks": _enter(_streaks, 0)
		_:
			# Into the choices.
			var next: NodePath = (_cards[place] as Card).focus_neighbor_right
			if not next.is_empty():
				(_cards[place].get_node(next) as Control).grab_focus()


func _enter(view: Control, slot: int) -> void:
	_main.visible = false
	# The rewards lie over the boathouse; the picker and the workshop bring their own picture.
	_stage.visible = view == _streaks
	if view == _streaks:
		_stage.show_place(&"rewards")
	view.visible = true
	view.call(&"open", slot)


func _back_from(view: Control) -> void:
	var was := _place
	view.visible = false
	_main.visible = true
	_stage.visible = true
	_show_soldier()
	_refresh()
	(_cards[was] as Card).grab_focus()
	_look(was)


func _end_rename(text: String) -> void:
	Loadout.rename(text)
	_name.visible = false
	_tabs.refresh()
	_refresh()
	_rename.grab_focus()


# ---------------------------------------------------------------- the screen

func _show_soldier() -> void:
	_stage.show_place(&"kit")
	_stage.show_soldier(Loadout.primary())


## Nothing behind shows, so the world need not be drawn while this is up.
func _on_visibility() -> void:
	if _rehearsing:
		return
	if is_visible_in_tree():
		if not get_viewport().disable_3d:
			get_viewport().disable_3d = true
			_was_3d_off = true
		_layout()
		_show_soldier()
		Sfx.play(&"armoury_open")
	elif _was_3d_off:
		get_viewport().disable_3d = false
		_was_3d_off = false


func _exit_tree() -> void:
	if _was_3d_off:
		get_viewport().disable_3d = false


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed(&"pause"):
		return
	Sfx.play(&"ui_select")
	if _picker.visible:
		_back_from(_picker)
	elif _workshop.visible:
		_workshop.back()
	elif _streaks.visible:
		_streaks.back()
	elif _name.visible:
		_name.visible = false
		_rename.grab_focus()
	elif get_viewport().gui_get_focus_owner() in _choices:
		(_cards[_place] as Card).grab_focus()
	else:
		close()
	get_viewport().set_input_as_handled()


func _layout() -> void:
	_left.position = Vector2(EDGE, TOP)
	_left.size.x = LEFT_WIDE
	_right.position = Vector2(size.x - EDGE - RIGHT_WIDE, TOP)
	_right.size.x = RIGHT_WIDE
	_gun_side.position = _right.position
	_gun_side.size = Vector2(RIGHT_WIDE, size.y - TOP - 30.0)
	_gun_picture.size = Vector2(RIGHT_WIDE, 118.0)
	_gun_card.position = Vector2(0.0, 126.0)
	_gun_card.size = Vector2(RIGHT_WIDE, size.y - TOP - 156.0)
	_tabs.size = Vector2(minf(size.x - 2.0 * EDGE - 130.0, 800.0), 44.0)
	_tabs.position = Vector2(EDGE, 56.0)
	_rename.position = Vector2(_tabs.position.x + _tabs.size.x + 12.0, 62.0)
	_name.position = _rename.position
	_name.size = Vector2(170.0, 32.0)
	_back.position = Vector2(size.x - EDGE - 130.0, size.y - 50.0)
	_back.size = Vector2(130.0, 34.0)
	_main.queue_redraw()


func _draw_words() -> void:
	# Shade behind the two columns, so the words stand clear of the wall.
	HudStyle.text(_main, Vector2(EDGE, 40.0), "KITS AND GUNS", 30, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	if note != "":
		HudStyle.text(_main, Vector2(size.x - EDGE, 40.0), note, 15, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	HudStyle.text(_main, Vector2(size.x * 0.5, size.y - 18.0), "Arrows choose     Enter take     1 to 5 switch kit     Esc back", 13,
			Color(HudStyle.DIM, 0.75), HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- behind the loading cover

## Draw the page once with the carried guns, so the first real opening does not stall.
func rehearse(_step: int) -> void:
	_rehearsing = true
	visible = true
	open()
	_show_soldier()


func end_rehearsal() -> void:
	visible = false
	_rehearsing = false
