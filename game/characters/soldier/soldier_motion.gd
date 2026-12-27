class_name SoldierMotion
extends RefCounted
## Legs, hips and chest: standing and breathing, walking and running any way, sprinting, crouching, lying
## and crawling, getting down and up, jumping, landing, climbing and the dive. It eases towards what the
## state says, so starts, stops and turns have weight.

## Turned from the hips so the left shoulder leads, as when a long gun is shouldered.
const BLADE := -22.0
## How far the chest tips back and forward with the look, and the head beyond the chest.
const MOST_ARCH := 0.42
const MOST_BOW := 0.5
const MOST_NECK := 0.6
const STAND_HIPS := 0.935
const CROUCH_HIPS := 0.6
## The most a leg reaches, hip joint to ankle, and the hip joint's drop from the hips bone.
const LEG := 0.838
const HIP_DROP := 0.035
## The most the hips give to reach a planted foot.
const MOST_SINK := 0.075

var gait := SoldierGait.new()
## Weights of the special movements, 0 to 1.
var sprint := 0.0
var air := 0.0
var dive := 0.0
var mantle := 0.0
var land := 0.0
var slide := 0.0

var _clock := 0.0
var _hips_yaw := 0.0
var _turning := false
var _fresh := true
var _velocity := Vector3.ZERO
var _lean := Vector2.ZERO
var _air_time := 0.0
var _fall := 0.0
var _crawl := 0.0


func reset() -> void:
	_fresh = true
	gait.reset()
	sprint = 0.0
	air = 0.0
	dive = 0.0
	mantle = 0.0
	land = 0.0
	slide = 0.0
	_lean = Vector2.ZERO


## Fill the pose's legs and trunk. blade is how far the gun in hand turns the chest, 0 to 1.
func update(state: BodyState, delta: float, pose: SoldierPose, blade: float) -> void:
	_clock += delta
	var yaw := deg_to_rad(state.yaw)
	var flat := Vector3(state.velocity.x, 0.0, state.velocity.z)
	if _fresh:
		_fresh = false
		_hips_yaw = yaw
		_velocity = flat
	var change := (flat - _velocity) / maxf(delta, 0.001)
	_velocity = flat
	var heading := Basis(Vector3.UP, -yaw)
	var local := heading * flat
	var push := heading * change
	_lean = _lean.lerp(Vector2(push.x, -push.z).limit_length(14.0) * 0.011, minf(delta * 7.0, 1.0))

	sprint = move_toward(sprint, 1.0 if state.sprinting and flat.length() > 5.0 else 0.0, delta * 4.5)
	dive = move_toward(dive, 1.0 if state.diving else 0.0, delta * 6.0)
	mantle = move_toward(mantle, 1.0 if state.mantling else 0.0, delta * 8.0)
	slide = move_toward(slide, 1.0 if state.sliding else 0.0, delta * (7.0 if state.sliding else 4.5))
	var airborne := not state.on_ground and not state.diving and not state.mantling
	_air_time = _air_time + delta if airborne else 0.0
	if airborne:
		_fall = -state.velocity.y
	elif _fall > 2.0:
		land = clampf(_fall / 9.0, 0.3, 1.0)
		_fall = 0.0
		gait.reset()
	air = move_toward(air, 1.0 if _air_time > 0.08 else 0.0, delta * 7.0)
	land = move_toward(land, 0.0, delta * 2.6)

	_turn_hips(delta, yaw, local, state.level)
	var crouch := clampf(state.level, 0.0, 1.0)
	var lying := clampf(state.level - 1.0, 0.0, 1.0)
	_crawl += delta * flat.length() * lying / 0.7

	_upright(state, pose, local, yaw, crouch, blade, delta, flat)
	if slide > 0.0:
		pose.blend_legs(SoldierSlide.pose(local, deg_to_rad(state.pitch)), smoothstep(0.0, 1.0, slide))
	if air > 0.0 or mantle > 0.0 or dive > 0.0:
		_aloft(state, pose)
	if lying > 0.0:
		pose.blend_legs(_prone(state, flat.length()), smoothstep(0.0, 1.0, lying))


func _turn_hips(delta: float, yaw: float, local: Vector3, level: float) -> void:
	var want := yaw
	var speed := local.length()
	if speed > 0.5 and level < 1.5:
		# Turn the legs towards the way of travel; backwards, away from it.
		var way := atan2(-local.x, -local.z)
		if absf(way) > deg_to_rad(105.0):
			way = angle_difference(PI, way)
		want = yaw + clampf(way * 0.75, -deg_to_rad(52.0), deg_to_rad(52.0))
		_turning = false
	else:
		var off := absf(angle_difference(_hips_yaw, yaw))
		if off > deg_to_rad(48.0):
			_turning = true
		elif off < deg_to_rad(3.0):
			_turning = false
		if not _turning:
			want = _hips_yaw
		if level > 1.5:
			want = yaw
	# A flick right round is a hop: the hips go with it and both feet swing after them.
	if speed <= 0.5 and absf(angle_difference(_hips_yaw, yaw)) > deg_to_rad(120.0):
		_hips_yaw = yaw
	_hips_yaw = rotate_toward(_hips_yaw, want, delta * (9.0 if speed > 0.5 else 4.5))
	var limit := deg_to_rad(70.0)
	_hips_yaw = yaw + clampf(angle_difference(yaw, _hips_yaw), -limit, limit)


func _upright(state: BodyState, pose: SoldierPose, local: Vector3, yaw: float, crouch: float, blade: float,
		delta: float, flat: Vector3) -> void:
	var speed := flat.length()
	# A moment off the ground, as on a kerb, is not a jump.
	if (state.on_ground or _air_time < 0.12) and state.level < 1.5 and not state.diving and not state.sliding:
		gait.update(delta, state.at, flat, _hips_yaw, crouch)
	else:
		# Lying or in the air, the feet wait under the body, ready for when it stands on them again.
		gait.reset()
		gait.update(delta, state.at, Vector3.ZERO, _hips_yaw, crouch)
	var to_body := Transform3D(Basis(Vector3.UP, yaw), state.at).affine_inverse()
	gait.write(pose, to_body, yaw)

	var going := gait.going
	var run := smoothstep(2.6, 4.8, speed) * going
	var cycle := gait.phase * TAU
	var breath := sin(_clock * 1.7)
	var shift := sin(_clock * 0.41) * (1.0 - going)
	var hips := lerpf(STAND_HIPS, CROUCH_HIPS, crouch)
	# Running rises in flight and sinks on each footfall; walking is the other way up.
	var bob := lerpf(0.022, -0.034, run) * cos(cycle * 2.0 - gait.pace(speed, SoldierGait.DOWN) * TAU) * going
	hips += bob - land * 0.2 - run * 0.02 - sprint * 0.025 - 0.012 * going + breath * 0.003
	var sway := sin(cycle) * 0.022 * going + shift * 0.022

	var hip_rel := angle_difference(yaw, _hips_yaw)
	var lean := deg_to_rad(5.0 + 4.0 * going + 4.0 * run + 13.0 * sprint + 12.0 * crouch + 18.0 * land) + _lean.y
	var roll := -_lean.x - sin(cycle) * 0.03 * going
	var twist := sin(cycle) * deg_to_rad(9.0) * run
	var turned := deg_to_rad(BLADE) * blade * (1.0 - sprint) * (1.0 - 0.3 * going)
	var pitch := deg_to_rad(state.pitch)
	# The back bends only so far; the neck, shoulders and arms take the rest of the look up or down.
	var bend := clampf(pitch * 0.45, -MOST_BOW, MOST_ARCH)

	pose.hips = Basis(Vector3.UP, hip_rel + turned * 0.55 + twist) * Basis(Vector3.RIGHT, -lean * 0.45) * Basis(Vector3.BACK, roll * 0.5 - shift * 0.035)
	pose.chest = Basis(Vector3.UP, turned - twist * 0.55) * Basis(Vector3.RIGHT, bend - lean - breath * 0.012) * Basis(Vector3.BACK, roll)
	pose.head = Basis(Vector3.RIGHT, clampf(pitch * 0.9, bend - MOST_NECK, bend + MOST_NECK) - deg_to_rad(3.0))

	# Hips sit back over bent knees, and never higher than the legs can reach.
	pose.hips_at = Vector3(sway, hips, 0.02 + crouch * 0.09 + land * 0.05 - sprint * 0.05)
	# A far foot may draw the hips down only so much; past that the foot gives, not the body.
	var lowest := pose.hips_at.y - MOST_SINK
	for i in 2:
		var joint := pose.hips_at + pose.hips * Vector3(0.095 if i == 0 else -0.095, -HIP_DROP, 0.0)
		var foot := pose.feet[i]
		var off := Vector2(foot.x - joint.x, foot.z - joint.z).length()
		var high := foot.y + sqrt(maxf(LEG * LEG - off * off, 0.09)) + HIP_DROP
		pose.hips_at.y = maxf(minf(pose.hips_at.y, high), lowest)


## Feet off the ground: jumping, climbing and diving.
func _aloft(state: BodyState, pose: SoldierPose) -> void:
	var up := SoldierPose.new()
	up.hips_at = pose.hips_at
	up.hips = pose.hips
	up.chest = pose.chest
	up.head = pose.head
	var rise := clampf(state.velocity.y / 6.0, -1.0, 1.0)
	up.hips_at.y = 0.93
	up.feet = [Vector3(0.14, 0.3 + 0.08 * rise, 0.16), Vector3(-0.13, 0.36 - 0.12 * rise, -0.2)]
	if rise < 0.0:
		# Legs reach for the ground on the way down.
		up.feet[0].y += rise * 0.14
		up.feet[1].y += rise * 0.16
	up.foot_turns = [Basis(Vector3.RIGHT, -0.5), Basis(Vector3.RIGHT, -0.15)]
	pose.blend_legs(up, air)

	if mantle > 0.0:
		var climb := SoldierPose.new()
		climb.hips_at = Vector3(0.0, 0.86, 0.04)
		climb.hips = Basis(Vector3.RIGHT, -0.35)
		climb.chest = Basis(Vector3.RIGHT, -0.75)
		climb.head = Basis(Vector3.RIGHT, -0.1)
		climb.feet = [Vector3(0.16, 0.62, -0.3), Vector3(-0.12, 0.2, 0.12)]
		climb.foot_turns = [Basis(Vector3.RIGHT, 0.1), Basis(Vector3.RIGHT, -0.8)]
		climb.knees = [Vector3(0.3, 0.4, -1.0), Vector3(-0.1, 0.0, -1.0)]
		pose.blend_legs(climb, mantle)

	if dive > 0.0:
		var fly := SoldierPose.new()
		fly.hips_at = Vector3(0.0, 0.66, 0.16)
		fly.hips = Basis(Vector3.RIGHT, -1.15)
		fly.chest = Basis(Vector3.RIGHT, -1.0)
		fly.head = Basis(Vector3.RIGHT, -0.12)
		fly.feet = [Vector3(0.2, 0.62, 0.86), Vector3(-0.17, 0.42, 0.92)]
		fly.foot_turns = [Basis(Vector3.RIGHT, -1.6), Basis(Vector3.RIGHT, -1.4)]
		fly.knees = [Vector3(0.2, -1.0, -0.2), Vector3(-0.2, -1.0, -0.2)]
		pose.blend_legs(fly, smoothstep(0.0, 1.0, dive))


## Flat on the front, propped on the elbows; crawling draws one knee up and then the other.
func _prone(state: BodyState, speed: float) -> SoldierPose:
	var out := SoldierPose.new()
	var wave := sin(_crawl * TAU * 0.9)
	var crawling := clampf(speed / 0.5, 0.0, 1.0)
	wave *= crawling
	var pitch := deg_to_rad(state.pitch)
	out.hips_at = Vector3(wave * 0.04, 0.165 + absf(wave) * 0.025, 0.2)
	out.hips = Basis(Vector3.UP, wave * 0.16) * Basis(Vector3.RIGHT, deg_to_rad(-91.0)) * Basis(Vector3.UP, wave * 0.14)
	out.chest = Basis(Vector3.UP, -wave * 0.12) * Basis(Vector3.RIGHT, deg_to_rad(-73.0) + clampf(pitch, -0.1, 0.5) * 0.7)
	out.head = Basis(Vector3.RIGHT, pitch * 0.9 - 0.06)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var drawn := maxf(wave * side, 0.0)
		out.feet[i] = Vector3(side * (0.19 + drawn * 0.14), 0.085, 1.02 - drawn * 0.36)
		out.foot_turns[i] = Basis(Vector3.UP, -side * (1.1 + drawn * 0.3)) * Basis(Vector3.RIGHT, -1.45)
		out.knees[i] = Vector3(side * (0.35 + drawn * 2.0), -1.0, 0.0)
		out.toes[i] = 0.0
	return out
