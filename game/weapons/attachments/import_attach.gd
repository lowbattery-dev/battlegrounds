extends SceneTree
## Tool: turns what art/guns/attachments/make.py baked (build/attachments/<name>/) into
## weapons/attachments/models/<name>.res. A GunModel: its parts, its skin, and its named points as hinges.
## godot --headless --path game --script res://weapons/attachments/import_attach.gd

const SKIN := preload("res://weapons/viewmodel/skin.gdshader")
const FOLDER := "res://weapons/attachments/models/"
## Its pictures stay under this name.
const SHEET := "extras"


func _init() -> void:
	var source := ProjectSettings.globalize_path("res://").path_join("../build/attachments").simplify_path()
	var names := OS.get_cmdline_user_args()
	if names.is_empty():
		names = DirAccess.get_directories_at(source)
	for name in names:
		_import(name, source.path_join(name))
	quit()


func _import(name: String, folder: String) -> void:
	var about: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("gun.json")))
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(folder.path_join("model.glb"), state) != OK:
		push_error("%s: cannot read the model" % name)
		return
	var model := GunModel.new()
	var total := 0
	for gltf: GLTFMesh in state.meshes:
		var part := StringName(gltf.original_name if gltf.original_name else gltf.resource_name)
		var from: ImporterMesh = gltf.mesh
		var made := ImporterMesh.new()
		for surface in from.get_surface_count():
			made.add_surface(from.get_surface_primitive_type(surface), from.get_surface_arrays(surface), [], {}, null,
					from.get_surface_name(surface), from.get_surface_format(surface))
		made.generate_lods(25.0, 60.0, [])
		model.parts[part] = made.get_mesh()
		total += roundi(model.parts[part].surface_get_array_index_len(0) / 3.0)
	var skin := ShaderMaterial.new()
	skin.shader = SKIN
	for map: String in ["colour", "normal", "orm"]:
		skin.set_shader_parameter(map + "_map", load(FOLDER + "%s/%s.webp" % [name, map]))
	model.skin = skin
	for key: String in about.points:
		var at: Array = about.points[key]
		model.hinges[StringName(key)] = Vector3(at[0], at[1], at[2])
	if name == SHEET:
		_hand_out(model)
	else:
		_save(model, name)
	print("%-18s %6d triangles" % [name, total])


## The common sheet holds many things: each part and point is named "thing__part". Every thing gets a
## model of its own, and all of them share the one skin.
func _hand_out(sheet: GunModel) -> void:
	var things := {}
	for from: Array in [[sheet.parts, false], [sheet.hinges, true]]:
		for key: StringName in from[0]:
			var names := String(key).split("__")
			if not things.has(names[0]):
				var model := GunModel.new()
				model.skin = sheet.skin
				things[names[0]] = model
			var into: Dictionary = things[names[0]].hinges if from[1] else things[names[0]].parts
			into[StringName(names[1])] = from[0][key]
	for thing: String in things:
		_save(things[thing], thing)


func _save(model: GunModel, name: String) -> void:
	ResourceSaver.save(model, FOLDER + name + ".res", ResourceSaver.FLAG_COMPRESS)
