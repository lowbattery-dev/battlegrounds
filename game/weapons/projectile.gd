class_name Projectile
extends Node3D
## Anything that flies: rockets, launched and thrown grenades, crossbow bolts and knife blades.

const MASK := 0b101
const GRAVITY := 20.0
const LIFE := 12.0
## How sharply a locked rocket can turn, in radians a second.
const TURN := 3.0
## A locked rocket goes off this close to its aircraft. Hitting it square on is luck.
const NEAR_ENOUGH := 2.5
const BOUNCE := 0.42
const REST_SPEED := 0.6
## Stuck blades and spent rounds lie about this long.
const LITTER_SECONDS := 8.0
const GRENADE := "res://weapons/models/m67.res"

var data: WeaponData
var shooter: CollisionObject3D
var velocity := Vector3.ZERO
var target: Node3D
## Seconds until it goes off. Counting starts at once for thrown grenades, on impact for bolts.
var fuse: float = 0.0

var _ignore: Array[RID] = []
var _flown: float = 0.0
var _age: float = 0.0
var _resting: bool = false
var _spent: bool = false
var _stuck_to: Node3D
var _stuck_at := Transform3D.IDENTITY
var _stuck_health: Health
var _beep: float = 0.0
var _spin := Vector3.ZERO


func setup(gun: WeaponData, by: CollisionObject3D, from: Vector3, way: Vector3, ignore: Array[RID], follow: Node3D = null) -> void:
	data = gun
	shooter = by
	velocity = way * gun.shot_speed
	target = follow
	_ignore = ignore
	fuse = gun.shot_fuse
	position = from
	if gun.shot == WeaponData.Shot.FRAG:
		_spin = Vector3(9.0, 3.0, 5.0)


func _ready() -> void:
	add_to_group(&"projectiles")
	_face(velocity)
	_show()
	if data.shot == WeaponData.Shot.ROCKET:
		Sfx.follow(&"rocket_fly", self)


## What flies: the rocket, bolt or blade that sat in the gun, or the grenade from the hand.
func _show() -> void:
	var thrown := data.shot == WeaponData.Shot.FRAG
	var path := GRENADE if thrown else "res://weapons/models/%s.res" % data.id
	if not ResourceLoader.exists(path):
		return
	var model := load(path) as GunModel
	var mesh: Mesh = model.parts.get(&"body" if thrown else &"projectile")
	if mesh == null:
		return
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = model.world_skin()
	# It was modelled in its place on the gun. Here its axis runs through this node, its nose a few
	# centimetres ahead, so that a bolt or blade sticks into what it hits.
	if not thrown:
		var box := mesh.get_aabb()
		view.position = -Vector3(box.get_center().x, box.get_center().y, box.position.z + 0.04)
	add_child(view)


func _physics_process(delta: float) -> void:
	_age += delta
	if _spent:
		if _age > LITTER_SECONDS:
			queue_free()
		return
	if data.shot == WeaponData.Shot.FRAG or _stuck_to or _resting:
		fuse -= delta
		if fuse <= 0.0:
			_explode(global_position, null)
			return
	if _stuck_to or _resting:
		_stay(delta)
		return
	if _age > LIFE:
		queue_free()
		return
	_steer(delta)
	_fly(delta)


func _steer(delta: float) -> void:
	velocity.y -= GRAVITY * data.shot_drop * delta
	if is_instance_valid(target):
		var wanted := (target.global_position - global_position).normalized()
		var way := velocity.normalized()
		var off := way.angle_to(wanted)
		if off > 0.0001:
			velocity = way.slerp(wanted, minf(TURN * delta / off, 1.0)).normalized() * data.shot_speed
	if data.shot == WeaponData.Shot.ROCKET:
		Fx.puff(global_position, -velocity.normalized(), 0.9, Color(0.78, 0.76, 0.72, 0.5))
	if _spin != Vector3.ZERO:
		rotate_object_local(_spin.normalized(), _spin.length() * delta)
	else:
		_face(velocity)


func _fly(delta: float) -> void:
	if is_instance_valid(target) and _flown >= data.arm_distance and global_position.distance_to(target.global_position) < NEAR_ENOUGH:
		_explode(global_position, null)
		return
	var step := velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step, MASK)
	query.collide_with_areas = true
	query.exclude = _ignore
	var found := get_world_3d().direct_space_state.intersect_ray(query)
	if found.is_empty():
		global_position += step
		_flown += step.length()
		return
	_flown += global_position.distance_to(found.position)
	global_position = found.position + found.normal * 0.02
	match data.shot:
		WeaponData.Shot.FRAG:
			_bounce(found)
		WeaponData.Shot.BOLT:
			_strike(found).tell(shooter)
			_stick(found)
		WeaponData.Shot.BLADE:
			_strike(found).tell(shooter)
			_stick(found)
			_spent = true
			_age = 0.0
		_:
			var report := _strike(found)
			if _flown >= data.arm_distance:
				_explode(global_position, report)
			else:
				report.tell(shooter)
				_spent = true
				_age = 0.0
				Sfx.unfollow(self)


## The knock of the thing itself, before any blast.
func _strike(found: Dictionary) -> ShotReport:
	var report := ShotReport.new()
	var hit := HitInfo.new()
	hit.position = found.position
	hit.normal = found.normal
	hit.direction = velocity.normalized()
	hit.distance = _flown
	hit.surface = Surface.of(found.collider)
	hit.shooter = shooter
	hit.weapon = data
	Sfx.impact(hit.surface, hit.position)
	if found.collider.has_method(&"take_hit"):
		hit.damage = data.direct_damage if data.arm_distance <= 0.0 or _flown >= data.arm_distance else 50.0
		report.add(found.collider.take_hit(hit), hit)
	return report


func _stick(found: Dictionary) -> void:
	_stuck_to = found.collider as Node3D
	_stuck_at = _stuck_to.global_transform.affine_inverse() * global_transform
	var box := found.collider as Hitbox
	_stuck_health = box.health if box else null


## Ride along with whatever it is stuck in, beeping faster and faster.
func _stay(delta: float) -> void:
	if _stuck_to:
		if not is_instance_valid(_stuck_to):
			_stuck_to = null
			_resting = true
		else:
			global_transform = _stuck_to.global_transform * _stuck_at
	if data.shot == WeaponData.Shot.BOLT:
		_beep -= delta
		if _beep <= 0.0:
			_beep = maxf(fuse * 0.28, 0.07)
			Sfx.play_at(&"beep", global_position)


func _bounce(found: Dictionary) -> void:
	var normal: Vector3 = found.normal
	var into := velocity.dot(normal)
	velocity = (velocity - normal * into) * 0.72 - normal * into * BOUNCE
	_spin *= 0.6
	if absf(into) > 1.2:
		Sfx.play_at(&"grenade_bounce", global_position, linear_to_db(clampf(absf(into) / 9.0, 0.15, 1.0)))
	if normal.y > 0.7 and velocity.length() < REST_SPEED:
		_resting = true


func _explode(at: Vector3, report: ShotReport) -> void:
	# A bolt that was stuck in someone always takes them with it.
	if is_instance_valid(_stuck_health) and not _stuck_health.dead:
		report = ShotReport.new()
		var hit := HitInfo.new()
		hit.damage = data.blast_near
		hit.position = at
		hit.shooter = shooter
		hit.weapon = data
		report.add(_stuck_health.apply(hit), hit)
	Blast.go_off(at, data, shooter, get_world_3d(), report)
	queue_free()


func _face(way: Vector3) -> void:
	if way.length_squared() > 0.001:
		look_at_from_position(position if not is_inside_tree() else global_position, (position if not is_inside_tree() else global_position) + way,
			Vector3.UP if absf(way.normalized().y) < 0.99 else Vector3.RIGHT)
