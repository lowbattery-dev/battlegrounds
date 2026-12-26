extends RefCounted
## The shapes the two hands can take, and where each one's wrist is when it touches something.
## A hand is placed by saying which point its shape should touch. Zones and sizes: docs/GUNS.md.

## TRIGGER and STOCK are the right hand on the gun; the others serve either hand.
enum Shape { GRIP, FOREGRIP, PISTOL, MAG, HOOK, FLAT, PINCH, BELOW, PUSH, OVERHAND, FIST, TRIGGER, STOCK, NONE }
const NAMES: Array[String] = ["grip", "foregrip", "pistol", "mag", "hook", "flat", "pinch", "below", "push",
	"overhand", "fist", "trigger", "stock"]
## The left wrist, measured from the point the shape touches. A right hand mirrors x.
const WRISTS: Array[Vector3] = [
	Vector3(-0.05, -0.05, 0.065),   # GRIP: touches the underside of a fore-end
	Vector3(-0.055, -0.045, 0.045), # FOREGRIP: the middle of an upright front grip
	Vector3(-0.045, -0.04, 0.09),   # PISTOL: the front of the pistol grip, over the right hand
	Vector3(-0.058, -0.09, 0.02),   # MAG: a magazine, a little below the gun
	Vector3(-0.061, -0.044, 0.088), # HOOK: a handle or knob
	Vector3.ZERO,                   # FLAT: its own wrist
	Vector3(-0.06, -0.05, 0.06),    # PINCH: what is held between thumb and finger
	Vector3(-0.055, -0.045, 0.055), # BELOW: the underside of what rests on the palm
	Vector3(-0.045, -0.07, 0.045),  # PUSH: the tip of the thumb
	Vector3(-0.065, 0.015, 0.06),   # OVERHAND: the top of a slide or box
	Vector3(-0.055, -0.03, 0.07),   # FIST: the middle of a knife handle
]

## The right wrist and index knuckle on an upright pistol grip, from the gun's origin.
const RIGHT_WRIST := Vector3(0.036, -0.07, 0.112)
const INDEX_KNUCKLE := Vector3(0.029, -0.02, 0.036)
## The right hand on a rifle stock's wrist is the same hand, turned about this point.
const STOCK_PIVOT := Vector3(0.0, -0.012, 0.03)
const STOCK_ANGLE := -0.62

## What each hold's hand shape touches when the model gives no offset.
const GUARD_POINT := Vector3(0.0, 0.016, -0.28)
const FOREGRIP_POINT := Vector3(0.0, -0.045, -0.2)
const PISTOL_POINT := Vector3(0.0, -0.065, 0.005)
const MAGAZINE_POINT := Vector3(0.0, -0.1, -0.09)
## Where a hand with nothing to do waits, out of sight.
const AWAY := Vector3(-0.2, -0.32, -0.05)

static var _meshes := {}


## Where the wrist goes so the shape touches "point". right mirrors it.
static func wrist(shape: Shape, point: Vector3, right: bool = false) -> Vector3:
	var offset: Vector3 = WRISTS[shape]
	if right:
		offset.x = -offset.x
	return point + offset


static func stock_turned(point: Vector3) -> Vector3:
	return STOCK_PIVOT + Basis(Vector3.RIGHT, STOCK_ANGLE) * (point - STOCK_PIVOT)


static func hold_shape(hold: GunModel.Hold) -> Shape:
	match hold:
		GunModel.Hold.FOREGRIP: return Shape.FOREGRIP
		GunModel.Hold.PISTOL: return Shape.PISTOL
		GunModel.Hold.MAGAZINE: return Shape.MAG
		GunModel.Hold.NONE: return Shape.NONE
	return Shape.GRIP


## Where the left wrist rests for this gun.
static func left_rest(model: GunModel) -> Vector3:
	if model.left_wrist.is_finite():
		return model.left_wrist
	var shape := hold_shape(model.hold)
	var point := GUARD_POINT
	match shape:
		Shape.FOREGRIP: point = FOREGRIP_POINT
		Shape.PISTOL: point = PISTOL_POINT
		Shape.MAG: point = MAGAZINE_POINT
		Shape.NONE: return AWAY
	return wrist(shape, point) + model.hold_offset


static func right_rest(model: GunModel) -> Vector3:
	return (stock_turned(RIGHT_WRIST) if model.stock_wrist else RIGHT_WRIST) + model.grip_offset


static func mesh_path(shape: Shape, right: bool) -> String:
	var mirrored := "_r" if right and shape < Shape.TRIGGER else ""
	return "res://weapons/viewmodel/meshes/hand_%s%s.res" % [NAMES[shape], mirrored]


static func mesh(shape: Shape, right: bool) -> Mesh:
	var path := mesh_path(shape, right)
	if not _meshes.has(path):
		_meshes[path] = load(path)
	return _meshes[path]
