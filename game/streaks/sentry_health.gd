class_name SentryHealth
extends Health
## The sentry's casing: bullets and blasts wear it out, a knife in its back ends it at once, and its own
## side cannot hurt it.

var team: int = 0
var owner_node: Node3D


func _init() -> void:
	maximum = 220.0


func apply(hit: HitInfo) -> Result:
	var by := hit.shooter as Fighter
	if by and by.team == team:
		return Result.NONE
	if hit.kind == &"knife" and by and owner_node:
		# From behind, where it cannot see.
		var off := by.global_position - owner_node.global_position
		hit.damage = 1000.0 if (-owner_node.global_basis.z).dot(off) < 0.0 else 40.0
	return super(hit)
