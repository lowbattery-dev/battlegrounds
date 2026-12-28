extends MeshInstance3D
## The sheet the depth of field of aiming is drawn on (aim_blur.gdshader). The viewmodel says how far the
## eye has come to the sights and where the gun's two sights are; the rest is in the shader. It is only
## there while somebody aims, and Settings "aim_blur" switches it off.

const SHADER := preload("res://weapons/viewmodel/aim_blur.gdshader")

var _material := ShaderMaterial.new()


func _ready() -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.0, 2.0)
	mesh = sheet
	_material.shader = SHADER
	# After the muzzle's smoke and the glass of the sights, so nothing is painted over.
	_material.render_priority = 100
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	visible = false


## rear and front: metres before the eye of the rear sight and of the front sight.
func focus(aim: float, rear: float, front: float) -> void:
	visible = aim > 0.05 and Settings.on(&"aim_blur")
	if not visible:
		return
	_material.set_shader_parameter(&"amount", smoothstep(0.05, 1.0, aim))
	var reach := maxf(front - rear, 0.08)
	_material.set_shader_parameter(&"soft_to", rear - 0.01)
	_material.set_shader_parameter(&"sharp_from", rear + reach * 0.6)
