class_name CoverFinder
extends Resource
## Finds places to hide behind on a map: walks the edges of the navigation mesh (they run along walls and
## crates), feels for what is there with rays, and keeps a thinned set of BattleMap.Cover. The set can be
## saved as a resource, so a map need not look again every time.

## Feel for something solid at knee height and at head height.
const LOW_RAY := 0.6
const HIGH_RAY := 1.45
const REACH := 1.3
## Feet stay this far from what hides them.
const STAND_OFF := 0.45
const SAMPLE := 0.6
## Two covers facing the same way are at least this far apart.
const APART := 1.7

@export var ats := PackedVector3Array()
@export var faces := PackedVector3Array()
@export var peeks := PackedVector3Array()
@export var lows := PackedByteArray()


## Every good cover on a map. The map's colliders must be in "space" and its mesh baked.
static func find(region: NavigationRegion3D, space: PhysicsDirectSpaceState3D) -> Array[BattleMap.Cover]:
	var mesh := region.navigation_mesh
	var found: Array[BattleMap.Cover] = []
	if mesh == null:
		return found
	var points := mesh.get_vertices()
	for i in points.size():
		points[i] = region.global_transform * points[i]
	var nav := region.get_navigation_map()
	for edge: Array in _rim(mesh, points):
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var length := along.length()
		if length < 0.05:
			continue
		along /= length
		var out := along.cross(Vector3.UP)
		if out.dot(a - (edge[2] as Vector3)) < 0.0:
			out = -out
		var steps := maxi(1, int(length / SAMPLE))
		for i in steps:
			var cover := _try(space, nav, a.lerp(b, (i + 0.5) / steps), out)
			if cover:
				found.append(cover)
	return _thin(found)


## The edges only one polygon has, each with the middle of that polygon.
static func _rim(mesh: NavigationMesh, points: PackedVector3Array) -> Array:
	var edges := {}
	for p in mesh.get_polygon_count():
		var polygon := mesh.get_polygon(p)
		var middle := Vector3.ZERO
		for index in polygon:
			middle += points[index]
		middle /= polygon.size()
		for i in polygon.size():
			var a := points[polygon[i]]
			var b := points[polygon[(i + 1) % polygon.size()]]
			var key := Vector3i(((a + b) * 10.0).round())
			edges[key] = [] if edges.has(key) else [a, b, middle]
	return edges.values().filter(func(edge: Array) -> bool: return not edge.is_empty())


static func _try(space: PhysicsDirectSpaceState3D, nav: RID, at: Vector3, out: Vector3) -> BattleMap.Cover:
	var floor_hit := _ray(space, at + Vector3.UP * 0.5, at + Vector3.DOWN * 1.0)
	if floor_hit.is_empty():
		return null
	var feet: Vector3 = floor_hit.position
	var from := feet - out * 0.15
	var low := _ray(space, from + Vector3.UP * LOW_RAY, from + Vector3.UP * LOW_RAY + out * REACH)
	if low.is_empty() or absf(low.normal.y) > 0.4:
		return null
	var facing := Vector3(-low.normal.x, 0.0, -low.normal.z).normalized()
	var spot: Vector3 = Vector3(low.position.x, feet.y, low.position.z) - facing * STAND_OFF
	if not _walkable(nav, spot):
		return null
	var side := facing.cross(Vector3.UP)
	# Wide enough to hide both shoulders.
	for shoulder: float in [-0.3, 0.3]:
		var origin := spot + side * shoulder + Vector3.UP * LOW_RAY
		if _ray(space, origin, origin + facing * (STAND_OFF + 0.4)).is_empty():
			return null
	var cover := BattleMap.Cover.new()
	cover.at = spot
	cover.faces = facing
	cover.peek = spot
	var head := spot + Vector3.UP * HIGH_RAY
	cover.low = _ray(space, head, head + facing * (STAND_OFF + 0.6)).is_empty()
	if not cover.low:
		# Behind a wall the body must be well in from its edge, or a shoulder shows.
		for shoulder: float in [-0.65, 0.65]:
			var chest := spot + side * shoulder + Vector3.UP * HIGH_RAY
			if _ray(space, chest, chest + facing * (STAND_OFF + 0.6)).is_empty():
				return null
		cover.peek = _peek(space, nav, spot, facing, side)
		if cover.peek == Vector3.INF:
			return null
	return cover


## The nearest step to either side from which one can see past.
static func _peek(space: PhysicsDirectSpaceState3D, nav: RID, spot: Vector3, facing: Vector3, side: Vector3) -> Vector3:
	for step: float in [0.8, -0.8, 1.1, -1.1, 1.4, -1.4, 1.8, -1.8]:
		var there := spot + side * step
		var eye := there + Vector3.UP * HIGH_RAY
		if not _walkable(nav, there) or not _ray(space, spot + Vector3.UP * 0.9, there + Vector3.UP * 0.9).is_empty():
			continue
		if _ray(space, eye, eye + facing * 3.0).is_empty():
			# A little further, so the gun clears the edge too.
			var further := there + side * signf(step) * 0.3
			return further if _walkable(nav, further) else there
	return Vector3.INF


static func _walkable(nav: RID, point: Vector3) -> bool:
	var near := NavigationServer3D.map_get_closest_point(nav, point)
	return Vector2(near.x - point.x, near.z - point.z).length() < 0.25 and absf(near.y - point.y) < 0.6


static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


static func _thin(all: Array[BattleMap.Cover]) -> Array[BattleMap.Cover]:
	var kept: Array[BattleMap.Cover] = []
	for cover in all:
		var room := true
		for other in kept:
			if other.at.distance_to(cover.at) < APART and other.faces.dot(cover.faces) > 0.6:
				room = false
				break
		if room:
			kept.append(cover)
	return kept


static func save(covers: Array[BattleMap.Cover], path: String) -> Error:
	var set := CoverFinder.new()
	for cover in covers:
		set.ats.append(cover.at)
		set.faces.append(cover.faces)
		set.peeks.append(cover.peek)
		set.lows.append(int(cover.low))
	return ResourceSaver.save(set, path)


static func load_covers(path: String) -> Array[BattleMap.Cover]:
	var covers: Array[BattleMap.Cover] = []
	var set := load(path) as CoverFinder
	if set == null:
		return covers
	for i in set.ats.size():
		var cover := BattleMap.Cover.new()
		cover.at = set.ats[i]
		cover.faces = set.faces[i]
		cover.peek = set.peeks[i]
		cover.low = set.lows[i] == 1
		covers.append(cover)
	return covers
