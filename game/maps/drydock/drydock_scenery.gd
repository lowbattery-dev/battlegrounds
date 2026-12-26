class_name DrydockScenery
extends Object
## Everything out of reach: the water, the second yard across the basin, the headlands, the town up
## the hill, gulls, steam, smoke, sparks and dust in the light shafts.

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
	var sea: MeshInstance3D = preload("res://fx/weather/sea.gd").new()
	sea.position = Vector3(0, WATER - 1.0, 0)
	sea.build(Rect2(-37.0, -23.0, 74.0, 53.0), MapAtmosphere.noise(), Color("1d2c34"), Color("4e4a52"))
	# This basin is sheltered and mostly seen along its surface: a coarser sheet than the open
	# sea does, at a sixth of the triangles.
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(900, 900)
	sheet.subdivide_width = 26
	sheet.subdivide_depth = 26
	sea.mesh = sheet
	for node: Node in map.find_children("*", "DirectionalLight3D", true, false):
		sea.light(node as DirectionalLight3D, null)
	for node: Node in map.find_children("*", "WorldEnvironment", true, false):
		sea.light(null, (node as WorldEnvironment).environment)
	map.add_child(sea)


## The view beyond the water in three depths: the second yard with its lattice cranes and sheds,
## the town up the hill, and wooded headlands behind, each paler than the one before.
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
	_town(kit, random)
	# Three lines of hills, the far ones washed into the dawn.
	_ridge(kit, random, -215.0, -0.35, 26.0, Color("333a38"), true)
	_ridge(kit, random, -300.0, 0.1, 52.0, Color("55545c"), false)
	_ridge(kit, random, -420.0, -0.1, 78.0, Color("7d6a6c"), false)
	_headland(kit, random, 1.0)
	_headland(kit, random, -1.0)
	_stacks_far(map, kit)
	kit.finish()


## Rough ground just outside the fences, so the yard does not float.
static func _apron(kit: MapKit) -> void:
	var stone := Color("5f666b")
	kit.surf = -1
	kit.box(Vector3(36.0, -1.9, 4.0), Vector3(9.8, 3.6, 52.0), stone, &"", 0.0, 0.3)
	kit.box(Vector3(-36.0, -1.9, 4.0), Vector3(9.8, 3.6, 52.0), stone, &"", 0.0, 0.3)
	kit.box(Vector3(0.0, -1.9, 27.0), Vector3(62.0, 3.6, 9.8), stone, &"", 0.0, 0.3)
	for i in 46:
		var x := -40.0 + i * 1.75
		kit.box(Vector3(x, -2.5 + sin(i * 4.3) * 0.25, -22.6), Vector3(1.5, 0.9, 0.9), Color("52565a"), &"", sin(i * 7.7) * 30.0, 0.0)
	kit.surf = MapSurf.SMOOTH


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


## Houses stepping up the hill behind the sheds, with gables, chimneys and a few lit windows.
static func _town(kit: MapKit, random: RandomNumberGenerator) -> void:
	kit.extrude(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -2.0, 0)),
			PackedVector2Array([Vector2(-31, 0), Vector2(-31, 2.4), Vector2(-100, 22), Vector2(-100, 0)]), 130.0, Color("3c4236"))
	for row in 6:
		var z := 34.0 + row * 10.0
		var ground := 0.6 + (z - 31.0) * 0.28
		var x := -56.0 + random.randf_range(0.0, 6.0)
		while x < 54.0:
			var wide := random.randf_range(3.5, 6.5)
			var tall := random.randf_range(2.6, 5.0)
			var tone: Color = [Color("c4c0b4"), Color("9a866a"), Color("a08a78"), Color("7c8070"), Color("8a5a48")][random.randi() % 5]
			var at := Vector3(x + wide * 0.5, ground + tall * 0.5, z + random.randf_range(-2.0, 2.0))
			var turn := random.randf_range(-12.0, 12.0)
			var basis := Basis(Vector3.UP, deg_to_rad(turn))
			kit.box(at, Vector3(wide, tall, 4.5), tone, &"", turn, 0.0)
			var roof: Color = [Color("6e372c"), Color("3c4248"), Color("7a4a34")][random.randi() % 3]
			kit.extrude(Transform3D(basis * Basis(Vector3.UP, PI * 0.5), at + Vector3.UP * tall * 0.5),
					PackedVector2Array([Vector2(-2.6, 0), Vector2(2.6, 0), Vector2(0, random.randf_range(1.0, 1.8))]), wide + 0.3, roof)
			kit.box(at + basis * Vector3(wide * 0.28, tall * 0.5 + 1.0, 0.0), Vector3(0.5, 1.3, 0.5), roof.darkened(0.25), &"", turn, 0.0)
			# Rows of small windows, most of them dark.
			for k in int(wide / 1.3):
				for floor_up in int(tall / 1.7):
					var lit := random.randf() < 0.07
					_pane(kit, Transform3D(basis * Basis(Vector3.UP, PI), at + basis * Vector3(-wide * 0.5 + 0.8 + k * 1.3, -tall * 0.5 + 1.1 + floor_up * 1.7, -2.3)),
							Vector2(0.55, 0.75), Color("ffc080") if lit else Color("2c3238"), lit)
			x += wide + random.randf_range(0.6, 3.5)
		# Dark trees between the streets.
		for i in 10:
			var at := Vector3(random.randf_range(-62.0, 62.0), ground, z + 4.5 + random.randf_range(-1.0, 1.0))
			_tree(kit, at, random.randf_range(1.6, 3.4), Color("26302a").lightened(random.randf() * 0.08))


## A window as far off as these needs one face.
static func _pane(kit: MapKit, xf: Transform3D, size: Vector2, color: Color, lit: bool) -> void:
	var h := size * 0.5
	kit.polygon(PackedVector3Array([xf * Vector3(-h.x, -h.y, 0), xf * Vector3(h.x, -h.y, 0), xf * Vector3(h.x, h.y, 0), xf * Vector3(-h.x, h.y, 0)]),
			xf.origin - xf.basis.z, color, G if lit else MapMaterials.Kind.MATTE)


static func _tree(kit: MapKit, at: Vector3, tall: float, color: Color) -> void:
	var crown := Transform3D(Basis(Vector3.UP, at.x), at + Vector3.UP * tall * 0.3)
	kit.cylinder(crown.translated_local(Vector3(0, tall * 0.15, 0)), tall * 0.42, tall * 0.8, color, &"", 6, MapMaterials.Kind.MATTE, tall * 0.14)


## A range of hills right across the view at distance "far". The crest is ragged with tree tops and
## rock, and the colour drifts over the whole face with no facet to be seen.
static func _ridge(kit: MapKit, random: RandomNumberGenerator, far: float, lean: float, tall: float, tone: Color, wooded: bool) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = int(-far)
	noise.frequency = 0.008
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.55
	const STEPS := 230
	var fringe := 3.2 if wooded else 1.4
	var rows: Array = [[], [], []]
	var tones: Array = [[], [], []]
	for i in STEPS + 1:
		var x := -460.0 + i * 920.0 / STEPS
		var h := maxf(tall * (0.62 + noise.get_noise_1d(x) * 1.2 + lean * x / 460.0), 4.0)
		var z := far + noise.get_noise_1d(x + 900.0) * 30.0
		rows[0].append(Vector3(x, h + random.randf() * fringe, z))
		rows[1].append(Vector3(x, h * (0.45 + noise.get_noise_1d(x * 1.7 + 700.0) * 0.5), z + 24.0))
		rows[2].append(Vector3(x, -5.0, z + 55.0))
		for r in 3:
			var shade := noise.get_noise_2d(x * 3.0, r * 160.0) * 0.45 + random.randf_range(-0.03, 0.03) - 0.05 * r
			tones[r].append(tone.lightened(shade) if shade > 0.0 else tone.darkened(-shade))
	_soft_slope(kit, rows, tones, Vector3(0.0, 0.55, 0.83))


## The arms of the bay, east and west, shaded as softly as the hills.
static func _headland(kit: MapKit, random: RandomNumberGenerator, side: float) -> void:
	var tone := Color("3c4142")
	var rows: Array = [[], []]
	var tones: Array = [[], []]
	const STEPS := 96
	for i in STEPS + 1:
		var z := -200.0 + i * 400.0 / STEPS
		var h := 14.0 + 20.0 * pow(sin(i * 0.055 + side), 2.0) + random.randf_range(-1.6, 1.6)
		rows[0].append(Vector3(side * (175.0 + sin(i * 0.31) * 9.0), h, z))
		rows[1].append(Vector3(side * 130.0, -5.0, z))
		for r in 2:
			var shade := sin(i * 0.23 + r * 2.0) * 0.06 + random.randf_range(-0.03, 0.03) - 0.07 * r
			tones[r].append(tone.lightened(shade) if shade > 0.0 else tone.darkened(-shade))
	_soft_slope(kit, rows, tones, Vector3(-side * 0.83, 0.55, 0.0))


## Bands of a hillside between rows of points, all with one normal so that no facet shows: only
## the colour, blended from corner to corner, tells one slope from another.
static func _soft_slope(kit: MapKit, rows: Array, tones: Array, out: Vector3) -> void:
	kit._layer = MapSurf.SMOOTH
	var batch := kit._batch(MapKit.Group.WORLD, rows[0][0])
	for r in rows.size() - 1:
		for i in rows[r].size() - 1:
			var corners := [[rows[r][i], tones[r][i]], [rows[r][i + 1], tones[r][i + 1]], [rows[r + 1][i + 1], tones[r + 1][i + 1]],
					[rows[r + 1][i], tones[r + 1][i]]]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var order := tri.duplicate()
				var a: Vector3 = corners[order[0]][0]
				var face := (Vector3(corners[order[2]][0]) - a).cross(Vector3(corners[order[1]][0]) - a)
				# Godot shows the side that winds clockwise.
				if face.dot(out) < 0.0:
					order.reverse()
				for n: int in order:
					var p: Vector3 = corners[n][0]
					kit._vertex(batch, p, out, corners[n][1], Vector2(p.x + p.z, p.y) * 0.02, Vector3.RIGHT)


## Two tall stacks up the coast, smoke drifting from them.
static func _stacks_far(map: Drydock, kit: MapKit) -> void:
	for at: Array in [[104.0, -110.0, 34.0], [116.0, -118.0, 28.0]]:
		var foot := Vector3(at[0], -1.0, at[1])
		kit.cylinder(Transform3D(Basis.IDENTITY, foot + Vector3.UP * at[2] * 0.5), 1.8, at[2], Color("6a5048"), &"", 12, MapMaterials.Kind.MATTE, 1.2)
		kit.cylinder(Transform3D(Basis.IDENTITY, foot + Vector3.UP * (at[2] - 1.0)), 1.4, 1.2, Color("2c2c2e"), &"", 12)
		_puffs(map, foot + Vector3.UP * (at[2] + 1.0), Color(0.62, 0.5, 0.48, 0.35), 3.0, 11.0, 26.0, 16)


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
