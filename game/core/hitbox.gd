class_name Hitbox
extends Area3D
## One body part. Bullets look for these on the "hitboxes" layer.

@export var zone: StringName = &"chest"
@export var health: Health
@export var surface: StringName = &"flesh"


func _init() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false


func take_hit(hit: HitInfo) -> Health.Result:
	hit.zone = zone
	if health == null:
		return Health.Result.NONE
	return health.apply(hit)
