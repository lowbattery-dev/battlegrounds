class_name HudWidget
extends Control
## Base for one part of the screen display. It covers the whole screen, never takes the mouse,
## and is told which player to read.

var player: Player


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Called when a player appears. It may replace an earlier one.
func bind(new_player: Player) -> void:
	player = new_player


## False after the player has been freed, so parts never read a dead one.
func has_player() -> bool:
	return is_instance_valid(player) and player.is_inside_tree()
