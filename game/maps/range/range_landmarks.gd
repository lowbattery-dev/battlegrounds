class_name RangeLandmarks
extends Object
## The big shapes behind the play space: a curved hangar and a water tower inland, and a
## line of poles carrying wires down the west side and across to the range hut. All of it
## stands where nobody can walk.

const Props := preload("res://maps/common/map_props.gd")
const TIN := Color("7d8486")
const TIMBER := Color("5c5042")
const WIRE := Color("26282a")


static func build(map: Node3D) -> void:
	var kit := MapKit.new()
	# One piece each, far off: no shadows, nothing cut into squares.
	kit.chunk = 2000.0
	kit.casts_shadows = false
	map.add_child(kit)
	kit.cached("landmarks")
	_hangar(kit, Vector3(36.0, 0.0, -56.0))
	_tower(kit, Vector3(25.0, 0.0, -88.0))
	_poles(kit)
	kit.finish()


## A half-round hangar, ribbed, its sliding doors facing the firing line.
static func _hangar(kit: MapKit, at: Vector3) -> void:
	const SIDES := 14
	const WIDE := 8.5
	const TALL := 7.0
	const LONG := 22.0
	var arc := func(i: float, grow: float) -> Vector3:
		var a := PI * i / SIDES
		return Vector3(-cos(a) * (WIDE + grow), 0.6 + sin(a) * (TALL + grow), 0.0)
	var front := at + Vector3(0, 0, LONG * 0.5)
	var back := at - Vector3(0, 0, LONG * 0.5)
	var inside := at + Vector3.UP * 2.0
	kit.surf = MapSurf.CORRUGATED
	for i in SIDES:
		var a: Vector3 = arc.call(i, 0.0)
		var b: Vector3 = arc.call(i + 1, 0.0)
		var tone := TIN.darkened(0.18 * absf(sin(i * 5.3)))
		kit.polygon(PackedVector3Array([front + a, front + b, back + b, back + a]), inside, tone, MapMaterials.Kind.METAL)
		# Ribs over the roof.
		for k in 4:
			var z := Vector3(0, 0, -LONG * 0.5 + k * LONG / 3.0)
			var p: Vector3 = arc.call(i, 0.12)
			var q: Vector3 = arc.call(i + 1, 0.12)
			Props.tube(kit, at + z + p, at + z + q, 0.1, TIN.darkened(0.3), 5)
		kit.polygon(PackedVector3Array([front + a, front + b, front + Vector3(0, 0.6, 0)]), front - Vector3(0, 0, 1), TIN.darkened(0.28), MapMaterials.Kind.METAL)
		kit.polygon(PackedVector3Array([back + a, back + b, back + Vector3(0, 0.6, 0)]), back + Vector3(0, 0, 1), TIN.darkened(0.28), MapMaterials.Kind.METAL)
	for side: float in [-1.0, 1.0]:
		kit.box(at + Vector3(side * WIDE, 0.3, 0), Vector3(0.5, 0.6, LONG + 0.2), Color("7a776d"), &"concrete", 0.0, 0.0)
	# Doors: tall ribbed leaves, one slid a little open.
	kit.surf = MapSurf.SHUTTER
	for i in 6:
		var x := -4.5 + i * 1.8 + (0.35 if i >= 3 else -0.35)
		kit.box(front + Vector3(x, 2.4, 0.12 + 0.05 * (i % 2)), Vector3(1.72, 4.8, 0.08), Color("5d6a5c"), &"", 0.0, 0.0, MapMaterials.Kind.METAL)
	kit.surf = -1
	kit.box(front + Vector3(0, 2.4, 0.05), Vector3(1.0, 4.8, 0.04), Color("14161a"), &"", 0.0, 0.0)
	kit.box(front + Vector3(0, 4.92, 0.2), Vector3(11.6, 0.16, 0.16), Color("3c3d3a"), &"", 0.0, 0.0)
	kit.hang("hangar", Transform3D(Basis.IDENTITY, front + Vector3(0, 6.2, 0.06)), 1.5)
	kit.collide_box(Transform3D(Basis.IDENTITY, at + Vector3.UP * 3.0), Vector3(WIDE * 1.8, 6.0, LONG), &"metal")


## A steel water tank on braced legs, with a ladder.
static func _tower(kit: MapKit, at: Vector3) -> void:
	const HIGH := 13.0
	var leg := Color("5f625e")
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var spot := func(c: int, y: float) -> Vector3:
		var spread := lerpf(3.0, 2.1, y / HIGH)
		return at + Vector3(corners[c % 4].x * spread, y, corners[c % 4].y * spread)
	for c in 4:
		Props.tube(kit, spot.call(c, 0.0), spot.call(c, HIGH), 0.17, leg, 6)
		for y: float in [0.3, 4.5, 8.8]:
			Props.tube(kit, spot.call(c, y), spot.call(c + 1, y + 4.2), 0.05, leg.darkened(0.2), 4)
			Props.tube(kit, spot.call(c + 1, y), spot.call(c, y + 4.2), 0.05, leg.darkened(0.2), 4)
			Props.tube(kit, spot.call(c, y + 4.2), spot.call(c + 1, y + 4.2), 0.08, leg, 5)
	kit.surf = MapSurf.PAINT_CHIPPED
	var tank := Color("a9aba0")
	kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * (HIGH + 0.2)), 3.1, 0.3, leg, &"", 20, MapMaterials.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * (HIGH + 2.7)), 2.9, 4.7, tank, &"metal", 20, MapMaterials.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * (HIGH + 5.75)), 3.15, 1.4, Color("6f4a3a"), &"", 20, MapMaterials.Kind.METAL, 0.15)
	for y: float in [0.7, 2.7, 4.7]:
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * (HIGH + y)), 2.96, 0.14, leg.darkened(0.1), &"", 20, MapMaterials.Kind.METAL)
	kit.surf = -1
	# The name, on the side that faces the line.
	var toward := Basis(Vector3.UP, -0.27)
	kit.hang("tower", Transform3D(toward, at + Vector3.UP * (HIGH + 3.4) + toward.z * 2.98), 1.0)
	for x: float in [-0.28, 0.28]:
		Props.tube(kit, at + Vector3(x, 0.0, 3.15), at + Vector3(x, HIGH + 5.0, 3.1), 0.035, leg.darkened(0.25), 4)
	for i in 36:
		kit.box(at + Vector3(0, 0.4 + i * 0.5, 3.13), Vector3(0.56, 0.035, 0.035), leg.darkened(0.25), &"", 0.0, 0.0)


static func _poles(kit: MapKit) -> void:
	var tops: Array[Vector3] = []
	var z := 26.0
	while z > -112.0:
		var at := Vector3(-34.7, 0.0, z)
		kit.cylinder(Transform3D(Basis(Vector3.FORWARD, sin(z) * 0.02), at + Vector3.UP * 4.0), 0.14, 8.0, TIMBER, &"", 7, MapMaterials.Kind.MATTE, 0.09)
		for y: float in [7.7, 7.1]:
			kit.box(at + Vector3(0, y, 0), Vector3(1.4, 0.09, 0.09), TIMBER.darkened(0.2), &"", 0.0, 0.0)
		for x: float in [-0.62, 0.0, 0.62]:
			kit.box(at + Vector3(x, 7.82, 0), Vector3(0.07, 0.13, 0.07), Color("8fa3a0"), &"", 0.0, 0.0)
		tops.append(at + Vector3.UP * 7.85)
		z -= 23.0
	for i in tops.size() - 1:
		for x: float in [-0.62, 0.0, 0.62]:
			Props.cable(kit, tops[i] + Vector3(x, 0, 0), tops[i + 1] + Vector3(x, 0, 0), 0.45, 0.022)
	# Two more run across the sky to the hut behind the pattern wall.
	for x: float in [0.0, 0.62]:
		Props.cable(kit, tops[2] + Vector3(x, -0.7, 0), Vector3(19.0 + x, 3.6, -13.0), 1.1, 0.018)
