extends RefCounted
## Parts that many guns share, and the few names every build script uses. See docs/GUNS.md.
## Files starting with "_" are not guns and are not baked.

const Kit := preload("res://weapons/viewmodel/mesh_kit.gd")


static func profile(points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(0, points.size(), 2):
		result.append(Vector2(points[i], points[i + 1]))
	return result


## A trigger whose top is at "at". The default suits the usual trigger_pivot.
static func trigger(at: Vector3 = Vector3(0.0, -0.004, -0.016)) -> Kit:
	var k := Kit.new(14)
	k.place = Transform3D(Basis.IDENTITY, at - Vector3(0.0, -0.004, -0.016))
	k.metal(Kit.STEEL)
	k.extrude(profile([-0.022, -0.002, -0.014, -0.002, -0.0165, -0.014, -0.0155, -0.024, -0.009, -0.033,
		-0.0135, -0.0345, -0.0215, -0.024, -0.0235, -0.012]), 0.0, 0.0038, 0.0014)
	return k


## A rounded guard under the usual trigger, added to "k".
static func trigger_guard(k: Kit, colour: Color = Kit.BLACK) -> void:
	k.metal(colour)
	k.extrude(profile([-0.058, -0.012, -0.052, -0.038, -0.044, -0.0435, 0.008, -0.0435, 0.017, -0.036,
		0.012, -0.033, 0.005, -0.0395, -0.043, -0.0395, -0.049, -0.0345, -0.053, -0.012]), 0.0, 0.0055, 0.0012)


## An upright pistol grip where the right hand expects one, added to "k".
static func pistol_grip(k: Kit, colour: Color = Kit.TAN, half: float = 0.0158) -> void:
	k.polymer(colour)
	k.extrude(profile([0.004, -0.004, 0.015, -0.04, 0.02, -0.05, 0.021, -0.062, 0.037, -0.109,
		0.079, -0.103, 0.066, -0.05, 0.06, -0.016, 0.07, -0.004]), 0.0, half, 0.0052)
	k.polymer(colour.darkened(0.18))
	for side: float in [-1.0, 1.0]:
		for i in 5:
			k.box(Vector3(side * half, -0.038 - i * 0.012, 0.038 + i * 0.0042), Vector3(0.0016, 0.0042, 0.026), 0.0005, Basis(Vector3.RIGHT, -0.3))


## A front post with protective ears. Its flat top is exactly at "top". base is where it stands.
static func front_post(k: Kit, top: float, z: float, base: float, ears: bool = true) -> void:
	k.metal()
	k.loft([
		PackedVector3Array([Vector3(-0.008, base, z - 0.012), Vector3(0.008, base, z - 0.012), Vector3(0.008, base, z + 0.01), Vector3(-0.008, base, z + 0.01)]),
		PackedVector3Array([Vector3(-0.0052, top - 0.02, z - 0.006), Vector3(0.0052, top - 0.02, z - 0.006), Vector3(0.0052, top - 0.02, z + 0.006), Vector3(-0.0052, top - 0.02, z + 0.006)]),
	])
	k.metal(Kit.STEEL)
	k.edge_light = 1.0
	k.box(Vector3(0.0, top - 0.01, z), Vector3(0.0028, 0.02, 0.0028), 0.0002)
	k.edge_light = 1.35
	if ears:
		k.metal()
		for side: float in [-1.0, 1.0]:
			k.box(Vector3(side * 0.0108, top - 0.0125, z), Vector3(0.0034, 0.02, 0.008), 0.0011, Basis(Vector3.BACK, side * -0.16))


## A thin peep ring centred on the sight line. Set the model's peep to 0.0079.
static func peep_ring(k: Kit, top: float, z: float, base: float) -> void:
	k.metal()
	k.box(Vector3(0.0, (base + top - 0.009) * 0.5, z), Vector3(0.006, maxf(top - 0.009 - base, 0.003), 0.006), 0.0012)
	k.edge_light = 1.0
	k.hoop(Vector3(0.0, top, z), 0.0093, 0.0079, 0.0032, 20)
	k.edge_light = 1.35


## An open notch: two shoulders either side of a gap, their tops on the sight line.
static func notch(k: Kit, top: float, z: float, gap: float = 0.007, width: float = 0.026) -> void:
	k.metal()
	k.edge_light = 1.0
	var side_width := (width - gap) * 0.5
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(side * (gap + side_width) * 0.5, top - 0.005, z), Vector3(side_width, 0.01, 0.008), 0.0006)
	k.box(Vector3(0.0, top - 0.0125, z), Vector3(width, 0.005, 0.008), 0.0008)
	k.edge_light = 1.35


## A loose cartridge for the "round" part, at the origin, nose towards -z.
static func cartridge(length: float = 0.056, radius: float = 0.0056) -> Kit:
	var k := Kit.new(51)
	k.paint(Kit.BRASS, 0.8, 0.35)
	k.lathe(Vector3(0, 0, length * 0.5), Vector3(0, 0, -length * 0.5), PackedVector2Array([Vector2(0.0, radius),
		Vector2(length * 0.04, radius), Vector2(length * 0.07, radius * 0.82), Vector2(length * 0.11, radius),
		Vector2(length * 0.66, radius * 0.95), Vector2(length * 0.72, radius * 0.7)]), 8)
	k.paint(Kit.COPPER, 0.8, 0.35)
	k.rod(Vector3(0, 0, -length * 0.21), Vector3(0, 0, -length * 0.5), radius * 0.68, 8, radius * 0.15)
	return k


## A loose shotgun shell for the "round" part, at the origin, nose towards -z.
static func shell(length: float = 0.062, radius: float = 0.0102) -> Kit:
	var k := Kit.new(52)
	k.paint(Kit.BRASS, 0.8, 0.35)
	k.rod(Vector3(0, 0, length * 0.5), Vector3(0, 0, length * 0.24), radius * 1.04, 10)
	k.paint(Kit.RED, 0.0, 0.55)
	k.rod(Vector3(0, 0, length * 0.25), Vector3(0, 0, -length * 0.45), radius, 10)
	k.paint(Kit.RED.darkened(0.3), 0.0, 0.6)
	k.rod(Vector3(0, 0, -length * 0.44), Vector3(0, 0, -length * 0.5), radius, 10, radius * 0.6)
	return k
