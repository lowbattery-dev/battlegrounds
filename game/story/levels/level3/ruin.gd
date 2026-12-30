extends Node3D
## What the shell leaves of the desk's east end: a ragged hole through the wall and ceiling, rubble,
## torn steel, scorching, small fires and smoke. It cuts the map's own meshes, and puts them back.

const Make := preload("res://story/levels/level3/make.gd")
const UP := RelayStation.UP
const BLAST := Vector3(0.95, UP + 1.25, 5.0)
const RADIUS := 1.55

## Each cut mesh: the view, its own mesh and overrides, and the mesh with the hole.
var _cut: Array = []
var standing: bool = true
var _noise := FastNoiseLite.new()
var _smoke: float = 0.0


## Work the hole out ahead, while the level loads: it takes a second or two.
func prepare(map: BattleMap) -> void:
	_noise.seed = 9
	_noise.frequency = 1.7
	for node in map.find_children("*", "MeshInstance3D", true, false):
		_punch(node as MeshInstance3D)


func apply(walls: ShaderMaterial) -> void:
	if not standing:
		return
	standing = false
	for entry: Array in _cut:
		var view: MeshInstance3D = entry[0]
		var same := (entry[3] as Mesh).get_surface_count() == (entry[1] as Mesh).get_surface_count()
		view.mesh = entry[3]
		# Keep what the night has put over a surface, unless the surfaces moved.
		for i in (0 if same else entry[2].size()):
			view.set_surface_override_material(i, null)
	# The glass near it goes too.
	Hazards.blasted(get_tree(), BLAST, 4.5, null)
	_debris(walls)
	for spot: Array in [[Vector3(0.35, UP + 0.02, 4.0), 0.55], [Vector3(2.5, UP + 0.02, 4.6), 0.35]]:
		var fire := Flames.make(self, spot[0])
		fire.scale = Vector3.ONE * float(spot[1])
	_scorch(Vector3(0.9, UP + 0.04, 3.7), Basis.IDENTITY, 3.2)
	_scorch(Vector3(2.6, UP + 1.3, 5.09), Basis(Vector3.RIGHT, -PI * 0.5), 2.0)
	_scorch(Vector3(-0.8, UP + 2.2, 5.09), Basis(Vector3.RIGHT, -PI * 0.5), 1.6)


## The building whole again, for a checkpoint before the shell.
func restore() -> void:
	if standing:
		return
	standing = true
	for entry: Array in _cut:
		var view: MeshInstance3D = entry[0]
		view.mesh = entry[1]
		for i in entry[2].size():
			view.set_surface_override_material(i, entry[2][i])
	for child in get_children():
		child.queue_free()





## Black smoke off the burning papers and out of the hole.
func _process(delta: float) -> void:
	_smoke -= delta
	if standing or _smoke > 0.0:
		return
	_smoke = 0.3
	Fx.puff(Vector3(0.5, UP + 0.5, 4.1) + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3)), Vector3(0.1, 1.0, 0.45), 1.5, Color(0.07, 0.065, 0.06, 0.4))


func _inside(point: Vector3) -> bool:
	return point.distance_to(BLAST) < RADIUS * (1.0 + _noise.get_noise_3dv(point) * 0.55)


## Cut a ragged ball out of one mesh: triangles near the edge are split until the edge is fine.
func _punch(view: MeshInstance3D) -> void:
	var mesh := view.mesh as ArrayMesh
	if mesh == null:
		return
	var ball := AABB(BLAST - Vector3.ONE * RADIUS * 1.4, Vector3.ONE * RADIUS * 2.8)
	var to_world := view.global_transform
	if not (to_world * mesh.get_aabb()).intersects(ball):
		return
	var made := ArrayMesh.new()
	var materials: Array = []
	var overrides: Array = []
	var changed := false
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		overrides.append(view.get_surface_override_material(s))
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			index = arrays[Mesh.ARRAY_INDEX]
		else:
			for i in points.size():
				index.append(i)
		var out := PackedInt32Array()
		var extra: Array = []
		for t in index.size() / 3:
			var tri := [index[t * 3], index[t * 3 + 1], index[t * 3 + 2]]
			var a := to_world * points[tri[0]]
			var b := to_world * points[tri[1]]
			var c := to_world * points[tri[2]]
			var box := AABB(a, Vector3.ZERO).expand(b).expand(c)
			if not box.grow(0.001).intersects(ball):
				out.append_array(PackedInt32Array(tri))
				continue
			changed = true
			_split([[a, [1.0, 0.0, 0.0]], [b, [0.0, 1.0, 0.0]], [c, [0.0, 0.0, 1.0]]], tri, extra, 0)
		var built := _join(arrays, out, extra)
		if (built[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			continue
		var flags := 0
		if built[Mesh.ARRAY_CUSTOM0] != null:
			flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, built, [], {}, flags)
		materials.append(view.get_active_material(s))
	if not changed:
		return
	for i in materials.size():
		made.surface_set_material(i, materials[i])
	_cut.append([view, mesh, overrides, made])


## corners: [place, weights of the first triangle's corners]. Keeps the pieces outside the ball.
func _split(corners: Array, tri: Array, extra: Array, depth: int) -> void:
	var a: Vector3 = corners[0][0]
	var b: Vector3 = corners[1][0]
	var c: Vector3 = corners[2][0]
	var lengths := [a.distance_to(b), b.distance_to(c), c.distance_to(a)]
	var longest := 0
	for i in 3:
		if lengths[i] > lengths[longest]:
			longest = i
	var middle := (a + b + c) / 3.0
	var reach: float = maxf(middle.distance_to(a), maxf(middle.distance_to(b), middle.distance_to(c)))
	var far := middle.distance_to(BLAST)
	if far - reach > RADIUS * 1.35:
		extra.append([tri, corners])
		return
	if far + reach < RADIUS * 0.65:
		return
	if lengths[longest] < 0.17 or depth > 14:
		if not _inside(middle):
			extra.append([tri, corners])
		return
	var one: Array = corners[longest]
	var two: Array = corners[(longest + 1) % 3]
	var other: Array = corners[(longest + 2) % 3]
	var weights: Array = []
	for i in 3:
		weights.append((one[1][i] + two[1][i]) * 0.5)
	var half := [((one[0] as Vector3) + (two[0] as Vector3)) * 0.5, weights]
	_split([one, half, other], tri, extra, depth + 1)
	_split([half, two, other], tri, extra, depth + 1)


## The kept whole triangles and the kept pieces, with every corner's values mixed for the new ones.
## Each array is held by its own type: appending through a Variant would copy it every time.
func _join(arrays: Array, whole: PackedInt32Array, pieces: Array) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var custom: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0] if arrays[Mesh.ARRAY_CUSTOM0] != null else PackedFloat32Array()
	var index := whole.duplicate()
	var new_points := points.duplicate()
	var new_normals := normals.duplicate()
	var new_colors := colors.duplicate()
	var new_uvs := uvs.duplicate()
	var new_tangents := tangents.duplicate()
	var new_custom := custom.duplicate()
	for piece: Array in pieces:
		var i0: int = piece[0][0]
		var i1: int = piece[0][1]
		var i2: int = piece[0][2]
		for corner: Array in piece[1]:
			var w: Array = corner[1]
			index.append(new_points.size())
			new_points.append(points[i0] * float(w[0]) + points[i1] * float(w[1]) + points[i2] * float(w[2]))
			if not normals.is_empty():
				new_normals.append((normals[i0] * float(w[0]) + normals[i1] * float(w[1]) + normals[i2] * float(w[2])).normalized())
			if not colors.is_empty():
				new_colors.append(colors[i0] * float(w[0]) + colors[i1] * float(w[1]) + colors[i2] * float(w[2]))
			if not uvs.is_empty():
				new_uvs.append(uvs[i0] * float(w[0]) + uvs[i1] * float(w[1]) + uvs[i2] * float(w[2]))
			if not tangents.is_empty():
				for k in 4:
					new_tangents.append(tangents[i0 * 4 + k])
			if not custom.is_empty():
				for k in 4:
					new_custom.append(custom[i0 * 4 + k])
	var out := arrays.duplicate()
	out[Mesh.ARRAY_VERTEX] = new_points
	if not normals.is_empty():
		out[Mesh.ARRAY_NORMAL] = new_normals
	if not colors.is_empty():
		out[Mesh.ARRAY_COLOR] = new_colors
	if not uvs.is_empty():
		out[Mesh.ARRAY_TEX_UV] = new_uvs
	if not tangents.is_empty():
		out[Mesh.ARRAY_TANGENT] = new_tangents
	if not custom.is_empty():
		out[Mesh.ARRAY_CUSTOM0] = new_custom
	out[Mesh.ARRAY_INDEX] = index
	return out


## Broken masonry round the rim and across the floor, splintered boards, torn frames and cables.
func _debris(walls: ShaderMaterial) -> void:
	var kit := Make.kit(self)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	# The rim: broken bricks and plaster filling the thickness of the wall.
	kit.surf = DrydockSurf.BRICK
	for i in 90:
		var angle := rng.randf() * TAU
		var far := RADIUS * (1.0 + rng.randf_range(-0.04, 0.16))
		var at := Vector3(BLAST.x + cos(angle) * far, BLAST.y + sin(angle) * far, rng.randf_range(5.16, 5.44))
		if at.y < UP + 0.1 or at.y > UP + 2.9:
			continue
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4), angle + rng.randf_range(-0.6, 0.6)))
		var tone := Color(0.34, 0.29, 0.27) if i % 3 else Color(0.5, 0.48, 0.43)
		kit.box_xf(Transform3D(turn, at), Vector3(rng.randf_range(0.1, 0.22), rng.randf_range(0.06, 0.12), rng.randf_range(0.08, 0.2)), tone.darkened(rng.randf() * 0.3))
	# Heaps on the floor, thickest under the hole.
	for i in 130:
		var spread := rng.randf() * rng.randf()
		var angle := rng.randf_range(PI * 0.75, PI * 2.25)
		var at := Vector3(BLAST.x + cos(angle) * spread * 3.0, UP + 0.02 + (1.0 - spread) * rng.randf() * 0.16, minf(4.9 + sin(angle) * spread * 3.0, 5.0))
		var size := Vector3(rng.randf_range(0.05, 0.3), rng.randf_range(0.03, 0.1), rng.randf_range(0.05, 0.2)) * (1.25 - spread)
		kit.surf = DrydockSurf.BRICK if i % 4 else MapSurf.CONCRETE_DIRTY
		kit.box_xf(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), at),
				size, Color(0.36, 0.31, 0.28).darkened(rng.randf() * 0.35))
	kit.surf = MapSurf.PLANKS
	for i in 14:
		var from := Vector3(rng.randf_range(-0.3, 2.2), UP + 0.08 + rng.randf() * 0.2, rng.randf_range(3.3, 4.9))
		var way := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.1, 0.35), rng.randf_range(-1, 1)).normalized()
		kit.bar(from, from + way * rng.randf_range(0.4, 1.2), rng.randf_range(0.03, 0.09), Color(0.3, 0.22, 0.14).darkened(rng.randf() * 0.4), &"", MapKit.Kind.MATTE)
	kit.surf = MapSurf.RUST
	# The window frame, torn and bent inwards; cables hanging from the ceiling.
	for bend: Array in [[Vector3(0.0, UP + 0.95, 5.3), Vector3(0.5, UP + 1.5, 4.7)], [Vector3(0.5, UP + 1.5, 4.7), Vector3(0.35, UP + 1.9, 4.3)],
			[Vector3(2.2, UP + 2.35, 5.3), Vector3(1.6, UP + 1.9, 4.9)], [Vector3(2.3, UP + 0.95, 5.25), Vector3(1.8, UP + 0.6, 4.6)]]:
		kit.bar(bend[0], bend[1], 0.05, Color(0.1, 0.11, 0.11))
	for hang: Array in [[Vector3(0.3, 6.33, 4.4), 1.3], [Vector3(1.5, 6.33, 3.9), 1.9], [Vector3(1.9, 6.33, 4.8), 0.8]]:
		var top: Vector3 = hang[0]
		var low := top + Vector3(rng.randf_range(-0.2, 0.2), -float(hang[1]), rng.randf_range(-0.2, 0.2))
		kit.bar(top, top.lerp(low, 0.55) + Vector3(0.09, 0, 0), 0.022, Color(0.03, 0.03, 0.035), &"", MapKit.Kind.MATTE)
		kit.bar(top.lerp(low, 0.55) + Vector3(0.09, 0, 0), low, 0.022, Color(0.03, 0.03, 0.035), &"", MapKit.Kind.MATTE)
	Make.finish(kit, walls)


## A soft black burn on a surface.
func _scorch(at: Vector3, turn: Basis, size: float) -> void:
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var off := Vector2(x - 63.5, y - 63.5) / 63.5
			var ragged := off.length() + _noise.get_noise_2d(x * 0.07 + at.x * 9.0, y * 0.07) * 0.35
			image.set_pixel(x, y, Color(0.015, 0.013, 0.012, clampf((0.92 - ragged) * 1.4, 0.0, 0.86)))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = ImageTexture.create_from_image(image)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.orientation = PlaneMesh.FACE_Y
	quad.material = material
	var view := MeshInstance3D.new()
	view.mesh = quad
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	view.transform = Transform3D(turn, at)
