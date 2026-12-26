extends Node3D
## One gun on screen: its parts and the two hands, all placed in gun space.

const Hands := preload("res://weapons/viewmodel/hands.gd")
const Rest := preload("res://weapons/viewmodel/rest.gd")
const INDEXES := {
	Hands.Shape.TRIGGER: preload("res://weapons/viewmodel/meshes/index_trigger.res"),
	Hands.Shape.STOCK: preload("res://weapons/viewmodel/meshes/index_stock.res"),
}
const SIGHT_BLUR := preload("res://weapons/viewmodel/meshes/sight_blur.res")
## The ring size the blur mesh was made for.
const BLUR_RADIUS := 0.0079
## Parts that are not simply drawn where they were modelled.
const SPECIAL_PARTS: Array[StringName] = [&"left_hand", &"round"]

var model: GunModel
var rest: Rest
var parts := {}
var hands: Array[MeshInstance3D] = []
var index: MeshInstance3D
var blur: MeshInstance3D
var _strings: Array[MeshInstance3D] = []
var _material: Material


func setup(gun_model: GunModel, material: Material, soft: Material) -> void:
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
	for side in 2:
		hands.append(_mesh(null, self))
	index = _mesh(INDEXES[rest.shape[1]], hands[1])
	if model.peep > 0.0:
		blur = _mesh(SIGHT_BLUR, self)
		blur.material_override = soft
		blur.position = Vector3(0.0, model.sight_height, model.rear_sight_z)
		blur.scale = Vector3.ONE * (model.peep / BLUR_RADIUS)
	if model.feed == GunModel.Feed.STRING:
		_build_string()


func _mesh(mesh: Mesh, parent: Node3D, skin: Material = _material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Drawn with its own field of view, so the camera must not cull it by the world's.
	node.extra_cull_margin = 2.0
	parent.add_child(node)
	return node


func set_part(part: StringName, at: Transform3D, shown: bool) -> void:
	var node: MeshInstance3D = parts.get(part)
	if node:
		node.transform = at
		node.visible = shown


## pull is how far the trigger finger has squeezed, 0 to 1.
func set_hand(side: int, wrist: Vector3, turn: Quaternion, shape: int, pull: float = 0.0) -> void:
	var node := hands[side]
	node.visible = shape != Hands.Shape.NONE
	if not node.visible:
		return
	# A hand fitted to this gun stands in for the usual shape of its hold.
	var fitted: bool = side == 0 and shape == rest.shape[0] and model.parts.has(&"left_hand")
	node.mesh = model.parts[&"left_hand"] if fitted else Hands.mesh(shape, side == 1)
	node.transform = Transform3D(Basis(turn), wrist)
	if side == 1:
		index.visible = INDEXES.has(shape)
		if index.visible:
			var knuckle := Hands.INDEX_KNUCKLE
			var from := Hands.RIGHT_WRIST
			if shape == Hands.Shape.STOCK:
				knuckle = Hands.stock_turned(knuckle)
				from = Hands.stock_turned(from)
			index.mesh = INDEXES[shape]
			index.position = knuckle - from + Vector3(0.0, 0.0, 0.0042 * pull)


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
