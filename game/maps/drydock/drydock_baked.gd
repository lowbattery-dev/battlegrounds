class_name DrydockBaked
extends Object
## Building the yard's meshes corner by corner takes several seconds, so bake.gd keeps what was drawn
## in one scene. Loading it, the builders only make colliders. If a drawing script has changed since,
## the yard is built in full.

const PATH := "res://maps/drydock/baked.scn"
const DRAWN_BY: Array[String] = ["drydock", "drydock_kit", "drydock_ground", "drydock_hull", "drydock_quay",
		"drydock_sheds", "drydock_yard", "drydock_walls", "drydock_fittings", "drydock_scatter",
		"drydock_surf", "drydock_ship"]


static func stamp() -> String:
	var all := ""
	for file: String in DRAWN_BY:
		all += FileAccess.get_md5("res://maps/drydock/%s.gd" % file)
	return all.md5_text()


## The kept drawing, or null if there is none or it is out of date.
static func load_kept() -> Node3D:
	if not ResourceLoader.exists(PATH):
		return null
	var kept := (load(PATH) as PackedScene).instantiate() as Node3D
	if OS.has_feature("editor") and kept.get_meta(&"stamp", "") != stamp():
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
			var mesh := (view as MeshInstance3D).mesh
			mesh.surface_set_material(0, _material(view.get_meta(&"group")))
	return kept


static func _material(group: int) -> Material:
	match group:
		MapKit.Group.SHADE: return MapMaterials.of(MapMaterials.Kind.SHADE)
		MapKit.Group.GLOW: return MapMaterials.of(MapMaterials.Kind.GLOW)
		MapKit.Group.WIRE: return MapSurf.wire()
	return MapSurf.world()


## Keep what two kits have drawn. Call after their finish(), before the light is applied.
static func keep(kits: Array) -> Error:
	var holder := Node3D.new()
	holder.set_meta(&"stamp", stamp())
	for kit: Node in kits:
		for view: Node in kit.get_children():
			if not view is GeometryInstance3D:
				continue
			var copy := view.duplicate() as GeometryInstance3D
			if copy is MultiMeshInstance3D:
				# Its numbers ride on the node: see DrydockKit.finish.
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
	var error := ResourceSaver.save(packed, PATH, ResourceSaver.FLAG_COMPRESS)
	holder.free()
	return error
