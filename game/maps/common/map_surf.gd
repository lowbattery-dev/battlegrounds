class_name MapSurf
extends Object
## The world's surfaces: which photograph each kind of thing wears, and the materials that
## draw them. The layers are packed by art/world/build_surfaces.gd, in this order.

enum {
	CONCRETE_FLOOR, CONCRETE, CONCRETE_DIRTY, CONCRETE_CRACKED, CINDER, PLASTER, CORRUGATED,
	CORRUGATED_RUST, PAINT, PAINT_CHIPPED, SHUTTER, RUST, STEEL, PLYWOOD, PLANKS, WOOD, GRAVEL,
	DIRT, SAND, GRASS, COAST, ASPHALT, SACK, ROCK, SMOOTH, BOARDS, COUNT
}

const DIR := "res://art/world/"
## Colours the maps have always used, and what they are made of.
const BY_COLOR := [
	["8b9296", CONCRETE], ["5f666b", CONCRETE_DIRTY], ["4a5258", STEEL], ["8e7b5e", WOOD],
	["665849", PLANKS], ["a39072", PLYWOOD], ["93968e", CINDER], ["8a8983", CONCRETE_FLOOR],
	["24282b", SMOOTH], ["8a7a5e", PAINT_CHIPPED], ["4b5344", PAINT_CHIPPED], ["8a4f36", RUST],
	["d8d6cc", PAINT_CHIPPED], ["8f8262", SACK], ["7d6e58", DIRT], ["6d7a4c", GRASS],
	["3f6f8f", PAINT_CHIPPED], ["a96c39", PAINT_CHIPPED], ["2b3238", SMOOTH], ["52565a", ROCK],
	["cfccc0", SMOOTH], ["8c8f7e", BOARDS], ["e8e6dd", PLASTER], ["a8432f", PAINT],
]
## How metallic each layer is; the rest are not at all.
const METAL := {CORRUGATED: 0.45, CORRUGATED_RUST: 0.25, PAINT: 0.2, PAINT_CHIPPED: 0.15, SHUTTER: 0.35,
		RUST: 0.3, STEEL: 0.65}

static var _world: ShaderMaterial
static var _ground: ShaderMaterial
static var _albedo: TextureLayered
static var _normal: TextureLayered
static var _known: Array = []


static func albedo() -> TextureLayered:
	if _albedo == null:
		_albedo = load(DIR + "surfaces_albedo.webp")
		_normal = load(DIR + "surfaces_normal.webp")
	return _albedo


static func noise() -> Texture2D:
	return load(DIR + "noise.res")


static var _wire: ShaderMaterial
static var _picture: Image


## The noise as a picture, for colouring vertices.
static func noise_picture() -> Image:
	if _picture == null:
		_picture = (noise() as Texture2D).get_image()
		_picture.decompress()
	return _picture


static func wire() -> ShaderMaterial:
	if _wire == null:
		_wire = ShaderMaterial.new()
		_wire.shader = load(DIR + "chainlink.gdshader")
		_wire.set_shader_parameter(&"wire", load(DIR + "wire.res"))
	return _wire


## The one material of everything built of solids.
static func world() -> ShaderMaterial:
	if _world == null:
		_world = _make("world.gdshader")
		var metal := PackedFloat32Array()
		metal.resize(COUNT)
		for layer: int in METAL:
			metal[layer] = METAL[layer]
		_world.set_shader_parameter(&"metal_of", metal)
	return _world


static func ground() -> ShaderMaterial:
	if _ground == null:
		_ground = _make("ground.gdshader")
	return _ground


static func _make(shader: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(DIR + shader)
	material.set_shader_parameter(&"albedo_maps", albedo())
	material.set_shader_parameter(&"normal_maps", _normal)
	material.set_shader_parameter(&"noise_map", noise())
	return material


## What a solid wears, told from its collider's surface, its kind and its colour.
static func pick(surface: StringName, metal: bool, color: Color) -> int:
	if _known.is_empty():
		for pair: Array in BY_COLOR:
			_known.append([Color(pair[0] as String), pair[1]])
	var layer := -1
	var best := 0.03
	for pair: Array in _known:
		var c: Color = pair[0]
		var off := Vector3(c.r - color.r, c.g - color.g, c.b - color.b).length_squared()
		if off < best:
			best = off
			layer = pair[1]
	if metal:
		if layer in [RUST, PAINT_CHIPPED, STEEL]:
			return layer
		return PAINT
	if surface == &"wood" and not layer in [WOOD, PLANKS, PLYWOOD, BOARDS, PAINT_CHIPPED, SMOOTH]:
		return WOOD
	if layer >= 0:
		return layer
	match surface:
		&"wood": return WOOD
		&"metal": return PAINT
		&"concrete": return CONCRETE
		&"dirt": return SACK
	return SMOOTH
