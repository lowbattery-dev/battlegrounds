extends RefCounted
## A small kit for building flat-shaded, vertex-coloured meshes from code.
## Used only by the build tool. Surface finish travels in UV: x is metallic, y is roughness.

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _rng := RandomNumberGenerator.new()

var colour := Color.WHITE
var finish := Vector2(0.0, 0.7)
## Added to everything emitted, so a part can be built at the origin and then placed.
var place := Transform3D.IDENTITY
## How much lighter chamfer faces are than flat ones: worn, light-catching edges.
var edge_light: float = 1.35


func _init(seed_value: int = 1) -> void:
	_rng.seed = seed_value


func paint(new_colour: Color, metallic: float = 0.0, roughness: float = 0.7) -> void:
	colour = new_colour
	finish = Vector2(metallic, roughness)


## One flat triangle facing towards "out", whatever order the corners come in.
func tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, shade: float = 1.0) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1e-16:
		return
	if normal.dot(out) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	normal = (place.basis * normal).normalized()
	var tint := shade * _rng.randf_range(0.965, 1.035)
	var face := Color(colour.r * tint, colour.g * tint, colour.b * tint, colour.a)
	# Godot's front faces wind clockwise.
	for corner: Vector3 in [a, c, b]:
		_verts.append(place * corner)
		_normals.append(normal)
		_colors.append(face)
		_uvs.append(finish)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, shade: float = 1.0) -> void:
	tri(a, b, c, out, shade)
	tri(a, c, d, out, shade)


## Skin a row of rings that all have the same number of points.
func loft(rings: Array, cap_start: bool = true, cap_end: bool = true, shades: Array = []) -> void:
	for i in rings.size() - 1:
		var low: PackedVector3Array = rings[i]
		var high: PackedVector3Array = rings[i + 1]
		var middle := (_centre(low) + _centre(high)) * 0.5
		for j in low.size():
			var k := (j + 1) % low.size()
			var out := (low[j] + low[k] + high[j] + high[k]) * 0.25 - middle
			var shade: float = shades[i] if i < shades.size() else 1.0
			quad(low[j], low[k], high[k], high[j], out, shade)
	if cap_start:
		_cap(rings[0], _centre(rings[0]) - _centre(rings[1]))
	if cap_end:
		_cap(rings[-1], _centre(rings[-1]) - _centre(rings[-2]))


func _cap(outline: PackedVector3Array, out: Vector3) -> void:
	var middle := _centre(outline)
	for j in outline.size():
		tri(middle, outline[j], outline[(j + 1) % outline.size()], out)


func _centre(outline: PackedVector3Array) -> Vector3:
	var sum := Vector3.ZERO
	for point in outline:
		sum += point
	return sum / outline.size()


## A side profile, as (z, y) points, given thickness along x with chamfered edges.
func extrude(profile: PackedVector2Array, x: float, half: float, chamfer: float) -> void:
	chamfer = minf(chamfer, half * 0.9)
	var inner := _inset(profile, chamfer)
	var faces := Geometry2D.triangulate_polygon(inner)
	var turn := 1.0 if _area(profile) > 0.0 else -1.0
	for side: float in [-1.0, 1.0]:
		var face_x := x + half * side
		var rim_x := x + (half - chamfer) * side
		var out := Vector3(side, 0.0, 0.0)
		for i in range(0, faces.size(), 3):
			tri(_side(face_x, inner[faces[i]]), _side(face_x, inner[faces[i + 1]]), _side(face_x, inner[faces[i + 2]]), out)
		for i in profile.size():
			var j := (i + 1) % profile.size()
			var edge := (profile[j] - profile[i]).normalized()
			var away := Vector3(side, -edge.x * turn, edge.y * turn)
			quad(_side(rim_x, profile[i]), _side(rim_x, profile[j]), _side(face_x, inner[j]), _side(face_x, inner[i]), away, edge_light)
	for i in profile.size():
		var j := (i + 1) % profile.size()
		var edge := (profile[j] - profile[i]).normalized()
		var away := Vector3(0.0, -edge.x * turn, edge.y * turn)
		quad(_side(x - half + chamfer, profile[i]), _side(x - half + chamfer, profile[j]),
			_side(x + half - chamfer, profile[j]), _side(x + half - chamfer, profile[i]), away)


func _side(x: float, point: Vector2) -> Vector3:
	return Vector3(x, point.y, point.x)


func _area(profile: PackedVector2Array) -> float:
	var sum := 0.0
	for i in profile.size():
		sum += profile[i].cross(profile[(i + 1) % profile.size()])
	return sum


## Every edge moved inwards by the same distance.
func _inset(profile: PackedVector2Array, distance: float) -> PackedVector2Array:
	var turn := 1.0 if _area(profile) > 0.0 else -1.0
	var result := PackedVector2Array()
	for i in profile.size():
		var before := (profile[i] - profile[i - 1]).normalized().orthogonal() * -turn
		var after := (profile[(i + 1) % profile.size()] - profile[i]).normalized().orthogonal() * -turn
		var miter := (before + after) / maxf(1.0 + before.dot(after), 0.35)
		result.append(profile[i] + miter * distance)
	return result


## A box with all its edges chamfered.
func box(centre: Vector3, size: Vector3, chamfer: float = 0.001, turn: Basis = Basis.IDENTITY) -> void:
	var saved := place
	place = place * Transform3D(turn, centre)
	var h := size * 0.5
	if chamfer < 0.0007:
		# Too small to show an edge: a plain box costs a fifth of the triangles.
		for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			var u := Vector3(axis.y, axis.z, axis.x) * h
			var v := Vector3(axis.z, axis.x, axis.y) * h
			for side: float in [-1.0, 1.0]:
				var mid := axis * h * side
				quad(mid - u - v, mid + u - v, mid + u + v, mid - u + v, axis * side)
		place = saved
		return
	var c := minf(chamfer, minf(h.x, minf(h.y, h.z)) * 0.8)
	extrude(PackedVector2Array([
		Vector2(-h.z + c, -h.y), Vector2(h.z - c, -h.y), Vector2(h.z, -h.y + c), Vector2(h.z, h.y - c),
		Vector2(h.z - c, h.y), Vector2(-h.z + c, h.y), Vector2(-h.z, h.y - c), Vector2(-h.z, -h.y + c)]),
		0.0, h.x, c)
	place = saved


## Points of an ellipse around "centre", spread over the plane of the axes u and v.
static func ring(centre: Vector3, u: Vector3, v: Vector3, sides: int, phase: float = 0.5) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in sides:
		var angle := TAU * (i + phase) / sides
		points.append(centre + u * cos(angle) + v * sin(angle))
	return points


## A round rod from "from" to "to", with small bevels at both ends.
func rod(from: Vector3, to: Vector3, radius: float, sides: int = 8, radius_to: float = -1.0, bevel: float = 0.0008) -> void:
	if radius_to < 0.0:
		radius_to = radius
	var along := (to - from).normalized()
	var u := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := along.cross(u)
	var b := minf(bevel, radius * 0.4)
	loft([
		ring(from, u * (radius - b), v * (radius - b), sides),
		ring(from + along * b, u * radius, v * radius, sides),
		ring(to - along * b, u * radius_to, v * radius_to, sides),
		ring(to, u * (radius_to - b), v * (radius_to - b), sides),
	], true, true, [edge_light, 1.0, edge_light])


## A hoop around the z axis, with a square-cut section.
func hoop(centre: Vector3, outer: float, inner: float, depth: float, sides: int = 16) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var p := Vector3(cos(a), sin(a), 0.0)
		var q := Vector3(cos(b), sin(b), 0.0)
		var front := Vector3(0.0, 0.0, -depth * 0.5)
		var back := -front
		var mid := p + q
		quad(centre + p * outer + front, centre + q * outer + front, centre + q * outer + back, centre + p * outer + back, mid)
		quad(centre + p * inner + front, centre + q * inner + front, centre + q * inner + back, centre + p * inner + back, -mid)
		quad(centre + p * outer + back, centre + q * outer + back, centre + q * inner + back, centre + p * inner + back, Vector3.BACK, edge_light)
		quad(centre + p * outer + front, centre + q * outer + front, centre + q * inner + front, centre + p * inner + front, Vector3.FORWARD)


## A soft, bending limb through "path". radii holds (half width, half thickness) per point,
## and "side" says roughly which way the width lies. Ends are rounded off.
func limb(path: PackedVector3Array, radii: PackedVector2Array, side: Vector3, sides: int = 8, shades: Array = []) -> void:
	var rings := []
	var tints := [1.0]
	var u := side.normalized()
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		u = (u - along * u.dot(along)).normalized()
		var v := along.cross(u)
		if i == 0:
			rings.append(ring(path[0] - along * radii[0].y * 0.55, u * radii[0].x * 0.5, v * radii[0].y * 0.5, sides))
		rings.append(ring(path[i], u * radii[i].x, v * radii[i].y, sides))
		if i < path.size() - 1:
			tints.append(shades[i] if i < shades.size() else 1.0)
		else:
			rings.append(ring(path[i] + along * radii[i].y * 0.7, u * radii[i].x * 0.55, v * radii[i].y * 0.55, sides))
	loft(rings, true, true, tints)


func triangles() -> int:
	return roundi(_verts.size() / 3.0)


## Everything built so far, as one mesh. "origin" becomes the new (0, 0, 0).
func mesh(origin: Vector3 = Vector3.ZERO) -> ArrayMesh:
	var moved := _verts.duplicate()
	for i in moved.size():
		moved[i] -= origin
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = moved
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result
