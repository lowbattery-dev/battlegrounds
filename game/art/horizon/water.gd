class_name DrydockHarbour
extends Node3D
## The harbour water round Drydock and its mirror: a second camera under the surface takes the far
## shore and the big things over the water, small and every fourth frame, and the water shows
## that picture upside down. Switches: "reflections" (the mirror) and "water_refraction" (seeing into it).

## What the mirror camera sees: everything put on this render layer.
const MIRRORED_LAYER := 1 << 10
const MIRROR_SCALE := 0.35
## The mirror picture is taken every so many frames; the water lays it where it belongs in between.
const MIRROR_EVERY := 4

var _level := -2.6
var _material := ShaderMaterial.new()
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _frame := 0
## Points on the water; with none of them in the picture the mirror rests.
var _probes := PackedVector3Array()


## land is the island (x and z of its north west corner and its size), level the water's height.
func _init(land: Rect2, level: float, to_sun: Vector3) -> void:
	_level = level
	_material.set_shader_parameter(&"ripples", _ripples())
	_material.set_shader_parameter(&"noise", _noise())
	_material.set_shader_parameter(&"shore", Vector4(land.position.x, land.position.y, land.end.x, land.end.y))
	_material.set_shader_parameter(&"to_sun", to_sun)
	_material.render_priority = -1
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(900, 900)
	sheet.subdivide_width = 16
	sheet.subdivide_depth = 16
	sheet.material = _material
	var sea := MeshInstance3D.new()
	sea.mesh = sheet
	sea.position = Vector3(0, level, 0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	for x in range(-60, 61, 12):
		for z: float in [land.position.y - 3.0, land.position.y - 20.0, land.position.y - 70.0, land.end.y + 4.0]:
			_probes.append(Vector3(x, level, z))
	for z in range(-20, 30, 10):
		for x: float in [land.position.x - 4.0, land.end.x + 4.0]:
			_probes.append(Vector3(x, level, z))


func _ready() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.positional_shadow_atlas_size = 0
	_view.msaa_3d = Viewport.MSAA_DISABLED
	_camera.cull_mask = MIRRORED_LAYER
	_view.add_child(_camera)
	add_child(_view)
	_material.set_shader_parameter(&"mirror", _view.get_texture())
	Settings.changed.connect(_on_setting)
	_switch()


func _on_setting(key: StringName) -> void:
	if key == &"water_refraction" or key == &"reflections":
		_switch()


func _switch() -> void:
	var into: bool = Settings.values.get(&"water_refraction", true)
	_material.shader = preload("res://art/horizon/water.gdshader") if into else preload("res://art/horizon/water_plain.gdshader")
	var on := _mirrors()
	_material.set_shader_parameter(&"mirrored", 1.0 if on else 0.0)
	if not on:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _mirrors() -> bool:
	return Settings.values.get(&"reflections", true) and DisplayServer.get_name() != "headless"


func _process(_delta: float) -> void:
	_frame += 1
	var eye := get_viewport().get_camera_3d()
	if eye == null or not _mirrors() or _frame % MIRROR_EVERY != 0 or not _water_in_view(eye):
		return
	var size := Vector2i(get_viewport().get_visible_rect().size * get_viewport().scaling_3d_scale * MIRROR_SCALE)
	if _view.size != size:
		_view.size = size.max(Vector2i(64, 64))
	# The eye turned over about the water's surface; kept right-handed, so the picture comes out
	# upside down, as the water wants it.
	var seen := eye.global_transform
	var flip := Basis.from_scale(Vector3(1, -1, 1))
	var right := flip * seen.basis.x
	var up := -(flip * seen.basis.y)
	var back := flip * seen.basis.z
	var origin := seen.origin
	origin.y = 2.0 * _level - origin.y
	_camera.global_transform = Transform3D(Basis(right, up, back), origin)
	_camera.fov = eye.fov
	_camera.keep_aspect = eye.keep_aspect
	_camera.near = 1.0
	_camera.far = 600.0
	_material.set_shader_parameter(&"mirror_clip", _camera.get_camera_projection() * Projection(_camera.global_transform.affine_inverse()))
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _water_in_view(eye: Camera3D) -> bool:
	for spot in _probes:
		if eye.is_position_in_frustum(spot):
			return true
	return false


static func _ripples() -> ImageTexture:
	var source := FastNoiseLite.new()
	source.seed = 21
	source.frequency = 0.035
	source.fractal_octaves = 3
	var image := source.get_seamless_image(256, 256)
	image.convert(Image.FORMAT_RGBA8)
	image.bump_map_to_normal_map(9.0)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _noise() -> ImageTexture:
	var channels: Array[Image] = []
	for seeded: int in [3, 8, 13]:
		var source := FastNoiseLite.new()
		source.seed = seeded
		source.frequency = 0.03
		source.fractal_octaves = 4
		channels.append(source.get_seamless_image(256, 256))
	var image := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			image.set_pixel(x, y, Color(channels[0].get_pixel(x, y).r, channels[1].get_pixel(x, y).r, channels[2].get_pixel(x, y).r))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
