class_name RangeScenery
extends Object
## The island around the range: ground, sea, cliffs, headlands, the lighthouse and
## radio mast far off, the fences, and the things parked behind the firing line.

## Where the land ends.
const WEST := -36.0
const NORTH := -126.0
const EAST := 58.0
const SOUTH := 64.0
const SEA_LEVEL := -4.0
const GRAVEL := Color("756b5f")
const ROCK := Color("52565a")
const FAR_GREEN := Color("414f3c")
const FENCE_WEST := -33.4
const Props := preload("res://maps/common/map_props.gd")
## Ways people have trodden into the gravel: from, to.
const PATHS := [
	[Vector2(0, 4.6), Vector2(8.5, 8.0)], [Vector2(8.5, 8.0), Vector2(11.0, 7.7)], [Vector2(-5.5, 3.5), Vector2(-14.0, 17.0)],
	[Vector2(-14.0, 17.0), Vector2(-27.0, 5.0)], [Vector2(8.5, 8.0), Vector2(9.0, 19.5)], [Vector2(-6.5, 2.0), Vector2(-11.8, -1.5)],
]


static func build(map: Node3D, kit: MapKit) -> void:
	_ground(kit)
	# Below the lip nothing needs to cast a shadow, so the coast has a kit of its own.
	var low := MapKit.new()
	low.casts_shadows = false
	map.add_child(low)
	low.cached("coast")
	_coast(low)
	low.finish()
	_sea(map)
	_far(map)
	RangeLandmarks.build(map)
	_boundaries(map)
	_yard_side(kit)
	_behind(kit)
	_growth(kit)


static func _ground(kit: MapKit) -> void:
	var noise := _ground_noise()
	var step := 2.0
	var up := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	# Each grid point is worked out once and shared by the squares around it.
	var wide := int((EAST - WEST) / step)
	var deep := int((SOUTH - NORTH) / step)
	var points := PackedVector3Array()
	var weights := PackedColorArray()
	for i in wide + 1:
		for k in deep + 1:
			var at := Vector3(WEST + i * step, 0.0, NORTH + k * step)
			points.append(at)
			weights.append(_ground_weights(at.x, at.z, noise))
	for i in wide:
		for k in deep:
			var n := i * (deep + 1) + k
			var corners := [n, n + deep + 1, n + deep + 2, n + 1]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var p: int = corners[tri[0]]
				var q: int = corners[tri[1]]
				var r: int = corners[tri[2]]
				kit.ground(PackedVector3Array([points[p], points[q], points[r]]), up, PackedColorArray([weights[p], weights[q], weights[r]]))
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3((WEST + EAST) * 0.5, -0.5, (NORTH + SOUTH) * 0.5)), Vector3(EAST - WEST, 1.0, SOUTH - NORTH), &"dirt")


static func _ground_noise() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.06
	return noise


## How much grass (red), bare earth (green) and gravel (blue) lie at a spot: grass where
## nobody goes, gravel where trucks stand, earth down the lanes and along trodden paths.
static func _ground_weights(x: float, z: float, noise: FastNoiseLite) -> Color:
	var patch := noise.get_noise_2d(x, z)
	var ragged := patch * 2.5
	var grass := clampf(0.8 + noise.get_noise_2d(x * 2.3 + 40.0, z * 2.3) * 1.5, 0.0, 1.0)
	var weights := Color(grass, 1.0 - grass, clampf(noise.get_noise_2d(x * 1.7, z * 1.7 + 9.0) * 2.0 - 0.5, 0.0, 1.0))
	var lanes := absf(x) < 7.0 + ragged and z > -108.0 and z < 0.0
	var apron := x > -31.0 + ragged and x < 30.0 and z > -3.0 + ragged and z < 26.0 + ragged
	var road := absf(x - 3.0 - sin(z * 0.11) * 2.0) < 3.0 + ragged * 0.5 and z >= 24.0
	var bay := x > -20.0 + ragged and x < -6.0 and z > -37.0 and z < -24.0 + ragged
	var wall_path := x > 5.0 and x < 14.0 + ragged and z > -17.0 and z <= 0.0
	if lanes or bay or wall_path:
		weights = Color(clampf(patch * 0.7 - 0.05, 0.0, 0.5), 1.0, clampf(0.25 - patch, 0.0, 0.6))
	if apron or road:
		var stones := clampf(0.62 + patch * 1.4, 0.15, 1.0)
		weights = Color(clampf(-patch * 1.2 - 0.3, 0.0, 0.3), 1.0 - stones, stones)
	var here := Vector2(x, z)
	for path: Array in PATHS:
		var near := Geometry2D.get_closest_point_to_segment(here, path[0], path[1])
		if here.distance_to(near) < 1.1 + ragged * 0.35:
			weights = Color(0.0, 1.0, clampf(patch, 0.0, 0.3))
	return weights


## The broken rock edge where the land drops into the water.
static func _coast(kit: MapKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 8
	kit.surf = MapSurf.ROCK
	_cliff(kit, random, Vector3(WEST, 0, SOUTH), Vector3(WEST, 0, NORTH), Vector3.LEFT)
	_cliff(kit, random, Vector3(WEST, 0, NORTH), Vector3(EAST, 0, NORTH), Vector3.FORWARD)
	_cliff(kit, random, Vector3(EAST, 0, NORTH), Vector3(EAST, 0, SOUTH), Vector3.RIGHT)
	_cliff(kit, random, Vector3(EAST, 0, SOUTH), Vector3(WEST, 0, SOUTH), Vector3.BACK)
	kit.surf = -1


static func _cliff(kit: MapKit, random: RandomNumberGenerator, from: Vector3, to: Vector3, out: Vector3) -> void:
	var count := int(from.distance_to(to) / 3.5)
	var lip: Array[Vector3] = [from]
	var foot: Array[Vector3] = [from + out * 2.0 + Vector3.DOWN * 4.6]
	for i in range(1, count + 1):
		var at := from.lerp(to, float(i) / count)
		lip.append(at + (out * random.randf_range(-0.3, 1.1) if i < count else Vector3.ZERO))
		foot.append(at + out * random.randf_range(1.0, 4.0) + Vector3.DOWN * 4.6)
	for i in count:
		var inside := (lip[i] + lip[i + 1]) * 0.5 - out * 6.0 + Vector3.DOWN * 3.0
		var tone := ROCK.lerp(Color("6e6a5e"), random.randf())
		var middle := lip[i].lerp(foot[i + 1], 0.5) + out * random.randf_range(0.2, 1.6)
		_craggy(kit, lip[i], lip[i + 1], middle, inside, tone.lightened(0.08), 2)
		_craggy(kit, lip[i + 1], foot[i + 1], middle, inside, tone, 2)
		_craggy(kit, foot[i + 1], foot[i], middle, inside, tone.darkened(0.2), 2)
		_craggy(kit, foot[i], lip[i], middle, inside, tone, 2)
		# Turf that hangs over the lip fills the gap the jitter leaves.
		var a := lip[i] + Vector3.UP * 0.02
		var b := lip[i + 1] + Vector3.UP * 0.02
		var c := from.lerp(to, float(i + 1) / count) - out * 0.5 + Vector3.UP * 0.02
		var d := from.lerp(to, float(i) / count) - out * 0.5 + Vector3.UP * 0.02
		var up := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
		var turf := Color(1, 0.3, 0)
		kit.ground(PackedVector3Array([a, b, c]), up, PackedColorArray([turf, turf, turf]))
		kit.ground(PackedVector3Array([a, c, d]), up, PackedColorArray([turf, turf, turf]))
		for n in 2:
			kit.tuft(a.lerp(b, random.randf()) - out * random.randf_range(0.0, 0.5), random.randf_range(0.25, 0.5))
		if random.randf() < 0.36:
			var size := random.randf_range(1.0, 3.4)
			kit.rock(foot[i] + out * random.randf_range(0.3, 3.0) + Vector3.UP * 0.6, Vector3(size, size * 0.8, size), ROCK.darkened(0.15))


## A rock face broken into smaller ones. The same point always moves the same way, so
## neighbouring faces stay joined.
static func _craggy(kit: MapKit, a: Vector3, b: Vector3, c: Vector3, inside: Vector3, tone: Color, levels: int) -> void:
	if levels == 0:
		kit.polygon(PackedVector3Array([a, b, c]), inside, tone, MapMaterials.Kind.MATTE)
		return
	var ab := _knock((a + b) * 0.5, a.distance_to(b))
	var bc := _knock((b + c) * 0.5, b.distance_to(c))
	var ca := _knock((c + a) * 0.5, c.distance_to(a))
	for tri: Array in [[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]]:
		_craggy(kit, tri[0], tri[1], tri[2], inside, tone, levels - 1)


static func _knock(p: Vector3, edge: float) -> Vector3:
	# The lip of the cliff stays put so the turf meets it.
	if p.y > -0.3:
		return p
	var k := p * 37.0
	return p + Vector3(sin(k.y + k.z * 1.7), sin(k.x * 1.3 + k.z) * 0.6, sin(k.x + k.y * 1.9)) * edge * 0.11


static func _sea(map: Node3D) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://maps/common/sea.gdshader")
	material.set_shader_parameter(&"ripples", MapAtmosphere.noise())
	material.set_shader_parameter(&"deep", Color("1d3a47"))
	material.set_shader_parameter(&"far_water", Color("3b5360"))
	material.set_shader_parameter(&"shore", Vector4(WEST - 2.0, NORTH - 2.0, EAST + 2.0, SOUTH + 2.0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(900, 900)
	plane.material = material
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.position = Vector3(0, SEA_LEVEL, -80)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(sea)


## Everything too far to reach: layered headlands, sea stacks, lighthouse and mast.
static func _far(map: Node3D) -> void:
	var kit := MapKit.new()
	kit.chunk = 2000.0
	kit.casts_shadows = false
	kit.variation = 0.07
	map.add_child(kit)
	kit.cached("far")
	var random := RandomNumberGenerator.new()
	random.seed = 21
	# A near headland to the north east, a taller one behind it and hills inland.
	_ridge(map, random, [Vector3(30, 7, -165), Vector3(55, 17, -185), Vector3(80, 21, -200), Vector3(130, 24, -185), Vector3(190, 18, -140)], 34.0)
	_ridge(map, random, [Vector3(-10, 3, -305), Vector3(30, 26, -325), Vector3(80, 40, -320), Vector3(150, 34, -290), Vector3(230, 45, -220)], 60.0)
	_ridge(map, random, [Vector3(58, 3, -110), Vector3(64, 8, -60), Vector3(72, 11, 0), Vector3(66, 9, 58), Vector3(20, 12, 88), Vector3(-30, 8, 82), Vector3(-48, -3, 66)], 20.0)
	# A low island far out to the west.
	_ridge(map, random, [Vector3(-330, -3, -40), Vector3(-310, 14, -90), Vector3(-300, 9, -130), Vector3(-295, -3, -170)], 30.0)
	for stack: Array in [[-62.0, -70.0, 7.0], [-70.0, -78.0, 4.0], [-90.0, 10.0, 5.0], [-48.0, -150.0, 6.0]]:
		_stack(map, random, Vector3(stack[0], SEA_LEVEL - 1.0, stack[1]), stack[2] * 0.6, stack[2] * 1.7)
	_lighthouse(kit, Vector3(-105, SEA_LEVEL, -235))
	_mast(kit, Vector3(84, 19, -204))
	kit.finish()


## A pillar of rock standing in the sea.
static func _stack(map: Node3D, random: RandomNumberGenerator, at: Vector3, radius: float, height: float) -> void:
	const ROUND := 24
	const RISE := 12
	var noise := FastNoiseLite.new()
	noise.seed = int(at.x)
	noise.frequency = 0.13
	noise.fractal_octaves = 4
	var rows: Array[PackedVector3Array] = []
	for r in RISE + 1:
		var t := float(r) / RISE
		var wide := radius * lerpf(1.35, 0.4, pow(t, 1.6)) * (0.3 if r == RISE else 1.0)
		var row := PackedVector3Array()
		for i in ROUND + 1:
			var a := TAU * (i % ROUND) / ROUND
			var out := Vector3(cos(a), 0, sin(a))
			var p := at + out * wide + Vector3.UP * height * t
			p += out * noise.get_noise_3dv(p * 1.4) * radius * 0.45 + Vector3.UP * noise.get_noise_3dv(p * 2.0 + Vector3.ONE * 30.0) * height * 0.05
			row.append(p)
		rows.append(row)
	_terrain(map, rows, at + Vector3.UP * height * 0.4, random)


## A long hill: the points give the crest, the skirt falls to sea level either side.
static func _ridge(map: Node3D, random: RandomNumberGenerator, crest: Array, half_width: float) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = int(half_width)
	noise.frequency = 0.025
	noise.fractal_octaves = 5
	var rows: Array[PackedVector3Array] = []
	const STEPS := 9
	const ACROSS := 10
	for i in crest.size() - 1:
		for s in STEPS + (1 if i == crest.size() - 2 else 0):
			var point: Vector3 = (crest[i] as Vector3).lerp(crest[i + 1], float(s) / STEPS)
			var along: Vector3 = ((crest[i + 1] as Vector3) - (crest[i] as Vector3)) * Vector3(1, 0, 1)
			var across := along.normalized().cross(Vector3.UP)
			var row := PackedVector3Array()
			for k in range(-ACROSS, ACROSS + 1, 2):
				var side := float(k) / ACROSS
				var p := point + across * half_width * side
				var rise := pow(maxf(cos(side * PI * 0.5), 0.0), 0.9)
				p.y = lerpf(SEA_LEVEL - 1.0, maxf(SEA_LEVEL, point.y), rise)
				p.y += noise.get_noise_2d(p.x, p.z) * 11.0 * rise + noise.get_noise_2d(p.x * 4.0, p.z * 4.0) * 2.5 * rise
				p.x += noise.get_noise_2d(p.z * 2.0, p.x) * 9.0
				row.append(p)
			rows.append(row)
	_terrain(map, rows, Vector3.ZERO, random)


## A smooth-shaded grid of rock and rough grass, seen only from far off.
static func _terrain(map: Node3D, rows: Array[PackedVector3Array], inside: Vector3, _random: RandomNumberGenerator) -> void:
	var wide := rows[0].size()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for r in rows.size():
		for k in wide:
			var p := rows[r][k]
			var a := rows[mini(r + 1, rows.size() - 1)][k] - rows[maxi(r - 1, 0)][k]
			var b := rows[r][mini(k + 1, wide - 1)] - rows[r][maxi(k - 1, 0)]
			var n := a.cross(b).normalized()
			var outward := p - inside if inside != Vector3.ZERO else Vector3.UP
			points.append(p)
			normals.append(-n if n.dot(outward) < 0.0 else n)
	for r in rows.size() - 1:
		for k in wide - 1:
			var a := r * wide + k
			var quad := [a, a + 1, a + wide + 1, a + wide]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var i: int = quad[tri[0]]
				var j: int = quad[tri[1]]
				var l: int = quad[tri[2]]
				if (points[l] - points[i]).cross(points[j] - points[i]).dot(normals[i] + normals[j] + normals[l]) < 0.0:
					indices.append_array(PackedInt32Array([i, l, j]))
				else:
					indices.append_array(PackedInt32Array([i, j, l]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = load("res://art/world/hills.gdshader")
	material.set_shader_parameter(&"albedo_maps", MapSurf.albedo())
	material.set_shader_parameter(&"noise_map", MapSurf.noise())
	mesh.surface_set_material(0, material)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(view)


static func _lighthouse(kit: MapKit, at: Vector3) -> void:
	for i in 6:
		var a := i * 1.1
		kit.rock(at + Vector3(cos(a) * 7.0, 0.5, sin(a) * 7.0), Vector3(12, 7, 12), ROCK)
	kit.rock(at + Vector3.UP * 2.5, Vector3(16, 9, 16), ROCK.lightened(0.05))
	var base := at + Vector3.UP * 5.5
	var white := Color("e8e6dd")
	var red := Color("a8432f")
	var height := 0.0
	var radius := 3.4
	for i in 5:
		kit.cylinder(Transform3D(Basis.IDENTITY, base + Vector3.UP * (height + 2.5)), radius, 5.0, red if i % 2 == 1 else white, &"", 12, MapMaterials.Kind.MATTE, radius - 0.32)
		height += 5.0
		radius -= 0.32
	kit.cylinder(Transform3D(Basis.IDENTITY, base + Vector3.UP * (height + 0.3)), 2.7, 0.6, Color("2f3336"), &"", 12)
	kit.cylinder(Transform3D(Basis.IDENTITY, base + Vector3.UP * (height + 1.7)), 1.5, 2.2, Color("ffdf9c"), &"", 10, MapMaterials.Kind.GLOW)
	kit.cylinder(Transform3D(Basis.IDENTITY, base + Vector3.UP * (height + 3.6)), 2.0, 1.6, red.darkened(0.2), &"", 10, MapMaterials.Kind.MATTE, 0.2)
	# The keeper's house beside it.
	kit.box(base + Vector3(7.5, 0.4, 2), Vector3(8, 4.4, 5), white)
	kit.box(base + Vector3(7.5, 3.0, 2), Vector3(8.6, 0.9, 5.6), red.darkened(0.25), &"", 0.0, 0.4)


static func _mast(kit: MapKit, at: Vector3) -> void:
	var height := 46.0
	var sections := 8
	for i in sections:
		var low := 4.0 * (1.0 - float(i) / sections) + 0.7
		var high := 4.0 * (1.0 - float(i + 1) / sections) + 0.7
		var y0 := height * i / sections
		var y1 := height * (i + 1) / sections
		var color := Color("a8432f") if i % 2 == 0 else Color("d9d7cf")
		var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for c in 4:
			var a := corners[c]
			var b := corners[(c + 1) % 4]
			_strut(kit, at + Vector3(a.x * low * 0.5, y0, a.y * low * 0.5), at + Vector3(a.x * high * 0.5, y1, a.y * high * 0.5), 0.42, color)
			_strut(kit, at + Vector3(a.x * low * 0.5, y0, a.y * low * 0.5), at + Vector3(b.x * high * 0.5, y1, b.y * high * 0.5), 0.24, color)
			_strut(kit, at + Vector3(a.x * high * 0.5, y1, a.y * high * 0.5), at + Vector3(b.x * high * 0.5, y1, b.y * high * 0.5), 0.24, color)
	_strut(kit, at + Vector3.UP * height, at + Vector3.UP * (height + 7.0), 0.3, Color("d9d7cf"))
	for y: float in [height * 0.72, height * 0.88]:
		kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(-1.2, y, 1.4)), 1.3, 0.4, Color("d9d7cf"), &"", 10)
	kit.box(at + Vector3.UP * (height + 7.2), Vector3.ONE * 0.8, Color("ff5a3c"), &"", 0.0, 0.2, MapMaterials.Kind.GLOW)


static func _strut(kit: MapKit, from: Vector3, to: Vector3, thick: float, color: Color) -> void:
	var run := to - from
	var up := run.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.y) < 0.99 else Vector3.RIGHT).normalized()
	side = side if side.length_squared() > 0.5 else Vector3.RIGHT
	var basis := Basis(side, up, side.cross(up))
	kit.box_xf(Transform3D(basis, (from + to) * 0.5), Vector3(thick, run.length(), thick), color, &"", 0.0)


## Walls nobody can see, so nobody walks off the island or round the back of a berm.
static func _boundaries(map: Node3D) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 0
	body.set_collision_layer_value(map.BOUNDS_LAYER, true)
	body.collision_mask = 0
	# The corners of the walkable ground, going round.
	var corners: Array[Vector2] = [Vector2(FENCE_WEST, 30), Vector2(31.6, 30), Vector2(31.6, -20), Vector2(17.5, -20),
		Vector2(17.5, -111.5), Vector2(-24, -111.5), Vector2(FENCE_WEST, -100)]
	for i in corners.size():
		var a := corners[i]
		var b := corners[(i + 1) % corners.size()]
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(a.distance_to(b) + 0.4, 14.0, 0.4)
		shape.shape = box
		shape.position = Vector3((a.x + b.x) * 0.5, 6.0, (a.y + b.y) * 0.5)
		shape.rotation.y = -(b - a).angle()
		body.add_child(shape)
	map.add_child(body)


## Fences and stacked containers along the edges of the walkable ground.
static func _yard_side(kit: MapKit) -> void:
	Props.fence(kit, Vector3(FENCE_WEST, 0, 30), Vector3(FENCE_WEST, 0, -100))
	Props.fence(kit, Vector3(FENCE_WEST, 0, -100), Vector3(-24, 0, -111.5))
	Props.fence(kit, Vector3(31.6, 0, -20), Vector3(17.5, 0, -20))
	Props.fence(kit, Vector3(31.6, 0, 30), Vector3(31.6, 0, -20))
	Props.fence(kit, Vector3(FENCE_WEST, 0, 30), Vector3(-6, 0, 30))
	Props.fence(kit, Vector3(12, 0, 30), Vector3(31.6, 0, 30))
	# A closed gate across the road.
	for x: float in [-6.0, 12.0]:
		kit.box(Vector3(x, 1.3, 30), Vector3(0.5, 2.6, 0.5), Props.DARK_CONCRETE, &"concrete")
	for y: float in [0.5, 1.0, 1.5]:
		kit.box(Vector3(3, y, 30), Vector3(17.6, 0.12, 0.08), Props.ORANGE if y > 1.2 else Props.WHITE, &"", 0.0, 0.02)
	Props.container(kit, Vector3(30.0, 0, 6.0), 90.0, Props.RUST)
	Props.container(kit, Vector3(30.0, 0, 13.0), 90.0, Props.BLUE)
	Props.container(kit, Vector3(30.0, 2.6, 9.0), 92.0, Props.ORANGE.darkened(0.15))
	Props.container(kit, Vector3(30.0, 0, 20.5), 90.0, Props.OLIVE)


## What is parked behind the firing line: the truck, containers, stores and lamps.
static func _behind(kit: MapKit) -> void:
	Props.truck(kit, Vector3(-4.0, 0, 17.0), 24.0)
	Props.container(kit, Vector3(7.0, 0, 26.0), 4.0, Props.BLUE)
	Props.container(kit, Vector3(14.0, 0, 26.5), -3.0, Props.RUST)
	Props.container(kit, Vector3(10.0, 2.6, 26.3), 2.0, Props.WHITE.darkened(0.25))
	Props.crate(kit, Vector3(3.2, 0, 14.0), Vector3(1.1, 1.0, 1.1), 14.0)
	Props.crate(kit, Vector3(4.35, 0, 14.4), Vector3(1.0, 0.8, 1.0), -6.0, Props.TAN)
	Props.crate(kit, Vector3(3.5, 1.0, 14.2), Vector3(0.8, 0.6, 0.8), 30.0)
	for i in 4:
		Props.barrel(kit, Vector3(7.6 + i * 0.68, 0, 12.6 + (i % 2) * 0.45), [Props.BLUE, Props.ORANGE, Props.BLUE, Props.STEEL][i])
	Props.sandbags(kit, Vector3(5.5, 0, 9.5), Vector3(8.5, 0, 9.5), 3)
	Props.lamp(kit, Vector3(-9.5, 0, 12.0), 20.0)
	Props.lamp(kit, Vector3(8.6, 0, 1.2), 180.0)
	# The range hut.
	kit.box(Vector3(20.0, 1.4, -13.0), Vector3(4.6, 2.8, 3.6), Color("8c8f7e"), &"wood")
	Props.corrugated(kit, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(7.0)), Vector3(20.0, 2.98, -13.0)), 5.2, 4.4, Color("7b3f33"))
	kit.box(Vector3(17.67, 1.05, -12.4), Vector3(0.1, 2.1, 1.0), Props.DARK_WOOD)
	kit.box(Vector3(17.67, 1.6, -14.0), Vector3(0.1, 0.8, 0.9), Color("26333d"), &"", 0.0, 0.02, MapMaterials.Kind.METAL)
	Props.crate(kit, Vector3(16.9, 0, -15.3), Vector3(0.9, 0.9, 0.9), 8.0)
	# A flag pole with a windsock.
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(-24.0, 2.8, -12.0)), 0.07, 5.6, Props.WHITE, &"metal", 8, MapMaterials.Kind.METAL)
	for i in 4:
		var sock := Transform3D(Basis(Vector3.FORWARD, deg_to_rad(98.0 + i * 4.0)), Vector3(-23.7 + i * 0.42, 5.4 - i * 0.07, -12.0))
		kit.cylinder(sock, 0.24 - i * 0.035, 0.42, Props.ORANGE if i % 2 == 0 else Props.WHITE, &"", 8, MapMaterials.Kind.MATTE, 0.205 - i * 0.035)


## Grass tufts and boulders, kept off the paths.
static func _growth(kit: MapKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 55
	var noise := _ground_noise()
	var placed := 0
	while placed < 420:
		var at := Vector3(random.randf_range(WEST + 1.0, 30.0), 0.0, random.randf_range(-106.0, 40.0))
		var here := _ground_weights(at.x, at.z, noise)
		# Only where it is green, and not inside the built areas.
		if here.r < 0.75 or here.b > 0.2 or (at.x > 9.0 and at.x < 29.0 and at.z > 1.0 and at.z < 24.0):
			continue
		placed += 1
		for i in 4:
			Props.grass(kit, at + Vector3(random.randf_range(-0.7, 0.7), 0, random.randf_range(-0.7, 0.7)), random.randf_range(0.16, 0.45))
	for spot: Array in [[-31.0, -14.0, 1.8], [-30.2, -15.3, 1.0], [-28.0, -44.0, 2.4], [-24.0, -70.0, 1.5], [-31.0, -82.0, 2.8],
			[-22.0, -96.0, 1.7], [11.0, -44.0, 1.4], [11.8, -45.4, 0.8], [-13.0, -55.0, 1.1], [-12.0, -88.0, 2.0], [25.0, -24.0, 1.6],
			[-30.0, 26.0, 2.2], [-27.0, 27.5, 1.2], [24.0, 28.0, 1.8], [-16.0, -18.0, 1.0]]:
		var size: float = spot[2]
		kit.rock(Vector3(spot[0], size * 0.22, spot[1]), Vector3(size * 1.3, size * 0.9, size), ROCK, &"concrete")
		kit.contact(Vector3(spot[0], 0, spot[1]), Vector2(size * 0.8, size * 0.6), 0.0, 0.4, 0.4)
