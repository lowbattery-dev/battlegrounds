## Builds the range once and writes what its map kits draw to game/art/world/baked_*.res,
## so that the game loads it in a moment instead of building it vertex by vertex. Run it
## again after changing any map script or the truck (until then the game builds live). It
## needs a window, so it is not run headless:
##   godot --position 4000,4000 --path game -s ../art/world/bake_map.gd
extends SceneTree


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	var kit: GDScript = load("res://maps/common/map_kit.gd")
	kit.set(&"baking", true)
	var map: Node = (load("res://maps/range/range.tscn") as PackedScene).instantiate()
	root.add_child(map)
	await process_frame
	print("map baked")
	quit()
