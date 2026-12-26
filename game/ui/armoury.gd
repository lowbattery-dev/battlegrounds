extends Control
## The weapon screen, the showpiece: the picked gun large and slowly turning under studio light,
## classes along the top, that class's guns with their pictures down the left, the gun's figures
## on the right and both carried guns along the bottom.
## Equip with the button, a double click or Enter.

signal closed

const Row := preload("res://ui/armoury_row.gd")
const GunView := preload("res://ui/gun_view.gd")
const GunCard := preload("res://ui/gun_card.gd")
const Thumbs := preload("res://ui/gun_thumbs.gd")
const BACKDROP := preload("res://ui/backdrop.gdshader")
## The screen stops widening here and sits in the middle.
const WIDEST := 1640.0
const LIST_WIDTH := 262.0
const CARD_WIDTH := 300.0
const EDGE := 36.0
const TOP := 100.0
const FOOT := 108.0
const ROW_HEIGHT := 46.0
const SLOT_TAGS: Array[String] = ["PRIMARY", "SECONDARY"]
const TABS: Array[String] = ["ASSAULT", "SMG", "MACHINE GUN", "SNIPER", "SHOTGUN", "PISTOL", "LAUNCHER", "SPECIAL"]

var player: Player

var _guns := {}
var _group := 0
var _picked: WeaponData
## The last gun looked at in each group.
var _last := {}
var _tabs: Array[Button] = []
var _gun_rows: Array[Row] = []
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _view := GunView.new()
var _card := GunCard.new()
var _thumbs := Thumbs.new()
var _wall := ColorRect.new()
var _wall_material := ShaderMaterial.new()
var _title := Label.new()
var _tab_line := HBoxContainer.new()
var _hint := Label.new()
var _take: Button
var _close: Button
var _slots: Array[Row] = []
var _opened := false
var _rehearsing := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for group in WeaponData.GROUP_NAMES.size():
		_guns[group] = Arsenal.in_group(group)
	_build()
	_thumbs.made.connect(_on_picture)
	resized.connect(_layout)
	visibility_changed.connect(_on_visibility)
	_layout()


func _build() -> void:
	_wall_material.shader = BACKDROP
	_wall.material = _wall_material
	_wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_wall)
	add_child(_thumbs)
	add_child(_view)
	_title.text = "ARMOURY"
	_title.theme_type_variation = &"Heading"
	add_child(_title)
	_tab_line.add_theme_constant_override(&"separation", 2)
	add_child(_tab_line)
	for group in TABS.size():
		var tab := _button(TABS[group], &"Tab", _tab_line)
		tab.pressed.connect(func() -> void:
			Sfx.play(&"ui_select")
			_open_group(group))
		_tabs.append(tab)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 0)
	_scroll.add_child(_list)
	add_child(_card)
	for slot in 2:
		var row := Row.new(null, 56.0)
		# Pressing a carried gun looks it up.
		row.pressed.connect(func() -> void:
			Sfx.play(&"ui_select")
			_look_up(player.weapons[slot].data))
		row.mouse_entered.connect(Sfx.play.bind(&"ui_move"))
		_slots.append(row)
		add_child(row)
	_take = _button("EQUIP", &"Take", self)
	_take.pressed.connect(take)
	_close = _button("BACK", &"Button", self)
	_close.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		closed.emit())
	_hint.text = "Drag to turn     Arrows choose     Enter equip     Esc close"
	_hint.theme_type_variation = &"Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)


func _button(text: String, variation: StringName, parent: Node) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_entered.connect(Sfx.play.bind(&"ui_move"))
	parent.add_child(button)
	return button


## Everything is placed by hand: the gun has the middle, and the rest keeps to the edges.
func _layout() -> void:
	var wide := minf(size.x, WIDEST)
	var left := roundf((size.x - wide) * 0.5) + EDGE
	var right := left + wide - EDGE * 2.0
	_title.position = Vector2(left, 24.0)
	_tab_line.position = Vector2(left + 190.0, 36.0)
	_tab_line.size = Vector2(right - left - 190.0, 34.0)
	_scroll.position = Vector2(left - 10.0, TOP)
	_scroll.size = Vector2(LIST_WIDTH, size.y - TOP - FOOT)
	_card.position = Vector2(right - CARD_WIDTH, TOP + 4.0)
	_card.size = Vector2(CARD_WIDTH, size.y - TOP - FOOT)
	var stage := Rect2(left + LIST_WIDTH + 4.0, TOP, right - CARD_WIDTH - left - LIST_WIDTH - 36.0, size.y - TOP - FOOT - 36.0)
	_view.position = stage.position
	_view.size = stage.size
	_hint.position = Vector2(stage.position.x, stage.end.y + 8.0)
	_hint.size = Vector2(stage.size.x, 20.0)
	for slot in 2:
		_slots[slot].position = Vector2(left - 10.0 + slot * (LIST_WIDTH + 12.0), size.y - 36.0 - 56.0)
		_slots[slot].size = Vector2(LIST_WIDTH, 56.0)
	_take.position = Vector2(right - CARD_WIDTH, size.y - 36.0 - 50.0)
	_take.size = Vector2(CARD_WIDTH, 50.0)
	_close.position = Vector2(_take.position.x - 104.0, _take.position.y + 7.0)
	_close.size = Vector2(88.0, 36.0)
	_wall_material.set_shader_parameter(&"spot", Vector2(stage.get_center().x / size.x, 0.45))
	_wall_material.set_shader_parameter(&"floor_at", (stage.position.y + stage.size.y * 0.8) / size.y)
	_wall_material.set_shader_parameter(&"shadow", 1.0)
	_wall_material.set_shader_parameter(&"aspect", size.x / maxf(size.y, 1.0))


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
	for i in _tabs.size():
		_tabs[i].theme_type_variation = &"TabPicked" if i == group else &"Tab"
	for row in _gun_rows:
		_list.remove_child(row)
		row.queue_free()
	_gun_rows.clear()
	var guns: Array[WeaponData] = _guns[group]
	for gun in guns:
		var row := Row.new(gun, ROW_HEIGHT)
		row.pressed.connect(_click_gun.bind(gun))
		row.gui_input.connect(_on_row_input.bind(gun))
		row.mouse_entered.connect(Sfx.play.bind(&"ui_move"))
		_gun_rows.append(row)
		_list.add_child(row)
	# Back to the gun last looked at here, else a carried one, else the first.
	var choice: WeaponData = _last.get(group)
	if choice == null:
		choice = guns[0]
		for held: Weapon in player.weapons:
			if held.data.group == group:
				choice = held.data
				break
	_pick(choice)
	if not _rehearsing:
		_thumbs.want(_carried_guns())
		_thumbs.want(guns)
		for other: int in _guns:
			_thumbs.want_later(_guns[other])


func _carried_guns() -> Array[WeaponData]:
	return [player.weapons[0].data, player.weapons[1].data]


func _on_picture(_id: StringName) -> void:
	for row in _gun_rows:
		row.queue_redraw()
	for row in _slots:
		row.queue_redraw()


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
		var held := _carried(guns[i])
		_gun_rows[i].picked = guns[i].id == _picked.id
		_gun_rows[i].note = "EQUIPPED" if held else GunStats.mode_word(guns[i])
		_gun_rows[i].marked = held
		if _gun_rows[i].picked:
			_show_row(_gun_rows[i])
	_card.show_gun(_picked, player.weapons[_slot_of(_picked)].data)
	for slot in 2:
		_slots[slot].gun = player.weapons[slot].data
		_slots[slot].note = "%s  \u00b7  KEY %d" % [SLOT_TAGS[slot], slot + 1]
	_take.disabled = _carried(_picked)
	_take.text = "EQUIPPED" if _take.disabled else "EQUIP AS %s" % SLOT_TAGS[_slot_of(_picked)]


## Scroll the list so the picked gun is in sight, once the rows have their places.
func _show_row(row: Row) -> void:
	await get_tree().process_frame
	if is_instance_valid(row) and row.is_inside_tree():
		_scroll.ensure_control_visible(row)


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
