class_name Viewmodel
extends Node3D
## The gun and hands on screen. Placeholder: a plain box, to be replaced.

var player: Player


func _ready() -> void:
	player = owner as Player
	if player == null:
		player = get_parent().get_parent().get_parent() as Player
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.05, 0.08, 0.6)
	box.mesh = mesh
	add_child(box)


## Called by the player on every shot. end_point is where the bullet landed.
func on_fired(_shot: int, end_point: Vector3) -> void:
	Fx.tracer(global_position, end_point)


## Called by the player every frame, after the camera has moved.
func update_view(_delta: float) -> void:
	position = Vector3(0.14, -0.14, -0.4).lerp(Vector3(0.0, -0.08, -0.35), player.aim)
