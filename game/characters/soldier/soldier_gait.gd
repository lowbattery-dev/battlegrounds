class_name SoldierGait
extends RefCounted
## Where the feet go. A foot on the ground stays on the very spot it landed, so it cannot slide; a foot in
## the air is flown to where the body will be when it lands. The same rules serve walking any way, running,
## sprinting, crouched steps, braking and shuffling round on the spot. A foot the body has left too far
## behind is picked up at once, so the hips never have to sink to reach it. Side 0 is the right, 1 the left.

## Where the ball of the foot and the ankle are at rest, measured from the ankle.
const BALL := Vector3(0.01, -0.065, -0.125)
const BALL_HEIGHT := 0.03
## Standing and crouched ready: right foot back and turned out, left foot leading.
const STAND: Array[Vector2] = [Vector2(0.155, 0.02), Vector2(-0.14, -0.27)]
const CROUCH: Array[Vector2] = [Vector2(0.17, 0.22), Vector2(-0.15, -0.3)]
const TURNED: Array[float] = [-24.0, 2.0]
const SPEEDS: Array[float] = [0.6, 1.8, 3.1, 4.83, 7.2]
## Length of one step and the share of a cycle a foot is down, at those speeds.
const STEPS: Array[float] = [0.42, 0.68, 0.95, 1.4, 1.5]
const DOWN: Array[float] = [0.66, 0.6, 0.46, 0.31, 0.22]
const LIFTS: Array[float] = [0.07, 0.1, 0.14, 0.22, 0.3]

## Furthest a planted foot may be left from under its hip, walking and standing.
const REACH_MOVING := 0.56
const REACH_STANDING := 0.42
## A turn bigger than this is taken as a hop, both feet at once.
const HOP_TURN := 1.6

## The ball of each foot in the world, and how each foot is turned.
var balls: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var yaws: Array[float] = [0.0, 0.0]
var lifts: Array[float] = [0.0, 0.0]
var pitches: Array[float] = [0.0, 0.0]
var planted: Array[bool] = [true, true]
## How far through the two-step cycle, 0 to 1.
var phase: float = 0.0
## 0 standing still, 1 in full stride.
var going: float = 0.0

var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _from_yaw: Array[float] = [0.0, 0.0]
## How far through its step a foot in the air is, how long that step takes and how high it goes.
var _t: Array[float] = [0.0, 0.0]
var _lasts: Array[float] = [0.3, 0.3]
var _high: Array[float] = [0.1, 0.1]
## The way round the body a standing step is going, so it cannot change its mind half way.
var _sweep: Array[float] = [0.0, 0.0]
var _moving := false
var _fresh := true


static func pace(speed: float, values: Array[float]) -> float:
	if speed <= SPEEDS[0]:
		return values[0]
	for i in range(1, SPEEDS.size()):
		if speed <= SPEEDS[i]:
			return lerpf(values[i - 1], values[i], (speed - SPEEDS[i - 1]) / (SPEEDS[i] - SPEEDS[i - 1]))
	return values[values.size() - 1]


## Put both feet straight where they belong: after appearing, landing or lying.
func reset() -> void:
	_fresh = true


## at is the body in the world, velocity flat, yaw of the hips in radians, crouch 0 to 1.
func update(delta: float, at: Vector3, velocity: Vector3, yaw: float, crouch: float) -> void:
	var speed := velocity.length()
	var facing := Basis(Vector3.UP, yaw)
	var homes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	for i in 2:
		var spot := STAND[i].lerp(CROUCH[i], crouch)
		homes[i] = at + facing * Vector3(spot.x, BALL_HEIGHT, spot.y - 0.06)
	if _fresh or balls[0].distance_to(at) > 2.5:
		_place_at(homes, yaw)
	var moving := speed > (0.25 if _moving else 0.4)
	going = move_toward(going, clampf(speed / 1.5, 0.0, 1.0) if moving else 0.0, delta * 5.0)
	if moving != _moving:
		# A step under way starts again from where the foot is, to its new target.
		for i in 2:
			if not planted[i]:
				_restart(i, clampf((1.0 - _t[i]) * _lasts[i], 0.12, 0.22))
	if moving:
		_stride(delta, at, velocity, facing)
	else:
		_shuffle(at, homes, yaw)
	_moving = moving
	for i in 2:
		_fly(i, delta, at, velocity, facing, yaw, homes[i])


func _place_at(homes: Array[Vector3], yaw: float) -> void:
	_fresh = false
	_moving = false
	for i in 2:
		balls[i] = homes[i]
		yaws[i] = yaw + deg_to_rad(TURNED[i])
		planted[i] = true
		lifts[i] = 0.0
		pitches[i] = 0.0


## Keep time, and pick up whichever foot's turn it is, or whichever has been left behind.
func _stride(delta: float, at: Vector3, velocity: Vector3, facing: Basis) -> void:
	var speed := velocity.length()
	var way := velocity / speed
	var down := pace(speed, DOWN)
	var cycle := _length(way, speed, facing) * 2.0
	if not _moving:
		# Whichever foot trails moves first.
		var first := 0 if (balls[0] - at).dot(way) < (balls[1] - at).dot(way) else 1
		phase = fposmod(down - 0.5 * first, 1.0)
	phase = fposmod(phase + speed * delta / cycle, 1.0)
	var swing := (1.0 - down) * cycle / speed
	for i in 2:
		if not planted[i]:
			continue
		var own := fposmod(phase + 0.5 * i, 1.0)
		var hip := at + facing * Vector3(0.11 if i == 0 else -0.11, 0.0, 0.0)
		var behind := Vector2(balls[i].x - hip.x, balls[i].z - hip.z).length()
		if own >= down and own < down + (1.0 - down) * 0.5:
			_lift(i, maxf((1.0 - own) * cycle / speed, 0.14), pace(speed, LIFTS))
		elif behind > REACH_MOVING and (balls[i] - hip).dot(way) < 0.0:
			# Reversing or a shove: go now, and take the beat from this step.
			phase = fposmod(down - 0.5 * i, 1.0)
			_lift(i, maxf(swing, 0.14), pace(speed, LIFTS))


func _length(way: Vector3, speed: float, facing: Basis) -> float:
	# Steps are shorter going sideways or backwards than going ahead.
	var along := way.dot(facing * Vector3.FORWARD)
	return pace(speed, STEPS) * lerpf(0.72, 1.0, clampf(along, 0.0, 1.0))


## Standing: bring back any foot that is out of place, one at a time unless it is far gone.
func _shuffle(at: Vector3, homes: Array[Vector3], yaw: float) -> void:
	var off: Array[float] = [0.0, 0.0]
	var turned: Array[float] = [0.0, 0.0]
	for i in 2:
		off[i] = Vector2(balls[i].x - homes[i].x, balls[i].z - homes[i].z).length()
		turned[i] = absf(angle_difference(yaws[i], yaw + deg_to_rad(TURNED[i])))
	var hop := maxf(turned[0], turned[1]) > HOP_TURN and planted[0] and planted[1]
	# The foot furthest out of place goes first.
	var first := 0 if off[0] + turned[0] * 0.2 >= off[1] + turned[1] * 0.2 else 1
	for n in 2:
		var i := (first + n) % 2
		if not planted[i]:
			continue
		var stranded := off[i] > REACH_STANDING or Vector2(balls[i].x - at.x, balls[i].z - at.z).length() > REACH_STANDING + 0.14
		var wants := off[i] > 0.2 or turned[i] > 0.75 or absf(balls[i].y - homes[i].y) > 0.12
		if hop or stranded or (wants and planted[1 - i]):
			_lift(i, 0.24 if hop or stranded else 0.22, 0.09 if hop else 0.07)


func _lift(i: int, lasts: float, high: float) -> void:
	planted[i] = false
	_high[i] = high
	_restart(i, lasts)


func _restart(i: int, lasts: float) -> void:
	_from[i] = balls[i] + Vector3.UP * lifts[i]
	balls[i] = _from[i]
	lifts[i] = 0.0
	_from_yaw[i] = yaws[i]
	_t[i] = 0.0
	_lasts[i] = lasts
	_sweep[i] = INF


## Move a foot in the air towards where it is to land; roll a planted one.
func _fly(i: int, delta: float, at: Vector3, velocity: Vector3, facing: Basis, yaw: float, home: Vector3) -> void:
	var speed := velocity.length()
	var fast := smoothstep(4.8, 7.2, speed)
	if planted[i]:
		lifts[i] = 0.0
		if not _moving:
			pitches[i] = move_toward(pitches[i], 0.0, delta * 180.0)
			return
		var share := fposmod(phase + 0.5 * i, 1.0) / pace(speed, DOWN)
		# The heel strikes, then peels up before the foot leaves.
		var peel := -lerpf(42.0, 62.0, fast) * smoothstep(0.45, 1.0, share) if share <= 1.0 else 0.0
		var strike := (8.0 if speed < 3.0 else 0.0) * (1.0 - smoothstep(0.0, 0.2, share))
		pitches[i] = move_toward(pitches[i], peel * going + strike, delta * 600.0)
		return
	_t[i] = minf(_t[i] + delta / _lasts[i], 1.0)
	var t := _t[i]
	var eased := t * t * (3.0 - 2.0 * t) * 0.6 + t * 0.4
	if _moving:
		var way := velocity / speed
		var ahead := pace(speed, DOWN) * _length(way, speed, facing) * 2.0 * lerpf(0.45, 0.4, fast)
		var target := at + velocity * ((1.0 - t) * _lasts[i]) + way * ahead + facing * Vector3(0.11 if i == 0 else -0.11, BALL_HEIGHT, -0.03)
		balls[i] = _from[i].lerp(target, eased)
		yaws[i] = lerp_angle(_from_yaw[i], yaw + deg_to_rad(TURNED[i]) * 0.25, t)
		# Toes drop behind, then come up to meet the ground.
		pitches[i] = lerpf(-48.0, 12.0 if speed < 3.0 else 2.0, smoothstep(0.0, 0.85, t)) * going
	else:
		_round_to(i, at, home, eased)
		yaws[i] = lerp_angle(_from_yaw[i], yaw + deg_to_rad(TURNED[i]), eased)
		pitches[i] = -18.0 * sin(PI * t)
	lifts[i] = _high[i] * sin(PI * pow(t, 0.75))
	if t >= 1.0:
		planted[i] = true
		lifts[i] = 0.0
		balls[i].y = at.y + BALL_HEIGHT


## A standing step goes round the body, not through it, so the shins never cross.
func _round_to(i: int, at: Vector3, home: Vector3, t: float) -> void:
	var a := _from[i] - at
	var b := home - at
	var start := atan2(a.x, a.z)
	var sweep := angle_difference(start, atan2(b.x, b.z))
	if is_inf(_sweep[i]):
		# Both feet of a hop go the same way round.
		var other := _sweep[1 - i]
		if absf(sweep) > HOP_TURN and not planted[1 - i] and not is_inf(other) and signf(other) != signf(sweep):
			sweep += TAU * signf(other)
	else:
		sweep = _sweep[i] + angle_difference(_sweep[i], sweep)
	_sweep[i] = sweep
	var angle := start + sweep * t
	var out := lerpf(Vector2(a.x, a.z).length(), Vector2(b.x, b.z).length(), t)
	balls[i] = at + Vector3(sin(angle) * out, lerpf(a.y, b.y, t), cos(angle) * out)


## Write ankles, turns and toes into a pose. to_body takes the world into the body's space.
func write(pose: SoldierPose, to_body: Transform3D, body_yaw: float) -> void:
	for i in 2:
		var turn := Basis(Vector3.UP, yaws[i] - body_yaw) * Basis(Vector3.RIGHT, deg_to_rad(pitches[i]))
		var ball := to_body * (balls[i] + Vector3.UP * lifts[i])
		var offset := BALL
		if i == 1:
			offset.x = -offset.x
		pose.feet[i] = ball - turn * offset
		pose.foot_turns[i] = turn
		pose.toes[i] = maxf(-pitches[i], 0.0) * (1.0 if planted[i] else 0.4)
		pose.knees[i] = Basis(Vector3.UP, yaws[i] - body_yaw) * Vector3(0.12 if i == 0 else -0.12, 0.0, -1.0)
