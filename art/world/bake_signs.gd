## Renders every sign in game/maps/common/map_signs.gd into game/art/world/signs.png:
## the words are drawn once with the game's own lettering, then each is painted, faded,
## stained and chipped here. It needs a window, so it is not run headless:
##   godot --position 4000,4000 --path game -s ../art/world/bake_signs.gd
## Then import: godot --headless --path game --import
extends SceneTree

const CREAM := Color("ddd6bf")
const WHITE := Color("d9d7cc")
const GREEN := Color("2b3b2e")
const BLACK := Color("1f2224")
const RED := Color("8c2f24")
const BLUE := Color("28465f")
const INK := Color("26292a")
const YELLOW := Color("c9a337")
const BARE := Color("77756f")
const RUST := Color("6a3c22")

var _fine := FastNoiseLite.new()
var _broad := FastNoiseLite.new()
var _random := RandomNumberGenerator.new()


func _init() -> void:
	_fine.seed = 12
	_fine.frequency = 0.09
	_fine.fractal_octaves = 4
	_broad.seed = 31
	_broad.frequency = 0.012
	_broad.fractal_octaves = 4
	_random.seed = 7
	_run()


func _run() -> void:
	var view := SubViewport.new()
	view.size = MapSigns.SHEET
	view.transparent_bg = false
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(MapSigns.SHEET)
	view.add_child(black)
	var pen := Control.new()
	pen.size = Vector2(MapSigns.SHEET)
	pen.draw.connect(_write.bind(pen))
	view.add_child(pen)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var mask := view.get_texture().get_image()
	mask.convert(Image.FORMAT_RGBA8)
	var sheet := Image.create(MapSigns.SHEET.x, MapSigns.SHEET.y, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.3, 0.3, 0.28, 0.0))
	for name: String in MapSigns.LIST:
		_paint(sheet, mask, name, MapSigns.rects()[name])
	sheet.save_png("res://art/world/signs.png")
	_import_settings()
	print("signs baked")
	Type.release()
	quit()


## Draws every word in white on black: where the paint goes. Red marks the second paint.
func _write(pen: Control) -> void:
	var font := Type.sign()
	for name: String in MapSigns.LIST:
		var entry: Array = MapSigns.LIST[name]
		var box := Rect2(MapSigns.rects()[name])
		match entry[2]:
			"lane":
				_fit(pen, font, "LANE", Rect2(box.position + Vector2(20, 18), Vector2(100, 26)))
				_fit(pen, font, entry[3], Rect2(box.position + Vector2(20, 48), Vector2(100, 70)))
				pen.draw_rect(Rect2(box.position + Vector2(140, 26), Vector2(4, 84)), Color.WHITE)
				_fit(pen, font, entry[4], Rect2(box.position + Vector2(166, 30), Vector2(box.size.x - 190, 78)))
			"paper":
				_fit(pen, font, "RANGE SCORES", Rect2(box.position + Vector2(14, 14), Vector2(box.size.x - 28, 24)))
				for i in 8:
					var y := 56.0 + i * 29.0
					pen.draw_rect(Rect2(box.position + Vector2(14, y + 22), Vector2(box.size.x - 28, 1)), Color.WHITE)
					_fit(pen, Type.number(), "%d    %02d    %d" % [i + 1, 27 - (i * 7) % 11, 180 + (i * 53) % 90], Rect2(box.position + Vector2(20, y), Vector2(box.size.x - 40, 17)))
				pen.draw_rect(Rect2(box.position + Vector2(70, 50), Vector2(1, 236)), Color.WHITE)
			"rules":
				_fit(pen, font, "RANGE RULES", Rect2(box.position + Vector2(20, 20), Vector2(box.size.x - 40, 40)))
				pen.draw_rect(Rect2(box.position + Vector2(20, 70), Vector2(box.size.x - 40, 3)), Color.WHITE)
				var rules := ["TREAT EVERY WEAPON AS LOADED", "MUZZLE POINTS DOWN RANGE", "FINGER OFF THE TRIGGER",
						"EYES AND EARS AT ALL TIMES", "CEASE FIRE ON THE WHISTLE", "NO ONE FORWARD OF THE LINE", "COLLECT YOUR BRASS"]
				for i in rules.size():
					_fit(pen, Type.label(), "%d.  %s" % [i + 1, rules[i]], Rect2(box.position + Vector2(22, 88 + i * 38), Vector2(box.size.x - 44, 20)), false)
			"target", "gong":
				pass
			_:
				var lines: Array = entry[3]
				var total := 0.0
				var stencil: bool = entry[2] in ["white", "yellow", "ink"]
				# Painted boards keep a clear margin round the words.
				var scale := 1.0 if stencil else 0.84
				for line: Array in lines:
					total += line[1] * scale
				var gaps := lines.size() - 1
				var gap := box.size.y * 0.07
				var y := box.position.y + (box.size.y - total * box.size.y - gap * gaps) * 0.5
				if entry[2] == "aid":
					y = box.position.y + box.size.y * 0.74
				var margin := box.size.x * (0.02 if entry[2] in ["white", "yellow", "ink"] else 0.085)
				for line: Array in lines:
					var high: float = line[1] * box.size.y * scale
					_fit(pen, font, line[0], Rect2(box.position.x + margin, y, box.size.x - margin * 2.0, high))
					y += high + gap


## One line of capitals, so high, squeezed to fit, in the middle of the box.
func _fit(pen: Control, font: Font, words: String, box: Rect2, centred: bool = true) -> void:
	# Capitals of this face stand a little over 0.7 of the font size.
	var size := int(box.size.y / 0.715)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var squeeze := minf(1.0, box.size.x / maxf(wide, 1.0))
	var x := box.position.x + ((box.size.x - wide * squeeze) * 0.5 if centred else 0.0)
	pen.draw_set_transform(Vector2(x, box.position.y + box.size.y), 0.0, Vector2(squeeze, 1.0))
	pen.draw_string(font, Vector2.ZERO, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)
	pen.draw_set_transform(Vector2.ZERO)


func _paint(sheet: Image, mask: Image, name: String, box: Rect2i) -> void:
	var kind: String = MapSigns.LIST[name][2]
	var w := box.size.x
	var h := box.size.y
	var shift := Vector2(_random.randf() * 4000.0, _random.randf() * 4000.0)
	# Where the screws go, and where bullets or stones have taken paint off.
	var knocks: Array[Vector3] = []
	for i in _random.randi_range(2, 6):
		knocks.append(Vector3(_random.randf() * w, _random.randf() * h, _random.randf_range(1.5, 4.5)))
	for y in h:
		for x in w:
			var ink := mask.get_pixel(box.position.x + x, box.position.y + y).r
			var fine := _fine.get_noise_2d(x + shift.x, y + shift.y)
			var broad := _broad.get_noise_2d(x + shift.x, y + shift.y)
			var edge := float(mini(mini(x, w - 1 - x), mini(y, h - 1 - y)))
			var out: Color
			match kind:
				"white", "yellow", "ink":
					var paint := WHITE if kind == "white" else (YELLOW if kind == "yellow" else INK)
					# Stencil bridges, overspray thinning and wear from boots and weather.
					var a := ink
					if h >= 60 and posmod(x - w / 2, maxi(int(h * 0.42), 24)) < 3:
						a *= 0.15
					a *= clampf(0.93 + fine * 0.9 + broad * 0.6, 0.0, 1.0)
					a *= 1.0 - smoothstep(0.12, 0.34, _fine.get_noise_2d(x * 2.3 + shift.y, y * 2.3)) * 0.8
					out = Color(paint.r, paint.g, paint.b, a * 0.92)
					out = out.darkened(clampf(broad * 0.3, 0.0, 0.2))
				"target":
					out = _target(x, y, w, h, fine, broad)
				"gong":
					out = _gong(x, y, w, h, fine, broad)
				_:
					out = _board(kind, ink, x, y, w, h, edge, fine, broad, shift)
					for knock: Vector3 in knocks:
						var d := Vector2(x - knock.x, y - knock.y).length() + fine * 3.0
						if d < knock.z and kind != "paper" and kind != "rules":
							out = BARE.darkened(0.45) if d < knock.z * 0.5 else BARE
					out.a = 1.0
			sheet.set_pixel(box.position.x + x, box.position.y + y, out)
	# Let the colour run a little past each piece, so far-off copies keep clean edges.
	if kind not in ["white", "yellow", "ink"]:
		for y in range(-3, h + 3):
			for x in [-3, -2, -1, w, w + 1, w + 2]:
				sheet.set_pixel(box.position.x + x, box.position.y + y, sheet.get_pixel(box.position.x + clampi(x, 0, w - 1), box.position.y + clampi(y, 0, h - 1)))
		for x in w:
			for y in [-3, -2, -1, h, h + 1, h + 2]:
				sheet.set_pixel(box.position.x + x, box.position.y + y, sheet.get_pixel(box.position.x + x, box.position.y + clampi(y, 0, h - 1)))


## A painted board or enamel plate: ground, border, letters, then age.
func _board(kind: String, ink: float, x: int, y: int, w: int, h: int, edge: float, fine: float, broad: float, shift: Vector2) -> Color:
	var ground: Color = {"lane": BLACK, "black": BLACK, "green": GREEN, "red": RED, "blue": BLUE, "plate": WHITE,
			"aid": Color("2e5a3f"), "paper": Color("d6d0bc"), "rules": Color("d3cebd")}[kind]
	var letters := CREAM
	if kind == "plate" or kind == "paper" or kind == "rules":
		letters = INK
	var col := ground
	var enamel := kind in ["red", "blue", "plate", "aid"]
	var paper := kind == "paper" or kind == "rules"
	# A line round the edge, as a sign writer would.
	var inset := int(h * 0.055) + 3
	if not paper and edge >= inset and edge < inset + maxi(2, h / 60):
		col = letters
		col = col.lerp(ground, clampf(0.25 - fine, 0.0, 0.7))
	if kind == "aid":
		var c := Vector2(x - w * 0.5, y - h * 0.4)
		var arm := w * 0.1
		var reach := w * 0.3
		if (absf(c.x) < arm and absf(c.y) < reach) or (absf(c.y) < arm and absf(c.x) < reach):
			col = CREAM
	if ink > 0.0:
		var thin := clampf(0.95 + fine * 0.5 + minf(broad, 0.0) * 0.5, 0.0, 1.0)
		col = col.lerp(letters, ink * thin)
	if paper:
		col = col.darkened(clampf(broad * 0.25 + fine * 0.08, 0.0, 0.16))
		col = col.lerp(Color("8a7248"), clampf(_broad.get_noise_2d(x * 3.0 + shift.y, y * 3.0) * 1.6 - 0.45, 0.0, 0.35))
		return col
	# Brush marks, sun fading in patches.
	var brush := _fine.get_noise_2d(x * 0.12 + shift.x, y * 2.2)
	col = col.lightened(clampf(brush * 0.07 + broad * 0.12, 0.0, 0.14)).darkened(clampf(-broad * 0.18, 0.0, 0.14))
	col = col.lerp(Color(0.55, 0.53, 0.48), clampf(broad * 0.2 + 0.03, 0.0, 0.12))
	# Rain streaks run down from the top edge.
	var streak := _fine.get_noise_2d(x * 1.3 + shift.y, y * 0.06)
	col = col.lerp(Color(0.16, 0.12, 0.08), clampf(streak * 1.3 - 0.12, 0.0, 0.45) * (1.0 - float(y) / h * 0.75))
	# Grime gathers along the edges and bottom.
	col = col.lerp(Color(0.2, 0.17, 0.12), clampf(1.0 - edge / 22.0 + fine, 0.0, 1.0) * 0.4)
	col = col.lerp(Color(0.33, 0.28, 0.2), smoothstep(0.75, 1.0, float(y) / h) * 0.25)
	# Paint chipped off the edges and in a few spots, rusty on enamel.
	var chip := (1.0 - edge / (10.0 if h > 100 else 6.0)) * 0.55 + fine * 0.75 + broad * 0.25
	var spot := _fine.get_noise_2d(x * 0.8 + shift.y, y * 0.8 + shift.x) + broad * 0.3
	if chip > 0.62 or spot > 0.6:
		var under := RUST if enamel else Color("6d5a41")
		var deep := chip > 0.78 or spot > 0.66
		col = under.lerp(BARE, 0.3 if enamel else 0.0) if deep else col.lerp(under, 0.7)
	elif enamel and chip > 0.45:
		col = col.lerp(RUST, (chip - 0.45) * 3.0)
	# A screw near each corner, with a rust run under it.
	if kind != "lane" or true:
		var reach := maxi(5, mini(w, h) / 14)
		for cx: int in [reach + 2, w - reach - 3]:
			for cy: int in [reach + 2, h - reach - 3]:
				var d := Vector2(x - cx, y - cy).length()
				var r := maxf(2.5, mini(w, h) / 48.0)
				if d < r:
					col = Color("8a877c").darkened(clampf((y - cy) / r * 0.4 + 0.1, 0.0, 0.6))
					if absf((x - cx) + (y - cy)) < 1.2:
						col = Color("2a2723")
				elif d < r + 1.5:
					col = col.darkened(0.45)
				elif y > cy and absf(x - cx) < r * 0.8 and y - cy < r * 9.0:
					col = col.lerp(RUST, (1.0 - (y - cy) / (r * 9.0)) * clampf(0.35 + fine, 0.0, 0.5))
	return col


## White paint over steel, gone to bare metal and lead splashes where rounds have struck.
func _target(x: int, y: int, w: int, h: int, fine: float, broad: float) -> Color:
	var col := Color("a8a598")
	col = col.darkened(clampf(-broad * 0.25 + fine * 0.1, 0.0, 0.2))
	# Metres of the figure: the picture spans 0.8 wide and 1.4 tall, its top at 1.82.
	var at := Vector2((float(x) / w - 0.5) * 0.8, 1.82 - float(y) / h * 1.4)
	var streak := _fine.get_noise_2d(x * 1.1 + 900.0, y * 0.05)
	col = col.lerp(Color("6b5034"), clampf(streak * 1.2 - 0.2, 0.0, 0.4))
	# Faint scoring rings, stencilled in red long ago.
	for ring: Array in [[Vector2(0, 1.3), 0.135], [Vector2(0, 1.3), 0.062], [Vector2(0, 1.65), 0.05]]:
		var d: float = absf(at.distance_to(ring[0]) - ring[1])
		if d < 0.009:
			col = col.lerp(Color("7a2a1e"), clampf(0.95 + fine, 0.0, 1.0))
	# Splashes: clustered round the middle and the head.
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i in 70:
		var hit := Vector2(random.randfn(0.0, 0.085), random.randfn(1.31, 0.14))
		if i % 6 == 0:
			hit = Vector2(random.randfn(0.0, 0.045), random.randfn(1.65, 0.055))
		var size := random.randf_range(0.007, 0.017)
		var delta := at - hit
		if absf(delta.x) > size * 3.5 or absf(delta.y) > size * 3.5:
			continue
		var d := delta.length() * (1.0 + 0.45 * sin(delta.angle() * 7.0 + i * 2.0) + fine * 0.6)
		if d < size * 0.45:
			col = Color("47443f")
		elif d < size:
			col = Color("8c897f").darkened(clampf(delta.y / size * 0.25, 0.0, 0.3))
		elif d < size * 2.3:
			# Grey lead dust thrown outwards in rays.
			var ray := maxf(sin(delta.angle() * 11.0 + i), 0.0)
			col = col.lerp(Color("66635c"), ray * (1.0 - (d - size) / (size * 1.3)) * 0.8)
	var rust := _fine.get_noise_2d(x * 0.7 + 300.0, y * 0.7) + broad * 0.6
	if rust > 0.3:
		col = col.lerp(RUST, clampf((rust - 0.3) * 3.5, 0.0, 0.85))
	col.a = 1.0
	return col


## A hanging plate: white paint, an orange centre, struck many times.
func _gong(x: int, y: int, w: int, h: int, fine: float, broad: float) -> Color:
	var at := Vector2(float(x) / w - 0.5, float(y) / h - 0.5)
	var r := at.length()
	var col := Color("cfccc0")
	if r < 0.17 + fine * 0.012:
		col = Color("b4561f")
	elif absf(r - 0.33) < 0.018:
		col = Color("b4561f").lerp(col, 0.2)
	col = col.darkened(clampf(-broad * 0.25 + fine * 0.12, 0.0, 0.2))
	var random := RandomNumberGenerator.new()
	random.seed = 9
	for i in 42:
		var hit := Vector2(random.randfn(0.0, 0.17), random.randfn(0.02, 0.17))
		var size := random.randf_range(0.012, 0.03)
		var d := (at - hit).length() * (1.0 + 0.4 * sin((at - hit).angle() * 7.0 + i))
		if d < size * 0.45:
			col = Color("47443f")
		elif d < size:
			col = Color("8c897f")
		elif d < size * 2.0:
			col = col.lerp(Color("66635c"), maxf(sin((at - hit).angle() * 9.0 + i), 0.0) * 0.6)
	col = col.lerp(RUST, clampf((r - 0.42) * 8.0 + fine * 1.4, 0.0, 0.85) * (1.0 if r > 0.34 else 0.0))
	col.a = 1.0
	return col


## The sheet is kept compressed in video memory, with smaller copies for far off.
func _import_settings() -> void:
	var path := "res://art/world/signs.png.import"
	var config := ConfigFile.new()
	config.load(path)
	config.set_value("remap", "importer", "texture")
	config.set_value("remap", "type", "CompressedTexture2D")
	config.set_value("params", "compress/mode", 2)
	config.set_value("params", "compress/high_quality", true)
	config.set_value("params", "mipmaps/generate", true)
	config.set_value("params", "detect_3d/compress_to", 0)
	config.set_value("params", "process/fix_alpha_border", true)
	config.save(path)
