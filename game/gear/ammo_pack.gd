class_name AmmoPack
extends Node3D
## What the fallen drop for someone with Pack Mule: walk over it for rounds, a grenade and a gadget.

const SECONDS := 30.0
const REACH := 1.1

var _age: float = 0.0
var _view := MeshInstance3D.new()


## Only if somebody on the other side can make use of it.
static func drop(into: Node, fallen: Fighter) -> void:
	var wanted := func(who: Fighter) -> bool: return who.has_perk(&"pack_mule") and not Teams.friends(who, fallen)
	if not fallen.get_tree().get_nodes_in_group(&"fighters").any(wanted):
		return
	var pack := AmmoPack.new()
	pack.position = fallen.global_position
	into.add_child(pack)


func _ready() -> void:
	add_to_group(&"ammo_packs")
	_view.mesh = Gear.whole(&"pack")
	_view.material_override = Gear.model(&"pack").world_skin()
	_view.visibility_range_end = 45.0
	add_child(_view)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > SECONDS:
		queue_free()
		return
	# A player who cannot take it does not see it.
	var camera := get_viewport().get_camera_3d()
	var viewer := camera.owner as Player if camera else null
	_view.visible = viewer != null and viewer.has_perk(&"pack_mule")
	for who: Fighter in get_tree().get_nodes_in_group(&"fighters"):
		if who.down or not who.has_perk(&"pack_mule") or who.global_position.distance_to(global_position) > REACH:
			continue
		if who.gear.resupply():
			GearSound.at(&"pick_up", global_position)
			queue_free()
			return
