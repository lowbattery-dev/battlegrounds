class_name DrydockBaked
extends Object
## Building the yard's meshes corner by corner takes several seconds, so bake.gd keeps what was drawn
## in one scene. Loading it, the builders only make colliders. If a drawing script has changed since,
## the yard is built in full. The kept walls also carry, corner by corner, what their shader reads
## there (maps/common/surface_shade.gd).

const PATH := "res://maps/drydock/baked.scn"
const DRAWN_BY: Array[String] = ["drydock", "drydock_kit", "drydock_ground", "drydock_hull", "drydock_quay",
		"drydock_sheds", "drydock_yard", "drydock_walls", "drydock_fittings", "drydock_scatter",
		"drydock_surf", "drydock_ship"]
## Where hands and shoulders have polished paint and wood: the doors (x, z, floor).
const DOORS: Array[Vector2] = [Vector2(-17.4, 10.0), Vector2(-10.6, 10.0), Vector2(-20.0, 15.0), Vector2(-8.0, 13.0), Vector2(1.0, 10.0),
		Vector2(-6.0, 13.0), Vector2(8.0, 12.8), Vector2(12.9, 10.0), Vector2(18.7, 10.0), Vector2(10.5, 12.2), Vector2(21.0, 16.0)]
## The ways people walk, worn smooth: from and to.
const PATHS: Array[Vector4] = [Vector4(-27.0, -15.6, 27.0, -15.4), Vector4(-27.0, 8.2, 27.0, 8.6), Vector4(-26.0, -15.0, -25.0, 8.0),
		Vector4(26.0, -15.0, 25.0, 8.0), Vector4(-18.0, 15.5, -8.0, 13.0), Vector4(-6.0, 13.0, 8.0, 12.8), Vector4(10.5, 12.2, 21.0, 16.0)]
## Where oil has soaked in: x, z and how far across.
const STAINS: Array[Vector3] = [Vector3(-20.2, -15.9, 1.3), Vector3(-2.4, -11.4, 1.1), Vector3(4.4, -18.9, 0.9), Vector3(-25.2, 15.4, 1.8),
		Vector3(22.0, -18.6, 1.4), Vector3(9.2, 9.0, 0.8), Vector3(17.2, 13.6, 0.9), Vector3(-11.0, 18.8, 1.0), Vector3(-2.6, 8.6, 0.7)]


static func stamp() -> String:
	var all := ""
	for file: String in DRAWN_BY:
		all += FileAccess.get_md5("res://maps/drydock/%s.gd" % file)
	all += FileAccess.get_md5("res://maps/common/surface_shade.gd")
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


## The places that wear the floor and walls, as the shading asks for them.
static func _setting() -> Dictionary:
	var doors := PackedVector3Array()
	for door in DOORS:
		doors.append(Vector3(door.x, door.y, 0.0))
	return {"doors": doors, "paths": PackedVector4Array(PATHS), "stains": PackedVector3Array(STAINS)}


## Once the yard's walls wear their material: the joints, the tube, and the values at the corners
## of anything that was drawn afresh.
static func shade(map: Node3D) -> void:
	var walls := DrydockSurf._yard_material(map)
	if walls == null:
		return
	walls.set_shader_parameter(&"slabs", Vector4(-40.0, -30.0, 40.0, 30.0))
	walls.set_shader_parameter(&"slab_levels", 1.6)
	walls.set_shader_parameter(&"tube", Vector4(-17.0, 2.6, 11.7, 7.0))
	SurfaceShade.dress(map, walls, _setting())


## For bake.gd: work the values into the kept drawing.
static func keep_shading() -> Error:
	return SurfaceShade.keep(PATH, _setting())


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
