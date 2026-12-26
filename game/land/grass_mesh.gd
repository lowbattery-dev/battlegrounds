class_name GrassMesh
extends Object
## One clump of grass, a metre wide and high before scaling: five bent cards standing and
## lying at different angles. Which of the four drawn kinds it wears, and how far it has
## slumped, come with each clump (see grass.gdshader).


static func make() -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	# turn (degrees), step out from the middle, lean of the top, height, width
	var cards := [[10.0, 0.0, 0.10, 1.0, 0.62], [82.0, 0.10, 0.30, 0.82, 0.58], [150.0, 0.13, -0.34, 0.9, 0.6],
			[222.0, 0.17, 0.50, 0.62, 0.66], [305.0, 0.16, 0.44, 0.72, 0.56]]
	for card: Array in cards:
		var turn := Basis(Vector3.UP, deg_to_rad(card[0]))
		var side := turn * Vector3(float(card[4]) * 0.5, 0, 0)
		var out := turn * Vector3(0, 0, 1)
		var rows: Array = []
		for t: float in [0.0, 0.55, 1.0]:
			var middle: Vector3 = out * (float(card[1]) + float(card[2]) * t * t) + Vector3.UP * float(card[3]) * t
			rows.append([middle - side, middle + side, t])
		for r in 2:
			var a: Array = rows[r]
			var b: Array = rows[r + 1]
			var quad := [[a[0], Vector2(0, 1.0 - a[2])], [a[1], Vector2(1, 1.0 - a[2])],
					[b[1], Vector2(1, 1.0 - b[2])], [b[0], Vector2(0, 1.0 - b[2])]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var p: Vector3 = quad[k][0]
				points.append(p)
				uvs.append(quad[k][1])
				# Soft: the clump takes light like a rounded mound, not like five flat cards.
				normals.append((Vector3.UP * 0.9 + Vector3(p.x, 0, p.z)).normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = load("res://art/world/grass.gdshader")
	material.set_shader_parameter(&"blades", load("res://land/blades.res"))
	mesh.surface_set_material(0, material)
	return mesh
