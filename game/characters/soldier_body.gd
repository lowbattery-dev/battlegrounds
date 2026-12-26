class_name SoldierBody
extends Node3D
## The body of a fighter as others see it: uniform, gun, movement, and the hitboxes bullets look for.
## It decides nothing. Feed it a BodyState every frame with show_state().
## The parts that do the work are in characters/soldier.

## Beyond these distances from the camera the pose is worked out every 2nd, 3rd or 4th time.
const HALF_RATE := 9.0
const THIRD_RATE := 24.0
const QUARTER_RATE := 45.0
const MESH_RANGES: Array[float] = [0.0, 9.0, 26.0, 0.0]

static var _made := [0, 0, 0]

var team: int = 0

var _health: Health
var _rig: SoldierRig
var _motion := SoldierMotion.new()
var _arms := SoldierArms.new()
var _pose: SoldierPose
var _boxes: SoldierHitboxes
var _ragdoll: SoldierRagdoll
var _gun := SoldierGun.new()
var _gun_id: StringName = &""
var _meshes: Array[MeshInstance3D] = []
var _shadow: MeshInstance3D
var _knife: MeshInstance3D
var _grenade: MeshInstance3D
var _held: StringName = &"frag"
var _dropped: RigidBody3D
var _side := "lantern"
var _head := 0
var _pack := 0
var _inside := false
var _waited := 0.0
var _skip := 0
var _was_down := false
## Seconds left of the flinch before a dying body goes limp; negative once limp.
var _dying := -1.0
var _death := {}


## Make the body for a team. Its hitboxes feed "health"; leave it null for a replay's ghost.
func setup(for_team: int, health: Health = null) -> void:
	team = for_team
	_health = health
	# The body goes where the state says, when it is posed, whatever it hangs under.
	top_level = true
	_side = "corvane" if team == Teams.CORVANE else "lantern"
	# Neighbours in a squad must not be twins.
	var number: int = _made[team]
	_made[team] += 1
	_head = number % SoldierLook.HEADS.size()
	_pack = (number / 2) % SoldierLook.PACKS.size()

	_rig = SoldierRig.new(SoldierLook.model(_side))
	add_child(_rig.skeleton)
	var skin := _rig.skin()
	for level in 3:
		var instance := _body_instance(level, skin)
		instance.visibility_range_begin = MESH_RANGES[level]
		instance.visibility_range_end = MESH_RANGES[level + 1]
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_meshes.append(instance)
	# Shadows come from the middle level: nobody reads a shadow's pockets.
	_shadow = _body_instance(1, skin)
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_shadow.visibility_range_end = 45.0

	add_child(_gun)
	_knife = _prop("knife")
	_grenade = _prop("m67")
	_skip = number % 3
	if health:
		_boxes = SoldierHitboxes.new(self, _rig, health)
	_ragdoll = SoldierRagdoll.new(_rig)


func _body_instance(level: int, skin: Skin) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = SoldierLook.mesh(_side, _head, _pack, level)
	instance.custom_aabb = AABB(Vector3(-1.4, -0.4, -1.6), Vector3(2.8, 2.8, 3.2))
	_rig.skeleton.add_child(instance)
	instance.skin = skin
	instance.skeleton = instance.get_path_to(_rig.skeleton)
	return instance


func _prop(model_name: String) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	var path := "res://weapons/models/%s.res" % model_name
	if ResourceLoader.exists(path):
		var model := load(path) as GunModel
		var tool := SurfaceTool.new()
		for part in model.parts:
			tool.append_from(model.parts[part], 0, Transform3D.IDENTITY)
		out.mesh = tool.commit()
		out.material_override = model.world_skin()
	out.visible = false
	out.visibility_range_end = 30.0
	add_child(out)
	return out


## Pose the body for this moment.
func show_state(state: BodyState, delta: float) -> void:
	if _rig == null:
		return
	if state.down:
		_show_down(state, delta)
		return
	if _was_down:
		_stand_up()
	_waited += delta
	_skip -= 1
	# A body in sight moves only when it is posed, or its planted feet would creep. One out of sight
	# keeps up every time, so that its hitboxes are where its friends' bullets look.
	if _skip > 0 and _seen():
		return
	global_position = state.at
	rotation = Vector3(0.0, deg_to_rad(state.yaw), 0.0)
	# Last Word: rolled onto one side, pistol up.
	if state.last_stand:
		rotation.z = 0.55
		global_position.y += 0.12
	if _skip > 0:
		return
	_skip = _interval()
	_pose_body(state, _waited)
	_waited = 0.0


## In front of the camera, or close enough that a turn of the head would show them.
func _seen() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	var to := global_position - camera.global_position
	return to.length() < 6.0 or to.dot(-camera.global_basis.z) > 0.0


## How many calls pass between poses: fewer for those far off or out of sight.
func _interval() -> int:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 1
	var far := global_position.distance_to(camera.global_position)
	if far > QUARTER_RATE or not _seen():
		return 4
	if far > THIRD_RATE:
		return 3
	return 2 if far > HALF_RATE else 1


func _pose_body(state: BodyState, delta: float) -> void:
	if state.gun != _gun_id:
		_take_gun(state.gun)
	_pose = SoldierPose.new()
	_arms.before_trunk(state, delta, _pose)
	var aimed_head := _pose.head
	var trunk := SoldierPose.new()
	_motion.update(state, delta, trunk, _arms.blade)
	# What the arms asked of the head and chest goes on top of what the legs made of them.
	trunk.head = trunk.head * aimed_head
	trunk.chest = trunk.chest * _pose.chest
	_pose = trunk
	_rig.solve_trunk(_pose)
	_arms.after_trunk(state, delta, _pose, _rig, _motion)
	_rig.solve_limbs(_pose)

	_gun.visible = _arms.gun_shown and _dropped == null
	_gun.transform = _arms.gun
	_gun.work(_arms.magazine_shift, _arms.magazine_shown, _arms.slide, _arms.bolt)
	_knife.visible = _arms.knife_shown
	if _knife.visible:
		_knife.transform = _pose.hands[1] * Transform3D(SoldierHold.GRIP_TURN, Vector3(-0.042, -0.06, 0.09)).affine_inverse()
	_grenade.visible = _arms.grenade_shown
	if _grenade.visible and state.held != _held:
		_held = state.held
		_grenade.mesh = Gear.whole(_held)
		_grenade.material_override = Gear.model(_held).world_skin()
	if _grenade.visible:
		_grenade.transform = _pose.hands[0] * Transform3D(Basis.IDENTITY, Vector3(-0.012, -0.045, -0.085))
	if _boxes:
		_boxes.follow(_rig)


func _take_gun(id: StringName) -> void:
	_gun_id = id
	_arms.take(id)
	_gun.take(_arms.hold.model)


func _show_down(state: BodyState, delta: float) -> void:
	if not _was_down:
		_was_down = true
		_begin_dying(state)
	if _dying >= 0.0:
		_dying -= delta
		# The last moment on their feet: carried on by their run, buckling under the blow.
		global_position += _death.velocity * delta
		var moment := state
		_pose_body(moment, delta)
		if _dying < 0.0:
			_go_limp()
		return
	if _ragdoll.tick(delta) and _dropped:
		_dropped.freeze = true


func _begin_dying(state: BodyState) -> void:
	if _rig == null or _pose == null:
		global_position = state.at
		rotation = Vector3(0.0, deg_to_rad(state.yaw), 0.0)
		_pose_body(state, 0.016)
	if _boxes:
		_boxes.set_live(false)
	var way := state.hit_way.normalized()
	var blast := state.hit_force >= 2.9 and state.hit_zone != &"head"
	var velocity := state.velocity.limit_length(8.0)
	var push := way * clampf(state.hit_force, 0.6, 2.5) * (1.1 if not blast else 2.4)
	var bone: String = {&"head": "Head", &"chest": "spine_03", &"stomach": "spine_01"}.get(state.hit_zone,
			["thigh_r", "thigh_l", "upperarm_r", "upperarm_l"][randi() % 4])
	var lift := 0.0
	if blast:
		lift = randf_range(2.5, 4.0)
	elif state.hit_zone == &"head":
		# Straight down: the legs simply stop holding.
		push = way * 0.5
		velocity *= 0.5
		lift = -0.8
	_death = {"velocity": velocity, "push": push, "bone": bone, "lift": lift}
	_dying = 0.0 if blast or state.hit_zone == &"head" else randf_range(0.07, 0.22)
	_drop_gun(velocity, push)
	if _dying <= 0.0:
		_pose_body(state, 0.016)
		_go_limp()


func _go_limp() -> void:
	_dying = -1.0
	_ragdoll.start(_death.velocity, _death.push, _death.bone, _death.lift)


## The gun leaves the hands and falls on its own.
func _drop_gun(velocity: Vector3, push: Vector3) -> void:
	_knife.visible = false
	_grenade.visible = false
	if not _gun.visible or _gun.model == null or not is_inside_tree():
		return
	_dropped = RigidBody3D.new()
	_dropped.top_level = true
	_dropped.collision_layer = SoldierRagdoll.LAYER
	_dropped.collision_mask = 1
	_dropped.mass = 3.5
	var mesh := MeshInstance3D.new()
	mesh.mesh = _gun.coarse_mesh()
	mesh.visibility_range_end = 60.0
	_dropped.add_child(mesh)
	var bounds := _gun.bounds()
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = bounds.size.max(Vector3.ONE * 0.03)
	shape.shape = form
	shape.position = bounds.get_center()
	_dropped.add_child(shape)
	add_child(_dropped)
	_dropped.global_transform = _gun.global_transform
	_dropped.linear_velocity = velocity * 0.8 + push * 0.6 + Vector3(randf_range(-0.5, 0.5), 0.8, randf_range(-0.5, 0.5))
	_dropped.angular_velocity = Vector3(randf_range(-4.0, 4.0), randf_range(-3.0, 3.0), randf_range(-4.0, 4.0))
	_gun.visible = false


func _stand_up() -> void:
	_was_down = false
	_dying = -1.0
	_ragdoll.stop()
	if _dropped:
		_dropped.queue_free()
		_dropped = null
	_motion.reset()
	_arms.reset()
	_rig.forget()
	# Squad mates take turns, so they are not all worked out on the same frame.
	_skip = _head
	if _boxes:
		_boxes.set_live(true)


## The end of the barrel in the world, for flashes and tracers.
func muzzle() -> Vector3:
	if _arms.hold == null:
		return global_position + Vector3.UP * 1.4
	return global_transform * (_arms.gun * _arms.hold.model.muzzle)


## Where the eyes are drawn, for the camera of someone watching or a replay.
func eyes() -> Vector3:
	if _rig == null:
		return global_position + Vector3.UP * 1.65
	return global_transform * _rig.eye()


## Hide or show the head and arms, when a camera looks out of this body's own eyes.
func show_from_inside(inside: bool) -> void:
	if _inside == inside or _rig == null:
		return
	_inside = inside
	for level in 3:
		_meshes[level].mesh = SoldierLook.mesh(_side, _head, _pack, level, inside)


## Where a dead body lies.
func lying_at() -> Vector3:
	return _ragdoll.middle() if _rig else global_position
