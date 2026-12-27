extends SceneTree
## Tool: puts newly fitted hands (build/guns/<id>/hands.json, made by art/hands/fit.py) into guns that are already in the
## game, and leaves everything else about them alone. Named guns, or every gun found there:
## godot --headless --path game --script res://weapons/models/refit_hands.gd -- ak47

const FOLDER := "res://weapons/models/"
const ImportGun := preload("res://weapons/models/import_gun.gd")


func _init() -> void:
	var source := ProjectSettings.globalize_path("res://").path_join("../build/guns").simplify_path()
	var ids := OS.get_cmdline_user_args()
	if ids.is_empty():
		ids = DirAccess.get_directories_at(source)
	var failed := 0
	for id in ids:
		var path := FOLDER + id + ".res"
		var file := source.path_join(id).path_join("hands.json")
		if not ResourceLoader.exists(path) or not FileAccess.file_exists(file):
			continue
		var model := load(path) as GunModel
		ImportGun.fit_hands(model, file)
		var error := ResourceSaver.save(model, path, ResourceSaver.FLAG_COMPRESS)
		failed += int(error != OK)
		print("%-14s %s" % [id, error_string(error)])
	quit(1 if failed > 0 else 0)
