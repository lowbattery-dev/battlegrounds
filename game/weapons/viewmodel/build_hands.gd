extends RefCounted
## Builds the gloved hands, one mesh per shape, and the sleeved forearm.
## Each shape is made round the point it touches, then stored relative to its wrist (see hands.gd).

const Kit := preload("res://weapons/viewmodel/mesh_kit.gd")
const Hands := preload("res://weapons/viewmodel/hands.gd")

const GLOVE := Color("474a44")
const PAD := Color("6e6651")
const GUARD := Color("272a2a")
const STRAP := Color("7d7054")
const SLEEVE := Color("566045")


static func _v(points: Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in range(0, points.size(), 3):
		result.append(Vector3(points[i], points[i + 1], points[i + 2]))
	return result


static func _cloth(k: Kit, colour: Color) -> void:
	k.paint(colour, 0.0, 0.88)


## One finger through four points: knuckle, two joints and tip, with a swell at each joint.
static func _finger(k: Kit, points: PackedVector3Array, radius: float, side: Vector3) -> void:
	var path := PackedVector3Array()
	var radii := PackedVector2Array()
	var swell := [1.12, 0.93, 1.04, 0.88, 0.98, 0.84, 0.82]
	for i in 7:
		var segment := mini(floori(i * 0.5), 2)
		var share := 0.5 * (i - segment * 2)
		path.append(points[segment].lerp(points[segment + 1], share))
		var r: float = radius * swell[i] * 1.12
		radii.append(Vector2(r, r * 1.02))
	_cloth(k, GLOVE)
	k.limb(path, radii, side, 8, [1.0, 1.0, 1.05, 1.0, 0.86, 0.82])
	# A raised pad over the first joint.
	_cloth(k, PAD)
	var along := (points[1] - points[0]).normalized()
	var mid := points[0].lerp(points[1], 0.45)
	var out := mid - (points[0] + points[3]) * 0.5
	out = (out - along * out.dot(along)).normalized()
	k.box(mid + out * radius * 0.88, Vector3(radius * 1.25, radius * 0.42, points[0].distance_to(points[1]) * 0.6), radius * 0.16,
		Basis.looking_at(along, out))


## The rounded heel of the hand, where the forearm meets it.
static func _heel(k: Kit, wrist: Vector3, towards_elbow: Vector3) -> void:
	var along := towards_elbow.normalized()
	_cloth(k, GLOVE)
	k.limb(PackedVector3Array([wrist - along * 0.014, wrist + along * 0.008]),
		PackedVector2Array([Vector2(0.027, 0.023), Vector2(0.027, 0.024)]), Vector3.UP, 10)


## The right hand on the pistol grip, or turned for a rifle stock's wrist.
## The index finger is built on its own.
static func right_hand(on_stock: bool = false) -> Kit:
	var k := Kit.new(21)
	if on_stock:
		var turn := Basis(Vector3.RIGHT, Hands.STOCK_ANGLE)
		k.place = Transform3D(turn, Hands.STOCK_PIVOT - turn * Hands.STOCK_PIVOT)
	_cloth(k, GLOVE)
	k.limb(_v([0.036, -0.07, 0.112, 0.03, -0.056, 0.082, 0.026, -0.048, 0.052, 0.023, -0.047, 0.034]),
		PackedVector2Array([Vector2(0.027, 0.022), Vector2(0.038, 0.019), Vector2(0.039, 0.016), Vector2(0.032, 0.011)]), Vector3.UP, 10)
	# The web between thumb and finger, hugging the back of the grip.
	k.limb(_v([0.026, -0.034, 0.086, 0.008, -0.022, 0.078, -0.01, -0.018, 0.066]),
		PackedVector2Array([Vector2(0.018, 0.016), Vector2(0.015, 0.013), Vector2(0.012, 0.011)]), Vector3.UP)
	_cloth(k, PAD)
	k.limb(_v([0.03, -0.042, 0.082, 0.016, -0.064, 0.077, 0.006, -0.08, 0.073]),
		PackedVector2Array([Vector2(0.012, 0.011), Vector2(0.012, 0.01), Vector2(0.009, 0.008)]), Vector3.RIGHT)
	_finger(k, _v([0.027, -0.044, 0.035, 0.012, -0.048, 0.0, -0.017, -0.05, 0.004, -0.023, -0.05, 0.03]), 0.0102, Vector3.UP)
	_finger(k, _v([0.028, -0.063, 0.042, 0.013, -0.068, 0.008, -0.016, -0.069, 0.01, -0.022, -0.068, 0.035]), 0.0098, Vector3.UP)
	_finger(k, _v([0.027, -0.081, 0.05, 0.012, -0.086, 0.019, -0.013, -0.087, 0.021, -0.02, -0.085, 0.042]), 0.0089, Vector3.UP)
	_finger(k, _v([0.008, -0.014, 0.07, -0.02, -0.006, 0.054, -0.0265, -0.008, 0.028, -0.026, -0.012, 0.006]), 0.0115, Vector3.UP)
	# Hard shell over the back of the hand.
	_cloth(k, GUARD)
	k.box(Vector3(0.0435, -0.048, 0.058), Vector3(0.008, 0.052, 0.036), 0.0035, Basis(Vector3.UP, 0.28))
	_heel(k, Hands.RIGHT_WRIST, Vector3(0.35, -0.5, 0.7))
	return k


## The right index finger, which squeezes the trigger. On a stock it reaches further forward.
static func right_index(on_stock: bool = false) -> Kit:
	var k := Kit.new(22)
	var points := PackedVector3Array([Hands.INDEX_KNUCKLE, Vector3(0.021, -0.021, 0.0),
		Vector3(0.011, -0.023, -0.023), Vector3(-0.009, -0.024, -0.022)])
	if on_stock:
		points[0] = Hands.stock_turned(points[0])
		points[1] = points[0].lerp(points[2], 0.5) + Vector3(0.007, 0.0, 0.0)
	_finger(k, points, 0.0098, Vector3.UP)
	return k


## Under the handguard: fingers up the far side, thumb along the near side. It fits a fore-end of
## this half width, underside and top, round "cx", with the hand "along" metres further back.
static func left_grip(half: float = 0.026, bottom: float = 0.016, top: float = 0.071, cx: float = 0.0, along: float = 0.0) -> Kit:
	var k := Kit.new(23)
	var wide := half - 0.026
	var low := bottom - 0.016
	var reach_y := clampf((top - bottom) / 0.055, 0.6, 1.25)
	_cloth(k, GLOVE)
	k.limb(PackedVector3Array([Vector3(cx - 0.05 - wide, low - 0.034, along - 0.215), Vector3(cx - 0.034 - wide, low - 0.018, along - 0.25),
		Vector3(cx - 0.02 - wide * 0.7, low - 0.006, along - 0.282), Vector3(cx - 0.004, low - 0.003, along - 0.29)]),
		PackedVector2Array([Vector2(0.027, 0.022), Vector2(0.036, 0.018), Vector2(0.042, 0.0145), Vector2(0.038, 0.012)]), Vector3.FORWARD, 10)
	for i in 4:
		var z := along - 0.254 - i * 0.0215
		var r: float = [0.0102, 0.0106, 0.01, 0.0088][i]
		var reach: float = [0.052, 0.056, 0.05, 0.04][i]
		_finger(k, PackedVector3Array([Vector3(cx - 0.006, low - 0.0005, z), Vector3(cx + 0.028 + wide, low + 0.004, z - 0.004),
			Vector3(cx + 0.039 + wide, low + 0.016 + 0.012 * reach_y, z - 0.005),
			Vector3(cx + 0.034 + wide, low + 0.016 + (reach - 0.016) * reach_y, z - 0.004)]), r, Vector3.FORWARD)
	_finger(k, PackedVector3Array([Vector3(cx - 0.033 - wide, low - 0.004, along - 0.245), Vector3(cx - 0.041 - wide, low + 0.016 + 0.008 * reach_y, along - 0.27),
		Vector3(cx - 0.039 - wide, low + 0.016 + 0.022 * reach_y, along - 0.298), Vector3(cx - 0.034 - wide, low + 0.016 + 0.026 * reach_y, along - 0.325)]), 0.0115, Vector3.UP)
	_cloth(k, PAD)
	k.limb(PackedVector3Array([Vector3(cx - 0.04 - wide, low - 0.016, along - 0.232), Vector3(cx - 0.038 - wide, low + 0.006, along - 0.257)]),
		PackedVector2Array([Vector2(0.014, 0.012), Vector2(0.012, 0.01)]), Vector3.UP)
	# Palm patch and a stitched band, on the side the player sees.
	k.box(Vector3(cx - 0.036 - wide, low - 0.016, along - 0.275), Vector3(0.008, 0.02, 0.044), 0.003, Basis(Vector3.BACK, -0.7))
	_heel(k, fitted_wrist(half, bottom, cx, along), Vector3(-0.45, -0.5, 0.6))
	return k


## Where the wrist of left_grip() ends up for those sizes.
static func fitted_wrist(half: float, bottom: float, cx: float, along: float) -> Vector3:
	return Vector3(cx - 0.05 - (half - 0.026), bottom - 0.05, along - 0.215)


## Holding the magazine from the near side, fingers round its front.
static func left_mag() -> Kit:
	var k := Kit.new(24)
	_cloth(k, GLOVE)
	k.limb(_v([-0.058, -0.19, -0.07, -0.04, -0.165, -0.092, -0.028, -0.142, -0.11, -0.025, -0.135, -0.124]),
		PackedVector2Array([Vector2(0.029, 0.025), Vector2(0.044, 0.022), Vector2(0.047, 0.016), Vector2(0.042, 0.012)]), Vector3.UP, 10)
	for i in 4:
		var y := -0.092 - i * 0.022
		var bend := -0.0085 * i * i * 0.6 - i * 0.004
		var r: float = [0.0098, 0.0102, 0.0098, 0.0086][i]
		_finger(k, _v([-0.024, y, -0.119 + bend, -0.012, y - 0.004, -0.143 + bend, 0.014, y - 0.005, -0.141 + bend, 0.023, y - 0.004, -0.113 + bend]), r, Vector3.UP)
	_finger(k, _v([-0.036, -0.14, -0.078, -0.024, -0.116, -0.052, -0.004, -0.104, -0.047, 0.016, -0.1, -0.056]), 0.0115, Vector3.UP)
	_heel(k, Hands.wrist(Hands.Shape.MAG, Hands.MAGAZINE_POINT), Vector3(-0.45, -0.6, 0.5))
	return k


## Two fingers hooked round the charging handle, the rest curled.
static func left_hook() -> Kit:
	var k := Kit.new(25)
	_cloth(k, GLOVE)
	k.limb(_v([-0.092, 0.012, -0.03, -0.077, 0.032, -0.052, -0.066, 0.048, -0.07]),
		PackedVector2Array([Vector2(0.027, 0.022), Vector2(0.035, 0.017), Vector2(0.034, 0.013)]), Vector3.UP, 10)
	_finger(k, _v([-0.066, 0.064, -0.072, -0.052, 0.07, -0.097, -0.035, 0.067, -0.1, -0.028, 0.061, -0.082]), 0.0098, Vector3.UP)
	_finger(k, _v([-0.069, 0.043, -0.074, -0.055, 0.047, -0.101, -0.037, 0.046, -0.103, -0.029, 0.046, -0.084]), 0.01, Vector3.UP)
	_finger(k, _v([-0.07, 0.023, -0.07, -0.059, 0.024, -0.093, -0.043, 0.026, -0.09, -0.047, 0.028, -0.073]), 0.0094, Vector3.UP)
	_finger(k, _v([-0.071, 0.006, -0.064, -0.062, 0.006, -0.083, -0.05, 0.008, -0.079, -0.055, 0.012, -0.064]), 0.0085, Vector3.UP)
	_finger(k, _v([-0.074, 0.048, -0.038, -0.052, 0.062, -0.042, -0.039, 0.069, -0.054, -0.033, 0.072, -0.066]), 0.0112, Vector3.UP)
	_heel(k, Vector3(-0.092, 0.012, -0.03), Vector3(-0.6, -0.55, 0.55))
	return k


## An open hand, palm down, reaching for a ledge. Built around its own wrist.
static func left_flat() -> Kit:
	var k := Kit.new(26)
	_cloth(k, GLOVE)
	k.limb(_v([0.0, 0.0, 0.0, 0.002, -0.002, -0.035, 0.004, -0.004, -0.07]),
		PackedVector2Array([Vector2(0.027, 0.022), Vector2(0.037, 0.017), Vector2(0.041, 0.012)]), Vector3.RIGHT, 10)
	for i in 4:
		var x := -0.028 + i * 0.022
		var long: float = [0.9, 1.0, 0.96, 0.76][i]
		var spread := x * 0.35
		_finger(k, _v([x, -0.002, -0.072, x + spread * 0.4, -0.002, -0.072 - 0.036 * long,
			x + spread * 0.75, -0.01, -0.072 - 0.062 * long, x + spread, -0.024, -0.072 - 0.08 * long]), 0.0096, Vector3.RIGHT)
	_finger(k, _v([0.026, -0.012, -0.022, 0.052, -0.018, -0.048, 0.064, -0.026, -0.07, 0.07, -0.035, -0.09]), 0.0112, Vector3.UP)
	_cloth(k, GUARD)
	k.box(Vector3(0.002, 0.014, -0.06), Vector3(0.062, 0.007, 0.022), 0.003)
	_heel(k, Vector3.ZERO, Vector3(0.0, -0.1, 1.0))
	return k


## A palm path from the wrist, then fingers and a thumb, all given round the touched point.
static func _shape(seed_value: int, shape: Hands.Shape, palm: Array, fingers: Array, thumb: Array, heel: Vector3) -> Kit:
	var k := Kit.new(seed_value)
	var wrist: Vector3 = Hands.WRISTS[shape]
	_cloth(k, GLOVE)
	k.limb(PackedVector3Array([wrist, wrist.lerp(palm[0], 0.55), palm[0], palm[1]]),
		PackedVector2Array([Vector2(0.027, 0.022), Vector2(0.034, 0.018), Vector2(0.038, 0.015), Vector2(0.032, 0.011)]), Vector3.UP, 10)
	for i in fingers.size():
		var points := PackedVector3Array(fingers[i])
		_finger(k, points, [0.01, 0.0102, 0.0097, 0.0087][i], (points[1] - points[0]).cross(points[2] - points[1]).normalized())
	var bent := PackedVector3Array(thumb)
	_finger(k, bent, 0.0112, Vector3.UP)
	_cloth(k, PAD)
	k.limb(PackedVector3Array([wrist.lerp(bent[0], 0.6), bent[0]]), PackedVector2Array([Vector2(0.014, 0.012), Vector2(0.012, 0.01)]), Vector3.UP)
	_heel(k, wrist, heel)
	return k


## A fist round an upright front grip of this radius. The touched point is its middle.
static func foregrip(radius: float = 0.016) -> Kit:
	var r := radius
	var fingers := []
	for i in 4:
		var y := 0.03 - i * 0.021
		fingers.append([Vector3(-r - 0.008, y, 0.006), Vector3(-r * 0.6 - 0.004, y - 0.002, -r - 0.012),
			Vector3(r * 0.6 + 0.004, y - 0.003, -r - 0.01), Vector3(r + 0.008, y - 0.003, 0.006)])
	return _shape(31, Hands.Shape.FOREGRIP, [Vector3(-r - 0.014, -0.004, 0.012), Vector3(-r - 0.006, 0.004, -0.008)], fingers,
		[Vector3(-r - 0.014, 0.014, 0.026), Vector3(-r * 0.4, 0.038, r + 0.012), Vector3(r * 0.6, 0.036, r + 0.008), Vector3(r + 0.006, 0.034, 0.002)],
		Vector3(-0.5, -0.55, 0.55))


## Wrapped round the right hand on a pistol grip.
static func pistol() -> Kit:
	var fingers := []
	for i in 4:
		var y := 0.014 - i * 0.0185
		fingers.append([Vector3(-0.031, y, 0.024), Vector3(-0.022, y - 0.004, -0.024),
			Vector3(0.014, y - 0.006, -0.036), Vector3(0.033, y - 0.006, -0.012)])
	return _shape(32, Hands.Shape.PISTOL, [Vector3(-0.037, -0.012, 0.048), Vector3(-0.033, 0.0, 0.022)], fingers,
		[Vector3(-0.031, 0.028, 0.058), Vector3(-0.031, 0.043, 0.032), Vector3(-0.028, 0.047, 0.004), Vector3(-0.024, 0.048, -0.022)],
		Vector3(-0.5, -0.6, 0.55))


## Thumb and first finger holding something small: a cartridge, a shell, a pin.
static func pinch() -> Kit:
	return _shape(33, Hands.Shape.PINCH, [Vector3(-0.042, -0.02, 0.022), Vector3(-0.034, -0.006, 0.01)], [
		[Vector3(-0.034, 0.004, 0.006), Vector3(-0.022, 0.014, -0.012), Vector3(-0.008, 0.014, -0.014), Vector3(0.002, 0.008, -0.01)],
		[Vector3(-0.038, -0.012, -0.002), Vector3(-0.024, -0.008, -0.022), Vector3(-0.01, -0.01, -0.024), Vector3(-0.006, -0.016, -0.012)],
		[Vector3(-0.042, -0.028, 0.002), Vector3(-0.03, -0.028, -0.018), Vector3(-0.018, -0.03, -0.016), Vector3(-0.016, -0.03, -0.004)]],
		[Vector3(-0.04, -0.03, 0.028), Vector3(-0.026, -0.02, 0.01), Vector3(-0.013, -0.011, 0.002), Vector3(-0.001, -0.008, -0.002)],
		Vector3(-0.6, -0.5, 0.6))


## Palm up under something, fingers curled up its far side.
static func below() -> Kit:
	var fingers := []
	for i in 4:
		var z := -0.032 + i * 0.019
		fingers.append([Vector3(-0.002, -0.016, z), Vector3(0.026, -0.006, z - 0.003), Vector3(0.034, 0.016, z - 0.004), Vector3(0.028, 0.034, z - 0.003)])
	return _shape(34, Hands.Shape.BELOW, [Vector3(-0.026, -0.02, 0.008), Vector3(-0.006, -0.018, -0.006)], fingers,
		[Vector3(-0.028, -0.016, 0.014), Vector3(-0.036, 0.008, -0.008), Vector3(-0.031, 0.026, -0.022), Vector3(-0.025, 0.034, -0.036)],
		Vector3(-0.55, -0.55, 0.55))


## The thumb pushing at the touched point, the fingers folded under.
static func push() -> Kit:
	var fingers := []
	for i in 4:
		var z := -0.012 + i * 0.016
		var y := -0.034 - i * 0.004
		fingers.append([Vector3(-0.026, y, z), Vector3(-0.002, y + 0.004, z - 0.008), Vector3(0.008, y - 0.014, z - 0.004), Vector3(-0.01, y - 0.02, z + 0.002)])
	return _shape(35, Hands.Shape.PUSH, [Vector3(-0.034, -0.042, 0.022), Vector3(-0.028, -0.036, 0.006)], fingers,
		[Vector3(-0.03, -0.034, 0.014), Vector3(-0.016, -0.018, 0.006), Vector3(-0.007, -0.008, 0.001), Vector3(0.0, -0.002, -0.001)],
		Vector3(-0.45, -0.65, 0.55))


## Over the top of a slide or a box: fingers down the far side, thumb down the near side.
static func overhand() -> Kit:
	var fingers := []
	for i in 4:
		var z := -0.022 + i * 0.0175
		fingers.append([Vector3(-0.008, 0.018, z), Vector3(0.018, 0.014, z), Vector3(0.028, -0.006, z), Vector3(0.022, -0.024, z)])
	return _shape(36, Hands.Shape.OVERHAND, [Vector3(-0.03, 0.02, 0.022), Vector3(-0.012, 0.022, 0.004)], fingers,
		[Vector3(-0.032, 0.008, 0.026), Vector3(-0.028, -0.01, 0.006), Vector3(-0.022, -0.012, -0.012), Vector3(-0.017, -0.012, -0.028)],
		Vector3(-0.6, 0.0, 0.8))


## A fist closed round a knife handle that runs along z.
static func fist() -> Kit:
	var fingers := []
	for i in 4:
		var z := -0.03 + i * 0.019
		fingers.append([Vector3(-0.024, 0.008, z), Vector3(-0.004, 0.024, z - 0.002), Vector3(0.022, 0.008, z - 0.002), Vector3(0.012, -0.018, z)])
	return _shape(37, Hands.Shape.FIST, [Vector3(-0.034, -0.012, 0.022), Vector3(-0.028, 0.0, -0.004)], fingers,
		[Vector3(-0.026, -0.018, 0.026), Vector3(-0.008, -0.022, 0.004), Vector3(0.006, -0.022, -0.016), Vector3(0.014, -0.014, -0.028)],
		Vector3(-0.55, -0.35, 0.75))


## The wrist and sleeve, running from the wrist along +z towards the elbow, with loose folds.
static func forearm() -> Kit:
	var k := Kit.new(27)
	# The glove's gauntlet with its strap, so the wrist reads apart from the sleeve.
	_cloth(k, GLOVE)
	k.limb(PackedVector3Array([Vector3(0, 0, 0.0), Vector3(0, 0, 0.03), Vector3(0, 0, 0.058)]),
		PackedVector2Array([Vector2(0.027, 0.024), Vector2(0.029, 0.026), Vector2(0.031, 0.028)]), Vector3.RIGHT, 11)
	_cloth(k, STRAP)
	k.limb(PackedVector3Array([Vector3(0, 0, 0.022), Vector3(0, 0, 0.038)]),
		PackedVector2Array([Vector2(0.0305, 0.0275), Vector2(0.0312, 0.028)]), Vector3.RIGHT, 11)
	# A rolled hem, then the sleeve.
	_cloth(k, SLEEVE.lightened(0.1))
	k.limb(PackedVector3Array([Vector3(0, 0, 0.062), Vector3(0, 0, 0.078)]),
		PackedVector2Array([Vector2(0.039, 0.036), Vector2(0.04, 0.037)]), Vector3.RIGHT, 11)
	_cloth(k, SLEEVE)
	var path := PackedVector3Array()
	var radii := PackedVector2Array()
	var shades := []
	var profile := [0.08, 0.034, 0.108, 0.042, 0.13, 0.038, 0.165, 0.046, 0.21, 0.043, 0.25, 0.052,
		0.33, 0.05, 0.37, 0.058, 0.48, 0.059, 0.64, 0.063]
	for i in range(0, profile.size(), 2):
		var r: float = profile[i + 1]
		var sag := sin(i * 1.9) * 0.006
		path.append(Vector3(sag, sag * 0.7, profile[i]))
		radii.append(Vector2(r, r * 0.9))
		shades.append(0.94 if i % 4 == 2 else 1.03)
	k.limb(path, radii, Vector3.RIGHT, 11, shades)
	# A flap and tab on top of the forearm.
	_cloth(k, SLEEVE.darkened(0.2))
	k.box(Vector3(0.0, 0.05, 0.215), Vector3(0.042, 0.008, 0.07), 0.003)
	_cloth(k, STRAP.darkened(0.2))
	k.box(Vector3(0.0, 0.0548, 0.19), Vector3(0.018, 0.004, 0.012), 0.0012)
	return k
