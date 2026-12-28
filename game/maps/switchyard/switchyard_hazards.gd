class_name SwitchyardHazards
extends Object
## What breaks or blows up (fx/hazards.gd): fuel drums by the tank wagons and the sheds, gas bottles
## at the pump house, glass in the signal cabin's long windows.

const DRUMS: Array[Vector3] = [Vector3(17.6, 0.0, -13.6), Vector3(22.9, 0.0, -10.2), Vector3(26.2, 0.0, -19.4),
		Vector3(21.2, 0.0, 8.9), Vector3(-19.5, 0.0, 18.6)]


static func place(map: Node3D) -> void:
	for i in DRUMS.size():
		Hazards.drum(map, DRUMS[i], i * 1.9)
	Hazards.bottle(map, Vector3(22.25, 0.0, -11.4), PI * 0.5)
	# Panes in the long windows, facing out.
	var north := SwitchyardCabin.MIDDLE.y - SwitchyardCabin.HALF.y
	var south := SwitchyardCabin.MIDDLE.y + SwitchyardCabin.HALF.y
	for x: float in [1.2, 3.0, 5.0, 6.8]:
		var at := SwitchyardCabin.MIDDLE.x - SwitchyardCabin.HALF.x + x
		Hazards.pane(map, Transform3D(Basis(Vector3.UP, PI), Vector3(at, SwitchyardCabin.UP + 1.55, north)), Vector2(1.46, 1.16))
		Hazards.pane(map, Transform3D(Basis.IDENTITY, Vector3(at, SwitchyardCabin.UP + 1.55, south)), Vector2(1.46, 1.16))
