extends Node
## Starts the game: loads the map, puts the player in it, adds the screen display.

const PLAYER := preload("res://player/player.tscn")
const HUD := preload("res://ui/hud.tscn")

var map: Node3D
var player: Player


func _ready() -> void:
	add_child(HUD.instantiate())
	map = (load("res://maps/range/range.tscn") as PackedScene).instantiate()
	add_child(map)
	player = PLAYER.instantiate()
	add_child(player)
	player.teleport((map.get_node("PlayerSpawn") as Node3D).global_transform)
	player.weapon.infinite_reserve = true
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
