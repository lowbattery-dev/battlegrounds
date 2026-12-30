extends Node
## Lays a friend on his back and keeps him there: breathing, being dragged by the collar, then still.
## It poses whatever body the friend has, after the game's own posing each frame.

var who: Companion
var dragged: bool = false
var dead: bool = false

var _pose := SoldierPose.new()
var _clock: float = 0.0
var _gone: float = 0.0
var _lift: float = 0.0


func _ready() -> void:
	process_priority = 200
	who.frozen = true


func _process(delta: float) -> void:
	if not is_instance_valid(who) or who.body == null or who.body._rig == null:
		return
	_clock += delta
	_gone = move_toward(_gone, 1.0 if dead else 0.0, delta / 2.5)
	_lift = move_toward(_lift, 1.0 if dragged else 0.0, delta * 2.0)
	_shape()
	var rig := who.body._rig
	rig.solve_trunk(_pose)
	rig.solve_limbs(_pose)
	who.body._gun.visible = false
	who.body._knife.visible = false
	# His eyes close and stay closed.
	if dead and who.body.moves:
		who.body.moves.face._blink = MoveFace.BLINK * 0.5


## On his back, head towards +Z, one hand on the wound, one knee drawn up.
func _shape() -> void:
	_pose.reset()
	var breath := sin(_clock * 2.6) * (1.0 - _gone)
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	_pose.hips_at = Vector3(0.0, 0.15 + 0.02 * _lift, 0.0)
	_pose.hips = flat
	_pose.chest = Basis(Vector3.RIGHT, PI * 0.5 - 0.1 - 0.36 * _lift - breath * 0.025)
	var head := Basis(Vector3.RIGHT, PI * 0.5 - 0.42 + 0.22 * _lift)
	_pose.head = head * Basis(Vector3.UP, lerpf(0.25 + sin(_clock * 0.7) * 0.12, 1.15, _gone))
	_pose.feet = [Vector3(0.19, 0.1, -0.86), Vector3(-0.15, 0.09, lerpf(-0.5, -0.82, maxf(_lift, _gone)))]
	_pose.foot_turns = [Basis(Vector3.RIGHT, 1.1) * Basis(Vector3.UP, -0.3), Basis(Vector3.RIGHT, lerpf(0.0, 1.0, maxf(_lift, _gone)))]
	_pose.knees = [Vector3(0.15, 1.0, 0.0), Vector3(-0.1, 1.0, 0.0)]
	var belly := Vector3(0.03, 0.31 + breath * 0.008, 0.17)
	var slid := Vector3(0.4, 0.07, 0.1)
	_pose.hands[0] = Transform3D(Basis(Vector3.UP, PI * 0.5), belly.lerp(slid, _gone))
	_pose.hands[1] = Transform3D(Basis(Vector3.FORWARD, PI), Vector3(-0.42, 0.06, lerpf(0.02, -0.08, _lift)))
	_pose.elbows = [Vector3(1.0, 0.35, 0.1), Vector3(-1.0, 0.1, 0.1)]
	_pose.open_hands = [14.0, 24.0]


## Lay him with his hips at "at", his head pointing the way "head" (flat).
func lay(at: Vector3, head: Vector3) -> void:
	who.global_position = at
	who.yaw = rad_to_deg(atan2(head.x, head.z))
	who.velocity = Vector3.ZERO


func shoulders() -> Vector3:
	return who.global_position + Basis(Vector3.UP, deg_to_rad(who.yaw)) * Vector3(0.0, 0.25, 0.45)
