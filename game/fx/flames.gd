class_name Flames
extends MultiMeshInstance3D
## Fire that stays, for maps and missions: a burning barrel, a wreck, a puddle of petrol.
##   Flames.make(map, at)          a barrel's worth (size 1: about 1.3 m of flame)
##   Flames.make(map, at, 2.2)     a burning wreck
##   Flames.make(map, at, 1.4, 9)  a puddle that burns out after nine seconds
## Tongues of simulated flame, black smoke right above and glowing bits in one draw call, and a
## soft light that flickers. Neither is drawn from far away.

const Textures := preload("res://fx/textures.gd")
const TONGUES := 5
const SMOKE := 2
const BITS := 10
const SEEN_TO := 70.0
const LIT_TO := 35.0

var size := 1.0
## Seconds until it dies down and goes, or 0 to burn for ever.
var burns_for := 0.0

var _light := OmniLight3D.new()
var _age := 0.0


static func make(into: Node, at: Vector3, wide: float = 1.0, seconds: float = 0.0) -> Flames:
	var fire := Flames.new()
	fire.size = wide
	fire.burns_for = seconds
	into.add_child(fire)
	fire.global_position = at
	return fire


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = TONGUES + SMOKE + BITS
	for i in multimesh.instance_count:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		var custom := Color(1.0, i * 0.5, 0.3 + i * 0.1)
		if i >= SMOKE and i < SMOKE + TONGUES:
			var k := i - SMOKE
			custom = Color(0.0, (k + 0.5) / TONGUES, fposmod(k * 0.618 + 0.2, 1.0))
		elif i >= SMOKE + TONGUES:
			custom = Color(2.0, fposmod(i * 0.618, 1.0), fposmod(i * 0.381, 1.0))
		# The smoke first, so that the flames are drawn over it.
		multimesh.set_instance_custom_data(i, custom)
	custom_aabb = AABB(Vector3(-4.0, -1.0, -4.0) * size, Vector3(8.0, 8.0, 8.0) * size)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = SEEN_TO
	var material := ShaderMaterial.new()
	material.shader = preload("res://fx/flames.gdshader")
	material.render_priority = 1
	material.set_shader_parameter(&"loops", Textures.LOOPS)
	material.set_shader_parameter(&"size", size)
	var sky: Variant = Fx.puffs.material.get_shader_parameter(&"sky_colour")
	var sun: Variant = Fx.puffs.material.get_shader_parameter(&"sun_colour")
	if sky is Vector3 and sun is Vector3:
		material.set_shader_parameter(&"smoke_light", sky + sun * 0.3)
	material_override = material
	_light.light_color = Color(1.0, 0.52, 0.18)
	_light.omni_range = 3.5 + size * 2.5
	_light.position = Vector3.UP * size * 0.8
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = LIT_TO
	_light.distance_fade_length = 8.0
	add_child(_light)


func _process(delta: float) -> void:
	_age += delta
	var left := 1.0
	if burns_for > 0.0:
		left = clampf((burns_for - _age) / 2.0, 0.0, 1.0)
		if left <= 0.0:
			queue_free()
			return
		scale = Vector3.ONE * (0.4 + 0.6 * left)
		(material_override as ShaderMaterial).set_shader_parameter(&"size", size * (0.3 + 0.7 * left))
	# Three waves that never line up: a flicker, not a pulse.
	var flicker := 1.0 + 0.16 * sin(_age * 11.0) + 0.1 * sin(_age * 23.7) + 0.07 * sin(_age * 41.3)
	_light.light_energy = (1.2 + size * 0.7) * flicker * left
