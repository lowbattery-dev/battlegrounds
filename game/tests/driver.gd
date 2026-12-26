class_name TestDriver
extends Node
## Base for test runs: drives the player like a robot and takes screenshots.
## Screenshots go to the folder given with --out=.

var main: Node
var player: Player
var out: String = ""


func _ready() -> void:
	player = main.player
	player.scripted = true
	seed(7)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out)
	await _run()
	finish()


func _run() -> void:
	pass


func finish(code: int = 0) -> void:
	get_tree().quit(code)


func ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## Hold exactly these buttons, and push the stick (x right, y forward).
func hold(buttons: Array, move: Vector2 = Vector2.ZERO) -> void:
	player.script_move = move
	for key: Variant in player.script_buttons.keys():
		if not str(key).begins_with("_"):
			player.script_buttons[key] = false
	for key: StringName in buttons:
		player.script_buttons[key] = true


## Put the player somewhere. facing is degrees, 0 looks along -Z.
func place_at(at: Vector3, facing: float = 0.0, pitch: float = 0.0) -> void:
	hold([])
	player.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(facing)), at))
	player.pitch = pitch
	await ticks(45)


## Save what is on screen as a PNG.
func snap(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := out.path_join(shot_name + ".png")
	image.save_png(path)
	print("saved ", path)
