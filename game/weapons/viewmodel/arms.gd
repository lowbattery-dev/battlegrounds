extends Node3D
## The player's two arms. The animations say what each hand touches; this finds the finger pose and the wrist
## that go with it. On its own gun a hand uses the fit made for that gun (art/hands/fit.py), finger by finger.

const Hands := preload("res://weapons/viewmodel/hands.gd")
const Rest := preload("res://weapons/viewmodel/rest.gd")
const Action := preload("res://weapons/viewmodel/action.gd")
const S := Hands.Shape

## Seconds in which a hand goes from one kind of hold to another.
const CHANGE := 0.15
## For a left hand: the pose, the middle of the held thing seen from the touched point, and how far the hand is
## turned round it in degrees. The right hand mirrors these.
const HOLDS := {
	S.GRIP: [&"guard", Vector3(0.0, 0.025, 0.0), Vector3(16.0, 40.0, 14.0)],
	S.FOREGRIP: [&"foregrip", Vector3.ZERO, Vector3.ZERO],
	S.PISTOL: [&"support", Vector3(0.0, 0.0, 0.03), Vector3(-10.0, 0.0, 0.0)],
	S.MAG: [&"magazine", Vector3.ZERO, Vector3.ZERO],
	S.HOOK: [&"knob", Vector3.ZERO, Vector3(0.0, -12.0, 0.0)],
	S.PINCH: [&"pinch", Vector3.ZERO, Vector3(0.0, -60.0, 180.0)],
	S.BELOW: [&"grenade", Vector3(0.0, 0.028, 0.0), Vector3(0.0, -40.0, 90.0)],
	S.PUSH: [&"push", Vector3.ZERO, Vector3(0.0, -10.0, 0.0)],
	S.OVERHAND: [&"slide", Vector3(0.0, -0.0145, 0.0), Vector3(0.0, 160.0, 0.0)],
	S.FIST: [&"knife", Vector3.ZERO, Vector3(0.0, 0.0, 200.0)],
}
## Where the elbows like to be: low and close under the gun. A pistol is held out in both hands, the
## forearms rising to it in a narrow V. Changing these means fitting the hands again (art/hands/fit.py).
const RIGHT_ELBOW := Vector3(0.3, -0.42, 0.08)
const RIGHT_ELBOW_AIMED := Vector3(0.24, -0.4, 0.1)
const LEFT_ELBOW := Vector3(-0.2, -0.48, -0.1)
const LEFT_ELBOW_AIMED := Vector3(-0.22, -0.42, -0.18)
const RIGHT_ELBOW_PISTOL := Vector3(0.2, -0.4, -0.02)
const LEFT_ELBOW_PISTOL := Vector3(-0.1, -0.42, -0.02)
## The wrist, in radians: up to EASY the forearm stays where the elbow likes it, beyond that the elbow gives
## way so that the bend never passes LIMIT. GIVE is all the elbow can do; past it the hand turns too.
const EASY := deg_to_rad(14.0)
const LIMIT := deg_to_rad(24.0)
const GIVE := deg_to_rad(75.0)
## A forearm comes up from below: how much it falls for its length. Above FALL it is eased down, never past FLATTEST,
## or a hand working on top of a gun would bring its sleeve across the view like a bar.
const FALL := -0.45
const FLATTEST := -0.25
## The elbow stays this far in front of the eye (z), measured with a forearm of UPPER_REACH metres: a sleeve
## brought to the eye would fill the picture.
const ELBOW_DEPTH := -0.08
const UPPER_REACH := 0.55
## An old-style stock has the right hand on top, right before the eye when aiming. It sinks into the wood then.
const STOCK_LEAN := 45.0
const SINK := Vector3(0.012, -0.042, 0.0)


## The widest screen the sleeves are kept whole on.
const WIDEST := 21.0 / 9.0


## What one arm is doing: how it holds now, how it held before, and how far it is between them.
class Doing:
	var shape: int = -1
	var before: int = -1
	var share: float = 1.0


var _arms: Array[ViewArm] = [ViewArm.new(), ViewArm.new()]
var _doing: Array[Doing] = [Doing.new(), Doing.new()]
## How far the last pose() had to turn each hand from where it was asked to be, in the view's space. What
## the hand carries turns with it.
var turned: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _model: GunModel
var _rest: Rest


func _ready() -> void:
	_arms[0].left = true
	for arm in _arms:
		add_child(arm)
		arm.visible = false


## A different gun is in the hands.
func take(model: GunModel, rest: Rest) -> void:
	_model = model
	_rest = rest
	for hold: StringName in model.fits:
		var name := _own(hold)
		if not ViewArm.table().poses.has(String(name)):
			ViewArm.table().poses[String(name)] = {"angles": model.fits[hold].angles}
	for doing in _doing:
		doing.shape = -1


## The name a fit of this gun has among the poses.
func _own(hold: StringName) -> StringName:
	return StringName("%d/%s" % [_model.get_instance_id(), hold])


## Which of the gun's own fits a shape uses, if any.
func _fit(side: int, shape: int) -> StringName:
	var hold := &""
	if side == 1 and (shape == S.TRIGGER or shape == S.STOCK):
		hold = &"trigger"
	elif side == 0 and shape == _rest.shape[0]:
		hold = &"hold"
	elif side == 0 and shape == S.MAG:
		hold = &"magazine"
	return hold if _model.fits.has(hold) else &""


## Put a hand where the animation wants it. gun is the gun in the view; wrist and turn are on the gun.
func pose(side: int, gun: Transform3D, wrist: Vector3, turn: Quaternion, shape: int, pull: float, aim: float, home: Vector3) -> void:
	var arm := _arms[side]
	arm.visible = shape != S.NONE
	turned[side] = Transform3D.IDENTITY
	if not arm.visible:
		_doing[side].shape = -1
		return
	var doing := _doing[side]
	if shape != doing.shape:
		doing.before = doing.shape
		doing.share = 0.0 if doing.before >= 0 else 1.0
		doing.shape = shape
	doing.share = minf(doing.share + get_process_delta_time() / CHANGE, 1.0)
	var now := Transform3D(Basis(turn), wrist)
	var at := _wrist(side, now, shape)
	if doing.share < 1.0:
		at = _wrist(side, now, doing.before).interpolate_with(at, smoothstep(0.0, 1.0, doing.share))
	if side == 1 and _model.grip_lean > STOCK_LEAN and (shape == S.TRIGGER or shape == S.STOCK):
		at.origin += SINK * smoothstep(0.55, 1.0, aim)
	at = gun * at
	arm.set_pose(_pose_name(side, shape, pull), 0.05 if shape == S.TRIGGER and doing.share >= 1.0 else CHANGE)
	turned[side] = _join(arm, at, _elbow(side, at.origin, aim, home))


## The left hand holding a second gun the way the right holds the first: the right hand's place on the
## grip, seen in a mirror. "gun" is the second gun in the view.
func pose_mirrored(gun: Transform3D, pull: float, home: Vector3) -> void:
	var arm := _arms[0]
	arm.visible = true
	_doing[0].shape = -1
	var right := _wrist(1, Transform3D(Basis.IDENTITY, _rest.wrist[1]), _rest.shape[1])
	var mirror := Basis.from_scale(Vector3(-1.0, 1.0, 1.0))
	var at := gun * Transform3D(mirror * right.basis * mirror, mirror * right.origin)
	arm.set_pose(_pose_name(1, _rest.shape[1], pull), 0.05)
	turned[0] = _join(arm, at, _elbow(0, at.origin, 0.0, home))


func hide_all() -> void:
	for arm in _arms:
		arm.visible = false


func _pose_name(side: int, shape: int, pull: float) -> StringName:
	var fit := _fit(side, shape)
	if fit == &"trigger" and pull > 0.5 and _model.fits.has(&"trigger_pulled"):
		fit = &"trigger_pulled"
	if fit != &"":
		return _own(fit)
	match shape:
		S.TRIGGER: return &"trigger_pulled" if pull > 0.5 else &"trigger"
		S.STOCK: return &"stock_wrist"
		S.FLAT: return &"flat"
	return HOLDS[shape][0]


## The arm's wrist on the gun, for a hand the animation puts at "now".
func _wrist(side: int, now: Transform3D, shape: int) -> Transform3D:
	var arm := _arms[side]
	if shape == S.FLAT:
		return now
	var fit := _fit(side, shape)
	if fit != &"":
		var resting := Transform3D(Basis.IDENTITY, Hands.wrist(S.MAG, _model.load_point) if fit == &"magazine" else _rest.wrist[side])
		return now * resting.affine_inverse() * (_model.fits[fit].wrist as Transform3D)
	if shape == S.TRIGGER or shape == S.STOCK:
		var held := Transform3D(Action.basis_of(Vector3(-_model.grip_lean, 0.0, 0.0)), _model.grip)
		return now * Transform3D(Basis.IDENTITY, -_rest.wrist[side]) * held * arm.grip_point(_pose_name(side, shape, 0.0)).affine_inverse()
	var mirror := -1.0 if side == 1 else 1.0
	var touched := -Hands.WRISTS[shape]
	var middle: Vector3 = HOLDS[shape][1]
	var round: Vector3 = HOLDS[shape][2]
	var held := Transform3D(Action.basis_of(Vector3(round.x, round.y * mirror, round.z * mirror)),
			Vector3((touched.x + middle.x) * mirror, touched.y + middle.y, touched.z + middle.z))
	return now * held * arm.grip_point(HOLDS[shape][0]).affine_inverse()


## Puts the hand at "at" with its forearm in line with it, as near the liked elbow as the wrist allows.
## Returns how the hand had to turn.
func _join(arm: ViewArm, at: Transform3D, elbow: Vector3) -> Transform3D:
	var reach := elbow - at.origin
	var hand := at.basis.z.normalized()
	var liked := reach.normalized()
	var apart := hand.angle_to(liked)
	var axis := liked.cross(hand)
	var placed := at
	if apart > EASY and axis.length_squared() > 1e-8:
		axis = axis.normalized()
		var give := apart - (EASY + (LIMIT - EASY) * (1.0 - exp(-(apart - EASY) / (LIMIT - EASY))))
		if give > GIVE:
			placed.basis = Basis(axis, GIVE - give) * at.basis
		liked = liked.rotated(axis, minf(give, GIVE))
	# The right hand stays with the grip it holds; only the left one, which travels, is brought under.
	var kept := _below(at.origin, liked) if arm.left else liked
	if kept != liked:
		# The hand turns after its forearm only as far as the wrist needs, or it would leave its grip on the metal.
		var bend := placed.basis.z.normalized().angle_to(kept)
		var about := placed.basis.z.normalized().cross(kept)
		if bend > LIMIT and about.length_squared() > 1e-8:
			placed.basis = Basis(about.normalized(), bend - LIMIT) * placed.basis
		liked = kept
	arm.place_wrist(placed)
	arm.aim_elbow(placed.origin + liked * _out_of_sight(placed.origin, liked, reach.length()))
	return placed * at.affine_inverse()


## The forearm's direction, eased so that it falls from the wrist and its elbow stays in front of the eye.
func _below(wrist: Vector3, along: Vector3) -> Vector3:
	var kept := along
	if kept.y > FALL:
		var lower := FALL + (FLATTEST - FALL) * (1.0 - exp(-(kept.y - FALL) / (FLATTEST - FALL)))
		var across := Vector2(kept.x, kept.z).normalized() * sqrt(1.0 - lower * lower)
		kept = Vector3(across.x, lower, across.y)
	var back := clampf((ELBOW_DEPTH - wrist.z) / UPPER_REACH, 0.3, 1.0)
	if kept.z > back:
		var side := clampf(kept.x, -sqrt(1.0 - back * back), sqrt(1.0 - back * back))
		kept = Vector3(side, -sqrt(maxf(1.0 - back * back - side * side, 0.0)), back)
	return kept


## How far along the forearm the sleeve must reach for its open end to be out of the widest picture.
func _out_of_sight(wrist: Vector3, along: Vector3, far: float) -> float:
	var shortest := 0.06 + ViewArm.SLEEVE
	var longest := 0.06 + ViewArm.SLEEVE * ViewArm.MOST_STRETCH
	var reach := clampf(far, shortest, longest)
	if not _in_view(wrist + along * reach):
		return reach
	if _in_view(wrist + along * longest):
		return longest
	# Halved down to where the end just leaves the picture, so it never jumps as the hand moves.
	var low := reach
	var high := longest
	for i in 6:
		var middle := (low + high) * 0.5
		if _in_view(wrist + along * middle):
			low = middle
		else:
			high = middle
	return high


func _in_view(at: Vector3) -> bool:
	var tall := tan(deg_to_rad(Viewmodel.VIEW_FOV) * 0.5) * -at.z
	return at.z < -0.03 and absf(at.y) < tall * 1.04 and absf(at.x) < tall * WIDEST * 1.04


## The sleeve points at an elbow kept off the bottom of the screen.
func _elbow(side: int, wrist: Vector3, aim: float, home: Vector3) -> Vector3:
	var elbow := LEFT_ELBOW.lerp(LEFT_ELBOW_AIMED, aim) if side == 0 else RIGHT_ELBOW.lerp(RIGHT_ELBOW_AIMED, aim)
	if _model.hold == GunModel.Hold.PISTOL:
		elbow = LEFT_ELBOW_PISTOL if side == 0 else RIGHT_ELBOW_PISTOL
	# It follows a hand that travels, so the arm never stretches out of shape.
	var drift := (wrist - home) * 0.45
	# But it never rises, or the sleeve would fill the view.
	drift.y = minf(drift.y, 0.0)
	# A hand up on top of the gun comes in from the side, not from under the chin.
	var high := maxf(wrist.y - home.y - 0.05, 0.0)
	return elbow + drift + Vector3(high * (-0.8 if side == 0 else 0.8), -high * 1.2, -high * 0.6)
