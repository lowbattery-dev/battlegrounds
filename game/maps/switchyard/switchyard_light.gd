class_name SwitchyardLight
extends Object
## Sun, sky, haze and grade: a clear winter noon, the sun low in the south west and pale warm, long
## hard shadows, a cold blue sky filling the shade.


static func noon(map: Node3D) -> void:
	var air := MapAtmosphere.new()
	air.sun_height = 24.0
	air.sun_turn = -45.0
	air.sun_color = Color(1.0, 0.89, 0.74)
	air.sun_energy = 2.0
	air.ambient_energy = 1.9
	air.fog_color = Color("b9c4cf")
	air.fog_density = 0.0024
	air.hands_light = 1.5
	map.add_child(air)
	map.add_child(Grade.new({&"contrast": 1.03, &"saturation": 0.86, &"lift": 0.03}))


static func scenery(_map: Node3D) -> void:
	pass
