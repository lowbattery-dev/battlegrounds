extends Object
## A gun put together for showing: every part and everything mounted on it, under the studio's soft
## boxes. The workshop's big picture, the small ones in the lists and the soldier in the lobby all use it.

const SKIN := preload("res://ui/lobby/studio_gun.gdshader")
const AttachModels := preload("res://weapons/attachments/attach_models.gd")
const MODELS := "res://weapons/models/%s.res"
## The left hand is not part of the gun on show, and the loose round is only held while loading.
const HIDDEN_PARTS: Array[StringName] = [&"left_hand", &"round"]
## Things the hands bring to the gun only while loading.
const HIDDEN_MOUNTS: Array[StringName] = [&"ub_round", &"loader"]

static var _skins := {}


## The path of a gun's model, or nothing if it has not been made yet.
static func path_of(id: StringName) -> String:
	var path := MODELS % id
	return path if ResourceLoader.exists(path) else ""


## Fill holder with the model's parts, centred on it. Returns the box round them.
static func dress(holder: Node3D, model: GunModel) -> AABB:
	for old in holder.get_children():
		holder.remove_child(old)
		old.queue_free()
	var box := AABB()
	for item: Array in pieces(model):
		var part := MeshInstance3D.new()
		part.mesh = item[0]
		part.material_override = skin_of(item[1])
		part.transform = item[2]
		holder.add_child(part)
		var round_it: AABB = part.transform * part.mesh.get_aabb()
		box = round_it if box.size == Vector3.ZERO else box.merge(round_it)
	holder.position = -box.get_center()
	return box


## Every piece of a gun as [mesh, the model whose surface it wears, where].
static func pieces(model: GunModel) -> Array:
	var out := []
	for key: StringName in model.parts:
		if model.parts[key] != null and key not in HIDDEN_PARTS:
			out.append([model.parts[key], model, Transform3D.IDENTITY])
	for item: Dictionary in model.mounted:
		if item.part not in HIDDEN_MOUNTS:
			out.append([item.mesh, item.model, item.at])
	if model.twin:
		for i in out.size():
			out.append([out[i][0], out[i][1], Transform3D(Basis.IDENTITY, AttachModels.TWIN) * (out[i][2] as Transform3D)])
	return out


static func skin_of(model: GunModel) -> ShaderMaterial:
	if _skins.has(model.skin):
		return _skins[model.skin]
	var made := ShaderMaterial.new()
	made.shader = SKIN
	var textured := model.skin as ShaderMaterial
	if textured and textured.get_shader_parameter(&"colour_map") != null:
		for map: StringName in [&"colour_map", &"normal_map", &"orm_map"]:
			made.set_shader_parameter(map, textured.get_shader_parameter(map))
	else:
		made.set_shader_parameter(&"painted", true)
	_skins[model.skin] = made
	return made


## Lets go of the materials, so the engine can free the textures.
static func release() -> void:
	_skins.clear()


## The air of a picture of its own: nothing behind, and a soft roll-off of the brightest glints.
## The lamps are in the gun's shader.
static func air(viewport: SubViewport, exposure: float = 1.0) -> void:
	var surroundings := Environment.new()
	surroundings.background_mode = Environment.BG_CLEAR_COLOR
	surroundings.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	surroundings.tonemap_exposure = exposure
	var world := WorldEnvironment.new()
	world.environment = surroundings
	viewport.add_child(world)
