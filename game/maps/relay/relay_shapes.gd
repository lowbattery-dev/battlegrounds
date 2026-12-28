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
	var count := maxi(6, int(long / 0.3))
	for i in count + 1:
		var s := float(i) / count
		var taper := pow(sin(PI * clampf(s, 0.02, 0.98)), 0.6)
		var wobble := 1.0 + 0.18 * sin(s * long * 2.3 + from.x) + 0.1 * sin(s * long * 5.1 + from.z)
		var row := PackedVector3Array()
		for k in 9:
			var t := float(k) / 8.0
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
	var across := maxi(4, int(wide / 0.35))
	var along := maxi(4, int(deep / 0.35))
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
