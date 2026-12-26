## Turns what terrain.py wrote into one resource: the hills cut into sectors (so that what
## is behind the camera is not drawn) with their pictures compressed for the graphics chip.
##   godot --headless --path game -s ../art/land/pack.gd -- <raw folder> <recipe>
extends SceneTree

const SECTORS := 6


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var from: String = args[0]
	var area := FileAccess.get_file_as_bytes(from + "/area.f32").to_float32_array()
	var floats := FileAccess.get_file_as_bytes(from + "/points.f32").to_float32_array()
	var tris := FileAccess.get_file_as_bytes(from + "/triangles.i32").to_int32_array()
	var points := PackedVector3Array()
	points.resize(floats.size() / 3)
	for i in points.size():
		points[i] = Vector3(floats[i * 3], floats[i * 3 + 1], floats[i * 3 + 2])
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for t in range(0, tris.size(), 3):
		var a := points[tris[t]]
		var face := (points[tris[t + 2]] - a).cross(points[tris[t + 1]] - a)
		for k in 3:
			normals[tris[t + k]] += face
	var sectors: Array = []
	for s in SECTORS:
		sectors.append([])
	for t in range(0, tris.size(), 3):
		var mid := (points[tris[t]] + points[tris[t + 1]] + points[tris[t + 2]]) / 3.0
		var s := int(fposmod(atan2(mid.z + 30.0, mid.x), TAU) / TAU * SECTORS) % SECTORS
		# Godot shows the side that winds clockwise; make it the upper one.
		var order := [0, 1, 2]
		var face := (points[tris[t + 2]] - points[tris[t]]).cross(points[tris[t + 1]] - points[tris[t]])
		if face.y < 0.0:
			order = [0, 2, 1]
		for k: int in order:
			(sectors[s] as Array).append(tris[t + k])
	var mesh := ArrayMesh.new()
	var meshes: Array[ArrayMesh] = []
	for s in SECTORS:
		var indices: Array = sectors[s]
		if indices.is_empty():
			continue
		var map := {}
		var p := PackedVector3Array()
		var n := PackedVector3Array()
		var index := PackedInt32Array()
		for i: int in indices:
			if not map.has(i):
				map[i] = p.size()
				p.append(points[i])
				n.append(normals[i].normalized() * (1.0 if normals[i].y >= 0.0 else -1.0))
			index.append(map[i])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = p
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_INDEX] = index
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		meshes.append(mesh)
	var hills := Resource.new()
	hills.set_meta(&"meshes", meshes)
	hills.set_meta(&"area", Vector4(area[0], area[1], area[2], area[3]))
	for name: String in ["albedo", "normal"]:
		var image := Image.create_from_data(int(area[4]), int(area[5]), false, Image.FORMAT_RGBA8,
				FileAccess.get_file_as_bytes(from + "/" + name + ".rgba"))
		image.generate_mipmaps()
		if name == "albedo":
			image.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_GENERIC)
		else:
			image.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_GENERIC)
		hills.set_meta(StringName(name), ImageTexture.create_from_image(image))
	var path := "res://land/hills_%s.res" % args[1]
	print("saved ", path, " ", ResourceSaver.save(hills, path, ResourceSaver.FLAG_COMPRESS), " triangles ", tris.size() / 3)
	quit()
