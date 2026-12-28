class_name MapLettering
extends Object
## Everything lettered on a map (as DrydockSigns does for Drydock): stencils, names, numbers and warnings. Each word is painted once,
## in the game's own lettering and worn, into one picture (by bake.gd), and every place that wears it
## is a flat piece of that picture. All of it is one draw call.

const WIDE := 1024
## Height of the lettering in the picture, and of the row it sits in.
const INK := 56
const ROW := 72


## Paint the sheet. Needs a real window: the lettering is drawn by the graphics card.
static func paint(host: Node, words: Array, folder: String) -> void:
	var font := Type.sign()
	var places := {}
	var at := Vector2i.ZERO
	for word: Array in words:
		var string: String = word[1]
		if places.has(string):
			continue
		var long := ceili(font.get_string_size(string, HORIZONTAL_ALIGNMENT_LEFT, -1, INK).x) + 12
		if at.x + long > WIDE:
			at = Vector2i(0, at.y + ROW)
		places[string] = Rect2i(at, Vector2i(long, ROW))
		at.x += long
	var size := Vector2i(WIDE, nearest_po2(at.y + ROW))
	var view := SubViewport.new()
	view.size = size
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var board := Control.new()
	board.size = size
	board.draw.connect(func() -> void:
		for string: String in places:
			var spot: Rect2i = places[string]
			board.draw_string(font, Vector2(spot.position.x + 6, spot.position.y + ROW - 14), string, HORIZONTAL_ALIGNMENT_LEFT, -1, INK, Color.WHITE))
	view.add_child(board)
	host.add_child(view)
	for i in 4:
		await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	view.queue_free()
	_wear(picture)
	print("signs ", places.size(), " words, ", size, " ", error_string(picture.save_png(ProjectSettings.globalize_path(folder + "signs.png"))))
	var index := Resource.new()
	index.set_meta(&"places", places)
	index.set_meta(&"size", size)
	ResourceSaver.save(index, folder + "signs.res")


## Weather gets at paint: thin patches and small nicks.
static func _wear(picture: Image) -> void:
	var patches := FastNoiseLite.new()
	patches.seed = 9
	patches.frequency = 0.05
	var nicks := FastNoiseLite.new()
	nicks.seed = 12
	nicks.frequency = 0.22
	for y in picture.get_height():
		for x in picture.get_width():
			var colour := picture.get_pixel(x, y)
			var thin := smoothstep(0.05, 0.55, patches.get_noise_2d(x, y)) * 0.45
			var chip := smoothstep(0.32, 0.45, nicks.get_noise_2d(x, y)) * 0.8
			colour = Color(1, 1, 1, colour.a * (1.0 - maxf(thin, chip)))
			picture.set_pixel(x, y, colour)


static func hang(map: Node3D, words: Array, folder: String) -> void:
	if not ResourceLoader.exists(folder + "signs.res") or not ResourceLoader.exists(folder + "signs.png"):
		return
	var index := load(folder + "signs.res")
	var places: Dictionary = index.get_meta(&"places")
	var size := Vector2(index.get_meta(&"size") as Vector2i)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	for word: Array in words:
		if not places.has(word[1]):
			continue
		var xf: Transform3D = word[0]
		var spot: Rect2i = places[word[1]]
		# Capitals are about seven tenths of the lettering size.
		var scale: float = word[2] / (INK * 0.7)
		var half := Vector2(spot.size) * scale * 0.5
		var from := Vector2(spot.position) / size
		var to := Vector2(spot.end) / size
		var lift := xf.basis.z * 0.004
		var corners := [[Vector3(-half.x, half.y, 0), from], [Vector3(half.x, half.y, 0), Vector2(to.x, from.y)],
				[Vector3(half.x, -half.y, 0), to], [Vector3(-half.x, -half.y, 0), Vector2(from.x, to.y)]]
		for i: int in [0, 1, 2, 0, 2, 3]:
			points.append(xf * (corners[i][0] as Vector3) + lift)
			normals.append(xf.basis.z.normalized())
			colors.append(word[3])
			uvs.append(corners[i][1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = load("res://art/world/sign.gdshader")
	material.set_shader_parameter(&"sheet", load(folder + "signs.png"))
	mesh.surface_set_material(0, material)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(view)
