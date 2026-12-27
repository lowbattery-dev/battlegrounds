extends Node
## Small side-on pictures of guns, fitted guns and single parts for the lists. Each is rendered once,
## one at a time, then kept in memory; the plain guns also in user://thumbs so they are never made again.

signal made(key: StringName)

const Studio := preload("res://ui/gun_studio.gd")
const AttachModels := preload("res://weapons/attachments/attach_models.gd")
const FOLDER := "user://thumbs/"
const SIZE := Vector2i(320, 128)
const FOV := 10.0
## Guns shorter than this stay smaller in their picture than long ones.
const SMALLEST := 0.5
## A part is drawn no larger than a thing of this length would be.
const SMALLEST_PART := 0.09
## Raise when the lamps or framing change, so old pictures are made afresh.
const VERSION := 5
## Added to a key for the picture of the part alone.
const ALONE := "~"

static var _cache := {}

## Keys still to be made, first first.
var _queue: Array[StringName] = []
var _busy := false


## The picture, or nothing while it is still to be made. The key is a gun's key.
static func picture(key: StringName) -> Texture2D:
	return _cache.get(key)


## The picture of one part as it looks on this gun.
static func part_picture(gun: StringName, part: StringName) -> Texture2D:
	return _cache.get(_part_key(gun, part))


static func release() -> void:
	_cache.clear()


static func _part_key(gun: StringName, part: StringName) -> StringName:
	return StringName("%s+%s%s" % [String(gun).get_slice("+", 0), part, ALONE])


## True once every picture asked for has been made.
func is_idle() -> bool:
	return not _busy and _queue.is_empty()


## Ask for these, first ones first.
func want(guns: Array[WeaponData]) -> void:
	var keys: Array[StringName] = []
	for gun in guns:
		keys.append(gun.key)
	_ask(keys, true)


## Make these too, after everything already asked for.
func want_later(guns: Array[WeaponData]) -> void:
	var keys: Array[StringName] = []
	for gun in guns:
		keys.append(gun.key)
	_ask(keys, false)


func want_parts(gun: WeaponData, parts: Array[StringName]) -> void:
	var keys: Array[StringName] = []
	for part in parts:
		keys.append(_part_key(gun.id, part))
	_ask(keys, true)


func _ask(keys: Array[StringName], first: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in keys.size():
		var key := keys[keys.size() - 1 - i] if first else keys[i]
		if _cache.has(key):
			continue
		if first:
			_queue.erase(key)
			_queue.push_front(key)
		elif not _queue.has(key):
			_queue.append(key)
	_next()


func _next() -> void:
	# Only while the screen that shows them is open: each one costs a moment.
	if _busy or _queue.is_empty() or not (get_parent() as CanvasItem).is_visible_in_tree():
		return
	_busy = true
	var key: StringName = _queue.pop_front()
	if not _cache.has(key):
		await _make(key)
	_busy = false
	if not _queue.is_empty():
		await get_tree().process_frame
		_next()


func _make(key: StringName) -> void:
	var alone := String(key).ends_with(ALONE)
	var gun := Arsenal.data(StringName(String(key).trim_suffix(ALONE)))
	var path := Studio.path_of(gun.id)
	var keep := not Settings.read_only and not "+" in key
	var stamp := FileAccess.get_modified_time(path) if not path.is_empty() else 0
	var saved := "%s%s_%d_%d.png" % [FOLDER, key, VERSION, stamp]
	# Test runs make their own and leave the player's folder alone.
	if keep and FileAccess.file_exists(saved):
		var old := Image.load_from_file(saved)
		if old:
			_store(key, old)
			return
	# Loaded in the background first, so that the screen does not stop for it.
	if not path.is_empty() and ResourceLoader.load_threaded_request(path) == OK:
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		ResourceLoader.load_threaded_get(path)
	var model := Viewmodel.model_for(gun)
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
	var box := _dress_part(holder, gun, model) if alone else Studio.dress(holder, model)
	var camera := Camera3D.new()
	camera.fov = FOV
	stage.add_child(camera)
	var up := tan(deg_to_rad(FOV) * 0.5)
	var across := up * SIZE.x / SIZE.y
	var least := SMALLEST_PART if alone else SMALLEST
	var distance := maxf(maxf(box.size.z, least) * 0.5 / across, maxf(box.size.y, least * 0.4) * 0.5 / up) * 1.04
	camera.position = Vector3(0.0, 0.0, distance + box.size.x * 0.5)
	Studio.air(stage, 1.7)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := stage.get_texture().get_image()
	stage.queue_free()
	if image == null or image.is_empty():
		return
	if keep:
		DirAccess.make_dir_recursive_absolute(FOLDER)
		image.save_png(saved)
	_store(key, image)


## Only what the part adds to the gun: the things mounted for it, or the magazine it changes. A part that
## changes the gun's own shape is shown as the whole gun.
func _dress_part(holder: Node3D, gun: WeaponData, model: GunModel) -> AABB:
	var carriers: Array = [AttachModels.part_model(&"riser"), AttachModels.part_model(&"sidemount")]
	var pieces := []
	var plain: GunModel = model.plain if model.plain else model
	if model.parts.get(&"magazine") != plain.parts.get(&"magazine"):
		pieces.append([model.parts[&"magazine"], model, Transform3D.IDENTITY])
	for item: Dictionary in model.mounted:
		if item.part not in [&"ub_round", &"leaf"] and item.model not in carriers:
			pieces.append([item.mesh, item.model, item.at])
	if pieces.is_empty() or model.twin or gun.fitted.is_empty():
		return Studio.dress(holder, model)
	var box := AABB()
	for piece: Array in pieces:
		var part := MeshInstance3D.new()
		part.mesh = piece[0]
		part.material_override = Studio.skin_of(piece[1])
		part.transform = piece[2]
		holder.add_child(part)
		var round_it: AABB = part.transform * part.mesh.get_aabb()
		box = round_it if box.size == Vector3.ZERO else box.merge(round_it)
	holder.position = -box.get_center()
	return box


func _store(key: StringName, image: Image) -> void:
	image.generate_mipmaps()
	_cache[key] = ImageTexture.create_from_image(image)
	made.emit(key)
