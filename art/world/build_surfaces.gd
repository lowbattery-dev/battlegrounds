## Packs the world's surfaces from the CC0 photographs into two texture arrays, and draws
## the few small pictures no photograph gives (cinder block joints, grass cards, wire mesh,
## a noise map). Run from the repo root:
##   godot --headless --path game -s ../art/world/build_surfaces.gd -- --src=../downloads
## (--src is the downloads folder; it is only read.) Run build_props.py and import first,
## then this, then import again.
extends SceneTree

const OUT := "res://art/world/"
const ALBEDO_SIZE := 1024
const NORMAL_SIZE := 512
## Layers in one row of the packed pictures.
const COLUMNS := 6
## Name, how much of the photo's own hue stays, contrast. Colour itself comes from the map's
## vertex colours, so each photo is divided by its own average first.
## The order is the order of MapSurf in game/maps/common/map_surf.gd.
const LAYERS := [
	["concrete_floor_worn_001", 0.6, 1.25], ["concrete_wall_008", 0.6, 1.4], ["dirty_concrete", 0.8, 0.85],
	["cracked_concrete", 0.7, 0.9], ["*cinder", 0.5, 1.0], ["painted_concrete", 0.3, 0.55],
	["corrugated_iron_02", 0.7, 1.1], ["rusty_corrugated_iron", 0.75, 0.9], ["blue_metal_plate", 0.45, 0.8],
	["green_metal_rust", 0.3, 0.75], ["painted_metal_shutter", 0.5, 0.9], ["rusty_metal_02", 0.8, 0.75],
	["metal_plate_02", 0.7, 0.9], ["plywood", 0.45, 0.95], ["weathered_planks", 0.5, 0.8],
	["rough_wood", 0.7, 0.8], ["gravel_ground_01", 0.45, 1.15], ["dirt_floor", 0.7, 1.0],
	["sandy_gravel", 0.7, 1.15], ["withered_grass", 0.8, 1.15], ["aerial_grass_rock", 0.7, 0.9],
	["asphalt_02", 0.6, 1.1], ["hessian_230", 0.6, 0.4], ["@boulder_01", 0.7, 0.9],
	["concrete_wall_008", 0.1, 0.45], ["brown_planks_07", 0.6, 0.85],
]

var _src := ""


func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--src="):
			_src = argument.trim_prefix("--src=")
	DirAccess.make_dir_recursive_absolute(OUT)
	var albedos: Array[Image] = []
	var normals: Array[Image] = []
	for layer: Array in LAYERS:
		var maps := _load_maps(layer[0])
		albedos.append(_albedo(maps[0], maps[1], layer[1], layer[2]))
		normals.append(_normal(maps[2], maps[1]))
		print("packed ", layer[0])
	_save_array(albedos, "surfaces_albedo.webp")
	_save_array(normals, "surfaces_normal.webp")
	_noise()
	_tuft()
	_wire()
	_sky()
	_prop_imports()
	quit()


func _image(path: String, size: int) -> Image:
	var image := Image.load_from_file(path)
	image.convert(Image.FORMAT_RGBA8)
	if image.get_width() != size or image.get_height() != size:
		image.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return image


## Colour, ambient-rough-metal and normal pictures of one layer.
func _load_maps(name: String) -> Array[Image]:
	if name == "*cinder":
		return _cinder()
	if name.begins_with("@"):
		var model := name.substr(1)
		var at := "%s/polyhaven/models/%s/textures/%s_" % [_src, model, model]
		return [_image(at + "diff_1k.jpg", 1024), _image(at + "arm_1k.jpg", 1024), _image(at + "nor_gl_1k.jpg", 1024)]
	var at := "%s/polyhaven/textures/%s/%s_" % [_src, name, name]
	return [_image(at + "diff.jpg", 1024), _image(at + "arm.jpg", 1024), _image(at + "nor.jpg", 1024)]


## Hollow blocks 40 by 20 cm laid in bond: concrete with mortar joints cut into it.
## 1024 pixels are 2 m, so a block is 204.8 by 102.4 pixels.
func _cinder() -> Array[Image]:
	var maps := _load_maps("concrete_wall_008")
	var random := RandomNumberGenerator.new()
	random.seed = 40
	var tones := PackedFloat32Array()
	for i in 100:
		tones.append(random.randf_range(0.82, 1.1))
	for y in 1024:
		var row := int(y / 102.4)
		var shift := 102.4 if row % 2 == 1 else 0.0
		var dy := fposmod(y, 102.4)
		for x in 1024:
			var bx := fposmod(x + shift, 1024.0)
			var column := int(bx / 204.8)
			var dx := fposmod(bx, 204.8)
			var edge := minf(minf(dx, 204.8 - dx), minf(dy, 102.4 - dy))
			var colour := maps[0].get_pixel(x, y)
			if edge < 4.0:
				colour = colour * 0.66
				maps[1].set_pixel(x, y, Color(0.6, 0.97, 0.0))
			else:
				colour = colour * (tones[(row * 7 + column) % 100] * (0.85 if edge < 6.0 else 1.0))
			colour.a = 1.0
			maps[0].set_pixel(x, y, colour)
			if edge < 9.0:
				# The joint is recessed: tilt the normal into it.
				var tilt := 0.32 * (1.0 - absf(edge - 4.0) / 5.0)
				var n := maps[2].get_pixel(x, y)
				if minf(dx, 204.8 - dx) < minf(dy, 102.4 - dy):
					n.r += tilt * (-1.0 if dx < 102.4 else 1.0)
				else:
					n.g += tilt * (1.0 if dy < 51.2 else -1.0)
				maps[2].set_pixel(x, y, n)
	return maps


## Half grey is "the vertex colour unchanged". Alpha keeps the roughness, in fewer steps so the file stays small.
func _albedo(colour: Image, arm: Image, hue: float, contrast: float) -> Image:
	var small := colour.duplicate() as Image
	small.resize(32, 32, Image.INTERPOLATE_BILINEAR)
	var mean := Vector3.ZERO
	for y in 32:
		for x in 32:
			var c := small.get_pixel(x, y)
			mean += Vector3(c.r, c.g, c.b)
	mean /= 1024.0
	var data := colour.get_data()
	var soft := arm.duplicate() as Image
	soft.resize(colour.get_width() / 4, colour.get_height() / 4, Image.INTERPOLATE_BILINEAR)
	soft.resize(colour.get_width(), colour.get_height(), Image.INTERPOLATE_BILINEAR)
	var rough := soft.get_data()
	var mr := 1.0 / maxf(mean.x * 255.0, 1.0)
	var mg := 1.0 / maxf(mean.y * 255.0, 1.0)
	var mb := 1.0 / maxf(mean.z * 255.0, 1.0)
	for i in range(0, data.size(), 4):
		var r := data[i] * mr
		var g := data[i + 1] * mg
		var b := data[i + 2] * mb
		var l := r * 0.3 + g * 0.59 + b * 0.11
		data[i] = clampi(int(((l + (r - l) * hue - 1.0) * contrast + 1.0) * 127.5), 0, 255)
		data[i + 1] = clampi(int(((l + (g - l) * hue - 1.0) * contrast + 1.0) * 127.5), 0, 255)
		data[i + 2] = clampi(int(((l + (b - l) * hue - 1.0) * contrast + 1.0) * 127.5), 0, 255)
		data[i + 3] = (rough[i + 1] & 0xf8) | 4
	var made := Image.create_from_data(colour.get_width(), colour.get_height(), false, Image.FORMAT_RGBA8, data)
	if made.get_width() != ALBEDO_SIZE or made.get_height() != ALBEDO_SIZE:
		made.resize(ALBEDO_SIZE, ALBEDO_SIZE)
	return made


## Normal in alpha and green, the photograph's own corner shade in blue and red.
func _normal(normal: Image, arm: Image) -> Image:
	var a := normal.duplicate() as Image
	var b := arm.duplicate() as Image
	a.resize(NORMAL_SIZE, NORMAL_SIZE, Image.INTERPOLATE_BILINEAR)
	b.resize(NORMAL_SIZE, NORMAL_SIZE, Image.INTERPOLATE_BILINEAR)
	var data := a.get_data()
	var shade := b.get_data()
	for i in range(0, data.size(), 4):
		# Red and green of the normal go to alpha and green, which the compression keeps best.
		data[i + 3] = data[i]
		data[i] = shade[i]
		data[i + 2] = shade[i]
	return Image.create_from_data(NORMAL_SIZE, NORMAL_SIZE, false, Image.FORMAT_RGBA8, data)


## All layers side by side in one picture. Godot cuts it into a compressed texture array on import.
func _save_array(images: Array[Image], file: String) -> void:
	var size := images[0].get_width()
	var rows := ceili(images.size() / float(COLUMNS))
	var sheet := Image.create(size * COLUMNS, size * rows, false, Image.FORMAT_RGBA8)
	for i in images.size():
		sheet.blit_rect(images[i], Rect2i(0, 0, size, size), Vector2i(i % COLUMNS, i / COLUMNS) * size)
	sheet.save_webp(OUT + file, true, 0.92)
	var config := ConfigFile.new()
	config.load(OUT + file + ".import")
	config.set_value("remap", "importer", "2d_array_texture")
	config.set_value("remap", "type", "CompressedTexture2DArray")
	config.set_value("params", "compress/mode", 2)
	config.set_value("params", "mipmaps/generate", true)
	config.set_value("params", "slices/horizontal", COLUMNS)
	config.set_value("params", "slices/vertical", rows)
	config.save(OUT + file + ".import")


## Four independent kinds of cloudy noise, one per channel, tiling.
func _noise() -> void:
	var parts: Array[PackedByteArray] = []
	var settings := [[3, 0.012, 5], [17, 0.02, 4], [31, 0.06, 3], [47, 0.14, 2]]
	for set_up: Array in settings:
		var noise := FastNoiseLite.new()
		noise.seed = set_up[0]
		noise.frequency = set_up[1]
		noise.fractal_octaves = set_up[2]
		var image := noise.get_seamless_image(256, 256)
		image.convert(Image.FORMAT_L8)
		parts.append(image.get_data())
	var data := PackedByteArray()
	data.resize(256 * 256 * 4)
	for i in 256 * 256:
		for c in 4:
			data[i * 4 + c] = parts[c][i]
	var out := Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, data)
	out.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(out), OUT + "noise.res", ResourceSaver.FLAG_COMPRESS)


## A clump of dry coastal grass: many thin curved blades from one root.
func _tuft() -> void:
	var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.55, 0.5, 0.32, 0.0))
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for blade in 90:
		var x := 128.0 + random.randf_range(-46.0, 46.0)
		var lean := (x - 128.0) / 46.0 * random.randf_range(20.0, 80.0) + random.randf_range(-30.0, 30.0)
		var bend := random.randf_range(-24.0, 24.0)
		var tall := random.randf_range(90.0, 252.0)
		var wide := random.randf_range(2.2, 4.6)
		var tone := Color("6f6a3a").lerp(Color("c9b77c"), random.randf())
		for step in int(tall):
			var t := step / tall
			var px := x + lean * t * t + bend * sin(t * PI)
			var py := 255.0 - step * (1.0 - 0.15 * t * absf(lean) / 80.0)
			var half := wide * (1.0 - t * 0.85) * 0.5
			var shade := tone.darkened(0.45 * (1.0 - t))
			for k in range(int(floorf(px - half)), int(ceilf(px + half)) + 1):
				if k >= 0 and k < 256 and py >= 0.0:
					image.set_pixel(k, int(py), shade)
	image.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(image), OUT + "tuft.res", ResourceSaver.FLAG_COMPRESS)


## Chain-link: diagonal galvanised wires. The picture covers 0.5 by 0.5 m.
func _wire() -> void:
	var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var a := fposmod(x + y, 32.0)
			var b := fposmod(x - y, 32.0)
			var near := minf(minf(a, 32.0 - a), minf(b, 32.0 - b))
			var tone := 0.62 - near * 0.07 + 0.06 * sin(x * 0.11) * sin(y * 0.07)
			image.set_pixel(x, y, Color(tone, tone * 1.01, tone * 1.02, 1.0 if near < 1.6 else 0.0))
	image.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(image), OUT + "wire.res", ResourceSaver.FLAG_COMPRESS)


func _sky() -> void:
	DirAccess.copy_absolute(_src + "/polyhaven/skies/kloofendal_38d_partly_cloudy_puresky.hdr",
			ProjectSettings.globalize_path(OUT + "sky.hdr"))


## The prop textures are lifted out of the .glb files by Godot's importer, uncompressed.
## This marks them for video memory compression; import once more afterwards.
func _prop_imports() -> void:
	var folder := OUT + "props/"
	for file in DirAccess.get_files_at(folder):
		if not (file.ends_with(".jpg.import") or file.ends_with(".png.import")):
			continue
		var config := ConfigFile.new()
		config.load(folder + file)
		config.set_value("params", "compress/mode", 2)
		config.set_value("params", "mipmaps/generate", true)
		config.set_value("params", "detect_3d/compress_to", 0)
		if file.contains("nor_gl"):
			config.set_value("params", "compress/normal_map", 1)
		config.save(folder + file)
