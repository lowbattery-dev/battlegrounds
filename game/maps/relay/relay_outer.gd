class_name RelayOuter
extends Object
## Everything out of doors: the mast with its wires and red lamps, the two dishes, the tracked snow
## vehicle, the search light, the fuel tanks, sandbags, crates, cable reels, rocks, drifts and the
## fences at the edge of the ridge.

const IRON := Color(0.14, 0.15, 0.16)
const STEEL := Color(0.36, 0.39, 0.41)
const WOOD := Color(0.36, 0.27, 0.18)
const CONCRETE := Color(0.5, 0.5, 0.49)
const ORANGE := Color(0.62, 0.22, 0.07)
const MAST := Vector3(16.5, 0.0, -19.6)
const MAST_TALL := 50.0


static func build(map: BuiltMap, kit: SiteKit) -> void:
	_mast(map, kit)
	_dish(map, kit, Vector3(-20.5, 0.0, -16.6), 4.3, -34.0)
	_dish(map, kit, Vector3(-10.4, 0.0, -19.4), 3.8, -18.0)
	_snowcat(map, kit, Transform3D(Basis(Vector3.UP, deg_to_rad(16.0)), Vector3(1.4, 0.0, -13.4)))
	_searchlight(map, kit, Vector3(7.0, 0.0, -19.6))
	_tanks(kit)
	_cover(kit)
	_screens(kit)
	_yard_lamps(map, kit)
	_rocks(kit)
	_drifts(kit)
	_snow_on_things(kit)
	_edges(kit)


## A lattice mast, fifty metres of it, on a concrete foot, held by wires.
static func _mast(map: BuiltMap, kit: SiteKit) -> void:
	kit.keep = true
	kit.surf = MapSurf.CONCRETE
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.box(MAST + Vector3(corner.x * 1.6, 0.25, corner.y * 1.6), Vector3(0.7, 0.5, 0.7), CONCRETE, &"concrete", 0.0, 0.05)
	kit.surf = MapSurf.PAINT_CHIPPED
	var tall := 2.5
	var count := int(MAST_TALL / tall)
	for i in count:
		# Painted in bands of red and white, as masts are.
		var color := Color(0.52, 0.12, 0.08) if (i / 4) % 2 == 0 else Color(0.62, 0.62, 0.6)
		var low := lerpf(1.6, 0.45, float(i) / count)
		var high := lerpf(1.6, 0.45, float(i + 1) / count)
		var y := 0.5 + i * tall
		var feet: Array[Vector3] = []
		var tops: Array[Vector3] = []
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			feet.append(MAST + Vector3(corner.x * low, y, corner.y * low))
			tops.append(MAST + Vector3(corner.x * high, y + tall, corner.y * high))
		for k in 4:
			var n := (k + 1) % 4
			kit.bar(feet[k], tops[k], 0.1, color)
			kit.bar(tops[k], tops[n], 0.05, color)
			kit.bar(feet[k] if i % 2 == 0 else feet[n], tops[n] if i % 2 == 0 else tops[k], 0.045, color)
		if i < 2:
			for k in 4:
				kit.collide_box(Transform3D(Basis.IDENTITY, (feet[k] + tops[k]) * 0.5), Vector3(0.16, tall, 0.16), &"metal")
	# A ladder up one side and drum aerials near the top.
	for x: float in [-0.2, 0.2]:
		kit.bar(MAST + Vector3(x, 0.5, 1.62), MAST + Vector3(x, 30.0, 0.95), 0.03, IRON)
	for i in 60:
		var y := 0.8 + i * 0.49
		var z := lerpf(1.62, 0.95, (y - 0.5) / 29.5)
		kit.box(MAST + Vector3(0, y, z), Vector3(0.42, 0.025, 0.025), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	for drum: Array in [[31.0, 0.75, 1.0], [36.5, 0.55, -1.0], [42.0, 0.62, 1.0]]:
		var at := MAST + Vector3(float(drum[2]) * 1.0, drum[0], 0.3)
		kit.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), at), drum[1], 0.35, Color(0.66, 0.66, 0.64), &"", 16, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, MAST + Vector3(0, MAST_TALL + 2.5, 0)), 0.06, 4.0, STEEL, &"", 8, MapKit.Kind.METAL, 0.02)
	map.set_meta(&"mast_lamps", [MAST + Vector3(0, MAST_TALL + 0.75, 0), MAST + Vector3(-1.2, 25.6, -1.2), MAST + Vector3(1.2, 25.6, 1.2)])
	# Guy wires to blocks of concrete, with insulators near both ends.
	for guy: Array in [[18.0, Vector3(30.0, 0.0, -22.0)], [34.0, Vector3(31.0, 0.0, -21.4)], [18.0, Vector3(3.6, 0.0, -22.4)],
			[34.0, Vector3(2.4, 0.0, -22.6)], [34.0, Vector3(31.4, 0.0, -9.6)], [47.0, Vector3(30.6, 0.0, -10.4)]]:
		var top := MAST + Vector3(0, guy[0], 0)
		var foot: Vector3 = guy[1] + Vector3.UP * 0.7
		kit.bar(top, foot, 0.028, IRON.lightened(0.2))
		for t: float in [0.06, 0.9]:
			var at := top.lerp(foot, t)
			kit.cylinder(Transform3D(Basis(Quaternion(Vector3.UP, (foot - top).normalized())), at), 0.09, 0.3, Color(0.3, 0.14, 0.09), &"", 8)
		kit.surf = MapSurf.CONCRETE_DIRTY
		kit.box(guy[1] + Vector3.UP * 0.35, Vector3(0.9, 0.7, 0.9), CONCRETE.darkened(0.1), &"concrete", 0.0, 0.06)
		RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, guy[1] + Vector3.UP * 0.7), 0.85, 0.85, 0.16)
		kit.surf = MapSurf.PAINT_CHIPPED
	kit.keep = false


## A parabolic dish on a frame one can walk under, looking up and away to the south west.
static func _dish(map: BuiltMap, kit: SiteKit, at: Vector3, radius: float, yaw: float) -> void:
	kit.keep = true
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var high := radius + 1.6
	var centre := at + Vector3.UP * high
	var looks := Transform3D(turn * Basis(Vector3.RIGHT, deg_to_rad(62.0)), centre)
	RelayShapes.dish(kit, looks, radius, radius * 0.24, Color(0.7, 0.71, 0.69))
	# Ribs behind, rim in front.
	kit.surf = MapSurf.PAINT_CHIPPED
	for k in 12:
		var a := TAU * k / 12.0
		var rim := looks * Vector3(cos(a) * radius, radius * 0.24, sin(a) * radius)
		var mid := looks * Vector3(cos(a) * radius * 0.55, radius * 0.072 - 0.28, sin(a) * radius * 0.55)
		var hub := looks * Vector3(cos(a) * 0.35, -0.45, sin(a) * 0.35)
		kit.bar(hub, mid, 0.09, STEEL)
		kit.bar(mid, rim, 0.06, STEEL)
		var next := looks * Vector3(cos(a + TAU / 12.0) * radius, radius * 0.24, sin(a + TAU / 12.0) * radius)
		kit.bar(rim, next, 0.08, STEEL.lightened(0.2))
	# The feed on three struts.
	var horn := looks * Vector3(0, radius * 0.95, 0)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		kit.bar(looks * Vector3(cos(a) * radius * 0.8, radius * 0.155, sin(a) * radius * 0.8), horn, 0.06, STEEL)
	kit.cylinder(Transform3D(looks.basis, horn), 0.2, 0.55, IRON.lightened(0.2), &"", 12, MapKit.Kind.METAL, 0.3)
	# The mount: a turning head on four legs, on blocks.
	var head := centre + turn * Vector3(0, -0.55, -0.55)
	kit.cylinder(Transform3D(turn * Basis(Vector3.BACK, PI * 0.5), head), 0.34, 2.2, STEEL.darkened(0.2), &"", 14, MapKit.Kind.METAL)
	kit.bar(head, looks * Vector3(0, -0.45, 0), 0.4, STEEL.darkened(0.3))
	var span := radius * 0.52
	var legs: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var foot := at + turn * Vector3(corner.x * span, 0.45, corner.y * span)
		var top := head + turn * Vector3(corner.x * 0.8, -0.3, corner.y * 0.35)
		legs.append(foot)
		kit.bar(foot, top, 0.17, STEEL, &"metal")
		kit.surf = MapSurf.CONCRETE
		kit.box(Vector3(foot.x, 0.24, foot.z), Vector3(0.85, 0.48, 0.85), CONCRETE, &"concrete", 0.0, 0.05)
		RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, Vector3(foot.x, 0.48, foot.z)), 0.8, 0.8, 0.13)
		kit.surf = MapSurf.PAINT_CHIPPED
	for k in 4:
		var n := (k + 1) % 4
		kit.bar(legs[k].lerp(head, 0.45), legs[n].lerp(head, 0.45), 0.07, STEEL)
		kit.bar(legs[k].lerp(head, 0.02), legs[n].lerp(head, 0.45), 0.05, STEEL)
	kit.keep = false
	# The drive cabinet between the legs: cover.
	kit.box(at + turn * Vector3(0.3, 0.65, 0.2), Vector3(1.5, 1.3, 0.8), Color(0.26, 0.3, 0.28), &"metal", yaw + 8.0, 0.05, MapKit.Kind.METAL)
	RelayShapes.cap(kit, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw + 8.0)), at + turn * Vector3(0.3, 1.3, 0.2)), 1.45, 0.76, 0.14)
	map.lamps.append([at + Vector3(0.6, 1.5, 1.2), Color("ffb060"), 4.5, 0.55])
	kit.box(at + turn * Vector3(0.3, 1.15, 0.62), Vector3(0.09, 0.07, 0.03), Color(1.0, 0.7, 0.3), &"", yaw + 8.0, 0.0, MapKit.Kind.GLOW)


## The tracked snow vehicle that brought the crew up.
static func _snowcat(map: BuiltMap, kit: SiteKit, at: Transform3D) -> void:
	var yaw := rad_to_deg(at.basis.get_euler().y)
	kit.collide_box(at.translated_local(Vector3(0, 0.55, 0)), Vector3(4.6, 1.1, 2.5), &"metal")
	kit.collide_box(at.translated_local(Vector3(0.75, 1.7, 0)), Vector3(2.0, 1.25, 2.1), &"metal")
	# Tracks: the belt round two big wheels and three small ones.
	for side: float in [-1.0, 1.0]:
		var z := side * 0.98
		kit.surf = MapSurf.STEEL
		for wheel: Array in [[-1.85, 0.5, 0.42], [-0.85, 0.34, 0.27], [0.0, 0.34, 0.27], [0.85, 0.34, 0.27], [1.85, 0.5, 0.42]]:
			kit.cylinder(at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(wheel[0], wheel[1], z)), wheel[2], 0.3, IRON.lightened(0.08), &"", 16, MapKit.Kind.METAL)
			kit.cylinder(at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(wheel[0], wheel[1], z + side * 0.17)), wheel[2] * 0.35, 0.05, STEEL, &"", 10, MapKit.Kind.METAL)
		# Pads all round the belt.
		var path := PackedVector2Array()
		for i in 9:
			var a := PI * 0.5 + PI * i / 8.0
			path.append(Vector2(-1.85 + cos(a) * 0.48, 0.5 + sin(a) * 0.48))
		for i in 13:
			path.append(Vector2(-1.55 + i * 0.26, 0.04))
		for i in 9:
			var a := -PI * 0.5 + PI * i / 8.0
			path.append(Vector2(1.85 + cos(a) * 0.48, 0.5 + sin(a) * 0.48))
		for i in 13:
			path.append(Vector2(1.55 - i * 0.26, 0.98 - 0.05 * sin(PI * i / 12.0)))
		for i in path.size():
			var p := path[i]
			var run := path[(i + 1) % path.size()] - path[i - 1]
			var pad := at * Transform3D(Basis(Vector3.BACK, atan2(run.y, run.x)), Vector3(p.x, p.y, z + side * 0.02))
			kit.box_xf(pad, Vector3(0.17, 0.055, 0.56), IRON, &"", 0.0, MapKit.Kind.METAL)
		kit.box_xf(at.translated_local(Vector3(0, 1.1, z)), Vector3(4.5, 0.07, 0.66), ORANGE.darkened(0.25), &"", 0.0, MapKit.Kind.METAL)
	kit.surf = MapSurf.PAINT_CHIPPED
	# Hull, flat bed behind, cab and nose in front.
	kit.box_xf(at.translated_local(Vector3(0, 0.78, 0)), Vector3(4.0, 0.55, 1.4), ORANGE.darkened(0.15), &"", 0.08, MapKit.Kind.METAL)
	kit.extrude(at.translated_local(Vector3(0, 0, 0)), PackedVector2Array([Vector2(-0.3, 1.05), Vector2(1.55, 1.05), Vector2(1.55, 1.5), Vector2(-0.3, 1.5)]), 2.1, ORANGE, &"", MapKit.Kind.METAL, 0.06)
	kit.extrude(at, PackedVector2Array([Vector2(1.5, 1.05), Vector2(2.3, 1.05), Vector2(2.28, 1.35), Vector2(1.5, 1.52)]), 1.7, ORANGE, &"", MapKit.Kind.METAL, 0.07)
	kit.extrude(at, PackedVector2Array([Vector2(-0.3, 2.22), Vector2(1.18, 2.22), Vector2(1.05, 2.4), Vector2(-0.2, 2.4)]), 2.14, ORANGE, &"", MapKit.Kind.METAL, 0.06)
	for x: Array in [[-0.27, 0.0], [0.62, 0.0], [1.48, -0.33]]:
		for z: float in [-1.0, 1.0]:
			kit.bar(at * Vector3(x[0], 1.5, z), at * Vector3(x[0] + x[1], 2.24, z), 0.09, ORANGE)
	kit.surf = DrydockSurf.GLASS
	var glass := Color(0.12, 0.17, 0.22)
	kit.box_xf(at.translated_local(Vector3(0.6, 1.86, -0.99)), Vector3(1.65, 0.7, 0.02), glass, &"", 0.0, MapKit.Kind.METAL)
	kit.box_xf(at.translated_local(Vector3(0.6, 1.86, 0.99)), Vector3(1.65, 0.7, 0.02), glass, &"", 0.0, MapKit.Kind.METAL)
	kit.box_xf(at * Transform3D(Basis(Vector3.BACK, deg_to_rad(23.0)), Vector3(1.32, 1.87, 0)), Vector3(0.02, 0.8, 1.9), glass, &"", 0.0, MapKit.Kind.METAL)
	kit.box_xf(at.translated_local(Vector3(-0.29, 1.86, 0)), Vector3(0.02, 0.66, 1.9), glass, &"", 0.0, MapKit.Kind.METAL)
	# Flat bed with rails, a spare can and rolled tarpaulin.
	kit.surf = MapSurf.PLANKS
	kit.box_xf(at.translated_local(Vector3(-1.3, 1.16, 0)), Vector3(1.95, 0.09, 2.05), WOOD, &"", 0.02)
	kit.surf = MapSurf.STEEL
	for z: float in [-1.0, 1.0]:
		for x: float in [-2.24, -1.55, -0.86]:
			kit.box_xf(at.translated_local(Vector3(x, 1.42, z)), Vector3(0.06, 0.45, 0.06), IRON, &"", 0.0, MapKit.Kind.METAL)
		kit.bar(at * Vector3(-2.28, 1.63, z), at * Vector3(-0.38, 1.63, z), 0.05, IRON)
	kit.surf = MapSurf.SACK
	kit.pillow(at.translated_local(Vector3(-1.55, 1.38, 0.1)), Vector3(1.0, 0.34, 0.55), Color(0.2, 0.22, 0.17))
	RelayShapes.crates(kit, at * Vector3(-0.85, 1.2, -0.45), Vector3(0.6, 0.45, 0.55), yaw + 8.0)
	kit.surf = MapSurf.PAINT_CHIPPED
	# Exhaust, lamps, mirrors.
	kit.surf = MapSurf.RUST
	kit.cylinder(at.translated_local(Vector3(-0.42, 1.95, 0.82)), 0.07, 1.4, IRON, &"", 10, MapKit.Kind.METAL)
	for z: float in [-0.6, 0.6]:
		kit.box_xf(at.translated_local(Vector3(2.31, 1.2, z)), Vector3(0.05, 0.13, 0.2), Color(1.0, 0.86, 0.6), &"", 0.02, MapKit.Kind.GLOW)
		kit.box_xf(at.translated_local(Vector3(1.6, 1.95, z * 2.0)), Vector3(0.04, 0.26, 0.15), IRON, &"", 0.0, MapKit.Kind.METAL)
		map.lamps.append([at * Vector3(2.9, 1.0, z), Color("ffdc9a"), 4.0, 0.8])
	RelayShapes.cap(kit, at.translated_local(Vector3(0.45, 2.4, 0)), 1.35, 2.05, 0.22)
	RelayShapes.cap(kit, at.translated_local(Vector3(1.9, 1.45, 0)), 0.6, 1.5, 0.1)
	kit.contact(at.origin, Vector2(4.8, 2.6), at.basis.get_euler().y, 0.5, 0.6)
	map.set_meta(&"snowcat_yaw", yaw)


## A search light on its trolley, looking down the track.
static func _searchlight(map: BuiltMap, kit: SiteKit, at: Vector3) -> void:
	kit.surf = MapSurf.PAINT_CHIPPED
	var green := Color(0.2, 0.25, 0.18)
	kit.box(at + Vector3.UP * 0.55, Vector3(1.6, 0.5, 1.0), green, &"metal", 12.0, 0.05, MapKit.Kind.METAL)
	for x: float in [-0.55, 0.55]:
		for z: float in [-0.56, 0.56]:
			kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(x, 0.3, z)), 0.3, 0.14, Color(0.07, 0.07, 0.07), &"", 14)
	var turn := Basis(Vector3.UP, deg_to_rad(42.0)) * Basis(Vector3.RIGHT, deg_to_rad(-62.0))
	var drum := Transform3D(turn, at + Vector3.UP * 1.35)
	kit.cylinder(drum, 0.46, 0.55, green, &"metal", 20, MapKit.Kind.METAL)
	kit.cylinder(drum.translated_local(Vector3(0, 0.28, 0)), 0.5, 0.06, IRON, &"", 20, MapKit.Kind.METAL)
	kit.cylinder(drum.translated_local(Vector3(0, 0.3, 0)), 0.42, 0.02, Color(0.92, 0.95, 1.0), &"", 20, MapKit.Kind.GLOW)
	for x: float in [-0.52, 0.52]:
		kit.bar(at + Vector3(x, 0.78, 0), drum.origin + Vector3(x, 0, 0), 0.08, IRON)
	RelayShapes.cap(kit, Transform3D(Basis(Vector3.UP, deg_to_rad(12.0)), at + Vector3(0.3, 0.8, 0.0)), 0.8, 0.9, 0.09)
	map.set_meta(&"beam", drum.translated_local(Vector3(0, 0.34, 0)))


## Two fuel tanks on cradles in the south east, with their pipes.
static func _tanks(kit: SiteKit) -> void:
	for z: float in [6.3, 9.4]:
		var middle := Vector3(21.6, 1.5, z)
		kit.surf = MapSurf.PAINT_CHIPPED
		var lying := Basis(Vector3.BACK, PI * 0.5)
		kit.cylinder(Transform3D(lying, middle), 1.12, 4.6, Color(0.55, 0.57, 0.55), &"metal", 24, MapKit.Kind.METAL)
		for x: float in [-2.38, 2.38]:
			kit.cylinder(Transform3D(lying, middle + Vector3(x, 0, 0)), 0.95 if x > 0.0 else 1.12, 0.18, Color(0.45, 0.47, 0.46), &"metal", 24, MapKit.Kind.METAL,
					1.12 if x > 0.0 else 0.95)
		for x: float in [-1.55, 0.0, 1.55]:
			kit.cylinder(Transform3D(lying, middle + Vector3(x, 0, 0)), 1.14, 0.07, Color(0.3, 0.32, 0.32), &"", 24, MapKit.Kind.METAL)
		kit.surf = MapSurf.CONCRETE_DIRTY
		for x: float in [-1.6, 1.6]:
			kit.box(Vector3(middle.x + x, 0.3, z), Vector3(0.45, 0.6, 1.9), CONCRETE.darkened(0.1), &"concrete", 0.0, 0.04)
		kit.surf = MapSurf.STEEL
		kit.cylinder(Transform3D(Basis.IDENTITY, middle + Vector3(-1.0, 1.22, 0)), 0.2, 0.2, IRON.lightened(0.15), &"", 14, MapKit.Kind.METAL)
		RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, middle + Vector3(0.4, 1.05, 0)), 3.4, 1.1, 0.2)
		kit.text(Transform3D(Basis(Vector3.UP, -PI * 0.5), middle + Vector3(-2.5, 0.1, 0)), "DIESEL", 0.3, Color(0.5, 0.08, 0.05))
	kit.surf = MapSurf.RUST
	for run: Array in [[Vector3(19.1, 0.9, 6.3), Vector3(18.6, 0.9, 6.3)], [Vector3(18.6, 0.9, 6.3), Vector3(18.6, 0.9, 9.4)], [Vector3(19.1, 0.9, 9.4), Vector3(18.6, 0.9, 9.4)],
			[Vector3(18.6, 0.9, 7.8), Vector3(18.6, 0.05, 7.8)]]:
		kit.bar(run[0], run[1], 0.11, Color(0.3, 0.2, 0.14))
	kit.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(18.55, 0.9, 7.8)), 0.17, 0.05, Color(0.55, 0.1, 0.06), &"", 10, MapKit.Kind.METAL)


## What keeps the two sides from watching each other's starts: walls of precast slabs on the track side
## and two stores sheds of corrugated iron.
static func _screens(kit: SiteKit) -> void:
	for wall: Array in [[-22.6, -11.2, -4.6], [22.6, -12.2, -4.4]]:
		var x: float = wall[0]
		var from: float = wall[1]
		var count := int(round((float(wall[2]) - from) / 1.1))
		var each := (float(wall[2]) - from) / count
		for i in count:
			var z := from + each * (i + 0.5)
			var high := 2.55 + 0.34 * sin(i * 2.9 + x) * sin(i * 1.3)
			if x < 0.0 and i == 2:
				_wired_gap(kit, Vector3(x, 0.0, z), each)
				continue
			kit.surf = DrydockSurf.PATCH if i % 3 == 1 else MapSurf.CONCRETE_DIRTY
			kit.box(Vector3(x + 0.015 * sin(i * 3.7), high * 0.5, z), Vector3(0.2, high, each - 0.05), CONCRETE.darkened(0.1 * absf(sin(i * 2.3))), &"concrete", 0.0, 0.035)
			kit.box(Vector3(x, 0.16, z), Vector3(0.62, 0.32, each - 0.12), CONCRETE.darkened(0.2), &"concrete", 0.0, 0.05)
			RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, Vector3(x, high, z)), 0.26, each - 0.08, 0.08 + 0.12 * absf(sin(i * 4.7)))
			# Holes where the shutters were tied, and rusty eyes to lift it by.
			for face: float in [-0.106, 0.106]:
				for tie: Vector2 in [Vector2(-0.3, 0.75), Vector2(0.3, 0.75), Vector2(-0.3, 1.85), Vector2(0.3, 1.85)]:
					kit.box(Vector3(x + face + 0.015 * sin(i * 3.7), tie.y, z + tie.x), Vector3(0.008, 0.05, 0.05), Color(0.1, 0.09, 0.08), &"", 0.0, 0.0)
			kit.box(Vector3(x, high + 0.06, z + each * 0.3), Vector3(0.05, 0.16, 0.03), Color(0.3, 0.16, 0.08), &"", 0.0, 0.0)
	# Signs on the slabs, seen from the station side.
	kit.sign_board(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-22.48, 1.55, -8.0)), ["DANGER", "HIGH VOLTAGE", "KEEP OUT"], 0.9, 0.7)
	kit.sign_board(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(22.48, 1.6, -7.2)), ["CHAIN RELAY 4", "NO ENTRY WITHOUT PASS"], 1.3, 0.6, Color("24404e"))
	kit.sign_board(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-22.72, 1.6, -7.6)), ["CHAIN RELAY 4", "ALL VISITORS REPORT", "TO THE DUTY OFFICER"], 1.3, 0.75, Color("24404e"))
	kit.sign_board(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(22.72, 1.55, -8.8)), ["DANGER", "FALLING ICE"], 0.9, 0.5)
	for shed: Array in [[Rect2(-22.6, 3.0, 2.0, 6.6), -1.0], [Rect2(22.8, 0.8, 1.8, 4.4), 1.0]]:
		_shed(kit, shed[0], shed[1])
	for stack: Array in [[Vector3(-22.4, 0, -3.5), Vector3(1.0, 1.9, 1.6), 3.0], [Vector3(-18.4, 0, -12.0), Vector3(1.4, 2.0, 2.0), -8.0],
			[Vector3(19.0, 0, -12.2), Vector3(1.4, 2.0, 2.0), 7.0], [Vector3(-21.0, 0, 12.0), Vector3(1.6, 1.0, 0.8), 0.0]]:
		kit.surf = -1
		RelayShapes.crates(kit, stack[0], stack[1], stack[2])
		RelayShapes.cap(kit, Transform3D(Basis(Vector3.UP, deg_to_rad(stack[2])), (stack[0] as Vector3) + Vector3.UP * (stack[1] as Vector3).y),
				(stack[1] as Vector3).x * 0.96, (stack[1] as Vector3).z * 0.96, 0.1)


## Two lamps on poles by the slabs: warm pools that show where one is.
static func _yard_lamps(map: BuiltMap, kit: SiteKit) -> void:
	for post: Array in [[Vector3(-22.6, 0.0, -4.0), 1.0], [Vector3(22.6, 0.0, -3.8), -1.0], [Vector3(-10.8, 0.0, 10.0), 1.0], [Vector3(17.6, 0.0, -20.6), -1.0]]:
		var at: Vector3 = post[0]
		var side: float = post[1]
		kit.surf = MapSurf.STEEL
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.9), 0.07, 3.8, IRON.lightened(0.1), &"metal", 8, MapKit.Kind.METAL)
		kit.bar(at + Vector3(0, 3.75, 0), at + Vector3(side * 0.7, 3.9, 0), 0.05, IRON)
		var head := at + Vector3(side * 0.75, 3.85, 0)
		kit.box(head + Vector3.UP * 0.07, Vector3(0.42, 0.1, 0.26), IRON, &"", 0.0, 0.03, MapKit.Kind.METAL)
		kit.box(head, Vector3(0.3, 0.05, 0.18), Color(1.0, 0.78, 0.45), &"", 0.0, 0.0, MapKit.Kind.GLOW)
		RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, head + Vector3.UP * 0.12), 0.42, 0.26, 0.09)
		map.lamps.append([head + Vector3.DOWN * 0.25, Color("ffac58"), 7.5, 1.5])


## Where a slab has gone: its stump, and barbed wire strung across. One sees through but cannot pass.
static func _wired_gap(kit: SiteKit, at: Vector3, wide: float) -> void:
	kit.surf = MapSurf.CONCRETE_CRACKED
	kit.box(at + Vector3.UP * 0.4, Vector3(0.22, 0.8, wide - 0.05), CONCRETE.darkened(0.15), &"concrete", 0.0, 0.05)
	RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.8), 0.28, wide - 0.1, 0.1)
	kit.fence_off(at + Vector3.UP * 1.8, Vector3(0.2, 2.0, wide))
	kit.surf = MapSurf.RUST
	for i in 4:
		var y := 1.05 + i * 0.36
		var half := Vector3(0, 0, wide * 0.5)
		var sag := at + Vector3(0.02 * sin(i * 3.0), y - 0.07, 0.1 * sin(i * 5.0))
		kit.bar(at + Vector3.UP * y - half, sag, 0.014, IRON.lightened(0.2))
		kit.bar(sag, at + Vector3.UP * (y + 0.04 * sin(i * 2.0)) + half, 0.014, IRON.lightened(0.2))
		for k in 5:
			var p := at + Vector3(0, y - 0.04, -wide * 0.4 + k * wide * 0.2)
			kit.bar(p + Vector3(0, -0.035, -0.02), p + Vector3(0, 0.035, 0.02), 0.008, IRON.lightened(0.3))


## A closed stores shed with a lean roof; "face" is the side its door is on (-1 west, 1 east).
static func _shed(kit: SiteKit, rect: Rect2, face: float) -> void:
	var middle := rect.get_center()
	var iron := Color(0.33, 0.36, 0.37)
	kit.surf = MapSurf.CORRUGATED_RUST
	kit.box(Vector3(middle.x, 1.25, middle.y), Vector3(rect.size.x, 2.5, rect.size.y), iron, &"metal", 0.0, 0.01, MapKit.Kind.METAL)
	kit.surf = MapSurf.STEEL
	var x := middle.x + face * (rect.size.x * 0.5 + 0.02)
	for i in int(rect.size.y / 0.3):
		var z := rect.position.y + 0.15 + i * 0.3
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(middle.x + side * (rect.size.x * 0.5 + 0.015), 1.25, z), Vector3(0.035, 2.46, 0.07), iron.lightened(0.05), &"", 0.0, 0.0, MapKit.Kind.METAL)
	kit.surf = DrydockSurf.DOOR
	kit.box(Vector3(x + face * 0.03, 1.02, middle.y - 0.3), Vector3(0.05, 2.04, 1.0), Color(0.2, 0.28, 0.24), &"", 0.0, 0.01)
	kit.surf = MapSurf.STEEL
	kit.box(Vector3(x + face * 0.07, 1.05, middle.y + 0.08), Vector3(0.04, 0.03, 0.12), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	var roof := Transform3D(Basis(Vector3.BACK, face * deg_to_rad(-7.0)), Vector3(middle.x, 2.66, middle.y))
	kit.surf = MapSurf.CORRUGATED
	kit.box_xf(roof, Vector3(rect.size.x + 0.4, 0.09, rect.size.y + 0.3), Color(0.28, 0.29, 0.3), &"metal", 0.0, MapKit.Kind.METAL)
	RelayShapes.cap(kit, roof.translated_local(Vector3(0, 0.05, 0)), rect.size.x + 0.36, rect.size.y + 0.26, 0.24)
	RelayShapes.drift(kit, Vector3(middle.x - face * (rect.size.x * 0.5 + 0.02), 0, rect.position.y), Vector3(middle.x - face * (rect.size.x * 0.5 + 0.02), 0, rect.end.y), Vector3(-face, 0, 0), 0.9, 0.4)
	kit.contact(Vector3(middle.x, 0, middle.y), rect.size, 0.0, 0.45, 0.5)


## Sandbags, crates and reels of cable: something to hide behind every few metres.
static func _cover(kit: SiteKit) -> void:
	for wall: Array in [[Vector3(-4.2, 0, -19.0), Vector3(-4.2, 0, -16.2)], [Vector3(9.0, 0, -11.8), Vector3(9.0, 0, -8.8)],
			[Vector3(-24.6, 0, -9.6), Vector3(-24.6, 0, -7.2)], [Vector3(-16.4, 0, -8.0), Vector3(-13.6, 0, -8.0)],
			[Vector3(19.0, 0, 9.0), Vector3(17.6, 0, 11.0)], [Vector3(-17.6, 0, 5.2), Vector3(-17.6, 0, 7.6)],
			[Vector3(-6.4, 0, 7.6), Vector3(-3.6, 0, 7.6)], [Vector3(8.8, 0, 6.8), Vector3(8.8, 0, 8.8)],
			# On the landing outside the upper door.
			[Vector3(7.7, RelayStation.UP, -0.6), Vector3(7.7, RelayStation.UP, 0.3)]]:
		sandbags(kit, wall[0], wall[1], 3 if (wall[0] as Vector3).y > 1.0 else 5)
	kit.surf = -1
	for stack: Array in [[Vector3(-6.4, 0, -10.1), Vector3(1.5, 2.1, 2.2), 6.0], [Vector3(10.0, 0, -17.4), Vector3(1.3, 1.9, 1.6), -12.0],
			[Vector3(-22.2, 0, 2.0), Vector3(1.2, 1.9, 2.2), 0.0], [Vector3(22.6, 0, -3.0), Vector3(1.4, 2.0, 1.8), 10.0],
			[Vector3(9.4, 0, 1.6), Vector3(0.9, 0.9, 1.6), 0.0], [Vector3(-13.4, 0, 1.4), Vector3(1.7, 1.05, 1.0), 4.0],
			[Vector3(19.6, 0, -9.4), Vector3(2.0, 1.1, 1.0), 25.0], [Vector3(-2.6, 0, -8.0), Vector3(1.6, 1.05, 0.9), -8.0],
			[Vector3(27.0, 0, 9.6), Vector3(1.2, 1.6, 1.2), 30.0]]:
		var at: Vector3 = stack[0]
		var size: Vector3 = stack[1]
		RelayShapes.crates(kit, at, size, stack[2])
		RelayShapes.cap(kit, Transform3D(Basis(Vector3.UP, deg_to_rad(stack[2])), at + Vector3.UP * size.y), size.x * 0.96, size.z * 0.96, 0.1)
	for reel: Array in [[Vector3(-20.6, 0, -4.0), 20.0], [Vector3(-13.0, 0, 8.6), 80.0], [Vector3(2.4, 0, 8.2), -15.0], [Vector3(20.4, 0, -12.6), 50.0],
			[Vector3(-1.6, 0, -18.0), 100.0]]:
		_reel(kit, reel[0], reel[1])
	# Drums by the diesel door and the tanks.
	for at: Vector3 in [Vector3(7.0, 0, -5.0), Vector3(7.6, 0, -4.4), Vector3(-11.0, 0, -3.4), Vector3(25.6, 0, 8.0), Vector3(26.2, 0, 7.4)]:
		kit.drum(at, Color(0.24, 0.3, 0.24) if at.x > 0.0 else Color(0.42, 0.18, 0.1))
		RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.9), 0.5, 0.5, 0.07)


## A wall of sandbags, lapped like brickwork.
static func sandbags(kit: SiteKit, from: Vector3, to: Vector3, rows: int) -> void:
	var run := to - from
	var long := run.length()
	var along := run / long
	var yaw := atan2(-along.z, along.x)
	kit.surf = MapSurf.SACK
	var bag := 0.62
	for row in rows:
		var count := maxi(1, roundi(long / bag))
		var each := long / count
		for i in count + (row % 2):
			var t := clampf((i + 0.5 - 0.5 * (row % 2)) * each, 0.18, long - 0.18)
			var size := Vector3(each * 1.06, 0.26, 0.42)
			if (row % 2) == 1 and (i == 0 or i == count):
				size.x = each * 0.6
			var tone := Color(0.42, 0.36, 0.25).darkened(0.14 * absf(sin(i * 5.3 + row * 2.0 + from.x)))
			RelayShapes.bag(kit, Transform3D(Basis(Vector3.UP, yaw + 0.07 * sin(i * 3.1 + row)), from + along * t + Vector3.UP * (0.11 + row * 0.205)), size, tone)
	var high := 0.21 * rows
	kit.collide_box(Transform3D(Basis(Vector3.UP, yaw), from + run * 0.5 + Vector3.UP * high * 0.5), Vector3(long, high, 0.42), &"dirt")
	RelayShapes.cap(kit, Transform3D(Basis(Vector3.UP, yaw), from + run * 0.5 + Vector3.UP * (high + 0.015)), long * 0.98, 0.36, 0.08)
	kit.contact(from + run * 0.5, Vector2(long, 0.45), yaw, 0.5, 0.35)


## A wooden cable reel standing on its rim.
static func _reel(kit: SiteKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var lying := turn * Basis(Vector3.RIGHT, PI * 0.5)
	var centre := at + Vector3.UP * 0.66
	kit.surf = MapSurf.PLANKS
	for side: float in [-0.44, 0.44]:
		var face := centre + turn * Vector3(0, 0, side)
		kit.cylinder(Transform3D(lying, face), 0.66, 0.08, WOOD, &"", 20)
		kit.cylinder(Transform3D(lying, face + turn * Vector3(0, 0, signf(side) * 0.045)), 0.12, 0.02, IRON, &"", 10, MapKit.Kind.METAL)
		for i in 3:
			kit.box_xf(Transform3D(turn * Basis(Vector3.BACK, i * PI / 3.0), face + turn * Vector3(0, 0, signf(side) * 0.045)), Vector3(1.22, 0.07, 0.02), WOOD.darkened(0.25), &"", 0.0)
	kit.surf = MapSurf.SMOOTH
	kit.cylinder(Transform3D(lying, centre), 0.4, 0.8, Color(0.07, 0.07, 0.08), &"", 18)
	kit.collide_box(Transform3D(turn, centre), Vector3(1.2, 1.32, 0.96), &"wood")
	RelayShapes.cap(kit, Transform3D(turn, at + Vector3.UP * 1.3), 0.6, 0.96, 0.08)
	kit.contact(at, Vector2(1.2, 1.0), deg_to_rad(yaw), 0.5, 0.35)


## Boulders broken out of the ridge, snow on their backs.
static func _rocks(kit: SiteKit) -> void:
	for rock: Array in [[-14.4, -11.4, 2.4, 1.5, 1.9], [-14.0, -12.6, 1.3, 0.9, 1.2], [8.6, -16.4, 1.8, 1.7, 2.3], [25.4, -15.6, 3.2, 2.3, 2.6],
			[-30.8, -20.4, 3.0, 2.0, 3.4], [-1.4, -21.8, 2.6, 1.2, 1.8], [18.6, -5.8, 1.6, 1.1, 1.5], [-20.0, 16.6, 2.6, 1.6, 2.2],
			[-6.0, 17.6, 3.4, 1.9, 2.4], [11.6, 17.2, 2.4, 1.4, 2.0], [23.6, 17.8, 3.8, 2.4, 3.0], [-30.4, 17.4, 3.6, 2.6, 3.2],
			[31.6, 15.4, 3.0, 2.2, 3.6], [-31.6, -22.0, 4.4, 3.0, 3.0], [31.8, -23.0, 4.2, 3.4, 3.2],
			[12.8, -23.2, 3.6, 1.7, 2.0], [-32.6, 12.0, 2.2, 2.4, 3.8], [32.8, -16.0, 2.0, 2.2, 4.2], [-33.2, -10.0, 2.2, 1.9, 3.0]]:
		_boulder(kit, Vector3(rock[0], float(rock[3]) * 0.62, rock[1]), Vector3(rock[2], rock[3], rock[4]))


## One boulder filling about the given size, turned by where it lies.
static func _boulder(kit: SiteKit, at: Vector3, size: Vector3) -> void:
	var real := MapModels.size("rl_boulder")
	var scale := Vector3(size.x / real.x, size.y * 1.15 / real.y, size.z / real.z)
	var turn := Basis(Vector3.UP, fposmod(at.x * 7.31 + at.z * 3.17, TAU))
	var xf := Transform3D(turn * Basis.from_scale(scale), at - Vector3.UP * size.y * 0.76)
	kit.model("rl_boulder", xf)
	kit.collide_convex(MapModels.points("rl_boulder", xf), &"concrete")
	kit.surf = -1
	var half := size.x * 0.42
	# Heaped on the side towards the station, where one comes by.
	var side := -signf(at.z)
	RelayShapes.drift(kit, Vector3(at.x - half, 0.0, at.z + side * size.z * 0.3), Vector3(at.x + half, 0.0, at.z + side * size.z * 0.3), Vector3(0, 0, side), size.z * 0.34, 0.08 + size.y * 0.07)


## Snow the wind has heaped against walls, rocks and tanks.
static func _drifts(kit: SiteKit) -> void:
	kit.surf = -1
	for d: Array in [[Vector3(-9.6, 0, -5.55), Vector3(-1.0, 0, -5.55), Vector3(0, 0, -1), 1.3, 0.55],
			[Vector3(1.6, 0, -5.55), Vector3(5.8, 0, -5.55), Vector3(0, 0, -1), 0.9, 0.34],
			[Vector3(-10.05, 0, -5.4), Vector3(-10.05, 0, -0.2), Vector3(-1, 0, 0), 1.1, 0.42],
			[Vector3(-9.6, 0, 5.55), Vector3(-3.4, 0, 5.55), Vector3(0, 0, 1), 0.8, 0.3],
			[Vector3(6.05, 0, -5.2), Vector3(6.05, 0, -4.2), Vector3(1, 0, 0), 0.8, 0.3],
			[Vector3(-31.2, 0, -2.65), Vector3(-27.8, 0, -2.65), Vector3(0, 0, -1), 1.3, 0.7],
			[Vector3(26.6, 0, -1.45), Vector3(30.4, 0, -1.45), Vector3(0, 0, -1), 1.2, 0.6],
			[Vector3(19.4, 0, -22.05), Vector3(23.8, 0, -22.05), Vector3(0, 0, -1), 0.8, 0.8],
			[Vector3(10.0, 0, -0.05), Vector3(15.2, 0, -0.05), Vector3(0, 0, -1), 1.2, 0.6],
			[Vector3(-13.6, 0, -11.0), Vector3(-9.6, 0, -11.8), Vector3(0.2, 0, 1), 1.5, 0.6],
			[Vector3(19.2, 0, 4.9), Vector3(24.0, 0, 4.9), Vector3(0, 0, -1), 1.0, 0.4],
			[Vector3(-32.4, 0, -20.0), Vector3(-32.4, 0, -6.0), Vector3(1, 0, 0), 2.2, 0.9],
			[Vector3(32.4, 0, -20.0), Vector3(32.4, 0, -8.0), Vector3(-1, 0, 0), 2.0, 0.8],
			[Vector3(-27.0, 0, -22.7), Vector3(-13.0, 0, -22.7), Vector3(0, 0, 1), 2.0, 0.85],
			[Vector3(2.0, 0, -22.7), Vector3(13.0, 0, -22.7), Vector3(0, 0, 1), 1.8, 0.7],
			[Vector3(24.0, 0, -22.7), Vector3(31.0, 0, -22.7), Vector3(0, 0, 1), 2.2, 1.0],
			[Vector3(-28.0, 0, 19.0), Vector3(-10.0, 0, 19.0), Vector3(0, 0, -1), 1.2, 0.4],
			[Vector3(1.0, 0, 19.0), Vector3(20.0, 0, 19.0), Vector3(0, 0, -1), 1.4, 0.45],
			[Vector3(-8.0, 0, -13.0), Vector3(-5.0, 0, -13.2), Vector3(0, 0, 1), 1.0, 0.35],
			[Vector3(3.0, 0, -8.4), Vector3(6.4, 0, -8.0), Vector3(0, 0, 1), 1.1, 0.3]]:
		RelayShapes.drift(kit, d[0], d[1], (d[2] as Vector3).normalized(), d[3], d[4])


## Snow on the roofs, parapets and ledges.
static func _snow_on_things(kit: SiteKit) -> void:
	# The station's roof and its parapet.
	for side: float in [-1.0, 1.0]:
		RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, Vector3(-2.0, 7.37, side * 5.62)), 16.6, 0.36, 0.12)
		RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, Vector3(-2.0 + side * 8.19, 7.37, 0.0)), 0.36, 11.4, 0.12)
	for duct: Array in [[Vector3(-6.0, 7.28, -1.6), 5.0, 0.7], [Vector3(-3.9, 7.28, 0.6), 0.7, 3.7], [Vector3(1.6, 7.78, 1.8), 1.6, 1.2]]:
		RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, duct[0]), duct[1], duct[2], 0.14)
	# The huts.
	for hut: Array in [[RelayStation.ROOFED[1], 2.7], [RelayStation.ROOFED[2], 2.6], [RelayStation.ROOFED[4], 2.8]]:
		var rect: Rect2 = hut[0]
		var middle := rect.get_center()
		RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, Vector3(middle.x, float(hut[1]) + 0.16, middle.y)), rect.size.x + 0.46, rect.size.y + 0.46, 0.3)
	# The stone hut's two slopes.
	for side: float in [-1.0, 1.0]:
		var slope := Transform3D(Basis(Vector3.RIGHT, side * deg_to_rad(24.0)), Vector3(12.6, 2.92, 2.3 + side * 1.22))
		RelayShapes.cap(kit, slope.translated_local(Vector3(0, 0.08, 0)), 5.6, 2.6, 0.15)
	# Ledges over the upper windows and the ground-floor ones.
	for side: float in [-1.0, 1.0]:
		RelayShapes.cap(kit, Transform3D(Basis.IDENTITY, Vector3(-2.0, 3.47, side * 5.56)), 16.0, 0.16, 0.08)


## The edge of the ridge: a fence over the drop, and nothing beyond it to step on.
static func _edges(kit: SiteKit) -> void:
	for fence: Array in [[Vector3(-32.6, 0, 19.3), Vector3(32.6, 0, 19.3)], [Vector3(-32.8, 0, -22.9), Vector3(32.8, 0, -22.9)],
			[Vector3(-32.8, 0, -22.9), Vector3(-32.8, 0, 19.3)], [Vector3(32.8, 0, -22.9), Vector3(32.8, 0, 19.3)]]:
		var from: Vector3 = fence[0]
		var to: Vector3 = fence[1]
		var run := to - from
		var long := run.length()
		var along := run / long
		kit.fence_off((from + to) * 0.5 + Vector3.UP * 2.0, Vector3(maxf(absf(run.x), 0.3), 4.0, maxf(absf(run.z), 0.3)))
		var count := int(long / 2.6)
		kit.surf = MapSurf.WOOD
		var before := from
		for i in count + 1:
			var p := from + along * (long * i / count)
			var lean := Vector3(sin(i * 7.7) * 0.06, 0, cos(i * 5.3) * 0.06)
			var top := p + lean + Vector3.UP * (1.15 + 0.1 * sin(i * 3.3))
			kit.bar(p + Vector3.DOWN * 0.3, top, 0.11, Color(0.2, 0.15, 0.11), &"", MapKit.Kind.MATTE)
			if i > 0:
				for y: float in [0.42, 0.74, 1.02]:
					var mid := (before + p) * 0.5 + Vector3.UP * (y - 0.05)
					kit.bar(before + Vector3.UP * y, mid, 0.012, IRON.lightened(0.15))
					kit.bar(mid, p + Vector3.UP * y, 0.012, IRON.lightened(0.15))
			before = p
