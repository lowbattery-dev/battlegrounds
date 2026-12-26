class_name DrydockScenery
extends Object
## Everything out of reach: the water, the second yard across the basin, the headland, the town up
## the hill, gulls, steam, sparks and dust in the light shafts. Sea, town and sparks are plain
## stand-ins until the shared pieces for them arrive.

const M := MapMaterials.Kind.METAL
const G := MapMaterials.Kind.GLOW
const WATER := -2.6


static func build(map: Drydock) -> void:
	_water(map)
	_far(map)
	_gulls(map)
	_shafts(map)
	_motes(map)
	_puffs(map, Vector3(14.6, -1.5, -7.6), Color(0.75, 0.74, 0.76, 0.14), 0.5, 1.6, 5.0, 14)
	_puffs(map, Vector3(-9.6, 3.4, 12.0), Color(0.8, 0.76, 0.74, 0.12), 0.4, 1.3, 4.0, 12)
	_sparks(map, Vector3(-1.75, 1.07, 9.3))


static func _water(map: Drydock) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://maps/common/sea.gdshader")
	material.set_shader_parameter(&"ripples", MapAtmosphere.noise())
	material.set_shader_parameter(&"deep", Color("22343f"))
	material.set_shader_parameter(&"far_water", Color("5a5660"))
	material.set_shader_parameter(&"shore", Vector4(-37.0, -23.0, 37.0, 30.0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(700, 700)
	plane.material = material
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.position = Vector3(0, WATER - 1.0, 0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(sea)


static func _far(map: Drydock) -> void:
	var kit := MapKit.new()
	kit.chunk = 2000.0
	kit.casts_shadows = false
	kit.variation = 0.07
	map.add_child(kit)
	var random := RandomNumberGenerator.new()
	random.seed = 77
	_apron(kit)
	_second_yard(kit, random)
	_town(kit, random)
	_ridge(kit, random, [Vector3(-260, 0, -190), Vector3(-160, 26, -230), Vector3(-60, 40, -250), Vector3(10, 18, -255), Vector3(60, 8, -260)], 50.0, Color("2f3a40"))
	_ridge(kit, random, [Vector3(90, 4, -200), Vector3(140, 30, -180), Vector3(200, 38, -90), Vector3(220, 24, 20), Vector3(180, 30, 110)], 60.0, Color("333d42"))
	_ridge(kit, random, [Vector3(130, 10, 110), Vector3(50, 34, 150), Vector3(-30, 40, 160), Vector3(-110, 24, 130), Vector3(-190, 0, 100)], 80.0, Color("333a34"))
	kit.finish()


## Rough ground just outside the fences, so the yard does not float.
static func _apron(kit: MapKit) -> void:
	var stone := Color("5f666b")
	kit.box(Vector3(36.0, -1.9, 4.0), Vector3(9.8, 3.6, 52.0), stone, &"", 0.0, 0.3)
	kit.box(Vector3(-36.0, -1.9, 4.0), Vector3(9.8, 3.6, 52.0), stone, &"", 0.0, 0.3)
	kit.box(Vector3(0.0, -1.9, 27.0), Vector3(62.0, 3.6, 9.8), stone, &"", 0.0, 0.3)
	for i in 46:
		var x := -40.0 + i * 1.75
		kit.box(Vector3(x, -2.5 + sin(i * 4.3) * 0.25, -22.6), Vector3(1.5, 0.9, 0.9), Color("52565a"), &"", sin(i * 7.7) * 30.0, 0.0)


## Sheds, a slip with a hull frame and two cranes across the basin.
static func _second_yard(kit: MapKit, random: RandomNumberGenerator) -> void:
	kit.box(Vector3(5.0, -2.0, -82.0), Vector3(130.0, 3.0, 26.0), Color("6e6a5e"), &"", 0.0, 0.2)
	var x := -52.0
	while x < 58.0:
		var wide := random.randf_range(7.0, 15.0)
		var tall := random.randf_range(3.5, 8.0)
		var tone: Color = [Color("8c8f7e"), Color("8a4f36"), Color("5f666b"), Color("a39072")][random.randi() % 4]
		kit.box(Vector3(x + wide * 0.5, tall * 0.5 - 0.5, -86.0), Vector3(wide - 0.6, tall, 9.0), tone, &"", 0.0, 0.1)
		kit.extrude(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x + wide * 0.5, tall - 0.5, -86.0)),
				PackedVector2Array([Vector2(-4.8, 0), Vector2(4.8, 0), Vector2(0, 1.8)]), wide - 0.4, tone.darkened(0.25))
		for k in int(wide / 2.2):
			if random.randf() < 0.3:
				kit.box(Vector3(x + 1.4 + k * 2.2, 1.6, -81.4), Vector3(0.9, 0.8, 0.1), Color("ffc98a"), &"", 0.0, 0.0, G)
		x += wide
	for at: Array in [[-24.0, 22.0, 0.5], [30.0, 27.0, -0.8]]:
		var foot := Vector3(at[0], -0.5, -76.0)
		var head: Vector3 = foot + Vector3.UP * at[1]
		for off: float in [-1.4, 1.4]:
			Props.tube(kit, foot + Vector3(off, 0, 0), head + Vector3(off * 0.3, 0, 0), 0.28, Color("8a5a30"), 5)
		Props.tube(kit, head, head + Vector3(sin(at[2]) * 18.0, 3.0, cos(at[2]) * 7.0), 0.3, Color("8a5a30"), 5)
		Props.tube(kit, head, head + Vector3(-sin(at[2]) * 7.0, 1.0, 0), 0.4, Color("5f666b"), 5)
	for i in 7:
		var rib := Vector3(2.0 + i * 2.2, 0, -76.0)
		Props.tube(kit, rib + Vector3(0, -0.5, -3), rib + Vector3(0, 4.0, -4), 0.2, Color("8a4f36"), 4)
		Props.tube(kit, rib + Vector3(0, -0.5, 3), rib + Vector3(0, 4.0, 4), 0.2, Color("8a4f36"), 4)


const Props := preload("res://maps/common/map_props.gd")


## White and ochre houses stepping up the hill behind the sheds.
static func _town(kit: MapKit, random: RandomNumberGenerator) -> void:
	kit.extrude(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -2.0, 0)),
			PackedVector2Array([Vector2(-31, 0), Vector2(-31, 2.4), Vector2(-100, 22), Vector2(-100, 0)]), 130.0, Color("3c4236"))
	for row in 6:
		var z := 34.0 + row * 10.0
		var ground := 0.6 + (z - 31.0) * 0.28
		var x := -52.0 + random.randf_range(0.0, 6.0)
		while x < 52.0:
			var wide := random.randf_range(3.5, 6.5)
			var tall := random.randf_range(2.6, 5.0)
			var tone: Color = [Color("d8d6cc"), Color("a39072"), Color("b09a86"), Color("8c8f7e")][random.randi() % 4]
			var at := Vector3(x + wide * 0.5, ground + tall * 0.5, z + random.randf_range(-2.0, 2.0))
			kit.box(at, Vector3(wide, tall, 4.5), tone, &"", random.randf_range(-12.0, 12.0), 0.0)
			kit.extrude(Transform3D(Basis(Vector3.UP, PI * 0.5), at + Vector3.UP * tall * 0.5),
					PackedVector2Array([Vector2(-2.5, 0), Vector2(2.5, 0), Vector2(0, 1.3)]), wide + 0.2, Color("7a3f30"))
			if random.randf() < 0.45:
				kit.box(at + Vector3(random.randf_range(-1.0, 1.0), 0.2, -2.35), Vector3(0.6, 0.8, 0.08), Color("ffc080"), &"", 0.0, 0.0, G)
			x += wide + random.randf_range(0.8, 4.0)


static func _ridge(kit: MapKit, random: RandomNumberGenerator, crest: Array, spread: float, tone: Color) -> void:
	kit._layer = MapSurf.ROCK
	var points: Array[Vector3] = []
	for i in crest.size() - 1:
		for k in 4:
			var at: Vector3 = (crest[i] as Vector3).lerp(crest[i + 1], k / 4.0)
			points.append(at + Vector3(0, random.randf_range(-3.0, 3.0), 0))
	points.append(crest[-1])
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var side := (b - a).cross(Vector3.UP).normalized() * spread
		for way: float in [-1.0, 1.0]:
			var low_a := Vector3(a.x, -5.0, a.z) + side * way
			var low_b := Vector3(b.x, -5.0, b.z) + side * way
			var inside := (a + b) * 0.5 + Vector3.DOWN * 40.0
			kit.polygon(PackedVector3Array([a, b, low_b]), inside, tone.lightened(random.randf() * 0.14), MapMaterials.Kind.MATTE)
			kit.polygon(PackedVector3Array([a, low_b, low_a]), inside, tone.darkened(random.randf() * 0.22), MapMaterials.Kind.MATTE)


static func _gulls(map: Drydock) -> void:
	var points := PackedVector3Array([Vector3(0, 0, -0.22), Vector3(0.85, 0, 0.12), Vector3(0, 0, 0.14),
			Vector3(0, 0, -0.22), Vector3(0, 0, 0.14), Vector3(-0.85, 0, 0.12)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/world/gull.gdshader")
	mesh.surface_set_material(0, material)
	var many := _multi(mesh, 9, true)
	var random := RandomNumberGenerator.new()
	random.seed = 6
	for i in 9:
		var flock: Vector3 = [Vector3(-20, 16, -40), Vector3(10, 22, -30), Vector3(50, 18, 10)][i % 3]
		many.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, flock + Vector3(random.randf_range(-6, 6), random.randf_range(-2, 4), random.randf_range(-6, 6))))
		many.multimesh.set_instance_custom_data(i, Color(random.randf(), 0, 0, 0))
	many.extra_cull_margin = 40.0
	map.add_child(many)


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
