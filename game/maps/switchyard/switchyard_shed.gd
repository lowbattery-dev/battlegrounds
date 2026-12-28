class_name SwitchyardShed
extends Object
## The loading platform along the south and the goods shed behind it: the way through indoors.
## Brick, timber trusses, sliding doors onto the platform, a pitched tin roof with skylights, stores
## in stacks, a weighing machine, and a clerk's office in the west end.

## The platform and shed floor.
const HIGH := 1.0
const EDGE := 9.5
const FRONT := 12.3
const BACK := 20.6
const WEST := -14.0
const EAST := 20.0
const EAVES := 4.8
const RIDGE := 6.2
## Middles of the skylights along the south pitch.
const SKYLIGHTS: Array[float] = [-7.0, 3.0, 13.0]
const BRICK := Color("8d7f76")
const TIMBER := Color("54422f")
const IRON := Color("4a4640")
const STONE := Color("8d8a80")


static func build(_map: Switchyard, kit: SiteKit) -> void:
	_platform(kit)
	_walls(kit)
	_roof(kit)
	_stores(kit)
	_office(kit)


static func _platform(kit: SiteKit) -> void:
	var fill := Color("7c6a5c")
	# The platform's face is brick under a stone coping; the shed floor is level with it.
	kit.surf = DrydockSurf.BRICK_OLD
	kit.block(Vector3(-18.0, 0.0, EDGE + 0.08), Vector3(24.0, HIGH - 0.12, FRONT), fill, &"concrete")
	kit.block(Vector3(WEST, 0.0, FRONT), Vector3(EAST, HIGH - 0.12, BACK), fill, &"concrete")
	kit.surf = -1
	kit.block(Vector3(-18.0, HIGH - 0.12, EDGE - 0.04), Vector3(24.0, HIGH, FRONT), STONE, &"concrete")
	kit.block(Vector3(WEST, HIGH - 0.12, FRONT), Vector3(EAST, HIGH, BACK), Color("77736a"), &"concrete")
	# Ramps at both ends, and steps up from lane C.
	for ramp: Array in [[-22.0, 1.0], [28.0, -1.0]]:
		_ramp(kit, Vector3(ramp[0], 0.0, 10.9), Vector3(ramp[1], 0, 0), 4.0, 2.8)
	for x: float in [-7.0, 6.0, 17.0]:
		kit.stairs(Vector3(x, 0.0, EDGE - 1.35), Vector3.BACK, HIGH, 1.35, 1.8, STONE)
		for side: float in [-0.94, 0.94]:
			kit.block(Vector3(x + side - 0.05, 0.0, EDGE - 1.0), Vector3(x + side + 0.05, 0.5, EDGE), STONE.darkened(0.25), &"concrete")
	# Old sleepers fixed to the face as fenders.
	var x := -16.6
	while x < 23.0:
		if absf(x + 7.0) > 1.3 and absf(x - 6.0) > 1.3 and absf(x - 17.0) > 1.3:
			kit.surf = MapSurf.PLANKS
			kit.box(Vector3(x, 0.5, EDGE - 0.02), Vector3(0.24, 0.9, 0.14), Color("3c3026"), &"", 0.0, 0.0)
			kit.surf = -1
		x += 2.3


static func _ramp(kit: SiteKit, foot: Vector3, dir: Vector3, run: float, wide: float) -> void:
	kit.slope(foot, dir, HIGH, run, wide, &"concrete")
	var x := dir * run + Vector3.UP * HIGH
	var along := x.normalized()
	var across := Vector3.BACK * signf(dir.x)
	var basis := Basis(along, across.cross(along), across)
	kit.box_xf(Transform3D(basis, foot + x * 0.5 + basis.y * -0.04), Vector3(x.length(), 0.08, wide), STONE.darkened(0.08), &"", 0.0)
	for i in 3:
		var t := 0.25 + i * 0.3
		kit.block(foot + dir * run * t + Vector3(-0.05, 0.0, -wide * 0.5 + 0.02), foot + dir * run * t + Vector3(0.05, HIGH * t - 0.06, wide * 0.5 - 0.02),
				Color("6e5a4c"), &"concrete")


static func _walls(kit: SiteKit) -> void:
	kit.surf = DrydockSurf.BRICK
	kit.wall(Vector3(WEST, HIGH, FRONT), Vector3(EAST, HIGH, FRONT), 3.8, 0.35, [[5.0, 2.6, 0.0, 2.8], [17.0, 2.6, 0.0, 2.8], [29.0, 2.6, 0.0, 2.8]], BRICK)
	kit.wall(Vector3(WEST, HIGH, BACK), Vector3(EAST, HIGH, BACK), 3.8, 0.35, [[6.0, 1.6, 1.3, 2.6], [14.0, 1.6, 1.3, 2.6], [24.0, 1.6, 1.3, 2.6]], BRICK)
	for x: float in [WEST, EAST]:
		kit.wall(Vector3(x, HIGH, FRONT), Vector3(x, HIGH, BACK), 3.8, 0.35, [[2.6, 1.8, 0.0, 2.5]], BRICK)
	# Piers between the bays, outside.
	for x: float in [WEST + 0.1, -6.0, 6.0, EAST - 0.1]:
		kit.box(Vector3(x, HIGH + 1.9, FRONT - 0.24), Vector3(0.42, 3.8, 0.16), BRICK.darkened(0.08), &"concrete", 0.0, 0.0)
		kit.box(Vector3(x, 2.9, BACK + 0.24), Vector3(0.42, 5.8, 0.16), BRICK.darkened(0.08), &"concrete", 0.0, 0.0)
	kit.surf = -1
	# Barred windows in the back wall.
	for x: float in [WEST + 6.0, WEST + 14.0, WEST + 24.0]:
		for dx: float in [-0.5, 0.0, 0.5]:
			kit.bar(Vector3(x + dx, HIGH + 1.3, BACK), Vector3(x + dx, HIGH + 2.6, BACK), 0.03, IRON)
		kit.bar(Vector3(x - 0.8, HIGH + 2.0, BACK), Vector3(x + 0.8, HIGH + 2.0, BACK), 0.03, IRON)
		kit.box(Vector3(x, HIGH + 1.27, BACK + 0.2), Vector3(1.8, 0.09, 0.2), STONE, &"")
	# The sliding doors, rolled back on their rail beside each doorway.
	for x: float in [WEST + 5.0, WEST + 17.0, WEST + 29.0]:
		kit.box(Vector3(x, HIGH + 2.98, FRONT - 0.25), Vector3(5.6, 0.08, 0.07), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
		var door := Vector3(x + 2.65, HIGH + 1.45, FRONT - 0.25)
		kit.surf = MapSurf.PLANKS
		kit.box(door, Vector3(2.6, 2.88, 0.06), Color("566250"), &"wood", 0.0, 0.0)
		kit.surf = -1
		for y: float in [-1.3, 0.0, 1.3]:
			kit.box(door + Vector3(0, y, -0.04), Vector3(2.62, 0.13, 0.02), Color("48523f"), &"", 0.0, 0.0)
		for dx: float in [-1.24, 1.24]:
			kit.box(door + Vector3(dx, 0, -0.04), Vector3(0.12, 2.88, 0.02), Color("48523f"), &"", 0.0, 0.0)
		for way: float in [-1.0, 1.0]:
			kit.bar(door + Vector3(-1.2 * way, way * 0.06, -0.045), door + Vector3(1.2 * way, way * 1.26, -0.045), 0.02, Color("48523f"), &"", MapKit.Kind.MATTE)
		for dx: float in [-0.9, 0.9]:
			kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), door + Vector3(dx, 1.56, 0.0)), 0.09, 0.05, IRON, &"", 10, MapKit.Kind.METAL)
	# Steps down behind the end doors to the ground at both ends.
	kit.stairs(Vector3(WEST - 2.4, 0.0, FRONT + 2.6), Vector3.RIGHT, HIGH, 2.4, 1.8, STONE)
	kit.stairs(Vector3(EAST + 2.4, 0.0, FRONT + 2.6), Vector3.LEFT, HIGH, 2.4, 1.8, STONE)


static func _roof(kit: SiteKit) -> void:
	var middle := (FRONT + BACK) * 0.5
	var tin := Color("6f6c64")
	# Trusses every four metres: tie, king post, braces and rafters.
	var x := WEST + 2.0
	while x < EAST - 1.0:
		kit.surf = MapSurf.PLANKS
		kit.box(Vector3(x, EAVES - 0.1, middle), Vector3(0.18, 0.22, BACK - FRONT), TIMBER, &"", 0.0, 0.0)
		kit.box(Vector3(x, (EAVES + RIDGE) * 0.5 - 0.1, middle), Vector3(0.14, RIDGE - EAVES, 0.14), TIMBER, &"", 0.0, 0.0)
		for side: float in [-1.0, 1.0]:
			kit.bar(Vector3(x, EAVES, middle + side * 2.1), Vector3(x, RIDGE - 0.75, middle), 0.11, TIMBER, &"", MapKit.Kind.MATTE)
			kit.bar(Vector3(x, EAVES + 0.05, middle + side * 4.15), Vector3(x, RIDGE - 0.08, middle), 0.16, TIMBER, &"", MapKit.Kind.MATTE)
		kit.surf = -1
		x += 4.0
	# Purlins, then the sheets, leaving the skylights open on the south side.
	for side: float in [-1.0, 1.0]:
		var pitch := atan2(RIDGE - EAVES, 4.15)
		var basis := Basis(Vector3.RIGHT, side * pitch)
		var long := Vector2(4.15, RIDGE - EAVES).length()
		var centre := Vector3((WEST + EAST) * 0.5, (EAVES + RIDGE) * 0.5 + 0.1, middle + side * 2.07)
		for up: float in [-long * 0.45, 0.0, long * 0.45]:
			kit.surf = MapSurf.PLANKS
			kit.box_xf(Transform3D(basis, centre + basis * Vector3(0, -0.08, up)), Vector3(EAST - WEST, 0.1, 0.1), TIMBER, &"", 0.0)
			kit.surf = -1
		var cuts: Array = []
		if side > 0.0:
			for sky: float in SKYLIGHTS:
				cuts.append(Vector2(sky - 1.0, sky + 1.0))
		var from := WEST - 0.4
		for cut: Vector2 in cuts + [Vector2(EAST + 0.4, EAST + 0.4)]:
			kit.surf = DrydockSurf.SHEET
			kit.box_xf(Transform3D(basis, Vector3((from + cut.x) * 0.5, centre.y, centre.z)), Vector3(cut.x - from, 0.05, long + 0.5), tin, &"metal", 0.0)
			kit.surf = -1
			if cut.x < EAST:
				# Sheet above and below the opening, and its glazing bars, which stripe the light.
				for part: Array in [[-long * 0.36, long * 0.32], [long * 0.36, long * 0.32]]:
					kit.surf = DrydockSurf.SHEET
					kit.box_xf(Transform3D(basis, Vector3(cut.x + 1.0, centre.y, centre.z) + basis * Vector3(0, 0, part[0])),
							Vector3(2.0, 0.05, part[1] + 0.25), tin, &"metal", 0.0)
					kit.surf = -1
				for i in 5:
					kit.box_xf(Transform3D(basis, Vector3(cut.x + 0.2 + i * 0.4, centre.y, centre.z)), Vector3(0.05, 0.05, long * 0.42), IRON, &"", 0.0)
			from = cut.y
	kit.box(Vector3((WEST + EAST) * 0.5, RIDGE + 0.2, middle), Vector3(EAST - WEST + 0.8, 0.09, 0.36), tin.darkened(0.2), &"", 0.0, 0.0)
	# Gables: boards stepping up under the ridge.
	for gx: float in [WEST, EAST]:
		var z := FRONT + 0.15
		while z < BACK - 0.1:
			var high := (RIDGE - EAVES) * clampf(1.0 - absf(z + 0.15 - middle) / 4.15, 0.05, 1.0)
			kit.surf = MapSurf.PLANKS
			kit.box(Vector3(gx, EAVES + high * 0.5, z + 0.15), Vector3(0.08, high, 0.29), TIMBER.lightened(0.05), &"wood", 0.0, 0.0)
			kit.surf = -1
			z += 0.3
	# Gutter and downpipes on the track side.
	kit.box(Vector3((WEST + EAST) * 0.5, EAVES - 0.02, FRONT - 0.5), Vector3(EAST - WEST + 0.8, 0.12, 0.16), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	for gx: float in [WEST + 0.45, EAST - 0.45]:
		kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(gx, 2.9, FRONT - 0.4)), 0.055, 3.8, IRON, &"", 8, MapKit.Kind.METAL)
	# Enamel lamps under the trusses.
	for lx: float in [-9.0, 1.0, 11.0]:
		kit.lamp(Vector3(lx, 3.9, 16.4), Color("ffc27a"), 6.5, 0.75, EAVES - 0.2)


static func _stores(kit: SiteKit) -> void:
	# Stacks tall enough that no one sees from end to end.
	var boards := RandomNumberGenerator.new()
	boards.seed = 8
	for stack: Array in [[-6.0, 15.0, 2.4, 1.9, 1.2, 0.0], [-1.0, 18.4, 1.6, 1.1, 1.6, 4.0], [3.5, 15.6, 1.2, 1.9, 2.6, -3.0], [13.5, 14.8, 1.4, 1.9, 1.4, 8.0]]:
		SwitchyardYard.crates(kit, Vector3(stack[0], HIGH, stack[1]), Vector3(stack[2], stack[3], stack[4]), stack[5], boards)
	# Sacks, laid across each other on a pallet.
	var random := RandomNumberGenerator.new()
	random.seed = 3
	for spot: Array in [[9.0, 18.0, 2.4, 5], [-10.2, 14.2, 1.6, 3], [17.6, 19.4, 1.6, 4]]:
		var at := Vector3(spot[0], HIGH, spot[1])
		var wide: float = spot[2]
		kit.surf = MapSurf.PLANKS
		kit.box(at + Vector3.UP * 0.07, Vector3(wide + 0.1, 0.14, 1.15), Color("6d5a40"), &"", 0.0, 0.0)
		kit.surf = -1
		for layer in int(spot[3]):
			var across := layer % 2 == 1
			for i in 3:
				var place := at + Vector3((i - 1) * wide / 3.0 + random.randf_range(-0.04, 0.04), 0.24 + layer * 0.2, random.randf_range(-0.05, 0.05))
				var xf := Transform3D(Basis(Vector3.UP, (0.0 if across else PI * 0.5) + random.randf_range(-0.12, 0.12)), place)
				kit.pillow(xf, Vector3(0.82, 0.25, 0.5), Color("a0906c").darkened(random.randf_range(0.0, 0.18)))
		kit.collide_box(Transform3D(Basis.IDENTITY, at + Vector3.UP * (0.14 + spot[3] * 0.1)), Vector3(wide, 0.28 + spot[3] * 0.2, 1.05), &"dirt")
		kit.contact(at, Vector2(wide, 1.1), 0.0, 0.4, 0.3)
	# The weighing machine by the middle door.
	var scale := Vector3(0.5, HIGH, 13.9)
	kit.box(scale + Vector3.UP * 0.05, Vector3(1.3, 0.1, 1.0), IRON, &"metal", 0.0, 0.0, MapKit.Kind.METAL)
	kit.box(scale + Vector3(0, 0.72, 0.56), Vector3(0.12, 1.34, 0.12), Color("33443c"), &"metal", 0.0, 0.0, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), scale + Vector3(0, 1.52, 0.56)), 0.23, 0.11, Color("33443c"), &"", 18, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), scale + Vector3(0, 1.52, 0.495)), 0.185, 0.012, Color("d8d2bc"), &"", 18)
	kit.bar(scale + Vector3(0, 1.52, 0.485), scale + Vector3(0.11, 1.62, 0.485), 0.012, Color("22201e"))
	# Small stores and tools.
	kit.model("yd_hand_truck", Transform3D(Basis(Vector3.UP, 0.7), Vector3(-2.8, HIGH, 13.4)))
	kit.model("yd_hand_truck", Transform3D(Basis(Vector3.UP, -2.2), Vector3(10.6, HIGH, 19.6)))
	for spot: Array in [[6.8, 19.8, 0.2], [7.3, 19.7, -0.3], [7.0, 19.75, 1.4], [15.8, 19.9, 0.6], [-7.6, 19.9, -0.2]]:
		kit.model("yd_carton", Transform3D(Basis(Vector3.UP, spot[2]), Vector3(spot[0], HIGH, spot[1])))
	# Loads waiting on the platform.
	SwitchyardYard.crates(kit, Vector3(-1.5, HIGH, 10.2), Vector3(1.4, 1.5, 1.4), 6.0, random)
	for i in 4:
		var at := Vector3(10.2 + i * 0.66, HIGH, 11.6 - (i % 2) * 0.12)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.55), 0.3, 1.1, Color("6b5236"), &"wood", 16)
		for y: float in [0.12, 0.34, 0.76, 0.98]:
			kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * y), 0.315, 0.045, IRON, &"", 16, MapKit.Kind.METAL)


## The clerk's corner: two thin walls, a counter window, a desk, papers and a lamp.
static func _office(kit: SiteKit) -> void:
	var wood := Color("7d7a68")
	kit.wall(Vector3(WEST + 0.2, HIGH, 16.6), Vector3(WEST + 4.6, HIGH, 16.6), 2.6, 0.12, [[1.4, 1.4, 1.0, 2.0], [3.4, 1.3, 0.0, 2.15]], wood, &"wood")
	kit.wall(Vector3(WEST + 4.6, HIGH, 16.6), Vector3(WEST + 4.6, HIGH, BACK), 2.6, 0.12, [[1.8, 1.4, 1.0, 2.0]], wood, &"wood")
	kit.box(Vector3(WEST + 2.35, HIGH + 2.64, 18.6), Vector3(4.6, 0.1, 4.1), Color("5f5a4c"), &"wood", 0.0, 0.0)
	kit.model("yd_desk", Transform3D(Basis(Vector3.UP, PI), Vector3(WEST + 1.6, HIGH, 19.7)))
	kit.model("yd_desk_lamp", Transform3D(Basis(Vector3.UP, 2.4), Vector3(WEST + 1.1, HIGH + 0.77, 19.8)))
	kit.model("yd_radio", Transform3D(Basis(Vector3.UP, 2.9), Vector3(WEST + 2.1, HIGH + 0.77, 19.85)))
	kit.model("yd_chair", Transform3D(Basis(Vector3.UP, 0.4), Vector3(WEST + 1.7, HIGH, 18.9)))
	kit.model("yd_drawers", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(WEST + 0.55, HIGH, 17.6)))
	kit.model("yd_wall_clock", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(WEST + 0.22, HIGH + 2.0, 18.6)))
	kit.sheet(Transform3D(Basis(Vector3.UP, PI), Vector3(WEST + 3.2, HIGH + 1.6, BACK - 0.19)), Vector2(0.62, 0.8), 5)
	kit.sheet(Transform3D(Basis(Vector3.UP, PI), Vector3(WEST + 2.4, HIGH + 1.55, BACK - 0.19)), Vector2(0.4, 0.56), 9)
	kit.lamp(Vector3(WEST + 2.3, HIGH + 2.55, 18.6), Color("ffb868"), 4.0, 0.8)


## Sunlight standing in the skylights and in the doorways that face it.
static func live(map: Node3D, sun: Vector3) -> void:
	var middle := (FRONT + BACK) * 0.5
	var pitch := atan2(RIDGE - EAVES, 4.15)
	for x: float in SKYLIGHTS:
		var beam := LightShaft.new(Vector2(1.8, 1.7), 4.2, -sun)
		beam.position = Vector3(x, (EAVES + RIDGE) * 0.5, middle + 2.07)
		beam.rotation.x = PI * 0.5 + pitch
		map.add_child(beam)
