class_name DrydockWater
extends Object
## Rain water left standing where it would be: round the drains, along the crane rails and on the
## floor of the dock. The shared puddle mirrors the yard and the gun in it.

## Where (ground height included), how far across each way, and how it lies (degrees).
const POOLS := [
	[-26.0, 0.0, -14.0, 3.2, 1.9, 12.0], [-13.2, 0.0, -14.6, 2.2, 1.5, -20.0], [0.6, 0.0, -14.0, 3.6, 2.2, 6.0],
	[13.0, 0.0, -14.4, 2.6, 1.6, 34.0], [25.6, 0.0, -13.6, 2.4, 1.8, -10.0],
	[-18.0, 0.0, -19.5, 5.0, 0.9, 1.0], [3.5, 0.0, -11.3, 4.4, 0.8, -1.0], [18.5, 0.0, -19.4, 3.8, 1.0, 2.0],
	[-25.6, 0.0, 8.6, 2.6, 2.0, 40.0], [-13.0, 0.0, 8.4, 2.8, 1.7, -8.0], [0.2, 0.0, 8.1, 2.4, 1.6, 15.0],
	[13.4, 0.0, 8.5, 2.2, 1.4, -30.0], [25.8, 0.0, 7.8, 3.0, 1.9, 8.0], [-24.0, 0.0, -1.6, 2.0, 3.0, 5.0],
	[-11.8, -1.6, -5.4, 4.6, 2.2, 4.0], [-2.0, -1.6, 4.4, 5.2, 1.8, -5.0], [8.6, -1.6, -5.8, 3.8, 2.0, 18.0],
	[13.6, -1.6, 1.4, 2.4, 3.4, -6.0], [-13.6, -1.6, 2.2, 2.2, 2.8, 22.0],
]


static func build(map: Drydock) -> void:
	var water := Puddles.new()
	map.add_child(water)
	for pool: Array in POOLS:
		water.puddle(Vector3(pool[0], pool[1], pool[2]), Vector2(pool[3], pool[4]), pool[5])
	water.finish()
	water.weather(0.0, 0.45, Vector3(0.5, 0.0, -0.2))
