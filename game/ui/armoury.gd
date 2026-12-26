extends Control
## The weapon screen: groups on the left, that group's guns in the middle, and the picked gun
## turning on the right with its facts. Take it with the button, a double click or Enter.

signal closed

const Row := preload("res://ui/armoury_row.gd")
const GunView := preload("res://ui/gun_view.gd")
const GunCard := preload("res://ui/gun_card.gd")
## The screen stops widening here and sits in the middle.
const WIDEST := 1480.0
const GROUP_WIDTH := 214.0
const LIST_WIDTH := 372.0
const GAP := 16.0
const SLOT_TAGS: Array[String] = ["MAIN", "SECOND"]

var player: Player

var _guns := {}
var _group := 0
var _picked: WeaponData
## The last gun looked at in each group.
var _last := {}
var _group_rows: Array[Row] = []
var _gun_rows: Array[Row] = []
var _list := VBoxContainer.new()
var _view := GunView.new()
var _card := GunCard.new()
var _take: Button
var _slots: Array[Row] = []
var _page := VBoxContainer.new()
var _opened := false
var _rehearsing := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for group in WeaponData.GROUP_NAMES.size():
		_guns[group] = Arsenal.in_group(group)
	_build()
	resized.connect(_fit_page)
	visibility_changed.connect(_on_visibility)
	_fit_page()


func _build() -> void:
	var back := ColorRect.new()
	back.color = Color("11161a")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_page.add_theme_constant_override(&"separation", 14)
	add_child(_page)
	_page.add_child(_header())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", int(GAP))
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_child(columns)
	columns.add_child(_group_column())
	columns.add_child(_column(_list, LIST_WIDTH))
	columns.add_child(_detail_column())
	_page.add_child(_footer())


func _header() -> Control:
	var line := HBoxContainer.new()
	var title := Label.new()
	title.text = "ARMOURY"
	title.theme_type_variation = &"Heading"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	var keys := Label.new()
	keys.text = "Arrows  choose      Enter  take it      Drag  turn      Esc / B  close"
	keys.theme_type_variation = &"Hint"
	line.add_child(keys)
	return line


func _group_column() -> Control:
	var column := VBoxContainer.new()
	for group in WeaponData.GROUP_NAMES.size():
		var row := Row.new(WeaponData.GROUP_NAMES[group].to_upper(), "", 44.0)
		row.pressed.connect(func() -> void:
			Sfx.play(&"ui_select")
			_open_group(group))
		row.mouse_entered.connect(Sfx.play.bind(&"ui_move"))
		_group_rows.append(row)
		column.add_child(row)
	return _column(column, GROUP_WIDTH)


func _column(inside: VBoxContainer, width: float) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	panel.theme_type_variation = &"Column"
	inside.add_theme_constant_override(&"separation", 2)
	panel.add_child(inside)
	return panel


func _detail_column() -> Control:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 10)
	var frame := PanelContainer.new()
	frame.theme_type_variation = &"Stage"
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(_view)
	column.add_child(frame)
	column.add_child(_card)
	return column


## Both carried guns, and the button that swaps one for the picked gun.
func _footer() -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 10)
	for slot in 2:
		var row := Row.new("", "", 44.0)
		row.custom_minimum_size.x = 252.0
		row.theme_type_variation = &"Carried"
		# Pressing a carried gun looks it up.
		row.pressed.connect(func() -> void:
			Sfx.play(&"ui_select")
			_look_up(player.weapons[slot].data))
		_slots.append(row)
		line.add_child(row)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(gap)
	var shut := _button("CLOSE", &"Button", 110.0)
	shut.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		closed.emit())
	line.add_child(shut)
	_take = _button("TAKE IT", &"Take", 260.0)
	_take.pressed.connect(take)
	line.add_child(_take)
	return line


func _button(text: String, variation: StringName, width: float) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(width, 44.0)
	button.mouse_entered.connect(Sfx.play.bind(&"ui_move"))
	return button


func _fit_page() -> void:
	var wide := minf(size.x - HudStyle.MARGIN * 2.0, WIDEST)
	_page.position = Vector2(roundf((size.x - wide) * 0.5), HudStyle.MARGIN - 6.0)
	_page.size = Vector2(wide, size.y - HudStyle.MARGIN * 2.0 + 12.0)


## Nothing behind shows, so the world need not be drawn while this is up.
func _on_visibility() -> void:
	# Behind the loading cover the world must keep drawing, so its effects get prepared.
	if _rehearsing or visible == _opened:
		return
	_opened = visible
	get_viewport().disable_3d = visible
	if visible and is_instance_valid(player):
		Sfx.play(&"armoury_open")
		_open_group(_group)


func _exit_tree() -> void:
	if _opened:
		get_viewport().disable_3d = false


func _open_group(group: int) -> void:
	_group = group
	for i in _group_rows.size():
		_group_rows[i].picked = i == group
	for row in _gun_rows:
		_list.remove_child(row)
		row.queue_free()
	_gun_rows.clear()
	for gun: WeaponData in _guns[group]:
		var row := Row.new(gun.display_name.to_upper(), gun.blurb, 48.0)
		row.pressed.connect(_click_gun.bind(gun))
		row.gui_input.connect(_on_row_input.bind(gun))
		_gun_rows.append(row)
		_list.add_child(row)
	# Back to the gun last looked at here, else a carried one, else the first.
	var guns: Array[WeaponData] = _guns[group]
	var choice: WeaponData = _last.get(group)
	if choice == null:
		choice = guns[0]
		for held: Weapon in player.weapons:
			if held.data.group == group:
				choice = held.data
				break
	_pick(choice)


func _pick(gun: WeaponData) -> void:
	_picked = gun
	_last[_group] = gun
	_view.show_gun(gun)
	_refresh()


func _click_gun(gun: WeaponData) -> void:
	if gun.id != _picked.id:
		Sfx.play(&"armoury_pick")
		_pick(gun)


func _on_row_input(event: InputEvent, gun: WeaponData) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and button.pressed and button.double_click:
		_click_gun(gun)
		take()


func _look_up(gun: WeaponData) -> void:
	_last[gun.group] = gun
	_open_group(gun.group)


func _slot_of(gun: WeaponData) -> int:
	return 1 if Arsenal.is_secondary(gun) else 0


func _carried(gun: WeaponData) -> bool:
	return player.weapons[_slot_of(gun)].data.id == gun.id


## Everything that depends on what is carried.
func _refresh() -> void:
	var guns: Array[WeaponData] = _guns[_group]
	for i in _gun_rows.size():
		_gun_rows[i].picked = guns[i].id == _picked.id
		_gun_rows[i].tag = "CARRIED" if _carried(guns[i]) else ""
	_card.show_gun(_picked, player.weapons[_slot_of(_picked)].data)
	for slot in 2:
		var held: WeaponData = player.weapons[slot].data
		_slots[slot].set_lines(held.display_name.to_upper(), "%s  (key %d)" % [SLOT_TAGS[slot], slot + 1])
	_take.disabled = _carried(_picked)
	_take.text = "CARRIED" if _take.disabled else "TAKE IT AS %s" % SLOT_TAGS[_slot_of(_picked)]


func take() -> void:
	if not visible or _picked == null or _carried(_picked):
		return
	var slot := _slot_of(_picked)
	player.give(slot, _picked)
	Loadout.choose(_picked)
	# Come out of the armoury holding what was just taken.
	player.switch_to(slot)
	Sfx.play(&"armoury_take")
	_refresh()


func _step_gun(by: int) -> void:
	var guns: Array[WeaponData] = _guns[_group]
	for i in guns.size():
		if guns[i].id == _picked.id:
			_click_gun(guns[posmod(i + by, guns.size())])
			return


func _step_group(by: int) -> void:
	Sfx.play(&"ui_select")
	_open_group(posmod(_group + by, WeaponData.GROUP_NAMES.size()))


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed():
		return
	if event.is_action(&"ui_up"):
		_step_gun(-1)
	elif event.is_action(&"ui_down"):
		_step_gun(1)
	elif event.is_action(&"ui_left"):
		_step_group(-1)
	elif event.is_action(&"ui_right"):
		_step_group(1)
	elif event.is_action(&"ui_accept") and not event.is_echo():
		take()
	else:
		return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- behind the loading cover

## Draw the screen with the carried guns once, so the first real opening does not stall.
func rehearse(step: int) -> void:
	var gun: WeaponData = player.weapons[step % 2].data
	_view.load_now(gun.id)
	_rehearsing = true
	visible = true
	_look_up(gun)


func end_rehearsal() -> void:
	_last.clear()
	_group = 0
	visible = false
	_rehearsing = false
