extends RefCounted
## The Shrike, our own very short submachine gun: a round receiver, a fixed front grip and a
## cocking handle on the top left. BOX feed with a curved magazine.

const Kit := preload("res://weapons/viewmodel/mesh_kit.gd")
const Common := preload("res://weapons/models/build/_common.gd")

const SIGHT := 0.104
const BORE := 0.044
const REAR_Z := 0.044
const FRONT_Z := -0.205
const HANDLE := Vector3(-0.024, 0.07, -0.158)


static func build() -> GunModel:
	var m := GunModel.new()
	m.parts[&"body"] = _body().mesh()
	m.parts[&"magazine"] = _magazine().mesh()
	m.parts[&"bolt"] = _bolt().mesh()
	m.parts[&"handle"] = _handle().mesh()
	m.parts[&"trigger"] = Common.trigger().mesh()
	m.sight_height = SIGHT
	m.rear_sight_z = REAR_Z
	m.front_sight_z = FRONT_Z
	m.eye_relief = 0.23
	m.peep = 0.0079
	m.muzzle = Vector3(0.0, BORE, -0.256)
	m.port = Vector3(0.022, 0.052, -0.052)
	m.flash = 0.8
	m.brass = 1
	m.hold = GunModel.Hold.FOREGRIP
	m.hold_offset = Vector3(0.0, 0.003, 0.045)
	m.load_point = Vector3(0.0, -0.096, -0.076)
	m.load_rock = 14.0
	m.handle = HANDLE
	m.handle_pull = Vector3(0.0, 0.0, 0.062)
	m.bolt_travel = 0.04
	m.locks_open = false
	return m


static func _p(points: Array) -> PackedVector2Array:
	return Common.profile(points)


static func _body() -> Kit:
	var k := Kit.new(111)
	# The receiver: a pressed tube on a squared lower.
	k.metal(Kit.GREY)
	k.rod(Vector3(0.0, 0.052, -0.176), Vector3(0.0, 0.052, 0.072), 0.0235, 12)
	k.metal(Kit.BLACK)
	k.extrude(_p([-0.112, 0.04, -0.112, -0.014, -0.104, -0.022, -0.056, -0.022, -0.05, -0.006, 0.062, -0.006, 0.072, 0.008, 0.072, 0.04]), 0.0, 0.019, 0.003)
	k.box(Vector3(0.0, 0.052, 0.078), Vector3(0.042, 0.05, 0.014), 0.008)
	k.hoop(Vector3(0.0, 0.052, 0.087), 0.011, 0.006, 0.006, 10)
	for z: float in [-0.17, -0.02, 0.066]:
		k.hoop(Vector3(0.0, 0.052, z), 0.0252, 0.022, 0.008, 14)
	Common.pistol_grip(k, Kit.FURNITURE)
	Common.trigger_guard(k)
	# A stubby fore-end with the upright grip under it and a hand stop in front.
	k.polymer(Kit.FURNITURE)
	k.extrude(_p([-0.21, 0.05, -0.21, 0.014, -0.196, 0.004, -0.112, 0.004, -0.112, 0.05]), 0.0, 0.0215, 0.006)
	k.lathe(Vector3(0.0, 0.006, -0.155), Vector3(0.0, -0.086, -0.146), PackedVector2Array([Vector2(0.0, 0.0145),
		Vector2(0.012, 0.0155), Vector2(0.075, 0.017), Vector2(0.082, 0.0205), Vector2(0.093, 0.019)]), 10)
	k.polymer(Kit.RUBBER)
	for i in 5:
		var y := -0.018 - i * 0.012
		k.rod(Vector3(0.0, y + 0.002, -0.1535), Vector3(0.0, y - 0.002, -0.153), 0.0172, 10)
	# Barrel, muzzle collar and the hooded front post.
	k.metal(Kit.BLACK)
	k.rod(Vector3(0.0, BORE, -0.206), Vector3(0.0, BORE, -0.24), 0.011, 10)
	k.pipe(Vector3(0.0, BORE, -0.234), Vector3(0.0, BORE, -0.256), 0.0135, 0.007, 12)
	k.paint(Kit.DARK, 0.0, 1.0)
	k.rod(Vector3(0.0, BORE, -0.236), Vector3(0.0, BORE, -0.24), 0.007, 8)
	k.metal(Kit.BLACK)
	k.box(Vector3(0.0, 0.072, FRONT_Z), Vector3(0.016, 0.018, 0.018), 0.003)
	Common.front_post(k, SIGHT, FRONT_Z, 0.072, false)
	k.metal(Kit.BLACK)
	k.hoop(Vector3(0.0, SIGHT - 0.001, FRONT_Z), 0.0165, 0.0135, 0.012, 16)
	# The cocking tube above the barrel, slotted on the left.
	k.metal(Kit.GREY)
	k.rod(Vector3(0.0, 0.07, -0.176), Vector3(0.0, 0.07, -0.205), 0.0115, 10)
	k.paint(Kit.DARK, 0.2, 0.8)
	k.box(Vector3(-0.0215, 0.07, -0.127), Vector3(0.0035, 0.0075, 0.082), 0.0004)
	# Ejection port, pins, selector and the magazine catch paddle.
	k.box(Vector3(0.0232, 0.052, -0.052), Vector3(0.0016, 0.02, 0.048), 0.0003)
	k.metal(Kit.STEEL)
	for z: float in [-0.098, 0.052]:
		k.rod(Vector3(-0.0188, 0.016, z), Vector3(-0.0212, 0.016, z), 0.0042, 8)
	k.rod(Vector3(-0.0185, 0.014, 0.022), Vector3(-0.0232, 0.014, 0.022), 0.007, 10)
	k.box(Vector3(-0.024, 0.0105, 0.012), Vector3(0.0035, 0.0065, 0.022), 0.0014, Basis(Vector3.RIGHT, -0.34))
	k.box(Vector3(0.0, -0.022, -0.046), Vector3(0.022, 0.028, 0.007), 0.002, Basis(Vector3.RIGHT, -0.2))
	k.paint(Kit.RED, 0.0, 0.5)
	k.box(Vector3(-0.0193, 0.0255, 0.008), Vector3(0.0008, 0.0032, 0.0032), 0.0002)
	k.paint(Kit.WHITE, 0.0, 0.5)
	k.box(Vector3(-0.0193, 0.0285, 0.022), Vector3(0.0008, 0.0032, 0.0032), 0.0002)
	# Rear drum sight with its peep ring.
	k.metal(Kit.BLACK)
	k.box(Vector3(0.0, 0.078, REAR_Z), Vector3(0.022, 0.008, 0.026), 0.002)
	k.rod(Vector3(-0.011, 0.0835, REAR_Z), Vector3(0.011, 0.0835, REAR_Z), 0.0075, 10)
	Common.peep_ring(k, SIGHT, REAR_Z, 0.085)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(side * 0.013, SIGHT - 0.017, REAR_Z), Vector3(0.003, 0.018, 0.012), 0.001, Basis(Vector3.BACK, side * -0.12))
	return k


static func _magazine() -> Kit:
	var k := Kit.new(112)
	k.metal(Color("3a4046"))
	k.extrude(_p([-0.102, -0.008, -0.058, -0.008, -0.062, -0.06, -0.072, -0.112, -0.092, -0.162,
		-0.134, -0.146, -0.117, -0.104, -0.106, -0.06]), 0.0, 0.0118, 0.0032)
	k.metal(Color("4c545b"))
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(side * 0.0118, -0.058, -0.082), Vector3(0.0018, 0.07, 0.006), 0.0007, Basis(Vector3.RIGHT, 0.09))
		k.box(Vector3(side * 0.0118, -0.118, -0.094), Vector3(0.0018, 0.055, 0.006), 0.0007, Basis(Vector3.RIGHT, 0.34))
	k.polymer(Kit.RUBBER)
	k.extrude(_p([-0.09, -0.16, -0.136, -0.143, -0.141, -0.155, -0.095, -0.173]), 0.0, 0.0136, 0.0035)
	k.paint(Kit.BRASS, 0.8, 0.35)
	k.rod(Vector3(0.001, -0.006, -0.064), Vector3(0.001, -0.006, -0.086), 0.0046, 8)
	k.paint(Kit.COPPER, 0.8, 0.35)
	k.rod(Vector3(0.001, -0.006, -0.086), Vector3(0.001, -0.006, -0.097), 0.0044, 8, 0.0016)
	return k


static func _bolt() -> Kit:
	var k := Kit.new(113)
	k.paint(Kit.BRIGHT, 0.8, 0.3)
	k.box(Vector3(0.0212, 0.052, -0.052), Vector3(0.0048, 0.016, 0.043), 0.0016)
	return k


static func _handle() -> Kit:
	var k := Kit.new(114)
	k.metal(Kit.STEEL)
	k.rod(Vector3(-0.012, HANDLE.y, HANDLE.z), HANDLE + Vector3(-0.004, 0.0, 0.0), 0.0042, 8)
	k.rod(HANDLE + Vector3(-0.003, 0.0, 0.0), HANDLE + Vector3(-0.014, 0.0, 0.0), 0.0072, 10, 0.0066, 0.002)
	return k
