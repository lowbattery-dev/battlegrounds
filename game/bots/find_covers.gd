extends SceneTree
## Looks for cover on a map and saves it.
## Run: godot --headless --path game -s res://bots/find_covers.gd -- res://maps/drydock/drydock.tscn res://maps/drydock/covers.res


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("Give the map scene and the file to save to.")
		quit(1)
		return
	var map := (load(args[0]) as PackedScene).instantiate() as BattleMap
	root.add_child(map)
	for i in 30:
		await physics_frame
	var covers := CoverFinder.find(map.region, map.get_world_3d().direct_space_state)
	var error := CoverFinder.save(covers, args[1])
	print("%d covers, %d low. Saved: %s" % [covers.size(), covers.filter(func(c: BattleMap.Cover) -> bool: return c.low).size(), error_string(error)])
	quit(0 if error == OK else 1)
