extends SceneTree
## Tool: builds the hands, sleeve, knife, grenade and effect meshes and saves them in meshes/.
## Guns are built by weapons/models/bake.gd. Run after changing a build_*.gd file here:
## godot --headless --path game --script res://weapons/viewmodel/build_meshes.gd

const Build := preload("res://weapons/viewmodel/build_hands.gd")
const Hands := preload("res://weapons/viewmodel/hands.gd")
const Props := preload("res://weapons/viewmodel/build_props.gd")
const Effects := preload("res://weapons/viewmodel/build_effects.gd")
const Kit := preload("res://weapons/viewmodel/mesh_kit.gd")
const FOLDER := "res://weapons/viewmodel/meshes/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var S := Hands.Shape
	var either: Array = [
		[S.GRIP, Build.left_grip(), Hands.wrist(S.GRIP, Hands.GUARD_POINT)],
		[S.FOREGRIP, Build.foregrip(), Hands.WRISTS[S.FOREGRIP]],
		[S.PISTOL, Build.pistol(), Hands.WRISTS[S.PISTOL]],
		[S.MAG, Build.left_mag(), Hands.wrist(S.MAG, Hands.MAGAZINE_POINT)],
		[S.HOOK, Build.left_hook(), Vector3(-0.092, 0.012, -0.03)],
		[S.FLAT, Build.left_flat(), Vector3.ZERO],
		[S.PINCH, Build.pinch(), Hands.WRISTS[S.PINCH]],
		[S.BELOW, Build.below(), Hands.WRISTS[S.BELOW]],
		[S.PUSH, Build.push(), Hands.WRISTS[S.PUSH]],
		[S.OVERHAND, Build.overhand(), Hands.WRISTS[S.OVERHAND]],
		[S.FIST, Build.fist(), Hands.WRISTS[S.FIST]],
	]
	for row: Array in either:
		var kit: Kit = row[1]
		_save(Hands.mesh_path(row[0], false), kit.mesh(row[2]), kit)
		ResourceSaver.save(kit.mesh(row[2], true), Hands.mesh_path(row[0], true), ResourceSaver.FLAG_COMPRESS)
	for on_stock: bool in [false, true]:
		var shape: int = S.STOCK if on_stock else S.TRIGGER
		var wrist := Hands.stock_turned(Hands.RIGHT_WRIST) if on_stock else Hands.RIGHT_WRIST
		var knuckle := Hands.stock_turned(Hands.INDEX_KNUCKLE) if on_stock else Hands.INDEX_KNUCKLE
		var hand := Build.right_hand(on_stock)
		_save(Hands.mesh_path(shape, true), hand.mesh(wrist), hand)
		var index := Build.right_index(on_stock)
		_save(FOLDER + "index_%s.res" % Hands.NAMES[shape], index.mesh(knuckle), index)
	var arm := Build.forearm()
	_save(FOLDER + "forearm.res", arm.mesh(), arm)
	for row: Array in [["knife", Props.knife()], ["grenade", Props.grenade()], ["pin", Props.pin()]]:
		var kit: Kit = row[1]
		_save(FOLDER + row[0] + ".res", kit.mesh(), kit)
	var effects := Effects.meshes()
	for key: String in effects:
		ResourceSaver.save(effects[key], FOLDER + key + ".res", ResourceSaver.FLAG_COMPRESS)
	quit()


func _save(path: String, mesh: Mesh, kit: Kit) -> void:
	var error := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("could not save %s: %s" % [path, error_string(error)])
	print("%-22s %5d triangles" % [path.get_file(), kit.triangles()])
