class_name SwitchyardCabin
extends Object
## The signal cabin in the middle: a brick ground floor one can walk through, the operating floor
## above with windows round it and the lever frame as cover, a stair outside at both ends and one
## inside.

const HALF := Vector2(4.0, 2.5)
const MIDDLE := Vector2(0.0, -2.1)
## The floor upstairs.
const UP := 2.8
const TOP := 5.4


static func build(_map: Switchyard, kit: SiteKit) -> void:
	var brick := Color("8d7f76")
	var wood := Color("b0aa94")
	var north := MIDDLE.y - HALF.y
	var south := MIDDLE.y + HALF.y
	var west := MIDDLE.x - HALF.x
	var east := MIDDLE.x + HALF.x
	# Ground floor: a door north and south, a window in each end.
	kit.surf = DrydockSurf.BRICK
	kit.wall(Vector3(west, 0, north), Vector3(east, 0, north), UP, 0.25, [[1.3, 1.7, 0.0, 2.2], [6.6, 1.1, 1.0, 2.0]], brick)
	kit.wall(Vector3(west, 0, south), Vector3(east, 0, south), UP, 0.25, [[1.4, 1.1, 1.0, 2.0], [5.4, 1.7, 0.0, 2.2]], brick)
	for x: float in [west, east]:
		kit.wall(Vector3(x, 0, north), Vector3(x, 0, south), UP, 0.25, [[2.5, 1.1, 1.0, 2.0]], brick)
	kit.surf = -1
	# The operating floor, with the hole the inner stair comes up through.
	var well := Rect2(-0.4, north + 0.1, 3.4, 1.25)
	_floor(kit, west - 0.1, north - 0.1, east + 0.1, well.position.y, wood)
	_floor(kit, west - 0.1, well.end.y, east + 0.1, south + 0.1, wood)
	_floor(kit, west - 0.1, well.position.y, well.position.x, well.end.y, wood)
	_floor(kit, well.end.x, well.position.y, east + 0.1, well.end.y, wood)
	kit.stairs(Vector3(-2.9, 0.0, north + 0.72), Vector3.RIGHT, UP, 4.4, 1.1, Color("665849"), &"wood")
	# Rail round the well.
	kit.block(Vector3(well.position.x, UP, well.end.y), Vector3(well.end.x - 1.2, UP + 1.0, well.end.y + 0.06), Color("4a5258"), &"wood")
	# Upstairs: waist-high boards, then posts and glass to the eaves.
	kit.surf = MapSurf.PAINT_CHIPPED
	var openings_long := [[1.2, 1.5, 0.95, 2.15], [3.0, 1.5, 0.95, 2.15], [5.0, 1.5, 0.95, 2.15], [6.8, 1.5, 0.95, 2.15]]
	var openings_end := [[0.9, 1.1, 0.95, 2.15], [3.2, 1.5, 0.0, 2.2]]
	for z: float in [north, south]:
		kit.wall(Vector3(west, UP, z), Vector3(east, UP, z), TOP - UP, 0.14, openings_long.duplicate(true), wood, &"wood")
	kit.wall(Vector3(west, UP, south), Vector3(west, UP, north), TOP - UP, 0.14, openings_end.duplicate(true), wood, &"wood")
	kit.wall(Vector3(east, UP, north), Vector3(east, UP, south), TOP - UP, 0.14, openings_end.duplicate(true), wood, &"wood")
	kit.surf = -1
	_windows(kit, west, east, north, south)
	_roof(kit, west, east, north, south)
	_within(kit, west, east, north, south)
	# The stairs at both ends, each to a landing before its door.
	for side: float in [-1.0, 1.0]:
		var z := MIDDLE.y + side * -0.8
		var edge := side * HALF.x
		kit.block(Vector3(edge, UP - 0.14, z - 0.75), Vector3(edge + side * 1.2, UP, z + 0.75), wood, &"wood")
		kit.stairs(Vector3(edge + side * 5.7, 0.0, z), Vector3(-side, 0, 0), UP, 4.5, 1.3, Color("665849"), &"wood")
		for dz: float in [-0.72, 0.72]:
			kit.bar(Vector3(edge + side * 5.7, 1.0, z + dz), Vector3(edge + side * 1.2, UP + 1.0, z + dz), 0.05, Color("4a5258"))
			kit.bar(Vector3(edge + side * 1.2, UP + 1.0, z + dz), Vector3(edge, UP + 1.0, z + dz), 0.05, Color("4a5258"))
		kit.box(Vector3(edge + side * 1.15, UP * 0.5, z + 0.68), Vector3(0.1, UP, 0.1), Color("665849"), &"wood")
		kit.box(Vector3(edge + side * 1.15, UP * 0.5, z - 0.68), Vector3(0.1, UP, 0.1), Color("665849"), &"wood")
		kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(edge + side * 3.4, UP + 0.5, z + 0.8)), Vector3(4.5, 3.6, 0.06), &"bounds")
	# The lever frame, waist high, behind the south windows.
	kit.block(Vector3(-2.7, UP, south - 0.95), Vector3(2.7, UP + 0.75, south - 0.55), Color("2b3238"), &"metal")
	for i in 30:
		var x := -2.6 + i * 0.18
		kit.bar(Vector3(x, UP + 0.7, south - 0.75), Vector3(x, UP + 1.2, south - 0.62), 0.028,
				[Color("8e2f22"), Color("2b2e30"), Color("2f4f6f"), Color("8e2f22"), Color("c9a23c")][(i / 3) % 5])


## Glazing bars in the openings and a sill under each row.
static func _windows(kit: SiteKit, west: float, east: float, north: float, south: float) -> void:
	var white := Color("c9c4b2")
	for z: float in [north, south]:
		for x: float in [1.2, 3.0, 5.0, 6.8]:
			var at := Vector3(west + x, UP + 1.55, z)
			kit.box(at, Vector3(0.045, 1.2, 0.05), white, &"", 0.0, 0.0)
			kit.box(at + Vector3.UP * 0.22, Vector3(1.5, 0.045, 0.05), white, &"", 0.0, 0.0)
		kit.box(Vector3(MIDDLE.x, UP + 0.93, z + (-0.09 if z < MIDDLE.y else 0.09)), Vector3(HALF.x * 2.0 + 0.1, 0.07, 0.14), white, &"", 0.0, 0.0)
	for x: float in [west, east]:
		var z := south - 0.9 if x < MIDDLE.x else north + 0.9
		kit.box(Vector3(x, UP + 1.55, z), Vector3(0.05, 1.2, 0.045), white, &"", 0.0, 0.0)
		kit.box(Vector3(x, UP + 1.77, z), Vector3(0.05, 0.045, 1.1), white, &"", 0.0, 0.0)
	# Weatherboarding under the windows, one board shadowing the next.
	for i in 5:
		var y := UP + 0.05 + i * 0.17
		for z: float in [north - 0.085, south + 0.085]:
			kit.box(Vector3(MIDDLE.x, y, z), Vector3(HALF.x * 2.0 + 0.16, 0.025, 0.025), Color("7c786a"), &"", 0.0, 0.0)
	# Corner posts.
	for x: float in [west - 0.06, east + 0.06]:
		for z: float in [north - 0.06, south + 0.06]:
			kit.box(Vector3(x, (UP + TOP) * 0.5, z), Vector3(0.13, TOP - UP, 0.13), Color("47584c"), &"", 0.0, 0.0)


## A hipped roof of slate-coloured sheet with wide eaves, gutter, downpipe and the stove's pipe.
static func _roof(kit: SiteKit, west: float, east: float, north: float, south: float) -> void:
	var slate := Color("4a4c4e")
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(MIDDLE.x, TOP + 0.08, MIDDLE.y)), Vector3(HALF.x * 2.0 + 0.9, 0.16, HALF.y * 2.0 + 0.9), &"wood")
	kit.box(Vector3(MIDDLE.x, TOP + 0.02, MIDDLE.y), Vector3(HALF.x * 2.0 + 0.9, 0.06, HALF.y * 2.0 + 0.9), Color("6b6a5e"), &"", 0.0, 0.0)
	var deep := HALF.y + 0.55
	var rise := 1.05
	var pitch := atan2(rise, deep)
	for side: float in [-1.0, 1.0]:
		kit.surf = DrydockSurf.SHEET
		kit.box_xf(Transform3D(Basis(Vector3.RIGHT, side * pitch), Vector3(MIDDLE.x, TOP + 0.05 + rise * 0.5, MIDDLE.y + side * deep * 0.5)),
				Vector3(HALF.x * 2.0 + 1.0, 0.05, Vector2(deep, rise).length()), slate, &"", 0.0)
		kit.surf = -1
		kit.box(Vector3(MIDDLE.x, TOP + 0.04, MIDDLE.y + side * (deep + 0.03)), Vector3(HALF.x * 2.0 + 1.06, 0.09, 0.1), Color("33383a"), &"", 0.0, 0.0, MapKit.Kind.METAL)
	for x: float in [west - 0.42, east + 0.42]:
		for i in 9:
			var z := MIDDLE.y - HALF.y + (i + 0.5) * HALF.y * 2.0 / 9.0
			var high := rise * (1.0 - absf(z - MIDDLE.y) / deep)
			kit.box(Vector3(x, TOP + high * 0.5 + 0.02, z), Vector3(0.07, high, HALF.y * 2.0 / 9.0 + 0.01), Color("7c786a"), &"", 0.0, 0.0)
	kit.box(Vector3(MIDDLE.x, TOP + rise + 0.08, MIDDLE.y), Vector3(HALF.x * 2.0 + 1.05, 0.1, 0.16), Color("33383a"), &"", 0.0, 0.0)
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(west + 1.0, TOP + 1.25, north + 1.0)), 0.085, 1.2, Color("2a2724"), &"", 10, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(west + 1.0, TOP + 1.92, north + 1.0)), 0.14, 0.12, Color("2a2724"), &"", 10, MapKit.Kind.METAL, 0.03)
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(east + 0.12, TOP * 0.5, south + 0.12)), 0.05, TOP, Color("33383a"), &"", 8, MapKit.Kind.METAL)


## The stove and its kettle, the block shelf, the diagram with its lamps, the desk and a coat.
static func _within(kit: SiteKit, west: float, east: float, north: float, south: float) -> void:
	var iron := Color("23211f")
	var stove := Vector3(west + 1.0, UP, north + 1.0)
	kit.cylinder(Transform3D(Basis.IDENTITY, stove + Vector3.UP * 0.42), 0.25, 0.62, iron, &"metal", 14, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, stove + Vector3.UP * 0.76), 0.29, 0.06, iron, &"", 14, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, stove + Vector3.UP * 1.75), 0.075, 1.95, iron, &"", 10, MapKit.Kind.METAL)
	kit.box(stove + Vector3(0, 0.36, 0.255), Vector3(0.18, 0.16, 0.02), Color("ff8a3a"), &"", 0.0, 0.0, MapKit.Kind.GLOW)
	kit.cylinder(Transform3D(Basis.IDENTITY, stove + Vector3(0.08, 0.89, 0.02)), 0.11, 0.18, Color("8c8a80"), &"", 14, MapKit.Kind.METAL, 0.075)
	kit.bar(stove + Vector3(0.18, 0.86, 0.02), stove + Vector3(0.28, 0.98, 0.02), 0.022, Color("8c8a80"))
	# The track diagram: the board, the lines, and the lamps that show where wagons stand.
	var board := Vector3(1.55, UP + 2.38, north + 0.09)
	kit.box(board, Vector3(2.5, 0.42, 0.04), Color("1d2a24"), &"", 0.0, 0.0)
	for i in 4:
		kit.box(board + Vector3(0, 0.13 - i * 0.085, 0.022), Vector3(2.3 - (i % 2) * 0.5, 0.012, 0.004), Color("d8d2bc"), &"", 0.0, 0.0)
	var random := RandomNumberGenerator.new()
	random.seed = 21
	for i in 14:
		var spot := board + Vector3(-1.05 + i * 0.16, 0.13 - random.randi_range(0, 3) * 0.085, 0.028)
		var lit := random.randf() < 0.3
		kit.box(spot, Vector3(0.028, 0.028, 0.012), Color("ff4433") if lit else Color("46503c"), &"", 0.0, 0.0, MapKit.Kind.GLOW if lit else MapKit.Kind.MATTE)
	# Block instruments on their shelf, a desk with the register, the clock.
	kit.box(Vector3(-2.2, UP + 1.95, south - 0.2), Vector3(1.4, 0.05, 0.3), Color("5a4433"), &"", 0.0, 0.0)
	for dx: float in [-0.45, 0.0, 0.45]:
		kit.box(Vector3(-2.2 + dx, UP + 2.14, south - 0.2), Vector3(0.24, 0.32, 0.18), Color("5a3a28"), &"", 0.0, 0.0)
		kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-2.2 + dx, UP + 2.19, south - 0.295)), 0.075, 0.015, Color("d8d2bc"), &"", 14)
	kit.model("yd_desk", Transform3D(Basis(Vector3.UP, PI * 0.5).scaled_local(Vector3.ONE * 0.85), Vector3(west + 0.45, UP, south - 1.9)))
	kit.model("yd_chair", Transform3D(Basis(Vector3.UP, -1.9), Vector3(west + 1.15, UP, south - 1.7)))
	kit.model("yd_wall_clock", Transform3D(Basis(Vector3.UP, 0.0), Vector3(-0.0, UP + 2.35, north + 0.1)))
	kit.sheet(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(west + 0.09, UP + 1.55, north + 2.1)), Vector2(0.4, 0.56), 6)
	# A coat on its hook by the door.
	kit.box(Vector3(west + 0.14, UP + 1.45, south - 0.35), Vector3(0.1, 0.9, 0.42), Color("2e3640"), &"", 0.0, 0.0)
	kit.box(Vector3(west + 0.14, UP + 1.94, south - 0.35), Vector3(0.09, 0.14, 0.24), Color("2e3640"), &"", 0.0, 0.0)
	# Rag over one lever, as they are kept for the hands.
	kit.box(Vector3(-1.34, UP + 1.14, south - 0.68), Vector3(0.14, 0.16, 0.1), Color("a89a78"), &"", 12.0, 0.0)
	kit.lamp(Vector3(MIDDLE.x, UP + 2.5, MIDDLE.y), Color("ffbc70"), 4.5, 0.6)
	kit.lamp(Vector3(MIDDLE.x + 0.5, 2.55, MIDDLE.y + 0.6), Color("ffbc70"), 4.0, 0.5)


static func _floor(kit: SiteKit, x0: float, z0: float, x1: float, z1: float, color: Color) -> void:
	if x1 - x0 > 0.05 and z1 - z0 > 0.05:
		kit.block(Vector3(x0, UP - 0.16, z0), Vector3(x1, UP, z1), color, &"wood")
