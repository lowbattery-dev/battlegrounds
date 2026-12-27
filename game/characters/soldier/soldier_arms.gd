class_name SoldierArms
extends RefCounted
## The upper body at work: where the gun is, from the hip to the eye behind the sights, both hands on it,
## the kick of a shot, reloading, working a pump or bolt, changing guns, the knife, grenades and flinching.

const KNIFE_SECONDS := 0.7
const THROW_SECONDS := 0.55

var hold: SoldierHold
## The gun in the body's space, and what on it moves.
var gun := Transform3D.IDENTITY
var gun_shown := true
var magazine_shift := Vector3.ZERO
var magazine_shown := true
var slide := 0.0
var bolt := 0.0
var knife_shown := false
var grenade_shown := false
## 0 to 1, for the chest's blading.
var blade := 1.0

var _lowered := 0.0
var _kick := 0.0
var _flinch := Vector3.ZERO
var _flinch_speed := Vector3.ZERO
var _stab := -1.0
var _throw := -1.0
var _cook := 0.0
var _worked := -1.0
var _counts: Array[int] = [-1, 0, 0, 0]
var _sprint := 0.0
var _aim := 0.0


func take(id: StringName) -> void:
	hold = SoldierHold.of(id)
	blade = {SoldierHold.Stance.PISTOL: 0.2, SoldierHold.Stance.BLADE: 0.3, SoldierHold.Stance.SHOULDER: 1.2}.get(hold.stance, 1.0)
	_worked = -1.0


func reset() -> void:
	_counts = [-1, 0, 0, 0]
	_lowered = 0.0
	_kick = 0.0
	_flinch = Vector3.ZERO
	_flinch_speed = Vector3.ZERO
	_stab = -1.0
	_throw = -1.0
	_cook = 0.0


## Notice what has just happened and bend the trunk for it, before the trunk is solved.
func before_trunk(state: BodyState, delta: float, pose: SoldierPose) -> void:
	if _counts[0] < 0:
		_counts = [state.shots, state.stabs, state.throws, state.hurts]
	if state.shots > _counts[0]:
		_kick = 1.0
		_worked = 0.0
	if state.stabs > _counts[1]:
		_stab = 0.0
	if state.throws > _counts[2]:
		_throw = 0.0
	if state.hurts > _counts[3]:
		_hurt(state)
	_counts = [state.shots, state.stabs, state.throws, state.hurts]
	_kick *= exp(-delta * 16.0)
	# In short steps: after a long gap one big step throws the spring off to infinity.
	var left := minf(delta, 0.25)
	while left > 0.0:
		var step := minf(left, 1.0 / 60.0)
		_flinch_speed += (-_flinch * 190.0 - _flinch_speed * 17.0) * step
		_flinch += _flinch_speed * step
		left -= step
	_stab = _run(_stab, delta, KNIFE_SECONDS)
	_throw = _run(_throw, delta, THROW_SECONDS)
	_worked = _run(_worked, delta, 1.2)
	_cook = move_toward(_cook, 1.0 if state.cooking else 0.0, delta * 6.0)
	var low := state.gun_state == Weapon.State.LOWERING or state.gun_state == Weapon.State.STOWED
	_lowered = move_toward(_lowered, 1.0 if low else 0.0, delta * 4.5)
	_aim = state.aim

	var long := 0.0 if hold.stance == SoldierHold.Stance.PISTOL or hold.stance == SoldierHold.Stance.BLADE else 1.0
	# The cheek goes down to the stock.
	pose.head = pose.head * Basis(Vector3.BACK, -0.24 * state.aim * long) * Basis(Vector3.RIGHT, (-0.07 - 0.14 * long) * state.aim)
	var bend := Basis.from_euler(Vector3(_flinch.x, _flinch.y, _flinch.z))
	# Reeling: the trunk will not stay upright.
	var sway := Time.get_ticks_msec() * 0.001
	bend = bend * Basis.from_euler(Vector3(-0.3, sin(sway * 1.3) * 0.25, sin(sway * 2.1) * 0.2) * maxf(state.daze, state.blind * 0.6) * 1.5)
	pose.chest = bend * pose.chest * Basis(Vector3.RIGHT, 0.035 * _kick)
	pose.head = SoldierPose.mix(Basis.IDENTITY, bend, 1.3) * pose.head
	if _throw >= 0.0:
		var swing := _track(_throw / THROW_SECONDS, [0.0, 0.3, 0.55, 1.0], [-0.3, -0.45, 0.45, 0.0])
		pose.chest = Basis(Vector3.UP, swing) * pose.chest


func _hurt(state: BodyState) -> void:
	var way := Basis(Vector3.UP, -deg_to_rad(state.yaw)) * state.hit_way
	way.y = 0.0
	way = way.normalized() if way.length_squared() > 0.01 else Vector3.BACK
	var force := clampf(state.hit_force, 0.4, 2.0)
	var share: float = {&"head": 10.0, &"chest": 8.0, &"stomach": 7.0}.get(state.hit_zone, 4.5)
	var push := Vector3.UP.cross(way) * share * force
	if state.hit_zone == &"stomach":
		push.x = -absf(share) * force
	if state.hit_zone == &"limb":
		push.y = randf_range(-2.5, 2.5) * force
	_flinch_speed += push


func _run(time: float, delta: float, length: float) -> float:
	if time < 0.0:
		return -1.0
	time += delta
	return time if time < length else -1.0


## Place the gun and both hands, now that the trunk has been solved.
func after_trunk(state: BodyState, delta: float, pose: SoldierPose, rig: SoldierRig, motion: SoldierMotion) -> void:
	var lying := smoothstep(0.0, 1.0, clampf(state.level - 1.0, 0.0, 1.0))
	_sprint = motion.sprint * (1.0 - lying)
	var pitch := deg_to_rad(state.pitch)
	var view := Basis(Vector3.RIGHT, pitch)
	var chest := pose.chest
	var shoulder := rig.shoulder(0)
	gun_shown = hold.data != null
	magazine_shift = Vector3.ZERO
	magazine_shown = true
	slide = 0.0
	bolt = 0.0
	knife_shown = false
	grenade_shown = false

	gun = _ready_place(pitch, rig)
	var aim := smoothstep(0.0, 1.0, _aim)
	var aimed := _aimed_place(pitch, rig) if aim > 0.0 else gun
	gun = _between(gun, aimed, aim)
	if lying > 0.0:
		var flat := Transform3D(view, rig.eye() + view * Vector3(0.07, -0.19, -0.27))
		gun = _between(gun, flat if aim < 0.5 else aimed, lying)
		gun.origin.y = maxf(gun.origin.y, 0.14)
	if motion.dive > 0.0:
		gun = _between(gun, Transform3D(view, shoulder + Vector3(-0.14, 0.02, -0.42)), motion.dive)
	if _sprint > 0.0:
		gun = _between(gun, _sprint_place(rig, chest, motion), _sprint)
	if motion.mantle > 0.0:
		var up := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.3), shoulder + chest * Vector3(0.0, -0.3, -0.2))
		gun = _between(gun, up, motion.mantle)
	# The kick runs back along the barrel.
	gun = gun * Transform3D(Basis(Vector3.RIGHT, 0.07 * _kick), Vector3(0.0, 0.004, 0.035) * _kick)
	if _lowered > 0.0:
		var down := smoothstep(0.0, 1.0, _lowered)
		gun.origin += chest * Vector3(0.0, -0.28, 0.08) * down
		gun.basis = gun.basis * Basis(Vector3.RIGHT, -0.9 * down)

	var reloading := state.gun_state == Weapon.State.RELOADING and hold.data != null
	var r := clampf(state.reload, 0.0, 1.0)
	if reloading:
		var tilt := smoothstep(0.0, 0.14, r) * smoothstep(1.0, 0.86, r)
		gun = gun * Transform3D(Basis(Vector3.BACK, 0.42 * tilt) * Basis(Vector3.RIGHT, 0.2 * tilt), Vector3(0.0, 0.03, 0.05) * tilt)

	pose.hands[0] = gun * hold.right
	pose.hands[1] = gun * hold.left
	pose.open_hands = [0.0, 0.0]
	var rifle := hold.stance != SoldierHold.Stance.PISTOL
	# Elbows down and a little out, and round with the gun when it points up or down.
	var follow := chest * Basis(Vector3.RIGHT, pitch * 0.5)
	pose.elbows[0] = follow * Vector3(0.6, -0.75, 0.25).lerp(Vector3(0.65, -0.75, 0.1), aim if rifle else 0.0)
	pose.elbows[1] = follow * Vector3(-0.55, -0.85, -0.05)
	if lying > 0.0:
		pose.elbows[0] = pose.elbows[0].lerp(Vector3(0.75, -1.0, 0.1), lying)
		pose.elbows[1] = pose.elbows[1].lerp(Vector3(-0.7, -1.0, 0.1), lying)

	if reloading:
		_reload(r, pose, rig, chest)
	elif _worked >= 0.0 and hold.data:
		_work_action(pose)
	if hold.one_handed:
		_hang(pose, 1, rig, chest, motion, 1.0)
	elif _sprint > 0.0 and hold.stance == SoldierHold.Stance.PISTOL:
		_hang(pose, 1, rig, chest, motion, _sprint)
	if motion.mantle > 0.0:
		pose.blend_hand(1, Transform3D(Basis.from_euler(Vector3(0.1, -0.3, 0.0)), Vector3(-0.22, 1.28, -0.5)), motion.mantle)
	if motion.air > 0.0 and hold.stance == SoldierHold.Stance.PISTOL:
		_hang(pose, 1, rig, chest, motion, motion.air * (1.0 - _aim))
	if _stab >= 0.0:
		_knife(pose, rig, chest)
	if _cook > 0.0 or _throw >= 0.0:
		_grenade(pose, rig, chest)
	# Blinded: both hands to the face.
	if state.blind > 0.05:
		for side in 2:
			var face := Transform3D(Basis.from_euler(Vector3(1.1, 0.5 - float(side), 0.0)), rig.eye() + Vector3(0.09 - 0.18 * side, -0.06, -0.14))
			pose.blend_hand(side, face, smoothstep(0.0, 0.6, state.blind))


func _between(a: Transform3D, b: Transform3D, t: float) -> Transform3D:
	if t <= 0.0:
		return a
	return Transform3D(SoldierPose.mix(a.basis, b.basis, t), a.origin.lerp(b.origin, t))


## From the hip: the stock under the arm, the muzzle a touch low and inward. It swings about the armpit.
func _ready_place(pitch: float, rig: SoldierRig) -> Transform3D:
	var at := Vector3(-0.075, -0.17, -0.27)
	var turn := Basis(Vector3.UP, 0.07) * Basis(Vector3.RIGHT, -0.09) * Basis(Vector3.BACK, 0.06)
	match hold.stance:
		SoldierHold.Stance.SMG:
			at = Vector3(-0.09, -0.19, -0.27)
		SoldierHold.Stance.MACHINE_GUN:
			at = Vector3(-0.05, -0.31, -0.2)
		SoldierHold.Stance.PISTOL:
			at = Vector3(-0.15, -0.17, -0.37)
			turn = Basis(Vector3.RIGHT, -0.22)
		SoldierHold.Stance.BLADE:
			at = Vector3(-0.02, -0.28, -0.34)
		SoldierHold.Stance.SHOULDER:
			at = Vector3(-0.01, 0.085, -0.2)
			turn = Basis.IDENTITY
	var shoulder := rig.shoulder(0)
	return _swing(Transform3D(turn, shoulder + at), shoulder + Vector3(-0.06, -0.08, -0.1), pitch)


## The stock in the pocket of the right shoulder, sights up by the cheek; a pistol out at arm's length.
func _aimed_place(pitch: float, rig: SoldierRig) -> Transform3D:
	var shoulder := rig.shoulder(0)
	match hold.stance:
		SoldierHold.Stance.PISTOL, SoldierHold.Stance.BLADE:
			var middle := (shoulder + rig.shoulder(1)) * 0.5
			var sights := Vector3(0.0, hold.model.sight_height, hold.model.rear_sight_z)
			return _swing(Transform3D(Basis.IDENTITY, middle + Vector3(0.035, 0.19, -0.5) - sights), middle, pitch)
		SoldierHold.Stance.SHOULDER:
			return _swing(Transform3D(Basis.IDENTITY, shoulder + Vector3(-0.015, 0.095, -0.22)), shoulder, pitch)
	var pocket := shoulder + Vector3(-0.07, 0.055, -0.145)
	var stock := Vector3(0.0, hold.model.sight_height - 0.085, hold.butt)
	return _swing(Transform3D(Basis.IDENTITY, pocket - stock), pocket, pitch)


## Turn a gun held level up or down about the shoulder. Looking down, it moves out to clear the vest.
func _swing(level: Transform3D, pivot: Vector3, pitch: float) -> Transform3D:
	var view := Basis(Vector3.RIGHT, pitch)
	var clear := Vector3(0.0, 0.0, -0.13) * maxf(-sin(pitch), 0.0)
	return Transform3D(view * level.basis, pivot + view * (level.origin - pivot) + clear)


## Running flat out, long guns go across the chest and short ones pump with the arm.
func _sprint_place(rig: SoldierRig, chest: Basis, motion: SoldierMotion) -> Transform3D:
	var beat := sin(motion.gait.phase * TAU)
	var shoulder := rig.shoulder(0)
	if hold.stance == SoldierHold.Stance.PISTOL or hold.stance == SoldierHold.Stance.BLADE:
		var swing := Basis(Vector3.RIGHT, -0.5 + beat * 0.6)
		return Transform3D(chest * swing, shoulder + chest * Vector3(0.06, -0.34 - 0.04 * beat, -0.16 + 0.16 * beat))
	var turn := Basis(Vector3.UP, 1.05) * Basis(Vector3.RIGHT, 0.55)
	var bob := Vector3(0.015 * beat, 0.02 * cos(motion.gait.phase * TAU * 2.0), 0.0)
	return Transform3D(chest * turn, shoulder + chest * (Vector3(-0.13, -0.24, -0.31) + bob))


## A free hand hangs by the side and swings with the stride.
func _hang(pose: SoldierPose, side: int, rig: SoldierRig, chest: Basis, motion: SoldierMotion, share: float) -> void:
	var sign := 1.0 if side == 0 else -1.0
	var beat := sin(motion.gait.phase * TAU) * motion.gait.going * -sign
	var at := rig.shoulder(side) + chest * Vector3(sign * 0.09, -0.46 + absf(beat) * 0.12 * _sprint, -0.06 - beat * (0.14 + 0.2 * _sprint))
	var turn := chest * Basis(Vector3.RIGHT, -1.35 + beat * 0.7 + 0.8 * _sprint) * Basis(Vector3.BACK, sign * 1.45)
	pose.blend_hand(side, Transform3D(turn, at), share)
	pose.open_hands[side] = lerpf(pose.open_hands[side], 22.0, share)
	pose.elbows[side] = pose.elbows[side].lerp(chest * Vector3(sign * 0.4, 0.0, 1.0), share)


## The value of a track of keys at time t.
func _track(t: float, times: Array, values: Array) -> float:
	for i in range(1, times.size()):
		if t <= times[i]:
			return lerpf(values[i - 1], values[i], smoothstep(times[i - 1], times[i], t))
	return values[values.size() - 1]


func _path(t: float, times: Array, points: Array) -> Vector3:
	for i in range(1, times.size()):
		if t <= times[i]:
			return (points[i - 1] as Vector3).lerp(points[i], smoothstep(times[i - 1], times[i], t))
	return points[points.size() - 1]


func _reload(r: float, pose: SoldierPose, rig: SoldierRig, chest: Basis) -> void:
	var model := hold.model
	var held := hold.left
	var well := gun * model.load_point
	var out := gun.basis * model.load_way.normalized()
	var drop := out * 0.11
	# A fresh magazine or round comes from the belt.
	var pouch := rig.places[rig.id("pelvis")] + chest * Vector3(-0.16, 0.07, -0.19)
	# The wrist sits this far from whatever the fingers take.
	var reach := gun.basis * Vector3(-0.065, -0.035, 0.035)
	var turn := gun.basis * SoldierHold.GUARD_TURN
	var on_gun := gun * held.origin
	var at: Vector3
	var share := 1.0
	match model.feed:
		GunModel.Feed.BOX, GunModel.Feed.GRIP, GunModel.Feed.BELT:
			var charges := model.chamber != GunModel.Chamber.NONE and model.chamber != GunModel.Chamber.CATCH
			var knob := gun * (model.handle + Vector3(-0.03, 0.01, 0.04))
			var pulled := knob + gun.basis * model.handle_pull
			var last: Vector3 = knob if charges else well + reach
			var end: Vector3 = pulled if charges else well + reach
			at = _path(r, [0.0, 0.14, 0.27, 0.44, 0.5, 0.66, 0.74, 0.82, 0.9, 1.0],
					[on_gun, well + reach, well + reach + drop, pouch, pouch, well + reach + drop, well + reach, last, end, on_gun])
			share = smoothstep(0.0, 0.1, r) * smoothstep(1.0, 0.9, r)
			# The old magazine leaves with the hand; a new one comes back with it.
			if r > 0.14 and r < 0.74:
				magazine_shift = gun.basis.inverse() * (at - reach - well)
				magazine_shown = r < 0.44 or r > 0.5
			if charges and r > 0.82 and r < 0.92:
				bolt = smoothstep(0.82, 0.9, r)
		GunModel.Feed.SWAP:
			var dip := smoothstep(0.0, 0.3, r) * smoothstep(1.0, 0.7, r)
			gun.origin += chest * Vector3(0.0, -0.35, 0.1) * dip
			pose.hands[0] = gun * hold.right
			pose.hands[1] = gun * hold.left
			return
		_:
			var mouth := well if model.feed != GunModel.Feed.MUZZLE else gun * (model.muzzle + Vector3(0.0, -0.04, -0.06))
			at = _path(r, [0.0, 0.35, 0.72, 0.88, 1.0], [mouth + reach, pouch, mouth + reach + drop * 0.5, mouth + reach, mouth + reach])
	pose.blend_hand(1, Transform3D(turn, at), share)


## Pumps and bolts are worked by hand between shots.
func _work_action(pose: SoldierPose) -> void:
	var model := hold.model
	if hold.data.action == WeaponData.Action.PUMP:
		var s := _track(_worked, [0.1, 0.27, 0.34, 0.5], [0.0, 1.0, 1.0, 0.0])
		slide = s * model.pump_travel
		pose.hands[1].origin += gun.basis * Vector3(0.0, 0.0, slide)
	elif hold.data.action == WeaponData.Action.BOLT:
		var on := smoothstep(0.12, 0.3, _worked) * smoothstep(0.95, 0.72, _worked)
		bolt = _track(_worked, [0.3, 0.48, 0.56, 0.7], [0.0, 1.0, 1.0, 0.0])
		var knob := gun * (model.handle + Vector3(0.05, 0.0, 0.07) + model.handle_pull * bolt)
		pose.blend_hand(0, Transform3D(gun.basis * Basis(Vector3.BACK, -0.9) * SoldierHold.GRIP_TURN, knob), on)


func _knife(pose: SoldierPose, rig: SoldierRig, chest: Basis) -> void:
	var t := _stab / KNIFE_SECONDS
	var on := smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.75, t)
	var base := rig.shoulder(1)
	var at := base + chest * _path(t, [0.0, 0.12, 0.22, 0.45, 1.0],
			[Vector3(0.0, -0.2, -0.2), Vector3(-0.04, 0.04, -0.12), Vector3(0.24, -0.08, -0.56), Vector3(0.34, -0.3, -0.36), Vector3(0.1, -0.3, -0.25)])
	var turn := chest * Basis.from_euler(Vector3(0.1, -0.5, -1.4))
	pose.blend_hand(1, Transform3D(turn, at), on)
	pose.elbows[1] = pose.elbows[1].lerp(chest * Vector3(-1.0, -0.3, 0.3), on)
	knife_shown = on > 0.3
	# The gun drops out of the way in the right hand.
	var low := Transform3D(chest * Basis(Vector3.UP, -0.25) * Basis(Vector3.RIGHT, -0.55), rig.shoulder(0) + chest * Vector3(0.0, -0.42, -0.18))
	gun = _between(gun, low, on)
	pose.hands[0] = gun * hold.right


func _grenade(pose: SoldierPose, rig: SoldierRig, chest: Basis) -> void:
	var on := _cook
	if _throw >= 0.0:
		on = smoothstep(1.0, 0.75, _throw / THROW_SECONDS)
	on = smoothstep(0.0, 1.0, on)
	# The left hand carries the gun low while the right throws.
	var low := Transform3D(chest * Basis(Vector3.UP, -0.2) * Basis(Vector3.RIGHT, -0.75), rig.shoulder(1) + chest * Vector3(0.08, -0.46, -0.16))
	gun = _between(gun, low, on)
	pose.blend_hand(1, gun * hold.left, on)
	var base := rig.shoulder(0)
	var at := base + chest * Vector3(-0.06, -0.14, -0.32)
	var turn := chest * Basis.from_euler(Vector3(0.6, 0.2, 0.3))
	if _throw >= 0.0:
		var t := _throw / THROW_SECONDS
		at = base + chest * _path(t, [0.0, 0.28, 0.5, 0.75, 1.0],
				[Vector3(0.14, -0.02, -0.02), Vector3(0.18, 0.2, 0.22), Vector3(0.02, 0.2, -0.52), Vector3(-0.28, -0.3, -0.34), Vector3(-0.05, -0.3, -0.3)])
		turn = chest * Basis(Vector3.RIGHT, _track(t, [0.0, 0.28, 0.5, 0.8], [0.8, 1.9, 0.1, -1.0]))
		pose.open_hands[0] = 35.0 * smoothstep(0.42, 0.55, t)
	else:
		# The left hand comes over to draw the pin, then takes the gun away.
		var pin := smoothstep(0.0, 0.5, _cook) * smoothstep(1.0, 0.6, _cook)
		pose.blend_hand(1, Transform3D(chest * Basis.from_euler(Vector3(0.3, -1.2, -0.4)), at + chest * Vector3(-0.13, 0.0, 0.0)), pin)
	pose.blend_hand(0, Transform3D(turn, at), on)
	pose.elbows[0] = pose.elbows[0].lerp(chest * Vector3(1.0, 0.1, 0.3), on)
	grenade_shown = on > 0.5 and (_throw < 0.0 or _throw < THROW_SECONDS * 0.46)
