extends RefCounted
## The Heron, our own bolt-action sniper rifle: a long olive chassis with a thumb-hole stock, a
## heavy barrel, a folded bipod and a big telescope. BOX feed, bolt worked by the right hand.

const Kit := preload("res://weapons/viewmodel/mesh_kit.gd")
const Common := preload("res://weapons/models/build/_common.gd")

const SIGHT := 0.112
const BORE := 0.044
const EYEPIECE_Z := 0.088
const OBJECTIVE_Z := -0.2
const KNOB := Vector3(0.05, 0.026, 0.038)


static func build() -> GunModel:
	var m := GunModel.new()
	m.parts[&"body"] = _body().mesh()
	m.parts[&"magazine"] = _magazine().mesh()
	m.parts[&"bolt"] = _bolt().mesh()
	m.parts[&"trigger"] = Common.trigger().mesh()
	m.sight_height = SIGHT
	m.rear_sight_z = EYEPIECE_Z
	m.front_sight_z = OBJECTIVE_Z
	m.eye_relief = 0.09
	m.muzzle = Vector3(0.0, BORE, -0.73)
	m.port = Vector3(0.022, 0.054, -0.02)
	m.flash = 1.35
	m.hold = GunModel.Hold.GUARD
	m.guard = Vector3(0.029, 0.004, 0.052)
	m.hold_offset = Vector3(0.0, 0.0, -0.01)
	m.chamber = GunModel.Chamber.BOLT
	m.load_point = Vector3(0.0, -0.086, -0.078)
	m.handle = KNOB
	m.handle_pull = Vector3(0.0, 0.0, 0.062)
	m.bolt_lift = 55.0
	m.locks_open = false
	return m


static func _p(points: Array) -> PackedVector2Array:
	return Common.profile(points)


static func _body() -> Kit:
	var k := Kit.new(121)
	# Fore-end and chassis, one long olive moulding in two halves.
	k.polymer(Kit.OLIVE)
	k.extrude(_p([-0.39, 0.048, -0.39, 0.016, -0.36, 0.004, -0.128, 0.004, -0.118, -0.026, -0.056, -0.028,
		-0.046, -0.006, 0.04, -0.006, 0.086, 0.004, 0.086, 0.03, -0.12, 0.034, -0.13, 0.05]), 0.0, 0.0285, 0.009)
	k.polymer(Kit.OLIVE.darkened(0.28))
	for side: float in [-1.0, 1.0]:
		for i in 6:
			k.box(Vector3(side * 0.0284, 0.028, -0.355 + i * 0.032), Vector3(0.0016, 0.012, 0.022), 0.0006)
		for z: float in [-0.14, 0.02]:
			k.rod(Vector3(side * 0.028, 0.012, z), Vector3(side * 0.0305, 0.012, z), 0.0058, 10)
	# Thumb-hole stock: the grip, the bar below, the comb above and the butt.
	Common.pistol_grip(k, Kit.OLIVE, 0.017)
	Common.trigger_guard(k)
	k.polymer(Kit.OLIVE)
	k.extrude(_p([0.062, 0.03, 0.12, 0.036, 0.16, 0.052, 0.31, 0.052, 0.31, 0.02, 0.16, 0.014, 0.09, 0.006, 0.066, 0.004]), 0.0, 0.019, 0.007)
	k.extrude(_p([0.066, -0.092, 0.084, -0.108, 0.29, -0.066, 0.31, -0.074, 0.31, -0.04, 0.28, -0.038, 0.076, -0.076]), 0.0, 0.014, 0.005)
	k.extrude(_p([0.27, 0.04, 0.33, 0.052, 0.342, 0.046, 0.342, -0.082, 0.322, -0.09, 0.27, -0.056]), 0.0, 0.021, 0.008)
	k.polymer(Kit.OLIVE.lightened(0.08))
	k.box(Vector3(0.0, 0.063, 0.225), Vector3(0.03, 0.018, 0.11), 0.007)
	k.polymer(Kit.RUBBER)
	k.extrude(_p([0.342, 0.05, 0.362, 0.046, 0.362, -0.086, 0.342, -0.086]), 0.0, 0.022, 0.006)
	# Receiver: a plain round action with a flat rail on top.
	k.metal(Kit.BLACK)
	k.rod(Vector3(0.0, BORE, -0.15), Vector3(0.0, BORE, 0.07), 0.0205, 14)
	k.box(Vector3(0.0, 0.064, -0.045), Vector3(0.022, 0.012, 0.21), 0.003)
	k.paint(Kit.DARK, 0.2, 0.8)
	k.box(Vector3(0.0196, 0.053, -0.02), Vector3(0.0022, 0.015, 0.052), 0.0003)
	# A heavy barrel, a little thinner towards the slotted muzzle brake.
	k.metal(Kit.GREY)
	k.rod(Vector3(0.0, BORE, -0.15), Vector3(0.0, BORE, -0.44), 0.0142, 12, 0.012)
	k.rod(Vector3(0.0, BORE, -0.44), Vector3(0.0, BORE, -0.67), 0.012, 12, 0.0105)
	k.metal(Kit.BLACK)
	k.pipe(Vector3(0.0, BORE, -0.665), Vector3(0.0, BORE, -0.73), 0.0155, 0.0075, 12)
	k.paint(Kit.DARK, 0.0, 1.0)
	for i in 3:
		for side: float in [-1.0, 1.0]:
			k.box(Vector3(side * 0.0152, BORE, -0.682 - i * 0.016), Vector3(0.0016, 0.013, 0.007), 0.0003)
	# Bipod, folded forward along the barrel.
	k.metal(Kit.BLACK)
	k.box(Vector3(0.0, 0.012, -0.372), Vector3(0.04, 0.022, 0.034), 0.006)
	for side: float in [-1.0, 1.0]:
		k.rod(Vector3(side * 0.02, 0.012, -0.38), Vector3(side * 0.024, 0.018, -0.56), 0.0052, 8)
		k.spring(Vector3(side * 0.02, 0.012, -0.39), Vector3(side * 0.022, 0.015, -0.46), 0.0064, 0.0014, 9.0)
		k.polymer(Kit.RUBBER)
		k.rod(Vector3(side * 0.024, 0.018, -0.55), Vector3(side * 0.0245, 0.0185, -0.578), 0.008, 8)
		k.metal(Kit.BLACK)
	_scope(k)
	return k


static func _scope(k: Kit) -> void:
	k.metal(Kit.BLACK)
	k.rod(Vector3(0.0, SIGHT, -0.13), Vector3(0.0, SIGHT, 0.035), 0.0155, 14)
	k.lathe(Vector3(0.0, SIGHT, -0.12), Vector3(0.0, SIGHT, OBJECTIVE_Z), PackedVector2Array([Vector2(0.0, 0.0155),
		Vector2(0.03, 0.0255), Vector2(0.08, 0.027)]), 16)
	k.lathe(Vector3(0.0, SIGHT, 0.03), Vector3(0.0, SIGHT, EYEPIECE_Z), PackedVector2Array([Vector2(0.0, 0.0155),
		Vector2(0.018, 0.021), Vector2(0.058, 0.022)]), 16)
	# Rubber rims, knurled rings and the two turrets.
	k.polymer(Kit.RUBBER)
	k.pipe(Vector3(0.0, SIGHT, OBJECTIVE_Z + 0.004), Vector3(0.0, SIGHT, OBJECTIVE_Z - 0.012), 0.0288, 0.023, 18)
	k.pipe(Vector3(0.0, SIGHT, EYEPIECE_Z - 0.004), Vector3(0.0, SIGHT, EYEPIECE_Z + 0.012), 0.0238, 0.018, 18)
	k.metal(Kit.GREY)
	k.knurl(Vector3(0.0, SIGHT, 0.036), Vector3(0.0, SIGHT, 0.052), 0.0188, 18, 2)
	k.rod(Vector3(0.0, SIGHT + 0.012, -0.045), Vector3(0.0, SIGHT + 0.033, -0.045), 0.0105, 12, -1.0, 0.002)
	k.rod(Vector3(0.012, SIGHT, -0.045), Vector3(0.033, SIGHT, -0.045), 0.0105, 12, -1.0, 0.002)
	k.knurl(Vector3(0.0, SIGHT + 0.022, -0.045), Vector3(0.0, SIGHT + 0.032, -0.045), 0.0105, 14, 2)
	k.lens(Vector3(0.0, SIGHT, EYEPIECE_Z + 0.001), 0.0182)
	k.lens(Vector3(0.0, SIGHT, OBJECTIVE_Z - 0.006), 0.0232, Color("5a3a66"))
	# Two mounts down to the rail.
	k.metal(Kit.BLACK)
	for z: float in [-0.095, 0.012]:
		k.hoop(Vector3(0.0, SIGHT, z), 0.0188, 0.015, 0.014, 14)
		k.box(Vector3(0.0, 0.083, z), Vector3(0.018, 0.028, 0.014), 0.002)
	k.paint(Kit.WHITE, 0.0, 0.7)
	k.box(Vector3(-0.016, SIGHT, -0.02), Vector3(0.0006, 0.003, 0.016), 0.0001)


static func _magazine() -> Kit:
	var k := Kit.new(122)
	k.metal(Kit.STEEL)
	k.extrude(_p([-0.114, 0.0, -0.058, 0.0, -0.06, -0.062, -0.116, -0.062]), 0.0, 0.0138, 0.0035)
	k.polymer(Kit.BLACK)
	k.extrude(_p([-0.12, -0.058, -0.054, -0.058, -0.056, -0.072, -0.118, -0.072]), 0.0, 0.0162, 0.0045)
	k.paint(Kit.BRASS, 0.8, 0.35)
	k.rod(Vector3(0.0, 0.002, -0.064), Vector3(0.0, 0.002, -0.105), 0.0058, 8)
	return k


## The bolt body, its bent handle and the round knob, closed.
static func _bolt() -> Kit:
	var k := Kit.new(123)
	k.paint(Kit.BRIGHT, 0.85, 0.28)
	k.rod(Vector3(0.0, BORE, -0.04), Vector3(0.0, BORE, 0.074), 0.0115, 12)
	k.rod(Vector3(0.0, BORE, 0.07), Vector3(0.0, BORE, 0.094), 0.0155, 12, 0.012)
	k.metal(Kit.BLACK)
	k.tube(PackedVector3Array([Vector3(0.008, BORE, KNOB.z), Vector3(0.028, BORE - 0.002, KNOB.z), Vector3(0.042, KNOB.y + 0.006, KNOB.z), KNOB]), 0.0052, 8)
	k.lathe(KNOB + Vector3(-0.004, 0.008, 0.0), KNOB + Vector3(0.008, -0.014, 0.0), PackedVector2Array([Vector2(0.0, 0.004),
		Vector2(0.006, 0.0105), Vector2(0.016, 0.0108), Vector2(0.024, 0.005)]), 10)
	return k
