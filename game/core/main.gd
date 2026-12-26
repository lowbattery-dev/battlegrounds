extends Node
## Starts the game: loads the map, puts the player in it, adds the screen display.

const PLAYER := preload("res://player/player.tscn")
const HUD := preload("res://ui/hud.tscn")
## On the range nobody stays dead for long.
const BACK_AFTER := 2.2

var map: Node3D
var player: Player


func _ready() -> void:
	var seen := DisplayServer.get_name() != "headless"
	var cover := LoadingCover.new()
	add_child(cover)
	if seen:
		# Let the cover reach the screen before the slow part starts.
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	var hud := HUD.instantiate()
	add_child(hud)
	map = (load("res://maps/range/range.tscn") as PackedScene).instantiate()
	add_child(map)
	player = PLAYER.instantiate()
	add_child(player)
	player.teleport((map.get_node("PlayerSpawn") as Node3D).global_transform)
	player.fell.connect(_on_player_fell)
	# The range never runs out.
	for gun in player.weapons:
		gun.infinite_reserve = true
	player.infinite_grenades = true
	if seen:
		await cover.rehearse(player, hud)
	cover.lift()
	player.weapon.raise()
	var testing := false
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--test="):
			testing = true
			get_window().unfocusable = true
			# Test runs live in res://tests and drive the player themselves.
			var test: Node = (load("res://tests/%s.gd" % argument.trim_prefix("--test=")) as GDScript).new()
			test.set(&"main", self)
			add_child(test)
	if not testing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_player_fell(_hit: HitInfo) -> void:
	await get_tree().create_timer(BACK_AFTER, false).timeout
	if is_instance_valid(player) and player.down:
		player.revive((map.get_node("PlayerSpawn") as Node3D).global_transform)
