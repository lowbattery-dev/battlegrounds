extends SceneTree
## Cuts every gun down for soldiers to carry and saves the result, because doing it during play takes
## most of a second a gun. Run again after any gun has been remodelled:
## godot --headless --path game --script res://characters/soldier/build_guns.gd


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(SoldierGun.MADE)
	var made := 0
	for file in DirAccess.get_files_at("res://weapons/models"):
		if not file.ends_with(".res"):
			continue
		var model := load("res://weapons/models/" + file) as GunModel
		if model == null or model.parts.is_empty():
			continue
		var cut := SoldierGun.make(model)
		var out := SoldierGunMeshes.new()
		out.points = SoldierGun._points(model)
		for mesh: ArrayMesh in cut.whole:
			out.whole.append(_bare(mesh))
		out.rest = _bare(cut.rest)
		for part: StringName in cut.parts:
			out.parts[part] = _bare(cut.parts[part])
		ResourceSaver.save(out, SoldierGun.MADE + file, ResourceSaver.FLAG_COMPRESS)
		made += 1
	print("made ", made, " guns")
	quit()


## Without its surface, which belongs to the gun and is put back on loading.
func _bare(mesh: ArrayMesh) -> ArrayMesh:
	if mesh:
		mesh.surface_set_material(0, null)
	return mesh
