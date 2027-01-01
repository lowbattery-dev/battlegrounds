extends RefCounted
## The ground people can walk on, worked out again when a mission puts things into a map that the map's own
## walking mesh does not know: walls, wagons, a shut door. Takes a fraction of a second: do it while loading.


## The map's walking mesh with these places (seen from above: x and z) in the way.
static func again(map: BattleMap, blocked: Array[Rect2]) -> NavigationMesh:
	var mesh := map.region.navigation_mesh.duplicate() as NavigationMesh
	mesh.clear()
	if map.has_method(&"_bounds"):
		mesh.filter_baking_aabb = map.call(&"_bounds")
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, map)
	for area in blocked:
		source.add_projected_obstruction(PackedVector3Array([Vector3(area.position.x, 0.0, area.position.y), Vector3(area.end.x, 0.0, area.position.y),
				Vector3(area.end.x, 0.0, area.end.y), Vector3(area.position.x, 0.0, area.end.y)]), -0.5, 3.0, true)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	_keep_the_ground(mesh)
	return mesh


## Roofs and lids come out as islands nobody can reach: keep the yard and what joins it.
static func _keep_the_ground(mesh: NavigationMesh) -> void:
	var points := mesh.get_vertices()
	var group: Array[int] = []
	var polygons: Array[PackedInt32Array] = []
	for p in mesh.get_polygon_count():
		polygons.append(mesh.get_polygon(p))
		group.append(p)
	var find := func(i: int) -> int:
		while group[i] != i:
			group[i] = group[group[i]]
			i = group[i]
		return i
	var seen := {}
	for p in polygons.size():
		for index in polygons[p]:
			var key := Vector3i((points[index] * 20.0).round())
			if seen.has(key):
				group[find.call(p)] = find.call(seen[key])
			else:
				seen[key] = p
	var size := {}
	for p in polygons.size():
		var root: int = find.call(p)
		size[root] = size.get(root, 0) + 1
	var yard := 0
	for root: int in size:
		if size[root] > size.get(yard, 0):
			yard = root
	mesh.clear_polygons()
	for p in polygons.size():
		if find.call(p) == yard:
			mesh.add_polygon(polygons[p])
