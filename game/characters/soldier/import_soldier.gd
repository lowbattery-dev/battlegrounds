extends SceneTree
## Turns the raw model written by art/soldier/build.py into the resource the game loads.
## Run: godot --headless --path game --script res://characters/soldier/import_soldier.gd -- <work dir>

const SIDES: Array[String] = ["lantern", "corvane"]


func _init() -> void:
	var work := OS.get_cmdline_user_args()[0]
	for side in SIDES:
		var folder := work.path_join(side)
		if FileAccess.file_exists(folder.path_join("model.json")):
			_import(folder, side)
	quit()


func _import(folder: String, side: String) -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("model.json")))
	var blob := FileAccess.get_file_as_bytes(folder.path_join("model.bin"))
	var model := SoldierModel.new()
	model.bones = PackedStringArray(meta.bones)
	model.parents = PackedInt32Array(meta.parents)
	for joint: Array in meta.joints:
		model.joints.append(Vector3(joint[0], joint[1], joint[2]))
	model.right_hand = _frame(meta.hands.r)
	model.left_hand = _frame(meta.hands.l)
	for entry: Dictionary in meta.meshes:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var floats := func(key: String) -> PackedFloat32Array:
			var at: int = int(entry[key][0])
			return blob.slice(at, at + int(entry[key][1]) * 4).to_float32_array()
		var ints := func(key: String) -> PackedInt32Array:
			var at: int = int(entry[key][0])
			return blob.slice(at, at + int(entry[key][1]) * 4).to_int32_array()
		arrays[Mesh.ARRAY_VERTEX] = _vectors(floats.call("pos"))
		arrays[Mesh.ARRAY_NORMAL] = _vectors(floats.call("nrm"))
		var coords: PackedFloat32Array = floats.call("uv")
		var uv := PackedVector2Array()
		uv.resize(coords.size() / 2)
		for i in uv.size():
			uv[i] = Vector2(coords[i * 2], coords[i * 2 + 1])
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TANGENT] = floats.call("tan")
		arrays[Mesh.ARRAY_BONES] = ints.call("bones")
		arrays[Mesh.ARRAY_WEIGHTS] = floats.call("weights")
		arrays[Mesh.ARRAY_INDEX] = ints.call("index")
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		model.meshes["%s %d" % [entry.group, int(entry.level)]] = mesh
	ResourceSaver.save(model, "res://characters/models/%s.res" % side, ResourceSaver.FLAG_COMPRESS)
	print("imported ", side)


func _vectors(values: PackedFloat32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(values.size() / 3)
	for i in out.size():
		out[i] = Vector3(values[i * 3], values[i * 3 + 1], values[i * 3 + 2])
	return out


## Rows of the file are the frame's x, y and z.
func _frame(rows: Array) -> Basis:
	return Basis(Vector3(rows[0][0], rows[0][1], rows[0][2]), Vector3(rows[1][0], rows[1][1], rows[1][2]),
			Vector3(rows[2][0], rows[2][1], rows[2][2]))
