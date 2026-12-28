class_name DrydockScatter
extends Object
## The ground: gravel, brick chips, dead leaves, scraps of paper and weeds thrown by rule where a
## broom never reaches (along walls, in corners, round the foot of stacks), never on the trodden
## ways; and patches and cracks in the concrete. All of the litter is copies of four small shapes,
## drawn in numbers, and gone past 27 m.

const STONES: Array[Color] = [Color("8f8a80"), Color("6c675f"), Color("a39c8c"), Color("55514b")]
const CHIPS: Array[Color] = [Color("8d5440"), Color("74483a"), Color("9a6a50"), Color("8a8478")]
const LEAVES: Array[Color] = [Color("7a5c2e"), Color("8c6f38"), Color("5d4a2a"), Color("6c6a36")]
const PAPERS: Array[Color] = [Color("b9b4a4"), Color("a89a76"), Color("8d929a")]
## Where litter gathers: from, to, the way out from the wall, and how much.
const EDGES := [
	# The sheds' faces and the alleys.
	[-20.0, 9.85, -8.0, 9.85, 0.0, -1.0, 1.0], [-20.15, 10.0, -20.15, 21.0, -1.0, 0.0, 1.3], [-7.85, 10.0, -7.85, 21.0, 1.0, 0.0, 1.2],
	[-6.15, 10.0, -6.15, 21.0, -1.0, 0.0, 1.2], [-6.0, 9.85, 8.0, 9.85, 0.0, -1.0, 0.8], [8.15, 10.0, 8.15, 21.0, 1.0, 0.0, 1.0],
	[10.35, 10.0, 10.35, 21.0, -1.0, 0.0, 1.2], [10.5, 9.85, 21.0, 9.85, 0.0, -1.0, 1.0], [21.15, 10.0, 21.15, 21.0, 1.0, 0.0, 1.3],
	# The boundary wall, the fences and the quay kerb.
	[-31.0, 21.25, -20.0, 21.25, 0.0, -1.0, 1.2], [20.0, 21.25, 31.0, 21.25, 0.0, -1.0, 1.2], [-30.9, -22.0, -30.9, 21.0, 1.0, 0.0, 0.9],
	[30.9, -22.0, 30.9, 21.0, -1.0, 0.0, 0.9], [-30.0, -21.65, 30.0, -21.65, 0.0, 1.0, 0.8],
	# The dock lip and the foot of the dock walls.
	[-15.5, -8.45, 15.5, -8.45, 0.0, -1.0, 0.45], [-15.5, 6.45, 15.5, 6.45, 0.0, 1.0, 0.45],
]
## Stacks and containers: middle, half length, half width, yaw (degrees).
const BLOCKS := [
	[-22.0, 2.6, 3.0, 1.22, 90.0], [-18.6, -3.4, 3.0, 1.22, 90.0], [-22.6, 9.6, 3.0, 1.22, 90.0], [22.0, 2.6, 3.0, 1.22, 90.0],
	[18.6, -3.4, 3.0, 1.22, 90.0], [22.6, 9.6, 3.0, 1.22, 90.0], [28.4, 16.4, 3.0, 1.22, 90.0], [-13.0, -12.2, 3.0, 1.22, 0.0],
	[-11.0, -20.0, 3.0, 1.22, 0.0], [9.0, -12.0, 3.0, 1.22, 8.0], [14.0, -20.0, 3.0, 1.22, 0.0], [-22.0, -11.4, 3.0, 1.22, 90.0],
	[22.0, -11.4, 3.0, 1.22, 90.0], [-26.0, -7.6, 1.2, 0.6, 0.0], [26.0, -7.6, 1.2, 0.6, 0.0], [-17.5, -12.6, 1.0, 0.6, 6.0],
	[17.0, -12.8, 1.1, 0.6, 0.0], [-7.0, -18.4, 0.7, 0.7, 12.0], [-23.6, -18.0, 0.7, 1.4, -4.0], [23.6, -18.0, 0.7, 1.4, 4.0],
	[-23.8, -5.8, 0.65, 1.2, 5.0], [23.8, -5.8, 0.65, 1.2, -5.0], [4.6, 8.8, 0.8, 0.6, 5.0], [-9.0, 7.4, 0.9, 0.5, -8.0],
]
## Tarmac laid over broken concrete: middle, size, turn (degrees).
const PATCHES := [
	[-26.5, -3.0, 2.6, 1.4, 12.0], [-24.6, 5.6, 1.4, 2.2, -6.0], [26.2, -2.2, 2.2, 1.6, -18.0], [25.0, 7.0, 1.8, 1.1, 22.0],
	[-19.5, -15.0, 3.2, 1.3, 4.0], [-2.5, -16.8, 1.7, 1.2, 38.0], [12.0, -15.2, 2.4, 1.0, -8.0], [21.0, -16.6, 1.3, 1.9, 15.0],
	[-10.5, 8.6, 2.1, 1.0, -3.0], [2.4, 7.4, 1.2, 1.2, 40.0], [-29.0, 12.6, 1.6, 2.4, 8.0], [28.0, 13.6, 1.4, 2.0, -12.0],
]


## The four shapes. Call before the kit asks for them.
static func register() -> void:
	var rock: Texture2D = load("res://art/world/props/boulder_boulder_01_diff_1k.jpg")
	MapModels.register("yd_stone", _lump(rock, Vector3(1.0, 0.62, 0.85), 0.35, 3))
	MapModels.register("yd_chip", _lump(rock, Vector3(1.25, 0.4, 0.75), 0.16, 9))
	MapModels.register("yd_leaf", _flake(PackedVector2Array([Vector2(-0.5, 0), Vector2(-0.12, -0.3), Vector2(0.5, -0.04), Vector2(0.08, 0.32)]), 0.16))
	MapModels.register("yd_litter", _flake(PackedVector2Array([Vector2(-0.5, -0.34), Vector2(0.46, -0.4), Vector2(0.5, 0.3), Vector2(-0.42, 0.38)]), 0.07))


static func build(_map: Drydock, kit: DrydockKit) -> void:
	_patches(kit)
	_cracks(kit)
	var random := RandomNumberGenerator.new()
	random.seed = 90
	for edge: Array in EDGES:
		var from := Vector3(edge[0], 0.0, edge[1])
		var to := Vector3(edge[2], 0.0, edge[3])
		var out := Vector3(edge[4], 0.0, edge[5])
		var long := from.distance_to(to)
		for i in int(long * 6.5 * float(edge[6])):
			var along := random.randf()
			# More towards the ends, where the wind leaves it.
			if random.randf() < 0.25:
				along = pow(along, 3.0) if random.randf() < 0.5 else 1.0 - pow(along, 3.0)
			_drop(kit, from.lerp(to, along) + out * (0.02 + pow(random.randf(), 2.2) * 0.75), random)
		for i in int(long * 1.6 * float(edge[6])):
			if random.randf() < 0.55:
				kit.fine.tuft(from.lerp(to, random.randf()) + out * random.randf_range(0.0, 0.07), random.randf_range(0.07, 0.2))
	for block: Array in BLOCKS:
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(block[4])), Vector3(block[0], 0.0, block[1]))
		var half := Vector2(block[2], block[3])
		for i in int((half.x + half.y) * 16.0):
			var side := random.randi() % 4
			var t := random.randf_range(-1.0, 1.0)
			var off := 0.02 + pow(random.randf(), 2.0) * 0.4
			var local := Vector3(half.x * t, 0, (half.y + off) * (1.0 if side == 0 else -1.0)) if side < 2 \
					else Vector3((half.x + off) * (1.0 if side == 2 else -1.0), 0, half.y * t)
			_drop(kit, xf * local, random)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)]:
			if random.randf() < 0.4:
				kit.fine.tuft(xf * Vector3(corner.x * (half.x + 0.04), 0, corner.y * (half.y + 0.04)), random.randf_range(0.09, 0.19))
	# A thin strewing over the open ground, so no square metre is swept bare.
	for i in 1700:
		var at := Vector3(random.randf_range(-30.5, 30.5), 0.0, random.randf_range(-21.3, 9.4))
		if at.x > -16.3 and at.x < 16.3 and at.z > -8.4 and at.z < 6.4:
			continue
		# Not on the ways, which feet and lorries keep clear.
		if absf(at.z + 15.5) < 1.1 or absf(at.z - 8.4) < 0.9:
			continue
		_drop(kit, at, random)
	# The dock floor, wetter and dirtier.
	for i in 500:
		var at := Vector3(random.randf_range(-15.6, 15.6), -1.6, random.randf_range(-7.7, 5.7))
		if random.randf() < 0.6:
			at.z = -7.7 + pow(random.randf(), 3.0) * 1.4 if random.randf() < 0.5 else 5.7 - pow(random.randf(), 3.0) * 1.4
		_drop(kit, at, random)


static func _drop(kit: DrydockKit, at: Vector3, random: RandomNumberGenerator) -> void:
	var roll := random.randf()
	var name := "yd_stone"
	var tones := STONES
	var size := random.randf_range(0.018, 0.05) * (2.0 if random.randf() < 0.05 else 1.0)
	if roll > 0.9:
		name = "yd_litter"
		tones = PAPERS
		size = random.randf_range(0.06, 0.17)
	elif roll > 0.68:
		name = "yd_leaf"
		tones = LEAVES
		size = random.randf_range(0.055, 0.11)
	elif roll > 0.52:
		name = "yd_chip"
		tones = CHIPS
		size = random.randf_range(0.04, 0.11)
	var turn := Basis(Vector3.UP, random.randf() * TAU) * Basis(Vector3.RIGHT, random.randf_range(-0.12, 0.12))
	var lift := size * 0.12 if name in ["yd_stone", "yd_chip"] else 0.006 + random.randf() * 0.004
	kit.fine.model(name, Transform3D(turn.scaled_local(Vector3.ONE * size), at + Vector3.UP * lift), tones[random.randi() % tones.size()])


## A broken bit of something: an octahedron pushed out of shape, flat shaded, one unit across.
static func _lump(texture: Texture2D, squash: Vector3, rough: float, seed: int) -> Mesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed
	var corners: Array[Vector3] = []
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		corners.append(way * squash * 0.5 * random.randf_range(1.0 - rough, 1.0 + rough))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: int in [0, 1]:
		for y: int in [2, 3]:
			for z: int in [4, 5]:
				var face: Array[Vector3] = [corners[x], corners[y], corners[z]]
				# Turned to face outwards.
				if (face[1] - face[0]).cross(face[2] - face[0]).dot(face[0] + face[1] + face[2]) > 0.0:
					face = [face[0], face[2], face[1]]
				for p in face:
					tool.set_uv(Vector2(p.x + p.y * 0.5, p.z - p.y * 0.5) * 0.3 + Vector2(0.4, 0.4))
					tool.add_vertex(p)
	tool.generate_normals()
	tool.generate_tangents()
	var mesh := tool.commit()
	mesh.surface_set_material(0, DrydockSurf.material_for(texture, null, null))
	return mesh


## A leaf or a scrap: a flat shape with its corners curled up, one unit across.
static func _flake(outline: PackedVector2Array, curl: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var points := [Vector3.ZERO, Vector3(a.x, curl * a.length() * 2.0 * (i % 2), a.y), Vector3(b.x, curl * b.length() * 2.0 * ((i + 1) % 2), b.y)]
		if ((points[1] as Vector3) - (points[0] as Vector3)).cross((points[2] as Vector3) - (points[0] as Vector3)).y > 0.0:
			points = [points[0], points[2], points[1]]
		for p: Vector3 in points:
			tool.set_uv(Vector2(p.x, p.z) + Vector2(0.5, 0.5))
			tool.add_vertex(p)
	tool.generate_normals()
	tool.generate_tangents()
	var mesh := tool.commit()
	mesh.surface_set_material(0, DrydockSurf.material_for(null, null, null))
	return mesh


static func _patches(kit: DrydockKit) -> void:
	if kit._skip:
		return
	var was := kit.surf
	kit.surf = DrydockSurf.PATCH
	for patch: Array in PATCHES:
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(patch[4])), Vector3(patch[0], 0.004, patch[1]))
		var random := RandomNumberGenerator.new()
		random.seed = int(float(patch[0]) * 31.0 + float(patch[1]) * 7.0) + 4000
		var ring := PackedVector3Array()
		for i in 11:
			var a := TAU * i / 11.0
			var reach := random.randf_range(0.82, 1.12)
			# Squarish, as a man with a shovel leaves it.
			var x := signf(cos(a)) * pow(absf(cos(a)), 0.45) * float(patch[2]) * 0.5 * reach
			var z := signf(sin(a)) * pow(absf(sin(a)), 0.45) * float(patch[3]) * 0.5 * reach
			ring.append(xf * Vector3(x, 0, z))
		# In the builder's own paint kind, so that its edge wears through.
		kit._layer = kit.surf
		kit._top = 1000.0
		kit._foot = -1000.0
		kit._mark = 0.0
		for i in ring.size():
			kit.polygon(PackedVector3Array([xf.origin, ring[i], ring[(i + 1) % ring.size()]]), xf.origin + Vector3.DOWN,
					Color("58554f"), MapMaterials.Kind.MATTE)
		kit._done()
	kit.surf = was


## Cracks wandering across the slabs.
static func _cracks(kit: DrydockKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 17
	var was := kit.surf
	kit.surf = MapSurf.SMOOTH
	for i in 70:
		var at := Vector3(random.randf_range(-30.0, 30.0), 0.005, random.randf_range(-21.0, 9.0))
		if at.x > -16.5 and at.x < 16.5 and at.z > -8.8 and at.z < 6.8:
			continue
		var heading := random.randf() * TAU
		for k in random.randi_range(3, 9):
			var long := random.randf_range(0.14, 0.34)
			var step := Vector3(cos(heading), 0, sin(heading)) * long
			var xf := Transform3D(Basis(Vector3.UP, -heading), at + step * 0.5)
			kit.paint(xf, Vector2(long * 1.08, random.randf_range(0.007, 0.016)), Color("2e2c29"))
			at += step
			heading += random.randf_range(-0.9, 0.9)
	kit.surf = was
