extends Sentry
## A sentry seen from below in beat 1: he walks his round and never looks down the trench. Shoot at him
## and the whole ridge hears it.


func decide(_gap: float) -> void:
	brain.mode = BotBrain.Mode.ON_JOB


func notice(_much: float, _where: Vector3) -> void:
	pass


func _on_hurt(_hit: HitInfo) -> void:
	mission.fail("The whole ridge heard that.")
