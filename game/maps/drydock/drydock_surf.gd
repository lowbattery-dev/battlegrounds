class_name DrydockSurf
extends Object
## Drydock's own surfaces (brick, old plaster, block, sheet metal, doors, patched tarmac, glass and
## printed paper) and the things from art/yard/props. art/drydock/build_surfaces.gd and build_props.py
## make them. The shared surfaces come first, so a layer number says which set it is from.

enum { BRICK = MapSurf.COUNT, BRICK_OLD, PLASTER_OLD, PLASTER, BLOCK, SHEET, DOOR, SHUTTER, PATCH, TIMBER, GLASS, PAPER, COUNT }

const DIR := "res://art/yard/"
## How many times each is laid where a shared surface is laid once (2 m), from the size of what is in it.
const SCALE := [2.0, 1.4, 0.8, 1.0, 1.25, 1.15, 0.9, 1.0, 0.6, 1.0, 0.7, 1.0]
const METAL := {SHEET: 0.35, DOOR: 0.25, SHUTTER: 0.3, GLASS: 0.65}
## The things, by the name they go by in the yard ("yd_" + name).
const THINGS: Array[String] = ["window_wide", "window_square", "window_narrow", "shutter_door", "aircon",
		"fuse_cabinet", "power_box", "door_lamp", "caged_lamp", "tube_light", "hanging_lamp", "desk_lamp",
		"desk", "drawers", "chair", "tyre", "gas_bottle", "trash_bag", "carton", "bin", "wall_clock",
		"hand_truck", "radio", "extinguisher"]
## Things from the shared set that the yard lights in its own way.
const SHARED: Array[String] = ["crate"]

static var _made: Array[ShaderMaterial] = []


## Call before anything is built or loaded: the kit asks for things by name.
static func register() -> void:
	_made.clear()
	for name: String in THINGS:
		var scene := (load(DIR + "props/" + name + ".glb") as PackedScene).instantiate()
		var found: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		MapModels.register("yd_" + name, _lit(found.mesh))
		scene.free()
	for name: String in SHARED:
		MapModels.register("yd_" + name, _lit(MapModels.mesh(name)))
	DrydockScatter.register()


## A copy of a mesh that takes the yard's baked light like the walls do.
static func _lit(from: Mesh) -> Mesh:
	var mesh := from.duplicate() as Mesh
	for i in mesh.get_surface_count():
		var was := from.surface_get_material(i) as BaseMaterial3D
		var material := material_for(was.albedo_texture if was else null,
				was.normal_texture if was else null, was.roughness_texture if was else null)
		mesh.surface_set_material(i, material)
	return mesh


static func material_for(albedo: Texture2D, normal: Texture2D, arm: Texture2D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://maps/drydock/drydock_prop.gdshader")
	if albedo:
		material.set_shader_parameter(&"albedo_tex", albedo)
	if normal:
		material.set_shader_parameter(&"normal_tex", normal)
	if arm:
		material.set_shader_parameter(&"arm_tex", arm)
	_made.append(material)
	return material


## After the light is applied: give the walls' material these surfaces and the things the light.
static func dress(map: Node3D, light_path: String) -> void:
	var yard := _yard_material(map)
	if yard == null:
		return
	var metal := PackedFloat32Array()
	metal.resize(COUNT)
	for layer: int in MapSurf.METAL:
		metal[layer] = MapSurf.METAL[layer]
	for layer: int in METAL:
		metal[layer] = METAL[layer]
	yard.set_shader_parameter(&"metal_of", metal)
	yard.set_shader_parameter(&"yard_albedo", load(DIR + "yard_albedo.webp"))
	yard.set_shader_parameter(&"yard_normal", load(DIR + "yard_normal.webp"))
	yard.set_shader_parameter(&"yard_scale", PackedFloat32Array(SCALE))
	for material in _made:
		for name: StringName in [&"light_volume", &"light_from", &"light_span"]:
			material.set_shader_parameter(name, yard.get_shader_parameter(name))
	_untint(map, load(light_path) as DrydockLight)


## The light pass dims whatever stands out of the sky, for things with no baked light. Ours have it.
static func _untint(map: Node3D, light: DrydockLight) -> void:
	for view: Node in map.find_children("*", "MultiMeshInstance3D", true, false):
		var many := (view as MultiMeshInstance3D).multimesh
		if not str(view.get_meta(&"model", "")).begins_with("yd_") or not many.use_colors:
			continue
		for i in many.instance_count:
			var at := many.get_instance_transform(i).origin + Vector3.UP * 0.6
			var tone := many.get_instance_color(i) / lerpf(0.5, 1.0, light.sky_at(at))
			tone.a = 1.0
			many.set_instance_color(i, tone)


static func _yard_material(map: Node3D) -> ShaderMaterial:
	for view: Node in map.find_children("*", "MeshInstance3D", true, false):
		var mesh := (view as MeshInstance3D).mesh
		for i in mesh.get_surface_count() if mesh else 0:
			var material := mesh.surface_get_material(i) as ShaderMaterial
			if material and material.shader.resource_path.ends_with("drydock.gdshader"):
				return material
	return null
