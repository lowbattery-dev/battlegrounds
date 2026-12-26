class_name SkyHeight
extends Node
## A small picture of the map from straight above: how high the highest thing stands at every
## spot. Rain, snow, leaves and drips use it to know where the sky is open and where the
## ground, roofs and water are. It is drawn once, behind the loading cover, so roofs that
## bullets pass through keep the rain off too.

## Size of one dot of the picture, in metres.
const DOT := 0.25
const QUAD_LAYER := 1 << 19

signal baked

## x and z of the area: the north west corner, then the size.
var area := Rect2(-50.0, -50.0, 100.0, 100.0)
## Height where nothing at all stands, or before the picture is made: the sea or the floor.
var floor_level := 0.0
var texture: ImageTexture
## The same, a value a metre, for reflections: walls are widened so that none is stepped
## over, wires and posts are left out, and anything lower than a person's waist is flat.
var coarse: ImageTexture
var ready_ := false

var _heights := PackedFloat32Array()
var _wide := 1
var _deep := 1


func _init() -> void:
	texture = _flat(0.0)


func _flat(height: float) -> ImageTexture:
	var image := Image.create(2, 2, false, Image.FORMAT_RF)
	image.fill(Color(height, 0.0, 0.0))
	return ImageTexture.create_from_image(image)


func _widen() -> ImageTexture:
	var per := int(1.0 / DOT)
	var wide := ceili(_wide / float(per))
	var deep := ceili(_deep / float(per))
	var out := PackedFloat32Array()
	out.resize(wide * deep)
	var window := PackedFloat32Array()
	for k in deep:
		for i in wide:
			# The cell and a dot round it. A wall crossing it fills a row of dots; an overhead
			# wire or a thin post only a few, so take the sixth highest and they drop out.
			window.clear()
			for z in range(maxi(k * per - 1, 0), mini(k * per + per + 1, _deep)):
				for x in range(maxi(i * per - 1, 0), mini(i * per + per + 1, _wide)):
					window.append(_heights[z * _wide + x])
			window.sort()
			var h := window[maxi(window.size() - 6, 0)]
			out[k * wide + i] = 0.0 if h > -0.1 and h < 0.9 else h
	var image := Image.create_from_data(wide, deep, false, Image.FORMAT_RF, out.to_byte_array())
	return ImageTexture.create_from_image(image)


## Height of the roof, ground or water at this spot.
func at(x: float, z: float) -> float:
	if not ready_:
		return floor_level
	var i := int((x - area.position.x) / DOT)
	var k := int((z - area.position.y) / DOT)
	if i < 0 or k < 0 or i >= _wide or k >= _deep:
		return floor_level
	return _heights[k * _wide + i]


func open_sky(spot: Vector3) -> bool:
	return spot.y + 0.25 >= at(spot.x, spot.z)


## The area as the shaders want it: corner and size.
func rect() -> Vector4:
	return Vector4(area.position.x, area.position.y, area.size.x, area.size.y)


func bake(over: Rect2, below: float) -> void:
	area = over
	floor_level = below
	if DisplayServer.get_name() == "headless":
		baked.emit()
		return
	# Let the map stand up first.
	await get_tree().process_frame
	area.size = area.size.ceil()
	_wide = int(area.size.x / DOT)
	_deep = int(area.size.y / DOT)
	var view := SubViewport.new()
	view.size = Vector2i(_wide, _deep)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.positional_shadow_atlas_size = 0
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = _deep * DOT
	camera.near = 1.0
	camera.far = 90.0
	camera.cull_mask = 0xFFFFF
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	plain.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	camera.environment = plain
	view.add_child(camera)
	camera.current = true
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://fx/weather/height.gdshader")
	material.render_priority = 127
	mesh.material = material
	quad.mesh = mesh
	quad.layers = QUAD_LAYER
	quad.extra_cull_margin = 16000.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	camera.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5),
			Vector3(area.position.x + _wide * DOT * 0.5, 60.0, area.position.y + _deep * DOT * 0.5))
	view.add_child(quad)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	view.queue_free()
	image.convert(Image.FORMAT_RGB8)
	var bytes := image.get_data()
	_heights.resize(_wide * _deep)
	for i in _wide * _deep:
		var code := (bytes[i * 3] - 128) * 128 + bytes[i * 3 + 1] - 128
		var height := code / 256.0 - 16.0
		_heights[i] = height if height > -15.0 else floor_level
	var out := Image.create_from_data(_wide, _deep, false, Image.FORMAT_RF, _heights.to_byte_array())
	texture = ImageTexture.create_from_image(out)
	coarse = _widen()
	ready_ = true
	baked.emit()
