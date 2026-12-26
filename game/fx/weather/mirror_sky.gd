extends RefCounted
## Hands the water shaders what they mirror when the screen has nothing to give: the living
## sky's pictures (or two sky colours with clouds off), how heavy the overcast is, and the
## map's height picture, so that a wall is mirrored as a wall and open sky as sky.


static func feed(material: ShaderMaterial, atmosphere: Node, height: SkyHeight, overcast: float) -> void:
	material.set_shader_parameter(&"overcast", overcast)
	if height != null and height.ready_:
		material.set_shader_parameter(&"mirror_heights", height.coarse)
		material.set_shader_parameter(&"mirror_area", height.rect())
	var air := atmosphere as MapAtmosphere
	# A map may keep its photograph and have no weather of its own.
	if air == null or air.weather == null:
		material.set_shader_parameter(&"mirror_domes", 0.0)
		return
	var weather := air.weather
	material.set_shader_parameter(&"mirror_zenith", weather.zenith)
	material.set_shader_parameter(&"mirror_horizon", weather.horizon)
	var dome := air.dome()
	var pictures: Array[Texture2D] = dome.textures() if dome != null else ([] as Array[Texture2D])
	material.set_shader_parameter(&"mirror_domes", 1.0 if pictures.size() == 3 else 0.0)
	if pictures.size() == 3:
		material.set_shader_parameter(&"mirror_dome_a", pictures[0])
		material.set_shader_parameter(&"mirror_dome_b", pictures[1])
		material.set_shader_parameter(&"mirror_dome_c", pictures[2])
		material.set_shader_parameter(&"mirror_middle", weather.base + weather.thickness * 0.35)
