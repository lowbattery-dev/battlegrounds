class_name MatchCard
extends RefCounted
## One fighter's line in a match: what they have done, and when they are due back.

var fighter: Fighter
## Their number in the recording.
var index: int = -1
var headshots: int = 0
var best_streak: int = 0
var run: int = 0
## Kills close together, and when the last one was.
var quick: int = 0
var last_kill_at: float = -100.0
var last_killer: Fighter
## When they come back; negative while standing.
var back_at: float = -1.0
## When and where they last gave themselves away by firing.
var heard_at: float = -100.0
var heard_from := Vector3.ZERO


func _init(of: Fighter, number: int) -> void:
	fighter = of
	index = number
