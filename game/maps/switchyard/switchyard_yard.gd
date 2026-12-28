class_name SwitchyardYard
extends Object
## What stands about in the yard: the stacks that are cover in the lanes, the water tower in the
## west, the engine shed in the north east, the pump house by the tank wagons, the gate lodge, the
## fences, poles, lamps, horns and lettering.

const IRON := Color("4a4640")
const RUST := Color("6e4a34")
const BRICK := Color("8b5f4d")
const PALE := Color("cfc8b4")

## Cover: x, z, long, deep, tall, what it is.
const STACKS := [
	# The ends: what hides the starts from each other.
	[-23.8, -19.7, 0.8, 1.7, 1.9, "sleepers"], [-23.6, -9.3, 1.2, 1.6, 2.2, "crates"], [-24.0, 5.6, 1.0, 2.0, 2.2, "sleepers"],
	[-23.6, 13.4, 1.4, 3.2, 2.4, "crates"], [25.7, -8.2, 1.2, 1.8, 2.2, "crates"], [23.6, -1.8, 1.2, 2.8, 2.2, "sleepers"],
	[24.0, 5.5, 1.0, 2.0, 2.2, "crates"], [24.6, 14.6, 1.4, 3.0, 2.2, "sleepers"],
	# Lane A, between the north siding and the middle track.
	[-4.6, -12.2, 2.6, 1.1, 2.0, "sleepers"], [-10.5, -9.8, 1.6, 1.0, 1.1, "drums"], [3.0, -9.8, 1.2, 1.4, 2.0, "crates"],
	[9.0, -13.5, 1.0, 1.6, 1.0, "rails"], [-11.0, -11.6, 1.4, 1.0, 1.1, "crates"],
	# Lane B, round the cabin.
	[-19.5, -3.6, 1.2, 2.4, 1.9, "sleepers"], [15.5, -2.4, 1.2, 2.4, 2.0, "crates"], [-9.5, -1.4, 1.2, 1.2, 1.1, "drums"],
	[-21.8, -2.6, 1.4, 1.4, 1.1, "crates"],
	# Lane C and the line along the platform.
	[-4.5, 5.6, 1.1, 1.6, 2.1, "crates"], [6.5, 5.4, 2.4, 1.0, 1.0, "rails"], [14.0, 7.7, 2.2, 1.7, 1.9, "trolley"], [-11.5, 7.7, 2.2, 1.7, 2.0, "trolley"],
	[-17.0, 5.6, 2.4, 1.0, 1.1, "sleepers"],
	# Beyond the platform's ends.
	[-22.5, 16.0, 3.0, 1.4, 1.3, "rails"], [25.0, 18.6, 1.6, 2.4, 1.4, "drums"],
]


static func build(_map: Switchyard, kit: SiteKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for stack: Array in STACKS:
		var at := Vector3(stack[0], 0.0, stack[1])
		var size := Vector3(stack[2], stack[4], stack[3])
		match stack[5]:
			"sleepers": _sleeper_stack(kit, at, size, random)
			"crates": crates(kit, at, size, 0.0, random)
			"drums": _drums(kit, at, size, random)
			"rails": _rail_stack(kit, at, size, random)
			"trolley": _trolley(kit, at, size, random)
	_water_tower(kit)
	_engine_shed(kit)
	_pump_house(kit)
	_gate_lodge(kit)
	_fences(kit, random)
	_poles(kit)
	_furniture(kit, random)
	_lettering(kit)


## Crates nailed up from boards, with battens round their edges, stacked to fill a space. at is the
## middle of the underside. (The scanned crate is a thousand triangles apiece.)
static func crates(kit: SiteKit, at: Vector3, size: Vector3, yaw: float, random: RandomNumberGenerator) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	kit.collide_box(xf.translated_local(Vector3.UP * size.y * 0.5), size, &"wood")
	if at.y < 0.06:
		kit.contact(at, Vector2(size.x, size.z), deg_to_rad(yaw), 0.45, 0.35)
	var rows := maxi(1, roundi(size.y / 0.6))
	var across := maxi(1, roundi(size.x / 1.0))
	var deep := maxi(1, roundi(size.z / 1.0))
	var cell := Vector3(size.x / across, size.y / rows, size.z / deep)
	for r in rows:
		for i in across:
			for k in deep:
				var tone := random.randf_range(0.7, 1.15)
				var wood := Color(0.43 * tone, 0.34 * tone, 0.22 * tone) if (i + r + k) % 3 else Color(0.3 * tone, 0.33 * tone, 0.22 * tone)
				var spot := Vector3(-size.x * 0.5 + cell.x * (i + 0.5), cell.y * (r + 0.5), -size.z * 0.5 + cell.z * (k + 0.5))
				var box := xf * Transform3D(Basis(Vector3.UP, random.randf_range(-0.04, 0.04)), spot)
				var half := cell * 0.5 - Vector3(0.02, 0.006, 0.02)
				kit.surf = MapSurf.PLANKS
				kit.box_xf(box, half * 2.0 - Vector3(0.03, 0.0, 0.03), wood, &"", 0.0)
				var batten := wood.darkened(0.3)
				for sx: float in [-1.0, 1.0]:
					for sz: float in [-1.0, 1.0]:
						kit.box_xf(box.translated_local(Vector3(sx * half.x, 0, sz * half.z)), Vector3(0.07, half.y * 2.0, 0.07), batten, &"", 0.0)
				for sy: float in [-1.0, 1.0]:
					for sz: float in [-1.0, 1.0]:
						kit.box_xf(box.translated_local(Vector3(0, sy * (half.y - 0.035), sz * half.z)), Vector3(half.x * 2.0, 0.07, 0.04), batten, &"", 0.0)
				kit.surf = -1


## Old sleepers laid crosswise, layer on layer.
static func _sleeper_stack(kit: SiteKit, at: Vector3, size: Vector3, random: RandomNumberGenerator) -> void:
	kit.collide_box(Transform3D(Basis.IDENTITY, at + Vector3.UP * size.y * 0.5), size, &"wood")
	kit.contact(at, Vector2(size.x, size.z), 0.0, 0.5, 0.35)
	var layers := roundi(size.y / 0.16)
	var high := size.y / layers
	for layer in layers:
		var along_x := layer % 2 == 0 and size.x >= size.z or layer % 2 == 1 and size.x < size.z
		var long := size.x if along_x else size.z
		var deep := size.z if along_x else size.x
		# The layers underneath lie close; the short ones across leave gaps.
		var count := maxi(2, roundi(deep / (0.27 if (long >= deep) else 0.5)))
		for i in count:
			var off := -deep * 0.5 + 0.13 + (deep - 0.26) * i / maxf(count - 1, 1)
			var tone := random.randf_range(0.6, 1.2)
			var wood := Color(0.235 * tone, 0.18 * tone, 0.135 * tone)
			var shift := random.randf_range(-0.12, 0.12)
			var centre := at + Vector3(shift if along_x else off, high * (layer + 0.5), off if along_x else shift)
			var own := long - random.randf_range(0.0, 0.22)
			var box := Vector3(own, high - 0.012, 0.245) if along_x else Vector3(0.245, high - 0.012, own)
			kit.surf = MapSurf.PLANKS
			kit.box(centre, box, wood, &"", random.randf_range(-3.5, 3.5), 0.0)
			# End grain, paler and split.
			for end: float in [-1.0, 1.0]:
				var face := centre + (Vector3(end * (own * 0.5 + 0.002), 0, 0) if along_x else Vector3(0, 0, end * (own * 0.5 + 0.002)))
				kit.surf = MapSurf.WOOD
				kit.box(face, Vector3(0.008, high - 0.03, 0.21) if along_x else Vector3(0.21, high - 0.03, 0.008), wood.lightened(0.18), &"", 0.0, 0.0)
			kit.surf = -1


static func _drums(kit: SiteKit, at: Vector3, size: Vector3, random: RandomNumberGenerator) -> void:
	var tints: Array[Color] = [Color("7a3428"), Color("3f5a68"), Color("5a6040"), Color("6e4a34")]
	var across := maxi(1, roundi(size.x / 0.62))
	var deep := maxi(1, roundi(size.z / 0.62))
	for i in across:
		for k in deep:
			var spot := at + Vector3(-size.x * 0.5 + size.x * (i + 0.5) / across, 0.0, -size.z * 0.5 + size.z * (k + 0.5) / deep)
			spot += Vector3(random.randf_range(-0.03, 0.03), 0.0, random.randf_range(-0.03, 0.03))
			var tint := tints[random.randi() % tints.size()]
			for high in (2 if size.y > 1.2 else 1):
				var base := spot + Vector3.UP * (0.9 * high)
				kit.cylinder(Transform3D(Basis.IDENTITY, base + Vector3.UP * 0.45), 0.29, 0.88, tint, &"metal", 14, MapKit.Kind.METAL)
				for y: float in [0.03, 0.3, 0.6, 0.87]:
					kit.cylinder(Transform3D(Basis.IDENTITY, base + Vector3.UP * y), 0.302, 0.03, tint.darkened(0.25), &"", 14, MapKit.Kind.METAL)
				kit.cylinder(Transform3D(Basis.IDENTITY, base + Vector3(0.14, 0.9, 0.06)), 0.035, 0.02, IRON, &"", 8, MapKit.Kind.METAL)
	kit.contact(at, Vector2(size.x, size.z), 0.0, 0.5, 0.3)


## Spare rails on timber bearers.
static func _rail_stack(kit: SiteKit, at: Vector3, size: Vector3, random: RandomNumberGenerator) -> void:
	kit.collide_box(Transform3D(Basis.IDENTITY, at + Vector3.UP * size.y * 0.5), size, &"metal")
	kit.contact(at, Vector2(size.x, size.z), 0.0, 0.45, 0.3)
	var along_x := size.x >= size.z
	var long := maxf(size.x, size.z)
	var deep := minf(size.x, size.z)
	var turn := 0.0 if along_x else 90.0
	var basis := Basis(Vector3.UP, deg_to_rad(turn))
	var layers := int(size.y / 0.2)
	var high := size.y / layers
	for layer in layers:
		for x: float in [-0.36, 0.0, 0.36]:
			kit.surf = MapSurf.PLANKS
			kit.box(at + basis * Vector3(x * long, high * layer + 0.025, 0), Vector3(0.14, 0.05, deep), Color("4a3a2a"), &"", turn, 0.0)
			kit.surf = -1
		var count := int(deep / 0.17)
		for i in count:
			var z := -deep * 0.5 + deep * (i + 0.5) / count
			var shift := random.randf_range(-0.12, 0.12)
			var foot := high * layer + 0.05
			for part: Array in [[0.012, 0.024, 0.12], [0.07, 0.092, 0.024], [0.13, 0.034, 0.066]]:
				kit.box(at + basis * Vector3(shift, foot + float(part[0]), z), Vector3(long - 0.1, part[1], part[2]),
						RUST.darkened(random.randf_range(0.0, 0.25)), &"", turn, 0.0, MapKit.Kind.METAL)


## A platelayers' trolley standing on the line, loaded with sleepers.
static func _trolley(kit: SiteKit, at: Vector3, size: Vector3, random: RandomNumberGenerator) -> void:
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.75, 0.75]:
			var wheel := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(x, 0.42, z))
			kit.cylinder(wheel, 0.23, 0.07, IRON, &"", 16, MapKit.Kind.METAL)
			kit.cylinder(wheel.translated_local(Vector3(0, -signf(z) * 0.04, 0)), 0.26, 0.02, IRON.darkened(0.2), &"", 16, MapKit.Kind.METAL)
		kit.bar(at + Vector3(x, 0.42, -0.75), at + Vector3(x, 0.42, 0.75), 0.07, IRON)
	kit.block(at + Vector3(-size.x * 0.5, 0.5, -size.z * 0.5), at + Vector3(size.x * 0.5, 0.64, size.z * 0.5), Color("5a4a38"), &"wood")
	_sleeper_stack(kit, at + Vector3(0, 0.64, 0), Vector3(size.x - 0.1, size.y - 0.64, size.z - 0.1), random)


## The west's landmark: a brick stand, a riveted iron tank on it, the swinging spout and a ladder.
static func _water_tower(kit: SiteKit) -> void:
	var at := Vector3(-23.0, 0.0, -11.4)
	kit.surf = DrydockSurf.BRICK
	kit.box(at + Vector3.UP * 1.9, Vector3(3.0, 3.8, 3.0), BRICK, &"concrete", 0.0, 0.0)
	kit.surf = -1
	for y: float in [0.15, 3.7]:
		kit.box(at + Vector3.UP * y, Vector3(3.14, 0.3 if y < 1.0 else 0.22, 3.14), Color("8b877c"), &"")
	# A door and a small arched window in the stand.
	kit.surf = DrydockSurf.DOOR
	kit.box(at + Vector3(1.52, 1.05, 0.3), Vector3(0.05, 2.1, 0.95), Color("5a6050"), &"", 0.0, 0.0)
	kit.surf = -1
	kit.box(at + Vector3(1.53, 2.7, -0.7), Vector3(0.04, 0.7, 0.55), Color("1c2126"), &"", 0.0, 0.0)
	kit.box(at + Vector3(1.55, 2.34, -0.7), Vector3(0.1, 0.07, 0.7), PALE.darkened(0.2), &"", 0.0, 0.0)
	var tank := at + Vector3.UP * 5.05
	kit.cylinder(Transform3D(Basis.IDENTITY, tank), 1.95, 2.4, Color("4f5148"), &"metal", 28, MapKit.Kind.METAL)
	for y: float in [-1.18, -0.4, 0.4, 1.18]:
		kit.cylinder(Transform3D(Basis.IDENTITY, tank + Vector3.UP * y), 1.985, 0.07, RUST, &"", 28, MapKit.Kind.METAL)
	for i in 28:
		var way := Vector3(cos(TAU * i / 28.0), 0.0, sin(TAU * i / 28.0))
		for y: float in [-1.02, -0.56, -0.24, 0.24, 0.56, 1.02]:
			kit.box(tank + way * 1.955 + Vector3.UP * y, Vector3(0.035, 0.035, 0.035), RUST.darkened(0.2), &"", 45.0, 0.0, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, tank + Vector3.UP * 1.45), 2.05, 0.5, Color("3d3f3a"), &"", 28, MapKit.Kind.METAL, 0.12)
	kit.cylinder(Transform3D(Basis.IDENTITY, tank + Vector3.UP * 1.8), 0.1, 0.35, IRON, &"", 8, MapKit.Kind.METAL)
	# The spout over the line, its counterweight and the hose.
	var elbow := at + Vector3(1.9, 3.95, -1.0)
	kit.bar(at + Vector3(1.4, 3.95, -1.0), elbow, 0.16, IRON)
	kit.bar(elbow, elbow + Vector3(1.6, -0.1, -0.7), 0.12, IRON)
	var mouth := elbow + Vector3(1.6, -0.1, -0.7)
	for i in 6:
		kit.cylinder(Transform3D(Basis.IDENTITY, mouth + Vector3(0.02 * i, -0.18 - i * 0.2, 0)), 0.07, 0.19, Color("2a2622"), &"", 10)
	kit.bar(elbow + Vector3(0.2, 0.0, 0), elbow + Vector3(0.2, -1.4, 0.0), 0.02, IRON)
	# The ladder.
	for dz: float in [0.9, 1.35]:
		kit.bar(at + Vector3(1.6, 0.0, dz), at + Vector3(1.6, 3.85, dz), 0.04, IRON)
		kit.bar(tank + Vector3(2.02, -1.25, dz - 0.0), tank + Vector3(2.02, 1.35, dz), 0.04, IRON)
	for i in 14:
		kit.bar(at + Vector3(1.6, 0.3 + i * 0.27, 0.9), at + Vector3(1.6, 0.3 + i * 0.27, 1.35), 0.02, IRON)


## The east's landmark: a brick engine shed with a corrugated roof, its great doors swung back.
static func _engine_shed(kit: SiteKit) -> void:
	kit.surf = DrydockSurf.BRICK
	for wall: Array in [[24.5, -20.6, 30.0, -20.6, [[3.0, 1.2, 1.3, 2.9]]], [30.0, -20.6, 30.0, -13.2, []], [30.0, -13.2, 24.5, -13.2, [[2.6, 1.2, 1.3, 2.9]]]]:
		kit.wall(Vector3(wall[0], 0, wall[1]), Vector3(wall[2], 0, wall[3]), 4.6, 0.35, wall[4], BRICK)
	# Piers at the mouth and the beam over it.
	for z: float in [-20.6, -13.2]:
		kit.box(Vector3(24.5, 2.4, z), Vector3(0.55, 4.8, 0.55), BRICK, &"concrete", 0.0, 0.0)
	kit.surf = -1
	kit.box(Vector3(24.5, 4.75, -16.9), Vector3(0.3, 0.45, 7.9), IRON, &"metal", 0.0, 0.0, MapKit.Kind.METAL)
	# Gable and roof, two pitches of corrugated sheet.
	kit.surf = DrydockSurf.SHEET
	for side: float in [-1.0, 1.0]:
		var xf := Transform3D(Basis(Vector3.RIGHT, side * deg_to_rad(16.0)), Vector3(27.25, 5.45, -16.9 + side * 2.05))
		kit.box_xf(xf, Vector3(6.4, 0.07, 4.35), Color("7a756a"), &"metal", 0.0)
	for x: float in [24.45, 30.05]:
		for i in 8:
			var high := 1.15 * (1.0 - absf(i - 3.5) / 4.0)
			kit.box(Vector3(x, 4.95 + high * 0.5, -20.2 + i * 0.94), Vector3(0.09, high, 0.96), Color("6a6e70"), &"", 0.0, 0.0)
	# The doors, swung out against the piers.
	kit.surf = DrydockSurf.DOOR
	for z: float in [-20.5, -13.3]:
		kit.box(Vector3(22.9, 2.1, z + (-0.3 if z < -16.0 else 0.3)), Vector3(2.7, 4.1, 0.09), Color("5d6a58"), &"wood", 8.0 if z < -16.0 else -8.0, 0.0)
	kit.surf = -1
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(28.0, 6.5, -18.4)), 0.22, 1.3, IRON, &"", 12, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(28.0, 7.2, -18.4)), 0.34, 0.12, IRON, &"", 12, MapKit.Kind.METAL, 0.2)


## The pump house that fills the tank wagons: a block hut, pipes, valves and hoses.
static func _pump_house(kit: SiteKit) -> void:
	var at := Vector3(20.6, 0.0, -11.4)
	kit.surf = DrydockSurf.BLOCK
	kit.box(at + Vector3.UP * 1.35, Vector3(3.0, 2.7, 2.2), Color("7a776c"), &"concrete", 0.0, 0.0)
	kit.surf = DrydockSurf.SHEET
	kit.box_xf(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(5.0)), at + Vector3.UP * 2.84), Vector3(3.4, 0.09, 2.7), Color("6e6a60"), &"metal", 0.0)
	kit.surf = DrydockSurf.DOOR
	kit.box(at + Vector3(-0.75, 1.02, 1.12), Vector3(0.95, 2.04, 0.05), Color("4a5a62"), &"", 0.0, 0.0)
	kit.surf = -1
	kit.model("yd_caged_lamp", Transform3D(Basis.IDENTITY, at + Vector3(-0.75, 2.3, 1.16)))
	kit.model("yd_fuse_cabinet", Transform3D(Basis.IDENTITY, at + Vector3(0.7, 1.1, 1.14)))
	# Pipes out to the wagons, on stools, with their wheels.
	var pipe := Color("77736a")
	for dx: float in [-0.9, 0.3]:
		kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(dx, 0.45, -2.1)), 0.09, 2.1, pipe, &"", 12, MapKit.Kind.METAL)
		kit.box(at + Vector3(dx, 0.2, -2.4), Vector3(0.24, 0.4, 0.16), Color("8b877c"), &"concrete")
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3(dx, 0.66, -1.7)), 0.025, 0.3, IRON, &"", 8, MapKit.Kind.METAL)
		for i in 12:
			var a := TAU * i / 12.0
			var b := TAU * (i + 1) / 12.0
			var hub := at + Vector3(dx, 0.82, -1.7)
			kit.bar(hub + Vector3(cos(a), 0, sin(a)) * 0.15, hub + Vector3(cos(b), 0, sin(b)) * 0.15, 0.025, Color("8e2f22"))
			if i % 4 == 0:
				kit.bar(hub, hub + Vector3(cos(a), 0, sin(a)) * 0.15, 0.018, Color("8e2f22"))
	# A hose lying in loops.
	var last := at + Vector3(-1.6, 0.5, -0.4)
	for i in 36:
		var t := i / 35.0
		var next := at + Vector3(-1.75 - sin(t * 9.0) * 0.45 - t * 0.5, maxf(0.05, 0.5 - t * 2.4), -0.4 + t * 2.0 + cos(t * 9.0) * 0.4)
		kit.bar(last, next, 0.075, Color("24211e"), &"", MapKit.Kind.MATTE)
		last = next
	kit.contact(at, Vector2(3.0, 2.2), 0.0, 0.45, 0.4)


## The gatekeeper's brick lodge at the west end.
static func _gate_lodge(kit: SiteKit) -> void:
	var at := Vector3(-24.6, 0.0, -0.6)
	kit.surf = DrydockSurf.BRICK
	kit.box(at + Vector3.UP * 1.45, Vector3(2.4, 2.9, 3.8), BRICK, &"concrete", 0.0, 0.0)
	kit.surf = -1
	for side: float in [-1.0, 1.0]:
		kit.box_xf(Transform3D(Basis(Vector3.BACK, side * deg_to_rad(-22.0)), at + Vector3(side * 0.66, 3.16, 0)), Vector3(1.5, 0.09, 4.2), Color("3f4448"), &"metal", 0.0)
	kit.box(at + Vector3(0, 3.0, 0), Vector3(2.3, 0.24, 3.78), BRICK.darkened(0.2), &"", 0.0, 0.0)
	kit.box(at + Vector3(0.0, 0.1, 0.0), Vector3(2.5, 0.2, 3.9), Color("8b877c"), &"")
	kit.surf = DrydockSurf.DOOR
	kit.box(at + Vector3(1.21, 1.05, 0.9), Vector3(0.05, 2.1, 0.95), Color("4f6050"), &"", 0.0, 0.0)
	kit.surf = -1
	kit.model("yd_window_square", Transform3D(Basis(Vector3.UP, PI * 0.5).scaled_local(Vector3(0.8, 0.8, 0.8)), at + Vector3(1.22, 1.15, -0.8)))
	kit.model("yd_door_lamp", Transform3D(Basis(Vector3.UP, PI * 0.5), at + Vector3(1.24, 2.45, 0.9)))
	kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3(-0.5, 3.7, 1.2)), 0.09, 0.8, IRON, &"", 10, MapKit.Kind.METAL)
	kit.contact(at, Vector2(2.4, 3.8), 0.0, 0.45, 0.4)


## Brick walls with steel gates across the lines at both ends; post and wire to the north, sheet
## iron to the south.
static func _fences(kit: SiteKit, random: RandomNumberGenerator) -> void:
	for x: float in [-30.25, 30.25]:
		var gaps: Array[Vector2] = []
		for z: float in SwitchyardGround.TRACKS:
			gaps.append(Vector2(z - 1.9, z + 1.9))
		var from := -21.2
		for gap: Vector2 in gaps + [Vector2(21.2, 21.2)]:
			if gap.x - from > 0.3:
				kit.surf = DrydockSurf.BRICK_OLD
				kit.block(Vector3(x - 0.15, 0.0, from), Vector3(x + 0.15, 2.1, gap.x), Color("85604f"))
				kit.surf = -1
				kit.block(Vector3(x - 0.2, 2.1, from), Vector3(x + 0.2, 2.2, gap.x), Color("8b877c"))
			if gap.y < 21.0:
				_gate(kit, x, gap.x, gap.y)
			from = gap.y
	# Post and wire: one sees the bank and the birches through it.
	var x := -30.0
	while x <= 24.0:
		var lean := random.randf_range(-0.04, 0.04)
		kit.bar(Vector3(x, 0.0, -21.15), Vector3(x + lean, 1.35, -21.15), 0.11, Color("5a4a38"), &"", MapKit.Kind.MATTE)
		x += 2.6
	for y: float in [0.4, 0.75, 1.1]:
		kit.bar(Vector3(-30.0, y, -21.15), Vector3(24.4, y, -21.15), 0.012, RUST)
	# Sheet iron behind the goods shed, patched and leaning.
	x = -30.0
	while x < 29.9:
		if not (x > -26.2 and x < -22.4):
			kit.surf = DrydockSurf.SHEET
			var tone := random.randf_range(0.75, 1.1)
			var base := Color("7d7a70") if random.randf() > 0.3 else Color("8a6a52")
			kit.box(Vector3(x + 0.55, 1.05 + random.randf_range(-0.06, 0.06), 21.3 + random.randf_range(-0.02, 0.02)),
					Vector3(1.12, 2.1, 0.04), base * tone, &"", random.randf_range(-1.5, 1.5), 0.0)
			kit.surf = -1
		x += 1.1
	# The culvert that takes the ditch under the tracks: a concrete head wall and the dark mouth.
	kit.box(Vector3(-24.3, 0.75, 21.15), Vector3(3.8, 1.5, 0.5), Color("8a8983"), &"concrete")
	kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-24.3, 0.45, 20.88)), 0.78, 0.06, Color("77746a"), &"", 20)
	kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-24.3, 0.45, 20.86)), 0.64, 0.06, Color("0b0c0d"), &"", 20)
	for i in 6:
		kit.bar(Vector3(-24.8 + i * 0.2, 0.0, 20.8), Vector3(-24.8 + i * 0.2, 1.0, 20.8), 0.025, RUST)


static func _gate(kit: SiteKit, x: float, z0: float, z1: float) -> void:
	for z: float in [z0 + 0.06, z1 - 0.06]:
		kit.box(Vector3(x, 1.2, z), Vector3(0.14, 2.4, 0.14), IRON, &"", 0.0, 0.0, MapKit.Kind.METAL)
	for y: float in [0.22, 1.1, 1.95]:
		kit.bar(Vector3(x, y, z0), Vector3(x, y, z1), 0.05, IRON)
	var z := z0 + 0.2
	while z < z1 - 0.1:
		kit.bar(Vector3(x, 0.14, z), Vector3(x, 2.1, z), 0.025, IRON.lightened(0.04))
		z += 0.17
	for half: Array in [[z0, (z0 + z1) * 0.5], [(z0 + z1) * 0.5, z1]]:
		kit.bar(Vector3(x, 0.22, half[0]), Vector3(x, 1.95, half[1]), 0.035, IRON)


## Telegraph poles along the bank, with their arms and sagging wires.
static func _poles(kit: SiteKit) -> void:
	var places: Array[float] = [-44.0, -30.0, -17.0, -3.0, 11.0, 25.0, 40.0]
	for i in places.size():
		var at := Vector3(places[i], SwitchyardGround.height(places[i], -23.4), -23.4)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 3.6), 0.13, 7.2, Color("4a3c2e"), &"", 10, MapKit.Kind.MATTE, 0.09)
		for y: float in [6.9, 6.35]:
			kit.bar(at + Vector3(0, y, -0.75), at + Vector3(0, y, 0.75), 0.09, Color("3d3226"), &"", MapKit.Kind.MATTE)
			for dz: float in [-0.68, -0.38, 0.38, 0.68]:
				kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3(0, y + 0.11, dz)), 0.035, 0.11, Color("8fa9a0"), &"", 8)
		if i == 0:
			continue
		var before := Vector3(places[i - 1], SwitchyardGround.height(places[i - 1], -23.4), -23.4)
		for dz: float in [-0.68, 0.38]:
			for y: float in [7.02, 6.47]:
				var last := before + Vector3(0, y, dz)
				for k in range(1, 7):
					var t := k / 6.0
					var next := before.lerp(at, t) + Vector3(0, y - sin(t * PI) * 0.28, dz)
					kit.bar(last, next, 0.011, Color("1d1e1f"))
					last = next


## Lamp masts, loudspeaker horns, fire buckets, a bench, the bell and odds left lying.
static func _furniture(kit: SiteKit, random: RandomNumberGenerator) -> void:
	for spot: Vector3 in [Vector3(-26.6, 0, -12.8), Vector3(26.4, 0, 8.9), Vector3(-7.0, 0, -20.4)]:
		kit.cylinder(Transform3D(Basis.IDENTITY, spot + Vector3.UP * 3.4), 0.11, 6.8, Color("5f6360"), &"metal", 10, MapKit.Kind.METAL, 0.075)
		kit.box(spot + Vector3.UP * 0.2, Vector3(0.5, 0.4, 0.5), Color("8b877c"), &"concrete")
		kit.bar(spot + Vector3(0, 6.7, 0), spot + Vector3(0.7 * -signf(spot.x), 6.85, 0), 0.06, Color("5f6360"))
		var head := spot + Vector3(0.8 * -signf(spot.x), 6.8, 0)
		kit.cylinder(Transform3D(Basis.IDENTITY, head), 0.3, 0.2, Color("3d423e"), &"", 14, MapKit.Kind.METAL, 0.12)
		kit.cylinder(Transform3D(Basis.IDENTITY, head + Vector3.DOWN * 0.11), 0.16, 0.03, Color("d8d4c4"), &"", 14)
	# Two horns on a post by the cabin: the voice of the story comes from these.
	var post := Vector3(6.4, 0.0, -5.0)
	kit.cylinder(Transform3D(Basis.IDENTITY, post + Vector3.UP * 2.8), 0.07, 5.6, Color("4a4640"), &"metal", 8, MapKit.Kind.METAL)
	for way: float in [-1.0, 1.0]:
		var axis := Basis(Vector3.BACK, way * PI * 0.5)
		for part: Array in [[0.16, 0.05, 0.09], [0.34, 0.09, 0.17], [0.48, 0.17, 0.3]]:
			kit.cylinder(Transform3D(axis, post + Vector3(way * float(part[0]), 5.45, 0)), part[1] if way < 0.0 else part[2], 0.15,
					Color("7a7a70"), &"", 16, MapKit.Kind.METAL, part[2] if way < 0.0 else part[1])
	# Fire buckets on their rail by the cabin door, and a bench under the window.
	var wall := SwitchyardCabin.MIDDLE.y + SwitchyardCabin.HALF.y + 0.13
	kit.bar(Vector3(-0.7, 1.25, wall + 0.02), Vector3(0.7, 1.25, wall + 0.02), 0.05, IRON)
	for i in 4:
		var at := Vector3(-0.55 + i * 0.36, 0.98, wall + 0.14)
		kit.cylinder(Transform3D(Basis.IDENTITY, at), 0.1, 0.26, Color("9a2f22"), &"", 12, MapKit.Kind.METAL, 0.135)
		kit.bar(at + Vector3(-0.1, 0.13, 0), at + Vector3(0, 0.26, -0.1), 0.012, IRON)
		kit.bar(at + Vector3(0.1, 0.13, 0), at + Vector3(0, 0.26, -0.1), 0.012, IRON)
	var bench := Vector3(-2.55, 0.0, wall + 0.28)
	for x: float in [-0.7, 0.7]:
		kit.box(bench + Vector3(x, 0.22, 0), Vector3(0.07, 0.44, 0.34), IRON, &"metal", 0.0, 0.0, MapKit.Kind.METAL)
	kit.surf = MapSurf.PLANKS
	for dz: float in [-0.11, 0.04, 0.19]:
		kit.box(bench + Vector3(0, 0.47, dz - 0.04), Vector3(1.7, 0.045, 0.13), Color("5a4a36"), &"", 0.0, 0.0)
	for dy: float in [0.72, 0.9]:
		kit.box(bench + Vector3(0, dy, -0.22), Vector3(1.7, 0.13, 0.04), Color("5a4a36"), &"", 0.0, 0.0)
	kit.surf = -1
	# Spare wheel sets rusting in the grass.
	for spot: Array in [[-27.0, -19.2, 12.0], [-27.2, 19.4, 80.0], [26.8, -19.6, 0.0]]:
		var turn := Basis(Vector3.UP, deg_to_rad(spot[2]))
		var at := Vector3(spot[0], 0.46, spot[1])
		kit.cylinder(Transform3D(turn * Basis(Vector3.BACK, PI * 0.5), at), 0.07, 1.6, RUST, &"", 10, MapKit.Kind.METAL)
		for side: float in [-0.72, 0.72]:
			var wheel := Transform3D(turn * Basis(Vector3.BACK, PI * 0.5), at + turn.x * side)
			kit.cylinder(wheel, 0.46, 0.12, RUST.darkened(0.15), &"metal", 20, MapKit.Kind.METAL)
			kit.cylinder(wheel, 0.14, 0.2, RUST.darkened(0.35), &"", 12, MapKit.Kind.METAL)
	# A crossing barrier at the west gate, raised.
	kit.box(Vector3(-28.9, 0.55, 5.4), Vector3(0.3, 1.1, 0.3), PALE, &"metal")
	for i in 9:
		var from := Vector3(-28.9, 0.95 + i * 0.36, 5.4 - i * 0.1)
		kit.bar(from, from + Vector3(0, 0.36, -0.1), 0.09, PALE if i % 2 == 0 else Color("9a2f22"), &"", MapKit.Kind.MATTE)
	# Bits of the trade lying about.
	for spot: Vector3 in [Vector3(-6.6, 0, -12.6), Vector3(12.0, 0, -9.5), Vector3(-15.0, 0, 6.0), Vector3(2.0, 0, 5.2)]:
		for i in 3:
			var at := spot + Vector3(random.randf_range(-0.5, 0.5), 0.05, random.randf_range(-0.3, 0.3))
			var turn := random.randf_range(0.0, 180.0)
			kit.box(at, Vector3(0.8, 0.07, 0.07), RUST, &"", turn, 0.0, MapKit.Kind.METAL)
	kit.model("yd_tyre", Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0.6, 0.0)), Vector3(21.5, 0.12, 19.6)))


## Names, numbers and warnings, and the letters of the two sites.
static func _lettering(kit: SiteKit) -> void:
	var cabin_south := SwitchyardCabin.MIDDLE.y + SwitchyardCabin.HALF.y
	kit.sign_board(Transform3D(Basis.IDENTITY, Vector3(3.0, 2.45, cabin_south + 0.15)), ["TESSALY SIDINGS", "NO. 2 BOX"], 1.9, 0.6, Color("2c3f36"))
	kit.sign_board(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-23.37, 2.6, 0.3)), ["PRIVATE", "NO ENTRY"], 0.9, 0.55)
	kit.sign_board(Transform3D(Basis.IDENTITY, Vector3(20.9, 2.1, -10.27)), ["DANGER", "FUEL", "NO FLAME"], 0.75, 0.75)
	# Site A on the pump house, site B on the goods shed's east wall, inside and out.
	kit.text(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(19.08, 1.55, -11.4)), "A", 1.25, Color("d8d0ba"))
	kit.text(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(19.8, 2.9, 17.6)), "B", 1.3, Color("d8d0ba"))
	kit.text(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(20.2, 2.9, 17.6)), "B", 1.3, Color("d8d0ba"))
