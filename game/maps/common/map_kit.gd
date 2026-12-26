class_name MapKit
extends Node3D
## Builds a map out of simple solids. All geometry is merged into a few meshes with
## vertex colours, and the matching box and convex colliders go on one body per surface.
## Make shapes, then call finish() once.

## The physics layer that stops people but not bullets.
const BOUNDS := 0b10000
const Kind := MapMaterials.Kind
## Meshes are cut into squares this wide, so what is behind the camera is not drawn.
const CHUNK := 48.0
## Parts thinner than this get plain edges: a chamfer there cannot be seen.
const CHAMFER_FROM := 0.15
## Sides of things are darkened from their base up to this height.
const SHADE_HEIGHT := 0.45
const SHADE_AT_BASE := 0.68


class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()


## Set before making shapes. Far scenery uses a huge chunk and casts no shadows.
var chunk: float = CHUNK
var casts_shadows: bool = true
## How much each face differs in brightness from its neighbours.
var variation: float = 0.035

var _batches := {}
var _bodies := {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 1994


# ------------------------------------------------------------------ solids

## A chamfered box standing anywhere. A surface name gives it a collider too.
func box(at: Vector3, size: Vector3, color: Color, surface: StringName = &"", yaw: float = 0.0,
		chamfer: float = 0.04, kind: Kind = Kind.MATTE) -> void:
	box_xf(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at), size, color, surface, chamfer, kind)


func box_xf(xf: Transform3D, size: Vector3, color: Color, surface: StringName = &"",
		chamfer: float = 0.04, kind: Kind = Kind.MATTE) -> void:
	var bottom := xf.origin.y - size.y * 0.5
	var upright := xf.basis.y.y > 0.99
	var base := bottom if upright and size.y >= 0.4 else NAN
	var h := size * 0.5
	var thinnest := minf(size.x, minf(size.y, size.z))
	var c := 0.0 if thinnest < CHAMFER_FROM else minf(chamfer, thinnest * 0.3)
	var tint := _vary(color)
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var face := PackedVector3Array()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[axis] = h[axis] * side
				p[u] = (h[u] - c) * corner.x
				p[v] = (h[v] - c) * corner.y
				face.append(xf * p)
			polygon(face, xf.origin, _vary(tint), kind, base)
	if c > 0.0:
		var edge := tint.lightened(0.07)
		# The twelve edge strips.
		for axis in 3:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			for su: float in [-1.0, 1.0]:
				for sv: float in [-1.0, 1.0]:
					var strip := PackedVector3Array()
					for end: Array in [[-1.0, true], [1.0, true], [1.0, false], [-1.0, false]]:
						var p := Vector3.ZERO
						p[axis] = (h[axis] - c) * end[0]
						p[u] = (h[u] if end[1] else h[u] - c) * su
						p[v] = (h[v] - c if end[1] else h[v]) * sv
						strip.append(xf * p)
					polygon(strip, xf.origin, edge, kind, base)
		# And the eight corners.
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var s := Vector3(sx, sy, sz)
					var inner := (h - Vector3.ONE * c) * s
					polygon(PackedVector3Array([
						xf * Vector3(h.x * sx, inner.y, inner.z),
						xf * Vector3(inner.x, h.y * sy, inner.z),
						xf * Vector3(inner.x, inner.y, h.z * sz)]), xf.origin, edge, kind, base)
	if surface != &"":
		collide_box(xf, size, surface)
		if upright and bottom < 0.06 and size.y > 0.12:
			contact(Vector3(xf.origin.x, maxf(bottom, 0.0), xf.origin.z), Vector2(size.x, size.z), xf.basis.get_euler().y)


## A flat outline (x, y) pushed to a depth along z, centred on xf. The outline must be convex.
func extrude(xf: Transform3D, outline: PackedVector2Array, depth: float, color: Color,
		surface: StringName = &"", kind: Kind = Kind.MATTE, bevel: float = 0.0) -> void:
	var centre := Vector2.ZERO
	for p in outline:
		centre += p
	centre /= outline.size()
	var inside := xf * Vector3(centre.x, centre.y, 0.0)
	var tint := _vary(color)
	var half := depth * 0.5
	var all := PackedVector3Array()
	var rings: Array[PackedVector3Array] = []
	for side: float in [1.0, -1.0]:
		var face := PackedVector3Array()
		var ring := PackedVector3Array()
		for p in outline:
			var shrunk := p.move_toward(centre, bevel)
			face.append(xf * Vector3(shrunk.x, shrunk.y, half * side))
			ring.append(xf * Vector3(p.x, p.y, (half - bevel) * side))
			all.append(xf * Vector3(p.x, p.y, half * side))
		polygon(face, inside, _vary(tint), kind)
		if bevel > 0.0:
			for i in outline.size():
				var j := (i + 1) % outline.size()
				polygon(PackedVector3Array([face[i], face[j], ring[j], ring[i]]), inside, tint.lightened(0.1), kind)
		rings.append(ring)
	for i in outline.size():
		var j := (i + 1) % outline.size()
		polygon(PackedVector3Array([rings[0][i], rings[0][j], rings[1][j], rings[1][i]]), inside, _vary(tint), kind)
	if surface != &"":
		collide_convex(all, surface)


## A drum or post along the y axis of xf, centred on it.
func cylinder(xf: Transform3D, radius: float, height: float, color: Color, surface: StringName = &"",
		sides: int = 10, kind: Kind = Kind.MATTE, top_radius: float = -1.0) -> void:
	var top := radius if top_radius < 0.0 else top_radius
	var tint := _vary(color)
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for i in sides:
		var a := TAU * i / sides
		low.append(xf * Vector3(cos(a) * radius, -height * 0.5, sin(a) * radius))
		high.append(xf * Vector3(cos(a) * top, height * 0.5, sin(a) * top))
	var base := xf.origin.y - height * 0.5 if xf.basis.y.y > 0.99 and height >= 0.4 else NAN
	for i in sides:
		var j := (i + 1) % sides
		polygon(PackedVector3Array([low[i], low[j], high[j], high[i]]), xf.origin, _vary(tint), kind, base)
	polygon(high, xf.origin, tint.lightened(0.06), kind)
	polygon(low, xf.origin, tint, kind)
	if surface != &"":
		low.append_array(high)
		collide_convex(low, surface)


## A lumpy low-poly boulder.
func rock(at: Vector3, size: Vector3, color: Color, surface: StringName = &"") -> void:
	const T := 1.618
	var corners: Array[Vector3] = [
		Vector3(-1, T, 0), Vector3(1, T, 0), Vector3(-1, -T, 0), Vector3(1, -T, 0),
		Vector3(0, -1, T), Vector3(0, 1, T), Vector3(0, -1, -T), Vector3(0, 1, -T),
		Vector3(T, 0, -1), Vector3(T, 0, 1), Vector3(-T, 0, -1), Vector3(-T, 0, 1)]
	var faces := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2,
		10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10,
		8, 6, 7, 9, 8, 1]
	var turn := Basis(Vector3.UP, _rng.randf() * TAU)
	var points := PackedVector3Array()
	for corner in corners:
		var p := turn * (corner.normalized() * _rng.randf_range(0.7, 1.15))
		points.append(at + p * size * 0.5)
	for i in range(0, faces.size(), 3):
		polygon(PackedVector3Array([points[faces[i]], points[faces[i + 1]], points[faces[i + 2]]]), at, _vary(color, 2.0), Kind.MATTE)
	if surface != &"":
		collide_convex(points, surface)


# ------------------------------------------------------------------ flat things

## Paint on a surface: a rectangle in the x-z plane of xf, facing its y axis.
func paint(xf: Transform3D, size: Vector2, color: Color, kind: Kind = Kind.MATTE) -> void:
	var h := size * 0.5
	polygon(PackedVector3Array([xf * Vector3(-h.x, 0, -h.y), xf * Vector3(h.x, 0, -h.y),
		xf * Vector3(h.x, 0, h.y), xf * Vector3(-h.x, 0, h.y)]), xf.origin - xf.basis.y, _vary(color, 0.5), kind)


## Stencil lettering centred on xf, read from its z side.
func text(xf: Transform3D, string: String, height: float, color: Color, stroke: float = 0.16) -> void:
	var unit := height / 6.0
	var advance := 5.6 * unit
	var width := advance * string.length() - 1.6 * unit
	var half := height * stroke * 0.5
	for i in string.length():
		var x := -width * 0.5 + advance * i
		for line: Array in MapFont.strokes(string[i]):
			for k in range(0, line.size() - 2, 2):
				var a := Vector2(x + line[k] * unit, line[k + 1] * unit - height * 0.5)
				var b := Vector2(x + line[k + 2] * unit, line[k + 3] * unit - height * 0.5)
				var along := (b - a).normalized() * half
				var across := along.orthogonal()
				var face := PackedVector3Array()
				for p: Vector2 in [a - along + across, b + along + across, b + along - across, a - along - across]:
					face.append(xf * Vector3(p.x, p.y, 0.0))
				polygon(face, xf.origin - xf.basis.z, color, Kind.MATTE)


## A soft dark patch on the floor under and around something.
func contact(at: Vector3, size: Vector2, yaw_radians: float = 0.0, strength: float = 0.4, spread: float = 0.4) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw_radians), at + Vector3.UP * 0.028)
	var h := size * 0.5
	var inner: Array[Vector3] = []
	var outer: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		inner.append(xf * Vector3(h.x * corner.x, 0, h.y * corner.y))
		outer.append(xf * Vector3((h.x + spread) * corner.x, 0, (h.y + spread) * corner.y))
	var dark := Color(0, 0, 0, strength)
	var clear := Color(0, 0, 0, 0)
	var batch := _batch(Kind.SHADE, at)
	for i in 4:
		var j := (i + 1) % 4
		_triangle(batch, inner[i], outer[i], outer[j], Vector3.UP, dark, clear, clear)
		_triangle(batch, inner[i], outer[j], inner[j], Vector3.UP, dark, clear, dark)


## Four corners with their own colours, for ground that fades from one kind to another.
func quad(corners: PackedVector3Array, colors: PackedColorArray) -> void:
	var batch := _batch(Kind.MATTE, (corners[0] + corners[2]) * 0.5)
	for tri: Array in [[0, 1, 2], [0, 2, 3]]:
		var a := corners[tri[0]]
		var b := corners[tri[1]]
		var c := corners[tri[2]]
		var normal := (c - a).cross(b - a).normalized()
		if normal.y < 0.0:
			_triangle(batch, a, c, b, -normal, colors[tri[0]], colors[tri[2]], colors[tri[1]])
		else:
			_triangle(batch, a, b, c, normal, colors[tri[0]], colors[tri[1]], colors[tri[2]])


# ------------------------------------------------------------------ raw faces

## One flat convex face, turned to look away from the point "inside".
## With a base height, the part just above it is darkened.
func polygon(points: PackedVector3Array, inside: Vector3, color: Color, kind: Kind, base: float = NAN) -> void:
	var normal := Vector3.ZERO
	var centre := Vector3.ZERO
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		normal += Vector3((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y))
		centre += a
	if normal.length_squared() < 1e-12:
		return
	centre /= points.size()
	normal = normal.normalized()
	# Godot shows the side that winds clockwise.
	if normal.dot(centre - inside) < 0.0:
		normal = -normal
	else:
		# A copy, because the caller may still be using these corners.
		points = points.duplicate()
		points.reverse()
	var batch := _batch(kind, centre)
	if is_nan(base) or absf(normal.y) > 0.6:
		_fan(batch, points, normal, color, NAN)
		return
	var cut := base + SHADE_HEIGHT
	_fan(batch, _clip(points, cut, false), normal, color, base)
	_fan(batch, _clip(points, cut, true), normal, color, base)


func _fan(batch: Batch, points: PackedVector3Array, normal: Vector3, color: Color, base: float) -> void:
	for i in range(1, points.size() - 1):
		var a := points[0]
		var b := points[i]
		var c := points[i + 1]
		_triangle(batch, a, b, c, normal, _shaded(color, a.y, base), _shaded(color, b.y, base), _shaded(color, c.y, base))


func _triangle(batch: Batch, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	batch.points.append(a)
	batch.points.append(b)
	batch.points.append(c)
	batch.normals.append(normal)
	batch.normals.append(normal)
	batch.normals.append(normal)
	batch.colors.append(ca)
	batch.colors.append(cb)
	batch.colors.append(cc)


func _shaded(color: Color, height: float, base: float) -> Color:
	if is_nan(base):
		return color
	var light := lerpf(SHADE_AT_BASE, 1.0, clampf((height - base) / SHADE_HEIGHT, 0.0, 1.0))
	return Color(color.r * light, color.g * light, color.b * light, color.a)


## The part of a face above (or below) a height.
func _clip(points: PackedVector3Array, height: float, above: bool) -> PackedVector3Array:
	var kept := PackedVector3Array()
	var sign := 1.0 if above else -1.0
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var da := (a.y - height) * sign
		var db := (b.y - height) * sign
		if da >= 0.0:
			kept.append(a)
		if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
			kept.append(a.lerp(b, da / (da - db)))
	return kept


func _vary(color: Color, amount: float = 1.0) -> Color:
	var light := 1.0 + _rng.randf_range(-variation, variation) * amount
	return Color(color.r * light, color.g * light, color.b * light, color.a)


func _batch(kind: Kind, at: Vector3) -> Batch:
	var key := Vector3i(floori(at.x / chunk), floori(at.z / chunk), kind)
	if not _batches.has(key):
		_batches[key] = Batch.new()
	return _batches[key]


# ------------------------------------------------------------------ colliders

func collide_box(xf: Transform3D, size: Vector3, surface: StringName) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_add_shape(shape, xf, surface)


## Stops people but not bullets: rails, the edge of the map.
func collide_people(xf: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_add_shape(shape, xf, &"bounds")


func collide_convex(points: PackedVector3Array, surface: StringName) -> void:
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	_add_shape(shape, Transform3D.IDENTITY, surface)


func _add_shape(shape: Shape3D, xf: Transform3D, surface: StringName) -> void:
	if not _bodies.has(surface):
		var body := StaticBody3D.new()
		body.name = "Solid_%s" % surface
		body.collision_layer = BOUNDS if surface == &"bounds" else 1
		body.collision_mask = 0
		body.set_meta(&"surface", surface)
		_bodies[surface] = body
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.transform = xf
	(_bodies[surface] as StaticBody3D).add_child(holder)


# ------------------------------------------------------------------ result

## Turn everything made so far into meshes and bodies under this node.
func finish() -> void:
	for key: Vector3i in _batches:
		var kind := key.z as Kind
		var mesh := ArrayMesh.new()
		_add_surface(mesh, _batches[key], kind)
		var view := MeshInstance3D.new()
		view.mesh = mesh
		if not casts_shadows or kind == Kind.SHADE or kind == Kind.GLOW or kind == Kind.FOLIAGE:
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)
	for surface: StringName in _bodies:
		add_child(_bodies[surface])
	_batches.clear()
	_bodies.clear()


## Everything made so far as one mesh, for things that move on their own.
func take_mesh() -> ArrayMesh:
	var merged := {}
	for key: Vector3i in _batches:
		if not merged.has(key.z):
			merged[key.z] = Batch.new()
		var into: Batch = merged[key.z]
		var from: Batch = _batches[key]
		into.points.append_array(from.points)
		into.normals.append_array(from.normals)
		into.colors.append_array(from.colors)
	var mesh := ArrayMesh.new()
	for kind: int in merged:
		_add_surface(mesh, merged[kind], kind as Kind)
	_batches.clear()
	return mesh


func _add_surface(mesh: ArrayMesh, batch: Batch, kind: Kind) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = batch.points
	arrays[Mesh.ARRAY_NORMAL] = batch.normals
	arrays[Mesh.ARRAY_COLOR] = batch.colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, MapMaterials.of(kind))
