extends RefCounted
## The Kestrel, our own rifle: a side-handled, flat-topped rifle with a peep sight.
## It plays the BOX feed with a charging handle on the left.

const Kit := preload("res://weapons/viewmodel/mesh_kit.gd")
const Common := preload("res://weapons/models/build/_common.gd")

const BLACK := Kit.BLACK
const GREY := Kit.GREY
const STEEL := Kit.STEEL
const DARK := Kit.DARK
const TAN := Kit.TAN
const FURNITURE_DARK := Kit.FURNITURE
const RUBBER := Kit.RUBBER
const BRIGHT := Kit.BRIGHT

const SIGHT_HEIGHT := 0.11
const BORE_HEIGHT := 0.044
const REAR_SIGHT_Z := 0.05
const FRONT_SIGHT_Z := -0.455
const CHARGING_HANDLE := Vector3(-0.031, 0.056, -0.118)


static func build() -> GunModel:
	var m := GunModel.new()
	m.parts[&"body"] = _body().mesh()
	m.parts[&"magazine"] = _magazine().mesh()
	m.parts[&"bolt"] = _bolt().mesh()
	m.parts[&"trigger"] = Common.trigger().mesh()
	m.sight_height = SIGHT_HEIGHT
	m.rear_sight_z = REAR_SIGHT_Z
	m.front_sight_z = FRONT_SIGHT_Z
	m.peep = 0.0079
	m.muzzle = Vector3(0.0, BORE_HEIGHT, -0.632)
	m.port = Vector3(0.024, 0.056, -0.045)
	m.handle = CHARGING_HANDLE
	m.handle_pull = Vector3(0.0, 0.0, 0.071)
	return m


static func _body() -> Kit:
	var k := Kit.new(11)
	_receiver(k)
	_receiver_details(k)
	_handguard(k)
	_barrel(k)
	_front_sight(k)
	_rear_sight(k)
	_grip(k)
	_trigger_guard(k)
	_stock(k)
	return k


static func _p(points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(0, points.size(), 2):
		result.append(Vector2(points[i], points[i + 1]))
	return result


static func _receiver(k: Kit) -> void:
	# Upper: a flat-topped steel pressing with sloped shoulders.
	k.metal(GREY)
	var upper := []
	# [z, half width, top]: the back slopes down, so it stays low under the sights.
	for section: Vector3 in [Vector3(-0.172, 0.021, 0.0765), Vector3(-0.168, 0.0235, 0.079), Vector3(0.056, 0.0235, 0.079), Vector3(0.082, 0.021, 0.064)]:
		var z := section.x
		var w := section.y
		var t := section.z
		upper.append(PackedVector3Array([
			Vector3(-w, 0.03, z), Vector3(w, 0.03, z), Vector3(w, t - 0.017, z), Vector3(w - 0.004, t - 0.008, z),
			Vector3(0.011, t, z), Vector3(-0.011, t, z), Vector3(-w + 0.004, t - 0.008, z), Vector3(-w, t - 0.017, z)]))
	k.loft(upper)
	# Lower: magazine well, fire-control housing and the neck for the stock.
	k.metal(BLACK)
	k.extrude(_p([-0.128, 0.031, -0.128, -0.026, -0.12, -0.034, -0.056, -0.034, -0.05, -0.014,
		-0.044, -0.006, 0.056, -0.006, 0.076, 0.006, 0.082, 0.031]), 0.0, 0.0205, 0.0028)
	# Magazine well lip.
	k.box(Vector3(0.0, -0.03, -0.09), Vector3(0.045, 0.009, 0.074), 0.0022)


static func _receiver_details(k: Kit) -> void:
	# Ribs along the top, so the eye can read its length.
	k.metal(BLACK)
	for i in 9:
		k.box(Vector3(0.0, 0.0795, -0.152 + i * 0.019), Vector3(0.017, 0.0035, 0.009), 0.0009)
	# Panel lines: thin dark strips.
	k.paint(DARK, 0.2, 0.8)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(side * 0.0236, 0.0325, -0.046), Vector3(0.0008, 0.0022, 0.25), 0.0002)
		k.box(Vector3(side * 0.0207, 0.004, -0.09), Vector3(0.0008, 0.032, 0.0018), 0.0002)
		k.box(Vector3(side * 0.0207, -0.016, -0.076), Vector3(0.0008, 0.002, 0.05), 0.0002)
	# Charging handle slot on the left.
	k.box(Vector3(-0.0234, 0.056, -0.085), Vector3(0.0012, 0.009, 0.092), 0.0002)
	# Ejection port on the right, with a brass deflector behind it.
	k.box(Vector3(0.0234, 0.052, -0.046), Vector3(0.0014, 0.024, 0.064), 0.0003)
	k.metal(STEEL)
	k.box(Vector3(0.0245, 0.0385, -0.046), Vector3(0.004, 0.004, 0.066), 0.001)
	k.box(Vector3(0.025, 0.053, -0.006), Vector3(0.008, 0.018, 0.011), 0.003, Basis(Vector3.UP, 0.35))
	# Pins and the selector, on the side the player sees.
	for z: float in [-0.112, -0.03, 0.058]:
		k.rod(Vector3(-0.0198, 0.012, z), Vector3(-0.0225, 0.012, z), 0.0042, 8)
		k.rod(Vector3(0.0198, 0.012, z), Vector3(0.0225, 0.012, z), 0.0042, 8)
	k.rod(Vector3(-0.0198, 0.01, 0.022), Vector3(-0.0245, 0.01, 0.022), 0.0072, 10)
	k.box(Vector3(-0.0252, 0.0065, 0.0125), Vector3(0.0035, 0.0065, 0.024), 0.0014, Basis(Vector3.RIGHT, -0.34))
	k.paint(Color("b8382c"), 0.0, 0.5)
	k.box(Vector3(-0.0209, 0.0215, 0.009), Vector3(0.0008, 0.0032, 0.0032), 0.0002)
	k.paint(Color("c9c9c0"), 0.0, 0.5)
	k.box(Vector3(-0.0209, 0.024, 0.022), Vector3(0.0008, 0.0032, 0.0032), 0.0002)
	# Magazine catch.
	k.metal(GREY)
	k.box(Vector3(-0.022, -0.009, -0.05), Vector3(0.005, 0.012, 0.013), 0.0018)
	# The maker's mark: a small hovering bird cut into the left side.
	k.paint(BRIGHT, 0.6, 0.4)
	var at := Vector3(-0.0209, 0.012, -0.072)
	k.tri(at + Vector3(0, 0.0075, 0.016), at + Vector3(0, -0.001, 0.0), at + Vector3(0, 0.0025, 0.0), Vector3.LEFT)
	k.tri(at + Vector3(0, 0.0075, -0.016), at + Vector3(0, -0.001, 0.0), at + Vector3(0, 0.0025, 0.0), Vector3.LEFT)
	k.tri(at + Vector3(0, 0.001, 0.0028), at + Vector3(0, 0.001, -0.0028), at + Vector3(0, -0.0085, 0.0), Vector3.LEFT)
	# Serial plate.
	for i in 5:
		k.box(Vector3(-0.0208, -0.022, -0.118 + i * 0.006), Vector3(0.0006, 0.005, 0.003), 0.0001)


static func _octagon(z: float, half_w: float, low: float, high: float, c: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(-half_w + c, low, z), Vector3(half_w - c, low, z), Vector3(half_w, low + c, z), Vector3(half_w, high - c, z),
		Vector3(half_w - c, high, z), Vector3(-half_w + c, high, z), Vector3(-half_w, high - c, z), Vector3(-half_w, low + c, z)])


static func _handguard(k: Kit) -> void:
	k.polymer()
	k.loft([
		_octagon(-0.174, 0.027, 0.015, 0.071, 0.012),
		_octagon(-0.19, 0.0295, 0.011, 0.074, 0.013),
		_octagon(-0.205, 0.0275, 0.014, 0.072, 0.013),
		_octagon(-0.36, 0.0255, 0.018, 0.069, 0.012),
		_octagon(-0.368, 0.0285, 0.015, 0.072, 0.013),
		_octagon(-0.39, 0.027, 0.018, 0.07, 0.012),
	], true, true, [1.15, 1.0, 1.0, 1.12, 1.0])
	# Steel collars at both ends.
	k.metal(BLACK)
	k.loft([_octagon(-0.163, 0.029, 0.014, 0.076, 0.012), _octagon(-0.176, 0.029, 0.014, 0.076, 0.012)])
	k.loft([_octagon(-0.389, 0.024, 0.022, 0.067, 0.011), _octagon(-0.403, 0.022, 0.024, 0.065, 0.011)])
	# Vent slots: dark cuts with a lip below each, along the sides and top shoulders.
	for i in 5:
		var z := -0.224 - i * 0.029
		var narrow := 0.0282 - i * 0.00045
		for side: float in [-1.0, 1.0]:
			k.paint(DARK, 0.0, 0.9)
			k.box(Vector3(side * narrow, 0.049, z), Vector3(0.0022, 0.012, 0.017), 0.001)
			k.box(Vector3(side * (narrow - 0.0057), 0.0662, z), Vector3(0.003, 0.0085, 0.017), 0.001, Basis(Vector3.BACK, side * 0.8))
			k.polymer(TAN.lightened(0.12))
			k.box(Vector3(side * narrow, 0.0408, z), Vector3(0.0028, 0.0024, 0.018), 0.0006)
	# Grip ridges underneath, and a gas tube on top.
	k.polymer(TAN.darkened(0.12))
	for i in 7:
		k.box(Vector3(0.0, 0.0165, -0.218 - i * 0.022), Vector3(0.026, 0.004, 0.008), 0.0012)
	k.metal(STEEL)
	k.rod(Vector3(0.0, 0.066, -0.39), Vector3(0.0, 0.066, -0.455), 0.0065, 8)


static func _barrel(k: Kit) -> void:
	var y := BORE_HEIGHT
	k.metal(BLACK)
	k.rod(Vector3(0, y, -0.39), Vector3(0, y, -0.452), 0.0125, 10)
	k.metal(GREY)
	k.rod(Vector3(0, y, -0.45), Vector3(0, y, -0.592), 0.0098, 10)
	# Gas block under the front sight.
	k.metal(BLACK)
	k.box(Vector3(0.0, 0.054, -0.455), Vector3(0.029, 0.04, 0.032), 0.006)
	k.rod(Vector3(-0.017, 0.042, -0.455), Vector3(0.017, 0.042, -0.455), 0.0035, 8)
	# Flash hider: a collar, four prongs and a dark throat.
	k.rod(Vector3(0, y, -0.586), Vector3(0, y, -0.602), 0.014, 10, -1.0, 0.0025)
	for i in 6:
		var turn := Basis(Vector3.BACK, TAU * (i + 0.5) / 6.0)
		k.box(Vector3(0, y, -0.616) + turn * Vector3(0.0, 0.0098, 0.0), Vector3(0.0062, 0.0052, 0.03), 0.0014, turn)
	k.hoop(Vector3(0, y, -0.6295), 0.0128, 0.0072, 0.005, 12)
	k.paint(DARK, 0.0, 1.0)
	k.rod(Vector3(0, y, -0.596), Vector3(0, y, -0.608), 0.0078, 8)


static func _front_sight(k: Kit) -> void:
	var z := FRONT_SIGHT_Z
	var top := SIGHT_HEIGHT
	k.metal(BLACK)
	# A tapered tower, braced towards the muzzle.
	k.loft([
		PackedVector3Array([Vector3(-0.009, 0.07, z - 0.024), Vector3(0.009, 0.07, z - 0.024), Vector3(0.009, 0.07, z + 0.012), Vector3(-0.009, 0.07, z + 0.012)]),
		PackedVector3Array([Vector3(-0.0055, top - 0.022, z - 0.007), Vector3(0.0055, top - 0.022, z - 0.007), Vector3(0.0055, top - 0.022, z + 0.007), Vector3(-0.0055, top - 0.022, z + 0.007)]),
	])
	k.box(Vector3(0.0, top - 0.021, z), Vector3(0.02, 0.005, 0.012), 0.0015)
	# The post. Its flat top is exactly on the sight line.
	k.metal(STEEL)
	k.edge_light = 1.0
	k.box(Vector3(0.0, top - 0.01, z), Vector3(0.0028, 0.02, 0.0028), 0.0002)
	k.edge_light = 1.35
	# Protective ears, leaning away from the post.
	k.metal(BLACK)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(side * 0.0108, top - 0.0125, z), Vector3(0.0034, 0.018, 0.009), 0.0011, Basis(Vector3.BACK, side * -0.12))
		k.box(Vector3(side * 0.0134, top + 0.0005, z), Vector3(0.0032, 0.012, 0.009), 0.0011, Basis(Vector3.BACK, side * -0.34))


static func _rear_sight(k: Kit) -> void:
	var z := REAR_SIGHT_Z
	var y := SIGHT_HEIGHT
	k.metal(BLACK)
	k.box(Vector3(0.0, 0.082, z), Vector3(0.03, 0.008, 0.032), 0.0022)
	k.box(Vector3(0.0, 0.0875, z), Vector3(0.022, 0.006, 0.014), 0.002)
	k.box(Vector3(0.0, (0.089 + y - 0.009) * 0.5, z), Vector3(0.006, y - 0.098, 0.005), 0.0012)
	# Low guards either side, clear of the view through the ring.
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(side * 0.013, y - 0.017, z), Vector3(0.0032, 0.019, 0.012), 0.001, Basis(Vector3.BACK, side * -0.12))
	# Windage drum on the right.
	k.metal(STEEL)
	k.rod(Vector3(0.013, 0.083, z), Vector3(0.021, 0.083, z), 0.0068, 10)
	# A thin peep ring. Thin, so it never hides a target.
	k.metal(BLACK)
	k.edge_light = 1.0
	k.hoop(Vector3(0.0, y, z), 0.0093, 0.0079, 0.0032, 20)
	k.edge_light = 1.35


static func _grip(k: Kit) -> void:
	k.polymer()
	k.extrude(_p([0.004, -0.004, 0.015, -0.04, 0.02, -0.05, 0.021, -0.062, 0.037, -0.109,
		0.079, -0.103, 0.066, -0.05, 0.06, -0.016, 0.07, -0.004]), 0.0, 0.0158, 0.0052)
	k.polymer(TAN.darkened(0.18))
	for side: float in [-1.0, 1.0]:
		for i in 5:
			k.box(Vector3(side * 0.0158, -0.038 - i * 0.012, 0.038 + i * 0.0042), Vector3(0.0016, 0.0042, 0.026), 0.0005, Basis(Vector3.RIGHT, -0.3))
	k.polymer(RUBBER)
	k.box(Vector3(0.0, -0.108, 0.058), Vector3(0.03, 0.007, 0.042), 0.002, Basis(Vector3.RIGHT, -0.15))


static func _trigger_guard(k: Kit) -> void:
	k.metal(BLACK)
	k.extrude(_p([-0.058, -0.012, -0.052, -0.038, -0.044, -0.0435, 0.008, -0.0435, 0.017, -0.036,
		0.012, -0.033, 0.005, -0.0395, -0.043, -0.0395, -0.049, -0.0345, -0.053, -0.012]), 0.0, 0.0055, 0.0012)


static func _stock(k: Kit) -> void:
	# A hinge block, then a slim side-folding style stock: comb, brace and butt.
	k.metal(BLACK)
	k.box(Vector3(0.0, 0.028, 0.092), Vector3(0.034, 0.046, 0.022), 0.005)
	k.rod(Vector3(-0.019, 0.012, 0.094), Vector3(-0.019, 0.06, 0.094), 0.0045, 8)
	k.polymer(FURNITURE_DARK)
	k.extrude(_p([0.102, 0.052, 0.13, 0.05, 0.285, 0.042, 0.295, 0.034, 0.285, 0.022, 0.102, 0.022]), 0.0, 0.0165, 0.006)
	k.extrude(_p([0.102, 0.02, 0.122, 0.022, 0.258, -0.01, 0.276, -0.026, 0.236, -0.028, 0.102, 0.008]), 0.0, 0.009, 0.0032)
	k.extrude(_p([0.248, 0.026, 0.29, 0.026, 0.29, -0.034, 0.266, -0.044, 0.236, -0.028]), 0.0, 0.0145, 0.005)
	k.polymer()
	k.box(Vector3(0.0, 0.047, 0.2), Vector3(0.028, 0.012, 0.12), 0.004, Basis(Vector3.RIGHT, 0.05))
	k.polymer(RUBBER)
	k.extrude(_p([0.289, 0.04, 0.309, 0.036, 0.303, -0.046, 0.281, -0.048]), 0.0, 0.0165, 0.004)
	k.metal(STEEL)
	k.rod(Vector3(-0.015, 0.034, 0.24), Vector3(-0.019, 0.034, 0.24), 0.0062, 8)


## The curved magazine, in gun space, seated.
static func _magazine() -> Kit:
	var k := Kit.new(12)
	k.metal(Color("474e54"))
	k.extrude(_p([-0.122, -0.012, -0.052, -0.012, -0.056, -0.072, -0.068, -0.128, -0.092, -0.181,
		-0.156, -0.156, -0.136, -0.112, -0.125, -0.064]), 0.0, 0.0136, 0.0038)
	# Stiffening ribs follow the curve.
	k.metal(Color("596168"))
	for side: float in [-1.0, 1.0]:
		for offset: float in [0.0, 0.026]:
			var path: Array[Vector2] = [Vector2(-0.075, -0.04), Vector2(-0.079, -0.082), Vector2(-0.09, -0.123), Vector2(-0.107, -0.162)]
			for i in path.size() - 1:
				var from := path[i] + Vector2(-offset - i * 0.0012, i * 0.002)
				var to := path[i + 1] + Vector2(-offset - (i + 1) * 0.0012, (i + 1) * 0.002)
				var along := to - from
				k.box(Vector3(side * 0.0136, (from.y + to.y) * 0.5, (from.x + to.x) * 0.5), Vector3(0.0022, along.length() + 0.002, 0.0055), 0.0008,
					Basis(Vector3.RIGHT, atan2(along.x, along.y) + PI))
	k.polymer(RUBBER)
	k.extrude(_p([-0.089, -0.179, -0.159, -0.152, -0.166, -0.166, -0.096, -0.195]), 0.0, 0.0158, 0.004)
	# The top round, which shows when the magazine is out.
	k.paint(Color("b48a3c"), 0.8, 0.35)
	k.rod(Vector3(0.002, -0.011, -0.065), Vector3(0.002, -0.011, -0.104), 0.0048, 8)
	k.paint(Color("a45a30"), 0.8, 0.35)
	k.rod(Vector3(0.002, -0.011, -0.104), Vector3(0.002, -0.011, -0.118), 0.0046, 8, 0.0012)
	return k


## Bolt carrier in the port and the handle on the left. Forward position.
static func _bolt() -> Kit:
	var k := Kit.new(13)
	k.paint(BRIGHT, 0.8, 0.3)
	k.box(Vector3(0.0218, 0.0525, -0.048), Vector3(0.006, 0.019, 0.058), 0.002)
	k.paint(STEEL, 0.7, 0.35)
	for i in 3:
		k.box(Vector3(0.0249, 0.0525, -0.064 + i * 0.011), Vector3(0.001, 0.014, 0.004), 0.0003)
	var at := CHARGING_HANDLE
	k.paint(STEEL, 0.7, 0.33)
	k.box(at + Vector3(0.007, 0.0, 0.0), Vector3(0.014, 0.007, 0.016), 0.0018)
	k.rod(at + Vector3(0.002, 0.0, 0.0), at + Vector3(-0.016, 0.001, 0.0), 0.0052, 8)
	k.rod(at + Vector3(-0.0155, 0.001, 0.0), at + Vector3(-0.0265, 0.001, 0.0), 0.0082, 10, 0.0074, 0.002)
	return k

