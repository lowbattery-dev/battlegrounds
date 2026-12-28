class_name RelayGround
extends Object
## The ridge's ground and the cable trench. The trench is a set of rectangles cut 1.65 m into a flat
## crest: concrete walls, cables on hooks, a footbridge of planks and a grating over it, ramps at both
## ends, steps in the middle and a way up into the control building. The snow that covers the ground is
## one mesh made at loading; beyond the fences it rolls off the ridge towards the valley.

const DEEP := 1.65
## The trench, as rectangles from above (x, z, wide, deep). Where two touch, it is open between them.
const CUTS: Array[Rect2] = [Rect2(-25.0, 12.0, 13.0, 2.0), Rect2(-14.0, 11.0, 20.0, 2.0), Rect2(4.0, 12.0, 20.0, 2.0),
		Rect2(-3.0, 9.0, 2.0, 2.0)]
## Sloped ways out: [the low end, the way up, how far, how wide].
const RAMPS := [[Vector3(-25.0, -DEEP, 13.0), Vector3(-1, 0, 0), 3.5, 2.0], [Vector3(24.0, -DEEP, 13.0), Vector3(1, 0, 0), 3.5, 2.0]]
## Stairs out: [foot, way up, run, wide].
const STEPS := [[Vector3(-12.0, -DEEP, 11.6), Vector3(0, 0, -1), 2.6, 1.6], [Vector3(-2.0, -DEEP, 9.4), Vector3(0, 0, -1), 3.0, 1.6]]
## The holes in the crest, ramps and stairs included.
const HOLES: Array[Rect2] = [Rect2(-25.0, 12.0, 13.0, 2.0), Rect2(-14.0, 11.0, 20.0, 2.0), Rect2(4.0, 12.0, 20.0, 2.0),
		Rect2(-3.0, 9.0, 2.0, 2.0), Rect2(-28.5, 12.0, 3.5, 2.0), Rect2(24.0, 12.0, 3.5, 2.0), Rect2(-13.0, 9.0, 2.0, 2.5),
		Rect2(-3.0, 6.5, 2.0, 2.5)]
## The ways feet have packed the snow down, from and to.
const TRODDEN := [
	[-30.0, -5.0, -12.0, -4.0], [-12.0, -4.0, -10.4, 1.4], [-30.0, -1.0, -10.4, 1.6], [-30.0, -5.0, -24.0, -14.0],
	[-24.0, -14.0, -9.0, -15.0], [-9.0, -15.0, 6.0, -12.6], [6.0, -12.6, 13.0, -16.0], [13.0, -16.0, 24.0, -11.0],
	[24.0, -11.0, 30.0, -6.0], [6.6, -3.2, 24.0, -3.0], [24.0, -3.0, 30.0, -2.0], [6.6, -3.0, 13.0, -16.0],
	[7.4, 6.4, 15.0, 8.0], [15.0, 8.0, 29.0, 5.0], [-2.0, 6.0, -2.0, 7.6], [-12.0, 9.0, -22.0, 6.0], [-22.0, 6.0, -30.0, 4.0],
	[-10.0, 7.0, 7.0, 7.0], [20.0, -18.0, 16.0, -17.0],
]
## The crest, from above: inside this it is flat, outside it falls away.
const CREST := Rect2(-33.0, -23.0, 66.0, 43.0)
## The snow mesh reaches this far.
const FIELD := Rect2(-48.0, -38.0, 96.0, 75.0)

const CONCRETE := Color(0.47, 0.47, 0.46)


static func build(map: BuiltMap, kit: SiteKit) -> void:
	_floors(kit)
	_trench(map, kit)


## Is this spot of the plan cut into?
static func in_hole(x: float, z: float) -> bool:
	for hole in HOLES:
		if hole.has_point(Vector2(x, z)):
			return true
	return false


## The crest is solid everywhere but over the holes: one collider for each run of squares.
static func _floors(kit: SiteKit) -> void:
	var cuts_z := PackedFloat32Array([CREST.position.y, CREST.end.y])
	for hole in HOLES:
		cuts_z.append_array(PackedFloat32Array([hole.position.y, hole.end.y]))
	cuts_z.sort()
	for i in cuts_z.size() - 1:
		var z0 := cuts_z[i]
		var z1 := cuts_z[i + 1]
		if z1 - z0 < 0.01:
			continue
		var spans: Array = []
		for hole in HOLES:
			if hole.position.y < z1 - 0.01 and hole.end.y > z0 + 0.01:
				spans.append([hole.position.x, hole.end.x])
		spans.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var from := CREST.position.x
		for span: Array in spans + [[CREST.end.x, CREST.end.x]]:
			if span[0] > from + 0.01:
				kit.collide_box(Transform3D(Basis.IDENTITY, Vector3((from + span[0]) * 0.5, -0.2, (z0 + z1) * 0.5)),
						Vector3(span[0] - from, 0.4, z1 - z0), &"dirt")
			from = maxf(from, span[1])
	# The bottom of the trench.
	for cut in CUTS:
		var middle := cut.get_center()
		kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(middle.x, -DEEP - 0.25, middle.y)),
				Vector3(cut.size.x, 0.5, cut.size.y), &"dirt")


static func _trench(map: BuiltMap, kit: SiteKit) -> void:
	kit.surf = MapSurf.CONCRETE_DIRTY
	_walls(kit)
	for ramp: Array in RAMPS:
		kit.surf = MapSurf.PLANKS
		kit.slope(ramp[0], ramp[1], DEEP, ramp[2], ramp[3], &"wood")
		_boards(kit, ramp[0], ramp[1], DEEP, ramp[2], ramp[3])
	kit.surf = MapSurf.CONCRETE_DIRTY
	for flight: Array in STEPS:
		kit.stairs(flight[0], flight[1], DEEP, flight[2], flight[3], CONCRETE, &"concrete")
		# Solid under the steps, so nothing shows through.
		var half: Vector3 = (flight[1] as Vector3) * float(flight[2])
		kit.box(flight[0] + half * 0.85 + Vector3.UP * 0.4, Vector3(flight[3], 0.8, 0.4), CONCRETE.darkened(0.2), &"", 0.0, 0.0)
	_cables(kit)
	_bridges(kit)
	map.lamps.append([Vector3(-18.0, -0.5, 13.7), Color("ffb45a"), 4.0, 0.5])
	map.lamps.append([Vector3(-4.0, -0.5, 12.7), Color("ffb45a"), 4.0, 0.5])
	map.lamps.append([Vector3(14.0, -0.5, 13.7), Color("ffb45a"), 4.0, 0.5])
	for at: Vector3 in [Vector3(-18.0, -0.5, 13.92), Vector3(-4.0, -0.5, 12.92), Vector3(14.0, -0.5, 13.92)]:
		kit.box(at, Vector3(0.16, 0.24, 0.1), Color("2c3033"), &"", 0.0, 0.0, MapKit.Kind.METAL)
		kit.box(at + Vector3(0, -0.02, -0.06), Vector3(0.09, 0.13, 0.03), Color("ffcf8a"), &"", 0.0, 0.0, MapKit.Kind.GLOW)


## Concrete along every edge where the trench meets earth.
static func _walls(kit: SiteKit) -> void:
	var step := 0.5
	for side: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		for cut in CUTS:
			var along := Vector2(absf(side.y), absf(side.x))
			var length := cut.size.x if along.x > 0.0 else cut.size.y
			var edge := cut.position
			if side.x > 0.0:
				edge.x = cut.end.x
			if side.y > 0.0:
				edge.y = cut.end.y
			var from := -1.0
			for i in int(length / step) + 1:
				var t := i * step + step * 0.5
				var out := edge + along * t + side * 0.1
				var earth := i < int(length / step) and not in_hole(out.x, out.y)
				if earth and from < 0.0:
					from = i * step
				elif not earth and from >= 0.0:
					_wall(kit, edge + along * from, edge + along * i * step, side)
					from = -1.0


static func _wall(kit: SiteKit, from: Vector2, to: Vector2, side: Vector2) -> void:
	var middle := (from + to) * 0.5 + side * 0.11
	var run := (to - from).abs()
	var size := Vector3(maxf(run.x, 0.22), DEEP + 0.14, maxf(run.y, 0.22))
	kit.box(Vector3(middle.x, -DEEP * 0.5 - 0.02, middle.y), size, CONCRETE, &"concrete", 0.0, 0.02)
	# A coping stone on top, proud of the wall.
	var cope := Vector3(size.x + 0.06, 0.07, size.z + 0.06)
	kit.box(Vector3(middle.x, 0.04, middle.y), cope, CONCRETE.lightened(0.08), &"", 0.0, 0.02)


## Planks across a ramp, so feet have something to see.
static func _boards(kit: SiteKit, foot: Vector3, dir: Vector3, rise: float, run: float, wide: float) -> void:
	var count := int(run / 0.3)
	var across := dir.cross(Vector3.UP)
	var climb := Vector3(dir.x * run, rise, dir.z * run).normalized()
	for i in count:
		var t := (i + 0.5) / count
		var at := foot + dir * run * t + Vector3.UP * (rise * t + 0.01)
		var basis := Basis(across, across.cross(climb) * -1.0, climb)
		kit.box_xf(Transform3D(basis.orthonormalized(), at), Vector3(wide, 0.04, 0.25), Color(0.34, 0.27, 0.2), &"", 0.0)


## Fat black cables sagging from hook to hook along the south wall.
static func _cables(kit: SiteKit) -> void:
	var rubber := Color(0.06, 0.065, 0.07)
	for run: Array in [[-24.8, -14.2, 13.9], [-13.8, 5.8, 12.9], [6.2, 23.8, 13.9]]:
		var x: float = run[0]
		var z: float = run[2]
		while x < float(run[1]) - 0.1:
			var next := minf(x + 2.2, run[1])
			for row in 3:
				var y := -0.55 - row * 0.22
				var middle := Vector3((x + next) * 0.5, y - 0.09 - row * 0.02, z - 0.03)
				kit.bar(Vector3(x, y, z - 0.03), middle, 0.055 - row * 0.008, rubber)
				kit.bar(middle, Vector3(next, y, z - 0.03), 0.055 - row * 0.008, rubber)
			kit.box(Vector3(x, -0.8, z + 0.01), Vector3(0.06, 0.7, 0.07), Color(0.22, 0.14, 0.09), &"", 0.0, 0.0, MapKit.Kind.METAL)
			x = next


## A plank footbridge and a steel grating over the trench.
static func _bridges(kit: SiteKit) -> void:
	# Planks: a little above the ground, with room to walk upright underneath.
	kit.surf = MapSurf.PLANKS
	var wood := Color(0.36, 0.29, 0.21)
	for i in 8:
		var x := -20.0 + i * 0.4
		kit.box(Vector3(x, 0.345 + fposmod(i * 0.37, 0.02), 13.0), Vector3(0.36, 0.07, 2.5 + 0.1 * sin(i * 2.1)), wood.darkened(0.1 * fposmod(i * 0.61, 1.0)), &"", 0.0, 0.01)
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(-18.6, 0.345, 13.0)), Vector3(3.2, 0.07, 2.5), &"wood")
	for z: float in [11.9, 14.1]:
		kit.box(Vector3(-18.6, 0.19, z), Vector3(3.3, 0.22, 0.18), wood.darkened(0.25), &"", 0.0, 0.0)
	# Grating bridge at the east: bars with gaps one can see the sky through.
	kit.surf = MapSurf.STEEL
	var steel := Color(0.24, 0.26, 0.28)
	for i in 34:
		var x := 7.0 + i * 0.12
		kit.box(Vector3(x, 0.36, 13.0), Vector3(0.028, 0.05, 2.4), steel, &"", 0.0, 0.0, MapKit.Kind.METAL)
	for z: float in [11.82, 13.0, 14.18]:
		kit.box(Vector3(9.0, 0.31, z), Vector3(4.2, 0.07, 0.07), steel.darkened(0.2), &"", 0.0, 0.0, MapKit.Kind.METAL)
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(9.0, 0.35, 13.0)), Vector3(4.2, 0.07, 2.4), &"metal")
	# Rusty sheets laid across further east, weighed down with stones: cover from above.
	kit.surf = MapSurf.CORRUGATED_RUST
	for i in 4:
		var x := 14.2 + i * 0.86
		kit.box(Vector3(x, 0.36 + 0.012 * (i % 2), 13.0), Vector3(0.9, 0.035, 2.5 + 0.12 * sin(i * 3.0)), Color(0.4, 0.3, 0.24), &"", 0.0, 0.0, MapKit.Kind.METAL)
		for rib in 4:
			kit.box(Vector3(x - 0.3 + rib * 0.2, 0.39 + 0.012 * (i % 2), 13.0), Vector3(0.05, 0.028, 2.45), Color(0.36, 0.27, 0.22), &"", 0.0, 0.0, MapKit.Kind.METAL)
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(15.5, 0.36, 13.0)), Vector3(3.5, 0.05, 2.5), &"metal")
	RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, Vector3(14.9, 0.4, 12.7)), 1.5, 1.4, 0.09)
	kit.surf = MapSurf.ROCK
	for stone: Vector3 in [Vector3(14.3, 0.47, 13.9), Vector3(16.4, 0.47, 12.2), Vector3(16.9, 0.47, 13.8)]:
		kit.box(stone, Vector3(0.28, 0.14, 0.22), Color(0.3, 0.3, 0.31), &"", stone.x * 40.0, 0.04)
	# Hand rails on one side of each.
	for bridge: Array in [[-20.2, -17.0, 14.2], [6.9, 11.1, 14.2]]:
		for x: float in [bridge[0], (bridge[0] + bridge[1]) * 0.5, bridge[1]]:
			kit.box(Vector3(x, 0.85, bridge[2]), Vector3(0.06, 1.0, 0.06), steel, &"", 0.0, 0.0, MapKit.Kind.METAL)
		kit.bar(Vector3(bridge[0], 1.33, bridge[2]), Vector3(bridge[1], 1.33, bridge[2]), 0.05, Color(0.45, 0.3, 0.1))


## How high the snow lies at a spot: flat on the crest, then rolling off the ridge.
static func height(x: float, z: float) -> float:
	var out := Vector2(maxf(maxf(CREST.position.x - x, x - CREST.end.x), 0.0), maxf(maxf(CREST.position.y - z, z - CREST.end.y), 0.0))
	var away := out.length()
	var bumps := sin(x * 0.71 + sin(z * 0.53) * 2.1) * sin(z * 0.93 + sin(x * 0.37) * 1.7)
	var fine := sin(x * 2.3 + z * 1.1) * sin(z * 2.9 - x * 0.7)
	var y := 0.012 + bumps * 0.018 + fine * 0.007
	if away > 0.0:
		var steep := 0.55 if z < 0.0 else 0.8
		y -= pow(away, 1.25) * steep * 0.55
		y += (sin(x * 0.19 + z * 0.11) * 1.3 + bumps * 0.5) * smoothstep(1.0, 9.0, away)
	return y


## 0 to 1: how packed the snow is here.
static func _packed(at: Vector2) -> float:
	var near := 100.0
	for way: Array in TRODDEN:
		near = minf(near, at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2(way[0], way[1]), Vector2(way[2], way[3]))))
	return 1.0 - smoothstep(0.4, 1.6, near)


## The snow itself, one mesh in squares of 16 m so that what is behind one is not drawn.
static func snow(map: Node3D) -> void:
	var material := RelayLight.snow_material(map)
	var xs := PackedFloat32Array([FIELD.position.x, -22.0, 0.0, 22.0, FIELD.end.x])
	var zs := PackedFloat32Array([FIELD.position.y, -2.0, FIELD.end.y])
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			_tile(map, material, Rect2(xs[i], zs[j], xs[i + 1] - xs[i], zs[j + 1] - zs[j]))
	for cut in CUTS:
		_bed(map, material, cut)


## One piece of the snow: metre squares on the crest, halved where the trench is cut, three metres
## where nobody walks.
static func _tile(map: Node3D, material: Material, rect: Rect2) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	var known := {}
	var corner := func(x: float, z: float) -> int:
		var key := Vector2i(roundi(x * 4.0), roundi(z * 4.0))
		if not known.has(key):
			known[key] = points.size()
			points.append(Vector3(x, height(x, z), z))
			normals.append(Vector3(height(x - 0.2, z) - height(x + 0.2, z), 0.4, height(x, z - 0.2) - height(x, z + 0.2)).normalized())
			colors.append(Color(_packed(Vector2(x, z)) if CREST.has_point(Vector2(x, z)) else 0.0, 0.0, 0.0, 1.0))
		return known[key]
	var square := func(x: float, z: float, side: float) -> void:
		var centre := Vector2(x + side * 0.5, z + side * 0.5)
		if in_hole(centre.x, centre.y) or RelayStation.ROOFED.any(func(floor_of: Rect2) -> bool: return floor_of.grow(-0.2).has_point(centre)):
			return
		var a: int = corner.call(x, z)
		var b: int = corner.call(x + side, z)
		var c: int = corner.call(x + side, z + side)
		var d: int = corner.call(x, z + side)
		index.append_array(PackedInt32Array([a, b, c, a, c, d]))
	var walked := CREST.grow(2.0)
	var z := rect.position.y
	while z < rect.end.y - 0.1:
		var x := rect.position.x
		var wide_z := 1.0 if z >= walked.position.y - 1.0 and z < walked.end.y else 3.0
		var deep := minf(wide_z, rect.end.y - z)
		while x < rect.end.x - 0.1:
			var side := 1.0 if walked.has_point(Vector2(x + 0.5, z + 0.5)) or wide_z == 1.0 else 3.0
			side = minf(side, minf(rect.end.x - x, deep))
			var here := Rect2(x, z, side, side)
			if side <= 1.0 and HOLES.any(func(hole: Rect2) -> bool: return hole.intersects(here)):
				for part: Vector2 in [Vector2(0, 0), Vector2(0.5, 0), Vector2(0, 0.5), Vector2(0.5, 0.5)]:
					square.call(x + part.x * side, z + part.y * side, side * 0.5)
			else:
				square.call(x, z, side)
				# A coarse square in a metre row is filled in downwards.
				var below := z + side
				while below < z + deep - 0.1:
					square.call(x, below, side)
					below += side
			x += side
		z += deep
	if index.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(view)


static func _bed(map: Node3D, material: Material, cut: Rect2) -> void:
	var plane := PlaneMesh.new()
	plane.size = cut.size
	plane.material = material
	var view := MeshInstance3D.new()
	view.mesh = plane
	view.position = Vector3(cut.get_center().x, -DEEP + 0.008, cut.get_center().y)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(view)
