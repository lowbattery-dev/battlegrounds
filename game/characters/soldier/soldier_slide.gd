class_name SoldierSlide
extends RefCounted
## The slide as others see it: down on one hip and leaning back, the right leg stretched out ahead, the
## left one bent under the body, the gun held ready. The legs point where the body is going.

## The legs turn at most this far from where the soldier looks.
const MOST_TURN := deg_to_rad(50.0)


## local is the velocity in the body's own space; pitch is where they look, in radians.
static func pose(local: Vector3, pitch: float) -> SoldierPose:
	var out := SoldierPose.new()
	var turn := 0.0
	if local.length() > 0.5:
		turn = clampf(atan2(-local.x, -local.z), -MOST_TURN, MOST_TURN)
	var way := Basis(Vector3.UP, turn)
	out.hips_at = way * Vector3(-0.03, 0.34, 0.14)
	out.hips = way * Basis(Vector3.BACK, 0.16) * Basis(Vector3.RIGHT, 0.55)
	# The chest stays up and ready, turned back towards what they look at.
	out.chest = Basis(Vector3.UP, turn * 0.4) * Basis(Vector3.RIGHT, 0.16 + clampf(pitch * 0.45, -0.4, 0.4))
	out.head = Basis(Vector3.RIGHT, clampf(pitch * 0.9, -0.6, 0.6) - 0.06)
	out.feet = [way * Vector3(0.1, 0.115, -0.74), way * Vector3(-0.04, 0.09, -0.36)]
	out.foot_turns = [way * Basis(Vector3.RIGHT, 0.55), way * Basis(Vector3.UP, 1.1) * Basis(Vector3.RIGHT, -0.15)]
	out.knees = [way * Vector3(0.15, 1.0, -0.5), way * Vector3(-1.0, -0.2, -0.45)]
	return out
