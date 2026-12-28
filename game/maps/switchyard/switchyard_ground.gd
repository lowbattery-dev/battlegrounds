class_name SwitchyardGround
extends Object
## The ground: the flat floor of the depot, the four tracks, and the walls that keep people in it.

## The middle of each track (z), from north to south.
const TRACKS: Array[float] = [-16.5, -7.2, 3.2]
const HALF := Vector2(30.0, 21.0)


static func build(_map: Switchyard, kit: SiteKit) -> void:
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), Vector3(64.0, 1.0, 46.0), &"dirt")
	_placeholder(kit)
	# Nobody leaves: the fences are higher than they look to anyone jumping from a wagon roof.
	for side: float in [-1.0, 1.0]:
		kit.fence_off(Vector3(side * (HALF.x + 0.25), 5.0, 0.0), Vector3(0.5, 12.0, HALF.y * 2.0 + 1.0))
		kit.fence_off(Vector3(0.0, 5.0, side * (HALF.y + 0.25)), Vector3(HALF.x * 2.0 + 1.0, 12.0, 0.5))


static func _placeholder(kit: SiteKit) -> void:
	kit.paint(Transform3D(Basis.IDENTITY, Vector3(0, 0.002, 0)), Vector2(64.0, 46.0), Color("7d776a"))
	for z: float in TRACKS:
		for rail: float in [-0.75, 0.75]:
			kit.box(Vector3(0, 0.08, z + rail), Vector3(64.0, 0.16, 0.07), Color("4a5258"), &"", 0.0, 0.0, MapKit.Kind.METAL)
		for i in 100:
			kit.box(Vector3(-31.6 + i * 0.64, 0.015, z), Vector3(0.26, 0.06, 2.5), Color("4b3f33"), &"", 0.0, 0.0)
