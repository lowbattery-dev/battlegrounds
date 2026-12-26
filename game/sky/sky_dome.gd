class_name SkyDome
extends Node
## Keeps a map's clouds alive: three small dome pictures that take turns, one narrow strip of
## the next one drawn each frame (so the cost never jumps), the wind, and the global values
## the sky and ground shaders read. MapAtmosphere adds it when clouds are switched on.

const MARCH := preload("res://sky/cloud_march.gdshader")
const NOISE := preload("res://sky/cloud_noise.res")
const MAP := preload("res://sky/cloud_map.res")
## Must match cloud_march.gdshader.
const MAP_METRES := 9000.0
const SIZE := Vector2i(1024, 400)
## Frames to draw one whole picture, and so to fade from one to the next.
const STRIPS := 256

var weather: SkyWeather
## Towards the sun.
var sun_way := Vector3(0.0, 0.4, -0.9)

var _views: Array[SubViewport] = []
var _rects: Array[ColorRect] = []
## The wind's travel when each picture was drawn.
var _drawn_at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
## Which picture is leaving, which is arriving, and which is being drawn.
var _order: Array[int] = [0, 1, 2]
var _strip := 0
var _seconds := 0.0
var _seen := DisplayServer.get_name() != "headless"
static var _map_image: Image


func _init(sky_weather: SkyWeather, toward_sun: Vector3) -> void:
	weather = sky_weather
	sun_way = toward_sun.normalized()


func _ready() -> void:
	RenderingServer.global_shader_parameter_set(&"cloud_map", MAP)
	if _seen:
		for i in 3:
			_add_view()
			# The first pictures are drawn whole, behind the loading screen.
			_draw(i, Rect2(Vector2.ZERO, SIZE))
	_publish()


func _exit_tree() -> void:
	clear_shadows()


## Sunlight as usual: for when the clouds are switched off or the map goes away.
static func clear_shadows() -> void:
	RenderingServer.global_shader_parameter_set(&"cloud_shade_at", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set(&"cloud_sun", 1.0)


func textures() -> Array[Texture2D]:
	var all: Array[Texture2D] = []
	for view in _views:
		all.append(view.get_texture())
	return all


## The pictures' viewports, for measuring what they cost.
func viewports() -> Array[SubViewport]:
	return _views


## The picture being drawn this frame.
func drawing() -> SubViewport:
	return _views[_order[2]] if not _views.is_empty() else null


## Jump the wind on by so many seconds (tests use it to pick a moment).
func skip(seconds: float) -> void:
	_seconds += seconds
	for i in _views.size():
		_draw(i, Rect2(Vector2.ZERO, SIZE))
	_strip = 0
	_publish()


func travel() -> Vector2:
	return weather.start + weather.wind * _seconds


## How much of the sun reaches a place on the ground, 0 (under thick cloud) to 1.
func sun_at(place: Vector3) -> float:
	if _map_image == null:
		_map_image = MAP.get_image()
		_map_image.decompress()
	var slope := Vector2(sun_way.x, sun_way.z) / maxf(sun_way.y, 0.05)
	var up_there := Vector2(place.x, place.z) + slope * (_shade_height() - place.y)
	var at := (up_there - travel()) / MAP_METRES * float(_map_image.get_width()) - Vector2(0.5, 0.5)
	var corner := at.floor()
	var part := at - corner
	var x := posmod(int(corner.x), _map_image.get_width())
	var y := posmod(int(corner.y), _map_image.get_height())
	var x1 := (x + 1) % _map_image.get_width()
	var y1 := (y + 1) % _map_image.get_height()
	var there := lerpf(lerpf(_map_image.get_pixel(x, y).r, _map_image.get_pixel(x1, y).r, part.x),
			lerpf(_map_image.get_pixel(x, y1).r, _map_image.get_pixel(x1, y1).r, part.x), part.y)
	var edge := 1.0 - weather.cover
	return 1.0 - smoothstep(edge - 0.02, edge + 0.2, there)


func _shade_height() -> float:
	return weather.base + weather.thickness * 0.2


func _process(delta: float) -> void:
	_seconds += delta
	if _seen:
		# One strip of the next picture.
		var next: int = _order[2]
		if _strip == 0:
			_drawn_at[next] = travel()
			(_rects[next].material as ShaderMaterial).set_shader_parameter(&"drift", _drawn_at[next])
		var wide := float(SIZE.x) / STRIPS
		_rects[next].position = Vector2(_strip * wide, 0.0)
		_rects[next].size = Vector2(wide, SIZE.y)
		_views[next].render_target_update_mode = SubViewport.UPDATE_ONCE
		_strip += 1
		if _strip == STRIPS:
			_strip = 0
			# It has arrived; the one that was leaving is drawn over next.
			_order = [_order[1], _order[2], _order[0]]
	_publish()


func _publish() -> void:
	var blend := Vector3.ZERO
	var share := float(_strip) / STRIPS
	blend[_order[0]] = 1.0 - share
	blend[_order[1]] = share
	var now := travel()
	RenderingServer.global_shader_parameter_set(&"cloud_blend", blend)
	RenderingServer.global_shader_parameter_set(&"cloud_moved_x",
			Vector3(now.x - _drawn_at[0].x, now.x - _drawn_at[1].x, now.x - _drawn_at[2].x))
	RenderingServer.global_shader_parameter_set(&"cloud_moved_z",
			Vector3(now.y - _drawn_at[0].y, now.y - _drawn_at[1].y, now.y - _drawn_at[2].y))
	RenderingServer.global_shader_parameter_set(&"cloud_drift", now)
	var slope := Vector2(sun_way.x, sun_way.z) / maxf(sun_way.y, 0.05)
	var moved := Vector2(fposmod(now.x / MAP_METRES, 1.0), fposmod(now.y / MAP_METRES, 1.0))
	RenderingServer.global_shader_parameter_set(&"cloud_shade_at", Vector4(moved.x, moved.y, 1.0 / MAP_METRES, weather.shade))
	RenderingServer.global_shader_parameter_set(&"cloud_shade_sun",
			Vector4(slope.x, slope.y, _shade_height(), 1.0 - weather.cover))
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		RenderingServer.global_shader_parameter_set(&"cloud_sun", sun_at(camera.global_position))


func _add_view() -> void:
	var view := SubViewport.new()
	view.size = SIZE
	view.disable_3d = true
	view.transparent_bg = true
	view.gui_disable_input = true
	view.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var material := ShaderMaterial.new()
	material.shader = MARCH
	material.set_shader_parameter(&"noise", NOISE)
	material.set_shader_parameter(&"cloud_map", MAP)
	material.set_shader_parameter(&"dome_size", Vector2(SIZE))
	material.set_shader_parameter(&"sun_way", sun_way)
	material.set_shader_parameter(&"cover", weather.cover)
	material.set_shader_parameter(&"base", weather.base)
	material.set_shader_parameter(&"thickness", weather.thickness)
	material.set_shader_parameter(&"density", weather.density)
	for key: StringName in [&"steps", &"cirrus", &"zenith", &"horizon", &"sun_side", &"cloud_sun", &"cloud_sun_power",
			&"cloud_light", &"cloud_dark", &"glow", &"glow_power", &"sky_power"]:
		material.set_shader_parameter(key, weather.get(key))
	var rect := ColorRect.new()
	rect.material = material
	view.add_child(rect)
	add_child(view)
	_views.append(view)
	_rects.append(rect)


func _draw(i: int, part: Rect2) -> void:
	_drawn_at[i] = travel()
	(_rects[i].material as ShaderMaterial).set_shader_parameter(&"drift", _drawn_at[i])
	_rects[i].position = part.position
	_rects[i].size = part.size
	_views[i].render_target_update_mode = SubViewport.UPDATE_ONCE
