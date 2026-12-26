extends Node
## Short-lived visual effects. Placeholder: does nothing, to be replaced.


func impact(_at: Vector3, _normal: Vector3, _surface: StringName, _direction: Vector3, _collider: Object) -> void:
	pass


func tracer(_from: Vector3, _to: Vector3) -> void:
	pass


## Throw an empty case out of a gun.
func casing(_from: Transform3D, _velocity: Vector3) -> void:
	pass


## Remove marks, cases and puffs.
func clear() -> void:
	pass
