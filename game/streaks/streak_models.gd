class_name StreakModels
extends Object
## The things the rewards use, modelled by art/streaks/build.py: paint and shade are in their corner
## colours, grime and wear come from one shared surface in the shader.

const FOLDER := "res://streaks/models/%s.glb"
const PAINT := preload("res://streaks/paint.gdshader")
const HELD := preload("res://streaks/held.gdshader")
const ALL: Array[StringName] = [&"heli", &"jet", &"canister", &"shell", &"drone", &"sentry", &"buggy",
	&"crate", &"chute", &"handset", &"tablet"]
const GLASS_COLOUR := Color(0.035, 0.05, 0.06)

static var _paint: ShaderMaterial
static var _held: ShaderMaterial
static var _glass: StandardMaterial3D
static var _scenes := {}


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = PAINT
		_paint.set_shader_parameter(&"grime", grime())
	return _paint


static func held_skin() -> ShaderMaterial:
	if _held == null:
		_held = ShaderMaterial.new()
		_held.shader = HELD
		_held.set_shader_parameter(&"grime", grime())
	return _held


## Blotches and fine grain, made once: dirt and uneven paint.
static func grime() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 47
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.02
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.62
	var picture := NoiseTexture2D.new()
	picture.width = 512
	picture.height = 512
	picture.seamless = true
	picture.generate_mipmaps = true
	picture.noise = noise
	return picture


static func glass() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = GLASS_COLOUR
		_glass.roughness = 0.06
		_glass.metallic = 0.35
	return _glass


## A model to stand in the world. Parts named "glass..." are glazed; parts named "lamp..." glow.
static func make(name: StringName) -> Node3D:
	if not _scenes.has(name):
		_scenes[name] = load(FOLDER % name)
	var out := (_scenes[name] as PackedScene).instantiate() as Node3D
	for node: MeshInstance3D in out.find_children("*", "MeshInstance3D", true, false):
		if String(node.name).begins_with("glass"):
			node.material_override = glass()
		elif String(node.name).begins_with("lamp"):
			var glow := StandardMaterial3D.new()
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow.albedo_color = Color(1.0, 0.16, 0.08)
			node.material_override = glow
		else:
			node.material_override = paint()
	return out


## The one mesh of a small model, for the hand.
static func mesh(name: StringName) -> Mesh:
	var whole := make(name)
	var found := whole.find_children("*", "MeshInstance3D", true, false)
	var out: Mesh = (found[0] as MeshInstance3D).mesh
	whole.free()
	return out
