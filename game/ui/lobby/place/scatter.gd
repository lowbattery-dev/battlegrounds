extends Node3D
## Thousands of small things on the floor in a handful of draws: grit and pebbles, shells the boots
## brought in, bolts and washers, ends of rope, leaves from the open door, spent cases.
## Each takes the baked light of the spot it lies on.

const SHADER := preload("res://ui/lobby/place/scatter.gdshader")


func build(materials: Array[ShaderMaterial], floor_light: RefCounted) -> void:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	materials.append(material)
	var random := RandomNumberGenerator.new()
	random.seed = 23
	# Mesh, how many, how large (from, to), colours, and how much it keeps to walls and edges.
	for row: Array in [
		[_stone(1), 900, 0.006, 0.022, [Color(0.2, 0.19, 0.17), Color(0.11, 0.11, 0.11), Color(0.3, 0.26, 0.2)], 0.55],
		[_stone(2), 700, 0.004, 0.012, [Color(0.16, 0.15, 0.13), Color(0.36, 0.33, 0.27)], 0.4],
		[_shell(), 150, 0.012, 0.03, [Color(0.62, 0.55, 0.46), Color(0.42, 0.34, 0.3), Color(0.2, 0.2, 0.24)], 0.7],
		[_prism(6, 0.55, 0.5), 110, 0.008, 0.016, [Color(0.19, 0.17, 0.15), Color(0.34, 0.2, 0.1)], 0.3],
		[_prism(8, 3.6, 1.0), 70, 0.0055, 0.006, [Color(0.6, 0.42, 0.14)], 0.2],
		[_fibre(), 420, 0.03, 0.08, [Color(0.4, 0.31, 0.17), Color(0.26, 0.2, 0.12)], 0.6],
		[_leaf(), 130, 0.022, 0.05, [Color(0.28, 0.13, 0.04), Color(0.36, 0.23, 0.06), Color(0.13, 0.09, 0.05)], 0.85],
	]:
		_sow(row, material, random, floor_light)


func _sow(row: Array, material: ShaderMaterial, random: RandomNumberGenerator, floor_light: RefCounted) -> void:
	var count: int = row[1]
	var placed: Array[Transform3D] = []
	var colours: PackedColorArray = []
	var lights: PackedColorArray = []
	while placed.size() < count:
		var spot := _spot(random, row[5])
		var light: Color = floor_light.at(spot)
		if light.a == 0.0:
			continue
		var size := random.randf_range(row[2], row[3])
		var turned := Basis(Vector3.UP, random.randf() * TAU) * Basis(Vector3.RIGHT, random.randf_range(-0.25, 0.25))
		placed.append(Transform3D(turned.scaled(Vector3.ONE * size), Vector3(spot.x, 0.002, spot.y)))
		var tints: Array = row[4]
		colours.append((tints[random.randi() % tints.size()] as Color) * random.randf_range(0.75, 1.15))
		lights.append(light)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = row[0]
	many.instance_count = count
	for i in count:
		many.set_instance_transform(i, placed[i])
		many.set_instance_color(i, colours[i])
		many.set_instance_custom_data(i, lights[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 2
	add_child(node)


## Drifted against the walls, the edge of the slip and the doorway; thin in the trodden middle.
func _spot(random: RandomNumberGenerator, keeps_aside: float) -> Vector2:
	if random.randf() > keeps_aside:
		return Vector2(random.randf_range(-4.5, 4.0), random.randf_range(-3.0, 3.5))
	var drift := absf(random.randfn(0.0, 0.22))
	match random.randi() % 6:
		0:
			return Vector2(random.randf_range(-5.6, 1.15), -1.22 + drift * 0.8)
		1:
			return Vector2(1.18 + drift, random.randf_range(-9.0, -1.2))
		2:
			return Vector2(random.randf_range(1.5, 3.6), -1.55 + random.randfn(0.0, 0.4))
		3:
			return Vector2(random.randf_range(2.9, 6.3), -6.35 + drift)
		4:
			return Vector2(-5.75 - drift, random.randf_range(-8.0, 3.0))
		_:
			return Vector2(random.randfn(-1.6, 0.9), random.randfn(1.0, 0.8))


func _finish(tool: SurfaceTool) -> ArrayMesh:
	tool.generate_normals()
	return tool.commit()


func _tool() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	return tool


func _face(tool: SurfaceTool, points: Array) -> void:
	for i in range(1, points.size() - 1):
		for corner: Vector3 in [points[0], points[i], points[i + 1]]:
			tool.add_vertex(corner)


## A broken pebble: a squashed eight-sided lump, every corner pushed its own way.
func _stone(seed_of: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed_of
	var ring: Array[Vector3] = []
	for i in 6:
		var a := TAU * i / 6.0
		ring.append(Vector3(cos(a), 0.25, sin(a)) * random.randf_range(0.65, 1.15))
	var top := Vector3(random.randf_range(-0.3, 0.3), 0.85, random.randf_range(-0.3, 0.3))
	var tool := _tool()
	for i in 6:
		var a := ring[i]
		var b := ring[(i + 1) % 6]
		var shoulder := a.lerp(b, 0.5) * 0.72 + Vector3(0.0, 0.42, 0.0)
		_face(tool, [a, shoulder, b])
		_face(tool, [a, top, shoulder])
		_face(tool, [shoulder, top, b])
		_face(tool, [b, Vector3.ZERO, a])
	return _finish(tool)


## A limpet or cockle: a low ribbed cone.
func _shell() -> ArrayMesh:
	var tool := _tool()
	var tip := Vector3(0.15, 0.55, 0.0)
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		var ra := 1.0 if i % 2 == 0 else 0.82
		var rb := 1.0 if i % 2 == 1 else 0.82
		_face(tool, [Vector3(cos(a) * ra, 0.02, sin(a) * ra * 0.8), tip, Vector3(cos(b) * rb, 0.02, sin(b) * rb * 0.8)])
	return _finish(tool)


## A nut or washer (short), or a spent case lying on its side (long).
func _prism(sides: int, long: float, wide: float) -> ArrayMesh:
	var tool := _tool()
	var lies := long > 1.0
	var a_end: Array = []
	var b_end: Array = []
	for i in sides:
		var a := TAU * i / sides
		if lies:
			a_end.append(Vector3(-long * 0.5, sin(a) * wide + wide, cos(a) * wide))
			b_end.append(Vector3(long * 0.5, sin(a) * wide + wide, cos(a) * wide))
		else:
			a_end.append(Vector3(cos(a) * wide * 1.6, 0.0, sin(a) * wide * 1.6))
			b_end.append(Vector3(cos(a) * wide * 1.6, long, sin(a) * wide * 1.6))
	for i in sides:
		var j := (i + 1) % sides
		_face(tool, [a_end[i], b_end[i], b_end[j], a_end[j]])
	_face(tool, b_end)
	a_end.reverse()
	_face(tool, a_end)
	return _finish(tool)


## A bent strand of rope fibre.
func _fibre() -> ArrayMesh:
	var tool := _tool()
	var last := Vector3(-0.5, 0.01, 0.0)
	for i in range(1, 9):
		var t := i / 8.0
		var next := Vector3(t - 0.5, 0.01 + sin(t * 3.0) * 0.04, sin(t * 4.3) * 0.17 + sin(t * 9.0) * 0.04)
		var side := Vector3(0.0, 0.0, 0.014)
		_face(tool, [last - side, last + side, next + side, next - side])
		last = next
	return _finish(tool)


## A dry, curled leaf with a ragged edge.
func _leaf() -> ArrayMesh:
	var tool := _tool()
	var edge: Array[Vector3] = []
	for i in 18:
		var a := TAU * i / 18.0
		var r := (1.0 if i % 2 == 0 else 0.8) * (1.0 - 0.3 * absf(sin(a)))
		edge.append(Vector3(cos(a) * r, 0.05 + 0.28 * pow(absf(sin(a)) * r, 2.0) + 0.08 * sin(a * 3.0), sin(a) * r * 0.7))
	for i in 18:
		_face(tool, [Vector3(0.0, 0.02, 0.0), edge[(i + 1) % 18], edge[i]])
	return _finish(tool)
