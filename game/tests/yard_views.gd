extends "res://tests/drydock.gd"
## Scratch: pictures of Drydock from a list in a file (name x y z yaw pitch per line). Not committed.


func _run() -> void:
	var list := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--views="):
			list = argument.trim_prefix("--views=")
	await _enter()
	for layer: Node in main.get_children():
		if layer is CanvasLayer:
			(layer as CanvasLayer).visible = false
	var spots: Array = []
	if list == "spawns":
		for i in yard.spawns.size():
			var at := yard.spawns[i].at
			spots.append(["spawn_%02d" % i, at.origin, rad_to_deg(at.basis.get_euler().y), 0.0])
	else:
		for line: String in FileAccess.get_file_as_string(list).split("\n", false):
			var w := line.split(" ", false)
			if w.size() >= 6:
				spots.append([w[0], Vector3(float(w[1]), float(w[2]), float(w[3])), float(w[4]), float(w[5])])
	for spot: Array in spots:
		await place_at(spot[1], spot[2], spot[3])
		await snap(spot[0])
