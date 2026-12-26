extends TestDriver
## Lets someone who is not at the keyboard play the game: it reads commands from files, plays them through the
## real keys and mouse, then stops the clock, saves what is on screen and writes down how things stand.
## Started and talked to by playtest/play.js, which lists the commands.

const KEY_NAMES := {
	"w": KEY_W, "a": KEY_A, "s": KEY_S, "d": KEY_D, "shift": KEY_SHIFT, "space": KEY_SPACE, "c": KEY_C, "ctrl": KEY_CTRL,
	"z": KEY_Z, "r": KEY_R, "f": KEY_F, "v": KEY_V, "g": KEY_G, "1": KEY_1, "2": KEY_2, "b": KEY_B, "t": KEY_T,
	"esc": KEY_ESCAPE, "f1": KEY_F1, "f3": KEY_F3, "enter": KEY_ENTER, "tab": KEY_TAB, "up": KEY_UP, "down": KEY_DOWN,
	"left": KEY_LEFT, "right": KEY_RIGHT, "q": KEY_Q, "x": KEY_X, "3": KEY_3, "4": KEY_4, "5": KEY_5, "6": KEY_6,
}
const BUTTON_NAMES := {"lmb": MOUSE_BUTTON_LEFT, "rmb": MOUSE_BUTTON_RIGHT, "wheelup": MOUSE_BUTTON_WHEEL_UP, "wheeldown": MOUSE_BUTTON_WHEEL_DOWN}
const FILM := Vector2i(480, 270)

var _held := {}
var _mouse := Vector2(640, 360)
var _notes := PackedStringArray()
var _pictures := PackedStringArray()


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.put(&"render_scale", 1.0)
	for argument in OS.get_cmdline_user_args():
		if argument == "--open=menu":
			main.open_start_screen()
		elif argument == "--open=match":
			var setup := MatchSetup.new()
			setup.side = Teams.LANTERN
			await main.start_match(setup)
	await _seconds(1.0)
	var number := 0
	await _answer(number)
	while true:
		number += 1
		var path := out.path_join("%04d.do" % number)
		# The game stands still while the player thinks. An open menu has stopped it already.
		var stopped := get_tree().paused
		get_tree().paused = true
		while not FileAccess.file_exists(path):
			OS.delay_msec(30)
			await get_tree().process_frame
		OS.delay_msec(30)
		get_tree().paused = stopped
		var text := FileAccess.get_file_as_string(path)
		for line in text.split("\n", false):
			if line.strip_edges() == "quit":
				return
			await _do(line.strip_edges())
		await _answer(number)


## Whoever is playing now. In the menus there is nobody.
func _me() -> Player:
	return main.player if is_instance_valid(main.player) else null


func _do(line: String) -> void:
	var words := line.split(" ", false)
	if words.is_empty():
		return
	match words[0]:
		"look":
			await _look(Vector2(float(words[1]), float(words[2])), float(words[3]) if words.size() > 3 else 0.25)
		"hold":
			for key in words[1].split(","):
				_press(key, true)
			await _seconds(float(words[2]))
			for key in words[1].split(","):
				_press(key, false)
			await _seconds(0.03)
		"down":
			for key in words[1].split(","):
				_press(key, true)
		"up":
			for key in words[1].split(","):
				_press(key, false)
		"press":
			for key in words[1].split(","):
				_press(key, true)
			await _seconds(0.06)
			for key in words[1].split(","):
				_press(key, false)
			await _seconds(0.05)
		"wait":
			await _seconds(float(words[1]))
		"move":
			_point(Vector2(float(words[1]), float(words[2])), 0)
			await _seconds(0.1)
		"click":
			_point(Vector2(float(words[1]), float(words[2])), 0)
			await _seconds(0.08)
			_press("lmb", true)
			await _seconds(0.06)
			_press("lmb", false)
			await _seconds(0.15)
		"drag":
			_point(Vector2(float(words[1]), float(words[2])), 0)
			_press("lmb", true)
			var from := _mouse
			for i in 12:
				_point(from.lerp(Vector2(float(words[3]), float(words[4])), (i + 1) / 12.0), MOUSE_BUTTON_MASK_LEFT)
				await _seconds(0.02)
			_press("lmb", false)
			await _seconds(0.1)
		"warp":
			if _me():
				_me().teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(float(words[4]) if words.size() > 4 else 0.0)),
						Vector3(float(words[1]), float(words[2]), float(words[3]))))
			await _seconds(0.4)
		"shot":
			await _picture(words[1] if words.size() > 1 else "shot")
		"film":
			await _film(float(words[1]), int(words[2]) if words.size() > 2 else 8, " ".join(words.slice(3)))
		_:
			_notes.append("unknown command: " + line)


## Keys go in as real events, so menus and the game get them exactly as from a keyboard.
func _press(key: String, on: bool) -> void:
	key = key.to_lower()
	if on:
		_held[key] = true
	else:
		_held.erase(key)
	if BUTTON_NAMES.has(key):
		var click := InputEventMouseButton.new()
		click.button_index = BUTTON_NAMES[key]
		click.pressed = on
		click.position = _mouse
		click.global_position = _mouse
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if on and key == "lmb" else 0
		Input.parse_input_event(click)
	elif KEY_NAMES.has(key):
		var event := InputEventKey.new()
		event.physical_keycode = KEY_NAMES[key]
		event.keycode = KEY_NAMES[key]
		event.pressed = on
		Input.parse_input_event(event)
	else:
		_notes.append("unknown key: " + key)


func _point(at: Vector2, mask: int) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.relative = at - _mouse
	event.button_mask = mask
	_mouse = at
	Input.parse_input_event(event)


func _look(degrees: Vector2, seconds: float) -> void:
	var steps := maxi(int(seconds * 60.0), 1)
	for i in steps:
		if _me():
			_me().look(degrees / steps)
		await get_tree().process_frame


func _seconds(length: float) -> void:
	for i in maxi(roundi(length * 60.0), 1):
		await get_tree().process_frame


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := out.path_join("%s.png" % name.validate_filename())
	get_viewport().get_texture().get_image().save_png(path)
	_pictures.append(path)


## Many small pictures on one sheet, while the rest of the line's commands run ("film 2 8 hold lmb 0.5").
func _film(length: float, rate: int, meanwhile: String) -> void:
	var frames: Array[Image] = []
	if meanwhile:
		for part in meanwhile.split(";", false):
			_do(part.strip_edges())
	for i in roundi(length * rate):
		await _seconds(1.0 / rate)
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.resize(FILM.x, FILM.y, Image.INTERPOLATE_BILINEAR)
		frames.append(image)
	var columns := 4
	var sheet := Image.create(FILM.x * columns, FILM.y * ceili(frames.size() / float(columns)), false, Image.FORMAT_RGB8)
	for i in frames.size():
		sheet.blit_rect(frames[i], Rect2i(Vector2i.ZERO, FILM), Vector2i(i % columns, i / columns) * FILM)
	var path := out.path_join("film_%d.png" % Time.get_ticks_msec())
	sheet.save_png(path)
	_pictures.append(path)


func _answer(number: int) -> void:
	await _picture("%04d" % number)
	var state := {
		"paused_menu": get_tree().paused, "holding": _held.keys(), "pictures": _pictures, "notes": _notes,
		"fps": Engine.get_frames_per_second(), "draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
	}
	if _me():
		state.merge(_about(_me()))
	var game: Match = main.game
	if is_instance_valid(game):
		state.match = {"phase": Match.Phase.keys()[game.phase], "lantern": game.scores[Teams.LANTERN], "corvane": game.scores[Teams.CORVANE],
			"seconds_left": roundi(game.time_left()), "you": "%d kills, %d deaths" % [game.player.kills, game.player.deaths],
			"standing": [game.fighters.filter(func(f: Fighter) -> bool: return not f.down and f.team == Teams.LANTERN).size(),
					game.fighters.filter(func(f: Fighter) -> bool: return not f.down and f.team == Teams.CORVANE).size()]}
	_pictures = PackedStringArray()
	_notes = PackedStringArray()
	var file := FileAccess.open(out.path_join("%04d.tmp" % number), FileAccess.WRITE)
	file.store_string(JSON.stringify(state))
	file.close()
	DirAccess.rename_absolute(out.path_join("%04d.tmp" % number), out.path_join("%04d.json" % number))


func _about(player: Player) -> Dictionary:
	var gun := player.weapon
	return {
		"at": [snappedf(player.global_position.x, 0.01), snappedf(player.global_position.y, 0.01), snappedf(player.global_position.z, 0.01)],
		"heading": snappedf(player.yaw, 0.1), "pitch": snappedf(player.pitch, 0.1), "speed": snappedf(Vector2(player.velocity.x, player.velocity.z).length(), 0.1),
		"on_ground": player.on_ground, "stance": ["standing", "crouched", "lying"][clampi(roundi(player.level), 0, 2)],
		"gun": gun.data.display_name, "rounds": gun.ammo, "spare": gun.reserve, "gun_state": Weapon.State.keys()[gun.state], "aim": snappedf(player.aim, 0.01),
		"health": player.health.current, "down": player.down,
	}
