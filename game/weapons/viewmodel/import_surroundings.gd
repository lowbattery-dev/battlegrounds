extends SceneTree
## Tool: packs the reflection pictures made by art/guns/surroundings.py (build/surroundings/<name>.bin).
## godot --headless --path game --script res://weapons/viewmodel/import_surroundings.gd -- day

func _init() -> void:
	for picture in OS.get_cmdline_user_args():
		var from := ProjectSettings.globalize_path("res://").path_join("../build/surroundings/%s.bin" % picture).simplify_path()
		var image := Image.create_from_data(512, 256, true, Image.FORMAT_RGBE9995, FileAccess.get_file_as_bytes(from))
		var error := ResourceSaver.save(ImageTexture.create_from_image(image), "res://weapons/viewmodel/surroundings_%s.res" % picture, ResourceSaver.FLAG_COMPRESS)
		print(picture, " ", error_string(error))
	quit()
