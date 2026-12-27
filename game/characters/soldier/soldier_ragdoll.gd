class_name SoldierRagdoll
extends RefCounted
## A dead body falling under its own weight (PhysicalBoneSimulator3D with Jolt), pushed by how it was
## running and by what hit it. Once still it is frozen into the skeleton and costs nothing.

const LAYER := 8
## bone, bone it reaches to, radius, mass, joint: cone (swing, twist) or hinge (lowest, highest).
const PARTS := [
	["pelvis", "spine_01", 0.13, 14.0, "cone", 30.0, 20.0],
	["spine_01", "spine_03", 0.13, 12.0, "cone", 22.0, 15.0],
	["spine_03", "neck_01", 0.15, 16.0, "cone", 22.0, 15.0],
	["Head", "", 0.11, 5.0, "cone", 38.0, 30.0],
	["upperarm_r", "lowerarm_r", 0.055, 2.4, "cone", 75.0, 40.0],
	["upperarm_l", "lowerarm_l", 0.055, 2.4, "cone", 75.0, 40.0],
	["lowerarm_r", "middle_01_r", 0.045, 1.8, "hinge", -5.0, 130.0],
	["lowerarm_l", "middle_01_l", 0.045, 1.8, "hinge", -5.0, 130.0],
	["thigh_r", "calf_r", 0.085, 9.0, "cone", 55.0, 20.0],
	["thigh_l", "calf_l", 0.085, 9.0, "cone", 55.0, 20.0],
	["calf_r", "foot_r", 0.065, 5.0, "hinge", -135.0, 3.0],
	["calf_l", "foot_l", 0.065, 5.0, "hinge", -135.0, 3.0],
	["foot_r", "ball_r", 0.055, 1.2, "cone", 20.0, 10.0],
	["foot_l", "ball_l", 0.055, 1.2, "cone", 20.0, 10.0],
]

var rig: SoldierRig
var running := false

var _simulator: PhysicalBoneSimulator3D
var _bodies: Array[PhysicalBone3D] = []
var _ids := PackedInt32Array()
var _still := 0.0
var _age := 0.0


func _init(of: SoldierRig) -> void:
	rig = of


func _build() -> void:
	_simulator = PhysicalBoneSimulator3D.new()
	rig.skeleton.add_child(_simulator)
	for part: Array in PARTS:
		var bone := rig.id(part[0])
		var along := Vector3(0.0, 0.17, -0.02) if part[1] == "" else rig.rest[rig.id(part[1])] - rig.rest[bone]
		var long := along.length()
		var way := along / long
		var body := PhysicalBone3D.new()
		body.name = part[0]
		body.set("bone_name", part[0])
		body.body_offset = Transform3D(Basis(Quaternion(Vector3.UP, way)), along * 0.5)
		var shape := CollisionShape3D.new()
		var form := CapsuleShape3D.new()
		form.radius = part[2]
		form.height = maxf(long + form.radius * 0.6, form.radius * 2.0)
		shape.shape = form
		body.add_child(shape)
		body.mass = part[3]
		body.friction = 0.9
		body.linear_damp = 0.05
		body.angular_damp = 1.2
		body.collision_layer = LAYER
		body.collision_mask = 1
		var frame: Basis
		if part[4] == "cone":
			body.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
			# The cone's middle line runs along the bone.
			frame = Basis(way, way.cross(Vector3.RIGHT).normalized(), way.cross(way.cross(Vector3.RIGHT)).normalized())
		else:
			body.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE
			# A hinge turns about its z: across the body.
			frame = Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT)
		body.joint_offset = body.body_offset.affine_inverse() * Transform3D(frame, Vector3.ZERO)
		_simulator.add_child(body)
		if part[4] == "cone":
			body.set("joint_constraints/swing_span", part[5])
			body.set("joint_constraints/twist_span", part[6])
		else:
			body.set("joint_constraints/angular_limit_enabled", true)
			body.set("joint_constraints/angular_limit_lower", part[5])
			body.set("joint_constraints/angular_limit_upper", part[6])
		_bodies.append(body)
		_ids.append(bone)


## Let go of the pose. velocity is what the body had; push is the blow, on the named bone.
func start(velocity: Vector3, push: Vector3, bone: String, lift: float) -> void:
	if _simulator == null:
		_build()
	running = true
	_still = 0.0
	_age = 0.0
	_simulator.active = true
	# The shoulder pieces are not simulated: left square to the collar bone, they give a little with each arm.
	for side in SoldierRig.SIDES:
		rig.skeleton.set_bone_pose_rotation(rig.id("shoulder_" + side), Quaternion.IDENTITY)
	var base := rig.skeleton.global_transform
	for i in _bodies.size():
		_bodies[i].global_transform = base * rig.bone_place(_ids[i]) * _bodies[i].body_offset
	_simulator.physical_bones_start_simulation()
	for body in _bodies:
		var spread := Vector3(randf_range(-0.6, 0.6), randf_range(-0.3, 0.3), randf_range(-0.6, 0.6))
		body.linear_velocity = velocity + push * 0.3 + spread + Vector3.UP * lift
		body.angular_velocity = Vector3(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0), randf_range(-2.0, 2.0))
		# Knees fold as they give, each its own amount, so no two end laid out alike.
		var joint := String(body.name)
		if joint.begins_with("calf"):
			body.angular_velocity += base.basis * Vector3(-randf_range(1.0, 7.0), 0.0, 0.0)
		elif joint.begins_with("thigh"):
			body.angular_velocity += base.basis * Vector3(randf_range(0.0, 3.0), 0.0, randf_range(-1.5, 1.5))
		if body.name == bone:
			body.linear_velocity += push * 1.6


## Returns true on the frame the body comes to rest.
func tick(delta: float) -> bool:
	if not running:
		return false
	_age += delta
	var fastest := 0.0
	for body in _bodies:
		fastest = maxf(fastest, body.linear_velocity.length() + body.angular_velocity.length() * 0.1)
	_still = _still + delta if fastest < 0.25 else 0.0
	if _age < 1.0 or (_still < 0.35 and _age < 5.0):
		return false
	_freeze()
	return true


## Where each simulated bone ended up, written into the skeleton's own pose.
func _freeze() -> void:
	var into := rig.skeleton.global_transform.affine_inverse()
	var skeleton := rig.skeleton
	var found := {}
	for i in _bodies.size():
		found[_ids[i]] = into * _bodies[i].global_transform * _bodies[i].body_offset.affine_inverse()
	stop()
	for bone in rig.rest.size():
		var parent := rig.parents[bone]
		if parent < 0:
			continue
		if found.has(bone):
			var at: Transform3D = found[bone]
			rig.turns[bone] = at.basis.orthonormalized()
			rig.places[bone] = at.origin
		else:
			var local := Basis(skeleton.get_bone_pose_rotation(bone))
			rig.turns[bone] = rig.turns[parent] * local
			rig.places[bone] = rig.places[parent] + rig.turns[parent] * skeleton.get_bone_pose_position(bone)
		skeleton.set_bone_pose_rotation(bone, (rig.turns[parent].transposed() * rig.turns[bone]).get_rotation_quaternion())
		skeleton.set_bone_pose_position(bone, rig.turns[parent].transposed() * (rig.places[bone] - rig.places[parent]))
	for s in 2:
		rig.settle_shoulder(s)
		var shoulder := rig.id("shoulder_" + SoldierRig.SIDES[s])
		var parent := rig.turns[rig.parents[shoulder]]
		skeleton.set_bone_pose_rotation(shoulder, (parent.transposed() * rig.turns[shoulder]).get_rotation_quaternion())
	rig.forget()


func stop() -> void:
	if not running:
		return
	running = false
	_simulator.physical_bones_stop_simulation()
	_simulator.active = false


## How high the hips are, for the thud of landing.
func hips() -> Vector3:
	return _bodies[0].global_position if running else middle()


## Where the body lies, for a camera or a test.
func middle() -> Vector3:
	return rig.skeleton.global_transform * rig.places[rig.id("spine_01")]
