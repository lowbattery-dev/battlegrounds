extends TestDriver
## The start screen, the lobby, the kit page, the gun picker and the workshop.
## Run: godot --headless --fixed-fps 60 --path game -- --test=lobby
## With a window: --only=look --out=<folder> takes pictures of every page; --only=speed counts frames and judges
## how fast the lobby opens. Run that one on a quiet PC only: beside other programs a stopwatch says nothing.

const StartScreen := preload("res://ui/match/start_screen.gd")
const Places := preload("res://ui/lobby/places.gd")

var _screen: StartScreen
var _passed := 0
var _failed := 0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out)
	var started := Time.get_ticks_msec()
	main.open_start_screen()
	_screen = main.start_screen
	_screen.show_page(StartScreen.Page.SETUP)
	await get_tree().process_frame
	_opened_in = Time.get_ticks_msec() - started
	await _run()
	finish(1 if _failed > 0 else 0)


var _opened_in := 0


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--only=look" in args:
		await _look_at_pages()
		return
	if "--only=speed" in args:
		check("the lobby opens in under a second", _opened_in < 1000, "%d ms" % _opened_in)
		await _speed()
		return
	print("note  the lobby opened in %d ms (judged by --only=speed)" % _opened_in)
	await _five_kits()
	await _every_gun_and_part()
	await _nothing_left_behind()
	await _into_a_match()
	print("\n%d passed, %d failed" % [_passed, _failed])


func check(label: String, ok: bool, seen: Variant = "") -> void:
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-58s %s" % ["ok  " if ok else "FAIL", label, seen])


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _five_kits() -> void:
	Loadout.path = "user://test_loadout.cfg"
	DirAccess.remove_absolute(Loadout.path)
	Loadout.forget()
	var names: Array = Loadout.kits().map(func(kit: Kit) -> String: return kit.title)
	check("five kits from the first start", names.size() == 5, names)
	Loadout.select(1)
	Loadout.rename("Night")
	Loadout.choose(Arsenal.data(&"ak47"))
	var kept := Loadout.current().store()
	Loadout.forget()
	check("kits are kept: choice, name and gun", Loadout.chosen() == 1 and Loadout.current().store() == kept, Loadout.current().title)
	var old := ConfigFile.new()
	old.set_value("loadout", "primary", "famas")
	old.set_value("loadout", "secondary", "python")
	old.save(Loadout.path)
	Loadout.forget()
	check("the old two-gun file is carried over", Loadout.current().primary == &"famas" and Loadout.current().secondary == &"python",
			"%s, %s" % [Loadout.current().primary, Loadout.current().secondary])
	DirAccess.remove_absolute(Loadout.path)
	Loadout.forget()


## All the guns through the picker, and on each every part through the workshop.
func _every_gun_and_part() -> void:
	_screen.open_kits(&"knife")
	var kits: Control = _screen._kits
	var picker: Control = kits._picker
	var shop: Control = kits._workshop
	var wrong: PackedStringArray = []
	var guns := 0
	var tried := 0
	for id in Arsenal.IDS:
		var gun := Arsenal.data(id)
		var slot := 1 if Arsenal.is_secondary(gun) else 0
		kits._enter(picker, slot)
		picker._open_group(gun.group)
		picker._pick(gun)
		picker.take()
		if (Loadout.current().secondary if slot else Loadout.current().primary) != id:
			wrong.append("%s not taken" % id)
		guns += 1
		kits._enter(shop, slot)
		for place in Places.of(gun):
			shop._pick_place(place)
			for part in Places.parts(gun, place):
				shop._keep(part)
				tried += 1
				var parts := Loadout.current().secondary_parts if slot else Loadout.current().primary_parts
				var model := Viewmodel.model_for(Arsenal.fitted(id, parts))
				if part not in parts or model == null or not model.parts.has(&"body"):
					wrong.append("%s with %s" % [id, part])
			shop._keep(&"")
		kits._back_from(shop)
		await get_tree().process_frame
	check("every gun taken once, every part of it once", wrong.is_empty() and guns == Arsenal.IDS.size(),
			"%d guns, %d parts, wrong: %s" % [guns, tried, wrong])
	kits.close()
	await _frames(3)


func _nothing_left_behind() -> void:
	var round_of := func() -> void:
		_screen.open_kits(&"primary")
		var kits: Control = _screen._kits
		for place: StringName in [&"lethal", &"tactical", &"gadget", &"perk0", &"perk1", &"perk2"]:
			kits._look(place)
		kits._press(&"primary")
		kits._back_from(kits._picker)
		kits._press(&"primary_parts")
		kits._workshop.closed.emit()
		kits.close()
		_screen.show_page(StartScreen.Page.MAIN)
		_screen.show_page(StartScreen.Page.SETUP)
	round_of.call()
	await _frames(5)
	var before := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	for i in 10:
		round_of.call()
		await _frames(2)
	await _frames(5)
	var after := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	check("ten times through the pages leaves no nodes behind", after - before <= 2, "%d then %d" % [before, after])


## Start a match from the lobby and see that the kit is in the player's hands.
func _into_a_match() -> void:
	var kit := Loadout.current()
	kit.primary = &"m4a1"
	kit.primary_parts = [&"red_dot"]
	kit.secondary = &"m1911"
	kit.secondary_parts = [&"silencer"]
	kit.lethal = &"sticky"
	kit.tactical = &"smoke"
	kit.gadget = &"sensor"
	kit.perks = [&"low_profile", &"long_breath", &"soft_soles"]
	_screen._lobby._start.pressed.emit()
	for i in 1200:
		await get_tree().process_frame
		if main.game != null and main.player != null:
			break
	await ticks(30)
	var who: Player = main.player
	var held := [who.weapons[0].data.id, who.weapons[0].data.fitted, who.weapons[1].data.id, who.weapons[1].data.fitted]
	check("in the match: both guns and what is mounted", held == [&"m4a1", [&"red_dot"], &"m1911", [&"silencer"]], held)
	var gear := [who.kit.lethal, who.kit.tactical, who.kit.gadget, who.kit.perks]
	check("in the match: grenades, gadget and perks", gear == [&"sticky", &"smoke", &"sensor", [&"low_profile", &"long_breath", &"soft_soles"]], gear)


## Frames a second with the soldier in the lobby and with the gun turning in the workshop, not held back.
func _speed() -> void:
	Settings.put(&"vsync", false)
	for page: String in ["lobby", "workshop"]:
		if page == "workshop":
			_screen.open_kits(&"primary")
			_screen._kits._press(&"primary_parts")
		await get_tree().create_timer(2.0).timeout
		var from := Time.get_ticks_usec()
		var worst := 0
		var last := from
		for i in 240:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			last = now
		print("%s: %.0f frames a second, worst frame %.0f ms" % [page, 240.0e6 / (last - from), worst / 1000.0])


func _look_at_pages() -> void:
	_screen.show_page(StartScreen.Page.MAIN)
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


func _shot(shot_name: String, wait: int = 40) -> void:
	await _frames(wait)
	if out != "" and DisplayServer.get_name() != "headless":
		await snap(shot_name)
