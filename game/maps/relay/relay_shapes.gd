class_name RelayShapes
extends Object
## Curved things the kit has no shape for, poured into its meshes with smooth normals: snow lying in
## drifts and on roofs, and the two dishes.


## A surface from rows of points (all rows as long), smooth-shaded, seen from the side "out" points to.
static func sheet(kit: SiteKit, rows: Array[PackedVector3Array], layer: int, color: Color, out: Vector3, wrap: bool = false) -> void:
	if kit._skip:
		return
	var n := rows.size()
	var m := rows[0].size()
	var normals: Array[PackedVector3Array] = []
	for r in n:
		var line := PackedVector3Array()
		for c in m:
			var a := rows[mini(r + 1, n - 1)][c] - rows[maxi(r - 1, 0)][c]
			var next := (c + 1) % m if wrap else mini(c + 1, m - 1)
			var before := (c - 1 + m) % m if wrap else maxi(c - 1, 0)
			var b := rows[r][next] - rows[r][before]
			var normal := a.cross(b).normalized()
			line.append(normal)
		normals.append(line)
	# Turn them all the same way.
	var middle_normal := normals[n / 2][m / 3]
	var flip := -1.0 if middle_normal.dot(out) < 0.0 else 1.0
	var centre := rows[n / 2][m / 2]
	var batch := kit._batch(MapKit.Group.PLAIN, centre)
	var columns := m if wrap else m - 1
	for r in n - 1:
		for c in columns:
			var d := (c + 1) % m
			for tri: Array in [[Vector2i(r, c), Vector2i(r + 1, c), Vector2i(r + 1, d)], [Vector2i(r, c), Vector2i(r + 1, d), Vector2i(r, d)]]:
				var p: Array[Vector3] = []
				for at: Vector2i in tri:
					p.append(rows[at.x][at.y])
				var face := (p[2] - p[0]).cross(p[1] - p[0])
				if face.length_squared() < 1e-10:
					continue
				var want: Vector3 = (normals[tri[0].x][tri[0].y] + normals[tri[1].x][tri[1].y] + normals[tri[2].x][tri[2].y]) * flip
				var order := [0, 1, 2] if face.dot(want) >= 0.0 else [0, 2, 1]
				for i: int in order:
					var at: Vector2i = tri[i]
					var point := rows[at.x][at.y]
					var normal := normals[at.x][at.y] * flip
					batch.points.append(point)
					batch.normals.append(normal)
					batch.colors.append(color)
					batch.uvs.append(Vector2(point.x + point.y * 0.5, point.z + point.y * 0.5) * 0.5)
					var t := Vector3.RIGHT if absf(normal.x) < 0.9 else Vector3.BACK
					t = (t - normal * t.dot(normal)).normalized()
					batch.tangents.append_array(PackedFloat32Array([t.x, t.y, t.z, 1.0]))
					batch.custom.append_array(PackedFloat32Array([layer, point.y + 100.0, -1000.0, 0.0]))


## A drift along a wall or behind a rock: from "from" to "to" (its spine on the ground), so high at the
## thickest and reaching "wide" to the side "lee", with the soft sharp edge the wind cuts.
static func drift(kit: SiteKit, from: Vector3, to: Vector3, lee: Vector3, wide: float, high: float) -> void:
	var rows: Array[PackedVector3Array] = []
	var run := to - from
	var long := run.length()
	var count := maxi(6, int(long / 0.45))
	for i in count + 1:
		var s := float(i) / count
		var taper := pow(sin(PI * clampf(s, 0.02, 0.98)), 0.6)
		var wobble := 1.0 + 0.18 * sin(s * long * 2.3 + from.x) + 0.1 * sin(s * long * 5.1 + from.z)
		var row := PackedVector3Array()
		for k in 7:
			var t := float(k) / 6.0
			# Out from the spine: a gentle back, a crest, then a quicker fall.
			var lift := (0.5 + 0.5 * cos(PI * pow(t, 1.5))) * (1.0 - 0.12 * sin(t * PI))
			var side := lee * (wide * t * wobble * (0.4 + 0.6 * taper) - 0.06)
			var y := high * taper * wobble * lift - 0.03 * t
			row.append(from + run * s + side + Vector3.UP * y)
		rows.append(row)
	sheet(kit, rows, RelayLight.SNOW, Color.WHITE, Vector3.UP)


## A rounded cap of snow lying on a flat top, centred on xf (the top's middle).
static func cap(kit: SiteKit, xf: Transform3D, wide: float, deep: float, high: float) -> void:
	var rows: Array[PackedVector3Array] = []
	var across := clampi(int(wide / 0.75), 4, 10)
	var along := clampi(int(deep / 0.75), 4, 8)
	for i in across + 1:
		var u := float(i) / across * 2.0 - 1.0
		var row := PackedVector3Array()
		for k in along + 1:
			var v := float(k) / along * 2.0 - 1.0
			# Bunched towards the rim, where it rounds over.
			var x := signf(u) * pow(absf(u), 0.75)
			var z := signf(v) * pow(absf(v), 0.75)
			var round_x := pow(maxf(1.0 - pow(absf(x), 4.0), 0.0), 0.35)
			var round_z := pow(maxf(1.0 - pow(absf(z), 4.0), 0.0), 0.35)
			var lumpy := 1.0 + 0.16 * sin(x * wide * 2.1 + xf.origin.x) * sin(z * deep * 2.7 + xf.origin.z)
			var droop := 1.0 + 0.02 * sin(x * 9.0 + z * 7.0)
			row.append(xf * Vector3(x * wide * 0.52 * droop, high * round_x * round_z * lumpy - 0.02, z * deep * 0.52 * droop))
		rows.append(row)
	sheet(kit, rows, RelayLight.SNOW, Color.WHITE, xf.basis.y)


## A stack of army crates filling a space; at is the middle of its underside. Boards, corner irons and
## rope handles from a few boxes: a tenth of the triangles of the scanned crate.
static func crates(kit: SiteKit, at: Vector3, size: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	kit.collide_box(xf.translated_local(Vector3.UP * size.y * 0.5), size, &"wood")
	var count := Vector3i(maxi(1, roundi(size.x / 0.9)), maxi(1, roundi(size.y / 0.55)), maxi(1, roundi(size.z / 0.7)))
	var each := size / Vector3(count)
	for x in count.x:
		for y in count.y:
			for z in count.z:
				# Only what shows: the ones buried in the middle are never seen.
				if x > 0 and x < count.x - 1 and z > 0 and z < count.z - 1 and y < count.y - 1:
					continue
				var odd := sin(x * 7.1 + y * 13.3 + z * 3.9 + at.x * 1.7)
				var middle := Vector3(-size.x * 0.5 + each.x * (x + 0.5) + 0.02 * odd, each.y * (y + 0.5), -size.z * 0.5 + each.z * (z + 0.5))
				var crate := xf * Transform3D(Basis(Vector3.UP, 0.035 * odd), middle)
				var wood := Color(0.52, 0.42, 0.25).lerp(Color(0.34, 0.37, 0.23), absf(sin(x * 2.3 + z * 5.1 + y + at.z)))
				kit.surf = DrydockSurf.TIMBER
				kit.box_xf(crate, each * Vector3(0.96, 0.95, 0.96), wood, &"", 0.0)
				kit.surf = MapSurf.WOOD
				kit.box_xf(crate.translated_local(Vector3(0, each.y * 0.28, 0)), Vector3(each.x * 0.99, 0.028, each.z * 0.985), wood.darkened(0.45), &"", 0.0)
	kit.contact(at, Vector2(size.x, size.z), deg_to_rad(yaw), 0.45, 0.35)


## One icicle hanging from "top", a little crooked.
static func icicle(kit: SiteKit, top: Vector3, long: float, thick: float) -> void:
	var rows: Array[PackedVector3Array] = []
	var bend := Vector3(sin(top.x * 37.0), 0.0, cos(top.z * 41.0 + top.x * 11.0)) * long * 0.035
	for level: Array in [[0.0, 1.0], [0.45, 0.55], [1.0, 0.06]]:
		var ring := PackedVector3Array()
		for k in 4:
			var a := TAU * k / 4.0
			ring.append(top + bend * float(level[0]) * float(level[0]) + Vector3(cos(a) * thick * float(level[1]), -long * float(level[0]), sin(a) * thick * float(level[1])))
		rows.append(ring)
	sheet(kit, rows, DrydockSurf.GLASS, Color(0.66, 0.74, 0.84), rows[1][1] - top - Vector3.DOWN * long * 0.45, true)


## A filled sandbag lying along x: slumped, pinched at the ends, each a little different.
static func bag(kit: SiteKit, xf: Transform3D, size: Vector3, color: Color) -> void:
	var rows: Array[PackedVector3Array] = []
	var lean := sin(xf.origin.x * 9.1 + xf.origin.z * 7.3 + xf.origin.y * 23.0)
	for i in 7:
		var s := -cos(PI * i / 6.0)
		var full := pow(maxf(1.0 - pow(absf(s), 3.0), 0.06), 0.4)
		var ring := PackedVector3Array()
		for k in 8:
			var a := TAU * k / 8.0 + 0.39
			var y := signf(sin(a)) * pow(absf(sin(a)), 0.7) * (0.42 if sin(a) < 0.0 else 0.56)
			var z := signf(cos(a)) * pow(absf(cos(a)), 0.6) * 0.52
			var sag := 0.06 * lean * s - 0.08 * pow(absf(s), 3.0)
			ring.append(xf * Vector3(s * size.x * 0.5, (y * full + sag) * size.y, z * full * size.z * (1.0 + 0.07 * sin(s * 3.0 + lean * 5.0))))
		rows.append(ring)
	sheet(kit, rows, MapSurf.SACK, color, Vector3.UP, true)


## A parabolic dish: xf's origin is its deepest point, +y the way it looks.
static func dish(kit: SiteKit, xf: Transform3D, radius: float, depth: float, color: Color) -> void:
	for side: float in [1.0, -1.0]:
		var rows: Array[PackedVector3Array] = []
		for i in 8:
			var r := radius * sqrt(float(i + 0.15) / 7.15)
			var row := PackedVector3Array()
			for k in 36:
				var a := TAU * k / 36.0
				var y := depth * r * r / (radius * radius) - (0.0 if side > 0.0 else 0.06)
				row.append(xf * Vector3(cos(a) * r, y, sin(a) * r))
			rows.append(row)
		sheet(kit, rows, MapSurf.SMOOTH, color if side > 0.0 else color.darkened(0.35), xf.basis.y * side, true)
