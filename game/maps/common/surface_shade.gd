class_name SurfaceShade
extends Object
## Works out once, when a map is baked, what its surface shader (surface.gdshaderinc) would otherwise
## work out for every pixel of every picture with loops over places: how near oil, trodden ways and
## doors are, and damp. Corners that are the same are shared, so that the chip works each out only
## once, and big faces are cut into smaller pieces, so that there are corners enough to carry it.

## The longest edge of a piece, and the shorter ones on a floor near a trodden way and near oil,
## whose blots are small. More pieces cost the chip more than they show.
const PIECE := 4.5
const NEAR_WAY := 1.6
const NEAR_OIL := 0.8
const FLOORS: Array[float] = [0.0, -1.6]

var _noise: PackedByteArray
var _noise_wide: int
var _stains: PackedVector3Array
var _paths: PackedVector4Array
var _doors: PackedVector3Array


## setting: "stains" (x, z, width), "paths" (from x, z, to x, z) and "doors" (x, z, floor height).
func _init(setting: Dictionary) -> void:
	_stains = setting.get("stains", PackedVector3Array())
	_paths = setting.get("paths", PackedVector4Array())
	_doors = setting.get("doors", PackedVector3Array())
	var image := MapSurf.noise_picture().duplicate() as Image
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	_noise_wide = image.get_width()
	_noise = image.get_data()


## Whether a mesh's corners carry the values already.
static func done(mesh: ArrayMesh) -> bool:
	return mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM1 != 0


## A mesh of the kit's solids, cut, shared and shaded; the material stays. Positions are taken as
## the map's own.
func mesh(from: ArrayMesh) -> ArrayMesh:
	# First the corners that are the same in everything become one (the engine does this).
	var tool := SurfaceTool.new()
	tool.create_from(from, 0)
	tool.index()
	var arrays := tool.commit_to_arrays()
	# The mesh's own lists, which grow as pieces are cut: midpoints go on the end.
	var lists := _Lists.new()
	lists.points = arrays[Mesh.ARRAY_VERTEX]
	lists.normals = arrays[Mesh.ARRAY_NORMAL]
	lists.colors = arrays[Mesh.ARRAY_COLOR]
	lists.uvs = arrays[Mesh.ARRAY_TEX_UV]
	lists.tangents = arrays[Mesh.ARRAY_TANGENT]
	lists.kit = arrays[Mesh.ARRAY_CUSTOM0]
	var given: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, given.size(), 3):
		_cut(given[i], given[i + 1], given[i + 2], lists, 0)
	var corners := lists.points.size()
	var floors := PackedByteArray()
	floors.resize(corners * 4)
	# Many corners stand at the same place: each place is worked out once.
	var known := {}
	for i in corners:
		var at := lists.points[i]
		var key := Vector3i((at * 500.0).round())
		var value: int = known.get(key, -1)
		if value < 0:
			# The large patch also makes the edge of a trodden way ragged.
			var patch := noise(at.x * 0.041 + at.y * 0.029, at.z * 0.041 + at.y * 0.047)
			value = ground(at, patch.a).to_abgr32()
			known[key] = value
		floors.encode_u32(i * 4, value)
	arrays[Mesh.ARRAY_VERTEX] = lists.points
	arrays[Mesh.ARRAY_NORMAL] = lists.normals
	arrays[Mesh.ARRAY_COLOR] = lists.colors
	arrays[Mesh.ARRAY_TEX_UV] = lists.uvs
	arrays[Mesh.ARRAY_TANGENT] = lists.tangents
	arrays[Mesh.ARRAY_CUSTOM0] = lists.kit
	arrays[Mesh.ARRAY_CUSTOM1] = floors
	arrays[Mesh.ARRAY_INDEX] = lists.indices
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	made.surface_set_material(0, from.surface_get_material(0))
	return made


## Halve the longest edge that is too long, until none is. Whether an edge is too long depends only
## on the edge, so the triangle on its other side cuts it at the same place and no crack opens.
func _cut(a: int, b: int, c: int, lists: _Lists, depth: int) -> void:
	var p := lists.points[a]
	var q := lists.points[b]
	var r := lists.points[c]
	var over_pq := p.distance_to(q) / _longest((p + q) * 0.5)
	var over_qr := q.distance_to(r) / _longest((q + r) * 0.5)
	var over_rp := r.distance_to(p) / _longest((r + p) * 0.5)
	var worst := maxf(over_pq, maxf(over_qr, over_rp))
	# (A sliver can ask for cut after cut; twenty halvings are far more than any face needs.)
	if not worst > 1.0 or depth > 20:
		lists.indices.append(a)
		lists.indices.append(b)
		lists.indices.append(c)
	elif worst == over_pq:
		var m := lists.between(a, b)
		_cut(a, m, c, lists, depth + 1)
		_cut(m, b, c, lists, depth + 1)
	elif worst == over_qr:
		var m := lists.between(b, c)
		_cut(b, m, a, lists, depth + 1)
		_cut(m, c, a, lists, depth + 1)
	else:
		var m := lists.between(c, a)
		_cut(c, m, b, lists, depth + 1)
		_cut(m, a, b, lists, depth + 1)


func _longest(at: Vector3) -> float:
	if not FLOORS.any(func(level: float) -> bool: return absf(at.y - level) < 0.15):
		return PIECE
	for stain in _stains:
		if absf(at.x - stain.x) < stain.z + 0.5 and absf(at.z - stain.y) < stain.z + 0.5:
			return NEAR_OIL
	return NEAR_WAY if _way(Vector2(at.x, at.z)) < 2.0 else PIECE


## Metres to the nearest trodden way.
func _way(spot: Vector2) -> float:
	var way := 2.55
	for path in _paths:
		var a := Vector2(path.x, path.y)
		var run := Vector2(path.z, path.w) - a
		var t := clampf((spot - a).dot(run) / run.length_squared(), 0.0, 1.0)
		way = minf(way, spot.distance_to(a + run * t))
	return way


## The noise picture at a spot, between its four nearest dots; each channel 0 to 1.
func noise(u: float, v: float) -> Color:
	var x := fposmod(u, 1.0) * _noise_wide - 0.5
	var y := fposmod(v, 1.0) * _noise_wide - 0.5
	var x0 := floori(x)
	var y0 := floori(y)
	var fx := x - x0
	var fy := y - y0
	var a := posmod(y0, _noise_wide) * _noise_wide
	var b := posmod(y0 + 1, _noise_wide) * _noise_wide
	var i := posmod(x0, _noise_wide)
	var j := posmod(x0 + 1, _noise_wide)
	var out := Color()
	for c in 4:
		out[c] = lerpf(lerpf(_noise[(a + i) * 4 + c], _noise[(a + j) * 4 + c], fx),
				lerpf(_noise[(b + i) * 4 + c], _noise[(b + j) * 4 + c], fx), fy) / 255.0
	return out


## Metres to the nearest oil (in shares of its width), way and door, and the damp noise.
func ground(at: Vector3, patch_a: float) -> Color:
	var spot := Vector2(at.x, at.z)
	var oil := 2.55
	if not _stains.is_empty():
		for stain in _stains:
			oil = minf(oil, spot.distance_to(Vector2(stain.x, stain.y)) / stain.z)
		oil += (noise(at.x * 0.31, at.z * 0.31).g - 0.5) * 0.9
	var way := _way(spot) + (patch_a - 0.5) * 1.4
	var door := 2.55
	for one in _doors:
		door = minf(door, spot.distance_to(Vector2(one.x, one.y)) + absf(at.y - one.z - 1.15) * 1.6)
	var damp := noise(at.x * 0.027 + 0.3, at.z * 0.027 + 0.3).b
	return Color(clampf(oil / 2.55, 0.0, 1.0), clampf(way / 2.55, 0.0, 1.0), clampf(door / 2.55, 0.0, 1.0), damp)


## A mesh's lists while it is being cut.
class _Lists:
	var points: PackedVector3Array
	var normals: PackedVector3Array
	var colors: PackedColorArray
	var uvs: PackedVector2Array
	var tangents: PackedFloat32Array
	var kit: PackedFloat32Array
	var indices := PackedInt32Array()
	var halves := {}

	## The corner half way between two, and its number: the same for the faces on both sides.
	func between(a: int, b: int) -> int:
		var edge := Vector2i(mini(a, b), maxi(a, b))
		var known: int = halves.get(edge, -1)
		if known >= 0:
			return known
		halves[edge] = points.size()
		points.append((points[a] + points[b]) * 0.5)
		normals.append((normals[a] + normals[b]).normalized())
		colors.append(colors[a].lerp(colors[b], 0.5))
		uvs.append((uvs[a] + uvs[b]) * 0.5)
		for i in 4:
			tangents.append(tangents[a * 4 + i])
		for i in 4:
			kit.append((kit[a * 4 + i] + kit[b * 4 + i]) * 0.5)
		return points.size() - 1


## Every mesh under a node that wears the given material and is not shaded yet. The bake does this
## ahead; here it is for maps drawn afresh.
static func dress(root: Node, material: Material, setting: Dictionary) -> void:
	var shade: SurfaceShade
	for view: Node in root.find_children("*", "MeshInstance3D", true, false):
		var from := (view as MeshInstance3D).mesh as ArrayMesh
		if from == null or from.get_surface_count() != 1 or from.surface_get_material(0) != material:
			continue
		# A few signs wear the same material without the numbers the kit writes.
		if from.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM0 == 0:
			continue
		if done(from) or (view as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if shade == null:
			shade = SurfaceShade.new(setting)
		(view as MeshInstance3D).mesh = shade.mesh(from)


## Shade a kept drawing (the baked scene at "path") and save it again.
static func keep(path: String, setting: Dictionary) -> Error:
	var started := Time.get_ticks_msec()
	var shade := SurfaceShade.new(setting)
	var kept := (load(path) as PackedScene).instantiate()
	for view: Node in kept.get_children():
		if view is MeshInstance3D and view.get_meta(&"group") in [MapKit.Group.WORLD, MapKit.Group.PLAIN]:
			(view as MeshInstance3D).mesh = shade.mesh((view as MeshInstance3D).mesh as ArrayMesh)
	var packed := PackedScene.new()
	packed.pack(kept)
	var error := ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS)
	kept.free()
	print("corners shaded in ", Time.get_ticks_msec() - started, " ms")
	return error
