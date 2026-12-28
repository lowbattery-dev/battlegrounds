class_name SwitchyardYard
extends Object
## What stands about in the yard: cover in the lanes, the water tower in the west, the engine shed
## in the north east, the pump house by the tank wagons.

## Plain stacks for now: x, z, long, deep, tall.
const STACKS := [
	# The ends: what hides the starts from each other.
	[-23.8, -19.7, 0.8, 1.7, 1.9], [-23.6, -9.3, 1.2, 1.6, 2.2], [-24.0, 7.2, 1.0, 2.8, 2.2], [-23.6, 13.4, 1.4, 3.2, 2.4],
	[24.2, -8.6, 1.2, 1.8, 2.2], [23.6, -1.8, 1.2, 2.8, 2.2], [24.0, 6.8, 1.0, 2.8, 2.2], [24.6, 14.6, 1.4, 3.0, 2.2],
	# The lanes.
	[-4.6, -12.2, 2.6, 1.1, 2.0], [-10.5, -9.6, 1.6, 1.0, 1.1], [3.0, -9.6, 1.2, 1.4, 2.0], [9.0, -13.4, 1.0, 1.6, 1.1],
	[-19.5, -3.6, 1.2, 2.6, 1.9], [15.5, -2.4, 1.2, 2.4, 2.0], [-9.5, -1.4, 1.2, 1.2, 1.1],
	[-4.5, 7.6, 1.1, 2.6, 2.1], [6.5, 5.6, 2.4, 1.0, 1.1], [14.0, 7.8, 1.4, 1.6, 2.0], [-17.0, 8.6, 2.4, 1.0, 1.1],
]


static func build(_map: Switchyard, kit: SiteKit) -> void:
	for stack: Array in STACKS:
		kit.box(Vector3(stack[0], stack[4] * 0.5, stack[1]), Vector3(stack[2], stack[4], stack[3]), Color("665849"), &"wood")
	# Water tower: a brick base and the tank on it.
	kit.box(Vector3(-23.0, 1.9, -11.4), Vector3(3.0, 3.8, 3.0), Color("8a5a48"), &"concrete")
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(-23.0, 5.0, -11.4)), 2.1, 2.4, Color("4b5344"), &"metal", 16)
	# The engine shed.
	for wall: Array in [[24.5, -20.6, 30.0, -20.6], [30.0, -20.6, 30.0, -13.2], [24.5, -13.2, 30.0, -13.2]]:
		kit.wall(Vector3(wall[0], 0, wall[1]), Vector3(wall[2], 0, wall[3]), 5.2, 0.35, [], Color("8a5a48"))
	kit.block(Vector3(24.2, 5.2, -21.0), Vector3(30.4, 5.45, -12.9), Color("5f666b"), &"metal")
	# The pump house by the tank wagons.
	kit.box(Vector3(20.6, 1.4, -11.4), Vector3(3.0, 2.8, 2.2), Color("93968e"), &"concrete")
	# The gate lodge at the west end.
	kit.box(Vector3(-24.6, 1.5, -0.6), Vector3(2.4, 3.0, 3.8), Color("8a5a48"), &"concrete")
