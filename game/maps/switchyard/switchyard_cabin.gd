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
	var brick := Color("8a5a48")
	var wood := Color("8e8a7a")
	var north := MIDDLE.y - HALF.y
	var south := MIDDLE.y + HALF.y
	var west := MIDDLE.x - HALF.x
	var east := MIDDLE.x + HALF.x
	# Ground floor: a door north and south, a window in each end.
	kit.wall(Vector3(west, 0, north), Vector3(east, 0, north), UP, 0.25, [[1.3, 1.7, 0.0, 2.2], [6.6, 1.1, 1.0, 2.0]], brick)
	kit.wall(Vector3(west, 0, south), Vector3(east, 0, south), UP, 0.25, [[1.4, 1.1, 1.0, 2.0], [5.4, 1.7, 0.0, 2.2]], brick)
	for x: float in [west, east]:
		kit.wall(Vector3(x, 0, north), Vector3(x, 0, south), UP, 0.25, [[2.5, 1.1, 1.0, 2.0]], brick)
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
	var openings_long := [[1.2, 1.5, 0.95, 2.15], [3.0, 1.5, 0.95, 2.15], [5.0, 1.5, 0.95, 2.15], [6.8, 1.5, 0.95, 2.15]]
	var openings_end := [[0.9, 1.1, 0.95, 2.15], [3.2, 1.5, 0.0, 2.2]]
	for z: float in [north, south]:
		kit.wall(Vector3(west, UP, z), Vector3(east, UP, z), TOP - UP, 0.14, openings_long.duplicate(true), wood, &"wood")
	kit.wall(Vector3(west, UP, south), Vector3(west, UP, north), TOP - UP, 0.14, openings_end.duplicate(true), wood, &"wood")
	kit.wall(Vector3(east, UP, north), Vector3(east, UP, south), TOP - UP, 0.14, openings_end.duplicate(true), wood, &"wood")
	# Roof.
	kit.block(Vector3(west - 0.45, TOP, north - 0.45), Vector3(east + 0.45, TOP + 0.16, south + 0.45), Color("4a5258"), &"wood")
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


static func _floor(kit: SiteKit, x0: float, z0: float, x1: float, z1: float, color: Color) -> void:
	if x1 - x0 > 0.05 and z1 - z0 > 0.05:
		kit.block(Vector3(x0, UP - 0.16, z0), Vector3(x1, UP, z1), color, &"wood")
