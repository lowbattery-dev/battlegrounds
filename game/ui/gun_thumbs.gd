extends Node
## Small side-on pictures of the guns for the armoury's lists. Each is rendered once, one at a
## time, then kept in memory and in user://thumbs so it never has to be made again.

signal made(id: StringName)

const Studio := preload("res://ui/gun_studio.gd")
const FOLDER := "user://thumbs/"
const SIZE := Vector2i(320, 128)
const FOV := 10.0
## Guns shorter than this stay smaller in their picture than long ones.
const SMALLEST := 0.5
## Raise when the lamps or framing change, so old pictures are made afresh.
const VERSION := 2

static var _cache := {}

var _queue: Array[WeaponData] = []
var _busy := false


## The picture, or nothing while it is still to be made.
static func picture(id: StringName) -> Texture2D:
	return _cache.get(id)


static func release() -> void:
	_cache.clear()


## True once every picture asked for has been made.
func is_idle() -> bool:
	return not _busy and _queue.is_empty()


## Ask for these, first ones first.
func want(guns: Array[WeaponData]) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in range(guns.size() - 1, -1, -1):
		var gun := guns[i]
		if not _cache.has(gun.id):
			_queue.erase(gun)
			_queue.push_front(gun)
	_next()


## Make these too, after everything already asked for.
func want_later(guns: Array[WeaponData]) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for gun in guns:
		if not _cache.has(gun.id) and not _queue.has(gun):
			_queue.append(gun)
	_next()


func _next() -> void:
	# Only while the screen that shows them is open: each one costs a moment.
	if _busy or _queue.is_empty() or not (get_parent() as CanvasItem).is_visible_in_tree():
		return
	_busy = true
	var gun: WeaponData = _queue.pop_front()
	if not _cache.has(gun.id):
		await _make(gun)
	_busy = false
	if not _queue.is_empty():
		await get_tree().process_frame
		_next()


func _make(gun: WeaponData) -> void:
	var path := Studio.path_of(gun.id)
	var stamp := FileAccess.get_modified_time(path) if not path.is_empty() else 0
	var saved := "%s%s_%d_%d.png" % [FOLDER, gun.id, VERSION, stamp]
	# Test runs make their own and leave the player's folder alone.
	if not Settings.read_only and FileAccess.file_exists(saved):
		var old := Image.load_from_file(saved)
		if old:
			_store(gun.id, old)
			return
	var model: GunModel = null
	if not path.is_empty() and ResourceLoader.load_threaded_request(path) == OK:
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		model = ResourceLoader.load_threaded_get(path) as GunModel
	if model == null:
		model = Viewmodel.model_for(gun)
	var stage := SubViewport.new()
	stage.size = SIZE
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	var turn := Node3D.new()
	turn.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	stage.add_child(turn)
	var holder := Node3D.new()
	turn.add_child(holder)
	var box := Studio.dress(holder, model, FOV)
	var camera := Camera3D.new()
	camera.fov = FOV
	stage.add_child(camera)
	var up := tan(deg_to_rad(FOV) * 0.5)
	var across := up * SIZE.x / SIZE.y
	var distance := maxf(maxf(box.size.z, SMALLEST) * 0.5 / across, box.size.y * 0.5 / up) * 1.04
	camera.position = Vector3(0.0, 0.0, distance + box.size.x * 0.5)
	Studio.light(stage, 2.2)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := stage.get_texture().get_image()
	stage.queue_free()
	if image == null or image.is_empty():
		return
	if not Settings.read_only:
		DirAccess.make_dir_recursive_absolute(FOLDER)
		image.save_png(saved)
	_store(gun.id, image)


func _store(id: StringName, image: Image) -> void:
	image.generate_mipmaps()
	_cache[id] = ImageTexture.create_from_image(image)
	made.emit(id)
