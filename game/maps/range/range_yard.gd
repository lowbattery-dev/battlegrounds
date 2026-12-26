class_name RangeYard
extends Object
## The close-quarters yard: four joined rooms and alleys, indoors and out, walked
## anti-clockwise from a start pad by the west door.

const Props := preload("res://maps/common/map_props.gd")
const FLOOR := 0.02
const WALL := 3.1
const DOOR_TOP := 2.35
const THICK := 0.25
const PAD := Vector3(12.0, 0.05, 7.7)
## Where the result boards hang: outside the way in, and inside by the way out.
const BOARDS: Array[Transform3D] = [
	Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(9.86, 1.9, 10.4)),
	Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(10.14, 1.9, 16.5)),
	Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(10.14, 1.9, 10.4)),
]
## Each pop-up target: where it stands (x, z), then the spot (x, z) it faces.
const TARGETS := [
	[16.6, 4.6, 12.0, 7.7], [14.4, 10.9, 12.5, 7.5],
	[24.6, 5.0, 19.0, 5.3], [22.0, 10.2, 23.0, 5.0],
	[25.2, 18.6, 25.1, 13.0], [21.6, 15.6, 25.5, 16.8],
	[14.0, 20.2, 19.0, 19.6], [15.6, 15.6, 16.8, 19.8],
]
const PLY := Color("a39072")
const BLOCK := Color("93968e")


static func build(kit: MapKit) -> void:
	_floor(kit)
	_walls(kit)
	_roofs(kit)
	_furniture(kit)
	_marks(kit)
	_details(kit)


static func _floor(kit: MapKit) -> void:
	kit.box(Vector3(19.0, -0.23, 13.0), Vector3(18.3, 0.5, 20.5), Color("8a8983"), &"concrete", 0.0, 0.02)


static func _walls(kit: MapKit) -> void:
	# Outer walls, with the way in and the way out on the west side.
	_wall(kit, Vector2(10, 2.75), Vector2(28, 2.75), BLOCK)
	_wall(kit, Vector2(10, 23.25), Vector2(28, 23.25), BLOCK)
	_wall(kit, Vector2(28, 2.9), Vector2(28, 23.1), BLOCK)
	_wall(kit, Vector2(10, 2.9), Vector2(10, 6.6), BLOCK)
	_wall(kit, Vector2(10, 8.8), Vector2(10, 18.5), BLOCK)
	_wall(kit, Vector2(10, 20.7), Vector2(10, 23.1), BLOCK)
	# Inner walls, each with a doorway.
	_wall(kit, Vector2(10.1, 13), Vector2(24.0, 13), PLY)
	_wall(kit, Vector2(26.2, 13), Vector2(27.9, 13), PLY)
	_wall(kit, Vector2(19, 2.9), Vector2(19, 4.2), BLOCK)
	_wall(kit, Vector2(19, 6.5), Vector2(19, 12.9), BLOCK)
	_wall(kit, Vector2(19, 13.1), Vector2(19, 18.5), PLY)
	_wall(kit, Vector2(19, 20.7), Vector2(19, 23.1), PLY)
	for door: Array in [[10.0, 7.7, 0.0], [10.0, 19.6, 0.0], [19.0, 5.35, 0.0], [19.0, 19.6, 0.0], [25.1, 13.0, 90.0]]:
		var at := Vector3(door[0], (DOOR_TOP + WALL) * 0.5, door[1])
		kit.box(at, Vector3(THICK + 0.06, WALL - DOOR_TOP, 2.3), Props.DARK_WOOD, &"wood", door[2], 0.02)
		# Painted jambs so doorways read from a distance.
		var turn := Basis(Vector3.UP, deg_to_rad(door[2]))
		for side: float in [-1.14, 1.14]:
			var jamb := Vector3(door[0], DOOR_TOP * 0.5, door[1]) + turn * Vector3(0, 0, side)
			kit.box(jamb, Vector3(THICK + 0.08, DOOR_TOP, 0.1), Props.ORANGE.darkened(0.1), &"", door[2], 0.015)


static func _wall(kit: MapKit, from: Vector2, to: Vector2, color: Color) -> void:
	var run := to - from
	var length := run.length()
	var yaw := rad_to_deg(-run.angle())
	var middle := (from + to) * 0.5
	var surface := &"wood" if color == PLY else &"concrete"
	kit.box(Vector3(middle.x, WALL * 0.5, middle.y), Vector3(length, WALL, THICK), color, surface, yaw, 0.02)
	kit.box(Vector3(middle.x, WALL + 0.04, middle.y), Vector3(length + 0.04, 0.09, THICK + 0.1), color.darkened(0.3), &"", yaw, 0.02)
	# The top is out of bounds: from up there the whole course would lie open.
	kit.collide_people(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(middle.x, WALL + 0.8, middle.y)), Vector3(length + 0.3, 1.6, THICK + 0.3))
	# A painted lower band, the colour of the room's trim.
	var band := Color("7a6444") if color == PLY else Color("646c64")
	kit.surf = MapSurf.SMOOTH
	kit.box(Vector3(middle.x, 0.5, middle.y), Vector3(length + 0.01, 1.0, THICK + 0.02), band, &"", yaw, 0.0)
	kit.surf = -1
	kit.box(Vector3(middle.x, 1.04, middle.y), Vector3(length + 0.012, 0.07, THICK + 0.035), Props.ORANGE.darkened(0.15), &"", yaw, 0.0)
	# Seams between boards or blocks, on both faces.
	var seams := int(length / 1.2) if color == PLY else 0
	for i in range(1, seams + 1):
		var spot := from + run * (float(i) / (seams + 1))
		kit.box(Vector3(spot.x, WALL * 0.5, spot.y), Vector3(0.025, WALL - 0.02, THICK + 0.012), color.darkened(0.2), &"", yaw, 0.0)


## The north east room is fully indoors; the south west one is half covered.
static func _roofs(kit: MapKit) -> void:
	Props.corrugated(kit, Transform3D(Basis.IDENTITY, Vector3(23.55, 3.19, 7.9)), 9.3, 10.5, Color("9a6a58"))
	for z: float in [4.5, 7.9, 11.3]:
		kit.box(Vector3(23.5, 3.04, z), Vector3(8.8, 0.14, 0.14), Props.DARK_WOOD, &"", 0.0, 0.02)
		kit.box(Vector3(23.5, 2.93, z), Vector3(0.5, 0.06, 0.2), Props.STEEL, &"", 0.0, 0.015)
		kit.box(Vector3(23.5, 2.89, z), Vector3(0.4, 0.03, 0.12), Color("ffe2b0"), &"", 0.0, 0.0, MapMaterials.Kind.GLOW)
	Props.corrugated(kit, Transform3D(Basis.IDENTITY, Vector3(14.4, 3.19, 20.2)), 9.3, 6.4, Color("6d7f87"))
	for x: float in [10.5, 14.5, 18.5]:
		kit.box(Vector3(x, 3.04, 20.2), Vector3(0.14, 0.14, 6.2), Props.DARK_WOOD, &"", 0.0, 0.02)


static func _furniture(kit: MapKit) -> void:
	# North west alley.
	Props.container(kit, Vector3(14.0, 0, 3.0 + 1.25), 0.0, Props.BLUE, 2.4)
	Props.crate(kit, Vector3(18.3, FLOOR, 12.3), Vector3(1.0, 1.0, 1.0), 0.0)
	Props.barrel(kit, Vector3(10.6, FLOOR, 12.4), Props.ORANGE)
	Props.barrel(kit, Vector3(11.25, FLOOR, 12.45), Props.STEEL)
	# North east room: shelves and a table.
	for y: float in [0.5, 1.2, 1.9]:
		kit.box(Vector3(27.55, y, 9.5), Vector3(0.6, 0.06, 4.0), Props.STEEL, &"", 0.0, 0.012, MapMaterials.Kind.METAL)
		for i in 5:
			kit.box(Vector3(27.55, y + 0.19, 7.8 + i * 0.84), Vector3(0.42, 0.3, 0.55), Props.OLIVE if i % 2 == 0 else Props.TAN, &"", 0.0, 0.03)
	for z: float in [7.55, 11.45]:
		kit.box(Vector3(27.55, 1.05, z), Vector3(0.62, 2.1, 0.07), Props.STEEL, &"", 0.0, 0.012)
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(27.55, 1.1, 9.5)), Vector3(0.65, 2.2, 4.0), &"metal")
	var real := MapModels.size("table")
	kit.model("table", Transform3D(Basis.from_scale(Vector3(1.8 / real.x, 0.84 / real.y, 0.9 / real.z)), Vector3(20.4, 0.0, 11.9)))
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(20.4, 0.8, 11.9)), Vector3(1.8, 0.08, 0.9), &"wood")
	for x: float in [19.6, 21.2]:
		kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(x, 0.4, 11.9)), Vector3(0.08, 0.76, 0.8), &"wood")
	# South east alley: stacked crates make a corner to clear.
	Props.crate(kit, Vector3(27.1, FLOOR, 14.0), Vector3(1.4, 1.3, 1.4), 0.0)
	Props.crate(kit, Vector3(27.2, 1.32, 14.0), Vector3(1.0, 0.9, 1.0), 12.0, Props.TAN)
	Props.crate(kit, Vector3(23.3, FLOOR, 18.3), Vector3(1.3, 1.25, 1.3), 6.0)
	Props.barrel(kit, Vector3(19.6, FLOOR, 22.6), Props.BLUE)
	Props.barrel(kit, Vector3(27.4, FLOOR, 22.6), Props.ORANGE)
	Props.sandbags(kit, Vector3(19.4, FLOOR, 17.6), Vector3(21.0, FLOOR, 17.6), 5)
	# South west room.
	Props.crate(kit, Vector3(10.8, FLOOR, 22.4), Vector3(1.1, 1.1, 1.1), 0.0)
	Props.crate(kit, Vector3(18.2, FLOOR, 14.0), Vector3(1.2, 1.4, 1.2), 0.0, Props.TAN)
	Props.sandbags(kit, Vector3(11.0, FLOOR, 16.2), Vector3(13.0, FLOOR, 16.2), 4)


## Windows, pipes and painted room numbers so no wall is a blank sheet.
static func _details(kit: MapKit) -> void:
	# Boarded windows: where, then which way the wall runs.
	for window: Array in [[14.5, 13.0, 0.0], [22.0, 2.75, 0.0], [25.5, 23.25, 0.0], [28.0, 18.0, 90.0], [22.0, 13.0, 0.0], [14.0, 23.25, 0.0]]:
		var turn := Basis(Vector3.UP, deg_to_rad(window[2]))
		var at := Vector3(window[0], 1.85, window[1])
		kit.box(at, Vector3(1.3, 0.8, THICK + 0.05), Color("2a3238"), &"", window[2], 0.015)
		for y: float in [-0.43, 0.43]:
			kit.box(at + Vector3.UP * y, Vector3(1.46, 0.09, THICK + 0.11), Props.DARK_WOOD, &"", window[2], 0.015)
		for x: float in [-0.68, 0.0, 0.68]:
			kit.box(at + turn * Vector3(x, 0, 0), Vector3(0.08, 0.82, THICK + 0.09), Props.DARK_WOOD, &"", window[2], 0.015)
	for pipe: Array in [[19.0, 2.9, 2.55, 9.0, 0.0], [10.12, 9.2, 2.6, 9.0, 0.0]]:
		var along := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(pipe[0] + 0.22, pipe[2], pipe[1] + pipe[3] * 0.5))
		kit.cylinder(along, 0.07, pipe[3], Props.RUST, &"", 8, MapMaterials.Kind.METAL)
		for i in 4:
			kit.box(along.origin + Vector3(-0.06, 0, -3.6 + i * 2.4), Vector3(0.2, 0.18, 0.08), Props.STEEL, &"", 0.0, 0.01)
	# Big stencilled numbers on the wall you face as you come into each room.
	kit.hang("room1", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(18.875, 1.9, 9.6)), 0.7)
	kit.hang("room2", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(27.875, 2.5, 5.4)), 0.6)
	kit.hang("room3", Transform3D(Basis(Vector3.UP, PI), Vector3(21.6, 1.9, 23.125)), 0.7)
	kit.hang("room4", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(10.125, 2.55, 15.0)), 0.6)


static func _marks(kit: MapKit) -> void:
	var down := Basis(Vector3.RIGHT, -PI * 0.5)
	# The start pad, raised a little and ringed.
	kit.box(Vector3(PAD.x, 0.03, PAD.z), Vector3(1.3, 0.04, 1.3), Props.ORANGE, &"metal", 0.0, 0.012)
	kit.box(Vector3(PAD.x, 0.043, PAD.z), Vector3(1.0, 0.02, 1.0), Color("2b3238"), &"", 0.0, 0.0)
	kit.hang("start", Transform3D(Basis(Vector3.UP, -PI * 0.5) * down, Vector3(PAD.x, 0.052, PAD.z)), 0.26)
	# Sign over the way in, seen from the firing line side.
	var facing := Basis(Vector3.UP, -PI * 0.5)
	kit.board("yard", Transform3D(facing, Vector3(9.84, 2.72, 7.7)), 0.52, Color("3b332a"), &"", 0.05)
	for z: float in [10.4, 16.5]:
		# Blackboards in timber frames for the times, chalked by the yard run.
		for x: float in [9.87, 10.13]:
			kit.box(Vector3(x, 1.9, z), Vector3(0.02, 0.9, 1.5), Color("24282b"), &"", 0.0, 0.0)
			kit.box(Vector3(x, 2.37, z), Vector3(0.04, 0.05, 1.58), Props.DARK_WOOD, &"", 0.0, 0.0)
			kit.box(Vector3(x, 1.43, z), Vector3(0.06, 0.05, 1.58), Props.DARK_WOOD, &"", 0.0, 0.0)
	# Arrows on the floor show the way round.
	for arrow: Array in [[16.0, 7.0, -90.0], [21.5, 6.0, -90.0], [25.1, 11.0, 180.0], [23.5, 20.5, 90.0], [16.0, 19.6, 90.0]]:
		var turn := Basis(Vector3.UP, deg_to_rad(arrow[2]))
		var at := Vector3(arrow[0], FLOOR + 0.006, arrow[1])
		kit.paint(Transform3D(turn, at), Vector2(0.14, 0.8), Props.WHITE)
		for side: float in [-1.0, 1.0]:
			kit.paint(Transform3D(turn * Basis(Vector3.UP, side * -0.7), at + turn * Vector3(side * 0.13, 0.001, -0.28)), Vector2(0.12, 0.42), Props.WHITE)
