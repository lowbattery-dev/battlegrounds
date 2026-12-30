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
## One behind a wall is posed every so many times, and looked for again this often.
const HIDDEN_EVERY := 4
const HIDDEN_LOOK := 7
## Head, middle, feet and either side: metres up, and across the line of sight.
const HIDDEN_POINTS: Array[Vector2] = [Vector2(1.75, 0.0), Vector2(1.1, 0.0), Vector2(0.2, 0.0), Vector2(1.3, 0.5), Vector2(1.3, -0.5)]

## How many soldiers were big on the screen in the frame before, and in this one so far.
static var _big := [0, 0, -1]
const MESH_RANGES: Array[float] = [0.0, 9.0, 26.0, 0.0]

static var _made := [0, 0, 0]

var team: int = 0
## Which of the side's people this is.
var look := 0
## Recorded movements laid over the pose, for those who have them (characters/moves).
var moves: MovePlayer
## One of the story's people instead of a side's soldier (characters/people). Set before setup().
var person := ""

var _health: Health
var _rig: SoldierRig
var _motion := SoldierMotion.new()
var _arms := SoldierArms.new()
var _flinch := SoldierFlinch.new()
## The pose last worked out, and the one the arms' wishes for the trunk are gathered in.
var _pose := SoldierPose.new()
var _asked := SoldierPose.new()
var _posed := false
var _boxes: SoldierHitboxes
## Hitboxes ride on the body; its limbs move them at every other pose, which no bullet can tell.
var _boxes_turn := false
var _ragdoll: SoldierRagdoll
var _gun := SoldierGun.new()
var _gun_id: StringName = &""
var _meshes: Array[MeshInstance3D] = []
var _shadow: MeshInstance3D
var _knife: MeshInstance3D
var _grenade: MeshInstance3D
var _held: StringName = &"frag"
var _dropped: RigidBody3D
var _who := ""
var _inside := false
var _waited := 0.0
var _skip := 0
## Behind a wall from where the camera is, and the frame to look again.
var _unseen := false
var _look_due := 0
var _was_down := false
## How many hits have been shown, and when the enemy last grunted.
var _hurts := -1
## How many of their shots have been shown, and whether their gun is silenced.
var _shots := -1
var _quiet := false
var _ray := PhysicsRayQueryParameters3D.new()
var _passed := 0
var _grunted := -1000
var _landed := false
var _pooled := false
var _clattered := false
## The shape a dying body is falling into, how long it has been, and the blow that goes with it.
var _fall: SoldierDeath
var _dying := 0.0
var _travelled := Vector3.ZERO
var _velocity := Vector3.ZERO
var _push := Vector3.ZERO
var _hit_bone := ""
var _lift := 0.0


## Make the body for a team. Its hitboxes feed "health"; leave it null for a replay's ghost, and give
## the ghost the look of the one it stands for.
func setup(for_team: int, health: Health = null, as_look: int = -1) -> void:
	team = for_team
	_health = health
	# The body goes where the state says, when it is posed, whatever it hangs under.
	top_level = true
	var side := "corvane" if team == Teams.CORVANE else "lantern"
	# Neighbours in a squad must not be twins.
	look = as_look
	if look < 0:
		look = _made[team]
		_made[team] += 1
	var people: Array = SoldierLook.TEAMS[side]
	_who = people[look % people.size()]

	_rig = SoldierRig.new(PersonLook.model(person) if person != "" else SoldierLook.person(_who))
	add_child(_rig.skeleton)
	if person != "":
		PersonLook.close_hands(_rig)
	var skin := _rig.skin()
	for level in 3:
		var instance := _body_instance(level, skin)
		instance.visibility_range_begin = MESH_RANGES[level]
		instance.visibility_range_end = MESH_RANGES[level + 1]
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_meshes.append(instance)
	# Shadows come from the coarsest level: nobody reads a shadow's pockets, and every level worn is skinned again.
	_shadow = _body_instance(2, skin)
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_shadow.visibility_range_end = 45.0

	add_child(_gun)
	_knife = _prop("knife")
	_grenade = _prop("m67")
	_skip = look % 3
	if health:
		_boxes = SoldierHitboxes.new(self, _rig, health)
	_ragdoll = SoldierRagdoll.new(_rig)


func _body_instance(level: int, skin: Skin) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = PersonLook.mesh(person, level) if person != "" else SoldierLook.mesh(_who, level)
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
	if _hurts >= 0 and state.hurts > _hurts:
		_show_hurt(state)
	_hurts = state.hurts
	if _shots >= 0 and state.shots > _shots:
		_show_shot(state)
	_shots = state.shots
	_waited += delta
	global_position = state.at
	rotation = Vector3(0.0, deg_to_rad(state.yaw), 0.0)
	# Last Word: rolled onto one side, pistol up.
	if state.last_stand:
		rotation.z = 0.55
		global_position.y += 0.12
	# A hit shows in the very next frame, however far off.
	var every := _interval()
	if _flinch.waiting(state):
		_skip = 1
	# One that has just come into view does not wait out a long turn.
	_skip = mini(_skip - 1, every)
	if _skip > 0:
		return
	_skip = every
	_pose_body(state, _waited)
	_waited = 0.0


## Somebody else's shot as it is seen and heard: the flash at the muzzle, every other round's tracer, and the
## crack of one that passes close. A replay draws its own tracers.
func _show_shot(state: BodyState) -> void:
	if not visible or not is_inside_tree() or _arms.hold == null:
		return
	var from := muzzle()
	var way := -Basis.from_euler(Vector3(deg_to_rad(state.pitch), deg_to_rad(state.yaw), 0.0)).z
	if not _quiet:
		get_tree().call_group(&"wounds", &"gunfire", from, way)
	if _health == null:
		return
	_ray.collision_mask = 1
	_ray.from = from
	_ray.to = from + way * 120.0
	var found := get_world_3d().direct_space_state.intersect_ray(_ray)
	var end: Vector3 = found.get("position", _ray.to)
	if state.shots % 2 == 0 and not _quiet:
		Fx.tracer(from, end)
	var camera := get_viewport().get_camera_3d()
	if camera == null or Time.get_ticks_msec() - _passed < 90:
		return
	var near := Geometry3D.get_closest_point_to_segment(camera.global_position, from, end)
	# Only a round that has come some way and goes by the ear.
	if near.distance_to(camera.global_position) < 2.2 and near.distance_to(from) > 4.0:
		_passed = Time.get_ticks_msec()
		Fx.near_miss(near + Vector3(randf_range(-0.6, 0.6), randf_range(-0.2, 0.4), randf_range(-0.6, 0.6)), way)


## A grunt, and on a replay's ghost, which no bullet ever reaches, the burst where it was hit.
func _show_hurt(state: BodyState) -> void:
	var now := Time.get_ticks_msec()
	if now - _grunted > 450:
		_grunted = now
		Sfx.play_at(&"grunt", state.at + Vector3.UP * 1.5)
	if _health == null:
		get_tree().call_group(&"wounds", &"ghost_hit", state.hit_at, state.hit_way, state.hit_zone)


## How many calls pass between poses, from how tall the soldier stands on the screen. Every soldier that
## is big enough to be posed every time is counted, so that a crowd can share the work.
func _interval() -> int:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 1
	var to := global_position - camera.global_position
	var far := maxf(to.length(), 0.1)
	# Behind the camera or off to the side of the picture only the hitboxes matter, and they ride
	# along with the body. The margin is for a turn of the head.
	var view := get_viewport().get_visible_rect().size
	var half := atan(tan(deg_to_rad(camera.fov) * 0.5) * view.x / maxf(view.y, 1.0)) + 0.16
	if far > 6.0 and to.dot(-camera.global_basis.z) < far * cos(half):
		return 6
	if far > 6.0 and _hidden(camera):
		return HIDDEN_EVERY
	var tall := 1.8 * view.y / (2.0 * far * tan(deg_to_rad(camera.fov) * 0.5))
	if tall < FULL_PIXELS:
		return 2 if tall >= HALF_PIXELS else 3
	var frame := Engine.get_process_frames()
	if frame != _big[2]:
		_big = [_big[1], 0, frame]
	_big[1] += 1
	return 2 if tall < CLOSE_PIXELS and _big[0] > MOST_EVERY_TIME else 1


## Is a wall between the camera and all of this soldier? Asked a few times a second.
func _hidden(camera: Camera3D) -> bool:
	var frame := Engine.get_process_frames()
	if frame < _look_due:
		return _unseen
	_look_due = frame + HIDDEN_LOOK
	var space := get_world_3d().direct_space_state
	var across := (global_position - camera.global_position).cross(Vector3.UP).normalized()
	_ray.collision_mask = 1
	_ray.from = camera.global_position
	_unseen = true
	for point in HIDDEN_POINTS:
		_ray.to = global_position + Vector3.UP * point.x + across * point.y
		if space.intersect_ray(_ray).is_empty():
			_unseen = false
			break
	return _unseen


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
	if moves:
		moves.tick(delta, state.on_ground and state.level < 1.5 and state.velocity.length_squared() < 0.04)
		moves.lay(_pose, _rig)
	_posed = true
	_flinch.tick(state, delta)
	_flinch.bend(_pose)
	_rig.solve_trunk(_pose)
	_arms.after_trunk(state, delta, _pose, _rig, _motion)
	_flinch.knock(_pose)
	_rig.solve_limbs(_pose)
	if moves:
		moves.finish(_rig)

	_gun.visible = _arms.gun_shown and _dropped == null and not (moves and moves.gun_away())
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
	_boxes_turn = not _boxes_turn
	if _boxes and _boxes_turn:
		_boxes.follow(_rig)


func _take_gun(id: StringName) -> void:
	_gun_id = id
	_arms.take(id)
	_quiet = _arms.hold.data != null and Attachments.is_silenced(_arms.hold.data)
	_gun.take(_arms.hold.model)
	SoldierGrip.close(_rig, PersonLook.model(person) if person != "" else SoldierLook.person(_who), _arms.hold)


func _show_down(state: BodyState, delta: float) -> void:
	if not _was_down:
		_was_down = true
		_begin_dying(state)
	_dying += delta
	if _fall != null:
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
	_feel_the_ground(state)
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
	var kind := state.hit_kind
	# A shotgun close up and a sniper rifle lift a body as a blast does.
	var blast := state.hit_zone != &"head" and (kind == &"blast" or kind == &"heavy" or state.hit_force >= 2.9)
	var lying := state.level > 1.2
	_velocity = Vector3.ZERO if lying else state.velocity.limit_length(8.0)
	_push = way * clampf(state.hit_force, 0.6, 2.5) * (1.1 if not blast else 0.7)
	_hit_bone = {&"head": "Head", &"chest": "spine_03", &"stomach": "spine_01"}.get(state.hit_zone,
			["thigh_r", "thigh_l", "upperarm_r", "upperarm_l"][randi() % 4])
	_lift = 0.0
	var flat := Vector3(way.x, 0.0, way.z)
	if blast:
		# Mostly along the ground: thrown off the feet, not launched.
		_lift = randf_range(1.0, 1.8)
		_velocity += flat * randf_range(2.2, 3.0)
	elif state.hit_zone == &"head":
		_push = way * 0.6
		_velocity *= 0.5
		_lift = -0.5
	elif kind == &"knife":
		_push = way * 0.15
		_velocity *= 0.2
	elif kind == &"pistol":
		_push = way * 0.45
		_velocity *= 0.5
	elif not lying:
		# A rifle knocks them back on their heels.
		_velocity += flat * randf_range(0.7, 1.3)
	var gentle := kind == &"knife" or kind == &"pistol"
	_drop_gun(_velocity, _push * (1.6 if lying else 1.0), 0.6 if gentle else randf_range(1.6, 2.6))
	_fall = SoldierDeath.new(_pose, global_basis.inverse() * way, state.hit_zone, blast, lying, kind)
	_dying = 0.0
	_landed = false
	_pooled = false
	if kind != &"knife":
		Sfx.play_at(&"death", state.at + Vector3.UP * 1.4)
	get_tree().call_group(&"wounds", &"killed", state.hit_at, way, state.hit_zone, kind)
	_travelled = Vector3.ZERO


func _pose_fall(t: float) -> void:
	var shape: SoldierPose = _fall.pose(t, _travelled)
	_rig.solve_trunk(shape)
	_rig.solve_limbs(shape)


## The thud and dust as the body comes down, and then the stain that spreads under it.
func _feel_the_ground(state: BodyState) -> void:
	if _landed and (_pooled or _dying < 1.3):
		return
	var hips := _ragdoll.hips() if _ragdoll.running or _fall == null else global_position + Vector3.UP * 0.9
	if not _landed and _dying > 0.2 and (hips.y - state.at.y < 0.42 or _dying > 1.5):
		_landed = true
		Sfx.play_at(&"body_fall", hips)
		get_tree().call_group(&"wounds", &"landed", hips)
	if not _pooled and _dying >= 1.3:
		_pooled = true
		get_tree().call_group(&"wounds", &"pool", hips)


## The gun leaves the hands and falls on its own.
func _drop_gun(velocity: Vector3, push: Vector3, up: float) -> void:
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
	_dropped.linear_velocity = velocity * 0.8 + push * 0.6 + Vector3(randf_range(-0.7, 0.7), up, randf_range(-0.7, 0.7))
	var spin := 3.0 + up * 2.5
	_dropped.angular_velocity = Vector3(randf_range(-spin, spin), randf_range(-spin, spin) * 0.7, randf_range(-spin, spin))
	# It clatters where it first comes down.
	_clattered = false
	_dropped.contact_monitor = true
	_dropped.max_contacts_reported = 1
	_dropped.body_entered.connect(_on_gun_down)
	_gun.visible = false


func _on_gun_down(_on: Node) -> void:
	if not _clattered and _dropped:
		_clattered = true
		Sfx.play_at(&"gun_drop", _dropped.global_position)


func _stand_up() -> void:
	_was_down = false
	_fall = null
	_ragdoll.stop()
	if _dropped:
		_dropped.queue_free()
		_dropped = null
	_motion.reset()
	_arms.reset()
	_flinch.reset()
	_hurts = -1
	_shots = -1
	_rig.forget()
	# Squad mates take turns, so they are not all worked out on the same frame.
	_skip = look % 3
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
	for level in (0 if person != "" else 3):
		_meshes[level].mesh = SoldierLook.mesh(_who, level, inside)


## Where a dead body lies.
func lying_at() -> Vector3:
	return _ragdoll.middle() if _rig else global_position
