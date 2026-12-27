class_name SoldierLook
extends Object
## The soldiers' meshes and materials, loaded once and shared. A soldier is one mesh made of the body,
## one of three heads and one of two packs, so each costs a single draw.

const SIDES: Array[String] = ["lantern", "corvane"]
const HEADS: Array[String] = ["head_a", "head_b", "head_c"]
const PACKS: Array[String] = ["pack_0", "pack_1"]
const RIMS: Array[float] = [0.12, 0.2, 0.4]

static var _models := {}
static var _materials := {}
static var _meshes := {}


static func model(side: String) -> SoldierModel:
	if not _models.has(side):
		_models[side] = load("res://characters/models/%s.res" % side)
	return _models[side]


static func material(side: String, level: int = 0) -> Material:
	var key := "%s %d" % [side, level]
	if not _materials.has(key):
		var folder := "res://characters/models/%s/" % side
		var made := ORMMaterial3D.new()
		made.albedo_texture = load(folder + "colour.webp")
		made.orm_texture = load(folder + "orm.webp")
		made.ao_enabled = true
		made.normal_enabled = true
		made.normal_texture = load(folder + "normal.webp")
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		# A thin light round the edges lifts a soldier off a dark wall.
		made.rim_enabled = true
		# Stronger on the coarser levels: the further off, the more an outline is worth.
		made.rim = RIMS[level]
		made.rim_tint = 0.6
		_materials[key] = made
	return _materials[key]


## The whole soldier at one level of detail; without a head when the camera is inside it.
static func mesh(side: String, head: int, pack: int, level: int, headless: bool = false) -> ArrayMesh:
	var key := "%s %d %d %d %s" % [side, head, pack, level, headless]
	if not _meshes.has(key):
		var parts := model(side).meshes
		var names: Array[String] = ["body %d" % level]
		if not headless:
			names.append("%s %d" % [HEADS[head], level])
			names.append("%s %d" % [PACKS[pack], level])
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _join(parts, names))
		out.surface_set_material(0, material(side, level))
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
