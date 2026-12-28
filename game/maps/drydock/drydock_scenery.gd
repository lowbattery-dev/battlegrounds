class_name DrydockScenery
extends Object
## The moving things of the yard and what surrounds it: the harbour water, the middle distance and
## the far shore (art/horizon), gulls, steam, sparks and dust in the light shafts.

const WATER := -2.6
## Where a gull can sit: bollards of the far quay, lamps over the side quays, a roof.
const PERCHES: Array[Vector3] = [
	Vector3(-23.0, 0.19, -69.6), Vector3(-7.0, 0.19, -69.6), Vector3(9.0, 0.19, -69.6), Vector3(25.0, 0.19, -69.6),
	Vector3(38.45, 6.47, 4.0), Vector3(-38.45, 6.47, -12.0), Vector3(40.4, 0.4, -6.4), Vector3(-40.4, 0.4, 7.2),
]


static func build(map: Drydock) -> void:
	_water(map)
	DrydockMiddle.build(map, WATER)
	DrydockFar.build(map, DrydockLight.sun_bearing(), WATER)
	_gulls(map)
	_shafts(map)
	_beams(map)
	_motes(map)
	_puffs(map, Vector3(14.6, -1.5, -7.6), Color(0.75, 0.74, 0.76, 0.14), 0.5, 1.6, 5.0, 14)
	_puffs(map, Vector3(-9.6, 3.4, 12.0), Color(0.8, 0.76, 0.74, 0.12), 0.4, 1.3, 4.0, 12)
	_sparks(map, Vector3(-1.75, 1.07, 9.3))


static func _water(map: Drydock) -> void:
	var bearing := deg_to_rad(DrydockLight.sun_bearing())
	var up := deg_to_rad(DrydockLight.SUN_HEIGHT)
	var to_sun := Vector3(sin(bearing) * cos(up), sin(up), -cos(bearing) * cos(up))
	var sea := DrydockHarbour.new(Rect2(-40.9, -22.0, 81.8, 53.9), WATER, to_sun)
	sea.name = "Water"
	map.add_child(sea)



## Gulls wheeling over the water and the roofs; some come down now and then to sit on a bollard or
## a lamp.
static func _gulls(map: Drydock) -> void:
	var mesh := _gull_mesh()
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/world/gull.gdshader")
	mesh.surface_set_material(0, material)
	var many := _multi(mesh, 9 + PERCHES.size(), true)
	var random := RandomNumberGenerator.new()
	random.seed = 6
	for i in many.multimesh.instance_count:
		var at: Vector3 = [Vector3(-20, 16, -40), Vector3(10, 22, -30), Vector3(50, 18, 10)][i % 3]
		at += Vector3(random.randf_range(-6, 6), random.randf_range(-2, 4), random.randf_range(-6, 6))
		var data := Color(random.randf(), 0, 0, 0)
		if i >= 9:
			var perch: Vector3 = PERCHES[i - 9]
			at = perch + Vector3(random.randf_range(-6, 6), random.randf_range(7, 12), random.randf_range(-6, 6))
			data = Color(data.r, perch.x - at.x, perch.y - at.y, perch.z - at.z)
		many.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		many.multimesh.set_instance_custom_data(i, data)
	many.extra_cull_margin = 60.0
	many.name = "Gulls"
	map.add_child(many)


## A gull: a spindle of a body with head and fanned tail, and wings cranked at the wrist.
static func _gull_mesh() -> ArrayMesh:
	var points := PackedVector3Array()
	var nose := Vector3(0, 0.01, -0.27)
	var tail := Vector3(0, 0, 0.17)
	var ring := [Vector3(0.055, 0, -0.06), Vector3(0, 0.05, -0.07), Vector3(-0.055, 0, -0.06), Vector3(0, -0.05, -0.05)]
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		points.append_array([nose, a, b, tail, b, a])
	points.append_array([tail + Vector3(0, 0, -0.04), Vector3(0.07, 0, 0.27), Vector3(-0.07, 0, 0.27)])
	for side: float in [-1.0, 1.0]:
		var root_front := Vector3(0.04 * side, 0.02, -0.11)
		var root_back := Vector3(0.04 * side, 0.01, 0.04)
		var wrist_front := Vector3(0.34 * side, 0.02, -0.15)
		var wrist_back := Vector3(0.33 * side, 0.01, -0.02)
		var tip := Vector3(0.74 * side, 0.0, 0.04)
		points.append_array([root_front, wrist_front, wrist_back, root_front, wrist_back, root_back, wrist_front, tip, wrist_back])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _multi(mesh: Mesh, count: int, custom: bool = false) -> MultiMeshInstance3D:
	var view := MultiMeshInstance3D.new()
	view.multimesh = MultiMesh.new()
	view.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	view.multimesh.use_custom_data = custom
	view.multimesh.mesh = mesh
	view.multimesh.instance_count = count
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view


## Soft bars of light under the hull's hatches and the glass in the shed roofs.
static func _shafts(map: Drydock) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://maps/drydock/shaft.gdshader")
	# The sun stands north-north-east, so the light leans south-south-west on its way down.
	var lean := Vector3(-0.22, -1.0, 0.55)
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	for hole: Array in [[-5.5, 1.85, -1.0, 3.0, 3.0], [2.5, 1.85, -1.0, 3.0, 3.0], [-16.0, 3.2, 13.5, 1.4, 3.2],
			[-12.0, 3.2, 17.0, 1.4, 3.2], [14.0, 3.2, 15.0, 1.4, 3.2], [18.0, 3.2, 13.0, 1.4, 3.2]]:
		var top := Vector3(hole[0], hole[1], hole[2])
		for off: float in [-0.3, 0.3]:
			var across := Vector3(hole[3] * 0.45, 0, 0)
			var a := top + Vector3(0, 0, off * 2.0) - across
			var b := top + Vector3(0, 0, off * 2.0) + across
			var c: Vector3 = b + lean * hole[4]
			var d: Vector3 = a + lean * hole[4]
			for corner: Array in [[a, Vector2(0, 0)], [b, Vector2(1, 0)], [c, Vector2(1, 1)], [a, Vector2(0, 0)], [c, Vector2(1, 1)], [d, Vector2(0, 1)]]:
				points.append(corner[0])
				uvs.append(corner[1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(view)


## Low sun through the doors and windows of the sheds' north faces, with dust in it. Switch
## "sun_beams".
static func _beams(map: Drydock) -> void:
	var bearing := deg_to_rad(DrydockLight.sun_bearing())
	var up := deg_to_rad(DrydockLight.SUN_HEIGHT)
	var travels := -Vector3(sin(bearing) * cos(up), sin(up), -cos(bearing) * cos(up))
	var all := Node3D.new()
	all.name = "Beams"
	map.add_child(all)
	# Middle of the opening (x, y), its width and its height; all in the wall at z = 10.
	for hole: Array in [[-17.4, 1.15, 1.8, 2.3], [-14.0, 1.6, 1.8, 1.2], [-10.6, 1.15, 1.8, 2.3],
			[-3.4, 1.6, 1.4, 1.2], [1.0, 1.2, 1.9, 2.4], [5.6, 1.6, 1.4, 1.2]]:
		var beam := LightShaft.new(Vector2(hole[2], hole[3]), 5.0, travels, Color("ffe2b8"), 0.3)
		beam.position = Vector3(hole[0], hole[1], 10.14)
		all.add_child(beam)
	all.visible = Settings.values.get(&"sun_beams", true)
	Settings.changed.connect(func(key: StringName) -> void:
		if key == &"sun_beams" and is_instance_valid(all):
			all.visible = Settings.on(&"sun_beams"))


static func _motes(map: Drydock) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.014, 0.014)
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/world/motes.gdshader")
	quad.material = material
	var many := _multi(quad, 240)
	var random := RandomNumberGenerator.new()
	random.seed = 4
	var spots: Array = [Vector3(-5.5, 0.2, -0.4), Vector3(2.5, 0.2, -0.4), Vector3(-16, 1.6, 14.5), Vector3(14, 1.6, 16.0)]
	for i in 240:
		var at: Vector3 = spots[i % spots.size()]
		many.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at + Vector3(random.randf_range(-1.2, 1.2), random.randf_range(-0.9, 1.3), random.randf_range(-1.2, 1.2))))
	map.add_child(many)


static func _puffs(map: Drydock, at: Vector3, color: Color, small: float, big: float, life: float, count: int) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.width = 64
	soft.height = 64
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	material.albedo_texture = soft
	quad.material = material
	var steam := CPUParticles3D.new()
	steam.mesh = quad
	steam.amount = count
	steam.lifetime = life
	steam.preprocess = life
	steam.direction = Vector3(-0.3, 1.0, 0.2)
	steam.spread = 14.0
	steam.gravity = Vector3(-0.1, 0.05, 0.05)
	steam.initial_velocity_min = 0.25
	steam.initial_velocity_max = 0.45
	steam.scale_amount_min = small
	steam.scale_amount_max = big
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(color, 0.0), color, Color(color, 0.0)])
	steam.color_ramp = fade
	steam.position = at
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(steam)


static func _sparks(map: Drydock, at: Vector3) -> void:
	var streak := BoxMesh.new()
	streak.size = Vector3(0.008, 0.008, 0.06)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(2.0, 1.2, 0.4)
	streak.material = material
	var sparks := CPUParticles3D.new()
	sparks.mesh = streak
	sparks.amount = 18
	sparks.lifetime = 0.5
	sparks.explosiveness = 0.2
	sparks.randomness = 0.8
	sparks.direction = Vector3(1.0, 0.35, 0.2)
	sparks.spread = 18.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 4.0
	sparks.particle_flag_align_y = false
	sparks.gravity = Vector3(0, -9.0, 0)
	sparks.position = at
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(sparks)
