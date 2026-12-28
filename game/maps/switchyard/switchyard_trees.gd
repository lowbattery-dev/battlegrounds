class_name SwitchyardTrees
extends Object
## The birches and bushes round the depot, on the bank to the north and behind the fences: cards cut
## from the photograph (art/switchyard/cut_trees.js), in several depths, with the lines left clear.

## Picture, height in metres, width for each metre of height.
const KINDS := [["birch_a", 12.5, 0.531], ["birch_b", 13.0, 0.563], ["thicket_a", 4.6, 1.07], ["thicket_b", 5.2, 0.99]]


static func build(map: Node3D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 77
	var cards: Array = [[], [], [], []]
	# The north bank: thickets low in front, birches on top, more of both behind.
	_row(cards, random, 2, Vector3(-46, 0, -22.4), Vector3(46, 0, -22.4), 3.6, 0.75)
	_row(cards, random, 0, Vector3(-40, 0, -25.5), Vector3(40, 0, -25.5), 7.5, 1.0)
	_row(cards, random, 1, Vector3(-44, 0, -29.0), Vector3(44, 0, -29.0), 9.0, 1.0)
	_row(cards, random, 3, Vector3(-55, 0, -33.0), Vector3(55, 0, -33.0), 4.2, 1.2)
	_row(cards, random, 0, Vector3(-60, 0, -44.0), Vector3(60, 0, -44.0), 7.0, 1.1)
	# Behind the goods shed and the sheet fence.
	_row(cards, random, 3, Vector3(-46, 0, 23.6), Vector3(46, 0, 23.6), 4.4, 0.85)
	_row(cards, random, 1, Vector3(-44, 0, 27.5), Vector3(44, 0, 27.5), 10.0, 0.9)
	_row(cards, random, 2, Vector3(-55, 0, 33.0), Vector3(55, 0, 33.0), 4.0, 1.3)
	_row(cards, random, 0, Vector3(-60, 0, 42.0), Vector3(60, 0, 42.0), 8.0, 1.1)
	# Past the walls at both ends.
	for side: float in [-1.0, 1.0]:
		_row(cards, random, 2, Vector3(side * 34.0, 0, -30.0), Vector3(side * 34.0, 0, 30.0), 3.8, 0.8)
		_row(cards, random, 1 if side < 0.0 else 0, Vector3(side * 39.0, 0, -30.0), Vector3(side * 39.0, 0, 30.0), 7.0, 1.0)
		_row(cards, random, 3, Vector3(side * 50.0, 0, -45.0), Vector3(side * 50.0, 0, 45.0), 4.6, 1.3)
		_row(cards, random, 0, Vector3(side * 63.0, 0, -50.0), Vector3(side * 63.0, 0, 50.0), 6.0, 1.2)
	var quad := _quad()
	for kind in KINDS.size():
		var list: Array = cards[kind]
		var material := ShaderMaterial.new()
		material.shader = preload("res://maps/switchyard/tree.gdshader")
		material.set_shader_parameter(&"picture", load("res://art/switchyard/%s.png" % KINDS[kind][0]))
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = quad
		many.instance_count = list.size()
		for i in list.size():
			many.set_instance_transform(i, list[i][0])
			many.set_instance_color(i, list[i][1])
		var view := MultiMeshInstance3D.new()
		view.multimesh = many
		view.material_override = material
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		map.add_child(view)


## Cards along a line, one every "step" metres or so, none of them standing on a track.
static func _row(cards: Array, random: RandomNumberGenerator, kind: int, from: Vector3, to: Vector3, step: float, size: float) -> void:
	var length := from.distance_to(to)
	var along := (to - from) / length
	var d := random.randf() * step
	while d < length:
		var at := from + along * d
		at += Vector3(random.randf_range(-1.2, 1.2), 0.0, random.randf_range(-1.2, 1.2)) * (1.0 if absf(at.z) > 23.0 or absf(at.x) > 35.0 else 0.25)
		d += step * random.randf_range(0.6, 1.3)
		var high: float = KINDS[kind][1] * size * random.randf_range(0.75, 1.2)
		var wide: float = high * KINDS[kind][2]
		if SwitchyardGround.TRACKS.any(func(track: float) -> bool: return absf(at.x) > 31.0 and absf(at.z - track) < wide * 0.42 + 1.2):
			continue
		at.y = SwitchyardGround.height(at.x, at.z) - 0.25
		# Turned to the middle of the depot, some a little aside, half of them mirrored.
		var turn := 0.0
		if absf(at.z) > absf(at.x) * 0.7:
			turn = (0.0 if at.z < 0.0 else PI) + random.randf_range(-0.5, 0.5)
		else:
			turn = (PI * 0.5 if at.x < 0.0 else -PI * 0.5) + random.randf_range(-0.5, 0.5)
		var basis := Basis(Vector3.UP, turn).scaled_local(Vector3(wide * (-1.0 if random.randf() < 0.5 else 1.0), high, 1.0))
		var tone := random.randf_range(0.86, 1.04)
		cards[kind].append([Transform3D(basis, at), Color(tone, tone * random.randf_range(0.98, 1.0), tone * 0.98)])


## One card a metre wide and high, standing on its foot.
static func _quad() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
