class_name LandHills
extends Object
## Stands the grown hills of a map round it. They are made ahead of time by
## art/land/terrain.py and pack.gd; here they only get their material.


static func build(map: Node3D, recipe: String) -> void:
	var hills: Resource = load("res://land/hills_%s.res" % recipe)
	var material := ShaderMaterial.new()
	material.shader = load("res://land/hills.gdshader")
	material.set_shader_parameter(&"albedo_picture", hills.get_meta(&"albedo"))
	material.set_shader_parameter(&"relief_picture", hills.get_meta(&"normal"))
	material.set_shader_parameter(&"albedo_maps", MapSurf.albedo())
	material.set_shader_parameter(&"area", hills.get_meta(&"area"))
	for mesh: ArrayMesh in hills.get_meta(&"meshes"):
		var view := MeshInstance3D.new()
		view.mesh = mesh
		view.material_override = material
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		map.add_child(view)
