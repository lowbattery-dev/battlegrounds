## Packs Drydock's own wall, roof, door and ground surfaces from the CC0 photographs into two texture
## arrays, the same way art/world/build_surfaces.gd packs the shared ones, and draws the two pictures no
## photograph gives: dirty window glass and printed papers. Run from the repo root, then import:
##   godot --headless --path game -s ../art/drydock/build_surfaces.gd -- --src=../downloads
extends SceneTree

const OUT := "res://art/yard/"
const SIZE := 1024
const COLUMNS := 6
## Photograph, how much of its own hue stays, contrast. The order is DrydockSurf's, from BRICK on.
const LAYERS := [
	["red_brick_03", 1.0, 1.0], ["worn_brick_wall", 0.8, 0.95], ["worn_plaster_wall", 0.85, 0.85],
	["painted_plaster_wall", 0.5, 1.5], ["concrete_pavement", 0.6, 1.0], ["worn_corrugated_iron", 0.7, 0.85],
	["rusty_painted_metal", 0.8, 0.75], ["rusted_shutter", 0.75, 0.75], ["road_damaged", 0.6, 1.0],
	["wood_shutter", 0.8, 0.85], ["*glass", 1.0, 1.0], ["*paper", 1.0, 1.0],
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
		var name: String = layer[0]
		if name == "*glass":
			albedos.append(_glass())
			normals.append(_flat_normal(albedos[-1], 0.012))
		elif name == "*paper":
			albedos.append(_paper())
			normals.append(_flat_normal(albedos[-1], 0.004))
		else:
			var at := "%s/polyhaven/textures/%s/%s_" % [_src, name, name]
			var old := FileAccess.file_exists(at + "diff.jpg")
			var colour := _image(at + ("diff.jpg" if old else "diff_1k.jpg"))
			var arm := _image(at + ("arm.jpg" if old else "arm_1k.jpg"))
			var normal := _image(at + ("nor.jpg" if old else "nor_gl_1k.jpg"))
			albedos.append(_albedo(colour, arm, layer[1], layer[2]))
			normals.append(_normal(normal, arm))
		print("packed ", name)
	_save_array(albedos, "yard_albedo.webp")
	_save_array(normals, "yard_normal.webp")
	quit()


func _image(path: String) -> Image:
	var image := Image.load_from_file(path)
	image.convert(Image.FORMAT_RGBA8)
	if image.get_width() != SIZE or image.get_height() != SIZE:
		image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	return image


## Half grey is "the vertex colour unchanged". Alpha keeps the roughness, in fewer steps.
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
	var rough := arm.get_data()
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
	return Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, data)


## Normal in alpha and green, the photograph's own corner shade in blue and red.
func _normal(normal: Image, arm: Image) -> Image:
	var data := normal.get_data()
	var shade := arm.get_data()
	for i in range(0, data.size(), 4):
		data[i + 3] = data[i]
		data[i] = shade[i]
		data[i + 2] = shade[i]
	return Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, data)


func _noise(seed: int, frequency: float) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = frequency
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(SIZE, SIZE)
	image.convert(Image.FORMAT_L8)
	return image


## A window pane nobody has washed: smears, rain runs, dust in the corners. Alpha is roughness, low
## where the glass is still clear so that it shines.
func _glass() -> Image:
	var smear := _noise(71, 0.004).get_data()
	var runs := _noise(72, 0.02)
	runs.resize(SIZE, SIZE / 12, Image.INTERPOLATE_BILINEAR)
	runs.resize(SIZE, SIZE, Image.INTERPOLATE_BILINEAR)
	var streak := runs.get_data()
	var speck := _noise(73, 0.09).get_data()
	var data := PackedByteArray()
	data.resize(SIZE * SIZE * 4)
	for i in SIZE * SIZE:
		var dirt := clampf((smear[i] / 255.0 - 0.42) * 2.4, 0.0, 1.0)
		var run := clampf((streak[i] / 255.0 - 0.55) * 4.0, 0.0, 1.0)
		var dot := clampf((speck[i] / 255.0 - 0.66) * 5.0, 0.0, 1.0)
		var tone := clampf(0.42 + dirt * 0.3 + run * 0.14 + dot * 0.2, 0.0, 1.0)
		data[i * 4] = int(tone * 255.0)
		data[i * 4 + 1] = int(tone * 0.99 * 255.0)
		data[i * 4 + 2] = int(tone * 0.95 * 255.0)
		data[i * 4 + 3] = int(clampf(0.1 + dirt * 0.55 + dot * 0.3, 0.0, 1.0) * 255.0)
	return Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, data)


## Four by four printed sheets: a heading, lines of small print, tables, a chart, a stamp.
func _paper() -> Image:
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var random := RandomNumberGenerator.new()
	random.seed = 55
	var ink := Color(0.12, 0.12, 0.13)
	for row in 4:
		for column in 4:
			var cell := Rect2i(column * 256, row * 256, 256, 256)
			var paper: Color = [Color(0.56, 0.55, 0.5), Color(0.53, 0.5, 0.42), Color(0.55, 0.55, 0.53), Color(0.5, 0.45, 0.33)][random.randi() % 4]
			image.fill_rect(cell, paper)
			var x0 := cell.position.x + 22
			var y := cell.position.y + 20
			_words(image, random, x0, y, 190, 11, ink)
			y += 24
			var kind := random.randi() % 4
			while y < cell.end.y - 56:
				if kind == 1 and y > cell.position.y + 80 and y < cell.position.y + 90:
					# A table of hours and weights.
					for k in 6:
						image.fill_rect(Rect2i(x0, y + k * 18, 210, 2), ink)
						if k < 5:
							for c in 4:
								_words(image, random, x0 + 4 + c * 53, y + k * 18 + 6, 40, 5, ink)
					for c in 5:
						image.fill_rect(Rect2i(x0 + c * 52, y, 2, 92), ink)
					y += 100
				elif kind == 2 and y > cell.position.y + 70 and y < cell.position.y + 80:
					# A sketch of a hull section.
					var from := Vector2(x0 + 10, y + 20)
					for k in 90:
						var t := k / 89.0
						var p := from + Vector2(t * 180.0, sin(t * PI) * 62.0)
						image.fill_rect(Rect2i(int(p.x), int(p.y), 3, 3), ink)
					image.fill_rect(Rect2i(x0 + 10, y + 20, 184, 2), ink)
					for k in 5:
						image.fill_rect(Rect2i(x0 + 40 + k * 32, y + 20, 2, int(sin((k + 1) / 6.0 * PI) * 58.0)), ink)
					y += 104
				else:
					_words(image, random, x0, y, random.randi_range(120, 212), 6, ink)
					y += 14 if random.randf() > 0.12 else 30
			# A rubber stamp and a signature.
			var red := Color(0.42, 0.12, 0.09) if random.randf() < 0.6 else Color(0.12, 0.16, 0.36)
			var at := Vector2i(cell.position.x + random.randi_range(120, 180), cell.end.y - 50)
			for k in 2:
				image.fill_rect(Rect2i(at.x, at.y + k * 30, 62, 3), red)
				image.fill_rect(Rect2i(at.x + k * 59, at.y, 3, 33), red)
			_words(image, random, at.x + 8, at.y + 12, 48, 9, red)
			var pen := Vector2(x0 + 6, cell.end.y - 30)
			for k in 60:
				pen += Vector2(1.4, sin(k * 0.7) * 3.0 + random.randf_range(-2.0, 2.0))
				image.fill_rect(Rect2i(int(pen.x), int(pen.y), 2, 2), Color(0.1, 0.12, 0.3))
	var data := image.get_data()
	for i in range(0, data.size(), 4):
		data[i + 3] = 230
	return Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, data)


## A line of print seen from a step away: short dark words with gaps.
func _words(image: Image, random: RandomNumberGenerator, x: int, y: int, wide: int, tall: int, ink: Color) -> void:
	var at := x
	while at < x + wide:
		var long := random.randi_range(tall, tall * 5)
		long = mini(long, x + wide - at)
		var letter := at
		while letter < at + long:
			var w := maxi(2, tall / 2 + random.randi_range(-1, 1))
			var high := tall if random.randf() < 0.35 else maxi(2, tall * 7 / 10)
			image.fill_rect(Rect2i(letter, y + tall - high, maxi(1, w - 1), high), ink.lerp(Color(0.5, 0.49, 0.45), random.randf() * 0.35))
			letter += w
		at += long + tall


## Bumps for the drawn pictures: glass is a little wavy, paper hardly at all.
func _flat_normal(albedo: Image, wave: float) -> Image:
	var bumps := _noise(91, 0.006).get_data()
	var data := PackedByteArray()
	data.resize(SIZE * SIZE * 4)
	for y in SIZE:
		for x in SIZE:
			var i := y * SIZE + x
			var dx := (bumps[y * SIZE + (x + 8) % SIZE] - bumps[i]) / 255.0
			var dy := (bumps[((y + 8) % SIZE) * SIZE + x] - bumps[i]) / 255.0
			data[i * 4] = 255
			data[i * 4 + 1] = clampi(int(127.5 + dy * wave * 4000.0), 0, 255)
			data[i * 4 + 2] = 255
			data[i * 4 + 3] = clampi(int(127.5 - dx * wave * 4000.0), 0, 255)
	return Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, data)


## All layers side by side in one picture. Godot cuts it into a compressed texture array on import.
func _save_array(images: Array[Image], file: String) -> void:
	var rows := ceili(images.size() / float(COLUMNS))
	var sheet := Image.create(SIZE * COLUMNS, SIZE * rows, false, Image.FORMAT_RGBA8)
	for i in images.size():
		sheet.blit_rect(images[i], Rect2i(0, 0, SIZE, SIZE), Vector2i(i % COLUMNS, i / COLUMNS) * SIZE)
	sheet.save_webp(OUT + file, true, 0.9)
	var config := ConfigFile.new()
	config.load(OUT + file + ".import")
	config.set_value("remap", "importer", "2d_array_texture")
	config.set_value("remap", "type", "CompressedTexture2DArray")
	config.set_value("params", "compress/mode", 2)
	config.set_value("params", "mipmaps/generate", true)
	config.set_value("params", "slices/horizontal", COLUMNS)
	config.set_value("params", "slices/vertical", rows)
	config.save(OUT + file + ".import")
