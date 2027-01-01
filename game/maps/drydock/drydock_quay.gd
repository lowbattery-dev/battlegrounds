class_name DrydockQuay
extends Object
## The north route: the long open quay with its travelling crane, stacked containers, the fuel hut
## and things left where work stopped.

const Props := preload("res://maps/common/map_props.gd")
const M := MapMaterials.Kind.METAL
const YELLOW := Color("9a7d4a")
const BLUE := Color("3f6f8f")
const RUST := Color("8a4f36")
const OLIVE := Color("4b5344")
const GREY := Color("8c8f7e")


static func build(map: Drydock, kit: DrydockKit) -> void:
	_crane(kit)
	_stacks(kit)
	_fuel_hut(map, kit)
	_cover(kit)


## A portal crane on rails, taller than anything else: the yard's landmark.
static func _crane(kit: DrydockKit) -> void:
	kit.keep = true
	# Old paint over old steel: chipped, rusting at every joint.
	kit.surf = MapSurf.PAINT_CHIPPED
	for z: float in [-19.6, -11.2]:
		for off: float in [-0.12, 0.12]:
			kit.box(Vector3(0, 0.04, z + off), Vector3(44.0, 0.08, 0.07), Color("4a5258"), &"", 0.0, 0.0, M)
		for x: float in [-2.6, 4.6]:
			kit.box(Vector3(x, 4.0, z), Vector3(0.55, 8.0, 0.55), YELLOW, &"metal", 0.0, 0.04, M)
			kit.box(Vector3(x, 0.45, z), Vector3(1.5, 0.6, 0.8), Color("24282b"), &"metal", 0.0, 0.08, M)
			_leg(kit, x, z)
			for wheel: float in [-0.45, 0.45]:
				kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x + wheel, 0.27, z)), 0.24, 0.3, Color("24282b"), &"", 14, M)
		Props.tube(kit, Vector3(-2.6, 2.0, z), Vector3(4.6, 7.6, z), 0.09, YELLOW, 8)
		Props.tube(kit, Vector3(4.6, 2.0, z), Vector3(-2.6, 7.6, z), 0.09, YELLOW, 8)
	for x: float in [-2.6, 4.6]:
		kit.box(Vector3(x, 8.2, -15.4), Vector3(0.7, 0.6, 9.2), YELLOW, &"metal", 0.0, 0.05, M)
	kit.box(Vector3(1.0, 8.7, -15.4), Vector3(7.8, 0.4, 3.2), Color("4a5258"), &"", 0.0, 0.05, M)
	# Machinery house and the driver's cab.
	kit.box(Vector3(1.0, 10.1, -15.6), Vector3(4.2, 2.4, 3.0), Color("a8432f"), &"", 0.0, 0.2, M)
	kit.box(Vector3(2.7, 9.9, -13.6), Vector3(1.4, 1.5, 1.2), Color("d8d6cc"), &"", 0.0, 0.1, M)
	kit.box(Vector3(2.7, 10.1, -12.98), Vector3(1.2, 0.8, 0.05), Color("26333d"), &"", 0.0, 0.0, M)
	kit.text(Transform3D(Basis.IDENTITY, Vector3(0.2, 10.4, -14.08)), "SWL 25T", 0.55, Color("d8d6cc"), 0.16)
	kit.text(Transform3D(Basis(Vector3.UP, PI), Vector3(0.6, 10.4, -17.12)), "TRY NO 2", 0.55, Color("d8d6cc"), 0.16)
	# The lattice jib, out over the dock, and its hook.
	var foot := Vector3(0.0, 10.6, -14.2)
	var tip := Vector3(-6.0, 17.0, -2.0)
	for chord: Array in [[Vector3(-0.6, 0, 0), Vector3(-0.2, 0, 0)], [Vector3(0.6, 0, 0), Vector3(0.2, 0, 0)], [Vector3(0, 1.1, 0), Vector3(0, 0.35, 0)]]:
		Props.tube(kit, foot + chord[0], tip + chord[1], 0.07, YELLOW, 6)
	for i in 8:
		var t := i / 8.0
		var n := (i + 1) / 8.0
		var low := foot.lerp(tip, t) + Vector3(-0.6 + 0.4 * t, 0, 0)
		var high := foot.lerp(tip, n) + Vector3(0, 1.1 - 0.75 * n, 0)
		var other := foot.lerp(tip, t) + Vector3(0.6 - 0.4 * t, 0, 0)
		Props.tube(kit, low, high, 0.03, YELLOW, 5)
		Props.tube(kit, other, high, 0.03, YELLOW, 5)
		Props.tube(kit, low, other, 0.03, YELLOW, 5)
	Props.cable(kit, Vector3(1.0, 13.0, -15.6), tip + Vector3.UP * 0.3, 0.4, 0.025)
	Props.cable(kit, tip, tip + Vector3(0, -9.0, 0), 0.0, 0.02)
	kit.box(tip + Vector3(0, -9.4, 0), Vector3(0.45, 0.8, 0.3), YELLOW, &"", 0.0, 0.1, M)
	Props.tube(kit, tip + Vector3(0, -9.8, 0), tip + Vector3(0.2, -10.3, 0), 0.06, Color("24282b"), 8)
	kit.surf = -1
	kit.keep = false


## What a crane leg carries: bolted splices that bleed rust, a base painted in worn warning bands
## and the rivets down its flanges.
static func _leg(kit: DrydockKit, x: float, z: float) -> void:
	# All small enough to leave out from far off.
	kit.keep = false
	var rust := Color("5e3a26")
	for side: float in [-1.0, 1.0]:
		var face := Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(x, 0, z + side * 0.276))
		var flank := Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(x + side * 0.276, 0, z))
		for xf: Transform3D in [face, flank]:
			for y: float in [2.6, 5.4]:
				kit.box_xf(xf.translated_local(Vector3(0, y, 0.006)), Vector3(0.5, 0.34, 0.012), YELLOW.darkened(0.18), &"", 0.0, M)
				for bx: float in [-0.17, 0.17]:
					for by: float in [-0.11, 0.11]:
						kit.box_xf(xf.translated_local(Vector3(bx, y + by, 0.02)), Vector3(0.035, 0.035, 0.018), rust.lightened(0.12), &"", 0.0, M)
				DrydockShip.worn_face(kit, xf.translated_local(Vector3(0, y - 0.62, 0.002)), 0.5, 0.86, YELLOW)
			for i in 3:
				kit.box_xf(xf.translated_local(Vector3(0, 0.92 + i * 0.3, 0.004)), Vector3(0.55, 0.14, 0.006), Color("26251f"), &"", 0.0)
			for i in 12:
				var y := 1.85 + i * 0.5
				for bx: float in [-0.235, 0.235]:
					if absf(y - 2.6) > 0.2 and absf(y - 5.4) > 0.2:
						kit.box_xf(xf.translated_local(Vector3(bx, y, 0.006)), Vector3(0.024, 0.024, 0.012), YELLOW.darkened(0.12), &"", 0.0, M)
	kit.keep = true


static func _stacks(kit: DrydockKit) -> void:
	kit.container(Vector3(-13.0, 0, -12.2), 0.0, BLUE)
	kit.container(Vector3(-11.0, 0, -20.0), 0.0, RUST, 6.0, 2)
	kit.container(Vector3(9.0, 0, -12.0), 8.0, OLIVE)
	kit.container(Vector3(14.0, 0, -20.0), 0.0, GREY, 6.0, 2)
	kit.container(Vector3(-22.0, 0, -11.4), 90.0, RUST)
	kit.container(Vector3(22.0, 0, -11.4), 90.0, BLUE)


static func _fuel_hut(map: Drydock, kit: DrydockKit) -> void:
	# Galvanised sheet all round, not boards.
	var tin := Color("80858a")
	kit.surf = DrydockSurf.SHEET
	kit.wall(Vector3(21.5, 0, -18.0), Vector3(26.5, 0, -18.0), 2.7, 0.1, [[2.6, 1.3, 0.0, 2.2]], tin, &"metal")
	kit.wall(Vector3(26.5, 0, -18.0), Vector3(26.5, 0, -21.0), 2.7, 0.1, [], tin, &"metal")
	kit.wall(Vector3(26.5, 0, -21.0), Vector3(21.5, 0, -21.0), 2.7, 0.1, [], tin, &"metal")
	kit.wall(Vector3(21.5, 0, -21.0), Vector3(21.5, 0, -18.0), 2.7, 0.1, [[1.5, 1.1, 1.0, 1.9]], tin, &"metal")
	# The ridges of the sheets, standing proud outside.
	for i in 19:
		var x := 21.65 + i * 0.262
		kit.box(Vector3(x, 1.35, -21.06), Vector3(0.07, 2.68, 0.03), tin.lightened(0.07), &"", 0.0, 0.0, M)
		if absf(x - 24.1) > 0.72:
			kit.box(Vector3(x, 1.35, -17.94), Vector3(0.07, 2.68, 0.03), tin.lightened(0.07), &"", 0.0, 0.0, M)
	for i in 11:
		var z := -20.85 + i * 0.27
		kit.box(Vector3(26.56, 1.35, z), Vector3(0.03, 2.68, 0.07), tin.lightened(0.07), &"", 0.0, 0.0, M)
		if absf(z + 19.5) > 0.62:
			kit.box(Vector3(21.44, 1.35, z), Vector3(0.03, 2.68, 0.07), tin.lightened(0.07), &"", 0.0, 0.0, M)
	kit.surf = -1
	kit.sheet_roof(Vector3(24.0, 2.76, -19.5), 5.4, 3.5, Color("7d7f7c"))
	# Corner flashing and the closure under the sheets.
	for x: float in [21.5, 26.5]:
		for z: float in [-18.0, -21.0]:
			kit.box(Vector3(x, 1.38, z), Vector3(0.16, 2.76, 0.16), Color("4a5258"), &"", 0.0, 0.0, M)
	for z: float in [-18.0, -21.0]:
		kit.box(Vector3(24.0, 2.74, z), Vector3(5.1, 0.12, 0.13), Color("4a5258"), &"", 0.0, 0.0, M)
	for x: float in [21.5, 26.5]:
		kit.box(Vector3(x, 2.74, -19.5), Vector3(0.13, 0.12, 3.0), Color("4a5258"), &"", 0.0, 0.0, M)
	kit.fence_off(Vector3(24.0, 5.2, -19.5), Vector3(5.6, 4.6, 3.4))
	for x: float in [25.2, 25.9]:
		kit.drum(Vector3(x, 0, -20.5), Color("d9782d"))
	kit.box(Vector3(22.3, 0.5, -20.6), Vector3(1.2, 1.0, 0.6), OLIVE, &"metal", 0.0, 0.08, M)
	kit.sign_board(Transform3D(Basis.IDENTITY, Vector3(25.6, 1.8, -17.92)), ["NO SMOKING", "FUEL STORE"], 1.3, 0.7)
	kit.lamp(Vector3(24.0, 2.5, -19.5), Color("ffa850"), 4.5, 0.9)
	# The bowser tank beside it.
	kit.cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(19.0, 1.0, -20.4)), 0.7, 2.6, Color("a39072"), &"metal", 18, M)
	for x: float in [18.1, 19.9]:
		kit.box(Vector3(x, 0.2, -20.4), Vector3(0.2, 0.4, 1.2), Color("24282b"), &"metal", 0.0, 0.03, M)
	Props.cable(kit, Vector3(20.3, 0.9, -20.4), Vector3(21.5, 0.05, -18.6), 0.25, 0.04)


## Cover every few metres down the quay, half of it low.
static func _cover(kit: DrydockKit) -> void:
	kit.crate_stack(Vector3(-17.5, 0, -12.6), Vector3(2.0, 1.1, 1.2), 6.0)
	kit.crate_stack(Vector3(-6.5, 0, -10.6), Vector3(1.6, 1.1, 0.9), -4.0, OLIVE)
	kit.crate_stack(Vector3(-7.0, 0, -18.4), Vector3(1.4, 1.65, 1.4), 12.0)
	Props.sandbags(kit, Vector3(5.6, 0, -18.4), Vector3(8.0, 0, -17.8), 5)
	kit.crate_stack(Vector3(17.0, 0, -12.8), Vector3(2.2, 1.65, 1.2), 0.0, OLIVE)
	kit.crate_stack(Vector3(-27.0, 0, -15.5), Vector3(1.4, 1.1, 1.4), 30.0)
	kit.crate_stack(Vector3(27.0, 0, -14.6), Vector3(1.4, 1.1, 1.4), -20.0)
	for at: Array in [[-2.0, -9.4], [-1.3, -9.9], [12.6, -9.6], [-19.0, -19.6], [19.6, -13.8], [-25.0, -12.0]]:
		kit.drum(Vector3(at[0], 0, at[1]), [Color("d9782d"), Color("4a5258"), BLUE][absi(int(at[0])) % 3])
	# Tall stacks that break the long diagonals from one end yard into the other. In the north-east the fuel
	# hut does that by itself, and its door has to stay free.
	kit.crate_stack(Vector3(-23.6, 0, -18.0), Vector3(1.4, 2.2, 2.8), -4.0)
	for side: float in [-1.0, 1.0]:
		kit.crate_stack(Vector3(side * 23.8, 0, -5.8), Vector3(1.3, 2.2, 2.4), -5.0 * side, OLIVE)
	# A winch and a coil of hawser by the edge.
	kit.box(Vector3(-20.0, 0.25, -16.8), Vector3(1.8, 0.5, 1.0), Color("24282b"), &"metal", 0.0, 0.05, M)
	kit.cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-20.0, 0.85, -16.8)), 0.4, 1.2, RUST, &"metal", 18, M)
	for x: float in [-20.65, -19.35]:
		kit.cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x, 0.85, -16.8)), 0.55, 0.1, Color("4a5258"), &"", 18, M)
	for ring: Array in [[0.55, 0.05], [0.4, 0.13]]:
		for i in 14:
			var a := TAU * i / 14.0
			var b := TAU * (i + 1) / 14.0
			Props.tube(kit.fine, Vector3(-4.6 + cos(a) * ring[0], ring[1], -20.6 + sin(a) * ring[0]),
					Vector3(-4.6 + cos(b) * ring[0], ring[1], -20.6 + sin(b) * ring[0]), 0.05, Color("a39072"), 6)
	for x: float in [-24.0, 8.0]:
		Props.lamp(kit, Vector3(x, 0, -21.0), -90.0)
		kit.lamps.append([Vector3(x, 4.5, -20.2), Color("ffb060"), 8.0, 0.7])
