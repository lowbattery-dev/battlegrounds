class_name StreakHands
extends RefCounted
## The left hand with the handset or tablet while a reward is called (the hands themselves are the
## viewmodel's; this gives them a short action and something to hold).

const Action := preload("res://weapons/viewmodel/action.gd")
const Hands := preload("res://weapons/viewmodel/hands.gd")

const S := Hands.Shape
const TAG := &"call"


func raise(player: Player, what: StringName) -> void:
	var view := player.viewmodel as Viewmodel
	lower(player)
	var held: MeshInstance3D = view.get_meta(&"call_prop") if view.has_meta(&"call_prop") else null
	if held == null:
		held = view._mesh(null)
		held.material_override = StreakModels.held_skin()
		view.set_meta(&"call_prop", held)
	held.mesh = StreakModels.mesh(what)
	held.set_meta(&"lies_flat", what == &"tablet")
	var a := Action.new()
	a.view_hands = true
	a.length = StreakCall.SECONDS
	var up := Vector3(-0.085, -0.085, -0.34) if what == &"handset" else Vector3(-0.14, -0.115, -0.37)
	var turn := Vector3(10.0, -14.0, 6.0) if what == &"handset" else Vector3(0.0, -6.0, 0.0)
	_touch(a, 0.0, Vector3(-0.22, -0.32, -0.3), Vector3(-20.0, 0.0, 16.0))
	_touch(a, 0.22, up, turn, Action.Ease.OUT)
	# A thumb on the key: the hand gives a little.
	_touch(a, 0.62, up + Vector3(0.004, -0.008, 0.004), turn)
	_touch(a, 0.75, up, turn)
	_touch(a, a.length, up, turn)
	a.gun(0.0, Vector3.ZERO, Vector3.ZERO)
	a.gun(0.2, Vector3(0.09, -0.13, 0.03), Vector3(-30.0, -18.0, -28.0), Action.Ease.OUT)
	a.gun(a.length, Vector3(0.09, -0.13, 0.03), Vector3(-30.0, -18.0, -28.0))
	view._add(TAG, a, 0.06)


## Each tick while it is up: the action stays at its own pace, and holds its last pose.
func keep(player: Player, time: float) -> void:
	var view := player.viewmodel as Viewmodel
	var layer := view._playing(TAG)
	if layer:
		view._advance(layer, minf(time, layer.action.length))


func lower(player: Player) -> void:
	var view := player.viewmodel as Viewmodel
	view._drop(TAG)
	if view.has_meta(&"call_prop"):
		(view.get_meta(&"call_prop") as Node3D).visible = false


func _touch(a: Action, time: float, point: Vector3, turn: Vector3, ease_in: int = Action.Ease.SMOOTH) -> void:
	a.hand(Action.LEFT, time, point + Action.basis_of(turn) * Hands.WRISTS[S.BELOW], S.BELOW, turn, ease_in)
