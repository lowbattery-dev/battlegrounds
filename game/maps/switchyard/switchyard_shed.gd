class_name SwitchyardShed
extends Object
## The loading platform along the south and the goods shed behind it: the way through indoors.

## The platform and shed floor.
const HIGH := 1.0
const EDGE := 9.5
const FRONT := 12.3
const BACK := 20.6
const WEST := -14.0
const EAST := 20.0


static func build(_map: Switchyard, kit: SiteKit) -> void:
	var stone := Color("8b9296")
	var brick := Color("8a5a48")
	# The platform, and the shed floor level with it.
	kit.block(Vector3(-18.0, 0.0, EDGE), Vector3(24.0, HIGH, FRONT), stone, &"concrete")
	kit.block(Vector3(WEST, 0.0, FRONT), Vector3(EAST, HIGH, BACK), Color("8a8983"), &"concrete")
	# Ramps at both ends, and steps up from lane C.
	kit.stairs(Vector3(-22.0, 0.0, 10.9), Vector3.RIGHT, HIGH, 4.0, 2.8, stone)
	kit.stairs(Vector3(28.0, 0.0, 10.9), Vector3.LEFT, HIGH, 4.0, 2.8, stone)
	for x: float in [-7.0, 6.0, 17.0]:
		kit.stairs(Vector3(x, 0.0, EDGE - 1.4), Vector3.BACK, HIGH, 1.4, 1.8, stone)
	var doors := [[5.0, 2.6, 0.0, 2.8], [17.0, 2.6, 0.0, 2.8], [29.0, 2.6, 0.0, 2.8]]
	kit.wall(Vector3(WEST, HIGH, FRONT), Vector3(EAST, HIGH, FRONT), 3.8, 0.35, doors, brick)
	kit.wall(Vector3(WEST, HIGH, BACK), Vector3(EAST, HIGH, BACK), 3.8, 0.35, [[6.0, 1.6, 1.2, 2.4], [14.0, 1.6, 1.2, 2.4], [24.0, 1.6, 1.2, 2.4]], brick)
	for x: float in [WEST, EAST]:
		kit.wall(Vector3(x, HIGH, FRONT), Vector3(x, HIGH, BACK), 3.8, 0.35, [[2.6, 1.8, 0.0, 2.5]], brick)
	# Steps down behind the end doors to the ground at both ends.
	kit.stairs(Vector3(WEST - 2.4, 0.0, FRONT + 2.6), Vector3.RIGHT, HIGH, 2.4, 1.8, stone)
	kit.stairs(Vector3(EAST + 2.4, 0.0, FRONT + 2.6), Vector3.LEFT, HIGH, 2.4, 1.8, stone)
	# Roof.
	kit.block(Vector3(WEST - 0.4, HIGH + 3.8, FRONT - 1.0), Vector3(EAST + 0.4, HIGH + 4.0, BACK + 0.4), Color("5f666b"), &"metal")
	# Stores in stacks, so that no one can see from end to end.
	for spot: Array in [[-6.0, 15.0, 2.2, 1.2, 1.9], [-1.0, 18.4, 1.6, 1.6, 1.1], [3.5, 15.6, 1.2, 2.6, 1.9], [9.0, 18.0, 2.4, 1.2, 1.1], [13.5, 14.8, 1.4, 1.4, 1.9]]:
		kit.box(Vector3(spot[0], HIGH + spot[4] * 0.5, spot[1]), Vector3(spot[2], spot[4], spot[3]), Color("8e7b5e"), &"wood")
	# Loads waiting on the platform.
	for spot: Array in [[-1.5, 10.2, 1.4, 1.4, 1.5], [11.0, 11.4, 2.2, 1.2, 1.2]]:
		kit.box(Vector3(spot[0], HIGH + spot[4] * 0.5, spot[1]), Vector3(spot[2], spot[4], spot[3]), Color("8e7b5e"), &"wood")
	# The office in the west end.
	kit.wall(Vector3(WEST + 0.2, HIGH, 16.6), Vector3(WEST + 4.6, HIGH, 16.6), 2.6, 0.12, [[1.4, 1.4, 1.0, 2.0], [3.4, 1.2, 0.0, 2.1]], Color("93968e"), &"wood")
	kit.wall(Vector3(WEST + 4.6, HIGH, 16.6), Vector3(WEST + 4.6, HIGH, BACK), 2.6, 0.12, [[1.8, 1.4, 1.0, 2.0]], Color("93968e"), &"wood")
