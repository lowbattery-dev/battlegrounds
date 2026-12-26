extends Node
## Every sound in the game goes through here. Placeholder: silent, to be replaced.


## A rifle shot. local means the player at the keyboard fired it.
func shot(_weapon_id: StringName, _at: Vector3, _local: bool) -> void:
	pass


## A named sound at a place in the world.
func play_at(_sound: StringName, _at: Vector3, _volume_db: float = 0.0) -> void:
	pass


## A named sound with no place: the player's own gun handling, hit ticks, menus.
func play(_sound: StringName, _volume_db: float = 0.0) -> void:
	pass


func footstep(_surface: StringName, _at: Vector3, _loudness: float, _local: bool) -> void:
	pass


func land(_surface: StringName, _at: Vector3, _strength: float) -> void:
	pass


func impact(_surface: StringName, _at: Vector3) -> void:
	pass
