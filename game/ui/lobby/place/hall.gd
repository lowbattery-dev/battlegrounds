extends Node3D
## The boathouse's geometry (art/lobby/hall.py made it) with its materials, loaded in the background
## so that the menu answers at once.

const ART := "res://art/lobby/"
const HALL := preload("res://ui/lobby/place/hall.gdshader")
const FLOOR := preload("res://ui/lobby/place/floor.gdshader")
const MAPS := {"albedo": &"albedo_map", "normal": &"normal_map", "orm": &"orm_map", "rough_map": &"rough_map", "glow": &"glow_map"}
## Visual layers: what the mirror and the water's camera each leave out. The many small objects are
## left out of the mirror: in a puddle they are a smear, and they cost the most to draw.
const ON_FLOOR := 2
const UNDER_WATER := 4
const SMALL_THINGS := 32

## Everything hall.py wrote down: surfaces, lamps and places.
var meta: Dictionary
var floor_material: ShaderMaterial
var floor_mesh: MeshInstance3D
var light_picture: Texture2D
var _paths: PackedStringArray = []


func _init() -> void:
	meta = JSON.parse_string(FileAccess.get_file_as_string(ART + "hall.json"))
	_paths = [ART + "hall.glb", ART + "light.png"]
	for row: Dictionary in (meta.materials as Dictionary).values():
		for key: String in MAPS:
			if row.has(key) and ART + "tex/" + row[key] not in _paths:
				_paths.append(ART + "tex/" + row[key])
	for path in _paths:
		ResourceLoader.load_threaded_request(path)


## True once everything has arrived and stands in place. Call each frame until then.
func poll(materials: Array[ShaderMaterial]) -> bool:
	for path in _paths:
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	var loaded := {}
	for path in _paths:
		loaded[path] = ResourceLoader.load_threaded_get(path)
	light_picture = loaded[ART + "light.png"]
	var scene: Node = (loaded[ART + "hall.glb"] as PackedScene).instantiate()
	add_child(scene)
	var made := {}
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var group := String(mesh.name)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if group == "floor":
			mesh.layers = ON_FLOOR
			floor_mesh = mesh
		elif group == "under":
			mesh.layers = UNDER_WATER
		elif group == "props":
			mesh.layers = SMALL_THINGS
		var baked := group in ["floor", "arch", "under"]
		for i in mesh.mesh.get_surface_count():
			var surface: String = mesh.mesh.surface_get_material(i).resource_name
			var key := "%s %s" % [surface, "floor" if group == "floor" else str(baked)]
			if not made.has(key):
				made[key] = _material(surface, baked, group == "floor", loaded)
				materials.append(made[key])
			mesh.set_surface_override_material(i, made[key])
		if group == "floor":
			floor_material = made["floor floor"]
		elif group == "fore":
			mesh.name = "Fore"
	return true


func _material(surface: String, baked: bool, floor_of: bool, loaded: Dictionary) -> ShaderMaterial:
	var row: Dictionary = meta.materials[surface]
	var made := ShaderMaterial.new()
	made.shader = FLOOR if floor_of else HALL
	for key: String in MAPS:
		if row.has(key):
			made.set_shader_parameter(MAPS[key], loaded[ART + "tex/" + row[key]])
	var tint: Array = row.tint
	made.set_shader_parameter(&"tint", Vector3(tint[0], tint[1], tint[2]))
	made.set_shader_parameter(&"rough_scale", row.rough)
	# A scan says itself where it is metal; a tiled surface is as metal as its row says.
	made.set_shader_parameter(&"metal", row.metal if float(row.metal) > 0.0 else (1.0 if row.has("orm") else 0.0))
	made.set_shader_parameter(&"emit", row.emit)
	made.set_shader_parameter(&"from_picture", baked)
	made.set_shader_parameter(&"painted", surface == "stone")
	made.set_shader_parameter(&"light_map", light_picture)
	made.set_shader_parameter(&"light_range", meta.range)
	return made


## The lamps that glint, as the shaders want them: where, and how bright at one metre.
func lamps(count: int) -> Array:
	var at := PackedVector3Array()
	var power := PackedVector3Array()
	var rows: Array = (meta.lamps as Array).filter(func(row: Dictionary) -> bool: return row.glint)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _weight(a) > _weight(b))
	for i in count:
		var row: Dictionary = rows[i] if i < rows.size() else {"at": [0, -50, 0], "colour": [0, 0, 0], "watts": 0.0}
		at.append(Vector3(row.at[0], row.at[1], row.at[2]))
		power.append(Vector3(row.colour[0], row.colour[1], row.colour[2]) * float(row.watts) / (4.0 * PI * PI))
	return [at, power]


## How much a lamp matters to what the pages look at: its strength, over its distance from the middle.
func _weight(row: Dictionary) -> float:
	var away := Vector3(row.at[0], row.at[1], row.at[2]).distance_to(Vector3(0.0, 1.0, -3.0))
	return float(row.watts) / (4.0 + away * away)


## The baked light on the floor at this spot, for the small things lying on it.
class FloorLight:
	var _corners := PackedVector3Array()
	var _uvs := PackedVector2Array()
	var _image: Image
	var _range := 4.0

	func _init(mesh: MeshInstance3D, picture: Texture2D, light_range: float) -> void:
		_range = light_range
		_image = picture.get_image()
		if _image.is_compressed():
			_image.decompress()
		for i in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(i)
			for index: int in arrays[Mesh.ARRAY_INDEX]:
				_corners.append(mesh.global_transform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[index])
				_uvs.append((arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)[index])

	## The light here, or nothing if this is not floor.
	func at(spot: Vector2) -> Color:
		for i in range(0, _corners.size(), 3):
			var a := Vector2(_corners[i].x, _corners[i].z)
			var b := Vector2(_corners[i + 1].x, _corners[i + 1].z)
			var c := Vector2(_corners[i + 2].x, _corners[i + 2].z)
			if not Geometry2D.point_is_inside_triangle(spot, a, b, c):
				continue
			var whole := (b - a).cross(c - a)
			var u := (spot - a).cross(c - a) / whole
			var v := (b - a).cross(spot - a) / whole
			var uv := _uvs[i] + (_uvs[i + 1] - _uvs[i]) * u + (_uvs[i + 2] - _uvs[i]) * v
			var stored := _image.get_pixelv(Vector2i(uv * Vector2(_image.get_size() - Vector2i.ONE)))
			return Color(stored.r * stored.r * _range, stored.g * stored.g * _range, stored.b * stored.b * _range)
		return Color(0.0, 0.0, 0.0, 0.0)
