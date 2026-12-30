extends TestDriver
## The page "Story": how one gets there, what the cards say, keys and mouse, and the way into a mission.
## Run: godot --headless --fixed-fps 60 --path game -- --test=story_page
## With a window and --out=<folder> it also takes pictures.

const StartScreen := preload("res://ui/match/start_screen.gd")
const StoryPage := preload("res://ui/lobby/story_page.gd")
const SAVE := "user://story_test.cfg"

var _screen: StartScreen
var _page: StoryPage
var _asked: Array = []
var _passed := 0
var _failed := 0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out)
	DirAccess.remove_absolute(SAVE)
	main.open_start_screen()
	_screen = main.start_screen
	_screen._story.save_path = SAVE
	_page = _screen._story
	await _run()
	print("\n%d passed, %d failed" % [_passed, _failed])
	finish(1 if _failed > 0 else 0)


func check(label: String, ok: bool, seen: Variant = "") -> void:
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-60s %s" % ["ok  " if ok else "FAIL", label, seen])


func _frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _click(at: Vector2) -> void:
	var view := get_viewport()
	var move := InputEventMouseMotion.new()
	move.position = at
	view.push_input(move, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		view.push_input(event, true)
		await _frames(2)


func _picture(shot: String) -> void:
	if out == "" or DisplayServer.get_name() == "headless":
		return
	await _frames(40)
	await snap(shot)


func _menu_item(label: String) -> Button:
	for child in _screen._main.get_children():
		if (child as Button).text == label:
			return child
	return null


func _run() -> void:
	await _frames(10)
	var names: Array = _screen._main.get_children().map(func(child: Node) -> String: return (child as Button).text)
	check("\"Story\" stands right under \"Play\"", names.find("STORY") == 1 and names[0] == "PLAY", names)
	await _picture("1_menu")
	_menu_item("STORY").grab_focus()
	await _key(KEY_ENTER)
	check("Enter on it opens the page", _screen.page == StartScreen.Page.STORY and _page.visible)
	check("mission 1 is chosen and ready", _page.chosen == 1 and _page._go.text == "START MISSION 1", _page._go.text)
	check("its card has the keys", _page._cards[0].has_focus())
	var states: Array = _page._cards.map(func(card) -> String: return card.status)
	check("five cards, each says where it stands", states.size() == 5 and states[0] == "READY", states)
	check("no Start again without a checkpoint", not _page._again.visible)
	_page.start_wanted.disconnect(_page.start_wanted.get_connections()[0].callable)
	_page.start_wanted.connect(func(number: int, resume: bool) -> void: _asked.append([number, resume]))
	await _picture("2_story_fresh")
	await _key(KEY_RIGHT)
	check("right arrow chooses the next card", _page.chosen == 2, _page.chosen)
	await _key(KEY_ENTER)
	check("a locked mission cannot be started", _asked.is_empty() and _page._go.disabled, _page._go.text)
	await _key(KEY_DOWN)
	await _key(KEY_UP)
	await _key(KEY_LEFT)
	await _key(KEY_ENTER)
	check("Enter on an open card plays it from the start", _asked == [[1, false]], _asked)
	var kept := Campaign.new(SAVE)
	kept.checkpoints[1] = {"beat": 2, "memory": {}, "at": Transform3D.IDENTITY}
	kept.save()
	_page.open()
	await _frames()
	check("a checkpoint turns Start into Continue", _page._go.text == "CONTINUE MISSION 1" and _page._again.visible, _page._go.text)
	_asked.clear()
	_page._again.pressed.emit()
	_page._go.pressed.emit()
	check("Start again and Continue ask for what they say", _asked == [[1, false], [1, true]], _asked)
	await _picture("3_story_checkpoint")
	var was: int = _page.campaign.difficulty
	_page._difficulty.turned.emit(1)
	check("difficulty turns and is kept", Campaign.new(SAVE).difficulty == posmod(was + 1, 4), Campaign.new(SAVE).difficulty)
	_page._all.button_pressed = true
	await _frames()
	var open_now: Array = []
	for i in 5:
		open_now.append(_page.campaign.ready_to_play(i + 1))
	var built: Array = []
	for i in 5:
		built.append(_page.campaign.built(i + 1))
	check("\"Play any mission\" opens all that are built, no others", open_now == built and Campaign.new(SAVE).open_all, open_now)
	await _picture("4_story_all")
	var card: Control = _page._cards[2]
	await _click(card.global_position + card.size * 0.5)
	check("one click on another card chooses it", _page.chosen == 3, _page.chosen)
	await _key(KEY_ESCAPE)
	check("Esc goes back to the main menu", _screen.page == StartScreen.Page.MAIN, _screen.page)
	await _play_page()
	await _into_a_mission()


## The whole way a person takes: the page, the loading card, the mission, and out of it again.
func _into_a_mission() -> void:
	# A fresh start screen, so that its page really starts what it is asked for.
	main.open_start_screen()
	_screen = main.start_screen
	_screen.open_story()
	_page = _screen._story
	_page.save_path = SAVE
	DirAccess.remove_absolute(SAVE)
	_page.open()
	await _frames()
	_page._go.pressed.emit()
	for i in 600:
		await get_tree().process_frame
		if main.mission != null and main.mission.checkpoint_state.has("beat"):
			break
	var mission: Mission = main.mission
	check("Start leads into the mission", mission != null and main.start_screen == null and mission.checkpoint_state.has("beat"))
	await _frames(30)
	var menu: Node = mission.hud.menu
	menu.pause()
	await _frames()
	var items: Array = menu._pause_list.get_children().filter(func(node: Node) -> bool: return node is Button and node.visible).map(func(node: Node) -> String: return node.text)
	check("its pause menu: restart and leave, no kits or range", "LEAVE MISSION" in items and "RESTART FROM CHECKPOINT" in items and not "CHANGE KIT" in items and not "RESTART RANGE" in items, items)
	menu.close()
	mission.finished.emit()
	for i in 600:
		await get_tree().physics_frame
		if main.mission == null:
			break
	var card: CanvasLayer = null
	for child in main.get_children():
		if child.get(&"result") != null:
			card = child
	check("winning it shows the card with time, shots and pages", card != null and card.result.has("seconds") and card.result.of == 1, card.result if card else "")
	await _frames(90)
	await _picture("7_end_card")
	await _key(KEY_ENTER)
	await _frames(10)
	check("Enter on the card goes back to the page", main.start_screen != null and main.start_screen.page == StartScreen.Page.STORY)


func _play_page() -> void:
	_screen.show_page(StartScreen.Page.SETUP)
	await _frames()
	var lobby = _screen._lobby
	var row: Button = lobby._rows[0]
	var said: Array = []
	for i in 4:
		row.turned.emit(1)
		said.append(row.value_words)
	check("Mode has four choices, the story one of them", "Story" in said and said.size() == 4, said)
	while not lobby.story:
		row.turned.emit(1)
	await _frames()
	check("with Story the match rows and the kit are put away", not lobby._rows[1].visible and not lobby._right.visible and lobby._start.text == "OPEN THE STORY")
	await _picture("5_play_story")
	lobby._start.pressed.emit()
	await _frames()
	check("its button opens the same page", _screen.page == StartScreen.Page.STORY)
	await _key(KEY_ESCAPE)
	check("Esc goes back to the play page", _screen.page == StartScreen.Page.SETUP and lobby.story, _screen.page)
	row.turned.emit(1)
	await _frames()
	check("turning on brings the match back", not lobby.story and lobby._rows[1].visible and lobby._right.visible and lobby._start.text == "START")
	await _picture("6_play_match")
