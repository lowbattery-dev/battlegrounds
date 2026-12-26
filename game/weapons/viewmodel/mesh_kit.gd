extends RefCounted
## A small kit for building flat-shaded, vertex-coloured meshes from code.
## The build tools use it, and the stand-in gun. Surface finish travels in UV: x is metallic, y is roughness.
## Every function is described with an example in docs/GUNS.md.

## The palette every gun is painted from.
const BLACK := Color("2a2e32")
const GREY := Color("40474d")
const STEEL := Color("565f66")
const BRIGHT := Color("8a9095")
const DARK := Color("101214")
const TAN := Color("85755a")
const FURNITURE := Color("3b3d37")
const WOOD := Color("7a5233")
const WOOD_LIGHT := Color("9a7a54")
const RUBBER := Color("1c1e1e")
const BRASS := Color("b48a3c")
const COPPER := Color("a45a30")
const OLIVE := Color("5a6248")
const ORANGE := Color("d9782d")
const RED := Color("b8382c")
const WHITE := Color("c9c9c0")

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


## Above zero, faces are cut small and streaked between colour and this, along the gun.
var _grain_colour := Color.WHITE
var _grain: float = 0.0


func paint(new_colour: Color, metallic: float = 0.0, roughness: float = 0.7) -> void:
	colour = new_colour
	finish = Vector2(metallic, roughness)
	_grain = 0.0


func metal(new_colour: Color = BLACK) -> void:
	paint(new_colour, 0.55, 0.42)


func polymer(new_colour: Color = TAN) -> void:
	paint(new_colour, 0.0, 0.62)


## Wooden furniture: the grain runs along z. size is how finely faces are cut, in metres.
func wood(dark: Color = WOOD, light: Color = WOOD_LIGHT, size: float = 0.016) -> void:
	paint(dark, 0.0, 0.5)
	_grain_colour = light
	_grain = size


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
	if _grain > 0.0:
		_emit_grain(a, b, c, normal, tint, 0)
		return
	var face := Color(colour.r * tint, colour.g * tint, colour.b * tint, colour.a)
	_emit(a, b, c, normal, face, face, face)


func _emit(a: Vector3, b: Vector3, c: Vector3, normal: Vector3, at_a: Color, at_b: Color, at_c: Color) -> void:
	# Godot's front faces wind clockwise.
	_verts.append_array(PackedVector3Array([place * a, place * c, place * b]))
	_normals.append_array(PackedVector3Array([normal, normal, normal]))
	_colors.append_array(PackedColorArray([at_a, at_c, at_b]))
	_uvs.append_array(PackedVector2Array([finish, finish, finish]))


## Halve the longest edge until the piece is small, then colour its corners from the grain.
func _emit_grain(a: Vector3, b: Vector3, c: Vector3, normal: Vector3, tint: float, depth: int) -> void:
	var ab := a.distance_to(b)
	var bc := b.distance_to(c)
	var ca := c.distance_to(a)
	var longest := maxf(ab, maxf(bc, ca))
	if longest <= _grain or depth >= 7:
		_emit(a, b, c, normal, _grain_at(place * a, tint), _grain_at(place * b, tint), _grain_at(place * c, tint))
		return
	if longest == ab:
		var m := (a + b) * 0.5
		_emit_grain(a, m, c, normal, tint, depth + 1)
		_emit_grain(m, b, c, normal, tint, depth + 1)
	elif longest == bc:
		var m := (b + c) * 0.5
		_emit_grain(a, b, m, normal, tint, depth + 1)
		_emit_grain(a, m, c, normal, tint, depth + 1)
	else:
		var m := (c + a) * 0.5
		_emit_grain(a, b, m, normal, tint, depth + 1)
		_emit_grain(m, b, c, normal, tint, depth + 1)


func _grain_at(at: Vector3, tint: float) -> Color:
	var wander := sin(at.z * 31.0) * 1.7 + sin(at.z * 11.0 + 1.0) * 2.4
	var streak := sin((at.y * 1.0 + at.x * 0.6) * 520.0 + wander) * 0.5 + sin(at.y * 170.0 - at.z * 9.0 + wander * 0.5) * 0.5
	var mixed := colour.lerp(_grain_colour, clampf(0.5 + streak * 0.7, 0.0, 1.0))
	return Color(mixed.r * tint, mixed.g * tint, mixed.b * tint, mixed.a)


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


## A tube that follows a path: cables, wire stocks, lanyard loops, curved magazines' rims.
func tube(path: PackedVector3Array, radius: float, sides: int = 6, caps: bool = true) -> void:
	var rings := []
	var u := Vector3.ZERO
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if i == 0:
			u = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		u = (u - along * u.dot(along)).normalized()
		rings.append(ring(path[i], u * radius, along.cross(u) * radius, sides))
	loft(rings, caps, caps)


## A hollow cylinder with open, ringed ends: barrel mouths, launcher tubes, scope bells.
func pipe(from: Vector3, to: Vector3, outer: float, inner: float, sides: int = 12) -> void:
	var along := (to - from).normalized()
	var u := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := along.cross(u)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var p := u * cos(a) + v * sin(a)
		var q := u * cos(b) + v * sin(b)
		quad(from + p * outer, from + q * outer, to + q * outer, to + p * outer, p + q)
		quad(from + p * inner, from + q * inner, to + q * inner, to + p * inner, -(p + q), 0.55)
		quad(from + p * outer, from + q * outer, from + q * inner, from + p * inner, -along, edge_light)
		quad(to + p * outer, to + q * outer, to + q * inner, to + p * inner, along, edge_light)


## A shape turned on a lathe. profile is (distance from "from", radius), towards "to".
func lathe(from: Vector3, to: Vector3, profile: PackedVector2Array, sides: int = 12) -> void:
	var along := (to - from).normalized()
	var u := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := along.cross(u)
	var rings := []
	for point in profile:
		rings.append(ring(from + along * point.x, u * point.y, v * point.y, sides))
	loft(rings)


## A helical spring of wire wound round the line from "from" to "to".
func spring(from: Vector3, to: Vector3, coil: float, wire: float, turns: float, steps: int = 8) -> void:
	var along := (to - from).normalized()
	var u := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := along.cross(u)
	var count := maxi(int(turns * steps), 2)
	var path := PackedVector3Array()
	for i in count + 1:
		var share := float(i) / count
		var angle := TAU * turns * share
		path.append(from.lerp(to, share) + (u * cos(angle) + v * sin(angle)) * coil)
	tube(path, wire, 4)


## Grip knurling: rows of tiny raised studs round a rod.
func knurl(from: Vector3, to: Vector3, radius: float, around: int = 12, rows: int = 4) -> void:
	var along := (to - from).normalized()
	var u := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := along.cross(u)
	var length := from.distance_to(to)
	for row in rows:
		var at := from + along * length * (row + 0.5) / rows
		for i in around:
			var angle := TAU * (i + 0.5 * (row % 2)) / around
			var out := u * cos(angle) + v * sin(angle)
			var side := along.cross(out)
			var half_long := length / rows * 0.42
			var half_wide := radius * PI / around * 0.7
			var tip := at + out * (radius + half_wide * 0.55)
			var base := at + out * radius * 0.98
			var corners := [base - along * half_long, base + side * half_wide, base + along * half_long, base - side * half_wide]
			for c in 4:
				tri(corners[c], corners[(c + 1) % 4], tip, out + (corners[c] - at), 1.0 if c < 2 else edge_light)


## A cooling jacket: a sleeve with rows of dark slots cut into it.
func vented(from: Vector3, to: Vector3, radius: float, around: int = 8, rows: int = 5, slot: Color = DARK) -> void:
	rod(from, to, radius, around * 2)
	var along := (to - from).normalized()
	var u := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := along.cross(u)
	var saved_colour := colour
	var saved_finish := finish
	paint(slot, 0.0, 0.9)
	var length := from.distance_to(to)
	for row in rows:
		var mid := from + along * length * (row + 0.5) / rows
		var half := along * length / rows * 0.3
		for i in around:
			var angle := TAU * i / around
			var out := u * cos(angle) + v * sin(angle)
			var side := along.cross(out) * radius * 0.2
			var at := mid + out * radius * 1.004
			quad(at - half - side, at - half + side, at + half + side, at + half - side, out)
	paint(saved_colour, saved_finish.x, saved_finish.y)


## A sight lens facing back towards the eye (+z), with a painted glint.
func lens(centre: Vector3, radius: float, tint: Color = Color("2b4a66"), sides: int = 16) -> void:
	var saved_colour := colour
	var saved_finish := finish
	paint(tint, 0.9, 0.08)
	var middle := centre + Vector3(0.0, 0.0, radius * 0.12)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var p := centre + Vector3(cos(a), sin(a), 0.0) * radius
		var q := centre + Vector3(cos(b), sin(b), 0.0) * radius
		# Lighter towards the upper left, as if the sky were caught in it.
		var glint := 1.0 + maxf(cos(a - 2.3), 0.0) * 1.3
		tri(middle, p, q, Vector3.BACK, glint)
	paint(saved_colour, saved_finish.x, saved_finish.y)


func triangles() -> int:
	return roundi(_verts.size() / 3.0)


## Everything built so far, as one mesh. "origin" becomes the new (0, 0, 0).
## mirrored flips it left to right, for a right hand made from a left one.
func mesh(origin: Vector3 = Vector3.ZERO, mirrored: bool = false) -> ArrayMesh:
	var moved := _verts.duplicate()
	var normals := _normals.duplicate()
	var colors := _colors.duplicate()
	for i in moved.size():
		moved[i] -= origin
	if mirrored:
		var flip := Vector3(-1.0, 1.0, 1.0)
		for i in moved.size():
			moved[i] *= flip
			normals[i] *= flip
		for i in range(0, moved.size(), 3):
			var point := moved[i + 1]
			moved[i + 1] = moved[i + 2]
			moved[i + 2] = point
			var tint := colors[i + 1]
			colors[i + 1] = colors[i + 2]
			colors[i + 2] = tint
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = moved
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result
