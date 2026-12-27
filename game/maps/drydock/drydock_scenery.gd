class_name DrydockScenery
extends Object
## Everything out of reach: the water, the second yard across the basin, the photograph of the far
## shore, gulls, steam, smoke, sparks and dust in the light shafts.

const M := MapMaterials.Kind.METAL
const G := MapMaterials.Kind.GLOW
const WATER := -2.6


static func build(map: Drydock) -> void:
	_water(map)
	_far(map)
	DrydockFar.build(map, DrydockLight.sun_bearing(), WATER)
	_gulls(map)
	_shafts(map)
	_motes(map)
	_puffs(map, Vector3(14.6, -1.5, -7.6), Color(0.75, 0.74, 0.76, 0.14), 0.5, 1.6, 5.0, 14)
	_puffs(map, Vector3(-9.6, 3.4, 12.0), Color(0.8, 0.76, 0.74, 0.12), 0.4, 1.3, 4.0, 12)
	_sparks(map, Vector3(-1.75, 1.07, 9.3))


static func _water(map: Drydock) -> void:
	var bearing := deg_to_rad(DrydockLight.sun_bearing())
	var up := deg_to_rad(DrydockLight.SUN_HEIGHT)
	var to_sun := Vector3(sin(bearing) * cos(up), sin(up), -cos(bearing) * cos(up))
	map.add_child(DrydockHarbour.new(Rect2(-37.0, -23.0, 74.0, 53.0), WATER, to_sun))



## A chain: short links, every other one turned, so that it does not read as a rod.
static func _chain(kit: MapKit, from: Vector3, to: Vector3, color: Color) -> void:
	var links := int(from.distance_to(to) / 0.09)
	for i in links:
		var a := from.lerp(to, float(i) / links)
		var b := from.lerp(to, float(i + 1) / links)
		var off := Vector3(0.022, 0.0, 0.0) if i % 2 == 0 else Vector3(0.0, 0.0, 0.022)
		Props.tube(kit, a + off, b + off, 0.01, color, 3)
		Props.tube(kit, a - off, b - off, 0.01, color, 3)


## The middle distance: the second yard over the basin with its lattice cranes and sheds. Behind
## it all round stands the photograph of a harbour (art/horizon/far.gd).
static func _far(map: Drydock) -> void:
	var kit := MapKit.new()
	kit.chunk = 2000.0
	kit.casts_shadows = false
	kit.variation = 0.07
	kit.surf = MapSurf.SMOOTH
	map.add_child(kit)
	var random := RandomNumberGenerator.new()
	random.seed = 77
	_apron(kit)
	_second_yard(kit, random)
	kit.finish()


## Rough ground just outside the fences, so the yard does not float.
static func _apron(kit: MapKit) -> void:
	var stone := Color("5f666b")
	kit.surf = -1
	kit.box(Vector3(36.0, -1.9, 4.0), Vector3(9.8, 3.6, 52.0), stone, &"", 0.0, 0.3)
	kit.box(Vector3(-36.0, -1.9, 4.0), Vector3(9.8, 3.6, 52.0), stone, &"", 0.0, 0.3)
	kit.box(Vector3(0.0, -1.9, 27.0), Vector3(62.0, 3.6, 9.8), stone, &"", 0.0, 0.3)
	kit.surf = MapSurf.SMOOTH
	_fenders(kit)


## Old tyres on chains against the north quay and two rusty ladders, standing half in the water.
static func _fenders(kit: MapKit) -> void:
	var rubber := Color("17181a")
	var rust := Color("5a3a2a")
	var random := RandomNumberGenerator.new()
	random.seed = 12
	for i in 13:
		var x := -30.0 + i * 5.0 + random.randf_range(-1.2, 1.2)
		var at := Vector3(x, WATER + random.randf_range(-0.05, 0.35), -23.25)
		var sway := random.randf_range(-0.08, 0.08)
		# A tyre: a ring of short thick pieces.
		for k in 16:
			var a := TAU * k / 16.0
			var b := TAU * (k + 1) / 16.0
			Props.tube(kit, at + Vector3(cos(a) * 0.42 + sin(a) * sway, sin(a) * 0.42, 0.0),
					at + Vector3(cos(b) * 0.42 + sin(b) * sway, sin(b) * 0.42, 0.0), 0.14, rubber.lightened(random.randf() * 0.04), 6)
		for side: float in [-0.28, 0.28]:
			_chain(kit, at + Vector3(side, 0.34, 0.0), Vector3(x + side * 1.6, -0.25, -23.06), rust)
	for x: float in [-17.0, 19.0]:
		for side: float in [-0.25, 0.25]:
			Props.tube(kit, Vector3(x + side, 0.45, -23.12), Vector3(x + side, WATER - 1.1, -23.12), 0.04, rust, 6)
		for rung in 12:
			var y := 0.0 - rung * 0.3
			Props.tube(kit, Vector3(x - 0.25, y, -23.12), Vector3(x + 0.25, y, -23.12), 0.022, rust, 4)


## Sheds with pitched roofs, roof lights and windows, a slip with a hull on it and gantry cranes.
static func _second_yard(kit: MapKit, random: RandomNumberGenerator) -> void:
	kit.box(Vector3(5.0, -2.0, -84.0), Vector3(150.0, 3.0, 30.0), Color("57534c"), &"", 0.0, 0.0)
	# The wall of the basin, piled.
	for i in 76:
		kit.box(Vector3(-70.0 + i * 2.0, -2.0, -68.8), Vector3(0.5, 3.1, 0.5), Color("34302c"), &"", 0.0, 0.0)
	for row: Array in [[-90.0, -62.0], [-58.0, -40.0], [-12.0, 0.0], [36.0, 56.0], [60.0, 92.0]]:
		_shed(kit, random, row[0], row[1], -90.0 - random.randf_range(0.0, 6.0))
	_gantry(kit, Vector3(-34.0, -0.5, -76.0), 24.0, 1.0, Color("8a5a30"))
	_gantry(kit, Vector3(26.0, -0.5, -80.0), 30.0, -1.0, Color("7a6a50"))
	_gantry(kit, Vector3(70.0, -0.5, -100.0), 26.0, -1.0, Color("6a5a52"))
	# A hull on the slip: plated below, frames above.
	kit.box(Vector3(-26.0, 1.4, -77.0), Vector3(20.0, 3.4, 6.4), Color("5c3c34"), &"", 0.0, 0.0)
	kit.extrude(Transform3D(Basis.IDENTITY, Vector3(-16.0, 1.4, -77.0)), PackedVector2Array([Vector2(0, -1.7), Vector2(3.0, 1.7), Vector2(0, 1.7)]), 6.4, Color("5c3c34"))
	for i in 11:
		var rib := Vector3(-35.0 + i * 1.9, 3.1, -77.0)
		for z: float in [-3.0, 3.0]:
			Props.tube(kit, rib + Vector3(0, 0, z), rib + Vector3(0, 2.6, z * 1.12), 0.12, Color("6e4a3c"), 4)
	# Masts, lamp posts and drums along the far quay.
	for i in 9:
		var at := Vector3(-62.0 + i * 15.5 + random.randf_range(-3.0, 3.0), -0.5, -70.5)
		Props.tube(kit, at, at + Vector3(0, 6.0, 0), 0.1, Color("33363a"), 4)
		kit.box(at + Vector3(0, 6.0, 0.3), Vector3(0.45, 0.25, 0.55), Color("ffc98a"), &"", 0.0, 0.0, G)


static func _shed(kit: MapKit, random: RandomNumberGenerator, from: float, to: float, z: float) -> void:
	var wide := to - from
	var tall := random.randf_range(5.0, 8.5)
	var tone: Color = [Color("77756a"), Color("7a4c3a"), Color("525c62"), Color("8a7860")][random.randi() % 4]
	var middle := Vector3((from + to) * 0.5, -0.5 + tall * 0.5, z)
	kit.box(middle, Vector3(wide - 1.0, tall, 10.0), tone, &"", 0.0, 0.0)
	var eaves := -0.5 + tall
	var ridge := random.randf_range(1.6, 2.8)
	kit.extrude(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(middle.x, eaves, z)),
			PackedVector2Array([Vector2(-5.4, 0), Vector2(5.4, 0), Vector2(0, ridge)]), wide - 0.6, tone.darkened(0.3))
	# Ribbed cladding, a tall door, a band of windows and vents on the ridge.
	for i in int((wide - 1.0) / 1.6):
		var x := from + 1.0 + i * 1.6
		kit.box(Vector3(x, -0.5 + tall * 0.5, z + 5.03), Vector3(0.14, tall - 0.1, 0.06), tone.darkened(0.18), &"", 0.0, 0.0)
		var lit := random.randf() < 0.2
		_pane(kit, Transform3D(Basis.IDENTITY, Vector3(x + 0.8, eaves - 1.1, z + 5.09)), Vector2(0.9, 0.7),
					Color("e8a868") if lit else Color("2a3238"), lit)
	kit.box(Vector3(from + wide * 0.3, 1.4, z + 5.05), Vector3(3.4, 3.8, 0.1), Color("2c2a28"), &"", 0.0, 0.0)
	for i in int(wide / 7.0):
		kit.box(Vector3(from + 3.5 + i * 7.0, eaves + ridge + 0.2, z), Vector3(1.4, 0.6, 0.9), tone.darkened(0.15), &"", 0.0, 0.0)


## A lattice gantry crane: two braced legs, a machine house and a long trussed jib with its cable.
static func _gantry(kit: MapKit, foot: Vector3, tall: float, way: float, color: Color) -> void:
	var head := foot + Vector3.UP * tall
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Props.tube(kit, foot + Vector3(sx * 2.6, 0, sz * 2.0), head + Vector3(sx * 0.9, 0, sz * 0.8), 0.16, color, 4)
	var bays := 6
	for i in bays:
		var low := float(i) / bays
		var high := float(i + 1) / bays
		var flip := 1.0 if i % 2 == 0 else -1.0
		for sz: float in [-1.0, 1.0]:
			var a := (foot + Vector3(-2.6 * flip, 0, sz * 2.0)).lerp(head + Vector3(-0.9 * flip, 0, sz * 0.8), low)
			var b := (foot + Vector3(2.6 * flip, 0, sz * 2.0)).lerp(head + Vector3(0.9 * flip, 0, sz * 0.8), high)
			Props.tube(kit, a, b, 0.07, color, 3)
			Props.tube(kit, b, Vector3(2.0 * foot.x - b.x, b.y, b.z), 0.07, color, 3)
	kit.box(head + Vector3(-way * 1.0, 1.4, 0), Vector3(4.6, 2.6, 2.8), color.darkened(0.2), &"", 0.0, 0.0)
	var start := head + Vector3(way * 1.0, 2.2, 0)
	var tip := start + Vector3(way * tall * 0.85, tall * 0.28, 4.0)
	var chords := [Vector3(0, 0, -0.8), Vector3(0, 0, 0.8), Vector3(0, 1.8, 0)]
	for c: Vector3 in chords:
		Props.tube(kit, start + c, tip + c * 0.25, 0.12, color, 4)
	for i in 10:
		var t := i / 10.0
		var n := (i + 1) / 10.0
		for c: Vector3 in [chords[0], chords[1]]:
			var low: Vector3 = start.lerp(tip, t) + c * (1.0 - 0.75 * t)
			var top: Vector3 = start.lerp(tip, n) + chords[2] * (1.0 - 0.75 * n)
			Props.tube(kit, low, top, 0.055, color, 3)
			Props.tube(kit, low, start.lerp(tip, t) + chords[2] * (1.0 - 0.75 * t), 0.055, color, 3)
	var mast := head + Vector3(-way * 2.4, 7.0, 0)
	Props.tube(kit, head + Vector3(-way * 1.0, 2.6, 0), mast, 0.14, color, 4)
	for end: Vector3 in [tip + Vector3(0, 0.4, 0), head + Vector3(-way * 4.0, 2.6, 0)]:
		Props.tube(kit, mast, end, 0.05, Color("2c2e30"), 3)
	Props.tube(kit, tip, tip + Vector3(0, -tall * 0.55, 0), 0.05, Color("2c2e30"), 3)
	kit.box(tip + Vector3(0, -tall * 0.55, 0), Vector3(0.8, 1.2, 0.6), Color("8a6a28"), &"", 0.0, 0.0)


const Props := preload("res://maps/common/map_props.gd")


## A window as far off as these needs one face.
static func _pane(kit: MapKit, xf: Transform3D, size: Vector2, color: Color, lit: bool) -> void:
	var h := size * 0.5
	kit.polygon(PackedVector3Array([xf * Vector3(-h.x, -h.y, 0), xf * Vector3(h.x, -h.y, 0), xf * Vector3(h.x, h.y, 0), xf * Vector3(-h.x, h.y, 0)]),
			xf.origin - xf.basis.z, color, G if lit else MapMaterials.Kind.MATTE)


static func _gulls(map: Drydock) -> void:
	var mesh := _gull_mesh()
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
