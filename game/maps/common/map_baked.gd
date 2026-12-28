class_name MapBaked
extends Object
## Building meshes corner by corner takes seconds, so map_bake.gd keeps what was drawn in the map's
## baked.scn. Loading it, the builders only make colliders. If a script that draws has changed since,
## the map is built in full. (Drydock has its own, drydock_baked.gd.)


static func stamp(folder: String) -> String:
	var all := ""
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			all += FileAccess.get_md5(folder + file)
	for file: String in ["common/map_kit", "common/site_kit", "common/surface_shade", "drydock/drydock_kit"]:
		all += FileAccess.get_md5("res://maps/%s.gd" % file)
	return all.md5_text()


## The kept drawing, or null if there is none or it is out of date.
static func load_kept(folder: String) -> Node3D:
	var path := folder + "baked.scn"
	if not ResourceLoader.exists(path):
		return null
	var kept := (load(path) as PackedScene).instantiate() as Node3D
	if OS.has_feature("editor") and kept.get_meta(&"stamp", "") != stamp(folder):
		kept.free()
		return null
	for view: Node in kept.get_children():
		if view is MultiMeshInstance3D:
			# Without a model's name it is the grass.
			var model: StringName = view.get_meta(&"model", &"")
			var many := (view as MultiMeshInstance3D).multimesh
			many.mesh = MapKit._tuft_mesh() if model == &"" else MapModels.mesh(model)
			many.buffer = view.get_meta(&"numbers")
		elif view is MeshInstance3D:
			(view as MeshInstance3D).mesh.surface_set_material(0, _material(view.get_meta(&"group")))
	return kept


## What the map told its walls' material about doors, ways and stains, as the shading of the
## corners asks for them.
static func setting(walls: ShaderMaterial) -> Dictionary:
	var made := {}
	for name: String in ["doors", "paths", "stains"]:
		var list: Variant = walls.get_shader_parameter(name)
		if list == null:
			continue
		var count: Variant = walls.get_shader_parameter(name.trim_suffix("s") + "_count")
		var kept: Variant = list.slice(0, count if count != null else 0)
		made[name] = PackedVector4Array(kept) if name == "paths" else PackedVector3Array(kept)
	return made


static func _material(group: int) -> Material:
	match group:
		MapKit.Group.SHADE: return MapMaterials.of(MapMaterials.Kind.SHADE)
		MapKit.Group.GLOW: return MapMaterials.of(MapMaterials.Kind.GLOW)
		MapKit.Group.WIRE: return MapSurf.wire()
	return MapSurf.world()


## Keep what the kits have drawn. Call after their finish(), before the light is applied.
static func keep(folder: String, kits: Array) -> Error:
	var holder := Node3D.new()
	holder.set_meta(&"stamp", stamp(folder))
	for kit: Node in kits:
		for view: Node in kit.get_children():
			if not view is GeometryInstance3D:
				continue
			var copy := view.duplicate() as GeometryInstance3D
			if copy is MultiMeshInstance3D:
				var old := (view as MultiMeshInstance3D).multimesh
				var many := MultiMesh.new()
				many.transform_format = old.transform_format
				many.use_colors = old.use_colors
				many.instance_count = old.instance_count
				(copy as MultiMeshInstance3D).multimesh = many
			else:
				var mesh := (view as MeshInstance3D).mesh.duplicate() as ArrayMesh
				mesh.surface_set_material(0, null)
				(copy as MeshInstance3D).mesh = mesh
			holder.add_child(copy)
			copy.owner = holder
	var packed := PackedScene.new()
	packed.pack(holder)
	var error := ResourceSaver.save(packed, folder + "baked.scn", ResourceSaver.FLAG_COMPRESS)
	holder.free()
	return error
