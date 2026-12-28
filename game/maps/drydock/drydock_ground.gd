class_name DrydockGround
extends Object
## The ground: the yard slabs round the pit, the dry dock itself with its stairs and gangways,
## the quay edge and the walls that keep people in the yard.

const Props := preload("res://maps/common/map_props.gd")
const PIT_FLOOR := -1.6
const CONCRETE := Color("8a8983")
const DOCK := Color("5f666b")
const COPING := Color("93968e")


static func build(map: Drydock, kit: DrydockKit) -> void:
	_slabs(kit)
	_pit(map, kit)
	_gangways(kit)
	_edges(kit)
	_drains_and_marks(kit.fine)
	_wear_and_repairs(kit.fine)
	_site_letters(kit)


static func _slab(kit: DrydockKit, x0: float, x1: float, z0: float, z1: float, top: float, bottom: float, color: Color) -> void:
	kit.box(Vector3((x0 + x1) * 0.5, (top + bottom) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, top - bottom, z1 - z0),
			color, &"concrete", 0.0, 0.0)


static func _slabs(kit: DrydockKit) -> void:
	_slab(kit, -31.0, 31.0, -22.0, -8.0, 0.0, -3.5, CONCRETE)
	_slab(kit, -31.0, 31.0, 6.0, 22.0, 0.0, -3.5, CONCRETE)
	_slab(kit, -31.0, -16.0, -8.0, 6.0, 0.0, -3.5, CONCRETE)
	_slab(kit, 16.0, 31.0, -8.0, 6.0, 0.0, -3.5, CONCRETE)
	_slab(kit, -16.0, 16.0, -8.0, 6.0, PIT_FLOOR, -3.5, DOCK)


## The dock: stone coping round the lip, stairs at the four corners and in the middle of each side.
static func _pit(map: Drydock, kit: DrydockKit) -> void:
	for z: float in [-8.12, 6.12]:
		kit.box(Vector3(0, -0.04, z), Vector3(32.4, 0.14, 0.3), COPING, &"", 0.0, 0.02)
	for x: float in [-16.12, 16.12]:
		kit.box(Vector3(x, -0.04, -1.0), Vector3(0.3, 0.14, 14.0), COPING, &"", 0.0, 0.02)
	# A stone ledge half way down, as dry docks have.
	for z: float in [-7.93, 5.93]:
		kit.box(Vector3(0, -0.8, z), Vector3(31.9, 0.12, 0.14), COPING, &"", 0.0, 0.0)
	for side: float in [-1.0, 1.0]:
		for z: float in [-7.3, 5.3]:
			_stone_stairs(kit, Vector3(side * 13.9, PIT_FLOOR, z), -90.0 * side, 1.4)
	_stone_stairs(kit, Vector3(0, PIT_FLOOR, -5.9), 0.0, 2.2)
	_stone_stairs(kit, Vector3(0, PIT_FLOOR, 3.9), 180.0, 2.2)
	# Climbs up the dock wall, for bots (people can mantle the wall anywhere).
	for x: float in [-8.0, 8.0]:
		map.climbs.append([Vector3(x, PIT_FLOOR + 0.05, -7.4), Vector3(x, 0.05, -8.6)])
		map.climbs.append([Vector3(x, PIT_FLOOR + 0.05, 5.4), Vector3(x, 0.05, 6.6)])
	# Old timber shores lying against the walls.
	for x: float in [-9.5, -4.5, 7.5]:
		kit.box(Vector3(x, PIT_FLOOR + 0.1, -7.6), Vector3(2.6, 0.2, 0.24), Color("6f573d"), &"wood", 2.0, 0.03)


## Cast concrete steps, solid to the floor, each with a worn steel nosing.
static func _stone_stairs(kit: DrydockKit, foot: Vector3, yaw: float, width: float) -> void:
	var was := kit.surf
	kit.surf = MapSurf.CONCRETE
	Props.stairs(kit, foot, yaw, width, 6, 1.6 / 6.0, 0.35, COPING.darkened(0.12), &"concrete")
	kit.surf = was
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	for i in 6:
		var edge := foot + turn * Vector3(0.0, (i + 1) * 1.6 / 6.0 + 0.004, -i * 0.35 - 0.03)
		kit.box(edge, Vector3(width, 0.012, 0.06), Color("6d6a62"), &"", yaw, 0.0, MapMaterials.Kind.METAL)


## Two plank bridges across the dock, a step up from the quay so the dock floor passes under them.
static func _gangways(kit: DrydockKit) -> void:
	for x: float in [-12.2, 12.2]:
		kit.box(Vector3(x, 0.35, -1.0), Vector3(1.4, 0.1, 14.6), Color("6f573d"), &"wood", 0.0, 0.02)
		for i in 24:
			kit.box(Vector3(x, 0.405, -8.0 + i * 0.6), Vector3(1.42, 0.012, 0.05), Color("24282b"), &"", 0.0, 0.0)
		for side: float in [-0.68, 0.68]:
			var rail := Vector3(x + side, 0.0, -1.0)
			kit.box(rail + Vector3.UP * 1.35, Vector3(0.05, 0.05, 13.6), Color("d9782d"), &"", 0.0, 0.0, MapMaterials.Kind.METAL)
			for k in 8:
				kit.box(Vector3(x + side, 0.88, -7.6 + k * 1.95), Vector3(0.05, 0.95, 0.05), Color("4a5258"), &"", 0.0, 0.0, MapMaterials.Kind.METAL)
			kit.collide_people(Transform3D(Basis.IDENTITY, rail + Vector3.UP * 0.9), Vector3(0.06, 1.0, 13.6))


static func _edges(kit: DrydockKit) -> void:
	# The quay edge: a kerb, bollards and a chain barrier over the water.
	kit.box(Vector3(0, 0.09, -21.85), Vector3(62.0, 0.18, 0.3), COPING, &"concrete", 0.0, 0.03)
	for i in 11:
		var at := Vector3(-28.0 + i * 5.6, 0, -21.4)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.24), 0.17, 0.48, Color("24282b"), &"metal", 10, MapMaterials.Kind.METAL, 0.13)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.52), 0.21, 0.09, Color("24282b"), &"", 10, MapMaterials.Kind.METAL)
		if i < 10:
			Props.cable(kit, at + Vector3(0, 0.42, -0.3), at + Vector3(5.6, 0.42, -0.3), 0.18, 0.02)
	kit.fence_off(Vector3(0, 4.0, -22.15), Vector3(62.6, 12.0, 0.3))
	# East, west and south are fenced or walled.
	for side: float in [-31.0, 31.0]:
		Props.fence(kit, Vector3(side, 0, -22.0), Vector3(side, 0, 22.0), 2.4)
		kit.fence_off(Vector3(side + signf(side) * 0.15, 4.0, 0), Vector3(0.3, 12.0, 44.6))
	kit.wall(Vector3(-31, 0, 21.4), Vector3(31, 0, 21.4), 2.8, 0.25, [], Color("93968e"))
	kit.fence_off(Vector3(0, 6.8, 21.4), Vector3(62.6, 8.0, 0.3))


static func _drains_and_marks(kit: DrydockKit) -> void:
	var grate := Color("2b3238")
	for x: float in [-26.0, -13.0, 0.0, 13.0, 26.0]:
		for z: float in [-14.2, 8.4]:
			kit.box(Vector3(x, 0.008, z), Vector3(0.7, 0.016, 0.4), grate, &"", 0.0, 0.0, MapMaterials.Kind.METAL)
			for k in 5:
				kit.box(Vector3(x - 0.24 + k * 0.12, 0.02, z), Vector3(0.035, 0.008, 0.34), Color("4a5258"), &"", 0.0, 0.0, MapMaterials.Kind.METAL)
	# Worn yellow edge lines along the dock lip.
	var yellow := Color("b8902f")
	for z: float in [-8.55, 6.55]:
		kit.paint(Transform3D(Basis.IDENTITY, Vector3(0, 0.006, z)), Vector2(31.0, 0.12), yellow)
	# Lane lines on the quay and hatched stands.
	for x: float in [-24.0, -16.0, -8.0, 8.0, 16.0, 24.0]:
		kit.paint(Transform3D(Basis.IDENTITY, Vector3(x, 0.007, -16.0)), Vector2(3.0, 0.09), Color("cfccc0"))
	for stand: Array in [[-17.0, -20.4, "04"], [6.0, -20.6, "05"], [-19.0, 8.4, "11"], [19.0, 8.4, "12"]]:
		var flat := Basis(Vector3.RIGHT, -PI * 0.5)
		kit.text(Transform3D(flat, Vector3(stand[0], 0.012, stand[1])), stand[2], 0.9, Color("cfccc0"), 0.14)
	var warn := Basis(Vector3.RIGHT, -PI * 0.5)
	kit.text(Transform3D(warn, Vector3(-8.0, 0.012, -9.0)), "DANGER DOCK EDGE", 0.42, yellow, 0.15)
	kit.text(Transform3D(warn * Basis(Vector3.FORWARD, PI), Vector3(8.0, 0.012, 7.0)), "DANGER DOCK EDGE", 0.42, yellow, 0.15)
	# Tyre marks where the yard truck turns.
	for i in 14:
		var t := i / 13.0
		var at := Vector3(lerpf(-29.0, -19.0, t), 0.005, -12.0 - sin(t * PI) * 5.0)
		for off: float in [-0.7, 0.7]:
			kit.paint(Transform3D(Basis(Vector3.UP, cos(t * PI) * 1.0), at + Vector3(0, 0, off)), Vector2(0.95, 0.2), Color("26282a"))


## Iron covers over the drains, and the crane rails let into the concrete.
static func _wear_and_repairs(kit: DrydockKit) -> void:
	var was := kit.surf
	kit.surf = MapSurf.STEEL
	for cover: Array in [[-23.5, -13.4], [-10.8, -16.0], [3.4, -10.6], [17.6, -17.4], [-16.8, 7.6], [9.8, 7.3], [25.6, 3.4], [-24.6, -2.2], [-12.3, 9.35]]:
		var at := Vector3(cover[0], 0.0, cover[1])
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.004), 0.37, 0.01, Color("35322e"), &"", 14, MapMaterials.Kind.METAL)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.008), 0.31, 0.01, Color("4a423a"), &"", 14, MapMaterials.Kind.METAL)
		for k in 5:
			kit.box(at + Vector3(0, 0.016, -0.2 + k * 0.1), Vector3(0.46 - absf(k - 2) * 0.07, 0.006, 0.022), Color("2a2825"), &"", 0.0, 0.0)
	# The crane rails: the foot of each rusty, in a strip of darker concrete poured round it.
	kit.surf = MapSurf.SMOOTH
	for z: float in [-19.6, -11.2]:
		for off: float in [-0.215, 0.215]:
			kit.paint(Transform3D(Basis.IDENTITY, Vector3(0, 0.0048, z + off)), Vector2(44.0, 0.11), Color("4a3a2e"))
		kit.paint(Transform3D(Basis.IDENTITY, Vector3(0, 0.0042, z)), Vector2(44.0, 0.66), Color("66635c"))
	kit.surf = was


## The two bomb sites wear their letters, brushed on long ago: on the ground and on a wall by each.
static func _site_letters(kit: DrydockKit) -> void:
	var was := kit.surf
	kit.surf = MapSurf.SMOOTH
	var paint := Color("c2ab62")
	var flat := Basis(Vector3.RIGHT, -PI * 0.5)
	# Read by someone coming from the west.
	_letter(kit, Transform3D(Basis(Vector3.UP, -PI * 0.5) * flat, Vector3(15.2, 0.009, -15.6)), "A", 2.0, paint)
	_letter(kit, Transform3D(Basis(Vector3.UP, -PI * 0.5) * flat, Vector3(15.0, 0.009, 14.0)), "B", 2.0, paint)
	# On the container that backs site A, and on the front of the tool store.
	_letter(kit, Transform3D(Basis.IDENTITY, Vector3(16.0, 1.45, -18.755)), "A", 1.25, paint)
	_letter(kit, Transform3D(Basis(Vector3.UP, PI), Vector3(16.6, 1.75, 9.79)), "B", 1.25, paint)
	kit.surf = was


## One letter in broad brush strokes, standing on the plane of xf and centred on it.
static func _letter(kit: DrydockKit, xf: Transform3D, letter: String, high: float, color: Color) -> void:
	var strokes: Array = [[0.0, 0.0, 0.36, 1.0], [0.72, 0.0, 0.36, 1.0], [0.14, 0.34, 0.58, 0.34]]
	if letter == "B":
		strokes = [[0.04, 0.0, 0.04, 1.0], [0.0, 1.0, 0.47, 1.0], [0.47, 1.0, 0.62, 0.86], [0.62, 0.86, 0.62, 0.66], [0.62, 0.66, 0.47, 0.53],
				[0.0, 0.53, 0.5, 0.53], [0.47, 0.53, 0.68, 0.38], [0.68, 0.38, 0.68, 0.15], [0.68, 0.15, 0.5, 0.0], [0.0, 0.0, 0.5, 0.0]]
	# paint() lays in its own x and z, so this tips it up into the plane of the letter.
	var lay := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP)
	for i in strokes.size():
		var s: Array = strokes[i]
		var a := Vector3((float(s[0]) - 0.36) * high, (float(s[1]) - 0.5) * high, 0.0)
		var b := Vector3((float(s[2]) - 0.36) * high, (float(s[3]) - 0.5) * high, 0.0)
		var run := b - a
		var turn := Basis(Vector3.BACK, atan2(run.y, run.x))
		# A hair apart where strokes cross.
		kit.paint(Transform3D(xf.basis * turn * lay, xf * ((a + b) * 0.5) + xf.basis.z * 0.0004 * (i % 3)),
				Vector2(run.length() + high * 0.07, high * 0.13), color)
