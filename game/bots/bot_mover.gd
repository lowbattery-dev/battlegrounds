class_name BotMover
extends RefCounted
## Getting somewhere on the navigation mesh: follows a path, rounds its corners, gives way to team mates,
## climbs where the path goes up, and shakes itself loose when it catches on something.

const NEAR := 0.45
const ROOM := 1.3
const CHECK_EVERY := 0.6

var bot: Bot
var goal := Vector3.ZERO
var moving: bool = false
var path := PackedVector3Array()
## The climb ahead wants a jump, and the view turned the way of it.
var jump: bool = false
## How often it has had to shake itself loose, for tests.
var snags: int = 0
var _index: int = 0
var _heading := Vector3.ZERO
var _check_in: float = 0.0
var _checked_at := Vector3.ZERO
var _stuck: int = 0
var _side_left: float = 0.0
var _side := Vector3.ZERO
var _repath_in: float = 0.0
## How far the way ahead is bent round a corner or a team mate, worked out every few ticks.
var _bend := Vector3.ZERO
var _bend_in: float = 0.0


func _init(owner: Bot) -> void:
	bot = owner


func stop() -> void:
	moving = false
	jump = false
	_stuck = 0
	_side_left = 0.0


## Head for a place. Asking again for about the same place keeps the path.
func go_to(point: Vector3) -> void:
	if moving and point.distance_to(goal) < 0.8:
		return
	goal = point
	moving = true
	_stuck = 0
	_bend_in = 0.0
	_check_in = CHECK_EVERY
	_checked_at = bot.global_position
	_plan()


func _plan() -> void:
	path = bot.world.path(bot.global_position, goal)
	_index = 1 if path.size() > 1 else 0
	_repath_in = 3.0


## Standing to turn round is not being stuck.
func turning() -> void:
	_check_in = CHECK_EVERY
	_checked_at = bot.global_position


func arrived(within: float = NEAR) -> bool:
	var off := goal - bot.global_position
	return Vector2(off.x, off.z).length() < within and absf(off.y) < 1.2


## Metres still to walk.
func remaining() -> float:
	if not moving or path.is_empty():
		return 0.0
	var total := bot.global_position.distance_to(path[_index])
	for i in range(_index, path.size() - 1):
		total += path[i].distance_to(path[i + 1])
	return total


## Does the path turn sharply within this far?
func turns_within(metres: float) -> bool:
	if not moving or _index >= path.size() - 1:
		return false
	var to := path[_index] - bot.global_position
	var on := path[_index + 1] - path[_index]
	to.y = 0.0
	on.y = 0.0
	return to.length() < metres and to.angle_to(on) > 0.7


## A point along the path this far ahead, for the eyes to rest on.
func ahead(metres: float) -> Vector3:
	var from := bot.global_position
	for i in range(_index, path.size()):
		var step := from.distance_to(path[i])
		if step >= metres:
			return from.move_toward(path[i], metres)
		metres -= step
		from = path[i]
	return from


## The way to push the stick this tick, flat in the world, at most 1 long.
func direction(delta: float) -> Vector3:
	jump = false
	if not moving or path.is_empty():
		return Vector3.ZERO
	var here := bot.global_position
	while _index < path.size() - 1 and _passed(here, path[_index]):
		_index += 1
	var to := path[_index] - here
	var rise := to.y
	to.y = 0.0
	var far := to.length()
	if _index == path.size() - 1 and far < NEAR * 0.7 and absf(rise) < 1.2:
		moving = false
		return Vector3.ZERO
	# A path point well above: a ledge to climb.
	if rise > 0.5 and far < 1.5 and bot.is_on_wall():
		jump = true
	var way := to / maxf(far, 0.001)
	_bend_in -= delta
	if _bend_in <= 0.0:
		_bend_in = 0.1
		_bend = _give_way(_round_corner(way, far)) - way
	way = (way + _bend).normalized()
	_watch_for_snags(delta)
	if _side_left > 0.0:
		_side_left -= delta
		way = _side
	# Turns are eased so the feet never flicker between two answers. Less than a quarter of a degree is there
	# already: so small an angle has no axis to turn about.
	var close := _heading.dot(way)
	_heading = way if _heading == Vector3.ZERO or close < -0.3 or close > 0.99999 else _heading.slerp(way, 1.0 - exp(-delta * 16.0)).normalized()
	_repath_in -= delta
	if _repath_in <= 0.0 and bot.on_ground:
		_plan()
	return _heading


func _passed(here: Vector3, point: Vector3) -> bool:
	var off := point - here
	return Vector2(off.x, off.z).length() < NEAR and off.y < 0.6 and off.y > -1.6


## Start turning before the corner, if the ground allows the shortcut.
func _round_corner(way: Vector3, far: float) -> Vector3:
	if far > 1.3 or _index >= path.size() - 1 or absf(path[_index + 1].y - bot.global_position.y) > 0.3:
		return way
	var next := path[_index + 1] - bot.global_position
	next.y = 0.0
	var blend := way.lerp(next.normalized(), (1.3 - far) / 1.3 * 0.7).normalized()
	return blend if bot.world.walkable(bot.global_position + blend * 0.8) else way


## Step aside for a team mate in the way, both to their own right, so two never dance.
func _give_way(way: Vector3) -> Vector3:
	for other in bot.world.fighters:
		if other == bot or other.down or not Teams.friends(bot, other):
			continue
		var off := other.global_position - bot.global_position
		if absf(off.y) > 1.5:
			continue
		off.y = 0.0
		var far := off.length()
		if far > ROOM or far < 0.01:
			continue
		var head_on := way.dot(off / far)
		if head_on < 0.2 and far > 0.8:
			continue
		var right := way.cross(Vector3.UP)
		var side := -signf(right.dot(off)) if absf(right.dot(off)) > 0.25 else 1.0
		var bent := (way + right * side * (ROOM - far) * 1.6 - off / far * maxf(0.8 - far, 0.0)).normalized()
		if bot.world.walkable(bot.global_position + bent * 0.6):
			way = bent
	return way


func _watch_for_snags(delta: float) -> void:
	_check_in -= delta
	if _check_in > 0.0:
		return
	_check_in = CHECK_EVERY
	var walked := bot.global_position.distance_to(_checked_at)
	_checked_at = bot.global_position
	if walked > 0.45 * lerpf(1.0, 0.4, bot.crouch) * lerpf(1.0, 0.25, bot.prone) or bot.mantling:
		_stuck = 0
		return
	_stuck += 1
	snags += 1
	# First a step aside; a hop only if that did not help, or nobody would ever walk round a box.
	jump = _stuck >= 2
	var angle := bot.rng.randf_range(1.2, 2.2) * (1.0 if bot.rng.randf() < 0.5 else -1.0)
	_side = (_heading if _heading != Vector3.ZERO else Vector3.FORWARD).rotated(Vector3.UP, angle)
	_side_left = 0.3 if _stuck == 1 else 0.45
	_plan()
	if _stuck >= 5:
		# This place cannot be reached from here: give it up.
		moving = false
		_stuck = 0
		bot.brain.gave_up()
