class_name Gunship
extends Helicopter
## The helicopter that fights. As the Gunhawk its own gunner looks for people in the open, misses at
## first and walks his fire on to them. As Overwatch the player who called it sits at that gun.

const GUNHAWK_SECONDS := 40.0
const OVERWATCH_SECONDS := 35.0
## Door gun, muzzle and the gunner's eyes, in the helicopter's own space.
const PIVOT := Vector3(1.42, 1.18, -0.22)
const EYES := Vector3(1.72, 1.55, -0.02)
const MUZZLE := 1.18
const SHOT := 0.105
const BURST := 9
const PAUSE := 0.55
const HIT := 27.0
## Metres round the aim point: at first sight, and once settled on someone.
const WILD := 3.6
const TIGHT := 0.55
const SETTLE := 1.3
const HEAVY_SHOT := 0.12
const HEAVY_HIT := 65.0
const SPLASH := 2.4
const RANGE := 130.0
const MASK := 0b101

## The player's own trigger and look, for tests to work in place of mouse and button.
var manned := false
## Overwatch's gun: bigger rounds that burst.
var heavy := false
var test_fire := false
var test_look := Vector3.INF

var _target: Fighter
var _held_on := 0.0
var _look_in := 0.0
var _left_in_burst := BURST
var _shot_in := 1.2
var _rounds := 0
var _gun: Node3D
var _flash: MeshInstance3D
var _flash_left := 0.0
var _camera: Camera3D
var _sight: GunSight
## Where the player looks, off the helicopter's right side, in degrees.
var _yaw := 0.0
var _pitch := -32.0
var _kick := 0.0
var _aim_point := Vector3.ZERO


func _init(of: Streaks, caller: Fighter, by_hand: bool) -> void:
	super(of, caller)
	manned = by_hand and caller == of.game.player
	stays = OVERWATCH_SECONDS if by_hand else GUNHAWK_SECONDS
	heavy = by_hand


func _build() -> void:
	super()
	_gun = _model.find_child("door_gun", true, false)
	_flash = MeshInstance3D.new()
	_flash.mesh = _flash_mesh()
	_flash.visible = false
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(_flash)
	if manned:
		_camera = Camera3D.new()
		_camera.top_level = true
		_camera.fov = 48.0
		_camera.near = 0.15
		_camera.far = keeper.game.player.camera.far
		add_child(_camera)


func _station(delta: float) -> void:
	super(delta)
	if manned:
		if keeper.call_up.away == null and not keeper.game.player.down and not keeper.replaying():
			_take_the_gun()
		if keeper.call_up.away == self:
			_player_gun(delta)
		else:
			_auto_gun(delta)
	else:
		_auto_gun(delta)


func _take_the_gun() -> void:
	keeper.call_up.begin_away(self, _camera)
	_sight = GunSight.new()
	_sight.title = StreakList.title(&"overwatch").to_upper()
	add_child(_sight)
	_shot_in = 0.3
	# Looking over the middle of the yard to begin with.
	_yaw = 0.0
	_pitch = -34.0


func _leave_the_gun() -> void:
	if keeper.call_up.away == self:
		keeper.call_up.end_away()
	if _sight:
		_sight.queue_free()
		_sight = null
	# Once given up, the machine's own gunner has it for what is left.
	manned = false


func _depart() -> void:
	_leave_the_gun()
	super()


func _on_downed(hit: HitInfo) -> void:
	_leave_the_gun()
	super(hit)


func retire() -> void:
	_leave_the_gun()
	super()


## The dead give up the gun.
func _physics_process(delta: float) -> void:
	if gone == INF and manned and keeper.call_up.away == self and (keeper.game.player.down or not keeper.fighting()):
		_leave_the_gun()
	super(delta)


# ---------------------------------------------------------------- the machine's gunner

func _auto_gun(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.35
		_pick()
	if _target == null or not is_instance_valid(_target) or _target.down:
		_target = null
		return
	_held_on += delta
	_shot_in -= delta
	if _shot_in > 0.0:
		return
	_shot_in += SHOT
	var spread := lerpf(WILD, TIGHT, clampf(_held_on / SETTLE, 0.0, 1.0))
	if _target.velocity.length() > 3.0:
		spread += 0.8
	var angle := randf() * TAU
	var off := Vector3(cos(angle), 0.0, sin(angle)) * spread * sqrt(randf())
	_aim_point = _target.global_position + Vector3.UP * 0.9 + off
	_fire(at * PIVOT, (_aim_point - at * PIVOT).normalized(), heavy)
	_left_in_burst -= 1
	if _left_in_burst <= 0:
		_left_in_burst = BURST
		_shot_in = PAUSE


## The nearest enemy who stands in the open and can be seen from the door.
func _pick() -> void:
	var from := at * PIVOT
	var side := at.basis.x
	var best: Fighter = null
	var nearest := INF
	for who in keeper.enemies_of(team):
		if not Gear.shows_to_machines(who) or keeper.shielded(who):
			continue
		var chest := who.global_position + Vector3.UP * 1.1
		if side.dot((chest - from).normalized()) < -0.15 or not _open(from, chest, who):
			continue
		# Stay with the one he has, unless another is far better.
		var far := from.distance_to(chest) * (0.6 if who == _target else 1.0)
		if far < nearest:
			nearest = far
			best = who
	if best != _target:
		_target = best
		_held_on = 0.0
		_shot_in = maxf(_shot_in, 0.5)


## In the open: nothing between the door and them, and no roof over them.
func _open(from: Vector3, chest: Vector3, who: Fighter) -> bool:
	var space := get_world_3d().direct_space_state
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, chest, 1)).is_empty():
		return false
	var head := who.global_position + Vector3.UP * 1.9
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(head, head + Vector3.UP * 25.0, 1)).is_empty()


# ---------------------------------------------------------------- the player's gunner

func _player_gun(delta: float) -> void:
	_shot_in -= delta
	var held := test_fire if keeper.game.player.health.dead else (test_fire or Input.is_action_pressed(&"fire"))
	if held and _shot_in <= 0.0:
		_shot_in = HEAVY_SHOT
		var way := -(test_look_basis() if test_look != Vector3.INF else _camera_basis()).z
		way = (way + Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.006).normalized()
		_fire(at * EYES, way, true)
		_kick = 1.0


func _camera_basis() -> Basis:
	var right := at.basis.x
	var base := atan2(-right.x, -right.z)
	return Basis.from_euler(Vector3(deg_to_rad(_pitch), base + deg_to_rad(-_yaw), 0.0))


func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null or keeper.call_up.away != self or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var turn := motion.screen_relative * 0.022 * Settings.num(&"mouse_sensitivity") * 0.6
	_yaw = clampf(_yaw + turn.x, -80.0, 80.0)
	_pitch = clampf(_pitch + (turn.y if Settings.on(&"invert_y") else -turn.y), -78.0, 4.0)


func _process(delta: float) -> void:
	super(delta)
	if _camera and keeper.call_up.away == self:
		_kick = move_toward(_kick, 0.0, delta * 12.0)
		_sight.left = stays - _on
		_sight.people = _people()
		# The airframe shivers, and the gun more while it fires.
		var shiver := Vector3(sin(_age_now() * 67.0), sin(_age_now() * 83.0), 0.0) * (0.0016 + _kick * 0.004)
		var basis := test_look_basis() if test_look != Vector3.INF else _camera_basis()
		_camera.global_transform = Transform3D(basis * Basis.from_euler(shiver), body.global_transform * EYES)


## Who is below, as the gun camera marks them: [screen place, whether an enemy].
func _people() -> Array:
	var out := []
	for who: Fighter in keeper.game.fighters:
		var chest := who.global_position + Vector3.UP
		if who.down or who == by or _camera.is_position_behind(chest):
			continue
		var enemy := who.team != team
		if enemy and not (Gear.shows_to_machines(who) and get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(_camera.global_position, chest, 1)).is_empty()):
			continue
		out.append([_camera.unproject_position(chest), enemy])
	return out


func test_look_basis() -> Basis:
	return Basis.looking_at((test_look - body.global_transform * EYES).normalized())


func _age_now() -> float:
	return keeper.clock() - born


# ---------------------------------------------------------------- shooting

func _fire(from: Vector3, way: Vector3, heavy: bool) -> void:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + way * RANGE, MASK)
	query.collide_with_areas = true
	var own: Array[RID] = []
	for box in _hull.get_children():
		if box is Hitbox:
			own.append((box as Hitbox).get_rid())
	query.exclude = own
	var found := space.intersect_ray(query)
	var end: Vector3 = found.get("position", from + way * RANGE)
	var muzzle := at * PIVOT + way * MUZZLE
	_rounds += 1
	_flash_left = 0.04
	if _rounds % 2 == 0 or heavy:
		Fx.tracer(muzzle, end)
	Sfx.shot(&"m60", muzzle, keeper.call_up.away == self)
	Fx.casing(Transform3D(at.basis, at * PIVOT), velocity + at.basis.x * 2.5 + Vector3(randf_range(-1.0, 1.0), 1.0, randf_range(-1.0, 1.0)))
	if found.is_empty():
		return
	var box := found.collider as Hitbox
	var normal: Vector3 = found.normal
	if box == null:
		Fx.impact(end, normal, Surface.of(found.collider), way, found.collider)
		if randf() < (0.8 if heavy else 0.35):
			Fx.puff(end + normal * 0.15, normal, randf_range(0.7, 1.5) if heavy else 0.6, Color(0.45, 0.4, 0.32, 0.5))
	var weapon := StreakList.weapon(&"overwatch" if heavy else &"gunhawk")
	var report := ShotReport.new()
	if box:
		var hit := _make_hit(box, end, way, HEAVY_HIT if heavy else HIT, weapon)
		Sfx.impact(box.surface, end)
		report.add(box.take_hit(hit), hit)
	if heavy:
		_splash(end + normal * 0.25, box, weapon, report)
	if is_instance_valid(by):
		report.tell(by)


func _make_hit(box: Hitbox, end: Vector3, way: Vector3, damage: float, weapon: WeaponData) -> HitInfo:
	var hit := HitInfo.new()
	hit.position = end
	hit.direction = way
	hit.normal = -way
	hit.distance = at.origin.distance_to(end)
	hit.surface = box.surface
	hit.zone = box.zone
	hit.shooter = by
	hit.weapon = weapon
	hit.damage = damage
	return hit


## The heavy rounds burst: everyone close and not behind something is hurt.
func _splash(where: Vector3, struck: Hitbox, weapon: WeaponData, report: ShotReport) -> void:
	var space := get_world_3d().direct_space_state
	for who: Fighter in keeper.game.fighters:
		if who.down or who.team == team or (struck and struck.health == who.health):
			continue
		var chest := who.global_position + Vector3.UP * 1.0
		if where.distance_to(chest) > SPLASH or not space.intersect_ray(PhysicsRayQueryParameters3D.create(where, chest, 1)).is_empty():
			continue
		var hit := HitInfo.new()
		hit.position = chest
		hit.direction = (chest - where).normalized()
		hit.shooter = by
		hit.weapon = weapon
		hit.damage = weapon.blast_at(where.distance_to(chest))
		report.add(who.health.apply(hit), hit)


func _dress(age: float, delta: float, hurt: float) -> void:
	super(age, delta, hurt)
	_flash_left -= delta
	_flash.visible = _flash_left > 0.0 and not keeper.replaying() and keeper.call_up.away != self
	var aim := Vector3(1.0, -0.6, 0.0)
	if keeper.call_up.away == self:
		aim = body.global_basis.inverse() * -_camera.global_basis.z
	elif _target and is_instance_valid(_target) and not keeper.replaying():
		aim = body.global_basis.inverse() * (_aim_point - body.global_transform * PIVOT)
	aim = aim.normalized()
	if aim.x < 0.25:
		aim = Vector3(0.25, aim.y, aim.z).normalized()
	_gun.basis = Basis(aim, Vector3.UP.slide(aim).normalized(), aim.cross(Vector3.UP.slide(aim).normalized())).orthonormalized()
	if _flash.visible:
		var turned := Basis.looking_at(aim, Vector3.UP).rotated(aim, randf() * TAU)
		_flash.transform = Transform3D(turned.scaled(Vector3.ONE * randf_range(0.8, 1.3)), PIVOT + aim * (MUZZLE + 0.1))
	# From the gunner's own seat the post and the man would fill the view.
	var inside := keeper.call_up.away == self
	for part: String in ["body", "far", "glass", "door_gun"]:
		(_model.find_child(part, true, false) as Node3D).visible = not inside
	_disc_visible(not inside)


## Two crossed leaves of flame and a small star, pointing down -Z.
func _flash_mesh() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn: float in [0.0, PI * 0.5, PI * 0.25, PI * 0.75]:
		var side := Vector3.RIGHT.rotated(Vector3.FORWARD, turn) * (0.13 if turn == 0.0 or turn == PI * 0.5 else 0.06)
		var tip := Vector3(0.0, 0.0, -0.55)
		for corner: Array in [[Vector3.ZERO, 0.9], [side + tip * 0.3, 0.5], [tip, 0.0], [Vector3.ZERO, 0.9], [tip, 0.0], [-side + tip * 0.3, 0.5]]:
			tool.set_color(Color(1.0, 0.72, 0.34, corner[1]))
			tool.add_vertex(corner[0])
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.vertex_color_use_as_albedo = true
	tool.set_material(glow)
	return tool.commit()
