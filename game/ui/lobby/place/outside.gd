extends Node3D
## What lies beyond the great doors: the evening sky, the sea, the lighthouse on its rock with its
## turning beam, and the rain.

const SKY := preload("res://ui/lobby/place/sky.gdshader")
const FAR := preload("res://ui/lobby/place/far.gdshader")
const GLOW := preload("res://ui/lobby/place/glow.gdshader")
const RAIN := preload("res://ui/lobby/place/rain.gdshader")
const DROPS := 900

var _lamp := Node3D.new()
var _flare := ShaderMaterial.new()
var _beam := ShaderMaterial.new()
var rain := MultiMeshInstance3D.new()


func build(materials: Array[ShaderMaterial], lighthouse: Vector3) -> void:
	var dome := SphereMesh.new()
	dome.radius = 220.0
	dome.height = 440.0
	dome.flip_faces = true
	_part(dome, _made(SKY, materials), Vector3.ZERO)
	_lighthouse(materials, lighthouse)
	_rain()


func _made(shader: Shader, materials: Array[ShaderMaterial]) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	materials.append(material)
	return material


func _part(mesh: Mesh, material: Material, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(node)
	return node


func _paint(materials: Array[ShaderMaterial], colour: Vector3, glows: float = 0.0) -> ShaderMaterial:
	var material := _made(FAR, materials)
	material.set_shader_parameter(&"colour", colour)
	material.set_shader_parameter(&"glows", glows)
	return material


func _round(top: float, bottom: float, height: float, sides: int = 20) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	return mesh


func _lighthouse(materials: Array[ShaderMaterial], at: Vector3) -> void:
	var foot := Vector3(at.x, 0.0, at.z)
	_part(_rock(), _paint(materials, Vector3(0.16, 0.16, 0.15)), foot)
	var white := _paint(materials, Vector3(1.0, 0.98, 0.92))
	var red := _paint(materials, Vector3(0.75, 0.16, 0.1))
	var dark := _paint(materials, Vector3(0.1, 0.11, 0.12))
	var top := at.y
	_part(_round(1.35, 2.1, top - 4.2), white, foot + Vector3(0.0, 3.0 + (top - 4.2) * 0.5, 0.0))
	_part(_round(1.62, 1.72, 1.6), red, foot + Vector3(0.0, 3.0 + (top - 4.2) * 0.45, 0.0))
	_part(_round(2.0, 1.7, 0.45), dark, foot + Vector3(0.0, top - 0.95, 0.0))
	_part(_round(1.05, 1.05, 1.5, 12), _paint(materials, Vector3(1.0, 0.85, 0.55), 0.9), foot + Vector3(0.0, top, 0.0))
	_part(_round(0.1, 1.45, 1.0), dark, foot + Vector3(0.0, top + 1.25, 0.0))
	# The keeper's house beside it, one window lit.
	var house := BoxMesh.new()
	house.size = Vector3(5.0, 3.0, 3.5)
	_part(house, white, foot + Vector3(4.6, 3.6, 0.5))
	var roof := PrismMesh.new()
	roof.size = Vector3(5.4, 1.7, 3.9)
	_part(roof, red, foot + Vector3(4.6, 5.95, 0.5))
	var window := QuadMesh.new()
	window.size = Vector2(0.7, 0.9)
	_part(window, _paint(materials, Vector3(1.0, 0.6, 0.25), 1.1), foot + Vector3(3.6, 3.7, 2.3))
	_lamp.position = at
	add_child(_lamp)
	_flare.shader = GLOW
	_flare.render_priority = 105
	var flare := QuadMesh.new()
	flare.size = Vector2(22.0, 22.0)
	_part(flare, _flare, at)
	_beam.shader = GLOW
	_beam.render_priority = 105
	_beam.set_shader_parameter(&"round_one", false)
	var blade := QuadMesh.new()
	blade.size = Vector2(90.0, 14.0)
	blade.center_offset = Vector3(45.0, 0.0, 0.0)
	for way in 2:
		var turned := _part(blade, _beam, Vector3.ZERO, _lamp)
		turned.rotation.y = PI * way


## A lump of rock with broken sides, from the noise.
func _rock() -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.frequency = 1.4
	noise.seed = 3
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 48
	ball.rings = 24
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var p := points[i]
		points[i] = Vector3(p.x * 13.0, maxf(p.y, -0.1) * 3.6, p.z * 7.0) * (1.0 + noise.get_noise_3dv(p) * 0.6)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		tool.set_smooth_group(-1)
		tool.add_vertex(points[index])
	tool.generate_normals()
	return tool.commit()


func _rain() -> void:
	var streak := QuadMesh.new()
	streak.size = Vector2(0.008, 0.34)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = streak
	many.instance_count = DROPS
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for i in DROPS:
		var at := Vector3(random.randf_range(-12.0, 8.0), random.randf_range(0.0, 8.5), random.randf_range(-26.0, -13.2))
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	rain.multimesh = many
	var material := ShaderMaterial.new()
	material.shader = RAIN
	material.render_priority = 110
	rain.material_override = material
	rain.custom_aabb = AABB(Vector3(-14.0, -1.0, -28.0), Vector3(24.0, 11.0, 16.0))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)


## The lamp turns once every nine seconds; "facing" is how straight it looks at the boathouse.
func turn(angle: float, facing: float) -> void:
	_lamp.rotation.y = angle - PI * 0.5
	_flare.set_shader_parameter(&"strength", 0.55 + facing * 0.9)
	_beam.set_shader_parameter(&"strength", 0.35 + facing * 0.3)
