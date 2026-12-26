extends Control
## A slowly turning 3D picture of one gun, in a world of its own. Drag to turn it.
## Models load in the background; until one arrives, or if there is none, a flat outline stands in.

const SHADER := preload("res://weapons/viewmodel/gun.gdshader")
const MODELS := "res://weapons/models/%s.res"
const VIEW_FOV := 24.0
const TURN_SPEED := 0.45
const DRAG_SPEED := 0.01
## The gun is seen from a little above.
const TILT := 0.16
## Shorter guns than this are not blown up any further, so a pistol still looks small.
const SMALLEST := 0.42
## Held in the hand only while loading, so not part of the gun on show.
const HIDDEN_PARTS: Array[StringName] = [&"round"]

var _gun: WeaponData
var _viewport := SubViewport.new()
var _holder := SubViewportContainer.new()
var _camera := Camera3D.new()
var _tilt := Node3D.new()
var _spin := Node3D.new()
var _model := Node3D.new()
var _material := ShaderMaterial.new()
## Loaded models, and the ids still on their way.
var _models := {}
var _loading := {}
var _box := AABB()
var _dragging := false


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	_holder.stretch = true
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_holder)
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_holder.add_child(_viewport)
	_build_stage()
	resized.connect(_fit)


func _build_stage() -> void:
	_camera.fov = VIEW_FOV
	_viewport.add_child(_camera)
	_viewport.add_child(_tilt)
	_tilt.rotation.x = TILT
	_tilt.add_child(_spin)
	_spin.add_child(_model)
	_material.shader = SHADER
	_material.set_shader_parameter(&"view_fov", VIEW_FOV)
	_material.set_shader_parameter(&"depth_scale", 1.0)
	_lamp(Vector3(-35.0, -30.0, 0.0), Color(1.0, 0.95, 0.88), 2.2)
	# From behind, to draw the outline out of the dark backdrop.
	_lamp(Vector3(-15.0, 150.0, 0.0), Color(0.62, 0.75, 0.95), 1.8)
	var air := Environment.new()
	air.background_mode = Environment.BG_CLEAR_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.72, 0.76, 0.82)
	air.ambient_light_energy = 1.3
	var world := WorldEnvironment.new()
	world.environment = air
	_viewport.add_child(world)


func _lamp(turn: Vector3, colour: Color, strength: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = turn
	lamp.light_color = colour
	lamp.light_energy = strength
	_viewport.add_child(lamp)


func show_gun(gun: WeaponData) -> void:
	_gun = gun
	_dragging = false
	# Side on, muzzle to the right, a touch towards the viewer.
	_spin.rotation.y = -PI * 0.5 + 0.35
	_clear()
	if _models.has(gun.id):
		_build(_models[gun.id])
	elif not _loading.has(gun.id) and ResourceLoader.exists(MODELS % gun.id):
		if ResourceLoader.load_threaded_request(MODELS % gun.id) == OK:
			_loading[gun.id] = true
	queue_redraw()


## Load a model now. Only for the loading cover, where a wait does not show.
func load_now(id: StringName) -> void:
	if not _models.has(id) and ResourceLoader.exists(MODELS % id):
		_models[id] = load(MODELS % id)


## True once the gun asked for is on show, or there is nothing to wait for.
func is_settled() -> bool:
	return _gun == null or not _loading.has(_gun.id)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for id: StringName in _loading.keys():
		var path := MODELS % id
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_loading.erase(id)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_models[id] = ResourceLoader.load_threaded_get(path)
			if _gun and _gun.id == id:
				_build(_models[id])
				queue_redraw()
	if not _dragging:
		_spin.rotation.y += TURN_SPEED * delta


func _clear() -> void:
	for part in _model.get_children():
		_model.remove_child(part)
		part.queue_free()
	_holder.visible = false


func _build(model: GunModel) -> void:
	_clear()
	if model == null:
		return
	var first := true
	for key: StringName in model.parts:
		var mesh: Mesh = model.parts[key]
		if mesh == null or key in HIDDEN_PARTS:
			continue
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = _material
		_model.add_child(part)
		_box = mesh.get_aabb() if first else _box.merge(mesh.get_aabb())
		first = false
	if first:
		return
	_model.position = -_box.get_center()
	_holder.visible = true
	_fit()


## Back the camera off until the gun fits from any side it can turn to.
func _fit() -> void:
	if size.x < 1.0 or size.y < 1.0 or _box.size == Vector3.ZERO:
		return
	var long := maxf(maxf(_box.size.z, _box.size.x), SMALLEST)
	var tall := _box.size.y + long * sin(TILT)
	var up := tan(deg_to_rad(VIEW_FOV) * 0.5)
	var across := up * size.x / size.y
	var distance := maxf(long * 0.5 / across, tall * 0.5 / up) * 1.12
	_camera.position = Vector3(0.0, 0.0, distance + _box.size.x * 0.5)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		_dragging = button.pressed
		accept_event()
	var motion := event as InputEventMouseMotion
	if motion and _dragging:
		_spin.rotation.y += motion.relative.x * DRAG_SPEED
		accept_event()


## The stand-in outline, drawn only while there is no model on show.
func _draw() -> void:
	if _holder.visible or _gun == null:
		return
	var centre := size * 0.5
	var unit := minf(size.x / 440.0, size.y / 220.0)
	for shape: PackedVector2Array in _outline(_gun.group):
		var points := PackedVector2Array()
		for p in shape:
			points.append(centre + p * unit)
		draw_colored_polygon(points, Color(HudStyle.DIM, 0.16))
		points.append(points[0])
		draw_polyline(points, Color(HudStyle.DIM, 0.45), 1.5, true)
	var waiting := "LOADING" if _loading.has(_gun.id) else "NO PICTURE"
	HudStyle.text(self, Vector2(centre.x, size.y - 10.0), waiting, 12, HudStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER)


## A rough side view for each group, muzzle to the right, in a 440 by 220 box.
static func _outline(group: WeaponData.Group) -> Array[PackedVector2Array]:
	match group:
		WeaponData.Group.PISTOL:
			return [_shape([-70, -40, 80, -40, 80, -8, 0, -8, -8, 6, -30, 6, -48, 70, -86, 64, -66, -8, -76, -20])]
		WeaponData.Group.LAUNCHER:
			return [_shape([-200, -24, 170, -24, 200, -36, 200, 20, 170, 8, -170, 8, -200, 20]),
				_shape([-20, 8, 4, 8, -6, 62, -30, 58]), _shape([60, 8, 84, 8, 80, 48, 58, 46])]
		WeaponData.Group.SPECIAL:
			return [_shape([-90, -10, 40, -10, 120, -2, 40, 14, -10, 14, -26, 70, -58, 64, -44, 14, -90, 14])]
	var rifle: Array[PackedVector2Array] = [
		_shape([-200, -12, -100, -24, 90, -24, 90, -14, 200, -14, 200, -6, 90, -4, 80, 8, -30, 8, -52, 62, -80, 56, -66, 8, -100, 6, -200, 36]),
		_shape([-10, 8, 26, 8, 40, 66, 6, 72])]
	if group == WeaponData.Group.SNIPER:
		rifle.append(_shape([-70, -52, 70, -52, 70, -34, 30, -34, 30, -24, -30, -24, -30, -34, -70, -34]))
	return rifle


static func _shape(numbers: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, numbers.size(), 2):
		points.append(Vector2(numbers[i], numbers[i + 1]))
	return points
