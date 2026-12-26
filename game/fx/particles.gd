extends MultiMeshInstance3D
## A fixed ring of effect instances drawn in one call. The shader works out where each
## one is from the time since it was born, so nothing is computed per frame on the CPU.
##
## Each instance transform is used as plain storage (see the shaders):
## x = start velocity, y = (birth, life, gravity), z = (drag, size at birth, size at death).

const DEAD := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

var material: ShaderMaterial

var _next: int = 0
var _last_death: float = 0.0


func setup(mesh: Mesh, shader: Shader, count: int) -> void:
	material = ShaderMaterial.new()
	material.shader = shader
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = count
	# Instances move in the shader, so never cull them and never recompute the box.
	multimesh.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clear()


func emit(now: float, at: Vector3, velocity: Vector3, life: float, gravity: float, drag: float,
		size_from: float, size_to: float, color: Color, custom: Color) -> void:
	multimesh.set_instance_transform(_next, Transform3D(velocity, Vector3(now, life, gravity),
			Vector3(drag, size_from, size_to), at))
	multimesh.set_instance_color(_next, color)
	multimesh.set_instance_custom_data(_next, custom)
	_next = (_next + 1) % multimesh.instance_count
	_last_death = maxf(_last_death, now + life)


## Hides the whole ring while nothing in it is alive, which saves its draw call.
func advance(now: float, keep_visible: bool) -> void:
	visible = keep_visible or now < _last_death
	if visible:
		material.set_shader_parameter(&"now", now)


func clear() -> void:
	for i in multimesh.instance_count:
		multimesh.set_instance_transform(i, DEAD)
	_last_death = 0.0
	visible = false
