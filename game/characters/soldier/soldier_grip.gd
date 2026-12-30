class_name SoldierGrip
extends RefCounted
## Closes a soldier's fingers round a gun. The player's own hands have been fitted to every gun, finger by
## finger (art/hands/fit.py); this carries those angles over to the hands of a person from the library.

const FINGERS: Array[String] = ["thumb", "index", "middle", "ring", "pinky"]
const PALM_DOWN := Vector3(0.0, -1.0, 0.0)
## Which way the thumb bends towards, for both the fitted hand and the person's.
const THUMB_DOWN := Vector3(0.75, -0.65, 0.0)
## The trigger finger lies along the receiver, out of the guard: this is someone who has been taught.
const STRAIGHT_FINGER := {"index1": [-7.0, 9.0], "index2": [8.0], "index3": [5.0]}

## Each bone's rest of the fitted hands, by side: name to global rest, in the wrist's frame.
static var _fitted := {}


## Close both of the rig's hands on a gun. "disciplined" keeps the trigger finger along the receiver.
static func close(rig: SoldierRig, model: SoldierModel, hold: SoldierHold, disciplined: bool = false) -> void:
	var fits := hold.model.fits
	var poses: Dictionary = ViewArm.table().poses
	var right: Dictionary = fits[&"trigger"].angles if fits.has(&"trigger") else poses.trigger.angles
	if disciplined and hold.stance != SoldierHold.Stance.BLADE:
		right = right.merged(STRAIGHT_FINGER, true)
	var spare := "guard"
	match hold.model.hold:
		GunModel.Hold.FOREGRIP:
			spare = "foregrip"
		GunModel.Hold.MAGAZINE:
			spare = "magazine"
		GunModel.Hold.PISTOL:
			spare = "support"
	var left: Dictionary = fits[&"hold"].angles if fits.has(&"hold") else poses[spare].angles
	rig.grip(0, of(model, 0, right))
	rig.grip(1, of(model, 1, left))


## The finger bones' own turns for one hand: bone name to quaternion. "angles" are those of a fit or pose.
static func of(model: SoldierModel, side: int, angles: Dictionary) -> Dictionary:
	var mine := "r" if side == 0 else "l"
	var rests := _rests(side)
	var axes: Dictionary = ViewArm.table().axes["right" if side == 0 else "left"]
	var frame := (model.right_hand if side == 0 else model.left_hand).orthonormalized()
	var out := {}
	for finger in FINGERS:
		var chain: Array[String] = []
		if finger == "ring" or finger == "pinky":
			chain.append("palm_" + finger)
		for i in 3:
			chain.append("%s%d" % [finger, i + 1])
		var turned := Basis.IDENTITY
		var before := Basis.IDENTITY
		for bone in chain:
			var about: Array = axes[bone]
			var values: Array = angles.get(bone, [])
			for i in values.size():
				var a: Array = about[i]
				turned = turned * Basis(Vector3(a[0], a[1], a[2]).normalized(), deg_to_rad(values[i]))
			if bone.begins_with("palm_"):
				continue
			var joint := bone.right(1).to_int()
			# Which way this part of the fitted finger runs once posed, and the person's at rest.
			var theirs := turned * _along(rests, finger, joint)
			var name := "%s_%02d_%s" % [finger, joint, mine]
			var from := model.bones.find(name)
			var to := model.bones.find("%s_%02d_%s" % [finger, joint + 1, mine])
			var own := frame.transposed() * (model.joints[to] - model.joints[from]).normalized()
			var down := THUMB_DOWN if finger == "thumb" else PALM_DOWN
			if side == 1 and finger == "thumb":
				down.x = -down.x
			var goal := _frame(theirs, turned * _along(rests, finger, joint).cross(down)) * _frame(own, own.cross(down)).transposed()
			out[name] = (frame * before.transposed() * goal * frame.transposed()).get_rotation_quaternion()
			before = goal
	return out


static func _frame(along: Vector3, across: Vector3) -> Basis:
	var x := along.normalized()
	var y := across.slide(x).normalized()
	return Basis(x, y, x.cross(y))


static func _along(rests: Dictionary, finger: String, joint: int) -> Vector3:
	var from := mini(joint, 2)
	var a: Vector3 = rests["%s%d" % [finger, from]]
	var b: Vector3 = rests["%s%d" % [finger, from + 1]]
	return (b - a).normalized()


static func _rests(side: int) -> Dictionary:
	if not _fitted.has(side):
		var arm := (load(ViewArm.DIR + "model/arm_%s.glb" % ("right" if side == 0 else "left")) as PackedScene).instantiate()
		var skeleton: Skeleton3D = arm.find_children("*", "Skeleton3D", true, false)[0]
		var out := {}
		for i in skeleton.get_bone_count():
			out[String(skeleton.get_bone_name(i))] = skeleton.get_bone_global_rest(i).origin
		arm.free()
		_fitted[side] = out
	return _fitted[side]
