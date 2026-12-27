extends SceneTree
## Tool: turns what the Blender gun scripts in art/guns made (build/guns/<id>/) into weapons/models/<id>.res.
## Named guns, or every gun found there:
## godot --headless --path game --script res://weapons/models/import_gun.gd -- ak47

const SKIN := preload("res://weapons/viewmodel/skin.gdshader")
const FOLDER := "res://weapons/models/"
const MOST_TRIANGLES := 32000
## Named points in gun.json that are simply a field of GunModel.
const POINTS: Array[String] = ["muzzle", "port", "breech", "load_point", "handle", "trigger_pivot", "grip"]

## Settings the first gun scripts gave for the old hands. The new ones are fitted to the metal instead.
const RETIRED: Array[String] = ["peep", "hold_offset", "hold_turn", "grip_offset", "grip_turn", "stock_wrist", "grip_radius"]


func _init() -> void:
	var source := ProjectSettings.globalize_path("res://").path_join("../build/guns").simplify_path()
	var ids := OS.get_cmdline_user_args()
	if ids.is_empty():
		ids = DirAccess.get_directories_at(source)
	var failed := 0
	for id in ids:
		failed += int(not _import(id, source.path_join(id)))
	quit(1 if failed > 0 else 0)


func _import(id: String, folder: String) -> bool:
	var about: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("gun.json")))
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(folder.path_join("model.glb"), state) != OK:
		push_error("%s: cannot read the model" % id)
		return false
	var model := GunModel.new()
	var total := 0
	var list := PackedStringArray()
	for gltf: GLTFMesh in state.meshes:
		var part := StringName(gltf.original_name if gltf.original_name else gltf.resource_name)
		var mesh := _light(gltf.mesh)
		model.parts[part] = mesh
		var count := 0
		for surface in mesh.get_surface_count():
			count += roundi(mesh.surface_get_array_index_len(surface) / 3.0)
		total += count
		list.append("%s %d" % [part, count])
	if not model.parts.has(&"body"):
		push_error("%s: a model needs a \"body\" part" % id)
		return false
	model.skin = _skin(id)
	if not _describe(id, model, about):
		return false
	fit_hands(model, folder.path_join("hands.json"))
	var error := ResourceSaver.save(model, FOLDER + id + ".res", ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("%s: could not save: %s" % [id, error_string(error)])
		return false
	print("%-14s %6d triangles  (%s)" % [id, total, ", ".join(list)])
	if total > MOST_TRIANGLES:
		push_warning("%s: over %d triangles" % [id, MOST_TRIANGLES])
	return true


## The same mesh with simpler copies for when it is small on screen, and no material of its own.
func _light(from: ImporterMesh) -> ArrayMesh:
	var mesh := ImporterMesh.new()
	for surface in from.get_surface_count():
		mesh.add_surface(from.get_surface_primitive_type(surface), from.get_surface_arrays(surface), [], {}, null,
				from.get_surface_name(surface), from.get_surface_format(surface))
	mesh.generate_lods(25.0, 60.0, [])
	return mesh.get_mesh()


func _skin(id: String) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = SKIN
	for map: String in ["colour", "normal", "orm"]:
		skin.set_shader_parameter(map + "_map", load(FOLDER + "%s/%s.webp" % [id, map]))
	return skin


## Where both hands hold the gun, finger by finger, as art/hands/fit.py worked it out.
static func fit_hands(model: GunModel, file: String) -> void:
	if not FileAccess.file_exists(file):
		return
	var fits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	for hold: String in fits:
		var w: Array = fits[hold].wrist
		var basis := Basis(Vector3(w[0], w[3], w[6]), Vector3(w[1], w[4], w[7]), Vector3(w[2], w[5], w[8])).orthonormalized()
		model.fits[StringName(hold)] = {"wrist": Transform3D(basis, Vector3(w[9], w[10], w[11])), "angles": fits[hold].angles}


func _describe(id: String, model: GunModel, about: Dictionary) -> bool:
	var points: Dictionary = about.points
	if not points.has("port"):
		model.port = Vector3.INF
	for key: String in points:
		var at := Vector3(points[key][0], points[key][1], points[key][2])
		if key in POINTS:
			model.set(key, at)
		elif key == "guard":
			model.support = at
		elif key == "sight_rear":
			model.sight_height = at.y
			model.rear_sight_z = at.z
		elif key == "sight_front":
			model.front_sight_z = at.z
		elif key.begins_with("hinge_"):
			model.hinges[StringName(key.trim_prefix("hinge_"))] = at
		else:
			push_error("%s: no use for a point called \"%s\"" % [id, key])
			return false
	for key: String in about:
		if key == "points" or key in RETIRED:
			continue
		var value: Variant = about[key]
		match key:
			"hold": value = GunModel.Hold[value]
			"feed": value = GunModel.Feed[value]
			"chamber": value = GunModel.Chamber[value]
		if value is Array:
			value = Vector3(value[0], value[1], value[2])
		if not key in model:
			push_error("%s: GunModel has no field \"%s\"" % [id, key])
			return false
		model.set(key, value)
	return true
