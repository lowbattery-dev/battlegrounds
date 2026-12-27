class_name SoldierPose
extends RefCounted
## One whole-body pose in the body's own space (forward is -Z): where the hips, chest and head are,
## where the feet and hands go and which way knees and elbows point. Every movement fills one of these,
## and two can be blended. Side 0 is the right, 1 the left.

var hips_at := Vector3(0.0, 0.93, 0.0)
var hips := Basis.IDENTITY
var chest := Basis.IDENTITY
var head := Basis.IDENTITY
## Ankles.
var feet: Array[Vector3] = [Vector3(0.12, 0.095, 0.03), Vector3(-0.12, 0.095, 0.03)]
var foot_turns: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
var knees: Array[Vector3] = [Vector3.FORWARD, Vector3.FORWARD]
## Degrees the toes bend up.
var toes: Array[float] = [0.0, 0.0]
## Wrists, as hand frames: fingers -z, back of the hand +y.
var hands: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var elbows: Array[Vector3] = [Vector3(0.7, -0.6, 0.4), Vector3(-0.7, -0.6, 0.2)]
## Degrees the fingers open from their grip.
var open_hands: Array[float] = [0.0, 0.0]


## Back to standing, so that one pose serves frame after frame without new arrays being made.
func reset() -> void:
	hips_at = Vector3(0.0, 0.93, 0.0)
	hips = Basis.IDENTITY
	chest = Basis.IDENTITY
	head = Basis.IDENTITY
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		feet[i] = Vector3(side * 0.12, 0.095, 0.03)
		foot_turns[i] = Basis.IDENTITY
		knees[i] = Vector3.FORWARD
		toes[i] = 0.0
		hands[i] = Transform3D.IDENTITY
		elbows[i] = Vector3(side * 0.7, -0.6, 0.4 if i == 0 else 0.2)
		open_hands[i] = 0.0


static func mix(a: Basis, b: Basis, t: float) -> Basis:
	if t <= 0.0:
		return a
	if t >= 1.0:
		return b
	return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), t))


## Move the legs and trunk towards another pose.
func blend_legs(other: SoldierPose, t: float) -> void:
	if t <= 0.0:
		return
	hips_at = hips_at.lerp(other.hips_at, t)
	hips = mix(hips, other.hips, t)
	chest = mix(chest, other.chest, t)
	head = mix(head, other.head, t)
	for i in 2:
		feet[i] = feet[i].lerp(other.feet[i], t)
		foot_turns[i] = mix(foot_turns[i], other.foot_turns[i], t)
		knees[i] = knees[i].lerp(other.knees[i], t)
		toes[i] = lerpf(toes[i], other.toes[i], t)


## Move one hand towards a wrist frame.
func blend_hand(side: int, to: Transform3D, t: float) -> void:
	if t <= 0.0:
		return
	var now := hands[side]
	hands[side] = Transform3D(mix(now.basis, to.basis, t), now.origin.lerp(to.origin, t))


func copy() -> SoldierPose:
	var out := SoldierPose.new()
	out.hips_at = hips_at
	out.hips = hips
	out.chest = chest
	out.head = head
	out.feet = feet.duplicate()
	out.foot_turns = foot_turns.duplicate()
	out.knees = knees.duplicate()
	out.toes = toes.duplicate()
	out.hands = hands.duplicate()
	out.elbows = elbows.duplicate()
	out.open_hands = open_hands.duplicate()
	return out
