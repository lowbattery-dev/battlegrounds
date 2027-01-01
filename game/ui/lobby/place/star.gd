extends SubViewport
## The star of a page, the soldier or the one gun: drawn as sharp as the screen and with smooth edges on a
## see-through ground. The page lays this over the hall, whose own picture is small and soft.

## What is drawn here and left out of the hall's picture. The lamps and the floor's mirror see it too.
const LAYER := 64

var _camera := Camera3D.new()


func _init(world: World3D, air: Environment) -> void:
	world_3d = world
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var own := air.duplicate() as Environment
	own.background_mode = Environment.BG_CLEAR_COLOR
	_camera.environment = own
	_camera.cull_mask = LAYER
	_camera.near = 0.05
	_camera.far = 20.0
	add_child(_camera)


## Everything seen under "root" belongs to the star.
static func take(root: Node) -> void:
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).layers = LAYER


## Look from where the hall is looked at, or rest when nobody stands there.
func follow(eye: Camera3D, size_of: Vector2i, on: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	if size != size_of:
		size = size_of
	_camera.fov = eye.fov
	_camera.transform = eye.transform
