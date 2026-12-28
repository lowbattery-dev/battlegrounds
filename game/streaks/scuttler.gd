class_name Scuttler
extends StreakThing
## A little radio car with a charge on it. The player drives it by its own camera and fires to set it off;
## a bot's car finds its own way to the nearest enemy. It can be shot, and its battery runs out.

const LASTS := 30.0
const SPEED := 8.5
const PULL := 14.0
const TURN := 2.9
const GRAVITY := 20.0
## The lens on its mast.
const EYE := Vector3(0.0, 0.245, -0.285)
## A bot's car goes off this close to somebody.
const NEAR := 2.2

var driven := false
## Tests push the stick and the button here.
var test_stick := Vector2.ZERO
var test_fire := false

var health := Health.new()
var _car := CharacterBody3D.new()
var _box := Hitbox.new()
var _camera: Camera3D
var _sight: GunSight
var _heading := 0.0
var _speed := 0.0
var _fall := 0.0
var _age := 0.0
var _wheels: Array[Node3D] = []
var _motor: AudioStreamPlayer3D
var _rolled := 0.0
var _last_seen := Vector3.ZERO
var _path := PackedVector3Array()
var _next := 0
var _plan_in := 0.0
var _hurt_was := 100.0
var _off := false


func _init(of: Streaks, caller: Fighter) -> void:
	super(of, caller)
	driven = caller == of.game.player
	_heading = deg_to_rad(caller.yaw)
	var ahead := Vector3(-sin(_heading), 0.0, -cos(_heading))
	var from := caller.global_position + Vector3.UP * 0.5
	# Set down a step ahead, or at the feet against a wall.
	var wall := caller.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * 1.1, 1))
	at.origin = caller.global_position + (ahead * 0.9 if wall.is_empty() else Vector3.ZERO) + Vector3.UP * 0.05
	at.basis = Basis(Vector3.UP, _heading)


func _build() -> void:
	var model := StreakModels.make(&"buggy")
	body.add_child(model)
	for part: String in ["wheel_fl", "wheel_fr", "wheel_bl", "wheel_br"]:
		_wheels.append(model.find_child(part, true, false))
	_motor = StreakSound.loop(&"rc_motor", body, -9.0, 4.0)
	_car.collision_layer = 0
	_car.collision_mask = 1
	_car.floor_max_angle = deg_to_rad(50.0)
	_car.floor_snap_length = 0.3
	var shape := CollisionShape3D.new()
	var form := SphereShape3D.new()
	form.radius = 0.17
	shape.shape = form
	shape.position.y = 0.17
	_car.add_child(shape)
	_car.top_level = true
	add_child(_car)
	_car.global_position = at.origin
	health.maximum = 25.0
	health.died.connect(func(_hit: HitInfo) -> void: _break())
	add_child(health)
	_box.health = health
	_box.surface = &"metal"
	var target := CollisionShape3D.new()
	var size := BoxShape3D.new()
	size.size = Vector3(0.48, 0.34, 0.66)
	target.shape = size
	target.position.y = 0.18
	_box.add_child(target)
	_box.top_level = true
	add_child(_box)
	_last_seen = at.origin
	StreakSound.at(&"rc_arm", at.origin, -4.0, 6.0)
	if driven:
		_camera = Camera3D.new()
		_camera.top_level = true
		_camera.fov = 68.0
		_camera.near = 0.04
		_camera.far = keeper.game.player.camera.far
		add_child(_camera)
		_hurt_was = keeper.game.player.health.current
		keeper.call_up.begin_away(self, _camera)
		_sight = GunSight.new()
		_sight.title = StreakList.title(&"scuttler").to_upper()
		_sight.small = true
		add_child(_sight)


func flying() -> bool:
	return false


func threatens() -> bool:
	return true


func _step(delta: float) -> void:
	_age += delta
	if _off:
		return
	var stick := Vector2.ZERO
	var fire := false
	if driven:
		var player := keeper.game.player
		# Hurt, or down: the hands come off the controls.
		if player.down or not keeper.fighting() or player.health.current < _hurt_was - 1.0 or keeper.call_up.away != self:
			_release()
		else:
			_hurt_was = player.health.current
			stick = test_stick
			stick.x = clampf(stick.x + Input.get_axis(&"move_left", &"move_right"), -1.0, 1.0)
			stick.y = clampf(stick.y + Input.get_axis(&"move_back", &"move_forward"), -1.0, 1.0)
			fire = test_fire or _age > 0.6 and Input.is_action_pressed(&"fire")
	elif by is Bot:
		var goal := _hunt(delta)
		stick = goal
		fire = goal == Vector2.ZERO and _age > 1.0
	_speed = move_toward(_speed, stick.y * SPEED, PULL * delta)
	_heading -= stick.x * TURN * delta * clampf(absf(_speed) / 2.0, 0.35, 1.0) * (-1.0 if stick.y < 0.0 else 1.0)
	var ahead := Vector3(-sin(_heading), 0.0, -cos(_heading))
	_fall = 0.0 if _car.is_on_floor() else _fall - GRAVITY * delta
	_car.velocity = ahead * _speed + Vector3.UP * _fall
	_car.move_and_slide()
	var here := _car.global_position
	var up := _car.get_floor_normal() if _car.is_on_floor() else Vector3.UP
	var forward := ahead.slide(up).normalized()
	at = Transform3D(Basis(forward.cross(up), up, -forward).orthonormalized(), here)
	_box.global_transform = at
	if fire or (_age > LASTS):
		explode()
	elif here.y < keeper.game.map.floor_limit or here.y < -1.0:
		_break()


## A bot's car: along the ways people walk, to whoever is nearest. Nothing when it is there.
func _hunt(delta: float) -> Vector2:
	_plan_in -= delta
	var bot := by as Bot
	var target: Fighter = null
	var nearest := INF
	for who in keeper.enemies_of(team):
		var far := who.global_position.distance_to(at.origin)
		if far < nearest:
			nearest = far
			target = who
	if target == null:
		return Vector2(0.0, 0.3)
	if nearest < NEAR:
		return Vector2.ZERO
	if _plan_in <= 0.0:
		_plan_in = 0.5
		_path = bot.world.path(at.origin, target.global_position)
		_next = 0
	while _next < _path.size() and Vector2(_path[_next].x - at.origin.x, _path[_next].z - at.origin.z).length() < 0.7:
		_next += 1
	var goal := _path[_next] if _next < _path.size() else target.global_position
	var turn := angle_difference(_heading, atan2(-(goal.x - at.origin.x), -(goal.z - at.origin.z)))
	return Vector2(clampf(-turn * 2.0, -1.0, 1.0), clampf(1.0 - absf(turn) * 0.7, 0.2, 0.85))


func explode() -> void:
	if _off:
		return
	_off = true
	var where := at.origin + Vector3.UP * 0.3
	_box.collision_layer = 0
	_release()
	var data := StreakList.weapon(&"scuttler")
	Blast.go_off(where, data, by if is_instance_valid(by) else null, get_world_3d())
	keeper.game.recorder.note_boom(where, data.blast_radius)
	retire()


## Shot to bits before it could go off.
func _break() -> void:
	if _off:
		return
	_off = true
	_box.collision_layer = 0
	_release()
	Fx.impact(at.origin + Vector3.UP * 0.2, Vector3.UP, &"metal", Vector3.DOWN, null)
	Fx.puff(at.origin + Vector3.UP * 0.2, Vector3.UP, 0.7, Color(0.1, 0.1, 0.1, 0.7))
	GearSound.at(&"broken", at.origin)
	retire()


func retire() -> void:
	_off = true
	_box.collision_layer = 0
	_release()
	super()


## Give the eyes back.
func _release() -> void:
	if not driven:
		return
	driven = false
	if keeper.call_up.away == self:
		keeper.call_up.end_away()
	if _sight:
		_sight.queue_free()
		_sight = null


func _dress(_since: float, delta: float, _value: float) -> void:
	var here := body.global_position
	var went := (here - _last_seen)
	_last_seen = here
	_rolled += went.dot(-body.global_basis.z) / 0.095
	for wheel in _wheels:
		wheel.rotation.x = -_rolled
	var pace := went.length() / maxf(delta, 0.001)
	StreakSound.ride(_motor, went / maxf(delta, 0.001), 0.6 + clampf(pace / SPEED, 0.0, 1.0) * 0.8)


func _process(delta: float) -> void:
	super(delta)
	if _camera and keeper.call_up.away == self:
		var eye := body.global_transform * EYE
		var flat := Basis(Vector3.UP, _heading)
		_camera.global_transform = Transform3D(flat * Basis(Vector3.RIGHT, -0.08), eye)
		_sight.left = LASTS - _age
