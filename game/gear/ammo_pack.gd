class_name AmmoPack
extends Node3D
## What the fallen drop for someone with Pack Mule: walk over it for rounds, a grenade and a gadget.

const SECONDS := 30.0
const REACH := 1.1

var _age: float = 0.0


static func drop(into: Node, at: Vector3) -> void:
	var pack := AmmoPack.new()
	pack.position = at
	into.add_child(pack)


func _ready() -> void:
	add_to_group(&"ammo_packs")
	var view := MeshInstance3D.new()
	view.mesh = Gear.whole(&"pack")
	view.material_override = Gear.model(&"pack").world_skin()
	view.visibility_range_end = 45.0
	add_child(view)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > SECONDS:
		queue_free()
		return
	for who: Fighter in get_tree().get_nodes_in_group(&"fighters"):
		if who.down or not who.has_perk(&"pack_mule") or who.global_position.distance_to(global_position) > REACH:
			continue
		if who.gear.resupply():
			GearSound.at(&"pick_up", global_position)
			queue_free()
			return
