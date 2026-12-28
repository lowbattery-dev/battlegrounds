class_name RelayStation
extends Object
## The control building of the 1960s and the small houses round it. Below: the diesel, racks of
## glowing valves, the stove, bunks and a card table. Above: the long desk with its dials under wide
## windows. A stair inside and one outside on the east, so nobody can lock the upper floor.

## Feet stand on these, so no snow mesh is laid there: the building and the three huts.
const ROOFED: Array[Rect2] = [Rect2(-10.0, -5.5, 16.0, 11.0), Rect2(-31.2, -2.6, 3.4, 4.8), Rect2(26.6, -1.4, 3.8, 4.0), Rect2(10.0, 0.0, 5.2, 4.6),
		Rect2(19.4, -22.0, 4.4, 3.6)]
const UP := 3.45
const BRICK := Color(0.34, 0.29, 0.27)
const RENDER := Color(0.55, 0.55, 0.52)
const PLASTER := Color(0.62, 0.6, 0.53)
const CONCRETE := Color(0.5, 0.5, 0.49)
const FRAME := Color(0.19, 0.24, 0.25)
const IRON := Color(0.14, 0.15, 0.16)
const PAINT := Color(0.24, 0.31, 0.25)
const WOOD := Color(0.38, 0.27, 0.17)
const WARM := Color("ffa750")


static func build(map: BuiltMap, kit: SiteKit) -> void:
	_shell(kit)
	_windows(kit)
	_stairs(map, kit)
	_roof(map, kit)
	_below(kit)
	_above(kit)
	_outside(map, kit)
	_leaves(kit)
	_hut(kit, Rect2(-31.2, -2.6, 3.4, 4.8), 2.7, "e", Color(0.44, 0.45, 0.42))
	_hut(kit, Rect2(26.6, -1.4, 3.8, 4.0), 2.6, "w", Color(0.45, 0.41, 0.35))
	_hut(kit, Rect2(19.4, -22.0, 4.4, 3.6), 2.8, "w", Color(0.42, 0.44, 0.46))
	_stone_hut(map, kit)


## An enamel shade on a flex from the ceiling, its bulb, and the light they give.
static func _lamp(kit: SiteKit, at: Vector3, color: Color, reach: float, strength: float, ceiling: float) -> void:
	kit.lamps.append([at + Vector3.DOWN * 0.12, color, reach, strength])
	var was := kit.surf
	kit.surf = MapSurf.SMOOTH
	kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.17), 0.23, 0.14, Color(0.16, 0.22, 0.2), &"", 10, MapKit.Kind.METAL, 0.07)
	kit.box(Vector3(at.x, (at.y + 0.24 + ceiling) * 0.5, at.z), Vector3(0.018, ceiling - at.y - 0.24, 0.018), IRON, &"", 0.0, 0.0)
	kit.box(at + Vector3.UP * 0.085, Vector3(0.13, 0.035, 0.13), Color("fff0cc"), &"", 0.0, 0.0, MapKit.Kind.GLOW)
	kit.surf = was


## Walls, floors and ceiling.
static func _shell(kit: SiteKit) -> void:
	kit.room = Vector3(-2.0, 0.0, 0.0)
	# Below: brick outside, old plaster inside, a painted dado.
	kit.surf = MapSurf.SMOOTH
	kit.skin = [DrydockSurf.BRICK, BRICK]
	kit.dado = Color(0.22, 0.29, 0.27)
	_wall(kit, Vector3(-9.8, 0, -5.5), Vector3(-9.8, 0, 5.5), 3.2, 0.4, [[7.0, 1.4, 0.0, 2.3]], PLASTER)
	_wall(kit, Vector3(5.8, 0, -5.5), Vector3(5.8, 0, 5.5), 3.2, 0.4, [[2.3, 1.4, 0.0, 2.3], [8.6, 1.2, 1.2, 2.2]], PLASTER)
	_wall(kit, Vector3(-9.6, 0, -5.3), Vector3(5.6, 0, -5.3), 3.2, 0.4, [[8.6, 1.6, 1.1, 2.2], [12.6, 1.6, 1.1, 2.2]], PLASTER)
	_wall(kit, Vector3(-9.6, 0, 5.3), Vector3(5.6, 0, 5.3), 3.2, 0.4, [[2.6, 1.6, 1.1, 2.2], [7.6, 1.5, 0.0, 2.3], [12.4, 1.6, 1.1, 2.2]], PLASTER)
	# Above: rendered concrete with wide windows north and south.
	kit.skin = [DrydockSurf.PLASTER, RENDER]
	kit.dado = Color(0.3, 0.31, 0.26)
	var wide_windows := [[4.0, 2.7, 0.95, 2.35], [8.6, 3.0, 0.95, 2.35], [13.0, 2.6, 0.95, 2.35]]
	_wall(kit, Vector3(-9.6, UP, -5.3), Vector3(5.6, UP, -5.3), 2.9, 0.4, wide_windows.duplicate(), PLASTER)
	_wall(kit, Vector3(-9.6, UP, 5.3), Vector3(5.6, UP, 5.3), 2.9, 0.4, wide_windows.duplicate(), PLASTER)
	_wall(kit, Vector3(-9.8, UP, -5.5), Vector3(-9.8, UP, 5.5), 2.9, 0.4, [[5.0, 2.4, 0.95, 2.35]], PLASTER)
	_wall(kit, Vector3(5.8, UP, -5.5), Vector3(5.8, UP, 5.5), 2.9, 0.4, [[2.4, 1.8, 0.95, 2.35], [5.5, 1.2, 0.0, 2.25]], PLASTER)
	kit.skin = []
	kit.dado = Color(0, 0, 0, 0)
	# Ground floor: a poured slab.
	kit.surf = MapSurf.CONCRETE_FLOOR
	kit.box(Vector3(-2.0, -0.04, 0.0), Vector3(15.4, 0.1, 10.4), CONCRETE.darkened(0.12), &"", 0.0, 0.0)
	# The floor between, with the hole the inside stair comes up through (x -8.8..-3.4, north side).
	_floor(kit, Rect2(-9.6, -3.6, 15.2, 8.7))
	_floor(kit, Rect2(-3.4, -5.1, 9.0, 1.5))
	_floor(kit, Rect2(-9.6, -5.1, 0.8, 1.5))
	# The control room's ceiling, under the roof slab.
	kit.surf = MapSurf.SMOOTH
	kit.box(Vector3(-2.0, 6.33, 0.0), Vector3(15.2, 0.04, 10.2), PLASTER.darkened(0.28), &"", 0.0, 0.0)
	# Plinth, the slab's edge showing outside, and the roof's.
	kit.surf = MapSurf.CONCRETE_DIRTY
	for band: Array in [[0.14, 0.28, 0.05], [3.32, 0.27, 0.07], [6.47, 0.26, 0.28]]:
		var y: float = band[0]
		var out: float = band[2]
		if y < 0.5:
			# The plinth stops at the doors.
			for piece: Array in [[-10.0 - out, -5.5, 0.1, 11.0], [6.0, -5.5, 0.1, 1.6], [6.0, -2.5, 0.1, 8.0], [-10.0, -5.6, 16.0, 0.1], [-10.0, 5.5, 7.2, 0.1], [-1.2, 5.5, 7.2, 0.1]]:
				kit.box(Vector3(piece[0] + piece[2] * 0.5, y, piece[1] + piece[3] * 0.5), Vector3(piece[2], band[1], piece[3]), CONCRETE.darkened(0.2), &"", 0.0, 0.02)
			continue
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(-2.0, y, side * (5.5 + out * 0.5 - 0.02)), Vector3(16.0 + out * 2.0, band[1], out + 0.04), CONCRETE, &"", 0.0, 0.02)
			kit.box(Vector3(-2.0 + side * (8.0 + out * 0.5 - 0.02), y, 0.0), Vector3(out + 0.04, band[1], 11.0), CONCRETE, &"", 0.0, 0.02)
	# Pilasters break the long walls.
	for x: float in [-9.75, -4.2, 1.4, 5.75]:
		for z: float in [-5.53, 5.53]:
			kit.box(Vector3(x, 3.18, z), Vector3(0.42, 6.36, 0.08), CONCRETE.darkened(0.06), &"", 0.0, 0.01)


static func _floor(kit: SiteKit, rect: Rect2) -> void:
	var middle := rect.get_center()
	kit.surf = DrydockSurf.TIMBER
	kit.box(Vector3(middle.x, UP - 0.02, middle.y), Vector3(rect.size.x, 0.05, rect.size.y), Color(0.34, 0.26, 0.19), &"", 0.0, 0.0)
	kit.surf = MapSurf.SMOOTH
	kit.box(Vector3(middle.x, 3.23, middle.y), Vector3(rect.size.x, 0.06, rect.size.y), PLASTER.darkened(0.15), &"", 0.0, 0.0)
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(middle.x, (3.2 + UP) * 0.5, middle.y)), Vector3(rect.size.x, UP - 3.2, rect.size.y), &"wood")


## A wall with openings, framed in weathered concrete and not in a yard shed's brown timber.
## Each opening is [distance along, width, sill, head].
static func _wall(kit: SiteKit, from: Vector3, to: Vector3, height: float, thick: float, openings: Array, color: Color,
		surface: StringName = &"concrete") -> void:
	var run := to - from
	var long := run.length()
	var along := run / long
	var yaw := rad_to_deg(atan2(-run.z, run.x))
	var cursor := 0.0
	openings.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for hole: Array in openings:
		var start: float = hole[0] - hole[1] * 0.5
		var end: float = hole[0] + hole[1] * 0.5
		var sill: float = hole[2]
		var head: float = hole[3]
		kit._piece(from, along, cursor, start, 0.0, height, thick, color, surface, yaw)
		kit._piece(from, along, start, end, 0.0, sill, thick, color, surface, yaw)
		kit._piece(from, along, start, end, head, height, thick, color, surface, yaw)
		cursor = end
		var was := kit.surf
		kit.surf = MapSurf.CONCRETE
		var middle := from + along * float(hole[0])
		var trim := CONCRETE.darkened(0.08)
		for side: float in [-0.5, 0.5]:
			kit.box(middle + along * (float(hole[1]) * side) + Vector3.UP * (sill + head) * 0.5, Vector3(0.09, head - sill, thick + 0.07), trim, &"", yaw, 0.0)
		kit.box(middle + Vector3.UP * (head + 0.05), Vector3(float(hole[1]) + 0.3, 0.14, thick + 0.1), trim, &"", yaw, 0.0)
		if sill > 0.1:
			kit.box(middle + Vector3.UP * (sill - 0.02), Vector3(float(hole[1]) + 0.22, 0.09, thick + 0.18), trim.lightened(0.08), &"", yaw, 0.0)
		kit.surf = was
	kit._piece(from, along, cursor, long, 0.0, height, thick, color, surface, yaw)


## Steel frames and glazing bars in the openings, sills outside, icicles under the upper sills.
static func _windows(kit: SiteKit) -> void:
	kit.surf = MapSurf.SMOOTH
	for face: float in [-1.0, 1.0]:
		var z := face * 5.42
		for hole: Array in [[-5.6, 2.7], [-1.0, 3.0], [3.4, 2.6]]:
			_frame(kit, Vector3(hole[0], UP + 0.95, z), hole[1], 1.4, true, maxi(2, roundi(hole[1] / 0.9)))
			_icicles(kit, Vector3(hole[0] - hole[1] * 0.5, UP + 0.9, face * 5.6), Vector3(hole[1], 0, 0), 0.18)
		for x: float in ([-1.0, 3.0] if face < 0.0 else [-7.0, 2.8]):
			_frame(kit, Vector3(x, 1.1, z), 1.6, 1.1, true, 2)
	_frame(kit, Vector3(-9.92, UP + 0.95, -0.5), 2.4, 1.4, false, 3)
	_frame(kit, Vector3(5.92, UP + 0.95, -3.1), 1.8, 1.4, false, 2)
	_frame(kit, Vector3(5.92, 1.2, 3.1), 1.2, 1.0, false, 2)


## A frame round an opening, its foot middle at "at", with upright bars and one rail.
static func _frame(kit: SiteKit, at: Vector3, wide: float, high: float, along_x: bool, panes: int) -> void:
	var across := Vector3.RIGHT if along_x else Vector3.BACK
	var deep := Vector3(0, 0, 0.09) if along_x else Vector3(0.09, 0, 0)
	for i in panes + 1:
		var thick := 0.075 if i == 0 or i == panes else 0.045
		var x := -wide * 0.5 + wide * i / panes
		kit.box(at + across * x + Vector3.UP * high * 0.5, across.abs() * thick + Vector3.UP * high + deep * 0.7, FRAME, &"", 0.0, 0.0, MapKit.Kind.METAL)
	for y: float in [0.035, high * 0.68, high - 0.035]:
		kit.box(at + Vector3.UP * y, across.abs() * wide + Vector3.UP * (0.045 if y > 0.1 and y < high - 0.1 else 0.07) + deep * 0.8, FRAME, &"", 0.0, 0.0, MapKit.Kind.METAL)


## Icicles hanging in a ragged row from "from" along "run".
static func _icicles(kit: SiteKit, from: Vector3, run: Vector3, longest: float) -> void:
	var length := run.length()
	var x := 0.06
	var i := 0
	while x < length:
		# They gather where the melt runs off: long ones in clumps, stubs and gaps between.
		var clump := pow(absf(sin(i * 0.53 + from.x + from.z * 2.0)), 2.0)
		var tall := longest * (0.12 + 0.9 * clump * absf(sin(i * 12.9 + from.x * 3.0)))
		if tall > 0.05:
			RelayShapes.icicle(kit, from + run * (x / length), tall, 0.007 + tall * 0.035)
		x += 0.09 + 0.45 * absf(sin(i * 7.3 + from.z)) * (1.1 - clump)
		i += 1


static func _stairs(map: BuiltMap, kit: SiteKit) -> void:
	kit.surf = MapSurf.STEEL
	# Inside: along the north wall, up towards the east.
	kit.stairs(Vector3(-8.6, 0.0, -4.35), Vector3.RIGHT, UP, 5.2, 1.5, IRON.lightened(0.12), &"metal")
	for i in 6:
		var x := -8.6 + i * 1.04
		var y := UP * i / 5.0
		kit.box(Vector3(x, y + 0.55, -3.62), Vector3(0.05, 1.1, 0.05), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	kit.bar(Vector3(-8.6, 1.08, -3.62), Vector3(-3.4, UP + 1.08, -3.62), 0.06, Color(0.5, 0.33, 0.1))
	# The rail round the hole upstairs.
	for x: float in [-8.8, -7.4, -6.0, -4.6]:
		kit.box(Vector3(x, UP + 0.55, -3.55), Vector3(0.06, 1.1, 0.06), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	kit.bar(Vector3(-8.8, UP + 1.05, -3.55), Vector3(-4.6, UP + 1.05, -3.55), 0.06, Color(0.5, 0.33, 0.1))
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(-6.7, UP + 0.55, -3.55)), Vector3(4.2, 1.1, 0.08), &"metal")
	# Outside, on the east: a steel stair up to a landing and the door.
	kit.stairs(Vector3(7.0, 0.0, 6.0), Vector3.FORWARD, UP, 5.2, 1.5, IRON.lightened(0.14), &"metal")
	kit.box(Vector3(7.0, UP - 0.05, 0.0), Vector3(1.9, 0.1, 1.6), IRON.lightened(0.1), &"metal", 0.0, 0.0, MapKit.Kind.METAL)
	for z: float in [-0.75, 0.75]:
		kit.box(Vector3(7.85, (UP - 0.1) * 0.5, z), Vector3(0.11, UP - 0.1, 0.11), IRON, &"metal", 0.0, 0.0, MapKit.Kind.METAL)
	for i in 7:
		var z := 6.0 - i * 5.2 / 6.0
		var y := UP * i / 6.0
		kit.box(Vector3(7.8, y + 0.55, z), Vector3(0.05, 1.1, 0.05), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	kit.bar(Vector3(7.8, 1.1, 6.0), Vector3(7.8, UP + 1.1, 0.8), 0.06, Color(0.5, 0.33, 0.1))
	kit.bar(Vector3(7.8, UP + 1.1, 0.8), Vector3(7.8, UP + 1.1, -0.8), 0.06, Color(0.5, 0.33, 0.1))
	kit.bar(Vector3(6.05, UP + 1.1, -0.78), Vector3(7.8, UP + 1.1, -0.78), 0.06, Color(0.5, 0.33, 0.1))
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(7.85, UP + 0.55, 0.0)), Vector3(0.08, 1.1, 1.6), &"metal")
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(6.95, UP + 0.55, -0.82)), Vector3(1.9, 1.1, 0.08), &"metal")
	map.climbs.append([Vector3(7.0, 0.1, 6.6), Vector3(6.6, UP + 0.1, 0.0)])


## Flat roof with a parapet, air ducts, the stove's chimney and whip aerials.
static func _roof(map: BuiltMap, kit: SiteKit) -> void:
	kit.surf = DrydockSurf.PATCH
	kit.box(Vector3(-2.0, 6.47, 0.0), Vector3(15.9, 0.24, 10.9), Color(0.2, 0.2, 0.21), &"concrete", 0.0, 0.0)
	kit.surf = MapSurf.CONCRETE
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(-2.0, 6.95, side * 5.62), Vector3(16.6, 0.72, 0.22), CONCRETE, &"concrete", 0.0, 0.02)
		kit.box(Vector3(-2.0 + side * 8.19, 6.95, 0.0), Vector3(0.22, 0.72, 11.46), CONCRETE, &"concrete", 0.0, 0.02)
		kit.box(Vector3(-2.0, 7.34, side * 5.62), Vector3(16.7, 0.07, 0.34), CONCRETE.lightened(0.1), &"", 0.0, 0.01)
		kit.box(Vector3(-2.0 + side * 8.19, 7.34, 0.0), Vector3(0.34, 0.07, 11.5), CONCRETE.lightened(0.1), &"", 0.0, 0.01)
	_icicles(kit, Vector3(-10.2, 6.33, 5.76), Vector3(16.4, 0, 0), 0.42)
	_icicles(kit, Vector3(-10.2, 6.33, -5.76), Vector3(16.4, 0, 0), 0.3)
	kit.surf = MapSurf.STEEL
	var zinc := Color(0.42, 0.45, 0.48)
	for duct: Array in [[Vector3(-6.0, 7.0, -1.6), Vector3(5.0, 0.55, 0.7)], [Vector3(-3.9, 7.0, 0.6), Vector3(0.7, 0.55, 3.7)], [Vector3(1.6, 7.25, 1.8), Vector3(1.6, 1.05, 1.2)]]:
		kit.box(duct[0], duct[1], zinc, &"", 0.0, 0.05, MapKit.Kind.METAL)
		for y: float in [-0.18, 0.18]:
			kit.box(duct[0] + Vector3(0, y, 0), (duct[1] as Vector3) * Vector3(1.02, 0.08, 1.02), zinc.darkened(0.3), &"", 0.0, 0.0, MapKit.Kind.METAL)
	# Chimney and aerials.
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(-8.2, 7.6, 4.0)), 0.16, 2.0, IRON, &"", 12, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(-8.2, 8.68, 4.0)), 0.27, 0.12, IRON, &"", 12, MapKit.Kind.METAL, 0.05)
	for at: Array in [[4.6, -4.2, 3.4], [4.6, 4.3, 2.6], [-9.2, -4.6, 4.2]]:
		kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(at[0], 7.3 + at[2] * 0.5, at[1])), 0.025, at[2], IRON.lightened(0.2), &"", 6, MapKit.Kind.METAL, 0.008)
	map.set_meta(&"chimney", Vector3(-8.2, 8.8, 4.0))


## The ground floor: warm and crowded.
static func _below(kit: SiteKit) -> void:
	for at: Vector3 in [Vector3(-6.6, 2.62, 0.6), Vector3(-0.6, 2.62, 1.2), Vector3(3.2, 2.62, -2.6)]:
		_lamp(kit, at, WARM, 7.0, 0.95, 3.2)
	_diesel(kit, Vector3(1.8, 0.0, 1.4))
	for i in 2:
		_rack(kit, Vector3(-7.6 + i * 2.2, 0.0, -0.9))
	_rack(kit, Vector3(4.9, 0.0, 0.2), 90.0)
	# The stove, its pipe, a kettle on top.
	kit.surf = MapSurf.RUST
	var stove := Vector3(-8.2, 0.0, 4.0)
	kit.cylinder(Transform3D(Basis.IDENTITY, stove + Vector3.UP * 0.5), 0.36, 0.78, IRON, &"metal", 16, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, stove + Vector3.UP * 0.92), 0.42, 0.06, IRON.lightened(0.08), &"", 16, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, stove + Vector3.UP * 2.1), 0.09, 2.3, IRON, &"", 10, MapKit.Kind.METAL)
	kit.box(stove + Vector3(0.36, 0.42, 0.0), Vector3(0.05, 0.2, 0.24), Color(1.0, 0.5, 0.16), &"", 0.0, 0.0, MapKit.Kind.GLOW)
	kit.cylinder(Transform3D(Basis.IDENTITY, stove + Vector3(0.05, 1.07, 0.1)), 0.14, 0.2, Color(0.3, 0.34, 0.38), &"", 12, MapKit.Kind.METAL, 0.09)
	kit.lamps.append([stove + Vector3(0.6, 0.55, 0.0), Color("ff7a2a"), 4.0, 1.1])
	_bunks(kit, Vector3(4.3, 0.0, 3.9))
	_table(kit, Vector3(-3.6, 0.0, 2.2), 1.3, 0.8)
	for i in 7:
		kit.surf = DrydockSurf.PAPER
		var card := Vector3(-3.9 + 0.12 * i + 0.05 * sin(i * 3.0), 0.77, 2.2 + 0.2 * sin(i * 2.3))
		kit.box(card, Vector3(0.062, 0.003, 0.09), Color(0.82, 0.8, 0.72), &"", i * 37.0, 0.0)
	for seat: Array in [[Vector3(-3.6, 0, 3.0), 0.0], [Vector3(-3.6, 0, 1.4), 180.0], [Vector3(-2.6, 0, 2.3), 90.0]]:
		kit.model("yd_chair", Transform3D(Basis(Vector3.UP, deg_to_rad(seat[1])), seat[0]), Color.WHITE)
	# Coats on hooks by the west door, cable trays along the ceiling.
	kit.surf = MapSurf.SACK
	for i in 4:
		var z := 2.75 + i * 0.42
		kit.pillow(Transform3D(Basis(Vector3.BACK, deg_to_rad(90.0)), Vector3(-9.46, 1.45, z)), Vector3(0.85, 0.16, 0.34),
				[Color(0.2, 0.22, 0.17), Color(0.14, 0.15, 0.17), Color(0.24, 0.19, 0.13), Color(0.18, 0.2, 0.16)][i])
		kit.box(Vector3(-9.57, 1.92, z), Vector3(0.06, 0.05, 0.03), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	kit.surf = MapSurf.STEEL
	for z: float in [-1.7, 3.0]:
		for edge: float in [-0.14, 0.14]:
			kit.box(Vector3(-2.0, 2.98, z + edge), Vector3(15.0, 0.07, 0.02), IRON.lightened(0.15), &"", 0.0, 0.0, MapKit.Kind.METAL)
		for i in 24:
			kit.box(Vector3(-9.2 + i * 0.62, 2.95, z), Vector3(0.04, 0.015, 0.3), IRON.lightened(0.15), &"", 0.0, 0.0, MapKit.Kind.METAL)
		for c in 3:
			kit.box(Vector3(-2.0, 2.985, z - 0.08 + c * 0.075), Vector3(15.0, 0.045, 0.045), Color(0.05, 0.05, 0.06), &"", 0.0, 0.0)


## A diesel generator on skids, with its radiator, exhaust and board of dials.
static func _diesel(kit: SiteKit, at: Vector3) -> void:
	kit.surf = MapSurf.PAINT_CHIPPED
	kit.collide_box(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.62), Vector3(2.5, 1.24, 1.05), &"metal")
	for z: float in [-0.4, 0.4]:
		kit.box(at + Vector3(0, 0.08, z), Vector3(2.6, 0.16, 0.14), IRON, &"", 0.0, 0.02, MapKit.Kind.METAL)
	kit.box(at + Vector3(-0.15, 0.55, 0), Vector3(1.25, 0.62, 0.66), PAINT, &"", 0.0, 0.08, MapKit.Kind.METAL)
	for i in 4:
		kit.box(at + Vector3(-0.58 + i * 0.3, 0.96, 0), Vector3(0.2, 0.22, 0.42), PAINT.darkened(0.2), &"", 0.0, 0.04, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(0.75, 0.58, 0)), 0.34, 0.6, Color(0.3, 0.33, 0.35), &"", 16, MapKit.Kind.METAL)
	kit.box(at + Vector3(-1.08, 0.68, 0), Vector3(0.18, 0.95, 0.9), IRON.lightened(0.1), &"", 0.0, 0.04, MapKit.Kind.METAL)
	for i in 9:
		kit.box(at + Vector3(-1.18, 0.68, -0.36 + i * 0.09), Vector3(0.012, 0.82, 0.03), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	# Exhaust up and out.
	kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3(0.25, 2.0, -0.24)), 0.085, 2.3, Color(0.25, 0.2, 0.17), &"", 10, MapKit.Kind.METAL)
	kit.box(at + Vector3(1.12, 1.0, 0.05), Vector3(0.22, 0.55, 0.7), Color(0.26, 0.29, 0.3), &"", 0.0, 0.02, MapKit.Kind.METAL)
	for i in 3:
		kit.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(1.24, 1.14, -0.18 + i * 0.2)), 0.065, 0.02, Color(0.8, 0.78, 0.68), &"", 12)
	kit.box(at + Vector3(1.235, 0.9, -0.22), Vector3(0.02, 0.035, 0.035), Color(1.0, 0.3, 0.12), &"", 0.0, 0.0, MapKit.Kind.GLOW)
	kit.contact(at, Vector2(2.6, 1.1))


## A rack of glowing valves.
static func _rack(kit: SiteKit, at: Vector3, yaw: float = 0.0) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var xf := Transform3D(turn, at)
	kit.surf = MapSurf.PAINT
	kit.collide_box(xf.translated_local(Vector3.UP), Vector3(1.6, 2.0, 0.55), &"metal")
	for x: float in [-0.78, 0.78]:
		kit.box_xf(xf.translated_local(Vector3(x, 1.0, 0)), Vector3(0.06, 2.0, 0.55), IRON, &"", 0.0, MapKit.Kind.METAL)
	kit.box_xf(xf.translated_local(Vector3(0, 1.0, 0)), Vector3(1.5, 1.96, 0.04), Color(0.2, 0.24, 0.24), &"", 0.0, MapKit.Kind.METAL)
	for row in 4:
		var y := 0.34 + row * 0.47
		kit.box_xf(xf.translated_local(Vector3(0, y, 0)), Vector3(1.5, 0.035, 0.5), Color(0.34, 0.36, 0.36), &"", 0.0, MapKit.Kind.METAL)
		for i in 5:
			var x := -0.56 + i * 0.28 + 0.03 * sin(row * 3.0 + i)
			for side: float in [-0.14, 0.14]:
				var tall := 0.13 + 0.05 * absf(sin(i * 4.1 + row * 2.0 + side * 9.0))
				kit.cylinder(xf.translated_local(Vector3(x, y + 0.08 + tall * 0.5, side)), 0.03, tall, Color(0.2, 0.17, 0.16), &"", 8, MapKit.Kind.METAL, 0.018)
				kit.box_xf(xf.translated_local(Vector3(x, y + 0.085 + tall * 0.25, side)), Vector3(0.034, tall * 0.35, 0.064), Color(1.0, 0.46, 0.12), &"", 0.0, MapKit.Kind.GLOW)
	kit.lamps.append([xf * Vector3(0, 1.0, 0.7), Color("ff6a22"), 3.2, 0.7])
	kit.lamps.append([xf * Vector3(0, 1.0, -0.7), Color("ff6a22"), 3.2, 0.7])


static func _bunks(kit: SiteKit, at: Vector3) -> void:
	kit.surf = MapSurf.STEEL
	kit.collide_box(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.35), Vector3(2.1, 0.7, 1.0), &"wood")
	for x: float in [-1.02, 1.02]:
		for z: float in [-0.46, 0.46]:
			kit.box(at + Vector3(x, 0.95, z), Vector3(0.06, 1.9, 0.06), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	for y: float in [0.45, 1.5]:
		kit.box(at + Vector3(0, y - 0.09, 0), Vector3(2.04, 0.05, 0.94), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
		kit.surf = MapSurf.SACK
		kit.pillow(Transform3D(Basis.IDENTITY, at + Vector3(0, y, 0)), Vector3(2.0, 0.2, 0.9), Color(0.33, 0.31, 0.24))
		kit.pillow(Transform3D(Basis.IDENTITY, at + Vector3(0.7, y + 0.11, 0)), Vector3(0.45, 0.14, 0.62), Color(0.62, 0.6, 0.54))
		kit.pillow(Transform3D(Basis(Vector3.UP, 0.05), at + Vector3(-0.35, y + 0.1, 0.02)), Vector3(1.25, 0.12, 0.96), Color(0.2, 0.24, 0.18))
		kit.surf = MapSurf.STEEL


static func _table(kit: SiteKit, at: Vector3, wide: float, deep: float, high: float = 0.75) -> void:
	kit.surf = MapSurf.WOOD
	kit.collide_box(Transform3D(Basis.IDENTITY, at + Vector3.UP * high * 0.5), Vector3(wide, high, deep), &"wood")
	kit.box(at + Vector3.UP * (high - 0.025), Vector3(wide, 0.05, deep), WOOD, &"", 0.0, 0.01)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box(at + Vector3(x * (wide * 0.5 - 0.08), (high - 0.05) * 0.5, z * (deep * 0.5 - 0.08)), Vector3(0.07, high - 0.05, 0.07), WOOD.darkened(0.2), &"", 0.0, 0.0)


## The control room: the desk under the south windows, the map, the clocks, the recorders.
static func _above(kit: SiteKit) -> void:
	for at: Vector3 in [Vector3(-6.0, UP + 2.45, 2.6), Vector3(0.6, UP + 2.45, 2.6), Vector3(0.0, UP + 2.45, -2.4)]:
		_lamp(kit, at, Color("ffc690"), 7.0, 0.95, UP + 2.9)
		kit.lamps.append([at + Vector3(0.9, 0.2, -0.6), Color("ffc690"), 3.0, 0.16])
	# The long desk and its sloping board of dials.
	kit.surf = MapSurf.PAINT
	var desk := Color(0.27, 0.34, 0.3)
	kit.box(Vector3(-3.0, UP + 0.74, 4.3), Vector3(8.0, 0.06, 0.95), desk.darkened(0.15), &"", 0.0, 0.015, MapKit.Kind.METAL)
	kit.box(Vector3(-3.0, UP + 0.37, 4.68), Vector3(8.0, 0.72, 0.14), desk, &"", 0.0, 0.02, MapKit.Kind.METAL)
	for x: float in [-6.96, -4.3, -1.7, 0.96]:
		kit.box(Vector3(x, UP + 0.36, 4.3), Vector3(0.09, 0.72, 0.9), desk, &"", 0.0, 0.02, MapKit.Kind.METAL)
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(-3.0, UP + 0.45, 4.35)), Vector3(8.0, 0.9, 0.95), &"metal")
	var board := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-28.0)), Vector3(-3.0, UP + 0.93, 4.6))
	kit.box_xf(board, Vector3(7.8, 0.36, 0.07), desk.darkened(0.3), &"", 0.0, MapKit.Kind.METAL)
	for i in 30:
		var x := -3.7 + i * 0.255
		var face := board * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.03, -0.045))
		if i % 4 == 3:
			kit.box_xf(board.translated_local(Vector3(x, 0.05, -0.05)), Vector3(0.03, 0.03, 0.02), Color(1.0, 0.55, 0.15) if i % 8 == 3 else Color(0.35, 1.0, 0.5), &"", 0.0, MapKit.Kind.GLOW)
			kit.box_xf(board.translated_local(Vector3(x, -0.08, -0.055)), Vector3(0.025, 0.07, 0.03), IRON, &"", 0.0, MapKit.Kind.METAL)
		else:
			kit.cylinder(face, 0.085, 0.03, IRON, &"", 14, MapKit.Kind.METAL)
			kit.cylinder(face.translated_local(Vector3(0, -0.012, 0)), 0.068, 0.012, Color(0.85, 0.8, 0.62), &"", 14)
	# Chart recorders with their paper running down.
	for x: float in [-5.8, -0.4]:
		kit.box(Vector3(x, UP + 0.93, 4.2), Vector3(0.6, 0.32, 0.45), Color(0.19, 0.2, 0.21), &"", 0.0, 0.04, MapKit.Kind.METAL)
		kit.surf = DrydockSurf.PAPER
		kit.box(Vector3(x, UP + 0.775, 3.93), Vector3(0.34, 0.006, 0.22), Color(0.86, 0.84, 0.76), &"", 0.0, 0.0)
		kit.box(Vector3(x, UP + 0.55, 3.815), Vector3(0.34, 0.45, 0.006), Color(0.82, 0.8, 0.72), &"", 0.0, 0.0)
		kit.surf = MapSurf.PAINT
	# The red telephone, headphones, mugs.
	var phone := Vector3(-2.4, UP + 0.77, 4.1)
	kit.box(phone + Vector3.UP * 0.05, Vector3(0.24, 0.1, 0.2), Color(0.55, 0.05, 0.04), &"", 8.0, 0.035, MapKit.Kind.METAL)
	kit.box(phone + Vector3.UP * 0.135, Vector3(0.27, 0.05, 0.06), Color(0.55, 0.05, 0.04), &"", 8.0, 0.02, MapKit.Kind.METAL)
	for x: float in [-4.6, -1.0]:
		kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, UP + 0.83, 3.98)), 0.045, 0.12, Color(0.75, 0.74, 0.7), &"", 12)
		for ear: float in [-0.09, 0.09]:
			kit.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + 0.35 + ear, UP + 0.81, 4.05)), 0.055, 0.05, IRON, &"", 12, MapKit.Kind.METAL)
		kit.box(Vector3(x + 0.35, UP + 0.87, 4.05), Vector3(0.2, 0.018, 0.025), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	for x: float in [-4.9, -1.9]:
		kit.model("yd_chair", Transform3D(Basis(Vector3.UP, PI), Vector3(x, UP, 3.3)), Color.WHITE)
	kit.model("yd_radio", Transform3D(Basis(Vector3.UP, PI), Vector3(-3.3, UP + 0.77, 4.25)), Color.WHITE)
	# The wall map on the west wall and the three clocks on the east of the north wall.
	kit.surf = DrydockSurf.PAPER
	kit.box(Vector3(-9.57, UP + 1.55, 3.0), Vector3(0.02, 1.3, 2.1), Color(0.72, 0.74, 0.66), &"", 0.0, 0.0)
	kit.surf = MapSurf.WOOD
	for y: float in [UP + 0.88, UP + 2.22]:
		kit.box(Vector3(-9.56, y, 3.0), Vector3(0.05, 0.06, 2.2), WOOD, &"", 0.0, 0.0)
	for i in 3:
		kit.model("yd_wall_clock", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(5.57, UP + 2.3, -1.9 - i * 0.55)), Color.WHITE)
	# Cabinets of charts and the plotting table: cover in the middle of the room.
	kit.surf = MapSurf.PAINT_CHIPPED
	for x: float in [2.4, 3.2]:
		kit.box(Vector3(x, UP + 0.66, -1.0), Vector3(0.75, 1.32, 0.6), Color(0.3, 0.34, 0.36), &"metal", 0.0, 0.02, MapKit.Kind.METAL)
		for y: float in [0.3, 0.62, 0.94]:
			kit.box(Vector3(x, UP + y, -0.685), Vector3(0.66, 0.27, 0.02), Color(0.34, 0.38, 0.4), &"", 0.0, 0.0, MapKit.Kind.METAL)
			kit.box(Vector3(x, UP + y + 0.05, -0.665), Vector3(0.2, 0.025, 0.02), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	_table(kit, Vector3(-4.2, UP, 0.2), 2.2, 1.2, 0.95)
	kit.surf = DrydockSurf.PAPER
	kit.box(Vector3(-4.2, UP + 0.952, 0.2), Vector3(1.8, 0.005, 1.0), Color(0.76, 0.78, 0.7), &"", 4.0, 0.0)


## Lamps over the doors, downpipes, conduit and boxes on the walls, sandbags by the doors.
static func _outside(map: BuiltMap, kit: SiteKit) -> void:
	# The sites' letters, stencilled large where each is defended.
	kit.text(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(19.38, 1.6, -19.0)), "A", 1.1, Color(0.75, 0.62, 0.12))
	kit.text(Transform3D(Basis(Vector3.UP, 0.0), Vector3(11.0, 1.25, 4.62)), "B", 1.0, Color(0.75, 0.62, 0.12))
	kit.text(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-10.02, 1.75, 3.6)), "4", 1.2, Color(0.62, 0.62, 0.58))
	for lamp: Array in [[Vector3(-10.16, 2.62, 1.5), Vector3.LEFT], [Vector3(6.16, 2.62, -3.2), Vector3.RIGHT],
			[Vector3(-2.0, 2.62, 5.66), Vector3.BACK], [Vector3(6.16, UP + 2.5, 0.0), Vector3.RIGHT]]:
		var at: Vector3 = lamp[0]
		var out: Vector3 = lamp[1]
		kit.surf = MapSurf.STEEL
		kit.box(at + Vector3.UP * 0.09 - out * 0.04, Vector3(0.34, 0.07, 0.34), IRON, &"", 0.0, 0.02, MapKit.Kind.METAL)
		kit.box(at, Vector3(0.14, 0.11, 0.14), Color(1.0, 0.72, 0.4), &"", 0.0, 0.03, MapKit.Kind.GLOW)
		map.lamps.append([at + out * 0.25 + Vector3.DOWN * 0.1, WARM, 6.0, 1.25])
	kit.surf = MapSurf.STEEL
	for x: float in [-9.6, 5.6]:
		for z: float in [-5.66, 5.66]:
			kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, 3.3, z)), 0.065, 6.2, IRON.lightened(0.18), &"", 10, MapKit.Kind.METAL)
			for y: float in [0.6, 2.2, 3.9, 5.5]:
				kit.box(Vector3(x, y, z - signf(z) * 0.06), Vector3(0.18, 0.05, 0.09), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	for box: Array in [[Vector3(-10.11, 1.4, -2.6), Vector3(0.2, 0.7, 0.5)], [Vector3(-10.11, 1.3, -1.9), Vector3(0.18, 0.45, 0.4)], [Vector3(4.3, 1.35, 5.62), Vector3(0.6, 0.8, 0.2)]]:
		kit.box(box[0], box[1], Color(0.3, 0.34, 0.34), &"", 0.0, 0.03, MapKit.Kind.METAL)
	for run: Array in [[Vector3(-10.06, 1.8, -2.6), Vector3(-10.06, 2.9, -2.6)], [Vector3(-10.06, 2.9, -2.6), Vector3(-10.06, 2.9, -5.4)],
			[Vector3(4.3, 1.75, 5.57), Vector3(4.3, 3.1, 5.57)], [Vector3(4.3, 3.1, 5.57), Vector3(-9.4, 3.1, 5.57)]]:
		kit.bar(run[0], run[1], 0.035, IRON.lightened(0.1))


## Steel leaves standing open at the doors: the west and east ones and the hatch down to the trench.
static func _leaves(kit: SiteKit) -> void:
	for leaf: Array in [[Vector3(-10.0, 0.0, 0.75), 195.0, "4"], [Vector3(6.0, 0.0, -3.95), 14.0, ""], [Vector3(-2.8, 0.0, 5.5), -97.0, "TRENCH"]]:
		var turn := Basis(Vector3.UP, deg_to_rad(leaf[1]))
		var xf := Transform3D(turn, leaf[0])
		kit.surf = DrydockSurf.DOOR
		kit.box_xf(xf.translated_local(Vector3(-0.66, 1.12, 0.0)), Vector3(1.28, 2.2, 0.06), Color(0.22, 0.3, 0.27), &"metal", 0.0, MapKit.Kind.METAL)
		kit.surf = MapSurf.SMOOTH
		for y: float in [0.35, 1.1, 1.9]:
			kit.box_xf(xf.translated_local(Vector3(-0.66, y, 0.0)), Vector3(1.24, 0.07, 0.085), IRON.lightened(0.1), &"", 0.0, MapKit.Kind.METAL)
		for z: float in [-0.07, 0.07]:
			kit.box_xf(xf.translated_local(Vector3(-1.14, 1.05, z)), Vector3(0.04, 0.18, 0.05), IRON, &"", 0.0, MapKit.Kind.METAL)


## A small flat-roofed hut with a door on one side ("e" or "w") and another on the south.
static func _hut(kit: SiteKit, rect: Rect2, high: float, door: String, color: Color) -> void:
	var x0 := rect.position.x + 0.14
	var x1 := rect.end.x - 0.14
	var z0 := rect.position.y + 0.14
	var z1 := rect.end.y - 0.14
	var middle := rect.get_center()
	kit.room = Vector3(middle.x, 0.0, middle.y)
	kit.surf = DrydockSurf.SHEET
	var deep := rect.size.y
	var side := [[deep * 0.5, 1.3, 0.0, 2.15]]
	_wall(kit, Vector3(x0, 0, rect.position.y), Vector3(x0, 0, rect.end.y), high, 0.14, side if door == "w" else [[deep * 0.5, 0.9, 1.2, 1.9]], color, &"metal")
	_wall(kit, Vector3(x1, 0, rect.position.y), Vector3(x1, 0, rect.end.y), high, 0.14, side.duplicate() if door == "e" else [[deep * 0.5, 0.9, 1.2, 1.9]], color, &"metal")
	_wall(kit, Vector3(x0 + 0.07, 0, z0), Vector3(x1 - 0.07, 0, z0), high, 0.14, [[rect.size.x * 0.5 - 0.2, 0.9, 1.2, 1.9]], color, &"metal")
	_wall(kit, Vector3(x0 + 0.07, 0, z1), Vector3(x1 - 0.07, 0, z1), high, 0.14, [[rect.size.x * 0.5 - 0.2, 1.3, 0.0, 2.15]], color, &"metal")
	kit.surf = MapSurf.PLANKS
	kit.box(Vector3(middle.x, -0.04, middle.y), Vector3(rect.size.x - 0.2, 0.1, rect.size.y - 0.2), Color(0.26, 0.2, 0.15), &"", 0.0, 0.0)
	kit.surf = DrydockSurf.PATCH
	kit.box(Vector3(middle.x, high + 0.08, middle.y), Vector3(rect.size.x + 0.5, 0.16, rect.size.y + 0.5), Color(0.19, 0.19, 0.2), &"metal", 0.0, 0.03)
	_icicles(kit, Vector3(rect.position.x - 0.2, high - 0.01, rect.end.y + 0.22), Vector3(rect.size.x + 0.4, 0, 0), 0.24)
	_lamp(kit, Vector3(middle.x, high - 0.35, middle.y), WARM, 4.5, 0.8, high)
	_table(kit, Vector3(x1 - 0.55 if door == "w" else x0 + 0.55, 0.0, z0 + 0.55), 0.8, 0.7)


## The old stone hut in the south east, older than everything else: the way out in the story.
static func _stone_hut(map: BuiltMap, kit: SiteKit) -> void:
	var stone := Color(0.45, 0.43, 0.41)
	kit.room = Vector3(12.6, 0.0, 2.3)
	kit.surf = DrydockSurf.BLOCK
	_wall(kit, Vector3(10.25, 0, 0.0), Vector3(10.25, 0, 4.6), 2.4, 0.5, [[2.4, 1.4, 0.0, 2.1]], stone)
	_wall(kit, Vector3(14.95, 0, 0.0), Vector3(14.95, 0, 4.6), 2.4, 0.5, [[2.3, 0.9, 1.1, 1.8]], stone)
	_wall(kit, Vector3(10.5, 0, 0.25), Vector3(14.7, 0, 0.25), 2.4, 0.5, [[2.1, 0.8, 1.1, 1.8]], stone)
	_wall(kit, Vector3(10.5, 0, 4.35), Vector3(14.7, 0, 4.35), 2.4, 0.5, [[2.6, 1.4, 0.0, 2.1]], stone)
	kit.surf = MapSurf.CONCRETE_DIRTY
	kit.box(Vector3(12.6, -0.04, 2.3), Vector3(4.4, 0.1, 4.2), Color(0.28, 0.26, 0.23), &"", 0.0, 0.0)
	# A pitched roof of rusted sheets with stone gables.
	kit.surf = MapSurf.CORRUGATED_RUST
	for side: float in [-1.0, 1.0]:
		var slope := Transform3D(Basis(Vector3.RIGHT, side * deg_to_rad(24.0)), Vector3(12.6, 2.92, 2.3 + side * 1.22))
		kit.box_xf(slope, Vector3(5.6, 0.09, 2.75), Color(0.36, 0.25, 0.19), &"metal", 0.0, MapKit.Kind.METAL)
		for i in 15:
			kit.box_xf(slope.translated_local(Vector3(-2.66 + i * 0.38, 0.06, 0)), Vector3(0.07, 0.035, 2.75), Color(0.32, 0.22, 0.17), &"", 0.0, MapKit.Kind.METAL)
		_icicles(kit, Vector3(10.0, 2.3, 2.3 + side * 2.55), Vector3(5.2, 0, 0), 0.3)
	kit.surf = DrydockSurf.BLOCK
	for x: float in [10.25, 14.95]:
		kit.extrude(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 2.4, 2.3)),
				PackedVector2Array([Vector2(-2.3, 0), Vector2(2.3, 0), Vector2(0, 1.02)]), 0.5, stone, &"concrete")
	map.lamps.append([Vector3(11.4, 1.4, 1.2), Color("ff9a3c"), 4.0, 0.9])
	kit.surf = MapSurf.RUST
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(11.1, 0.12, 0.85)), 0.13, 0.24, IRON, &"", 10, MapKit.Kind.METAL)
	kit.box(Vector3(11.1, 0.33, 0.85), Vector3(0.09, 0.16, 0.09), Color(1.0, 0.6, 0.25), &"", 0.0, 0.02, MapKit.Kind.GLOW)
	kit.surf = MapSurf.WOOD
	kit.box(Vector3(13.9, 0.25, 0.9), Vector3(1.0, 0.5, 0.6), WOOD, &"wood", 0.0, 0.03)
