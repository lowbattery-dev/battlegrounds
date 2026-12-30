extends SubViewport
## A second look into the hall: the mirror (the camera turned over under the floor) or the eye that
## sees what is under the water (the camera itself, showing only that). Half as sharp as the picture.

var camera := Camera3D.new()
var _turned: bool


func _init(turned: bool, shows: int) -> void:
	_turned = turned
	camera.cull_mask = shows
	camera.near = 0.05
	camera.far = 400.0
	add_child(camera)


## Take the place of "eye". Mirrored, the picture comes out left for right, which the shaders undo.
func follow(eye: Camera3D, size_of: Vector2i) -> void:
	if size != size_of:
		size = size_of
	camera.fov = eye.fov
	if not _turned:
		camera.transform = eye.transform
		return
	var over := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	var basis := eye.transform.basis
	camera.transform = Transform3D(Basis(-over.call(basis.x), over.call(basis.y), over.call(basis.z)), over.call(eye.transform.origin))
