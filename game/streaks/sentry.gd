class_name StreakSentry
extends StreakThing
## A gun on legs: it turns its head over the ground in front of it, takes anyone of the other side it can
## see there, and fires in short bursts. It can be shot, blown up, or knifed from behind.

const LASTS := 60.0
const REACH := 30.0
## Degrees to either side of the way it was set down.
const WIDE := 80.0
const TURN := 150.0
const NOTICE := 0.55
const SHOT := 0.11
const BURST := 7
const PAUSE := 0.4
const HIT := 17.0
const HEAD := 0.62
const PIVOT := 0.78
const MUZZLE := 0.8

var health := SentryHealth.new()
var spot := Vector3.ZERO
var facing := 0.0
var _age := 0.0
var _head := 0.0
var _pitch := 0.0
var _target: Fighter
var _seen_for := 0.0
var _look_in := 0.0
var _shot_in := 0.0
var _left := BURST
var _rounds := 0
var _broken := -1.0
var _fired := 0.0
var _yaw_node := Node3D.new()
var _pitch_node := Node3D.new()
var _lamp: Node3D
var _servo: AudioStreamPlayer3D
var _box := Hitbox.new()
var _head_was := 0.0


func _init(of: Streaks, caller: Fighter, where: Vector3, way: Vector3) -> void:
	super(of, caller)
	spot = where
	facing = atan2(-way.x, -way.z)


func _build() -> void:
	var model := StreakModels.make(&"sentry")
	body.add_child(model)
	_yaw_node.position.y = HEAD
	model.add_child(_yaw_node)
	_pitch_node.position.y = PIVOT - HEAD
	_yaw_node.add_child(_pitch_node)
	for part: String in ["head", "gun", "lamp"]:
		var node := model.find_child(part, true, false) as Node3D
		var keep := node.position
		var into := _yaw_node if part == "head" else _pitch_node
		model.remove_child(node)
		into.add_child(node)
		node.position = keep - Vector3(0.0, HEAD if part == "head" else PIVOT, 0.0)
	_lamp = _pitch_node.find_child("lamp", true, false)
	_servo = StreakSound.loop(&"servo", body, -14.0, 5.0)
	at = Transform3D(Basis(Vector3.UP, facing), spot)
	health.team = team
	health.owner_node = self
	health.died.connect(_on_broken)
	add_child(health)
	_box.health = health
	_box.surface = &"metal"
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(0.55, 0.95, 0.7)
	shape.shape = form
	_box.add_child(shape)
	add_child(_box)
	_box.top_level = true
	_box.global_position = spot + Vector3.UP * 0.5
	_box.global_rotation.y = facing
	global_transform = at
	StreakSound.at(&"sentry_lock", spot + Vector3.UP, -8.0, 6.0, 0.8)


func threatens() -> bool:
	return _broken < 0.0


func _step(delta: float) -> void:
	_age += delta
	if _broken >= 0.0:
		_broken += delta
		if _broken > 6.0:
			retire()
		return
	if _age > LASTS:
		Fx.puff(spot + Vector3.UP * 0.7, Vector3.UP, 0.8, Color(0.3, 0.3, 0.3, 0.6))
		_end()
		retire()
		return
	if _age < 1.0:
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.2
		_pick()
	if _target == null or not is_instance_valid(_target) or _target.down:
		_target = null
		# Sweeping slowly from side to side.
		_turn_to(sin(_age * 0.7) * deg_to_rad(55.0), 0.0, delta, 0.4)
		extra = _head
		return
	var to := _target.global_position + Vector3.UP * 1.0 - (spot + Vector3.UP * PIVOT)
	var yaw := angle_difference(facing, atan2(-to.x, -to.z))
	_turn_to(yaw, atan2(to.y, Vector2(to.x, to.z).length()), delta, 1.0)
	extra = _head
	_seen_for += delta
	if _seen_for < NOTICE or absf(angle_difference(_head, yaw)) > 0.1:
		return
	_shot_in -= delta
	if _shot_in <= 0.0:
		_shot_in = SHOT
		_fire(to)
		_left -= 1
		if _left <= 0:
			_left = BURST
			_shot_in = PAUSE


func _turn_to(yaw: float, pitch: float, delta: float, pace: float) -> void:
	_head = move_toward(_head, clampf(yaw, -deg_to_rad(WIDE), deg_to_rad(WIDE)), deg_to_rad(TURN) * delta * pace)
	_pitch = move_toward(_pitch, clampf(pitch, -0.45, 0.6), 2.0 * delta)


func _pick() -> void:
	var from := spot + Vector3.UP * PIVOT
	var best: Fighter = null
	var nearest := REACH
	for who in keeper.enemies_of(team):
		if not Gear.shows_to_machines(who) or keeper.shielded(who):
			continue
		var chest := who.global_position + Vector3.UP * 1.0
		var to := chest - from
		if to.length() >= nearest or absf(angle_difference(facing, atan2(-to.x, -to.z))) > deg_to_rad(WIDE):
			continue
		if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, chest, 1)).is_empty():
			nearest = to.length()
			best = who
	if best != _target:
		_target = best
		_seen_for = 0.0
		_left = BURST
		if best:
			StreakSound.at(&"sentry_lock", spot + Vector3.UP, -2.0, 9.0)


func _fire(to: Vector3) -> void:
	var from := spot + Vector3.UP * PIVOT
	var way := (to.normalized() + Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.028).normalized()
	var query := PhysicsRayQueryParameters3D.create(from, from + way * (REACH + 10.0), 0b101)
	query.collide_with_areas = true
	query.exclude = [_box.get_rid()]
	var found := get_world_3d().direct_space_state.intersect_ray(query)
	var end: Vector3 = found.get("position", from + way * (REACH + 10.0))
	var muzzle := from + way * MUZZLE
	_rounds += 1
	_fired = 0.05
	if _rounds % 3 == 0:
		Fx.tracer(muzzle, end)
	Sfx.shot(&"commando", muzzle, false)
	Fx.casing(Transform3D(Basis.looking_at(way), from), Vector3.UP * 1.5 + way.cross(Vector3.UP) * 1.6)
	Events.decoy_fired.emit(by, muzzle, 1.0)
	if found.is_empty():
		return
	var box := found.collider as Hitbox
	if box == null:
		Fx.impact(end, found.normal, Surface.of(found.collider), way, found.collider)
		return
	var hit := HitInfo.new()
	hit.position = end
	hit.direction = way
	hit.normal = -way
	hit.distance = from.distance_to(end)
	hit.surface = box.surface
	hit.zone = box.zone
	hit.shooter = by
	hit.weapon = StreakList.weapon(&"sentry")
	hit.damage = HIT
	Sfx.impact(box.surface, end)
	var result := box.take_hit(hit)
	if result != Health.Result.NONE and by == keeper.game.player:
		Events.player_hit.emit(result, hit)


func retire() -> void:
	_end()
	super()


## No longer a target, and no longer looking.
func _end() -> void:
	_box.collision_layer = 0
	_target = null


func _on_broken(hit: HitInfo) -> void:
	_broken = 0.0
	_end()
	var top := spot + Vector3.UP * 0.75
	Fx.explosion(top, 1.6, &"flash")
	Fx.impact(top, Vector3.UP, &"metal", Vector3.DOWN, null)
	GearSound.at(&"broken", top)
	Sfx.play_at(&"drone_down", top, -4.0)
	var breaker := hit.shooter as Fighter
	if breaker:
		breaker.score += 50
		if breaker == keeper.game.player:
			Events.score_popup.emit(50, "Sentry down")


func _dress(age: float, delta: float, head: float) -> void:
	_fired = maxf(_fired - delta, 0.0)
	_yaw_node.rotation.y = head
	_pitch_node.rotation.x = _pitch if not keeper.replaying() else 0.0
	_pitch_node.position.z = 0.012 if _fired > 0.02 else 0.0
	var broken := _broken >= 0.0 and not keeper.replaying()
	# Broken, it sags on its legs and smokes.
	_yaw_node.rotation.z = 0.5 if broken else 0.0
	_pitch_node.rotation.x = -0.5 if broken else _pitch_node.rotation.x
	_lamp.visible = not broken and fmod(age, 0.25 if _target else 1.4) < 0.12
	if broken and randf() < delta * 7.0:
		Fx.puff(spot + Vector3.UP * 0.8, Vector3.UP, randf_range(0.4, 0.9), Color(0.08, 0.08, 0.08, 0.6))
	var moving := absf(head - _head_was) / maxf(delta, 0.001)
	_head_was = head
	if moving > 0.12 and not broken:
		StreakSound.ride(_servo, Vector3.ZERO, clampf(0.7 + moving * 0.35, 0.7, 1.4))
	elif _servo.playing:
		_servo.stop()
