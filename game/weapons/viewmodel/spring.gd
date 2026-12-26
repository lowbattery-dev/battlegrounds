extends RefCounted
## A damped spring on a Vector3, solved exactly, so it is stable and the same at any frame rate.

var value := Vector3.ZERO
var velocity := Vector3.ZERO
var _rate: float
var _ratio: float


## rate is how fast it moves (radians a second). ratio is 1 to settle cleanly, less to overshoot.
func _init(rate: float, ratio: float) -> void:
	_rate = rate
	_ratio = minf(ratio, 1.0)


func update(delta: float, target: Vector3 = Vector3.ZERO) -> Vector3:
	var x := value - target
	var decay := exp(-_ratio * _rate * delta)
	if _ratio > 0.999:
		var drift := (velocity + x * _rate) * delta
		value = target + (x + drift) * decay
		velocity = (velocity - drift * _rate) * decay
		return value
	var swing := _rate * sqrt(1.0 - _ratio * _ratio)
	var c := cos(swing * delta)
	var s := sin(swing * delta)
	var b := (velocity + x * _ratio * _rate) / swing
	var moved := x * c + b * s
	value = target + moved * decay
	velocity = ((b * c - x * s) * swing - moved * _ratio * _rate) * decay
	return value


func push(impulse: Vector3) -> void:
	velocity += impulse


func clear() -> void:
	value = Vector3.ZERO
	velocity = Vector3.ZERO
