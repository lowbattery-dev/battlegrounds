class_name SoldierGait
extends RefCounted
## Where the feet go. A foot on the ground stays on the very spot it landed, so it cannot slide; a foot in
## the air is flown to where the body will be when it lands. The same rules serve walking any way, running,
## sprinting, crouched steps and shuffling round on the spot. Side 0 is the right, 1 the left.

## Where the ball of the foot and the ankle are at rest, measured from the ankle.
const BALL := Vector3(0.01, -0.065, -0.125)
const BALL_HEIGHT := 0.03
## Standing and crouched ready: right foot back and turned out, left foot leading.
const STAND: Array[Vector2] = [Vector2(0.155, 0.02), Vector2(-0.14, -0.27)]
const CROUCH: Array[Vector2] = [Vector2(0.17, 0.22), Vector2(-0.15, -0.3)]
const TURNED: Array[float] = [-24.0, 2.0]
const SPEEDS: Array[float] = [0.6, 1.8, 3.1, 4.83, 7.2]
## Length of one step and the share of a cycle a foot is down, at those speeds.
const STEPS: Array[float] = [0.42, 0.68, 0.95, 1.42, 1.95]
const DOWN: Array[float] = [0.66, 0.6, 0.47, 0.33, 0.27]
const LIFTS: Array[float] = [0.07, 0.1, 0.14, 0.24, 0.36]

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
var _from_share: Array[float] = [0.0, 0.0]
var _step: Array[float] = [-1.0, -1.0]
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
		_fresh = false
		_moving = false
		for i in 2:
			balls[i] = homes[i]
			yaws[i] = yaw + deg_to_rad(TURNED[i])
			planted[i] = true
			_step[i] = -1.0
			lifts[i] = 0.0
			pitches[i] = 0.0
	var moving := speed > (0.25 if _moving else 0.4)
	going = move_toward(going, clampf(speed / 1.5, 0.0, 1.0) if moving else 0.0, delta * 5.0)
	if moving:
		_stride(delta, at, velocity, facing, yaw)
	else:
		_stand(delta, homes, yaw)
	_moving = moving


func _stride(delta: float, at: Vector3, velocity: Vector3, facing: Basis, yaw: float) -> void:
	var speed := velocity.length()
	# Steps are shorter going sideways or backwards than going ahead.
	var along := (velocity / speed).dot(facing * Vector3.FORWARD)
	var length := pace(speed, STEPS) * lerpf(0.72, 1.0, clampf(along, 0.0, 1.0))
	var down := pace(speed, DOWN)
	var cycle := length * 2.0
	if not _moving:
		# Whichever foot trails moves first.
		var way := velocity / speed
		var first := 0 if (balls[0] - at).dot(way) < (balls[1] - at).dot(way) else 1
		phase = fposmod(down - 0.5 * first, 1.0)
		_step = [-1.0, -1.0]
	phase = fposmod(phase + speed * delta / cycle, 1.0)
	for i in 2:
		var own := fposmod(phase + 0.5 * i, 1.0)
		var hips_side := 0.11 if i == 0 else -0.11
		var forward := velocity / speed
		if own >= down:
			if planted[i]:
				_lift(i, (own - down) / (1.0 - down))
			var share := (own - down) / (1.0 - down)
			var left := (1.0 - share) * (1.0 - down) * cycle / speed
			var target := at + velocity * left + forward * (down * cycle * 0.46) + facing * Vector3(hips_side, BALL_HEIGHT, -0.03)
			var t := clampf((share - _from_share[i]) / maxf(1.0 - _from_share[i], 0.05), 0.0, 1.0)
			balls[i] = _from[i].lerp(target, t * t * (3.0 - 2.0 * t) * 0.6 + t * 0.4)
			yaws[i] = lerp_angle(_from_yaw[i], yaw + deg_to_rad(TURNED[i]) * 0.25, t)
			lifts[i] = pace(speed, LIFTS) * sin(PI * pow(t, 0.75))
			# Toes drop behind, then come up to meet the ground.
			pitches[i] = lerpf(-48.0, 12.0 if speed < 3.0 else 2.0, smoothstep(0.0, 0.85, t)) * going
		else:
			if not planted[i]:
				planted[i] = true
				balls[i].y = at.y + BALL_HEIGHT
			lifts[i] = 0.0
			# The heel peels up before the foot leaves.
			pitches[i] = -38.0 * smoothstep(0.55, 1.0, own / down) * going + (8.0 if speed < 3.0 else 0.0) * (1.0 - smoothstep(0.0, 0.2, own / down))


func _stand(delta: float, homes: Array[Vector3], yaw: float) -> void:
	for i in 2:
		var home_yaw := yaw + deg_to_rad(TURNED[i])
		if _moving and not planted[i]:
			_from[i] = balls[i] + Vector3.UP * lifts[i]
			_from_yaw[i] = yaws[i]
			_step[i] = 0.0
		if _step[i] < 0.0 and _step[1 - i] < 0.0:
			var off := Vector2(balls[i].x - homes[i].x, balls[i].z - homes[i].z).length()
			var turned := absf(angle_difference(yaws[i], home_yaw))
			if off > 0.2 or turned > 0.75 or absf(balls[i].y - homes[i].y) > 0.12:
				_from[i] = balls[i]
				_from_yaw[i] = yaws[i]
				_step[i] = 0.0
				planted[i] = false
		if _step[i] >= 0.0:
			_step[i] = minf(_step[i] + delta / 0.24, 1.0)
			var t := smoothstep(0.0, 1.0, _step[i])
			balls[i] = _from[i].lerp(homes[i], t)
			yaws[i] = lerp_angle(_from_yaw[i], home_yaw, t)
			lifts[i] = 0.07 * sin(PI * _step[i])
			pitches[i] = -18.0 * sin(PI * _step[i])
			if _step[i] >= 1.0:
				_step[i] = -1.0
				planted[i] = true
		else:
			planted[i] = true
			lifts[i] = 0.0
			pitches[i] = move_toward(pitches[i], 0.0, delta * 180.0)


func _lift(i: int, share: float) -> void:
	planted[i] = false
	_from[i] = balls[i]
	_from_yaw[i] = yaws[i]
	_from_share[i] = share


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
