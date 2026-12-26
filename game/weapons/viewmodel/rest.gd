extends RefCounted
## Where both hands are on one gun while nothing is going on. Every action starts and ends here.

const Hands := preload("res://weapons/viewmodel/hands.gd")
const Action := preload("res://weapons/viewmodel/action.gd")

var model: GunModel
## Left, then right.
var wrist: Array[Vector3] = []
var turn: Array[Vector3] = []
var shape: Array[int] = []


func _init(gun_model: GunModel) -> void:
	model = gun_model
	wrist = [Hands.left_rest(model), Hands.right_rest(model)]
	turn = [model.hold_turn, model.grip_turn]
	shape = [Hands.hold_shape(model.hold), Hands.Shape.STOCK if model.stock_wrist else Hands.Shape.TRIGGER]


## Key a hand back where it rests, "off" metres away from it.
func home(a: Action, side: int, time: float, off: Vector3 = Vector3.ZERO, ease_in: int = Action.Ease.SMOOTH) -> void:
	a.hand(side, time, wrist[side] + off, shape[side], turn[side], ease_in)


## A named pivot or place from the model, or "otherwise".
func place(name: StringName, otherwise: Vector3) -> Vector3:
	return model.hinges.get(name, otherwise)
