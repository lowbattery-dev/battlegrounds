class_name ViewArm
extends Node3D
## One of the player's arms: a skinned glove and sleeve with named finger poses.
## This node's transform is the wrist in the viewmodel's space: fingers along -z, back of the hand +y,
## thumb of the right hand towards -x. Set "left" before adding it to the tree.
## Poses and where each holds its object come from poses.json, made by art/hands/poses.py.

const DIR := "res://weapons/viewmodel/hands/"
const SHADER := preload("res://weapons/viewmodel/skin.gdshader")
## Seconds each digit waits before it follows a new pose: index first, little finger last.
const DELAYS := {"index": 0.0, "thumb": 0.012, "middle": 0.024, "ring": 0.048, "pinky": 0.072}
## No change of pose is quicker than this, so fingers never jump.
const QUICKEST := 0.05
## How long the sleeve is from wrist to elbow. It stretches to reach an elbow further off, or its
## open end would show when a hand goes far forward.
const SLEEVE := 0.42
const MOST_STRETCH := 1.9

static var _table: Dictionary = {}
static var _materials: Dictionary = {}

@export var left: bool = false
## Set false to freeze the little finger movements, for still pictures.
var alive: bool = true

var _skeleton: Skeleton3D
## One entry for each posed bone: index, rest rotation, turning axes in its own frame, digit,
## angles it comes from and goes to, and how much it curls on a squeeze.
var _bones: Array[Dictionary] = []
var _forearm: int = -1
var _forearm_rest: Basis
var _forearm_parent: Basis
var _settled: bool = false
var _frame: int = 0
var _elbow := Vector3(0.0, -0.2, 0.3)
var _pose: StringName = &""
var _clock: float = 9.0
var _length: float = QUICKEST
var _squeeze: float = 0.0
var _time: float = 0.0


static func table() -> Dictionary:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string(DIR + "poses.json"))
	return _table


static func pose_names() -> Array[StringName]:
	var names: Array[StringName] = []
	for key: String in table().poses:
		names.append(StringName(key))
	return names


## One material for both gloves and one for both sleeves. Set view_fov on these.
static func materials() -> Array[ShaderMaterial]:
	for part: String in ["glove", "sleeve"]:
		if not _materials.has(part):
			var material := ShaderMaterial.new()
			material.shader = SHADER
			for map: Array in [["colour_map", "albedo"], ["normal_map", "normal"], ["orm_map", "orm"]]:
				material.set_shader_parameter(map[0], load(DIR + "textures/%s_%s.png" % [part, map[1]]))
			_materials[part] = material
	return [_materials.glove, _materials.sleeve]


func _ready() -> void:
	var side := "left" if left else "right"
	var model := (load(DIR + "model/arm_%s.glb" % side) as PackedScene).instantiate()
	add_child(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = materials()[1 if mesh.name.begins_with("Sleeve") else 0]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.layers = 2
		# Drawn with its own field of view, so the camera must not cull it by the world's.
		mesh.extra_cull_margin = 2.0
	_forearm = _skeleton.find_bone("forearm")
	_forearm_rest = _skeleton.get_bone_global_rest(_forearm).basis
	_forearm_parent = _skeleton.get_bone_global_rest(_skeleton.get_bone_parent(_forearm)).basis.inverse()
	var axes: Dictionary = table().axes[side]
	for bone_name: String in axes:
		var bone := _skeleton.find_bone(bone_name)
		var to_bone := _skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse()
		var turning: Array[Vector3] = []
		for a: Array in axes[bone_name]:
			turning.append((to_bone * Vector3(a[0], a[1], a[2])).normalized())
		var digit := bone_name.trim_prefix("palm_").rstrip("123")
		var zeros := PackedFloat32Array()
		zeros.resize(turning.size())
		var squeeze := 0.0
		if not bone_name.begins_with("palm_"):
			squeeze = 0.35 if digit == "thumb" else 1.0
		_bones.append({"name": bone_name, "bone": bone, "rest": _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion(),
			"axes": turning, "digit": digit, "from": zeros.duplicate(), "to": zeros.duplicate(), "squeeze": squeeze,
			"phase": randf() * TAU, "held": Quaternion.IDENTITY})
	var first := _pose if _pose != &"" else &"relaxed"
	_pose = &""
	set_pose(first, 0.0)
	_clock = 9.0
	_settled = false
	_apply()
	aim_elbow(_elbow if _elbow != Vector3(0.0, -0.2, 0.3) else transform * _elbow)


## Move the fingers to a named pose over about "seconds", each digit a moment after the last.
func set_pose(pose_name: StringName, seconds: float = 0.15) -> void:
	if pose_name == _pose:
		return
	var poses: Dictionary = table().poses
	if not poses.has(String(pose_name)):
		push_warning("ViewArm: no pose called %s" % pose_name)
		return
	_pose = pose_name
	if _skeleton == null:
		return
	var angles: Dictionary = poses[String(pose_name)].angles
	for entry in _bones:
		entry.from = _angles_now(entry)
		var goal := PackedFloat32Array()
		goal.resize((entry.axes as Array).size())
		if angles.has(entry.name):
			for i in goal.size():
				goal[i] = angles[entry.name][i]
		entry.to = goal
	_length = maxf(seconds, QUICKEST)
	_clock = 0.0
	_settled = false


func current_pose() -> StringName:
	return _pose


## Squeeze a little on top of the pose: 0 none, 1 about ten degrees at every joint.
func curl(amount: float) -> void:
	_squeeze = amount


## Where the pose holds its object, in the wrist's frame. The axes are the gun's: -z forward, y up.
func grip_point(pose_name: StringName = &"") -> Transform3D:
	var g: Array = table().poses[String(pose_name if pose_name != &"" else _pose)].grip
	var basis_ := Basis(Vector3(g[0], g[1], g[2]), Vector3(g[3], g[4], g[5]), Vector3(g[6], g[7], g[8]))
	var at := Vector3(g[9], g[10], g[11])
	if left:
		var mirror := Basis.from_scale(Vector3(-1.0, 1.0, 1.0))
		basis_ = mirror * basis_ * mirror
		at.x = -at.x
	return Transform3D(basis_, at)


## The wrist that puts a pose's grip on "grip", both in the viewmodel's space.
func wrist_for_grip(grip: Transform3D, pose_name: StringName = &"") -> Transform3D:
	return grip * grip_point(pose_name).affine_inverse()


func place_wrist(wrist: Transform3D) -> void:
	transform = wrist
	_point_forearm()


## The sleeve runs from the wrist towards this point, given in the viewmodel's space.
func aim_elbow(at: Vector3) -> void:
	_elbow = at
	_point_forearm()


## Which way the sleeve runs from the wrist, in the viewmodel's space.
func forearm_direction() -> Vector3:
	return (_elbow - transform.origin).normalized()


## The middle of the sleeve's far end, which must never be seen.
func sleeve_end() -> Vector3:
	return transform.origin + forearm_direction() * (0.06 + SLEEVE * _stretch())


func _stretch() -> float:
	return clampf(((transform.affine_inverse() * _elbow).length() - 0.06) / SLEEVE, 1.0, MOST_STRETCH)


func _point_forearm() -> void:
	if _skeleton == null:
		return
	var to := transform.affine_inverse() * _elbow
	if to.length_squared() < 0.0001:
		return
	# Only swing, no twist of its own: the sleeve rolls with the hand, as a forearm does.
	var swing := Basis(Quaternion(Vector3.BACK, to.normalized()))
	var wanted := _forearm_parent * swing * _forearm_rest
	_skeleton.set_bone_pose_rotation(_forearm, wanted.get_rotation_quaternion())
	_skeleton.set_bone_pose_scale(_forearm, Vector3(1.0, _stretch(), 1.0))


func _angles_now(entry: Dictionary) -> PackedFloat32Array:
	var t := smoothstep(0.0, 1.0, (_clock - DELAYS[entry.digit]) / _length)
	var from: PackedFloat32Array = entry.from
	var to: PackedFloat32Array = entry.to
	var out := from.duplicate()
	for i in out.size():
		out[i] = lerpf(from[i], to[i], t)
	return out


func _process(delta: float) -> void:
	_clock += delta
	if alive:
		_time += delta
	_apply()


## While a pose is changing every bone is rebuilt; afterwards only the small idle stir and the squeeze
## are added on the last (bending) axis, for half the bones each frame.
func _apply() -> void:
	_frame += 1
	var first := 0
	var stride := 1
	if _settled:
		if not alive and is_zero_approx(_squeeze):
			return
		first = _frame & 1
		stride = 2
	var moving := _clock < _length + 0.08
	if not moving and not _settled:
		for entry in _bones:
			_finish(entry)
	for n in range(first, _bones.size(), stride):
		var entry := _bones[n]
		var axes: Array[Vector3] = entry.axes
		var last := axes.size() - 1
		var wait: float = DELAYS[entry.digit]
		# A digit that has arrived keeps what it has.
		if not _settled and _clock - wait - _length < 0.05:
			var t := smoothstep(0.0, 1.0, (_clock - wait) / _length)
			var from: PackedFloat32Array = entry.from
			var to: PackedFloat32Array = entry.to
			var turn: Quaternion = entry.rest
			for i in axes.size():
				turn = turn * Quaternion(axes[i], deg_to_rad(lerpf(from[i], to[i], t)))
			entry.held = turn
		var more: float = _squeeze * 9.0
		if alive:
			more += sin(_time * 1.7 + entry.phase) * 0.35 + sin(_time * 0.6 + entry.phase * 3.0) * 0.45
		# The thumb's root has no plain bending axis, so it is left alone.
		if entry.digit == "thumb" and last > 0:
			more = 0.0
		var shown: Quaternion = entry.held
		_skeleton.set_bone_pose_rotation(entry.bone, shown * Quaternion(axes[last], deg_to_rad(more * entry.squeeze)))
	_settled = not moving


## Set a bone exactly on its goal.
func _finish(entry: Dictionary) -> void:
	var axes: Array[Vector3] = entry.axes
	var to: PackedFloat32Array = entry.to
	var turn: Quaternion = entry.rest
	for i in axes.size():
		turn = turn * Quaternion(axes[i], deg_to_rad(to[i]))
	entry.held = turn
