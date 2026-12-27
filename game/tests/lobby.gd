extends TestDriver
## The start screen, the lobby, the kit page and the workshop. Run with --test=lobby.
## With --out=<folder> and a window it also takes pictures of every page; --only=look takes just those.

const StartScreen := preload("res://ui/match/start_screen.gd")

var _screen: StartScreen


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out)
	main.open_start_screen()
	_screen = main.start_screen
	await _run()
	finish()


func _run() -> void:
	await _look_at_pages()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(shot_name: String, wait: int = 40) -> void:
	await _frames(wait)
	if out != "" and DisplayServer.get_name() != "headless":
		await snap(shot_name)


func _look_at_pages() -> void:
	await _shot("main", 60)
	_screen.show_page(StartScreen.Page.SETUP)
	await _shot("lobby")
	_screen.open_kits(&"primary")
	await _shot("kits_primary")
	var kits: Control = _screen._kits
	for place: StringName in [&"tactical", &"perk1"]:
		(kits._cards[place] as Control).grab_focus()
		await _shot("kits_%s" % place, 15)
	kits._press(&"primary")
	await _shot("picker", 90)
	kits._back_from(kits._picker)
	kits._press(&"primary_parts")
	var shop: Control = kits._workshop
	await _shot("shop_whole", 60)
	for place: StringName in shop._place_cards.keys():
		(shop._place_cards[place] as Control).grab_focus()
		await _shot("shop_%s" % place, 60)
	(shop._place_cards[&"sight"] as Control).grab_focus()
	await _frames(10)
	shop.look_through()
	await _shot("shop_aim", 90)
	shop.back()
	shop.closed.emit()
	await _frames(5)
	kits.close()
	_screen.show_page(StartScreen.Page.SETTINGS)
	await _shot("settings")
