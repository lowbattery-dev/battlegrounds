extends Sentry
## An enemy who fights from where he was put and never walks off it: under a wagon, or on its roof.


func _steer() -> void:
	script_move = Vector2.ZERO
