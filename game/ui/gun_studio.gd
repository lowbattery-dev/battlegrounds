extends Object
## A gun model put on a stage of its own under studio lamps. The armoury's big picture and its
## small ones are both taken here.

const GUN_SHADER := preload("res://weapons/viewmodel/gun.gdshader")
const MODELS := "res://weapons/models/%s.res"
## The left hand is not part of the gun on show, and the loose round is only held while loading.
const HIDDEN_PARTS: Array[StringName] = [&"left_hand", &"round"]


## The path of a gun's model, or nothing if it has not been made yet.
static func path_of(id: StringName) -> String:
	var path := MODELS % id
	return path if ResourceLoader.exists(path) else ""


## Fill holder with the model's parts, centred on it. Returns the box round them.
static func dress(holder: Node3D, model: GunModel, fov: float) -> AABB:
	for old in holder.get_children():
		holder.remove_child(old)
		old.queue_free()
	var material: ShaderMaterial
	if model.skin is ShaderMaterial:
		material = model.skin.duplicate() as ShaderMaterial
	else:
		material = ShaderMaterial.new()
		material.shader = GUN_SHADER
	material.set_shader_parameter(&"view_fov", fov)
	material.set_shader_parameter(&"depth_scale", 1.0)
	var box := AABB()
	for key: StringName in model.parts:
		var mesh: Mesh = model.parts[key]
		if mesh == null or key in HIDDEN_PARTS:
			continue
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = material
		holder.add_child(part)
		box = mesh.get_aabb() if box.size == Vector3.ZERO else box.merge(mesh.get_aabb())
	holder.position = -box.get_center()
	return box


## A warm key lamp from the front, two cool ones from behind to draw the edges out of the dark.
static func light(viewport: SubViewport, strength: float = 1.0) -> void:
	_lamp(viewport, Vector3(-42.0, -28.0, 0.0), Color(1.0, 0.94, 0.86), 2.7 * strength)
	_lamp(viewport, Vector3(-28.0, 148.0, 0.0), Color(0.68, 0.8, 1.0), 3.0 * strength)
	_lamp(viewport, Vector3(-8.0, -155.0, 0.0), Color(0.75, 0.82, 0.95), 1.6 * strength)
	_lamp(viewport, Vector3(25.0, 50.0, 0.0), Color(1.0, 0.85, 0.7), 0.9 * strength)
	var air := Environment.new()
	air.background_mode = Environment.BG_CLEAR_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.75, 0.79, 0.85)
	air.ambient_light_energy = 1.2 * strength
	var world := WorldEnvironment.new()
	world.environment = air
	viewport.add_child(world)


static func _lamp(viewport: SubViewport, turn: Vector3, colour: Color, strength: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = turn
	lamp.light_color = colour
	lamp.light_energy = strength
	viewport.add_child(lamp)
