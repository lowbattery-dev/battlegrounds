class_name StoryGroup
extends RefCounted
## Some of the other side who get their orders together. Those there is no room for wait, out of the
## world, and come in where the player cannot see.

var name: String = ""
var members: Array[Sentry] = []
## Still to come: {at, facing, route, bell, guns}.
var waiting: Array[Dictionary] = []
var quiet: bool = true
## stand, patrol, attack, hold, fall_back or give_up.
var order: StringName = &"stand"
var order_at := Vector3.ZERO
var spawned: int = 0


func alive() -> Array[Sentry]:
	return members.filter(func(man: Sentry) -> bool: return is_instance_valid(man) and not man.down)


## Nobody left to fight: all come, and all down or given up.
func cleared() -> bool:
	return waiting.is_empty() and alive().all(func(man: Sentry) -> bool: return man.surrendered)


func command(what: StringName, where: Vector3 = Vector3.INF, player: Fighter = null) -> void:
	order = what
	order_at = where
	for man in alive():
		apply(man, player)


func apply(man: Sentry, player: Fighter) -> void:
	match order:
		&"attack":
			man.alert(man.global_position)
			man.hunt(player)
		&"hold": man.go(order_at if order_at != Vector3.INF else man.global_position, true)
		&"fall_back":
			man.stays = true
			man.go(order_at, true)
		&"give_up": man.give_up()
