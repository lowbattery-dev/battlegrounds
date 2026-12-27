extends Node3D
## One gun on screen: its parts, all placed in gun space.

const Rest := preload("res://weapons/viewmodel/rest.gd")
## See fx/muzzle_flash.gd: things in the hands are on a layer that the flash's lamp skips.
const HELD_LAYER := 2
const GLASS := preload("res://weapons/attachments/glass.gdshader")
const GLASS_ON_TOP := 100
## Parts that are not simply drawn where they were modelled.
const SPECIAL_PARTS: Array[StringName] = [&"round"]

var model: GunModel
var rest: Rest
var parts := {}
var _strings: Array[MeshInstance3D] = []
var _material: Material


## "material" is for guns without a photo surface of their own, and for the crossbow's string.
func setup(gun_model: GunModel, material: Material) -> void:
	model = gun_model
	rest = Rest.new(model)
	_material = material
	var skin := model.skin if model.skin else material
	for part: StringName in model.parts:
		if part not in SPECIAL_PARTS:
			parts[part] = _mesh(model.parts[part], self, skin)
	if model.parts.has(&"round"):
		parts[&"round"] = _mesh(model.parts[&"round"], self, skin)
		parts[&"round2"] = _mesh(model.parts[&"round"], self, skin)
	if model.feed == GunModel.Feed.STRING:
		_build_string()
	for item: Dictionary in model.mounted:
		_add_mounted(item)
	if not model.optic.is_empty():
		_build_glass()


## An attachment's part hangs on the gun part it rides. A part the gun does not have (the tube of a
## launcher, say) gets an empty holder of that name, which the animations move like any other.
func _add_mounted(item: Dictionary) -> void:
	var on: StringName = item.part
	if not parts.has(on):
		var holder := Node3D.new()
		add_child(holder)
		parts[on] = holder
	var skin := (item.model as GunModel).skin
	var node := _mesh(item.mesh, parts[on], skin if skin else _material)
	node.transform = item.at


func _build_glass() -> void:
	var pane := QuadMesh.new()
	pane.size = model.optic.size
	var glass := ShaderMaterial.new()
	glass.shader = GLASS
	glass.set_shader_parameter(&"mark", 0 if model.optic.kind == &"red_dot" else 1)
	glass.set_shader_parameter(&"round_window", model.optic.round)
	# Last of all the see-through things, or a painted target or a sign behind it wipes the mark out.
	glass.render_priority = GLASS_ON_TOP
	_mesh(pane, parts[&"body"], glass).position = model.optic.at


func _mesh(mesh: Mesh, parent: Node3D, skin: Material = _material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = skin
	node.layers = HELD_LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Drawn with its own field of view, so the camera must not cull it by the world's.
	node.extra_cull_margin = 2.0
	parent.add_child(node)
	return node


func set_part(part: StringName, at: Transform3D, shown: bool) -> void:
	var node: Node3D = parts.get(part)
	if node:
		node.transform = at
		node.visible = shown


## The crossbow's string: two thin cords from the limb tips to where the bolt sits.
func _build_string() -> void:
	var cord := BoxMesh.new()
	cord.size = Vector3.ONE
	var colour := PackedColorArray()
	var tool := SurfaceTool.new()
	tool.create_from(cord, 0)
	var arrays := tool.commit_to_arrays()
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	colour.resize(count)
	colour.fill(Color("8a8266"))
	var uvs := PackedVector2Array()
	uvs.resize(count)
	uvs.fill(Vector2(0.0, 0.8))
	arrays[Mesh.ARRAY_COLOR] = colour
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for i in 2:
		_strings.append(_mesh(mesh, self))


## drawn is 0 for a slack, fired string and 1 for one held at the catch.
func set_string(drawn: float) -> void:
	if _strings.is_empty():
		return
	var full: Vector3 = model.hinges.get(&"nock", Vector3(0.0, model.muzzle.y - 0.008, -0.1))
	var loose: Vector3 = model.hinges.get(&"nock_rest", full + Vector3(0.0, 0.0, -0.14))
	var tip: Vector3 = model.hinges.get(&"limb_tip", Vector3(0.17, full.y, loose.z + 0.03))
	var nock := loose.lerp(full, drawn)
	for i in 2:
		var from := Vector3(tip.x * (i * 2 - 1), tip.y, tip.z)
		var along := nock - from
		var basis := Basis.looking_at(along, Vector3.UP).scaled_local(Vector3(0.0022, 0.0022, along.length()))
		_strings[i].transform = Transform3D(basis, from + along * 0.5)
