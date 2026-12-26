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


## Which shader a face goes to.
enum Group { WORLD, GROUND, SHADE, GLOW, WIRE }


class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var tangents := PackedFloat32Array()
	var custom := PackedFloat32Array()


## Set before making shapes. Far scenery uses a huge chunk and casts no shadows.
var chunk: float = CHUNK
var casts_shadows: bool = true
## How much each face differs in brightness from its neighbours.
var variation: float = 0.035
## Set to a MapSurf layer to override what the next shapes wear; -1 picks by colour.
var surf: int = -1

# What the faces being added wear: layer, top and foot heights, and edge or paint.
var _layer: int = 0
var _top: float = NAN
var _foot: float = NAN
var _mark: float = 0.0
var _models := {}
var _tufts: Array[Transform3D] = []
var _tints := PackedColorArray()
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
	_wear(surface, kind, color)
	var reach := absf(xf.basis.x.y) * h.x + absf(xf.basis.y.y) * h.y + absf(xf.basis.z.y) * h.z
	_top = xf.origin.y + reach
	_foot = xf.origin.y - reach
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
		var edge := tint.lightened(0.02)
		_mark = 1.0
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
	_done()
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
	_wear(surface, kind, color)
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
	_done()
	if surface != &"":
		collide_convex(all, surface)


## A drum or post along the y axis of xf, centred on it. Round ones are smooth-shaded and
## have enough sides that no facet shows; the collider keeps the sides asked for.
func cylinder(xf: Transform3D, radius: float, height: float, color: Color, surface: StringName = &"",
		sides: int = 10, kind: Kind = Kind.MATTE, top_radius: float = -1.0) -> void:
	var top := radius if top_radius < 0.0 else top_radius
	var tint := _vary(color)
	_wear(surface, kind, color)
	var round := sides >= 8 and kind != Kind.GLOW and chunk < 1000.0
	var seen := sides
	if round and radius >= 0.2:
		seen = maxi(sides, 20)
	elif round and radius >= 0.04:
		seen = maxi(sides, 10)
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for i in seen:
		var a := TAU * i / seen
		low.append(xf * Vector3(cos(a) * radius, -height * 0.5, sin(a) * radius))
		high.append(xf * Vector3(cos(a) * top, height * 0.5, sin(a) * top))
	var upright := xf.basis.y.y > 0.99
	var base := xf.origin.y - height * 0.5 if upright and height >= 0.4 else NAN
	_top = xf.origin.y + (height * 0.5 if upright else radius)
	_foot = xf.origin.y - (height * 0.5 if upright else radius)
	var batch := _batch(Group.WORLD, xf.origin)
	for i in seen:
		var j := (i + 1) % seen
		var shade := _vary(tint) if not round else tint
		if not round:
			polygon(PackedVector3Array([low[i], low[j], high[j], high[i]]), xf.origin, shade, kind, base)
			continue
		var out: Array[Vector3] = []
		for k: int in [i, j]:
			var a := TAU * k / seen
			out.append((xf.basis * Vector3(cos(a) * height, radius - top, sin(a) * height)).normalized())
		var along := height * 0.5
		var u0 := radius * TAU * i / seen * 0.5
		var u1 := radius * TAU * (i + 1) / seen * 0.5
		var t := (low[j] - low[i]).normalized()
		var dark := shade if is_nan(base) else Color(shade.r * 0.82, shade.g * 0.82, shade.b * 0.82, shade.a)
		_vertex(batch, low[i], out[0], dark, Vector2(u0, along), t)
		_vertex(batch, low[j], out[1], dark, Vector2(u1, along), t)
		_vertex(batch, high[j], out[1], shade, Vector2(u1, 0.0), t)
		_vertex(batch, low[i], out[0], dark, Vector2(u0, along), t)
		_vertex(batch, high[j], out[1], shade, Vector2(u1, 0.0), t)
		_vertex(batch, high[i], out[0], shade, Vector2(u0, 0.0), t)
	polygon(high, xf.origin, tint.lightened(0.03), kind)
	polygon(low, xf.origin, tint, kind)
	_done()
	if surface != &"":
		var solid := PackedVector3Array()
		for end: Array in [[-0.5, radius], [0.5, top]]:
			for i in sides:
				var a := TAU * i / sides
				solid.append(xf * Vector3(cos(a) * end[1], height * end[0], sin(a) * end[1]))
		collide_convex(solid, surface)


## A pillow with softly square corners: sandbags, sacks, padded things.
func pillow(xf: Transform3D, size: Vector3, color: Color, layer: int = MapSurf.SACK) -> void:
	const AROUND := 10
	const ACROSS := 4
	var h := size * 0.5
	var grid: Array = []
	for r in ACROSS + 1:
		var v := -PI * 0.5 + PI * r / ACROSS
		var row: Array = []
		for c in AROUND + 1:
			var u := -PI + TAU * (c % AROUND) / AROUND + PI / AROUND
			var n := Vector3(_super(cos(v), 0.6) * _super(cos(u), 0.45), _super(sin(v), 0.75), _super(cos(v), 0.6) * _super(sin(u), 0.45))
			var p := n * h
			# Sacking slumps: thinner at the tied ends, sagging in the middle of the top.
			p.y *= 1.0 - 0.3 * pow(absf(n.x), 6.0)
			p.y -= 0.012 * maxf(n.y, 0.0) * (1.0 - absf(n.x))
			var normal := Vector3(signf(n.x) * pow(absf(n.x), 2.6) / h.x, signf(n.y) * pow(absf(n.y), 1.7) / h.y,
					signf(n.z) * pow(absf(n.z), 2.6) / h.z).normalized()
			row.append([xf * p, (xf.basis * normal).normalized(), Vector2(u * (h.x + h.z) / TAU, -v * (h.y + h.z) / TAU)])
		grid.append(row)
	_layer = layer
	_top = xf.origin.y + h.y
	_foot = xf.origin.y - h.y
	var batch := _batch(Group.WORLD, xf.origin)
	for r in ACROSS:
		for c in AROUND:
			var quad: Array = [grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c]]
			var face := ((quad[2][0] as Vector3) - (quad[0][0] as Vector3)).cross((quad[1][0] as Vector3) - (quad[0][0] as Vector3))
			var order := [0, 1, 2, 0, 2, 3]
			if face.dot((quad[0][1] as Vector3) + (quad[2][1] as Vector3)) < 0.0:
				order = [0, 2, 1, 0, 3, 2]
			for i: int in order:
				var p: Array = quad[i]
				var shade := color if (p[1] as Vector3).y > -0.3 else color.darkened(0.35)
				_vertex(batch, p[0], p[1], shade, p[2], xf.basis.x.normalized())
	_done()


func _super(x: float, power: float) -> float:
	return signf(x) * pow(absf(x), power)


## A boulder filling about the given size, centred on "at".
func rock(at: Vector3, size: Vector3, color: Color, surface: StringName = &"") -> void:
	var real := MapModels.size("boulder")
	var scale := Vector3(size.x / real.x, size.y * 1.15 / real.y, size.z / real.z)
	var turn := Basis(Vector3.UP, _rng.randf() * TAU)
	var xf := Transform3D(turn * Basis.from_scale(scale), at - Vector3.UP * size.y * 0.6)
	var light := 0.75 + color.get_luminance() * 0.8
	model("boulder", xf, Color(light, light, light))
	if surface != &"":
		collide_convex(MapModels.points("boulder", xf), surface)


## A scanned prop. Its collider is the caller's affair.
func model(name: String, xf: Transform3D, tint: Color = Color.WHITE) -> void:
	var key := [name, floori(xf.origin.x / chunk), floori(xf.origin.z / chunk)]
	if not _models.has(key):
		_models[key] = []
	(_models[key] as Array).append([xf, tint])


## Chain-link stretched between two points on the floor, so high.
func wire(from: Vector3, to: Vector3, height: float) -> void:
	var batch := _batch(Group.WIRE, (from + to) * 0.5)
	var length := from.distance_to(to)
	var normal := (to - from).cross(Vector3.UP).normalized()
	var corners := [[from, Vector2(0, height)], [to, Vector2(length, height)], [to + Vector3.UP * height, Vector2(length, 0)],
			[from + Vector3.UP * height, Vector2(0, 0)]]
	for i: int in [0, 1, 2, 0, 2, 3]:
		_vertex(batch, corners[i][0], normal, Color.WHITE, corners[i][1], (to - from).normalized())


## A tuft of dry grass, so high.
func tuft(at: Vector3, height: float) -> void:
	var turn := Basis(Vector3.UP, _rng.randf() * TAU)
	var wide := height * _rng.randf_range(1.1, 1.5)
	_tufts.append(Transform3D(turn.scaled_local(Vector3(wide, height, wide)), at))
	_tints.append(Color(0.78, 0.76, 0.66).lerp(Color(0.56, 0.62, 0.46), _rng.randf()) * _rng.randf_range(0.8, 1.1))


# ------------------------------------------------------------------ flat things

## Paint on a surface: a rectangle in the x-z plane of xf, facing its y axis.
func paint(xf: Transform3D, size: Vector2, color: Color, kind: Kind = Kind.MATTE) -> void:
	var h := size * 0.5
	_layer = surf if surf >= 0 else (MapSurf.PLASTER if kind == Kind.MATTE else MapSurf.PAINT)
	_mark = 2.0
	_top = 1000.0
	_foot = -1000.0
	polygon(PackedVector3Array([xf * Vector3(-h.x, 0, -h.y), xf * Vector3(h.x, 0, -h.y),
		xf * Vector3(h.x, 0, h.y), xf * Vector3(-h.x, 0, h.y)]), xf.origin - xf.basis.y, _vary(color, 0.5), kind)
	_done()


## Stencil lettering centred on xf, read from its z side.
func text(xf: Transform3D, string: String, height: float, color: Color, stroke: float = 0.16) -> void:
	var unit := height / 6.0
	var advance := 5.6 * unit
	var width := advance * string.length() - 1.6 * unit
	var half := height * stroke * 0.5
	_layer = MapSurf.SMOOTH
	_mark = 2.0
	_top = 1000.0
	_foot = -1000.0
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
	_done()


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
	var batch := _batch(Group.SHADE, at)
	for i in 4:
		var j := (i + 1) % 4
		_triangle(batch, inner[i], outer[i], outer[j], Vector3.UP, dark, clear, clear)
		_triangle(batch, inner[i], outer[j], inner[j], Vector3.UP, dark, clear, dark)


## A triangle of open ground. Weights are how much grass, bare earth and gravel.
func ground(points: PackedVector3Array, normals: PackedVector3Array, weights: PackedColorArray) -> void:
	var batch := _batch(Group.GROUND, (points[0] + points[1] + points[2]) / 3.0)
	var order := [0, 1, 2]
	if (points[2] - points[0]).cross(points[1] - points[0]).dot(normals[0] + normals[1] + normals[2]) < 0.0:
		order = [0, 2, 1]
	for i: int in order:
		batch.points.append(points[i])
		batch.normals.append(normals[i])
		batch.colors.append(Color.WHITE)
		batch.uvs.append(Vector2(points[i].x, points[i].z) * 0.5)
		var t := (Vector3.RIGHT - normals[i] * normals[i].x).normalized()
		batch.tangents.append_array(PackedFloat32Array([t.x, t.y, t.z, 1.0]))
		batch.custom.append_array(PackedFloat32Array([weights[i].r, weights[i].g, weights[i].b, 0.0]))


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
	var glow := kind == Kind.GLOW
	var batch := _batch(Group.GLOW if glow else Group.WORLD, centre)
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
	# UVs are metres laid flat on the face, upright on walls.
	var t := Vector3.UP.cross(normal).normalized() if absf(normal.y) < 0.9 else (Vector3.RIGHT - normal * normal.x).normalized()
	var down := t.cross(normal)
	for corner: Array in [[a, ca], [b, cb], [c, cc]]:
		var p: Vector3 = corner[0]
		_vertex(batch, p, normal, corner[1], Vector2(p.dot(t), p.dot(down)) * 0.5, t)


func _vertex(batch: Batch, at: Vector3, normal: Vector3, color: Color, uv: Vector2, tangent: Vector3) -> void:
	batch.points.append(at)
	batch.normals.append(normal)
	batch.colors.append(color)
	batch.uvs.append(uv)
	batch.tangents.append(tangent.x)
	batch.tangents.append(tangent.y)
	batch.tangents.append(tangent.z)
	batch.tangents.append(1.0)
	batch.custom.append(float(_layer))
	batch.custom.append(_top if not is_nan(_top) else at.y + 100.0)
	batch.custom.append(_foot if not is_nan(_foot) else -1000.0)
	batch.custom.append(_mark)


## Choose what the next faces wear.
func _wear(surface: StringName, kind: Kind, color: Color) -> void:
	_layer = surf if surf >= 0 else MapSurf.pick(surface, kind == Kind.METAL, color)


func _done() -> void:
	_top = NAN
	_foot = NAN
	_mark = 0.0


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


func _batch(group: Group, at: Vector3) -> Batch:
	var key := Vector3i(floori(at.x / chunk), floori(at.z / chunk), group)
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
		var group := key.z as Group
		var mesh := ArrayMesh.new()
		_add_surface(mesh, _batches[key], group)
		var view := MeshInstance3D.new()
		view.mesh = mesh
		if not casts_shadows or group != Group.WORLD:
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)
	for key: Array in _models:
		var list: Array = _models[key]
		var many := _multi(MapModels.mesh(key[0]), list.size())
		for i in list.size():
			many.multimesh.set_instance_transform(i, list[i][0])
			many.multimesh.set_instance_color(i, list[i][1])
		if not casts_shadows:
			many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(many)
	_plant()
	for surface: StringName in _bodies:
		add_child(_bodies[surface])
	_batches.clear()
	_bodies.clear()
	_models.clear()


func _multi(mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var view := MultiMeshInstance3D.new()
	view.multimesh = MultiMesh.new()
	view.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	view.multimesh.use_colors = true
	view.multimesh.mesh = mesh
	view.multimesh.instance_count = count
	return view


## All the grass, one draw call for each square of ground.
func _plant() -> void:
	if _tufts.is_empty():
		return
	var cards := _tuft_mesh()
	var squares := {}
	for i in _tufts.size():
		var key := Vector2i(floori(_tufts[i].origin.x / 24.0), floori(_tufts[i].origin.z / 24.0))
		if not squares.has(key):
			squares[key] = []
		(squares[key] as Array).append(i)
	for key: Vector2i in squares:
		var list: Array = squares[key]
		var many := _multi(cards, list.size())
		for n in list.size():
			many.multimesh.set_instance_transform(n, _tufts[list[n]])
			many.multimesh.set_instance_color(n, _tints[list[n]])
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		many.visibility_range_end = 75.0
		add_child(many)
	_tufts.clear()


## Three cards crossed, one metre wide and high before scaling.
static func _tuft_mesh() -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	for i in 3:
		var side := Basis(Vector3.UP, PI * i / 3.0) * Vector3(0.5, 0, 0)
		var lean := Basis(Vector3.UP, PI * i / 3.0) * Vector3(0, 0, 0.13)
		var quad := [[-side, Vector2(0, 1)], [side, Vector2(1, 1)], [side + lean + Vector3.UP, Vector2(1, 0)],
				[-side + lean + Vector3.UP, Vector2(0, 0)]]
		for k: int in [0, 1, 2, 0, 2, 3]:
			points.append(quad[k][0])
			uvs.append(quad[k][1])
			normals.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = load("res://art/world/grass.gdshader")
	material.set_shader_parameter(&"blades", load("res://art/world/tuft.res"))
	mesh.surface_set_material(0, material)
	return mesh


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
		into.uvs.append_array(from.uvs)
		into.tangents.append_array(from.tangents)
		into.custom.append_array(from.custom)
	var mesh := ArrayMesh.new()
	for group: int in merged:
		_add_surface(mesh, merged[group], group as Group)
	_batches.clear()
	return mesh


func _add_surface(mesh: ArrayMesh, batch: Batch, group: Group) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = batch.points
	arrays[Mesh.ARRAY_NORMAL] = batch.normals
	arrays[Mesh.ARRAY_COLOR] = batch.colors
	var flags := 0
	if group == Group.WORLD or group == Group.GROUND or group == Group.WIRE:
		arrays[Mesh.ARRAY_TEX_UV] = batch.uvs
		arrays[Mesh.ARRAY_TANGENT] = batch.tangents
		arrays[Mesh.ARRAY_CUSTOM0] = batch.custom
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	var material: Material
	match group:
		Group.WORLD: material = MapSurf.world()
		Group.GROUND: material = MapSurf.ground()
		Group.SHADE: material = MapMaterials.of(Kind.SHADE)
		Group.GLOW: material = MapMaterials.of(Kind.GLOW)
		Group.WIRE: material = MapSurf.wire()
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
