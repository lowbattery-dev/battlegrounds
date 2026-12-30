class_name Steam
extends MultiMeshInstance3D
## Steam that stays: from a leaking pipe or a grating (SLOW) or hissing from a valve (HISS).
##   Steam.make(map, at)                                              slow, straight up, 1.5 m
##   Steam.make(map, at, Vector3.RIGHT, 1.2, 1.0, Steam.Kind.HISS)    a jet out of a wall
## It is lit by the map's sun and sky (by shade where the sun does not reach) and by a lamp near
## it, leans with the wind, and is not drawn from far away. One draw call, no script time.

enum Kind { SLOW, HISS }

const Textures := preload("res://fx/textures.gd")
const Outline := preload("res://fx/outline.gd")
const PUFFS := 7
const SEEN_TO := 45.0

var kind: Kind = Kind.SLOW
var way := Vector3.UP
var length := 1.5
var strength := 1.0
## 0 on a cold morning, 1 in hot air, where steam all but disappears.
var warmth := 0.0


static func make(into: Node, at: Vector3, direction: Vector3 = Vector3.UP, reach: float = 1.5, amount: float = 1.0,
		of: Kind = Kind.SLOW) -> Steam:
	var steam := Steam.new()
	steam.way = direction
	steam.length = reach
	steam.strength = amount
	steam.kind = of
	into.add_child(steam)
	steam.global_position = at
	return steam


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = Outline.card()
	multimesh.instance_count = PUFFS + 2
	for i in PUFFS + 2:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(0.0, i * 0.5, 0.0) if i < 2 else
				Color(1.0, (i - 2) / float(PUFFS), fposmod((i - 2) * 0.618, 1.0)))
	custom_aabb = AABB(Vector3.ONE * -(length + 1.0), Vector3.ONE * (length + 1.0) * 2.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = SEEN_TO
	var hiss := kind == Kind.HISS
	var thin := 1.0 - 0.65 * clampf(warmth, 0.0, 1.0)
	var material := ShaderMaterial.new()
	material.shader = preload("res://fx/steam.gdshader")
	material.render_priority = 1
	material.set_shader_parameter(&"column", Textures.LOOPS)
	material.set_shader_parameter(&"outlines", Outline.texture())
	material.set_shader_parameter(&"puffs", Textures.BLAST)
	material.set_shader_parameter(&"way", way.normalized())
	material.set_shader_parameter(&"reach", length * thin)
	material.set_shader_parameter(&"wide", clampf(length * (0.3 if hiss else 0.45), 0.15, 0.9))
	material.set_shader_parameter(&"thick", strength * thin)
	material.set_shader_parameter(&"rate", 2.2 if hiss else 0.35)
	material.set_shader_parameter(&"fps", 30.0 if hiss else 11.0)
	material.set_shader_parameter(&"jet", 1.0 if hiss else 0.0)
	material_override = material
	_light.call_deferred(material)


## Sun and sky as the map has them, and the lamp near by if there is one.
func _light(material: ShaderMaterial) -> void:
	if not is_inside_tree():
		return
	var sun := Color.BLACK
	var sky := Color(0.45, 0.5, 0.6)
	var to_sun := Vector3.UP
	var wind := Vector3(0.2, 0.0, 0.1)
	var atmosphere := get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere
	for node: Node in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		var light := node as DirectionalLight3D
		sun = light.light_color.srgb_to_linear() * light.light_energy
		to_sun = light.global_basis.z.normalized()
		break
	for node: Node in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		var environment := (node as WorldEnvironment).environment
		sky = environment.ambient_light_color.srgb_to_linear() * environment.ambient_light_energy
	if atmosphere != null and atmosphere.weather != null:
		var blow: Vector2 = atmosphere.weather.wind.normalized() * 0.25
		wind = Vector3(blow.x, 0.0, blow.y)
	var from := global_position + way.normalized() * length * 0.6
	var covered := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + to_sun * 40.0, 1))
	var colour := sky * 0.7 + sun * (0.04 if not covered.is_empty() else 0.2)
	for node: Node in get_tree().root.find_children("*", "OmniLight3D", true, false):
		var lamp := node as OmniLight3D
		var near := 1.0 - lamp.global_position.distance_to(from) / maxf(lamp.omni_range, 0.1)
		if lamp.visible and near > 0.0:
			colour += lamp.light_color.srgb_to_linear() * lamp.light_energy * near * 0.35
	material.set_shader_parameter(&"wind", wind)
	material.set_shader_parameter(&"light", Vector3(colour.r, colour.g, colour.b))
