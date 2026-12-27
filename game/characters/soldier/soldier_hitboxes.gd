class_name SoldierHitboxes
extends RefCounted
## The body parts bullets look for, riding on the bones so they fit the body in every pose.

## bone, zone, bone the shape reaches to (or ""), radius or box size, where from the bone when at rest.
const PARTS := [
	["Head", &"head", "", Vector2(0.108, 0.285), Vector3(0.0, 0.09, -0.032)],
	# The neck and the slope of the shoulders beside it.
	["neck_01", &"head", "", Vector2(0.07, 0.17), Vector3(0.0, 0.035, 0.0)],
	["spine_03", &"chest", "", Vector3(0.30, 0.12, 0.24), Vector3(0.0, 0.155, -0.005)],
	["spine_03", &"chest", "", Vector3(0.36, 0.22, 0.36), Vector3(0.0, 0.0, -0.035)],
	["spine_02", &"chest", "", Vector3(0.36, 0.14, 0.36), Vector3(0.0, 0.02, -0.04)],
	["spine_01", &"stomach", "", Vector3(0.33, 0.13, 0.30), Vector3(0.0, 0.012, -0.03)],
	["pelvis", &"stomach", "", Vector3(0.33, 0.19, 0.28), Vector3(0.0, -0.035, -0.015)],
	["upperarm_r", &"limb", "lowerarm_r", 0.08, Vector3.ZERO],
	["upperarm_l", &"limb", "lowerarm_l", 0.08, Vector3.ZERO],
	["lowerarm_r", &"limb", "hand_r", 0.07, Vector3.ZERO],
	["lowerarm_l", &"limb", "hand_l", 0.07, Vector3.ZERO],
	["hand_r", &"limb", "middle_01_r", 0.066, Vector3.ZERO],
	["hand_l", &"limb", "middle_01_l", 0.066, Vector3.ZERO],
	["thigh_r", &"limb", "calf_r", 0.106, Vector3.ZERO],
	["thigh_l", &"limb", "calf_l", 0.106, Vector3.ZERO],
	["calf_r", &"limb", "foot_r", 0.085, Vector3.ZERO],
	["calf_l", &"limb", "foot_l", 0.085, Vector3.ZERO],
	["foot_r", &"limb", "", Vector3(0.15, 0.14, 0.28), Vector3(0.008, -0.03, -0.045)],
	["foot_l", &"limb", "", Vector3(0.15, 0.14, 0.28), Vector3(-0.008, -0.03, -0.045)],
]

var boxes: Array[Hitbox] = []
var _bones := PackedInt32Array()
var _offsets: Array[Transform3D] = []


func _init(holder: Node3D, rig: SoldierRig, health: Health) -> void:
	for part: Array in PARTS:
		var box := Hitbox.new()
		box.zone = part[1]
		box.health = health
		var shape := CollisionShape3D.new()
		var bone := rig.id(part[0])
		var offset := Transform3D(Basis.IDENTITY, part[4])
		if part[2] != "":
			# A capsule from this joint to the next.
			var along := rig.rest[rig.id(part[2])] - rig.rest[bone]
			var long := along.length()
			if part[0].begins_with("hand"):
				# On past the knuckles to the curled fingers.
				long += 0.04
				along = along.normalized() * long
			var form := CapsuleShape3D.new()
			form.radius = part[3]
			form.height = long + form.radius * 1.3
			shape.shape = form
			offset = Transform3D(Basis(Quaternion(Vector3.UP, along.normalized())), along * 0.5)
		elif part[3] is Vector2:
			var form := CapsuleShape3D.new()
			form.radius = part[3].x
			form.height = part[3].y
			shape.shape = form
		else:
			var form := BoxShape3D.new()
			form.size = part[3]
			shape.shape = form
		box.add_child(shape)
		holder.add_child(box)
		boxes.append(box)
		_bones.append(bone)
		_offsets.append(offset)


func follow(rig: SoldierRig) -> void:
	for i in boxes.size():
		boxes[i].transform = rig.bone_place(_bones[i]) * _offsets[i]


func set_live(live: bool) -> void:
	for box in boxes:
		box.collision_layer = 4 if live else 0
