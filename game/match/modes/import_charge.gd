extends SceneTree
## Tool: turns what art/modes/charge.py made into match/modes/charge.res.
## godot --headless --path game --script res://match/modes/import_charge.gd -- <the work folder's "charge">

const SKIN := preload("res://weapons/viewmodel/skin.gdshader")
const FOLDER := "res://match/modes/"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var source := args[0] if not args.is_empty() else ProjectSettings.globalize_path("res://").path_join("../build/modes/charge").simplify_path()
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(source.path_join("model.glb"), state) != OK:
		push_error("cannot read the model")
		quit(1)
		return
	var model := GunModel.new()
	for gltf: GLTFMesh in state.meshes:
		var from := gltf.mesh
		var mesh := ImporterMesh.new()
		for surface in from.get_surface_count():
			mesh.add_surface(from.get_surface_primitive_type(surface), from.get_surface_arrays(surface), [], {}, null,
					from.get_surface_name(surface), from.get_surface_format(surface))
		mesh.generate_lods(25.0, 60.0, [])
		var made := mesh.get_mesh()
		model.parts[&"body"] = made
		print("triangles ", made.surface_get_array_index_len(0) / 3)
	var skin := ShaderMaterial.new()
	skin.shader = SKIN
	for map: String in ["colour", "normal", "orm"]:
		skin.set_shader_parameter(map + "_map", load(FOLDER + "charge/%s.webp" % map))
	model.skin = skin
	print("save ", error_string(ResourceSaver.save(model, FOLDER + "charge.res", ResourceSaver.FLAG_COMPRESS)))
	quit()
