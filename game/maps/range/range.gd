extends Node3D
## The test range. Placeholder: a floor and a few blocks, to be replaced.


func _ready() -> void:
	_block(Vector3(0, -0.5, 0), Vector3(120, 1, 120))
	_block(Vector3(0, 2, -30), Vector3(20, 4, 1))
	for i in 6:
		_block(Vector3(6, 0.15 + i * 0.3, -4.0 - i * 0.35), Vector3(2, 0.3, 0.35))
	_block(Vector3(6, 0.9, -7.5), Vector3(2, 1.8, 3))
	_block(Vector3(-5, 0.6, -5), Vector3(2, 1.2, 2))
	_block(Vector3(-8, 0.8, -5), Vector3(2, 1.6, 2))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 40, 0)
	add_child(sun)


func _block(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	body.add_child(view)
	add_child(body)
	body.global_position = at
