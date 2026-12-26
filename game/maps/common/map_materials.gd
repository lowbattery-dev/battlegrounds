class_name MapMaterials
## The handful of materials every map shares. Colour comes from the vertices; a soft
## grain texture stops big flat faces from looking dead.

enum Kind { MATTE, METAL, GLOW, SHADE, FOLIAGE }

static var _made := {}
static var _grain: ImageTexture


static func of(kind: Kind) -> StandardMaterial3D:
	if not _made.has(kind):
		_made[kind] = _make(kind)
	return _made[kind]


static func _make(kind: Kind) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.95
	material.metallic_specular = 0.2
	match kind:
		Kind.MATTE:
			_add_grain(material, 0.42)
		Kind.METAL:
			material.roughness = 0.5
			material.metallic = 0.25
			material.metallic_specular = 0.5
			_add_grain(material, 0.6)
		Kind.GLOW:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.albedo_color = Color(1.6, 1.6, 1.6)
		Kind.SHADE:
			# Soft contact darkening painted over the floor around things that stand on it.
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		Kind.FOLIAGE:
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func _add_grain(material: StandardMaterial3D, scale: float) -> void:
	material.albedo_texture = grain()
	material.albedo_color = Color(1.08, 1.08, 1.08)
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * scale


## A small tiling speckle, almost white, made once.
static func grain() -> ImageTexture:
	if _grain == null:
		var noise := FastNoiseLite.new()
		noise.seed = 11
		noise.frequency = 0.035
		noise.fractal_octaves = 4
		noise.fractal_gain = 0.65
		var image := noise.get_seamless_image(128, 128)
		image.convert(Image.FORMAT_L8)
		var bytes := image.get_data()
		for i in bytes.size():
			bytes[i] = clampi(int(236.0 + (bytes[i] - 128) * 0.3), 0, 255)
		image = Image.create_from_data(128, 128, false, Image.FORMAT_L8, bytes)
		image.generate_mipmaps()
		_grain = ImageTexture.create_from_image(image)
	return _grain
