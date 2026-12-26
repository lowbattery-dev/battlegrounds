extends RefCounted
## Builds the flat shapes of the muzzle flash, the soft edge of the rear sight and the smoke card.
## Brightness and fade are in the vertex colours.


static func meshes() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	return {
		"flash_star": _star(rng, 5, 0.12, 0.028),
		"flash_cross": _star(rng, 4, 0.15, 0.019),
		"flash_burst": _star(rng, 8, 0.095, 0.038),
		"flash_plume": _plume(),
		"sight_blur": _sight_blur(),
		"card": _card(),
	}


static func _mesh(verts: PackedVector3Array, colors: PackedColorArray, uvs: PackedVector2Array = PackedVector2Array()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	if not uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result


## Ragged points round a hot middle, facing the eye.
static func _star(rng: RandomNumberGenerator, points: int, length: float, waist: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var core := Color(1.0, 0.92, 0.66, 1.0)
	var mid := Color(1.0, 0.62, 0.18, 0.8)
	var tip := Color(1.0, 0.3, 0.04, 0.0)
	for i in points:
		var angle := TAU * (i + rng.randf_range(-0.2, 0.2)) / points
		var next := TAU * (i + 1) / points
		var long := length * rng.randf_range(0.6, 1.15)
		var point := Vector3(cos(angle), sin(angle), 0.0) * long
		var left := Vector3(cos(angle - PI / points), sin(angle - PI / points), 0.0) * waist
		var right := Vector3(cos(angle + PI / points), sin(angle + PI / points), 0.0) * waist
		for corner: Array in [[Vector3.ZERO, core], [left, mid], [point, tip], [Vector3.ZERO, core], [point, tip], [right, mid]]:
			verts.append(corner[0])
			colors.append(corner[1])
		# Fill the gap to the next point.
		var after := Vector3(cos(next - PI / points), sin(next - PI / points), 0.0) * waist
		for corner: Array in [[Vector3.ZERO, core], [right, mid], [after, mid]]:
			verts.append(corner[0])
			colors.append(corner[1])
	return _mesh(verts, colors)


## A tongue of flame running forward from the muzzle, made of two crossed blades.
static func _plume() -> ArrayMesh:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var core := Color(1.0, 0.86, 0.52, 0.95)
	var edge := Color(1.0, 0.45, 0.08, 0.0)
	for turn: float in [0.35, PI * 0.5 + 0.35]:
		var side := Vector3(cos(turn), sin(turn), 0.0)
		var base := Vector3.ZERO
		var wide := Vector3(0.0, 0.0, -0.05)
		var end := Vector3(0.0, 0.0, -0.2)
		for flip: float in [-1.0, 1.0]:
			for corner: Array in [[base, core], [wide + side * flip * 0.038, edge], [wide, core], [wide, core], [wide + side * flip * 0.038, edge], [end, edge]]:
				verts.append(corner[0])
				colors.append(corner[1])
	return _mesh(verts, colors)


## Two faint bands either side of the peep ring, so it reads as out of focus.
static func _sight_blur() -> ArrayMesh:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var dark := Color(0.03, 0.035, 0.04, 0.55)
	var none := Color(0.03, 0.035, 0.04, 0.0)
	var sides := 28
	for band: Array in [[0.0079, dark, 0.0064, none], [0.0093, dark, 0.0109, none]]:
		for i in sides:
			var a := Vector3(cos(TAU * i / sides), sin(TAU * i / sides), 0.0)
			var b := Vector3(cos(TAU * (i + 1) / sides), sin(TAU * (i + 1) / sides), 0.0)
			for corner: Array in [[a * band[0], band[1]], [b * band[0], band[1]], [b * band[2], band[3]], [a * band[0], band[1]], [b * band[2], band[3]], [a * band[2], band[3]]]:
				verts.append(corner[0])
				colors.append(corner[1])
	return _mesh(verts, colors)


## A square facing the eye, for smoke.
static func _card() -> ArrayMesh:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		verts.append(Vector3(corner.x - 0.5, corner.y - 0.5, 0.0))
		colors.append(Color.WHITE)
		uvs.append(corner)
	return _mesh(verts, colors, uvs)
