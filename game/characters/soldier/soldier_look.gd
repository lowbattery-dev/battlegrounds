class_name SoldierLook
extends Object
## The soldiers' meshes and materials, loaded once and shared. Each is a person from Microsoft's
## library (art/soldier/people.py): one mesh, one material, so each costs a single draw.

const SIDES: Array[String] = ["lantern", "corvane"]
## Who fights for each side, told apart by their outline: Lantern in helmets, Corvane in a visor, a
## beret and a cap.
const TEAMS: Dictionary[String, Array] = {
	"lantern": ["lantern_1", "lantern_2", "lantern_3"],
	"corvane": ["corvane_1", "corvane_2", "corvane_3"],
}
const PERSON := "res://characters/models/%s.res"
const PEOPLE := preload("res://characters/soldier/people.gdshader")
const WEAVE := "res://characters/models/weave_normal.webp"
## Stronger on the coarser levels: the further off, the more an outline is worth.
const RIMS: Array[float] = [0.12, 0.22, 0.42]

static var _models := {}
static var _materials := {}
static var _meshes := {}


static func person(who: String) -> SoldierModel:
	if not _models.has(who):
		_models[who] = load(PERSON % who)
	return _models[who]


## One material a person and level. Close up (the lobby) the weave of the cloth is laid over, and the
## material is made new, so that its large pictures go when its wearer does.
static func material(who: String, level: int = 0, close: bool = false) -> ShaderMaterial:
	var key := "%s %d" % [who, level]
	if not close and _materials.has(key):
		return _materials[key]
	var folder := "res://characters/models/%s/" % who
	var made := ShaderMaterial.new()
	made.shader = PEOPLE
	made.set_shader_parameter(&"colour_map", load(folder + "colour.webp"))
	made.set_shader_parameter(&"normal_map", load(folder + "normal.webp"))
	made.set_shader_parameter(&"orm_map", load(folder + "orm.webp"))
	made.set_shader_parameter(&"rim", RIMS[level])
	if close:
		made.set_shader_parameter(&"weave_map", load(WEAVE))
		made.set_shader_parameter(&"weave", 0.55)
	else:
		_materials[key] = made
	return made


## The whole person at one level of detail; without the head when the camera is inside it.
static func mesh(who: String, level: int, headless: bool = false) -> ArrayMesh:
	var key := "%s %d %s" % [who, level, headless]
	if not _meshes.has(key):
		var names: Array[String] = ["body %d" % level]
		if not headless:
			names.append("head %d" % level)
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _join(person(who).meshes, names))
		out.surface_set_material(0, material(who, level))
		_meshes[key] = out
	return _meshes[key]


static func _join(parts: Dictionary, names: Array[String]) -> Array:
	var out := (parts[names[0]] as ArrayMesh).surface_get_arrays(0)
	for i in range(1, names.size()):
		var more := (parts[names[i]] as ArrayMesh).surface_get_arrays(0)
		var base := (out[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var index: PackedInt32Array = more[Mesh.ARRAY_INDEX]
		for j in index.size():
			index[j] += base
		for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV,
				Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			var all = out[slot]
			all.append_array(more[slot])
			out[slot] = all
		var joined: PackedInt32Array = out[Mesh.ARRAY_INDEX]
		joined.append_array(index)
		out[Mesh.ARRAY_INDEX] = joined
	return out

