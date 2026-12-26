class_name LightShaft
extends Node3D
## A beam of light with drifting dust from a window or hatch into a dark room. Put the node
## at the middle of the opening, turned so that its +Z points into the room, and add it:
##   var beam := LightShaft.new(Vector2(1.1, 0.6), 6.5, -atmosphere.sun_way())
##   beam.position = Vector3(27.86, 2.35, 5.6)
##   beam.rotation.y = -PI * 0.5
##   map.add_child(beam)
## It costs only the pixels it covers, and dims when a cloud crosses the sun.

const SHAFT := preload("res://sky/light_shaft.gdshader")
const DUST := preload("res://sky/shaft_dust.gdshader")
const NOISE := preload("res://sky/cloud_noise.res")
const SPECKS := 90

## Width and height of the opening.
var opening: Vector2
## How far into the room the light reaches, measured straight in from the opening.
var reach: float
## The way the light travels, in world terms.
var way: Vector3
var colour: Color
var strength: float
## Also draw the bright opening itself, for a wall that has no hole in it.
var pane := false


func _init(size: Vector2, length: float, travels: Vector3, light: Color = Color("ffdcae"), power: float = 0.55) -> void:
	opening = size
	reach = length
	way = travels.normalized()
	colour = light
	strength = power


func _ready() -> void:
	var local := global_basis.orthonormalized().inverse() * way
	# A beam that barely enters would lean without end.
	var into := maxf(local.z, 0.2)
	var lean := Vector2(local.x, local.y) / into
	var deep := reach * into
	var material := ShaderMaterial.new()
	material.shader = SHAFT
	material.set_shader_parameter(&"noise", NOISE)
	material.set_shader_parameter(&"strength", strength)
	var dust := ShaderMaterial.new()
	dust.shader = DUST
	for both: ShaderMaterial in [material, dust]:
		both.set_shader_parameter(&"colour", colour)
		both.set_shader_parameter(&"opening", opening)
		both.set_shader_parameter(&"deep", deep)
		both.set_shader_parameter(&"lean", lean)
	var box := MeshInstance3D.new()
	box.mesh = _box(lean, deep)
	box.material_override = material
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(box)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.012, 0.012)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = SPECKS
	for i in SPECKS:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	var specks := MultiMeshInstance3D.new()
	specks.multimesh = many
	specks.material_override = dust
	specks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	specks.custom_aabb = box.mesh.get_aabb()
	add_child(specks)
	if pane:
		var glass := QuadMesh.new()
		glass.size = opening
		var bright := StandardMaterial3D.new()
		bright.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bright.albedo_color = colour.lerp(Color.WHITE, 0.4)
		bright.disable_fog = true
		bright.cull_mode = BaseMaterial3D.CULL_DISABLED
		glass.material = bright
		var view := MeshInstance3D.new()
		view.mesh = glass
		view.position.z = 0.01
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)


## The leaning box, its faces turned outwards.
func _box(lean: Vector2, deep: float) -> ArrayMesh:
	var corners: Array[Vector3] = []
	for z: float in [0.0, deep]:
		for y: float in [-0.5, 0.5]:
			for x: float in [-0.5, 0.5]:
				corners.append(Vector3(x * opening.x + lean.x * z, y * opening.y + lean.y * z, z))
	var middle := Vector3(lean.x * deep * 0.5, lean.y * deep * 0.5, deep * 0.5)
	var points := PackedVector3Array()
	for face: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		for tri: Array in [[0, 1, 2], [0, 2, 3]]:
			var a := corners[face[tri[0]]]
			var b := corners[face[tri[1]]]
			var c := corners[face[tri[2]]]
			# The engine takes clockwise as the front.
			if (b - a).cross(c - a).dot((a + b + c) / 3.0 - middle) > 0.0:
				var keep := b
				b = c
				c = keep
			points.append_array(PackedVector3Array([a, b, c]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
