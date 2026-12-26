extends SceneTree
## Turns the raw bytes from make_noise.py into the textures the game loads:
## res://sky/cloud_noise.res (3D) and res://sky/cloud_map.res (2D), both with mipmaps.
## Needs a real window (headless keeps no 3D picture to save):
## godot --position 4000,4000 --resolution 320x180 --path game -s <this file> -- <folder with the .raw files>


func _init() -> void:
	var from := OS.get_cmdline_user_args()[0]
	_volume(from.path_join("shape.raw"), 64, "res://sky/cloud_noise.res")
	_map(from.path_join("map.raw"), 512, "res://sky/cloud_map.res")
	quit()


func _volume(path: String, size: int, to: String) -> void:
	var bytes := FileAccess.get_file_as_bytes(path)
	var slices: Array[Image] = []
	for z in size:
		slices.append(Image.create_from_data(size, size, false, Image.FORMAT_RG8, bytes.slice(z * size * size * 2, (z + 1) * size * size * 2)))
	var texture := ImageTexture3D.new()
	texture.create(Image.FORMAT_RG8, size, size, size, false, slices)
	print(to, " ", ResourceSaver.save(texture, to, ResourceSaver.FLAG_COMPRESS))


func _map(path: String, size: int, to: String) -> void:
	var image := Image.create_from_data(size, size, false, Image.FORMAT_RG8, FileAccess.get_file_as_bytes(path))
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	print(to, " ", ResourceSaver.save(texture, to, ResourceSaver.FLAG_COMPRESS))
