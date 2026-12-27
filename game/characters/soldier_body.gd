class_name SoldierBody
extends Node3D
## The body of a fighter as others see it: uniform, gun, movement, and the hitboxes bullets look for.
## It decides nothing. Feed it a BodyState every frame with show_state().
## The parts that do the work are in characters/soldier.

## A soldier this many pixels tall or more is posed every time; smaller ones every 2nd, smallest every 3rd.
## Height on screen, not distance, so a scope gets the full rate. Where they stand is set every time.
const FULL_PIXELS := 70.0
const HALF_PIXELS := 32.0
const CLOSE_PIXELS := 150.0
const MOST_EVERY_TIME := 5

## How many soldiers were big on the screen in the frame before, and in this one so far.
static var _big := [0, 0, -1]
const MESH_RANGES: Array[float] = [0.0, 9.0, 26.0, 0.0]

static var _made := [0, 0, 0]

var team: int = 0

var _health: Health
var _rig: SoldierRig
var _motion := SoldierMotion.new()
var _arms := SoldierArms.new()
## The pose last worked out, and the one the arms' wishes for the trunk are gathered in.
var _pose := SoldierPose.new()
var _asked := SoldierPose.new()
var _posed := false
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
## The shape a dying body is falling into, how long it has been, and the blow that goes with it.
var _fall: SoldierDeath
var _dying := 0.0
var _travelled := Vector3.ZERO
var _velocity := Vector3.ZERO
var _push := Vector3.ZERO
var _hit_bone := ""
var _lift := 0.0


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
	global_position = state.at
	rotation = Vector3(0.0, deg_to_rad(state.yaw), 0.0)
	# Last Word: rolled onto one side, pistol up.
	if state.last_stand:
		rotation.z = 0.55
		global_position.y += 0.12
	var every := _interval()
	# One that has just come into view does not wait out a long turn.
	_skip = mini(_skip - 1, every)
	if _skip > 0:
		return
	_skip = every
	_pose_body(state, _waited)
	_waited = 0.0


## How many calls pass between poses, from how tall the soldier stands on the screen. Every soldier that
## is big enough to be posed every time is counted, so that a crowd can share the work.
func _interval() -> int:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 1
	var to := global_position - camera.global_position
	var far := maxf(to.length(), 0.1)
	# Behind the camera only the hitboxes matter, and they ride along with the body.
	if far > 6.0 and to.dot(-camera.global_basis.z) < 0.0:
		return 6
	var tall := 1.8 * get_viewport().get_visible_rect().size.y / (2.0 * far * tan(deg_to_rad(camera.fov) * 0.5))
	if tall < FULL_PIXELS:
		return 2 if tall >= HALF_PIXELS else 3
	var frame := Engine.get_process_frames()
	if frame != _big[2]:
		_big = [_big[1], 0, frame]
	_big[1] += 1
	return 2 if tall < CLOSE_PIXELS and _big[0] > MOST_EVERY_TIME else 1


func _pose_body(state: BodyState, delta: float) -> void:
	if state.gun != _gun_id:
		_take_gun(state.gun)
	_asked.reset()
	_arms.before_trunk(state, delta, _asked)
	_pose.reset()
	_motion.update(state, delta, _pose, _arms.blade)
	# What the arms asked of the head and chest goes on top of what the legs made of them.
	_pose.head = _pose.head * _asked.head
	_pose.chest = _pose.chest * _asked.chest
	_posed = true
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
	if _fall != null:
		_dying += delta
		# Carried on by their run while the blow takes them.
		var slide: Vector3 = _velocity * delta * (1.0 - clampf(_dying / _fall.seconds, 0.0, 1.0))
		global_position += slide
		_travelled += global_basis.inverse() * slide
		_pose_fall(clampf(_dying / _fall.seconds, 0.0, 1.0))
		if _dying >= _fall.seconds:
			if _fall.goes_limp:
				_ragdoll.start(_velocity * 0.6, _push, _hit_bone, _lift)
			_fall = null
	elif _ragdoll.running:
		_ragdoll.tick(delta)
	if _dropped and not _dropped.freeze and _dropped.sleeping:
		_dropped.freeze = true


func _begin_dying(state: BodyState) -> void:
	if _rig == null:
		return
	if not _posed:
		global_position = state.at
		rotation = Vector3(0.0, deg_to_rad(state.yaw), 0.0)
		_pose_body(state, 0.016)
	if _boxes:
		_boxes.set_live(false)
	var way := state.hit_way.normalized()
	var blast := state.hit_force >= 2.9 and state.hit_zone != &"head"
	var lying := state.level > 1.2
	_velocity = Vector3.ZERO if lying else state.velocity.limit_length(8.0)
	_push = way * clampf(state.hit_force, 0.6, 2.5) * (1.1 if not blast else 0.7)
	_hit_bone = {&"head": "Head", &"chest": "spine_03", &"stomach": "spine_01"}.get(state.hit_zone,
			["thigh_r", "thigh_l", "upperarm_r", "upperarm_l"][randi() % 4])
	_lift = 0.0
	if blast:
		# Mostly along the ground: thrown off the feet, not launched.
		_lift = randf_range(0.8, 1.5)
		_velocity += Vector3(way.x, 0.0, way.z) * 2.0
	elif state.hit_zone == &"head":
		_push = way * 0.6
		_velocity *= 0.5
		_lift = -0.5
	_drop_gun(_velocity, _push * (1.6 if lying else 1.0))
	_fall = SoldierDeath.new(_pose, global_basis.inverse() * way, state.hit_zone, blast, lying)
	_dying = 0.0
	_travelled = Vector3.ZERO


func _pose_fall(t: float) -> void:
	var shape: SoldierPose = _fall.pose(t, _travelled)
	_rig.solve_trunk(shape)
	_rig.solve_limbs(shape)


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
	_dropped.angular_damp = 1.0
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
	_fall = null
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
