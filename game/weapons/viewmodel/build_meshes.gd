extends SceneTree
## Tool: builds the rifle, hands and effect meshes and saves them in meshes/, so the game loads them ready made.
## Run after changing a build_*.gd file:
## godot --headless --path game --script res://weapons/viewmodel/build_meshes.gd

const Gun := preload("res://weapons/viewmodel/build_gun.gd")
const Hands := preload("res://weapons/viewmodel/build_hands.gd")
const Effects := preload("res://weapons/viewmodel/build_effects.gd")
const L := preload("res://weapons/viewmodel/layout.gd")
const Kit := preload("res://weapons/viewmodel/mesh_kit.gd")
const FOLDER := "res://weapons/viewmodel/meshes/"


func _init() -> void:
	var total := 0
	total += _save("body", Gun.body())
	total += _save("magazine", Gun.magazine())
	total += _save("bolt", Gun.bolt())
	total += _save("trigger", Gun.trigger(), L.TRIGGER_PIVOT)
	total += _save("right_hand", Hands.right_hand(), L.RIGHT_WRIST)
	total += _save("right_index", Hands.right_index(), L.INDEX_KNUCKLE)
	var grip := _save("left_grip", Hands.left_grip(), L.LEFT_WRIST_GRIP)
	total += grip
	_save("left_mag", Hands.left_mag(), L.LEFT_WRIST_MAG)
	_save("left_hook", Hands.left_hook(), L.LEFT_WRIST_HOOK)
	_save("left_flat", Hands.left_flat(), L.LEFT_WRIST_FLAT)
	total += 2 * _save("forearm", Hands.forearm())
	print("triangles on screen: ", total)
	var effects := Effects.meshes()
	for key: String in effects:
		ResourceSaver.save(effects[key], FOLDER + key + ".res", ResourceSaver.FLAG_COMPRESS)
	quit()


func _save(file: String, kit: Kit, origin: Vector3 = Vector3.ZERO) -> int:
	var error := ResourceSaver.save(kit.mesh(origin), FOLDER + file + ".res", ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("could not save %s: %s" % [file, error_string(error)])
	print("%-12s %5d triangles" % [file, kit.triangles()])
	return kit.triangles()
