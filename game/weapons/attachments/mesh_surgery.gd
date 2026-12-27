extends Object
## Work on a gun's meshes: find the separate pieces they are made of, take off the iron sights a new sight
## would hide behind, make a magazine longer, and tape a second one to it.


## Between two taped magazines, and how much lower the spare sits.
const PAIR_GAP := 0.0025
const PAIR_DROP := 0.022


## Which triangles belong to which piece: pieces share no corners. Returns a piece number per triangle.
static func pieces(arrays: Array) -> PackedInt32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var same := {}
	var parent := PackedInt32Array()
	parent.resize(points.size())
	for i in points.size():
		# Corners split by the texture's seams are still one corner.
		var key := Vector3i((points[i] * 20000.0).round())
		if not same.has(key):
			same[key] = i
		parent[i] = same[key]
	for t in range(0, index.size(), 3):
		var a := _root(parent, index[t])
		for k in [1, 2]:
			var b := _root(parent, index[t + k])
			if a != b:
				parent[b] = a
	var out := PackedInt32Array()
	out.resize(index.size() / 3)
	for t in out.size():
		out[t] = _root(parent, index[t * 3])
	return out


static func _root(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


## Each piece's bounds.
static func bounds_of(arrays: Array, of: PackedInt32Array) -> Dictionary:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var out := {}
	for t in of.size():
		var piece := of[t]
		for k in 3:
			var at := points[index[t * 3 + k]]
			if out.has(piece):
				out[piece] = (out[piece] as AABB).expand(at)
			else:
				out[piece] = AABB(at, Vector3.ZERO)
	return out


## Which triangles belong to the pieces "gone" says yes to, as short runs: [all, start, length, ...].
## Finding pieces is slow, so make_mounts.gd does it once and stores this.
static func runs(mesh: Mesh, gone: Callable) -> Array:
	var arrays := mesh.surface_get_arrays(0)
	var of := pieces(arrays)
	var boxes := bounds_of(arrays, of)
	var dropped := {}
	for piece: int in boxes:
		if gone.call(boxes[piece] as AABB):
			dropped[piece] = true
	var out := [of.size()]
	for t in of.size():
		if not dropped.has(of[t]):
			continue
		if out.size() > 1 and out[-2] + out[-1] == t:
			out[-1] += 1
		else:
			out.append_array([t, 1])
	return out


## Whether runs were worked out from this very mesh, not an earlier shape of the gun.
static func fits(mesh: Mesh, found: Array) -> bool:
	return mesh.surface_get_array_index_len(0) == int(found[0]) * 3


## The mesh without those triangles. null if nothing is left.
static func without(mesh: Mesh, found: Array) -> Mesh:
	if found.size() < 2:
		return mesh
	var arrays := mesh.surface_get_arrays(0)
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	var from := 0
	for i in range(1, found.size(), 2):
		kept.append_array(index.slice(from, int(found[i]) * 3))
		from = (int(found[i]) + int(found[i + 1])) * 3
	kept.append_array(index.slice(from))
	if kept.is_empty():
		return null
	arrays[Mesh.ARRAY_INDEX] = kept
	return _built(arrays)


## No simpler copies are made: these are only seen close up, and making them takes longer than the rest.
static func _built(arrays: Array) -> ArrayMesh:
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


## Everything near the bore ahead of "from" moves "by" metres back along the gun (forward if "by" is
## less than none), so that a bare barrel gets shorter or longer. What a shorter one takes in is
## pressed flat.
static func moved_end(mesh: Mesh, from: float, by: float, bore: float) -> Mesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var past := from + maxf(by, 0.0)
	for i in points.size():
		var z := points[i].z
		# A front sight or a lug up to a hand's width off the bore goes with its barrel.
		if Vector2(points[i].x, points[i].y - bore).length() > 0.09:
			continue
		if z < from:
			points[i].z = z + by
		elif z < past:
			points[i].z = past
	arrays[Mesh.ARRAY_VERTEX] = points
	return _built(arrays)


## The magazine drawn out to hold half as many again. "way" is the way it leaves the gun. The lower half
## moves along the line its own bottom already follows, so a curved magazine stays curved.
static func longer(mesh: Mesh, way: Vector3, share: float) -> Mesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var low := INF
	var high := -INF
	for p in points:
		var depth := p.dot(way)
		low = minf(low, depth)
		high = maxf(high, depth)
	var length := high - low
	var near := _middle(points, way, low + length * 0.5, low + length * 0.68)
	var far := _middle(points, way, low + length * 0.82, high)
	var on := (far - near).normalized() if far.distance_to(near) > 0.01 else way
	on = (on + way).normalized()
	for i in points.size():
		var t := (points[i].dot(way) - low) / length
		points[i] += on * length * share * smoothstep(0.3, 0.6, t)
	arrays[Mesh.ARRAY_VERTEX] = points
	return _built(arrays)


static func _middle(points: PackedVector3Array, way: Vector3, from: float, to: float) -> Vector3:
	var box := AABB()
	var some := false
	for p in points:
		var depth := p.dot(way)
		if depth >= from and depth <= to:
			box = box.expand(p) if some else AABB(p, Vector3.ZERO)
			some = true
	return box.get_center()


## Two magazines side by side and the same way up, as a coupler holds them: the spare on the left, set a
## little lower so both mouths are seen. It is a copy of the first, so a curved pair touch all the way down.
## Returns [mesh, the move that brings the spare to where the first one was].
static func taped(mesh: Mesh) -> Array:
	var shift := Vector3(mesh.get_aabb().size.x + PAIR_GAP, PAIR_DROP, 0.0)
	var tool := SurfaceTool.new()
	tool.append_from(mesh, 0, Transform3D.IDENTITY)
	tool.append_from(mesh, 0, Transform3D(Basis.IDENTITY, -shift))
	var joined := tool.commit()
	return [_built(joined.surface_get_arrays(0)), shift]


## Highest point of the meshes on a vertical line, or "otherwise" if it meets nothing.
static func top_at(triangles: PackedVector3Array, x: float, z: float, otherwise: float) -> float:
	var best := otherwise
	var at := Vector2(x, z)
	for t in range(0, triangles.size(), 3):
		var a := Vector2(triangles[t].x, triangles[t].z)
		var b := Vector2(triangles[t + 1].x, triangles[t + 1].z)
		var c := Vector2(triangles[t + 2].x, triangles[t + 2].z)
		var den := (b - a).cross(c - a)
		if absf(den) < 1.0e-9:
			continue
		var u := (at - a).cross(c - a) / den
		var v := (b - a).cross(at - a) / den
		if u < -0.001 or v < -0.001 or u + v > 1.001:
			continue
		var y: float = triangles[t].y + (triangles[t + 1].y - triangles[t].y) * u + (triangles[t + 2].y - triangles[t].y) * v
		best = maxf(best, y)
	return best


## The triangles that cross the gun's middle, the only ones a line down the middle can meet.
static func middle_slice(triangles: PackedVector3Array, half: float = 0.012) -> PackedVector3Array:
	var out := PackedVector3Array()
	for t in range(0, triangles.size(), 3):
		var a := triangles[t]
		var b := triangles[t + 1]
		var c := triangles[t + 2]
		if minf(a.x, minf(b.x, c.x)) <= half and maxf(a.x, maxf(b.x, c.x)) >= -half:
			out.append(a)
			out.append(b)
			out.append(c)
	return out


## The same triangles upside down, so that the top of them is the bottom of these.
static func flipped(triangles: PackedVector3Array) -> PackedVector3Array:
	var out := triangles.duplicate()
	for i in out.size():
		out[i].y = -out[i].y
	return out


## All corners of all triangles of these parts of a gun, three to a triangle.
static func soup(model: GunModel, parts: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for part: StringName in parts:
		if model.parts.has(part):
			out.append_array(model.parts[part].get_faces())
	return out
