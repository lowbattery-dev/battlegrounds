class_name MapMaterials
## The kinds of thing a map is made of, and the two plain materials that are not
## photographs: lamps that glow and soft shade on the floor.

enum Kind { MATTE, METAL, GLOW, SHADE, FOLIAGE }

static var _made := {}


static func of(kind: Kind) -> Material:
	if kind == Kind.MATTE or kind == Kind.METAL or kind == Kind.FOLIAGE:
		return MapSurf.world()
	if not _made.has(kind):
		_made[kind] = _make(kind)
	return _made[kind]


static func _make(kind: Kind) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if kind == Kind.GLOW:
		material.albedo_color = Color(1.6, 1.6, 1.6)
	else:
		# Soft contact darkening painted over the floor around things that stand on it.
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return material
