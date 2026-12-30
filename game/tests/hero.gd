extends TestDriver
## Pictures of the soldier in the lobby, for judging him by eye.
## Run: godot --fixed-fps 60 --resolution 1920x1080 --path game -- --test=hero --out=<folder>
## --guns=m4a1,ak47 one picture a gun; --kits=0,1 one a kit; --film=<gun or kit number> a sheet of the change.

const StartScreen := preload("res://ui/match/start_screen.gd")


func _ready() -> void:
	var args := {}
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--") and "=" in argument:
			args[argument.get_slice("=", 0).trim_prefix("--")] = argument.get_slice("=", 1)
	out = args.get("out", "user://hero")
	DirAccess.make_dir_recursive_absolute(out)
	Loadout.path = "user://hero_test.cfg"
	DirAccess.remove_absolute(Loadout.path)
	Loadout.forget()
	main.open_start_screen()
	main.start_screen.show_page(StartScreen.Page.SETUP)
	await _frames(int(args.get("wait", "150")))
	if args.has("guns"):
		for gun: String in (args.guns as String).split(","):
			Loadout.choose(Arsenal.data(StringName(gun)))
			_dress()
			await _frames(150)
			await _picture(gun)
	if args.has("kits"):
		for kit: String in (args.kits as String).split(","):
			Loadout.select(int(kit))
			_dress()
			await _frames(170)
			await _picture("kit" + kit)
	if args.has("film"):
		var what: String = args.film
		if what.is_valid_int():
			Loadout.select(int(what))
		else:
			Loadout.choose(Arsenal.data(StringName(what)))
		_dress()
		for i in 12:
			await _frames(int(args.get("every", "10")))
			await _picture("film%02d" % i)
	if not args.has("guns") and not args.has("kits") and not args.has("film"):
		await _picture("lobby")
	DirAccess.remove_absolute(Loadout.path)
	finish()


func _dress() -> void:
	main.start_screen.call(&"_show_soldier")


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _picture(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := out.path_join(shot_name + ".jpg")
	get_viewport().get_texture().get_image().save_jpg(path, 0.93)
	print("saved ", path)
