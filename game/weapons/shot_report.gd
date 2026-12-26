class_name ShotReport
extends RefCounted
## Adds up everything one shot or blast did, so the player gets one hit marker and one sound.

var best: Health.Result = Health.Result.NONE
var hit: HitInfo


func add(result: Health.Result, info: HitInfo) -> void:
	if result == Health.Result.NONE:
		return
	# A kill beats a hit, and a headshot beats a body shot.
	if result > best or (result == best and info.zone == &"head" and hit.zone != &"head"):
		best = result
		hit = info


func tell(shooter: Node) -> void:
	if shooter is Player and best != Health.Result.NONE:
		Events.player_hit.emit(best, hit)
