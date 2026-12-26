class_name RangeLine
extends Object
## The shooting side: the roofed firing line, five lanes with distance signs, the
## berms behind the targets, the pattern wall, the surface samples and the rails.

const Props := preload("res://maps/common/map_props.gd")
const RAIL_TOP := 0.12
## Lane middles across the firing line, and the distance of the target in each.
const LANE_X: Array[float] = [-4.8, -2.4, 0.0, 2.4, 4.8]
const DISTANCES: Array[int] = [10, 25, 50, 75, 100]
const LANE_EDGES: Array[float] = [-6.0, -3.6, -1.2, 1.2, 3.6, 6.0]
## Weathered galvanised tin, for the backs of boards.
const BACK := Color("8b9296")
## Board heights, chosen so that from the line no board sits in front of another.
const SIGN_HEIGHTS: Array[float] = [2.25, 2.6, 3.0, 3.1, 4.7]


static func build(kit: MapKit) -> void:
	_shelter(kit)
	_lanes(kit)
	_signs(kit)
	_berms(kit)
	_pattern_wall(kit)
	_samples(kit)
	_rails(kit)


static func _shelter(kit: MapKit) -> void:
	# Concrete floor with a yellow line you shoot from behind.
	kit.box(Vector3(0, -0.23, 1.7), Vector3(14.4, 0.5, 6.8), Color("8a8983"), &"concrete", 0.0, 0.02)
	_paint(kit, Vector3(0, 0.022, -0.95), Vector2(13.0, 0.12), Color("b8993f"))
	# Saw-cut joints between the slabs.
	for x: float in [-4.8, -1.2, 2.4, 6.0]:
		_paint(kit, Vector3(x, 0.012, 1.7), Vector2(0.02, 6.6), Color("4a4842"))
	_paint(kit, Vector3(0, 0.012, 2.1), Vector2(14.2, 0.02), Color("4a4842"))
	for spot: Vector2 in [Vector2(-6.6, -0.75), Vector2(6.6, -0.75), Vector2(-6.6, 4.2), Vector2(-2.4, 4.2), Vector2(2.4, 4.2), Vector2(6.6, 4.2)]:
			var x := spot.x
			var z := spot.y
			var top := 2.95 if z < 0.0 else 3.3
			kit.box(Vector3(x, top * 0.5, z), Vector3(0.16, top, 0.16), Props.DARK_WOOD, &"wood", 0.0, 0.025)
			kit.box(Vector3(x, 0.06, z), Vector3(0.32, 0.12, 0.32), Props.DARK_CONCRETE, &"", 0.0, 0.03)
	kit.box(Vector3(0, 2.92, -0.75), Vector3(13.8, 0.2, 0.16), Props.DARK_WOOD, &"", 0.0, 0.025)
	kit.box(Vector3(0, 3.27, 4.2), Vector3(13.8, 0.2, 0.16), Props.DARK_WOOD, &"", 0.0, 0.025)
	var slope := Basis(Vector3.RIGHT, atan2(-0.35, 4.95))
	for x: float in [-6.6, -3.6, -1.2, 1.2, 3.6, 6.6]:
		kit.box_xf(Transform3D(slope, Vector3(x, 3.17, 1.72)), Vector3(0.1, 0.14, 6.0), Props.WOOD, &"", 0.015)
	Props.corrugated(kit, Transform3D(slope, Vector3(0, 3.26, 1.72)), 14.4, 6.2, Color("7d8684"))
	# Purlins under the sheets, across the rafters.
	for along: float in [-2.0, -0.4, 1.2, 2.5]:
		kit.box_xf(Transform3D(slope, Vector3(0, 3.17, 1.72)).translated_local(Vector3(0, 0.055, along)), Vector3(14.0, 0.05, 0.09), Props.WOOD, &"", 0.0)
	# Back wall of timber boards along the ends, and a bench of kit at each side.
	for x: float in [-6.6, 6.6]:
		for i in 4:
			kit.box(Vector3(x, 0.2 + i * 0.24, 3.0), Vector3(0.08, 0.2, 2.2), Props.WOOD.darkened(0.08 * (i % 2)), &"", 0.0, 0.015)
		kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(x, 0.52, 3.0)), Vector3(0.12, 1.04, 2.2), &"wood")
	for x: float in [-5.7, 5.7]:
		kit.box(Vector3(x, 0.78, 3.2), Vector3(0.9, 0.08, 1.9), Props.WOOD, &"wood", 0.0, 0.015)
		for z: float in [2.4, 4.0]:
			kit.box(Vector3(x, 0.37, z), Vector3(0.74, 0.74, 0.08), Props.STEEL, &"metal", 0.0, 0.015, MapMaterials.Kind.METAL)
		for i in 3:
			kit.box(Vector3(x + (i % 2) * 0.12 - 0.06, 0.93, 2.65 + i * 0.5), Vector3(0.34, 0.22, 0.2), Props.OLIVE, &"", i * 17.0 - 12.0, 0.03)
	# Lane boards hanging from the front beam on two short chains.
	for i in 5:
		var x := LANE_X[i]
		kit.board("lane%d" % (i + 1), Transform3D(Basis.IDENTITY, Vector3(x, 2.64, -0.72)), 0.3, Color("2a2723"), &"", 0.04)
		for side: float in [-0.4, 0.4]:
			kit.box(Vector3(x + side, 2.82, -0.72), Vector3(0.012, 0.08, 0.012), Props.STEEL, &"", 0.0, 0.0, MapMaterials.Kind.METAL)


static func _lanes(kit: MapKit) -> void:
	var flat := Basis(Vector3.RIGHT, -PI * 0.5)
	for i in 5:
		var x := LANE_X[i]
		kit.hang("n%d" % (i + 1), Transform3D(flat, Vector3(x, 0.02, -0.33)), 0.62)
		kit.hang("n%d" % (i + 1), Transform3D(flat, Vector3(x, 0.01, -3.2)), 1.3, Color(0.85, 0.82, 0.74))
		# Sandbags to rest behind, with room to walk round them.
		Props.sandbags(kit, Vector3(x - 0.75, 0, -1.9), Vector3(x + 0.75, 0, -1.9), 3)
	for edge: float in LANE_EDGES:
		# Waist-high timber divider at the line.
		for y: float in [0.45, 0.8]:
			kit.box(Vector3(edge, y, 0.15), Vector3(0.1, 0.16, 1.5), Props.WOOD, &"wood", 0.0, 0.02)
		for z: float in [-0.55, 0.85]:
			kit.box(Vector3(edge, 0.46, z), Vector3(0.14, 0.92, 0.14), Props.DARK_WOOD, &"wood", 0.0, 0.025)
		kit.collide_people(Transform3D(Basis.IDENTITY, Vector3(edge, 0.45, 0.15)), Vector3(0.14, 0.9, 1.56))
		# Low sleepers run on down range, with a marker post now and then.
		var z := -3.0
		while z > -100.0:
			kit.box(Vector3(edge, 0.06, z - 1.9), Vector3(0.18, 0.12, 3.6), Props.DARK_WOOD.lightened(0.05), &"wood", 0.0, 0.025)
			z -= 4.0
		for d: int in [10, 25, 50, 75]:
			kit.box(Vector3(edge, 0.33, -d), Vector3(0.11, 0.66, 0.11), Props.WHITE, &"", 0.0, 0.015)
			kit.box(Vector3(edge, 0.69, -d), Vector3(0.125, 0.06, 0.125), Props.DARK_CONCRETE, &"", 0.0, 0.01)
			kit.hang("post%d" % d, Transform3D(Basis.IDENTITY, Vector3(edge, 0.54, -d + 0.056)), 0.105)


## A board above and behind each target, bigger the further away it is.
static func _signs(kit: MapKit) -> void:
	for i in 5:
		var distance := DISTANCES[i]
		var x := LANE_X[i]
		var height := (0.2 + distance * 0.0085) * 1.4
		var width := MapSigns.width_of("dist%d" % distance, height)
		var z := -distance - 0.7
		var y: float = SIGN_HEIGHTS[i]
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(x + side * (width * 0.5 - 0.06), y * 0.5, z - 0.06), Vector3(0.07, y, 0.07), Props.STEEL, &"metal", 0.0, 0.0, MapMaterials.Kind.METAL)
		kit.board("dist%d" % distance, Transform3D(Basis.IDENTITY, Vector3(x, y, z)), height, BACK, &"metal", 0.05)
		_battens(kit, Vector3(x, y, z - 0.025), width, height)


## The back of a tin board: two timber battens screwed across it, and a strut between.
static func _battens(kit: MapKit, at: Vector3, width: float, height: float) -> void:
	var timber := Color("665849")
	for side: float in [-0.3, 0.3]:
		kit.box(at + Vector3(0, side * height, -0.02), Vector3(width * 0.94, height * 0.11, 0.04), timber, &"", 0.0, 0.0)
		for x: float in [-0.4, 0.4]:
			kit.box(at + Vector3(x * width, side * height, -0.045), Vector3(0.022, 0.022, 0.012), Props.STEEL, &"", 0.0, 0.0, MapMaterials.Kind.METAL)
	var slant := Basis(Vector3.BACK, atan2(height * 0.6, width * 0.7))
	kit.box_xf(Transform3D(slant, at + Vector3(0, 0, -0.012)), Vector3(Vector2(width * 0.7, height * 0.6).length(), height * 0.08, 0.02), timber.darkened(0.15), &"", 0.0)


static func _berms(kit: MapKit) -> void:
	# Behind the targets, along the east side, and behind the moving targets.
	bank(kit, Vector3(-21, 0, -110.5), Vector3(15, 0, -110.5), 5.2, 4.6, 1.4)
	bank(kit, Vector3(17.0, 0, -22), Vector3(15.5, 0, -108), 2.6, 3.0, 0.8)
	bank(kit, Vector3(-20, 0, -38), Vector3(-7.5, 0, -38), 2.8, 2.6, 0.7)
	for x: float in [-7.2, 7.2]:
		Props.sandbags(kit, Vector3(x - 0.9, 0, -106.0), Vector3(x + 0.9, 0, -106.0), 5)


## A lumpy earth bank: from one end to the other, so high, sloping down both sides.
static func bank(kit: MapKit, from: Vector3, to: Vector3, height: float, slope: float, crest: float) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = int(absf(from.x * 13.0 + from.z * 7.0))
	var run := to - from
	var count := maxi(2, roundi(run.length() / 3.2))
	var side := run.normalized().cross(Vector3.UP)
	var rows: Array[PackedVector3Array] = []
	for i in count + 1:
		var at := from + run * (float(i) / count)
		var tall := height * random.randf_range(0.84, 1.14) * (0.45 if i == 0 or i == count else 1.0)
		var lean := random.randf_range(-0.3, 0.3)
		rows.append(PackedVector3Array([
			at - side * (slope + crest * 0.5),
			at - side * (slope * 0.55 + crest * 0.5) + Vector3.UP * tall * (0.56 + random.randf_range(-0.1, 0.1)),
			at - side * (crest * 0.5 - lean) + Vector3.UP * tall,
			at + side * (crest * 0.5 + lean) + Vector3.UP * tall * 0.95,
			at + side * (slope + crest * 0.5)]))
	for i in count:
		var hull := rows[i].duplicate()
		hull.append_array(rows[i + 1])
		kit.collide_convex(hull, &"dirt")
	_heap(kit, rows)
	for i in count:
		# Clumps here and there over the crest and down both slopes, never along one line.
		for k in random.randi_range(1, 4):
			var middle := Vector2(random.randf(), random.randf_range(0.0, 3.99))
			for n in random.randi_range(2, 6):
				var t := clampf(middle.x + random.randf_range(-0.2, 0.2), 0.0, 1.0)
				var u := clampf(middle.y + random.randf_range(-0.35, 0.35), 0.0, 3.99)
				var strip := int(u)
				var spot := rows[i][strip].lerp(rows[i][strip + 1], u - strip).lerp(rows[i + 1][strip].lerp(rows[i + 1][strip + 1], u - strip), t)
				Props.grass(kit, spot + Vector3.DOWN * 0.06, random.randf_range(0.18, 0.46))
		for edge: int in [0, 4]:
			for n in 3:
				Props.grass(kit, rows[i][edge].lerp(rows[i + 1][edge], random.randf()), random.randf_range(0.15, 0.4))


## The look of a bank: the same shape as its colliders, cut finer, roughened a little and
## smooth-shaded, with bare earth low down and turf on top.
static func _heap(kit: MapKit, rows: Array[PackedVector3Array]) -> void:
	const CUT := 3
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.5
	var along := (rows.size() - 1) * CUT
	var across := 4 * CUT
	var grid: Array[PackedVector3Array] = []
	for i in along + 1:
		var r := mini(i / CUT, rows.size() - 2)
		var t := float(i - r * CUT) / CUT
		var line := PackedVector3Array()
		for j in across + 1:
			var k := mini(j / CUT, 3)
			var u := float(j - k * CUT) / CUT
			var p := rows[r][k].lerp(rows[r][k + 1], u).lerp(rows[r + 1][k].lerp(rows[r + 1][k + 1], u), t)
			if j > 0 and j < across:
				p.y += noise.get_noise_2d(p.x, p.z) * 0.14
			line.append(p)
		grid.append(line)
	var normal := func(i: int, j: int) -> Vector3:
		var a := grid[mini(i + 1, along)][j] - grid[maxi(i - 1, 0)][j]
		var b := grid[i][mini(j + 1, across)] - grid[i][maxi(j - 1, 0)]
		var n := a.cross(b).normalized()
		return -n if n.y < 0.0 else n
	var weight := func(p: Vector3) -> Color:
		var turf := clampf(noise.get_noise_2d(p.x * 0.6, p.z * 0.6 + p.y) * 2.5 + p.y * 0.22 - 0.25, 0.0, 1.0)
		return Color(turf, 1.0 - turf, clampf(noise.get_noise_2d(p.z, p.x) * 1.5, 0.0, 0.5))
	for i in along:
		for j in across:
			var corners := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var points := PackedVector3Array()
				var normals := PackedVector3Array()
				var weights := PackedColorArray()
				for c: int in tri:
					var p := grid[corners[c][0]][corners[c][1]]
					points.append(p)
					normals.append(normal.call(corners[c][0], corners[c][1]))
					weights.append(weight.call(p))
				kit.ground(points, normals, weights)
	# Close the two ends.
	for end: int in [0, along]:
		var out := (grid[end][across / 2] - grid[absi(end - 1)][across / 2]) * Vector3(1, 0, 1)
		var flat := out.normalized()
		for j in range(1, across):
			var earth := Color(0, 1, 0)
			kit.ground(PackedVector3Array([grid[end][0], grid[end][j], grid[end][j + 1]]),
					PackedVector3Array([flat, flat, flat]), PackedColorArray([earth, earth, earth]))


## A pale wall with a cross at eye height, to read the recoil pattern from the marks.
static func _pattern_wall(kit: MapKit) -> void:
	var at := Vector3(10.6, 0, -15.0)
	kit.box(at + Vector3.UP * 2.0, Vector3(5.0, 4.0, 0.4), Color("cfccc0").darkened(0.14), &"concrete", 0.0, 0.03)
	kit.box(at + Vector3.UP * 4.08, Vector3(5.3, 0.16, 0.56), Props.DARK_CONCRETE, &"", 0.0, 0.03)
	for side: float in [-2.65, 2.65]:
		kit.box(at + Vector3(side, 1.9, -0.1), Vector3(0.34, 3.8, 0.7), Props.DARK_CONCRETE, &"concrete", 0.0, 0.05)
	var face := at + Vector3(0, 1.62, 0.203)
	var ink := Color("3a3f43")
	var front := Basis(Vector3.RIGHT, PI * 0.5)
	kit.paint(Transform3D(front, face), Vector2(1.0, 0.025), ink)
	kit.paint(Transform3D(front, face + Vector3(0, 0, 0.001)), Vector2(0.025, 1.0), ink)
	kit.paint(Transform3D(front, face + Vector3(0, 0, 0.002)), Vector2(0.09, 0.09), Props.ORANGE)
	# Half-metre ticks to judge the size of a group.
	for step: float in [-2.0, -1.5, -1.0, 1.0, 1.5, 2.0]:
		kit.paint(Transform3D(front, face + Vector3(step, 0, 0)), Vector2(0.015, 0.14), ink.lightened(0.25))
	for step: float in [-1.5, -1.0, 1.0, 1.5, 2.0]:
		kit.paint(Transform3D(front, face + Vector3(0, step, 0)), Vector2(0.14, 0.015), ink.lightened(0.25))
	kit.hang("pattern", Transform3D(Basis.IDENTITY, face + Vector3(-1.2, 1.9, 0)), 0.22)
	# Where to stand.
	_paint(kit, Vector3(10.6, 0.02, 0.0), Vector2(1.6, 0.14), Props.ORANGE)
	kit.hang("m15", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(10.6, 0.018, 0.55)), 0.45)


## Five blocks of different stuff side by side, to compare sounds and marks.
static func _samples(kit: MapKit) -> void:
	const X := -10.4
	var side := Basis(Vector3.UP, PI * 0.5)
	var names: Array[String] = ["s_concrete", "s_metal", "s_wood", "s_dirt", "s_gel"]
	for i in 5:
		var z := 0.4 + i * 1.7
		kit.box(Vector3(X, 0.11, z), Vector3(1.0, 0.22, 1.35), Props.DARK_CONCRETE, &"concrete", 0.0, 0.035)
		match i:
			0:
				kit.box(Vector3(X, 0.92, z), Vector3(0.6, 1.4, 1.1), Props.CONCRETE, &"concrete", 0.0, 0.05)
			1:
				kit.box(Vector3(X, 0.92, z), Vector3(0.24, 1.4, 1.1), Color("77858f"), &"metal", 0.0, 0.03, MapMaterials.Kind.METAL)
				for dy: float in [-0.6, 0.6]:
					for dz: float in [-0.45, 0.45]:
						kit.box(Vector3(X + 0.13, 0.92 + dy, z + dz), Vector3(0.04, 0.08, 0.08), Props.STEEL, &"", 0.0, 0.02, MapMaterials.Kind.METAL)
			2:
				for k in 5:
					kit.box(Vector3(X, 0.36 + k * 0.28, z), Vector3(0.4, 0.27, 1.1), Props.WOOD.darkened(0.12 * (k % 2)), &"", 0.0, 0.025)
				kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(X, 0.92, z)), Vector3(0.4, 1.4, 1.1), &"wood")
			3:
				for k in 7:
					Props.sandbags(kit, Vector3(X, 0.22 + k * 0.2, z - 0.55), Vector3(X, 0.22 + k * 0.2, z + 0.55), 1)
			4:
				kit.box(Vector3(X, 0.42, z), Vector3(0.5, 0.4, 0.9), Props.STEEL, &"metal", 0.0, 0.03, MapMaterials.Kind.METAL)
				kit.box(Vector3(X, 1.12, z), Vector3(0.44, 1.0, 0.8), Color("c4705a"), &"flesh", 0.0, 0.09)
		kit.board(names[i], Transform3D(side, Vector3(X + 0.52, 0.12, z)), 0.15, Color("8a877c"), &"", 0.02)
	kit.hang("surfaces", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-8.8, 0.012, 3.8)), 0.4)


static func _rails(kit: MapKit) -> void:
	for z: float in [-28.0, -32.0]:
		for dz: float in [-0.11, 0.11]:
			kit.box(Vector3(-13.5, RAIL_TOP - 0.03, z + dz), Vector3(10.4, 0.06, 0.05), Props.STEEL, &"", 0.0, 0.01, MapMaterials.Kind.METAL)
		for i in 14:
			kit.box(Vector3(-18.4 + i * 0.75, 0.035, z), Vector3(0.18, 0.07, 0.6), Props.DARK_WOOD, &"", 0.0, 0.012)
		for x: float in [-18.9, -8.1]:
			kit.box(Vector3(x, 0.2, z), Vector3(0.3, 0.4, 0.5), Props.ORANGE, &"metal", 0.0, 0.05)
		kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(-13.5, 0.05, z)), Vector3(10.4, 0.1, 0.3), &"metal")
	var y := 2.6
	for x: float in [-19.3, -18.1]:
		kit.box(Vector3(x, y * 0.5, -33.6), Vector3(0.09, y, 0.09), Props.STEEL, &"metal", 0.0, 0.015, MapMaterials.Kind.METAL)
	kit.board("rails", Transform3D(Basis.IDENTITY, Vector3(-18.7, y, -33.52)), 0.8, BACK, &"metal", 0.05)
	_battens(kit, Vector3(-18.7, y, -33.545), MapSigns.width_of("rails", 0.8), 0.8)


static func _paint(kit: MapKit, at: Vector3, size: Vector2, color: Color) -> void:
	kit.paint(Transform3D(Basis.IDENTITY, at), size, color)
