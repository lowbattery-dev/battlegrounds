class_name SoldierGun
extends Node3D
## A gun as another soldier carries it: everything in one mesh and one draw, at three levels of detail.
## Only while a magazine is out or an action is worked are the moving parts drawn apart.

const LEVELS: Array[int] = [6000, 1800, 550]
const RANGES: Array[float] = [0.0, 12.0, 30.0, 0.0]
const MOVING: Array[StringName] = [&"magazine", &"bolt", &"handle", &"pump"]
const AttachModels := preload("res://weapons/attachments/attach_models.gd")
const MADE := "res://characters/guns/"

static var _cache := {}
static var _skins := {}

var model: GunModel
var _whole: Array[MeshInstance3D] = []
var _rest: MeshInstance3D
var _moving: Dictionary[StringName, MeshInstance3D] = {}
var _split := false


func take(of: GunModel) -> void:
	model = of
	for child in get_children():
		child.queue_free()
	_whole.clear()
	_moving.clear()
	_rest = null
	_split = false
	# The gun itself is cut ahead of time. What is mounted on it is added as it is.
	var made := _meshes(of.plain if of.plain else of)
	for level in made.whole.size():
		_whole.append(_instance(made.whole[level], RANGES[level], RANGES[level + 1]))
	if of.plain:
		add_child(AttachModels.world_parts(of))


func _instance(mesh: Mesh, from: float, to: float) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.visibility_range_begin = from
	out.visibility_range_end = to
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(out)
	return out


## Move the magazine by "magazine", run the pump back by "pump" metres and the bolt by "bolt" (0 to 1).
func work(magazine: Vector3, magazine_shown: bool, pump: float, bolt: float) -> void:
	var apart := magazine != Vector3.ZERO or not magazine_shown or pump > 0.0 or bolt > 0.0
	if apart and _rest == null:
		var made := _meshes(model.plain if model.plain else model)
		if made.rest:
			_rest = _instance(made.rest, 0.0, 0.0)
		for part in MOVING:
			if made.parts.has(part):
				_moving[part] = _instance(made.parts[part], 0.0, 0.0)
	if _rest == null:
		return
	if apart != _split:
		_split = apart
		for one in _whole:
			one.visible = not apart
		_rest.visible = apart
		for one: MeshInstance3D in _moving.values():
			one.visible = apart
	if not apart:
		return
	var back := model.handle_pull * bolt
	for part in _moving:
		match part:
			&"magazine":
				_moving[part].position = magazine
				_moving[part].visible = magazine_shown
			&"pump":
				_moving[part].position = Vector3(0.0, 0.0, pump)
			_:
				_moving[part].position = back


## The made-up meshes of a gun. build_guns.gd writes them to disk, so that none are made during play;
## a gun it has not seen is made here and kept.
static func _meshes(of: GunModel) -> Dictionary:
	if _cache.has(of):
		return _cache[of]
	var saved := MADE + of.resource_path.get_file()
	if ResourceLoader.exists(saved):
		var made := load(saved) as SoldierGunMeshes
		if made and made.points == _points(of):
			var skin := _skin_of(of)
			var parts := {}
			for part in made.parts:
				parts[part] = _dressed(made.parts[part], skin)
			_cache[of] = {"whole": made.whole.map(_dressed.bind(skin)), "rest": _dressed(made.rest, skin), "parts": parts}
			return _cache[of]
	_cache[of] = make(of)
	return _cache[of]


static func _dressed(mesh: ArrayMesh, skin: Material) -> ArrayMesh:
	if mesh and skin:
		mesh.surface_set_material(0, skin)
	return mesh


## Changes whenever the gun is remodelled.
static func _points(of: GunModel) -> int:
	var count := 0
	for part in of.parts:
		count += (of.parts[part] as ArrayMesh).surface_get_array_len(0)
	return count


static func make(of: GunModel) -> Dictionary:
	var out := {"whole": [], "rest": null, "parts": {}}
	var all: Array[StringName] = []
	var rest: Array[StringName] = []
	for part in of.parts:
		# A loose cartridge is not part of the gun as carried.
		if part == &"round":
			continue
		all.append(part)
		if part in MOVING:
			out.parts[part] = _merge(of, [part] as Array[StringName], [LEVELS[1]])[0]
		else:
			rest.append(part)
	if all.is_empty():
		var stand_in := BoxMesh.new()
		stand_in.size = Vector3(0.045, 0.09, 0.6)
		out.whole = [stand_in, stand_in, stand_in]
	else:
		out.whole = _merge(of, all, LEVELS)
		if not rest.is_empty():
			out.rest = _merge(of, rest, [LEVELS[1]])[0]
	return out


## The gun's own surface, held down a little: seen small and in full sun, bare steel reads as silver.
static func _skin_of(of: GunModel) -> Material:
	var shared := of.world_skin()
	if shared == null:
		return null
	if not _skins.has(of):
		var made := shared.duplicate() as ORMMaterial3D
		made.albedo_color = Color(0.68, 0.68, 0.7)
		made.metallic_specular = 0.3
		_skins[of] = made
	return _skins[of]


## The named parts as one mesh, once for each triangle budget.
static func _merge(of: GunModel, names: Array[StringName], budgets: Array) -> Array:
	var tool := SurfaceTool.new()
	for part in names:
		tool.append_from(of.parts[part], 0, Transform3D.IDENTITY)
	var joined := tool.commit()
	var arrays := joined.surface_get_arrays(0)
	var material := _skin_of(of)
	if material == null:
		var plain := StandardMaterial3D.new()
		plain.vertex_color_use_as_albedo = true
		plain.roughness = 0.6
		material = plain
	var cutter := ImporterMesh.new()
	cutter.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	cutter.generate_lods(80.0, 60.0, [])
	var cuts: Array[PackedInt32Array] = [arrays[Mesh.ARRAY_INDEX]]
	for i in cutter.get_surface_lod_count(0):
		cuts.append(cutter.get_surface_lod_indices(0, i))
	var out := []
	for budget: int in budgets:
		var chosen := cuts[cuts.size() - 1]
		for cut in cuts:
			if cut.size() <= budget * 3:
				chosen = cut
				break
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _only_used(arrays, chosen))
		mesh.surface_set_material(0, material)
		out.append(mesh)
	return out


## Drop the points a coarse index no longer uses.
static func _only_used(arrays: Array, index: PackedInt32Array) -> Array:
	var new_of := PackedInt32Array()
	new_of.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	new_of.fill(-1)
	var old: PackedInt32Array = []
	var out_index := PackedInt32Array()
	out_index.resize(index.size())
	for i in index.size():
		var v := index[i]
		if new_of[v] < 0:
			new_of[v] = old.size()
			old.append(v)
		out_index[i] = new_of[v]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_TANGENT]:
		if arrays[slot] == null:
			continue
		var source = arrays[slot]
		var each := 4 if slot == Mesh.ARRAY_TANGENT else 1
		var made = source.duplicate()
		made.resize(old.size() * each)
		for i in old.size():
			for k in each:
				made[i * each + k] = source[old[i] * each + k]
		out[slot] = made
	out[Mesh.ARRAY_INDEX] = out_index
	return out


## The box round the gun, for when it lies on the ground.
func bounds() -> AABB:
	return _whole[0].mesh.get_aabb()


func coarse_mesh() -> Mesh:
	return _whole[1].mesh
