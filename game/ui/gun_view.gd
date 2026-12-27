extends Control
## A slowly turning 3D picture of one gun, under studio light. Drag to turn it.
## Models load in the background. A gun with no model yet shows the plain stand-in.

const Studio := preload("res://ui/gun_studio.gd")
const VIEW_FOV := 22.0
const TURN_SPEED := 0.16
## Extra speed while the gun is seen end on, where there is little to look at.
const HURRY := 1.4
const DRAG_SPEED := 0.01
## The gun is seen from a little above.
const TILT := 0.14
const TILT_MOST := 0.6
## Side on, muzzle to the right.
const SIDE := -PI * 0.5
## Shorter guns than this are not blown up any further, so a pistol still looks small.
const SMALLEST := 0.46
## How many loaded models are kept, newest last.
const KEPT := 8
const ARRIVE := 0.22

var _gun: WeaponData
var _viewport := SubViewport.new()
var _holder := SubViewportContainer.new()
var _camera := Camera3D.new()
var _tilt := Node3D.new()
var _spin := Node3D.new()
var _model := Node3D.new()
## Loaded models, and the ids still on their way.
var _models := {}
var _loading := {}
var _box := AABB()
var _dragging := false
var _stand_in := false
var _tween: Tween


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
	_camera.fov = VIEW_FOV
	_viewport.add_child(_camera)
	_viewport.add_child(_tilt)
	_tilt.add_child(_spin)
	_spin.add_child(_model)
	Studio.air(_viewport)
	_holder.visible = false
	resized.connect(_fit)


func show_gun(gun: WeaponData) -> void:
	if _gun and _gun.key == gun.key and _holder.visible:
		return
	_gun = gun
	_dragging = false
	_tilt.rotation.x = TILT
	_spin.rotation.y = SIDE + 0.5
	_holder.visible = false
	var path := Studio.path_of(gun.id)
	if _models.has(gun.id):
		_build(_models[gun.id] if gun.fitted.is_empty() else Viewmodel.model_for(gun))
	elif path.is_empty():
		_build(Viewmodel.model_for(gun), true)
	elif not _loading.has(gun.id) and ResourceLoader.load_threaded_request(path) == OK:
		_loading[gun.id] = path
	queue_redraw()


## Load a model now. Only for the loading cover, where a wait does not show.
func load_now(id: StringName) -> void:
	var path := Studio.path_of(id)
	if not _models.has(id) and not path.is_empty():
		_keep(id, load(path) as GunModel)


## True once the gun asked for is on show.
func is_settled() -> bool:
	return _gun == null or not _loading.has(_gun.id)


func _keep(id: StringName, model: GunModel) -> void:
	_models[id] = model
	if _models.size() > KEPT:
		_models.erase(_models.keys()[0])


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for id: StringName in _loading.keys():
		var path: String = _loading[id]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_loading.erase(id)
		var model: GunModel = null
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			model = ResourceLoader.load_threaded_get(path) as GunModel
		if model:
			_keep(id, model)
		if _gun and _gun.id == id:
			_build(model if model and _gun.fitted.is_empty() else Viewmodel.model_for(_gun), model == null)
			queue_redraw()
	if not _dragging:
		var off := sin(_spin.rotation.y - SIDE)
		_spin.rotation.y += (TURN_SPEED + HURRY * off * off * off * off) * delta


func _build(model: GunModel, stand_in: bool = false) -> void:
	_stand_in = stand_in
	_box = Studio.dress(_model, model)
	if _box.size == Vector3.ZERO:
		return
	_holder.visible = true
	_fit()
	# The new gun fades up and swings the last little way into place.
	if _tween:
		_tween.kill()
	_holder.modulate.a = 0.0
	_tween = create_tween().set_parallel().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(_holder, ^"modulate:a", 1.0, ARRIVE)
	_spin.rotation.y = SIDE + 0.15
	_tween.tween_property(_spin, ^"rotation:y", SIDE + 0.5, ARRIVE * 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Back the camera off until the gun fits from any side it can turn to.
func _fit() -> void:
	if size.x < 1.0 or size.y < 1.0 or _box.size == Vector3.ZERO:
		return
	var long := maxf(maxf(_box.size.z, _box.size.x), SMALLEST)
	var tall := _box.size.y + long * sin(TILT)
	var up := tan(deg_to_rad(VIEW_FOV) * 0.5)
	var across := up * size.x / size.y
	var distance := maxf(long * 0.5 / across, tall * 0.5 / up) * 1.02
	_camera.position = Vector3(0.0, 0.0, distance + _box.size.x * 0.5)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		_dragging = button.pressed
		if button.pressed and _tween:
			_tween.kill()
			_holder.modulate.a = 1.0
		accept_event()
	var motion := event as InputEventMouseMotion
	if motion and _dragging:
		_spin.rotation.y += motion.relative.x * DRAG_SPEED
		_tilt.rotation.x = clampf(_tilt.rotation.x + motion.relative.y * DRAG_SPEED * 0.6, -TILT_MOST, TILT_MOST)
		accept_event()


## Only words: that a model is coming, or on its way in.
func _draw() -> void:
	if _gun == null:
		return
	var words := ""
	if _loading.has(_gun.id):
		words = "Loading"
	elif _stand_in:
		words = "Model not built yet"
	if not words.is_empty():
		HudStyle.text(self, Vector2(size.x * 0.5, size.y - 8.0), words, 13, Color(HudStyle.DIM, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
