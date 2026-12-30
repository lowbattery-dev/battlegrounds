extends TestDriver
## (Temporary, crew stage) no hall in a match; the pause menu builds it and drops it again.

const StartScreen := preload("res://ui/match/start_screen.gd")
const Menu := preload("res://ui/menu.gd")
const Theatre := preload("res://ui/lobby/place/theatre.gd")


func _ready() -> void:
	main.open_start_screen()
	var screen: Control = main.start_screen
	screen.show_page(StartScreen.Page.SETUP)
	for i in 30:
		await get_tree().process_frame
	print("MATCH in the menu: halls ", _halls())
	screen._lobby._start.pressed.emit()
	for i in 1500:
		await get_tree().process_frame
		if main.game != null and main.player != null:
			break
	for i in 60:
		await get_tree().process_frame
	print("MATCH playing: halls ", _halls())
	var menus := get_tree().root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() == Menu)
	var menu: Node = menus.back()
	menu.pause()
	for i in 10:
		await get_tree().process_frame
	print("MATCH paused: halls ", _halls())
	menu.press_armoury()
	for i in 240:
		await get_tree().process_frame
	var found := _found()
	print("MATCH kit page open: halls ", found.size(), " shown ", found[0].shown if not found.is_empty() else -1.0)
	menu.close()
	for i in 30:
		await get_tree().process_frame
	print("MATCH back in the fight: halls ", _halls())
	finish()


func _found() -> Array:
	return get_tree().root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() == Theatre)


func _halls() -> int:
	return _found().size()
