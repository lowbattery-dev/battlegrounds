extends RefCounted
## Builds what the left hand holds that is no part of a gun: the combat knife and the grenade.

const Kit := preload("res://weapons/viewmodel/mesh_kit.gd")


## Held with the handle along z through the origin, blade forward.
static func knife() -> Kit:
	var k := Kit.new(41)
	k.polymer(Kit.RUBBER)
	k.rod(Vector3(0, 0, 0.06), Vector3(0, 0, -0.045), 0.0135, 8, 0.0125, 0.003)
	k.knurl(Vector3(0, 0, 0.045), Vector3(0, 0, -0.03), 0.013, 10, 4)
	k.metal(Kit.STEEL)
	k.box(Vector3(0, 0, -0.052), Vector3(0.014, 0.05, 0.01), 0.0025)
	k.rod(Vector3(0, 0, 0.058), Vector3(0, 0, 0.07), 0.0155, 8)
	# A clip-point blade, on its edge.
	k.paint(Kit.BRIGHT, 0.85, 0.25)
	k.extrude(PackedVector2Array([Vector2(-0.056, -0.016), Vector2(-0.19, -0.015), Vector2(-0.232, 0.004),
		Vector2(-0.175, 0.012), Vector2(-0.056, 0.014)]), 0.0, 0.0034, 0.0028)
	k.paint(Kit.DARK, 0.3, 0.6)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(side * 0.0035, 0.004, -0.115), Vector3(0.0006, 0.004, 0.09), 0.0002)
	return k


## A round fragmentation grenade, centred on the origin.
static func grenade() -> Kit:
	var k := Kit.new(42)
	k.paint(Kit.OLIVE, 0.3, 0.55)
	k.lathe(Vector3(0, -0.034, 0), Vector3(0, 0.034, 0), PackedVector2Array([Vector2(0.0, 0.012), Vector2(0.008, 0.026),
		Vector2(0.022, 0.033), Vector2(0.044, 0.033), Vector2(0.058, 0.026), Vector2(0.068, 0.012)]), 12)
	k.paint(Kit.WHITE, 0.0, 0.7)
	k.rod(Vector3(0, 0.002, 0), Vector3(0, 0.008, 0), 0.0337, 12)
	k.metal(Kit.GREY)
	k.rod(Vector3(0, 0.03, 0), Vector3(0, 0.05, 0), 0.0095, 8)
	# The lever down one side.
	k.box(Vector3(-0.014, 0.047, 0.0), Vector3(0.026, 0.004, 0.012), 0.0012, Basis(Vector3.BACK, 0.35))
	k.box(Vector3(-0.032, 0.022, 0.0), Vector3(0.004, 0.044, 0.011), 0.0012, Basis(Vector3.BACK, -0.28))
	return k


## The safety pin and its ring, which is pulled away.
static func pin() -> Kit:
	var k := Kit.new(43)
	k.paint(Kit.BRIGHT, 0.85, 0.3)
	k.rod(Vector3(-0.004, 0.047, 0.0), Vector3(0.012, 0.047, 0.0), 0.0018, 6)
	var ring := PackedVector3Array()
	for i in 13:
		var angle := TAU * i / 12.0
		ring.append(Vector3(0.022 + cos(angle) * 0.011, 0.047 + sin(angle) * 0.011, 0.0))
	k.tube(ring, 0.0016, 5, false)
	return k
