extends RefCounted
## The Robin, our own full-size service pistol: a long flat slide, an outside hammer and a single
## stack magazine. GRIP feed, slide racked from over the top.

const Kit := preload("res://weapons/viewmodel/mesh_kit.gd")
const Common := preload("res://weapons/models/build/_common.gd")

const SIGHT := 0.066
const BORE := 0.035
const REAR_Z := 0.056
const FRONT_Z := -0.128


static func build() -> GunModel:
	var m := GunModel.new()
	m.parts[&"body"] = _frame().mesh()
	m.parts[&"bolt"] = _slide().mesh()
	m.parts[&"magazine"] = _magazine().mesh()
	m.parts[&"trigger"] = Common.trigger().mesh()
	m.parts[&"hammer"] = _hammer().mesh()
	m.sight_height = SIGHT
	m.rear_sight_z = REAR_Z
	m.front_sight_z = FRONT_Z
	m.eye_relief = 0.33
	m.muzzle = Vector3(0.0, BORE, -0.145)
	m.port = Vector3(0.013, 0.044, -0.022)
	m.flash = 0.6
	m.brass = 1
	m.hold = GunModel.Hold.PISTOL
	m.feed = GunModel.Feed.GRIP
	m.chamber = GunModel.Chamber.SLIDE
	m.load_point = Vector3(0.0, -0.113, 0.058)
	m.load_way = Vector3(0.0, -1.0, 0.37).normalized()
	m.handle = Vector3(0.0, 0.056, 0.036)
	m.handle_pull = Vector3(0.0, 0.0, 0.044)
	m.bolt_travel = 0.036
	m.hinges = {&"hammer": Vector3(0.0, 0.026, 0.07)}
	return m


static func _p(points: Array) -> PackedVector2Array:
	return Common.profile(points)


static func _frame() -> Kit:
	var k := Kit.new(101)
	# Dust cover and rails under the slide, running back into the tang.
	k.metal(Kit.GREY)
	k.extrude(_p([-0.128, 0.022, -0.128, 0.006, -0.064, 0.004, -0.058, -0.006, 0.058, -0.006, 0.07, 0.008,
		0.092, 0.014, 0.09, 0.022]), 0.0, 0.0112, 0.0022)
	# Grip frame, then slab-sided wooden panels with their screws.
	k.metal(Kit.BLACK)
	k.extrude(_p([0.002, -0.004, 0.015, -0.04, 0.019, -0.062, 0.035, -0.108, 0.082, -0.103, 0.07, -0.062,
		0.064, -0.028, 0.076, 0.006, 0.066, -0.002]), 0.0, 0.0122, 0.004)
	for side: float in [-1.0, 1.0]:
		k.wood(Kit.WOOD, Kit.WOOD_LIGHT, 0.011)
		k.extrude(_p([0.015, -0.014, 0.026, -0.05, 0.043, -0.099, 0.071, -0.095, 0.06, -0.056, 0.053, -0.014]), side * 0.0126, 0.0022, 0.0014)
		k.metal(Kit.BRIGHT)
		for spot: Vector2 in [Vector2(0.036, -0.029), Vector2(0.056, -0.082)]:
			k.rod(Vector3(side * 0.0142, spot.y, spot.x), Vector3(side * 0.0158, spot.y, spot.x), 0.0036, 8)
	# Front strap serrations.
	k.metal(Kit.GREY)
	for i in 5:
		k.box(Vector3(0.0, -0.05 - i * 0.01, 0.0165 + i * 0.0036), Vector3(0.016, 0.0022, 0.003), 0.0005, Basis(Vector3.RIGHT, -0.35))
	Common.trigger_guard(k)
	# Barrel mouth, bushing and the plug under it.
	k.metal(Kit.BRIGHT)
	k.pipe(Vector3(0.0, BORE, -0.128), Vector3(0.0, BORE, -0.143), 0.0082, 0.0055, 12)
	k.paint(Kit.DARK, 0.0, 1.0)
	k.rod(Vector3(0.0, BORE, -0.13), Vector3(0.0, BORE, -0.133), 0.0055, 10)
	k.metal(Kit.GREY)
	k.rod(Vector3(0.0, 0.015, -0.127), Vector3(0.0, 0.015, -0.138), 0.0062, 10)
	# Slide stop, safety and magazine catch on the side the player sees.
	k.metal(Kit.STEEL)
	k.box(Vector3(-0.0122, 0.012, -0.008), Vector3(0.0035, 0.008, 0.036), 0.0012)
	k.rod(Vector3(-0.0118, 0.012, -0.022), Vector3(-0.0148, 0.012, -0.022), 0.0038, 8)
	k.box(Vector3(-0.0124, 0.014, 0.058), Vector3(0.004, 0.007, 0.022), 0.0015, Basis(Vector3.RIGHT, -0.25))
	k.rod(Vector3(-0.0115, -0.01, 0.014), Vector3(-0.0152, -0.01, 0.014), 0.0045, 10)
	# The maker's mark: a small breast patch.
	k.paint(Kit.ORANGE, 0.2, 0.5)
	k.tri(Vector3(-0.0113, 0.017, -0.098), Vector3(-0.0113, 0.008, -0.092), Vector3(-0.0113, 0.008, -0.104), Vector3.LEFT)
	return k


static func _slide() -> Kit:
	var k := Kit.new(102)
	k.metal(Kit.BLACK)
	k.extrude(_p([-0.14, 0.024, -0.138, 0.049, -0.132, 0.052, 0.064, 0.052, 0.07, 0.046, 0.07, 0.022, -0.136, 0.022]), 0.0, 0.0124, 0.0036)
	# A flat rib along the top.
	k.metal(Kit.GREY)
	k.box(Vector3(0.0, 0.0524, -0.035), Vector3(0.008, 0.0012, 0.17), 0.0003)
	# Rear serrations, where the hand takes hold.
	k.paint(Kit.DARK, 0.4, 0.6)
	for i in 7:
		for side: float in [-1.0, 1.0]:
			k.box(Vector3(side * 0.01235, 0.037, 0.018 + i * 0.0066), Vector3(0.0008, 0.022, 0.0026), 0.0002, Basis(Vector3.RIGHT, -0.25))
	# Ejection port with the chamber showing bright inside it.
	k.box(Vector3(0.0118, 0.045, -0.024), Vector3(0.0016, 0.013, 0.036), 0.0002)
	k.metal(Kit.BRIGHT)
	k.box(Vector3(0.0121, 0.043, -0.02), Vector3(0.0012, 0.007, 0.024), 0.0002)
	# Sights: a blade in front, a notch behind.
	k.metal(Kit.BLACK)
	k.edge_light = 1.0
	k.box(Vector3(0.0, (0.051 + SIGHT) * 0.5, FRONT_Z), Vector3(0.0032, SIGHT - 0.051, 0.011), 0.0002)
	k.edge_light = 1.35
	Common.notch(k, SIGHT, REAR_Z, 0.0062, 0.021)
	k.paint(Kit.WHITE, 0.0, 0.6)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(side * 0.0068, SIGHT - 0.004, REAR_Z + 0.0042), Vector3(0.0022, 0.0022, 0.0006), 0.0001)
	k.box(Vector3(0.0, SIGHT - 0.0035, FRONT_Z + 0.0058), Vector3(0.002, 0.002, 0.0006), 0.0001)
	return k


static func _magazine() -> Kit:
	var k := Kit.new(103)
	k.metal(Kit.STEEL)
	k.extrude(_p([0.014, -0.004, 0.036, -0.004, 0.072, -0.104, 0.045, -0.107]), 0.0, 0.0082, 0.0022)
	k.metal(Kit.BLACK)
	k.extrude(_p([0.04, -0.105, 0.078, -0.1, 0.08, -0.112, 0.042, -0.117]), 0.0, 0.0128, 0.003)
	k.paint(Kit.BRASS, 0.8, 0.35)
	k.rod(Vector3(0.0, -0.001, 0.034), Vector3(0.0, -0.001, 0.012), 0.0052, 8)
	k.paint(Kit.COPPER, 0.8, 0.35)
	k.rod(Vector3(0.0, -0.001, 0.012), Vector3(0.0, -0.001, 0.002), 0.005, 8, 0.0016)
	return k


static func _hammer() -> Kit:
	var k := Kit.new(104)
	k.metal(Kit.STEEL)
	k.extrude(_p([0.066, 0.022, 0.068, 0.038, 0.074, 0.048, 0.086, 0.052, 0.087, 0.046, 0.078, 0.042, 0.075, 0.024]), 0.0, 0.0038, 0.0012)
	return k
