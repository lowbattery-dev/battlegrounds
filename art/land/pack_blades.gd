## Turns the raw grass picture from blades.py into game/land/blades.res.
##   godot --headless --path game -s ../art/land/pack_blades.gd -- <raw folder>
extends SceneTree


func _init() -> void:
	var data := FileAccess.get_file_as_bytes(OS.get_cmdline_user_args()[0] + "/blades.rgba")
	var image := Image.create_from_data(1024, 512, true, Image.FORMAT_RGBA8, data)
	image.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB)
	print(ResourceSaver.save(ImageTexture.create_from_image(image), "res://land/blades.res", ResourceSaver.FLAG_COMPRESS))
	quit()
