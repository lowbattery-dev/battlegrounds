class_name SiteKit
extends DrydockKit
## DrydockKit (walls with openings, lamps, lettering, crates, small things kept apart) for the maps
## built after Drydock, with the soft shade on the floor wherever a thing stands and a few more shapes.


## Drydock leaves out the shade over its dry dock, which it tells by a height of exactly zero.
func contact(at: Vector3, size: Vector2, yaw_radians: float = 0.0, strength: float = 0.4, spread: float = 0.4) -> void:
	super(at + Vector3.UP * 0.001, size, yaw_radians, strength, spread)


## A box given by two opposite corners.
func block(from: Vector3, to: Vector3, color: Color, surface: StringName = &"", chamfer: float = 0.0, kind: Kind = Kind.MATTE) -> void:
	box((from + to) * 0.5, (to - from).abs(), color, surface, 0.0, chamfer, kind)


## A square bar from one point to another: rails, braces, pipes and cables that are not level.
func bar(from: Vector3, to: Vector3, thick: float, color: Color, surface: StringName = &"", kind: Kind = Kind.METAL) -> void:
	var run := to - from
	if run.length() < 0.01:
		return
	var x := run.normalized()
	var up := Vector3.UP if absf(x.y) < 0.98 else Vector3.FORWARD
	var z := x.cross(up).normalized()
	box_xf(Transform3D(Basis(x, z.cross(x), z), (from + to) * 0.5), Vector3(run.length(), thick, thick), color, surface, 0.0, kind)


## Solid stairs from a floor point, climbing towards "dir" (flat, one long): steps to see, and a smooth
## slope underneath them to walk on.
func stairs(foot: Vector3, dir: Vector3, rise: float, run: float, wide: float, color: Color,
		surface: StringName = &"concrete") -> void:
	var count := maxi(2, roundi(rise / 0.19))
	var across := dir.cross(Vector3.UP)
	var tread := run / count
	for i in count:
		var high := rise * (i + 1) / count
		var at := foot + dir * (tread * (i + 0.5)) + Vector3.UP * (high - 0.03)
		box_xf(Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP)), at), Vector3(wide, 0.06, tread + 0.03), color, &"", 0.0)
	slope(foot, dir, rise, run, wide, surface)


## The unseen slope under stairs and on ramps.
func slope(foot: Vector3, dir: Vector3, rise: float, run: float, wide: float, surface: StringName) -> void:
	var half := dir.cross(Vector3.UP) * wide * 0.5
	var low := foot
	var high := foot + dir * run + Vector3.UP * rise
	var points := PackedVector3Array()
	for side: Vector3 in [half, -half]:
		points.append_array(PackedVector3Array([low + side, high + side, high + side + Vector3.DOWN * 0.12,
				low + side + dir * minf(0.2, run * 0.2) + Vector3.DOWN * 0.02]))
	collide_convex(points, surface)


## A model made in Blender merged into the map's own meshes, keeping the corner colours it was painted
## with. "paints" says, by material name, [colour, MapSurf or DrydockSurf layer]; a material not named
## is left out.
func painted_model(mesh: Mesh, xf: Transform3D, paints: Dictionary, tone: Color = Color.WHITE) -> void:
	if _skip:
		return
	var box := xf * mesh.get_aabb()
	for s in mesh.get_surface_count():
		var name := String(mesh.surface_get_material(s).resource_name)
		if not paints.has(name):
			continue
		var paint: Array = paints[name]
		var color: Color = (paint[0] as Color) * tone
		var arrays := mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var corner := PackedColorArray()
		if arrays[Mesh.ARRAY_COLOR] != null:
			corner = arrays[Mesh.ARRAY_COLOR]
		var batch := _batch(Group.PLAIN if paint.size() < 3 else Group.WORLD, box.get_center())
		for i in indices.size():
			var index := indices[i]
			var at := points[index]
			var normal := (xf.basis * normals[index]).normalized()
			var world := xf * at
			var flat := normals[index].abs()
			var uv := Vector2(at.x, at.z) * 0.5
			var tangent := Vector3.RIGHT
			if flat.x > flat.y and flat.x >= flat.z:
				uv = Vector2(at.z, -at.y) * 0.5
				tangent = Vector3.BACK
			elif flat.z >= flat.y:
				uv = Vector2(at.x, -at.y) * 0.5
			batch.points.append(world)
			batch.normals.append(normal)
			batch.colors.append(color * corner[index] if not corner.is_empty() else color)
			batch.uvs.append(uv)
			var t := xf.basis * tangent
			batch.tangents.append_array(PackedFloat32Array([t.x, t.y, t.z, 1.0]))
			batch.custom.append_array(PackedFloat32Array([paint[1], box.end.y, box.position.y, 0.0]))
