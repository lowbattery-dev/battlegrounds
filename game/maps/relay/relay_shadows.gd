class_name RelayShadows
extends Object
## What throws the low sun's long shadows: a few plain boxes, never seen, in place of everything that
## is drawn. A tenth of the work for the same shade on the snow.

## Middle and size.
const BOXES := [
	# The station's walls and roof.
	[Vector3(-9.8, 3.2, 0.0), Vector3(0.3, 6.3, 10.9)], [Vector3(5.8, 3.2, 0.0), Vector3(0.3, 6.3, 10.9)],
	[Vector3(-2.0, 3.2, -5.3), Vector3(15.6, 6.3, 0.3)], [Vector3(-2.0, 3.2, 5.3), Vector3(15.6, 6.3, 0.3)],
	[Vector3(-2.0, 6.7, 0.0), Vector3(16.4, 0.7, 11.2)],
	# Huts and sheds.
	[Vector3(-29.5, 1.35, -0.2), Vector3(3.4, 2.7, 4.8)], [Vector3(28.5, 1.3, 0.6), Vector3(3.8, 2.6, 4.0)],
	[Vector3(21.6, 1.4, -20.2), Vector3(4.4, 2.8, 3.6)], [Vector3(12.6, 1.4, 2.3), Vector3(5.2, 2.8, 4.6)],
	[Vector3(-21.6, 1.3, 6.3), Vector3(2.0, 2.6, 6.6)], [Vector3(23.7, 1.3, 3.0), Vector3(1.8, 2.6, 4.4)],
	# The slab walls, the tanks and the big stacks.
	[Vector3(-22.6, 1.2, -7.9), Vector3(0.2, 2.4, 6.5)], [Vector3(22.6, 1.2, -8.3), Vector3(0.2, 2.4, 7.7)],
	[Vector3(21.6, 1.5, 6.3), Vector3(4.6, 1.9, 1.9)], [Vector3(21.6, 1.5, 9.4), Vector3(4.6, 1.9, 1.9)],
	[Vector3(-6.4, 1.0, -10.1), Vector3(1.5, 2.0, 2.2)], [Vector3(10.0, 0.95, -17.4), Vector3(1.3, 1.9, 1.6)],
	[Vector3(-18.4, 1.0, -12.0), Vector3(1.4, 2.0, 2.0)], [Vector3(19.0, 1.0, -12.2), Vector3(1.4, 2.0, 2.0)],
	# The snow vehicle.
	[Vector3(1.4, 0.8, -13.4), Vector3(4.4, 1.0, 2.6)], [Vector3(2.1, 1.8, -13.6), Vector3(1.9, 1.1, 2.1)],
]


static func build(kit: SiteKit) -> void:
	for box: Array in BOXES:
		kit.shadow_box(Transform3D(Basis.IDENTITY, box[0]), box[1])
