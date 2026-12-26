class_name RangeDressing
extends Object
## The things that make the place look used: pipes, cables, signs, a clipboard at the
## firing line, spent brass and stones on the ground, lamps, stores, dust in the sun and
## gulls far off. None of it can be walked into or shot.

const Props := preload("res://maps/common/map_props.gd")
const PIPE_YELLOW := Color("b08a2e")
const PIPE_RUST := Color("7a4a36")


## "kit" casts shadows; "detail" is for the small flat things that need none.
static func build(map: Node3D, kit: MapKit, detail: MapKit) -> void:
	_models()
	_firing_line(detail)
	_traces(detail)
	_lamps(map, detail)
	_room_light(map)
	_signs(detail)
	_yard(kit, detail)
	_hut(detail)
	_stores(detail)
	_ground_litter(detail)
	_growth(detail)
	_motes(map)
	_gulls(map)


## Small shapes drawn in numbers: a spent case and a stone.
static func _models() -> void:
	var kit := MapKit.new()
	kit.variation = 0.0
	kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.0055, 0)), 0.0055, 0.044, Color("b08d45"), &"", 6, MapMaterials.Kind.METAL)
	MapModels.register("brass", kit.take_mesh())
	const T := 1.618
	var corners: Array[Vector3] = [Vector3(-1, T, 0), Vector3(1, T, 0), Vector3(-1, -T, 0), Vector3(1, -T, 0),
		Vector3(0, -1, T), Vector3(0, 1, T), Vector3(0, -1, -T), Vector3(0, 1, -T),
		Vector3(T, 0, -1), Vector3(T, 0, 1), Vector3(-T, 0, -1), Vector3(-T, 0, 1)]
	var faces := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2,
		10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10,
		8, 6, 7, 9, 8, 1]
	kit.surf = MapSurf.ROCK
	for i in range(0, faces.size(), 3):
		var tri := PackedVector3Array()
		for k in 3:
			var p := corners[faces[i + k]]
			tri.append(p.normalized() * (0.4 + 0.2 * absf(sin(faces[i + k] * 7.3))) * Vector3(1, 0.6, 1))
		kit.polygon(tri, Vector3.ZERO, Color("8a8274"), MapMaterials.Kind.MATTE)
	kit.surf = -1
	MapModels.register("pebble", kit.take_mesh())
	kit.free()


static func _firing_line(kit: MapKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 90
	# Spent cases, thick behind each lane and a few strays.
	for lane in RangeLine.LANE_X:
		for i in 45:
			var at := Vector3(lane + random.randfn(0.55, 0.35), 0.021, random.randfn(-0.2, 0.45))
			kit.model("brass", Transform3D(Basis(Vector3.UP, random.randf() * TAU), at))
	# A clipboard with the day's scores, on the left bench.
	var turn := Basis(Vector3.UP, 0.25)
	var at := Vector3(-5.55, 0.826, 2.55)
	var board := Transform3D(turn, at)
	kit.box_xf(board, Vector3(0.24, 0.012, 0.33), Props.DARK_WOOD, &"", 0.0)
	kit.box_xf(board.translated_local(Vector3(0, 0.018, -0.14)), Vector3(0.09, 0.016, 0.035), Props.STEEL, &"", 0.0, MapMaterials.Kind.METAL)
	var lying := turn * Basis(Vector3.RIGHT, -PI * 0.5)
	kit.hang("scores", Transform3D(lying, board * Vector3(0, 0.008, 0.01)), 0.29)
	kit.box_xf(Transform3D(Basis(Vector3.UP, -0.9), at + Vector3(0.2, 0.012, 0.05)), Vector3(0.008, 0.008, 0.15), Color("b08a2e"), &"", 0.0)
	# Cable along the back beam down to a box on the post, and lamps under the roof.
	Props.junction(kit, Transform3D(Basis(Vector3.UP, PI), Vector3(2.4, 1.55, 4.07)))
	Props.cable(kit, Vector3(2.4, 1.72, 4.1), Vector3(2.4, 3.12, 4.08), 0.01)
	for x: float in [-6.5, -2.4, 2.4]:
		Props.cable(kit, Vector3(x, 3.13, 4.08), Vector3(x + (4.1 if x < -5.0 else 4.8), 3.13, 4.08), 0.09)
	# Bolt plates where posts meet beams.
	for spot: Vector3 in [Vector3(-6.6, 2.92, -0.66), Vector3(6.6, 2.92, -0.66), Vector3(-6.6, 3.27, 4.11), Vector3(-2.4, 3.27, 4.11), Vector3(2.4, 3.27, 4.11), Vector3(6.6, 3.27, 4.11)]:
		kit.box(spot, Vector3(0.22, 0.24, 0.016), Props.STEEL, &"", 0.0, 0.0, MapMaterials.Kind.METAL)
		for dx: float in [-0.065, 0.065]:
			for dy: float in [-0.07, 0.07]:
				kit.box(spot + Vector3(dx, dy, 0), Vector3(0.034, 0.034, 0.04), Props.RUST, &"", 45.0, 0.0, MapMaterials.Kind.METAL)


## What people leave about: ear defenders on a nail, ammunition on the dividers and the
## floor, a mug, a rag, a broom leaning on a post.
static func _traces(kit: MapKit) -> void:
	var cup := Color("8f3a24")
	for spot: Array in [[Vector3(1.2, 0.83, 0.94), 0.0], [Vector3(-6.6, 1.5, -0.66), 0.0], [Vector3(-2.4, 1.72, 4.1), PI]]:
		var xf := Transform3D(Basis(Vector3.UP, spot[1]), spot[0])
		kit.box_xf(xf, Vector3(0.012, 0.05, 0.02), Props.STEEL, &"", 0.0, MapMaterials.Kind.METAL)
		for side: float in [-1.0, 1.0]:
			var ear := Transform3D(xf.basis * Basis(Vector3.FORWARD, PI * 0.5), xf * Vector3(side * 0.078, -0.15, 0.012))
			kit.cylinder(ear, 0.052, 0.038, cup, &"", 12)
			kit.cylinder(ear.translated_local(Vector3(0, side * 0.027, 0)), 0.046, 0.022, Color("22211f"), &"", 12)
			Props.tube(kit, xf * Vector3(side * 0.082, -0.11, 0.012), xf * Vector3(side * 0.064, -0.035, 0.012), 0.008, Color("2a2a28"), 5)
			Props.tube(kit, xf * Vector3(side * 0.064, -0.035, 0.012), xf * Vector3(side * 0.024, 0.008, 0.012), 0.011, Color("2a2a28"), 6)
		Props.tube(kit, xf * Vector3(-0.024, 0.008, 0.012), xf * Vector3(0.024, 0.008, 0.012), 0.011, Color("2a2a28"), 6)
	# Green ammunition tins with stencilled lids, one open, by the lanes.
	for spot: Array in [[-1.2, 0.88, 0.42, 82.0], [-3.6, 0.88, -0.2, 105.0], [3.6, 0.88, 0.5, 70.0], [0.95, 0.02, -1.4, 20.0], [-3.55, 0.02, -1.45, -35.0]]:
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(spot[3])), Vector3(spot[0], spot[1], spot[2]))
		kit.box_xf(xf.translated_local(Vector3(0, 0.08, 0)), Vector3(0.3, 0.16, 0.13), Color("4a5136"), &"", 0.0)
		kit.box_xf(xf.translated_local(Vector3(0, 0.172, 0)), Vector3(0.315, 0.024, 0.142), Color("3d432d"), &"", 0.0)
		kit.box_xf(xf.translated_local(Vector3(0.162, 0.13, 0)), Vector3(0.012, 0.075, 0.05), Props.STEEL, &"", 0.0, MapMaterials.Kind.METAL)
		for x: float in [-0.07, 0.07]:
			kit.box_xf(xf.translated_local(Vector3(x, 0.19, 0)), Vector3(0.012, 0.014, 0.05), Props.GUN_BLACK, &"", 0.0, MapMaterials.Kind.METAL)
		kit.hang("ammo556", xf.translated_local(Vector3(0, 0.085, 0.066)), 0.085, Color(1.5, 1.35, 0.6))
	# Loose magazines and a cardboard carton of rounds on the dividers.
	for spot: Array in [[1.2, -0.12, 25.0], [1.2, 0.05, 55.0], [-1.2, -0.3, -40.0], [-3.6, 0.35, 8.0]]:
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(spot[2])), Vector3(spot[0], 0.895, spot[1]))
		kit.box_xf(xf, Vector3(0.14, 0.024, 0.058), Color("2b2c2b"), &"", 0.0, MapMaterials.Kind.METAL)
		kit.box_xf(xf * Transform3D(Basis(Vector3.UP, 0.18), Vector3(0.082, 0, 0.008)), Vector3(0.055, 0.022, 0.056), Color("2b2c2b"), &"", 0.0, MapMaterials.Kind.METAL)
	kit.box(Vector3(3.6, 0.91, -0.05), Vector3(0.11, 0.055, 0.075), Color("8a7450"), &"", 28.0, 0.0)
	# A tin mug and an oily rag on the right bench, a broom against the back post.
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(5.5, 0.875, 2.75)), 0.04, 0.1, Color("b7b5a6"), &"", 12, MapMaterials.Kind.METAL)
	kit.box(Vector3(5.75, 0.83, 2.55), Vector3(0.26, 0.015, 0.2), Color("7c3f30"), &"", 33.0, 0.0)
	Props.tube(kit, Vector3(2.55, 0.05, 3.9), Vector3(2.47, 1.35, 4.13), 0.016, Props.WOOD, 6)
	kit.box(Vector3(2.56, 0.07, 3.88), Vector3(0.3, 0.12, 0.08), Color("7d6a3e"), &"", 12.0, 0.0)


## Two shaded lamps hanging on their flex under the roof, lit all day, each with a warm
## pool of light: it keeps the faces, sacks and timber under the roof readable.
static func _lamps(map: Node3D, kit: MapKit) -> void:
	# One light between them does for both: a second would cost as much again.
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 2.35, 0.7)
	light.light_color = Color("ffd9a6")
	light.light_energy = 2.0
	light.light_specular = 0.3
	light.omni_range = 6.5
	light.omni_attenuation = 1.0
	map.add_child(light)
	for x: float in [-2.4, 2.4]:
		var at := Vector3(x, 2.62, 0.55)
		Props.cable(kit, Vector3(x, 3.2, 0.55), at + Vector3.UP * 0.12, 0.0, 0.006)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.09), 0.035, 0.07, Color("2c312e"), &"", 10, MapMaterials.Kind.METAL)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.02), 0.17, 0.09, Color("34443c"), &"", 18, MapMaterials.Kind.METAL, 0.045)
		kit.cylinder(Transform3D(Basis.IDENTITY, at - Vector3.UP * 0.04), 0.045, 0.045, Color("ffdca0"), &"", 10, MapMaterials.Kind.GLOW, 0.035)


## A lamp that only matters close by: the light in the roofed room of the yard.
static func _room_light(map: Node3D) -> void:
	var light := OmniLight3D.new()
	light.position = Vector3(23.5, 2.6, 7.9)
	light.light_color = Color("ffe0b4")
	light.light_energy = 1.7
	light.light_specular = 0.2
	light.omni_range = 8.0
	light.omni_attenuation = 0.8
	light.distance_fade_enabled = true
	light.distance_fade_begin = 24.0
	light.distance_fade_length = 6.0
	map.add_child(light)


static func _signs(kit: MapKit) -> void:
	var west := Basis(Vector3.UP, -PI * 0.5)
	var back := Basis(Vector3.UP, PI)
	Props.sign_board(kit, Transform3D(Basis.IDENTITY, Vector3(-6.6, 1.65, -0.655)), "live_fire", 0.46)
	Props.sign_board(kit, Transform3D(Basis.IDENTITY, Vector3(6.6, 1.65, -0.655)), "protection", 0.42)
	Props.sign_board(kit, Transform3D(west, Vector3(9.83, 1.75, 5.9)), "muzzle", 0.6)
	Props.sign_board(kit, Transform3D(back, Vector3(3.0, 1.35, 29.93)), "in_use", 0.8)
	Props.sign_board(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-33.3, 1.5, 8.0)), "cliff", 0.55)
	Props.sign_board(kit, Transform3D(Basis.IDENTITY, Vector3(7.4, 1.75, 27.33)), "store", 0.55)
	# By the player's side of the line: first aid on the back post and the rules.
	kit.board("firstaid", Transform3D(back, Vector3(-2.4, 1.62, 4.09)), 0.34, Color("2e5a3f"), &"", 0.1)
	kit.board("rules", Transform3D(back, Vector3(-6.6, 1.55, 4.1)), 0.52, Color("6f573d"), &"", 0.02)


## Pipes, valves, boxes and cables on the walls of the yard.
static func _yard(kit: MapKit, detail: MapKit) -> void:
	# A fat yellow main along the outside of the west wall and up over it.
	Props.pipe(kit, [Vector3(9.72, 0.0, 12.4), Vector3(9.72, 0.55, 12.4), Vector3(9.72, 0.55, 17.9), Vector3(9.72, 2.6, 17.9)], 0.13, PIPE_YELLOW)
	Props.valve(detail, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(9.58, 0.55, 15.0)), 0.17)
	# North wall, outside: two thin runs seen from the firing line side.
	Props.pipe(detail, [Vector3(10.2, 2.55, 2.55), Vector3(27.8, 2.55, 2.55)], 0.055, PIPE_RUST)
	Props.pipe(detail, [Vector3(10.2, 2.34, 2.56), Vector3(21.0, 2.34, 2.56), Vector3(21.0, 0.1, 2.56)], 0.035, Props.STEEL)
	# Inside: boxes joined by cables.
	for spot: Array in [[Vector3(10.19, 1.6, 4.2), PI * 0.5], [Vector3(18.81, 1.7, 11.0), -PI * 0.5], [Vector3(27.81, 1.6, 19.0), -PI * 0.5],
			[Vector3(19.19, 1.6, 15.5), PI * 0.5], [Vector3(20.6, 1.5, 13.19), 0.0]]:
		var at: Vector3 = spot[0]
		var basis := Basis(Vector3.UP, spot[1])
		Props.junction(detail, Transform3D(basis, at))
		var side := basis * Vector3(1.4, 0, 0)
		Props.cable(detail, at + Vector3(0, 0.17, 0), Vector3(at.x, 2.85, at.z), 0.0)
		Props.cable(detail, Vector3(at.x, 2.85, at.z), Vector3(at.x, 2.85, at.z) + side, 0.14)
	Props.pipe(detail, [Vector3(27.78, 0.3, 14.8), Vector3(27.78, 0.3, 22.9)], 0.06, Props.STEEL)
	Props.valve(detail, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(27.72, 0.3, 17.2)), 0.11)
	var lamp := MapModels.size("wall_lamp")
	var fit := Basis.from_scale(Vector3.ONE * (0.42 / lamp.y))
	for spot: Array in [[Vector3(9.8, 2.2, 9.6), -PI * 0.5], [Vector3(14.5, 2.2, 13.2), 0.0], [Vector3(18.82, 2.2, 3.6), -PI * 0.5], [Vector3(17.6, 2.25, -11.2), -PI * 0.5]]:
		detail.model("wall_lamp", Transform3D(Basis(Vector3.UP, spot[1]) * fit, spot[0]))


static func _hut(kit: MapKit) -> void:
	# Frames, handle and number on the range hut.
	for y: float in [1.17, 2.03]:
		kit.box(Vector3(17.62, y, -14.0), Vector3(0.05, 0.07, 1.04), Props.DARK_WOOD, &"", 0.0, 0.0)
	for z: float in [-14.49, -14.0, -13.51]:
		kit.box(Vector3(17.62, 1.6, z), Vector3(0.05, 0.86, 0.06), Props.DARK_WOOD, &"", 0.0, 0.0)
	kit.box(Vector3(17.6, 1.05, -12.05), Vector3(0.05, 0.03, 0.14), Props.STEEL, &"", 0.0, 0.0, MapMaterials.Kind.METAL)
	for y: float in [0.35, 1.75]:
		kit.box(Vector3(17.61, y, -12.83), Vector3(0.02, 0.06, 0.2), Props.GUN_BLACK, &"", 0.0, 0.0, MapMaterials.Kind.METAL)
	kit.hang("hut", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(17.7, 2.45, -12.4)), 0.24)
	Props.cable(kit, Vector3(17.66, 2.7, -11.3), Vector3(8.62, 4.6, 1.2), 0.5, 0.012)


static func _stores(kit: MapKit) -> void:
	var can := MapModels.size("jerrycan")
	var can_fit := Basis.from_scale(Vector3.ONE * (0.47 / can.y))
	for spot: Array in [[6.95, 12.35, 20.0], [7.0, 12.85, -35.0], [-5.95, 3.95, 80.0], [17.35, -11.3, 95.0], [-24.9, 17.0, 10.0]]:
		kit.model("jerrycan", Transform3D(Basis(Vector3.UP, deg_to_rad(spot[2])) * can_fit, Vector3(spot[0], 0.0, spot[1])))
	for spot: Array in [[-5.72, 0.82, 3.6, 8.0], [-5.45, 0.82, 3.72, -12.0], [5.7, 0.82, 3.95, 85.0], [3.95, 0.9, 3.6, 12.0]]:
		kit.model("ammo_box", Transform3D(Basis(Vector3.UP, deg_to_rad(spot[3])), Vector3(spot[0], spot[1], spot[2])))
	kit.model("toolbox", Transform3D(Basis(Vector3.UP, 0.4), Vector3(20.7, 0.84, 11.85)))
	kit.model("toolbox", Transform3D(Basis(Vector3.UP, -1.2), Vector3(5.62, 0.82, 2.35)))
	# Concrete barriers on the road beyond the gate.
	for spot: Array in [[0.2, 32.0, 6.0], [2.1, 33.4, -10.0], [5.0, 32.2, 3.0]]:
		kit.model("barrier", Transform3D(Basis(Vector3.UP, deg_to_rad(spot[2])), Vector3(spot[0], 0.0, spot[1])))


static func _ground_litter(kit: MapKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 61
	for i in 480:
		var at := Vector3(random.randf_range(-30.0, 29.0), 0.0, random.randf_range(-60.0, 29.0))
		if at.x > 9.5 and at.x < 28.5 and at.z > 2.0 and at.z < 24.0:
			continue
		var size := 0.02 + pow(random.randf(), 3.0) * 0.1
		var xf := Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled_local(Vector3.ONE * size), at + Vector3.UP * size * 0.12)
		kit.model("pebble", xf, Color.WHITE * random.randf_range(0.7, 1.25))


## Grass where boots and wheels never go: along walls, posts and the feet of containers.
static func _growth(kit: MapKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 62
	for run: Array in [[Vector2(9.75, 9.6), Vector2(9.75, 12.2)], [Vector2(9.75, 21.2), Vector2(9.75, 23.3)], [Vector2(10, 23.5), Vector2(28, 23.5)],
			[Vector2(28.25, 3), Vector2(28.25, 23)], [Vector2(12, 2.5), Vector2(28, 2.5)], [Vector2(4, 27.4), Vector2(17, 27.8)],
			[Vector2(28.7, 2), Vector2(28.7, 24)], [Vector2(17.5, -11), Vector2(22.4, -11)], [Vector2(22.45, -15), Vector2(22.45, -11)],
			[Vector2(8, -15.3), Vector2(13.2, -15.3)], [Vector2(-31.8, -3), Vector2(-31.8, 3)], [Vector2(-25, -5.4), Vector2(-19, -5.4)]]:
		var from: Vector2 = run[0]
		var to: Vector2 = run[1]
		var count := int(from.distance_to(to) * 2.6)
		for i in count:
			var p := from.lerp(to, random.randf()) + Vector2(random.randf_range(-0.14, 0.14), random.randf_range(-0.14, 0.14))
			kit.tuft(Vector3(p.x, 0.0, p.y), random.randf_range(0.14, 0.36))


static func _motes(map: Node3D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.014, 0.014)
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/world/motes.gdshader")
	quad.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = 220
	var random := RandomNumberGenerator.new()
	random.seed = 63
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(random.randf_range(-6.5, 6.5), random.randf_range(0.6, 3.0), random.randf_range(-1.4, 1.6))))
	var view := MultiMeshInstance3D.new()
	view.multimesh = many
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(view)


static func _gulls(map: Node3D) -> void:
	# Two swept wings and nothing else: at this distance that is a gull.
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
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = 9
	var random := RandomNumberGenerator.new()
	random.seed = 64
	for i in many.instance_count:
		var flock: Vector3 = [Vector3(-62, 9, -70), Vector3(-80, 16, -20), Vector3(10, 26, -170)][i % 3]
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, flock + Vector3(random.randf_range(-6, 6), random.randf_range(-3, 4), random.randf_range(-6, 6))))
		many.set_instance_custom_data(i, Color(random.randf(), 0, 0, 0))
	var view := MultiMeshInstance3D.new()
	view.multimesh = many
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.extra_cull_margin = 40.0
	map.add_child(view)
