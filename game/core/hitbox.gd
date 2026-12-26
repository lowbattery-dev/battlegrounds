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


func _ready() -> void:
	if health:
		health.boxes.append(self)


## The middle of the body part, which is not always where the node is.
func middle() -> Vector3:
	for child in get_children():
		if child is CollisionShape3D:
			return (child as CollisionShape3D).global_position
	return global_position


func take_hit(hit: HitInfo) -> Health.Result:
	hit.zone = zone
	if health == null:
		return Health.Result.NONE
	return health.apply(hit)
