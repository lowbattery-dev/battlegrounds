class_name PersonLook
extends Object
## The story's own people: models made from the library by art/soldier/people.py (characters/models/story_*),
## each shown as one mesh with one material.

const PATH := "res://characters/models/%s.res"
const SHADER := preload("res://characters/soldier/people.gdshader")
## Degrees each finger joint is bent in a hand that holds something.
const CURL := 52.0

static var _models := {}
static var _meshes := {}
static var _materials := {}


static func has(who: String) -> bool:
	return who != "" and ResourceLoader.exists(PATH % who)


static func model(who: String) -> SoldierModel:
	if not _models.has(who):
		_models[who] = load(PATH % who)
	return _models[who]


## The whole person at one level of detail.
static func mesh(who: String, level: int) -> ArrayMesh:
	var key := "%s %d" % [who, level]
	if not _meshes.has(key):
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, SoldierLook._join(model(who).meshes, ["body %d" % level, "head %d" % level] as Array[String]))
		out.surface_set_material(0, material(who))
		_meshes[key] = out
	return _meshes[key]


static func material(who: String) -> ShaderMaterial:
	if not _materials.has(who):
		var folder := "res://characters/models/%s/" % who
		var made := ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter(&"colour_map", load(folder + "colour.webp"))
		made.set_shader_parameter(&"normal_map", load(folder + "normal.webp"))
		made.set_shader_parameter(&"orm_map", load(folder + "orm.webp"))
		_materials[who] = made
	return _materials[who]


## Close the fingers, so that a gun is held and not balanced on flat hands.
static func close_hands(rig: SoldierRig) -> void:
	for s in 2:
		var side: String = SoldierRig.SIDES[s]
		var across := rig.hand_rest[s].x.normalized()
		for digit: String in MoveArms.DIGITS:
			for joint in 3:
				var bone := rig.skeleton.find_bone("%s_%02d_%s" % [digit, joint + 1, side])
				if bone < 0:
					continue
				var bend := CURL * (0.5 if digit == "thumb" else 1.0)
				rig.skeleton.set_bone_pose_rotation(bone, Quaternion(across, -deg_to_rad(bend)))
