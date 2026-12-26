class_name Puddles
extends Node3D
## Standing water, damp floors and panes of glass that mirror the world. Lay them with
## puddle(), floor_patch(), pane() or by_noise(), then call finish() once.
## Patches near each other share one draw call, and nothing is read from the screen while
## none of them is in view.

enum Kind { PUDDLE, POLISH, GLASS }

const MIRRORED := preload("res://maps/common/puddles.gdshader")
const PLAIN := preload("res://maps/common/puddles_plain.gdshader")
## Patches within one square of this size are drawn together.
const CLUSTER := 14.0
## Past this a puddle is a few dots high and not worth a copy of the screen.
const FAR := 60.0
const STEPS := 8

var material := ShaderMaterial.new()

var _patches: Array[Dictionary] = []
var _random := RandomNumberGenerator.new()
var _now := 0.0
var _steps := PackedVector4Array()
var _next_step := 0
var _views: Array[MultiMeshInstance3D] = []


func _init() -> void:
	_random.seed = 41
	_steps.resize(STEPS)
	_steps.fill(Vector4(0.0, 0.0, -100.0, 0.0))


## A hollow full of water, at.y the ground under it. size is how far it reaches, in metres.
func puddle(at: Vector3, size: Vector2, turn: float = 0.0) -> void:
	_add(Kind.PUDDLE, Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at + Vector3.UP * 0.007), size)


## A damp or polished stretch of floor.
func floor_patch(at: Vector3, size: Vector2, turn: float = 0.0) -> void:
	_add(Kind.POLISH, Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at + Vector3.UP * 0.006), size)


## A pane of glass standing upright, looking along facing (degrees, 0 is +Z).
func pane(at: Vector3, size: Vector2, facing: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(facing)) * Basis(Vector3.RIGHT, PI * 0.5)
	_add(Kind.GLASS, Transform3D(basis, at), size)


## Puddles wherever a noise mask says so, over flat ground: area is x and z, y its height.
func by_noise(area: Rect2, y: float, count: int, size: float, noise_seed: int = 9) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = 0.11
	var random := RandomNumberGenerator.new()
	random.seed = noise_seed
	var placed: Array[Vector2] = []
	for i in count * 30:
		if placed.size() >= count:
			break
		var at := area.position + Vector2(random.randf(), random.randf()) * area.size
		if noise.get_noise_2d(at.x, at.y) < 0.18 or placed.any(func(other: Vector2) -> bool: return other.distance_to(at) < size * 2.0):
			continue
		placed.append(at)
		puddle(Vector3(at.x, y, at.y), Vector2(size, size * random.randf_range(0.6, 1.0)) * random.randf_range(0.6, 1.2), random.randf() * 180.0)


func finish() -> void:
	var edge := MapAtmosphere.noise()
	material.set_shader_parameter(&"edge_noise", edge)
	material.set_shader_parameter(&"ripple_normals", _ripples())
	material.set_shader_parameter(&"steps_at", _steps)
	material.render_priority = -1
	_pick_shader()
	Settings.changed.connect(_on_setting)
	var clusters := {}
	for patch in _patches:
		var at: Vector3 = (patch.where as Transform3D).origin
		var key := Vector2i(floori(at.x / CLUSTER), floori(at.z / CLUSTER))
		if not clusters.has(key):
			clusters[key] = []
		clusters[key].append(patch)
	var quad := PlaneMesh.new()
	quad.size = Vector2(2.0, 2.0)
	for key: Vector2i in clusters:
		var list: Array = clusters[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_custom_data = true
		multi.mesh = quad
		multi.instance_count = list.size()
		for i in list.size():
			var patch: Dictionary = list[i]
			multi.set_instance_transform(i, (patch.where as Transform3D).scaled_local(Vector3(patch.half.x, 1.0, patch.half.y)))
			multi.set_instance_custom_data(i, Color(patch.kind, _random.randf(), 0.0, 0.0))
		var view := MultiMeshInstance3D.new()
		view.multimesh = multi
		view.material_override = material
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.visibility_range_end = FAR
		view.visibility_range_end_margin = 4.0
		add_child(view)
		_views.append(view)


## How full the hollows are (0 to 1), how hard it rains and which way the wind goes.
func weather(rain: float, fill: float, wind: Vector3, lying: float = 0.0) -> void:
	material.set_shader_parameter(&"lying", lying)
	material.set_shader_parameter(&"rain", rain)
	material.set_shader_parameter(&"fill", fill)
	material.set_shader_parameter(&"wind", Vector2(wind.x, wind.z))


## Whether a foot at this spot is in the water.
func wet_at(at: Vector3) -> bool:
	for patch in _patches:
		if patch.kind != Kind.PUDDLE:
			continue
		var local: Vector3 = (patch.where as Transform3D).affine_inverse() * at
		if absf(local.y) < 0.2 and Vector2(local.x / patch.half.x, local.z / patch.half.y).length() < 0.62:
			return true
	return false


## Rings from a footfall or something dropping in.
func disturb(at: Vector3, strength: float = 1.0) -> void:
	_steps[_next_step] = Vector4(at.x, at.z, _now, strength)
	_next_step = (_next_step + 1) % STEPS
	material.set_shader_parameter(&"steps_at", _steps)


## The centres of the puddles, for things that want to happen over water.
func centres() -> PackedVector3Array:
	var out := PackedVector3Array()
	for patch in _patches:
		if patch.kind == Kind.PUDDLE:
			out.append((patch.where as Transform3D).origin)
	return out


func _process(delta: float) -> void:
	_now = fmod(_now + delta, 3600.0)
	material.set_shader_parameter(&"now", _now)


func _add(kind: Kind, where: Transform3D, size: Vector2) -> void:
	_patches.append({"kind": kind, "where": where, "half": size * 0.5})


func _pick_shader() -> void:
	material.shader = MIRRORED if Settings.values.get(&"reflections", true) else PLAIN


func _on_setting(key: StringName) -> void:
	if key == &"reflections":
		_pick_shader()


static var _normals: ImageTexture


## Small round ripples, as a picture of slopes.
static func _ripples() -> ImageTexture:
	if _normals == null:
		var noise := FastNoiseLite.new()
		noise.seed = 17
		noise.frequency = 0.035
		noise.fractal_octaves = 3
		var image := noise.get_seamless_image(128, 128)
		image.convert(Image.FORMAT_RGBA8)
		image.bump_map_to_normal_map(6.0)
		image.generate_mipmaps(true)
		_normals = ImageTexture.create_from_image(image)
	return _normals
