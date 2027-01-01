extends Node3D
## The soldier in the lobby: one of the library's people in the outfit of the chosen kit, standing with
## its gun as somebody who knows what he is doing, breathing, shifting his weight, looking at you.
## Give him a kit with show_kit() and the camera with look_at_eye(). He brings no lamps of his own.

const Studio := preload("res://ui/gun_studio.gd")
const Star := preload("res://ui/lobby/place/star.gd")
## Outfit by the kit's place: Assault, Quiet, Close, Long Shot, Support.
const OUTFITS: Array[String] = ["lantern_assault", "lantern_quiet", "lantern_close", "lantern_long", "lantern_support"]
## How far he is turned from the camera: his left shoulder leads.
const TURNED := deg_to_rad(147.0)
## Seconds a new gun takes to come up, to be looked at and to go back.
const DRAW := 0.22
const LOOK := 1.9
const CHANGE_CLOTHES := 0.45
## For each way of holding: where the right hand's grip is from the right shoulder, and the gun's turn
## (to his left), tilt (muzzle up) and cant.
const STANCES := {
	&"rifle": [Vector3(-0.045, -0.34, -0.22), 1.2, -0.45, 0.25],
	&"smg": [Vector3(-0.05, -0.28, -0.25), 1.05, -0.25, 0.15],
	&"upright": [Vector3(-0.03, -0.49, -0.2), 0.1, 1.3, -0.05],
	&"heavy": [Vector3(0.02, -0.43, -0.16), 1.3, -0.14, 0.1],
	&"pistol": [Vector3(-0.17, -0.45, -0.3), 0.16, -0.72, 0.0],
}

var _turn := Node3D.new()
var _gun_holder := Node3D.new()
var _rig: SoldierRig
var _body: MeshInstance3D
var _leaving: Node3D
var _outfit := ""
var _kit: Kit
var _data: WeaponData
var _hold: SoldierHold
var _pose := SoldierPose.new()
var _eye_at := Vector3(0.0, 1.5, 5.0)
var _dice := RandomNumberGenerator.new()
var _clock := 0.0
## Seconds since a new gun was taken up, and since new clothes were put on.
var _drawn := 99.0
var _clothed := 99.0
var _weight := 1.0
var _weight_want := 1.0
var _weight_next := 7.0
var _glance := Vector2.ZERO
var _glance_want := Vector2.ZERO
var _glance_next := 4.0
var _blink_next := 2.0
var _habit := &""
var _habit_at := 0.0
var _habit_next := 9.0


func _ready() -> void:
	_dice.seed = 7
	_turn.rotation.y = TURNED
	add_child(_turn)
	_turn.add_child(_gun_holder)


## Dress and arm him for this kit.
func show_kit(kit: Kit) -> void:
	_kit = kit
	var place := Loadout.kits().find(kit)
	if place < 0:
		place = Loadout.chosen()
	var outfit := OUTFITS[place % OUTFITS.size()]
	if not ResourceLoader.exists(SoldierLook.PERSON % outfit):
		outfit = OUTFITS[0]
	var gun := kit.first()
	if outfit != _outfit:
		_wear(outfit)
		if _hold:
			# Into the new hands as the old ones let go.
			SoldierGrip.close(_rig, SoldierLook.person(_outfit), _hold, true)
	if _data == null or _data.key != gun.key:
		_take(gun)


## Where the camera is, in the world: what he looks at.
func look_at_eye(point: Vector3) -> void:
	_eye_at = point


## Where a boot stands on the floor, for the shade under it.
func foot(side: int) -> Vector3:
	return _turn.transform * _pose.feet[side]


func _wear(outfit: String) -> void:
	var first := _outfit == ""
	_outfit = outfit
	if _rig:
		# The old clothes stay a moment longer and thin out over the new.
		if _leaving:
			_leaving.queue_free()
		_leaving = _rig.skeleton
		_clothed = 0.0
	_rig = SoldierRig.new(SoldierLook.person(outfit))
	# His poses are made for his own build.
	_rig.as_standard = false
	_turn.add_child(_rig.skeleton)
	_body = MeshInstance3D.new()
	_body.mesh = SoldierLook.mesh(outfit, 0)
	_body.custom_aabb = AABB(Vector3(-1.4, -0.4, -1.6), Vector3(2.8, 2.8, 3.2))
	_rig.skeleton.add_child(_body)
	_body.skin = _rig.skin()
	_body.skeleton = _body.get_path_to(_rig.skeleton)
	# His own material, so that he can fade without the others of his kind doing so.
	_body.material_override = SoldierLook.material(outfit, 0, true)
	_body.material_override.set_shader_parameter(&"rim", 0.1)
	_body.layers = Star.LAYER
	_cast_on_the_floor()
	if first:
		_clothed = 99.0


## He is drawn in a picture of his own: in the hall a double that nobody sees throws his shadow.
func _cast_on_the_floor() -> void:
	var double := MeshInstance3D.new()
	double.mesh = _body.mesh
	double.custom_aabb = _body.custom_aabb
	double.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	double.material_override = StandardMaterial3D.new()
	_body.add_child(double)
	double.skin = _body.skin
	double.skeleton = double.get_path_to(_rig.skeleton)


func _take(gun: WeaponData) -> void:
	var first := _data == null
	_data = gun
	_hold = SoldierHold.of(gun.key)
	_drawn = 99.0 if first else 0.0
	_habit = &""
	_habit_next = 9.0
	if first:
		_dress_gun()


## The real gun with everything mounted on it, and his fingers closed round it.
func _dress_gun() -> void:
	for child in _gun_holder.get_children():
		child.queue_free()
	var dressed := Node3D.new()
	_gun_holder.add_child(dressed)
	Studio.dress(dressed, Viewmodel.model_for(_data))
	Star.take(dressed)
	dressed.position = Vector3.ZERO
	SoldierGrip.close(_rig, SoldierLook.person(_outfit), _hold, true)


func _stance() -> StringName:
	if _hold.stance == SoldierHold.Stance.PISTOL or _hold.stance == SoldierHold.Stance.BLADE:
		return &"pistol"
	match _data.group:
		WeaponData.Group.SMG:
			return &"smg"
		WeaponData.Group.SHOTGUN:
			return &"smg"
		WeaponData.Group.SNIPER:
			return &"upright"
		WeaponData.Group.LMG:
			return &"heavy"
	return &"rifle"


func _process(delta: float) -> void:
	if _rig == null or not is_visible_in_tree():
		return
	_clock += delta
	var was := _drawn
	_drawn += delta
	if was < DRAW and _drawn >= DRAW:
		_dress_gun()
	_clothes(delta)
	_live(delta)
	_stand()
	_rig.solve_trunk(_pose)
	_arms()
	_rig.solve_limbs(_pose)
	_face()
	if _leaving:
		_follow(_leaving)


func _clothes(delta: float) -> void:
	_clothed += delta
	var t := clampf(_clothed / CHANGE_CLOTHES, 0.0, 1.0)
	(_body.material_override as ShaderMaterial).set_shader_parameter(&"present", smoothstep(0.0, 0.8, t))
	if _leaving == null:
		return
	for mesh: MeshInstance3D in _leaving.get_children():
		(mesh.material_override as ShaderMaterial).set_shader_parameter(&"present", 1.0 - smoothstep(0.55, 1.0, t))
	if t >= 1.0:
		_leaving.queue_free()
		_leaving = null


## The old clothes move as the new ones do while they thin out.
func _follow(old: Skeleton3D) -> void:
	for i in old.get_bone_count():
		var j := _rig.skeleton.find_bone(old.get_bone_name(i))
		if j >= 0:
			old.set_bone_pose_rotation(i, _rig.skeleton.get_bone_pose_rotation(j))
			if old.get_bone_name(i) == "pelvis":
				old.set_bone_pose_position(i, _rig.skeleton.get_bone_pose_position(j))


## The quiet things somebody does while waiting: none on a beat one could count.
func _live(delta: float) -> void:
	_weight_next -= delta
	if _weight_next <= 0.0:
		_weight_next = _dice.randf_range(6.0, 13.0)
		_weight_want = -signf(_weight_want) * _dice.randf_range(0.45, 1.0)
	_weight += (_weight_want - _weight) * minf(delta * 1.3, 1.0)
	_glance_next -= delta
	if _glance_next <= 0.0:
		if _glance_want == Vector2.ZERO:
			_glance_want = Vector2(_dice.randf_range(0.3, 0.6) * (1.0 if _dice.randf() < 0.5 else -1.0), _dice.randf_range(-0.08, 0.05))
			_glance_next = _dice.randf_range(0.9, 2.2)
		else:
			_glance_want = Vector2.ZERO
			_glance_next = _dice.randf_range(4.0, 9.0)
	_glance += (_glance_want - _glance) * minf(delta * 4.0, 1.0)
	if _habit != &"":
		_habit_at += delta
		if _habit_at > 1.8:
			_habit = &""
			_habit_next = _dice.randf_range(8.0, 16.0)
		return
	_habit_next -= delta
	if _habit_next <= 0.0 and _drawn > LOOK + 1.0:
		_habit = [&"tap", &"shoulders", &"settle"][_dice.randi() % 3]
		_habit_at = 0.0


## 0 up to 1 and back over a habit.
func _swell(from: float, to: float) -> float:
	return smoothstep(from, from + 0.35, _habit_at) * (1.0 - smoothstep(to - 0.35, to, _habit_at))


## Feet, hips, chest and head: the weight on one leg, the hips tilted and the shoulders against them.
func _stand() -> void:
	var joints := _rig.rest
	var ankle := joints[_rig.id("foot_r")].y
	var hip := joints[_rig.id("thigh_r")]
	var leg := hip.distance_to(joints[_rig.id("calf_r")]) + joints[_rig.id("calf_r")].distance_to(joints[_rig.id("foot_r")])
	var tall := joints[_rig.id("pelvis")].y - hip.y
	var breath := sin(_clock * 1.55)
	var sway := sin(_clock * 0.43) * 0.6 + sin(_clock * 0.71 + 2.0) * 0.4
	var shrug := _swell(0.0, 1.3) if _habit == &"shoulders" else 0.0
	_pose.reset()
	_pose.feet = [Vector3(0.135, ankle, 0.035), Vector3(-0.16, ankle, -0.1)]
	_pose.foot_turns = [Basis(Vector3.UP, -0.3), Basis(Vector3.UP, 0.12)]
	_pose.knees = [Vector3(0.22, 0.0, -1.0), Vector3(-0.06, 0.0, -1.0)]
	var x := 0.052 * _weight + 0.004 * sway
	_pose.hips_at = Vector3(x - 0.01, 0.0, 0.0)
	# As high as the leg that carries the weight allows, the knee just off straight.
	var foot := _pose.feet[0 if _weight >= 0.0 else 1]
	var off := Vector2(foot.x - x - (absf(hip.x) if _weight >= 0.0 else -absf(hip.x)), foot.z).length()
	_pose.hips_at.y = ankle + sqrt(maxf(pow(leg - 0.006, 2.0) - off * off, 0.1)) + tall - 0.004 * (1.0 - absf(_weight))
	_pose.hips = Basis(Vector3.BACK, 0.055 * _weight) * Basis(Vector3.UP, 0.04 * _weight)
	_pose.chest = Basis(Vector3.UP, -0.1 - 0.03 * _weight) * Basis(Vector3.BACK, -0.035 * _weight + 0.006 * sway) \
			* Basis(Vector3.RIGHT, 0.025 + 0.016 * breath - 0.09 * shrug)
	# The head turns back to the camera, level, from under the helmet.
	var to := _turn.global_transform.affine_inverse() * _eye_at - (_pose.hips_at + Vector3(0.0, 0.72, 0.0))
	var yaw := clampf(atan2(-to.x, -to.z), -0.85, 0.85) + _glance.x
	var pitch := atan2(to.y, Vector2(to.x, to.z).length()) - 0.02 + _glance.y
	var down := 0.0
	if _drawn < LOOK:
		# Looking at what is now in his hands.
		down = smoothstep(0.15, 0.55, _drawn) * (1.0 - smoothstep(LOOK - 0.55, LOOK, _drawn))
		yaw = lerpf(yaw, -0.05, down)
		pitch = lerpf(pitch, -0.55, down)
	_pose.head = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch + 0.008 * breath) * Basis(Vector3.BACK, -0.05)


func _arms() -> void:
	var stance := _stance()
	var right_shoulder := _rig.shoulder(0)
	var breath := sin(_clock * 1.55 - 0.5)
	var spec: Array = STANCES[stance]
	var grip: Vector3 = spec[0]
	var turn := Basis(Vector3.UP, spec[1]) * Basis(Vector3.RIGHT, spec[2]) * Basis(Vector3.BACK, spec[3])
	var at: Vector3 = right_shoulder + grip + Vector3(0.0, 0.004 * breath, 0.0)
	if _habit == &"settle":
		var lift := _swell(0.2, 1.3)
		at += Vector3(0.0, 0.035 * lift, 0.01 * lift)
		turn = turn * Basis(Vector3.RIGHT, 0.09 * lift)
	if _drawn < LOOK:
		# Down and out of sight of the chest, up with the new one, turned to be looked at, and back.
		var dip := smoothstep(0.0, DRAW, _drawn) * (1.0 - smoothstep(DRAW, DRAW + 0.3, _drawn))
		var show := smoothstep(DRAW + 0.05, 0.75, _drawn) * (1.0 - smoothstep(LOOK - 0.5, LOOK, _drawn))
		var held := Basis(Vector3.UP, 1.15) * Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.BACK, 0.55 + 0.25 * sin(_drawn * 3.0))
		at = at.lerp(right_shoulder + Vector3(-0.09, -0.2, -0.3), show) + Vector3(0.0, -0.16 * dip, 0.03 * dip)
		turn = SoldierPose.mix(turn, held, show) * Basis(Vector3.RIGHT, -0.5 * dip)
	var gun := Transform3D(turn, at - turn * _hold.model.grip)
	_gun_holder.transform = gun
	_pose.hands[0] = gun * _hold.right
	_pose.hands[1] = gun * _hold.left
	_pose.open_hands = [0.0, 0.0]
	_pose.elbows = [_pose.chest * Vector3(0.75, -0.62, 0.3), _pose.chest * Vector3(-0.7, -0.7, 0.12)]
	if stance == &"pistol":
		_pose.elbows = [_pose.chest * Vector3(0.9, -0.45, 0.1), _pose.chest * Vector3(-0.9, -0.45, 0.1)]
	if _habit == &"tap" and stance != &"pistol":
		# Two knocks under the magazine to be sure it sits.
		var go := _swell(0.0, 1.7)
		var knock := maxf(sin((_habit_at - 0.55) * 14.0), 0.0) if _habit_at > 0.55 and _habit_at < 1.0 else 0.0
		var under := gun * Transform3D(SoldierHold.WRAP_TURN, _hold.model.load_point + Vector3(-0.04, -0.14 + 0.035 * knock, 0.03))
		_pose.blend_hand(1, under, go)
		_pose.open_hands[1] = 30.0 * go


## Eyes on the camera and a blink now and then.
func _face() -> void:
	var skeleton := _rig.skeleton
	_blink_next -= get_process_delta_time()
	var shut := 0.0
	if _blink_next < 0.14:
		shut = sin(clampf(_blink_next / 0.14, 0.0, 1.0) * PI)
	if _blink_next <= 0.0:
		_blink_next = _dice.randf_range(2.2, 5.5)
	for side in ["r", "l"]:
		var lid := skeleton.find_bone("lid_top_" + side)
		if lid >= 0:
			skeleton.set_bone_pose_position(lid, skeleton.get_bone_rest(lid).origin + Vector3(0.0, -0.009 * shut, 0.001 * shut))
		var eye := skeleton.find_bone("eye_" + side)
		if eye < 0:
			continue
		var head := _rig.id("Head")
		var from := _rig.places[head] + _rig.turns[head] * (_rig.rest[eye] - _rig.rest[head])
		var to := _rig.turns[head].transposed() * (_turn.global_transform.affine_inverse() * _eye_at - from)
		if _drawn < LOOK or _glance_want != Vector2.ZERO:
			to = Vector3(0.0, -0.05, -1.0)
		var yaw := clampf(atan2(-to.x, -to.z), -0.3, 0.3)
		var pitch := clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.2, 0.2)
		skeleton.set_bone_pose_rotation(eye, (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).get_rotation_quaternion())
