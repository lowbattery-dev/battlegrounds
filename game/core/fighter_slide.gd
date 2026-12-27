class_name FighterSlide
extends RefCounted
## The slide: running, then the crouch key. The rules, with their numbers:
## It starts only on the ground, after at least 0.25 s of real sprinting, with the hands free and not
## within 0.5 s of the last one. It goes the way the body is moving. The pace rises to 1.3 times the sprint
## in 0.08 s and friction, growing all the time, ends it about 0.85 s after the start; downhill lasts longer
## and uphill shorter, never more than 1.5 s. The eyes sink to 0.85 m in 0.15 s and the body is as low as
## a crouch. Looking round is free, but the body bends its way only 35 degrees a second. Aiming, firing,
## reloading, throwing and the knife all work. Jumping leaves it with the pace kept, up to sprint pace.
## A wall met squarely ends it, a slanting one turns it. Over an edge it becomes a fall and lands crouched.
## At the end one stays down if the crouch key is held, and else stands up, running again if Shift is held.
## It costs 0.8 s of breath.

const AFTER := 0.25
const BOOST := 1.3
## Seconds in which the pace rises.
const KICK := 0.08
## Friction in m/s2 as the slide begins, and how much more it grows each second.
const DRAG := 2.5
const DRAG_GROWTH := 13.0
## Below this pace it is over.
const END := 3.2
const MOST := 1.5
## Share of gravity that works along a slope.
const SLOPE := 0.75
const STEER := 35.0
const COOLDOWN := 0.5
const BREATH := 0.8
## A crouch pressed a moment before the run is long enough still counts.
const REMEMBER := 0.15
const EYE := 0.85
const SINK := 0.15
const RISE := 0.2
## How squarely a wall must be met to end it: 1 is head on.
const WALL := 0.7

var on: bool = false
## Which way it goes, and how fast.
var way := Vector3.FORWARD
var pace: float = 0.0
## The most this slide may reach.
var top: float = 0.0
var time: float = 0.0
## 0 up, 1 all the way down: the eyes, the body others see and the gun follow it.
var low: float = 0.0
## Gone over an edge while sliding: stays crouched until the feet are down.
var falling: bool = false

var _from: float = 0.0
var _wait: float = 0.0
var _asked: float = 0.0
var _me: Fighter


func _init(owner: Fighter) -> void:
	_me = owner


## The crouch key went down while running.
func ask() -> void:
	_asked = REMEMBER


## A slide is about to start, so the run must not be broken off by the key that asks for it.
func coming() -> bool:
	return _asked > 0.0 and _wait <= 0.0 and _me.sprinting


## Once a tick. True when one should start now.
func due(delta: float) -> bool:
	_wait -= delta
	low = move_toward(low, 1.0 if on else 0.0, delta / (SINK if on else RISE))
	if _asked <= 0.0:
		return false
	return _can_start()


## Count the asking down. True on the tick it runs out unanswered.
func lapsed(delta: float) -> bool:
	if _asked <= 0.0:
		return false
	_asked -= delta
	return _asked <= 0.0


func _can_start() -> bool:
	return _me.sprinting and _me.sprint_for >= AFTER and _me.on_ground and _wait <= 0.0 and not on \
			and not _me.hands_busy() and not _me.gear.last_stand \
			and Vector2(_me.velocity.x, _me.velocity.z).length() > Fighter.WALK_SPEED


func start() -> void:
	var flat := Vector3(_me.velocity.x, 0.0, _me.velocity.z)
	on = true
	falling = false
	time = 0.0
	_asked = 0.0
	way = flat.normalized()
	_from = flat.length()
	pace = _from
	top = maxf(_me.sprint_pace() * BOOST, _from)


## Stop here. It leaves the body with whatever pace it had.
func end() -> void:
	if not on:
		return
	on = false
	_wait = COOLDOWN


## Forget everything: a new life, or a new place.
func clear() -> void:
	on = false
	falling = false
	low = 0.0
	_wait = 0.0
	_asked = 0.0


## The velocity along the ground for this tick.
func advance(delta: float) -> Vector3:
	time += delta
	var ahead := -Basis(Vector3.UP, deg_to_rad(_me.yaw)).z
	var off := way.signed_angle_to(ahead, Vector3.UP)
	# Looking back over the shoulder does not turn the legs.
	if absf(off) < PI * 0.5:
		var turn := deg_to_rad(STEER) * delta
		way = way.rotated(Vector3.UP, clampf(off, -turn, turn))
	if time < KICK + delta:
		pace = lerpf(_from, top, minf(time / KICK, 1.0))
		return way * pace
	var slope := 0.0
	if _me.is_on_floor():
		var normal := _me.get_floor_normal()
		slope = Vector3(normal.x, 0.0, normal.z).dot(way) * Fighter.GRAVITY * SLOPE
	pace = clampf(pace + (slope - DRAG - DRAG_GROWTH * (time - KICK)) * delta, 0.0, top)
	var moving := way * pace
	if pace < END or time > MOST:
		end()
	return moving


## After the body has moved: what did it run into, and is there still ground under it?
func after_move(moved: float, delta: float) -> void:
	if not on:
		return
	if not _me.on_ground:
		falling = true
		end()
		return
	for i in _me.get_slide_collision_count():
		var normal := _me.get_slide_collision(i).get_normal()
		if normal.y > 0.6:
			continue
		var wall := Vector3(normal.x, 0.0, normal.z).normalized()
		var into := -way.dot(wall)
		if into <= 0.02:
			continue
		if into > WALL:
			end()
			return
		way = (way - wall * way.dot(wall)).normalized()
		pace *= 1.0 - into * 0.5
	# Caught in a corner or on something: it is over, rather than pushing on for nothing.
	if time > KICK and moved < pace * delta * 0.3:
		end()
