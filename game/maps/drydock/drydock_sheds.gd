class_name DrydockSheds
extends Object
## The south route, indoors: the paint shed, the white office with its clock and upper floor, and
## the tool store, joined by doors and two alleys.

const Props := preload("res://maps/common/map_props.gd")
const M := MapMaterials.Kind.METAL
const WHITE := Color("aeada5")
const BLOCK := Color("93968e")
const DARK := Color("5c5044")
const STEEL := Color("4a5258")
const FRONT := 10.0
const BACK := 21.0
const UPPER := 3.0


static func build(map: Drydock, kit: DrydockKit) -> void:
	_paint_shed(map, kit)
	_office(map, kit)
	_tool_store(map, kit)
	_alleys(kit)


static func _paint_shed(map: Drydock, kit: DrydockKit) -> void:
	# x -20..-8.
	_painted(kit, Vector3(-14, 0, 15.5), Color("5d7468"))
	kit.skin = DrydockWalls.PLASTERED
	kit.wall(Vector3(-20, 0, FRONT), Vector3(-8, 0, FRONT), 3.2, 0.25,
			[[2.6, 1.8, 0.0, 2.3], [6.0, 1.8, 1.0, 2.2], [9.4, 1.8, 0.0, 2.3]], BLOCK)
	kit.wall(Vector3(-20, 0, BACK), Vector3(-8, 0, BACK), 3.2, 0.25, [], BLOCK)
	kit.wall(Vector3(-20, 0, FRONT), Vector3(-20, 0, BACK), 3.2, 0.25, [[5.0, 1.8, 0.0, 2.3]], BLOCK)
	kit.wall(Vector3(-8, 0, FRONT), Vector3(-8, 0, BACK), 3.2, 0.25, [[3.0, 1.6, 0.0, 2.3], [8.0, 1.2, 1.0, 2.1]], BLOCK)
	_painted(kit, Vector3.ZERO, Color(0, 0, 0, 0))
	kit.skin = []
	_roof(kit, -20.0, -8.0, 3.25, Color("807c72"), [[-16.0, 13.5], [-12.0, 17.0]])
	_spray_bay(kit)
	_paint_work(kit.fine)
	# A spray screen across the middle, drums, shelves and splashes.
	kit.surf = MapSurf.SMOOTH
	kit.wall(Vector3(-14.0, 0, 13.4), Vector3(-14.0, 0, BACK), 2.4, 0.08, [[4.6, 1.5, 0.0, 2.2]], Color("7d8684"), &"wood")
	kit.surf = -1
	for spot: Array in [[-19.3, 19.8, "d9782d"], [-18.6, 20.3, "3f6f8f"], [-19.3, 18.9, "4a5258"], [-9.0, 20.2, "d9782d"],
			[-9.7, 20.4, "3f6f8f"], [-13.3, 11.0, "4a5258"]]:
		kit.drum(Vector3(spot[0], 0, spot[1]), Color(spot[2] as String))
	_shelves(kit.fine, Vector3(-17.0, 0, 20.6), 0.0, 3.2)
	_bench(kit.fine, Vector3(-11.0, 0, 18.0), 90.0)
	kit.crate_stack(Vector3(-17.0, 0, 14.0), Vector3(1.4, 1.1, 1.0), 20.0)
	var random := RandomNumberGenerator.new()
	random.seed = 31
	var paints := [Color("a8432f"), Color("3f6f8f"), Color("d9782d"), Color("cfccc0")]
	for i in 34:
		var at := Vector3(random.randf_range(-19.4, -8.6), 0.004 + i * 0.0001, random.randf_range(10.6, 20.4))
		var size := random.randf_range(0.08, 0.5)
		kit.paint(Transform3D(Basis(Vector3.UP, random.randf() * TAU), at), Vector2(size, size * 0.7), paints[i % 4])
	kit.text(Transform3D(Basis(Vector3.UP, PI), Vector3(-14.0, 2.7, FRONT - 0.17)), "PAINT SHED  2", 0.36, Color("24282b"), 0.17)
	kit.lamp(Vector3(-17.0, 2.8, 16.0), Color("ffd4a4"), 7.0, 1.0)
	kit.lamp(Vector3(-11.0, 2.8, 16.0), Color("cfe0ff"), 6.5, 0.85)


## What the painters left: doors stand half primed against the back wall, open tins drip on the
## floor and the masks hang on their pegs.
static func _paint_work(kit: DrydockKit) -> void:
	var was := kit.surf
	kit.surf = MapSurf.SMOOTH
	var random := RandomNumberGenerator.new()
	random.seed = 63
	var tones := [Color("5c352b"), Color("8a867a"), Color("566a78")]
	# Two steel doors leaning on the back wall, each primed only half way.
	for part: Array in [[-10.9, 0.95, 1.9, 0.55], [-9.95, 0.8, 1.6, 0.75]]:
		var xf := Transform3D(Basis(Vector3.RIGHT, 0.13), Vector3(part[0], float(part[2]) * 0.5, 20.68))
		var split: float = part[3]
		var high: float = part[2]
		kit.box_xf(xf.translated_local(Vector3(0, -high * (1.0 - split) * 0.5, 0)), Vector3(part[1], high * split, 0.045), Color("7f4232"), &"", 0.0, M)
		kit.box_xf(xf.translated_local(Vector3(0, high * split * 0.5, 0)), Vector3(part[1], high * (1.0 - split), 0.045), Color("62615a"), &"", 0.0, M)
		for i in 9:
			var x := (i - 4) * float(part[1]) / 10.0
			var long := random.randf_range(0.02, 0.2)
			kit.box_xf(xf.translated_local(Vector3(x, high * (split - 0.5) + long * 0.5, -0.024)), Vector3(float(part[1]) / 9.0, long, 0.002), Color("7f4232"), &"", 0.0)
	# Tins: lids off, runs down the sides, one on its side in its own puddle.
	for tin: Array in [[-13.6, 19.6, 0.11, 0], [-13.4, 19.95, 0.09, 1], [-13.7, 20.3, 0.11, 2], [-12.9, 20.6, 0.08, 0], [-10.3, 16.7, 0.1, 1],
			[-10.15, 16.45, 0.08, 1], [-19.5, 17.6, 0.11, 2], [-19.45, 17.25, 0.08, 0], [-13.65, 14.3, 0.1, 0], [-13.5, 14.62, 0.08, 1]]:
		var at := Vector3(tin[0], 0.0, tin[1])
		var r: float = tin[2]
		var high := r * 2.3
		var paint: Color = tones[tin[3]]
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * high * 0.5), r, high, Color("75787a"), &"", 14, M)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * (high + 0.002)), r * 0.86, 0.004, paint, &"", 14)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * (high * 0.45)), r + 0.003, high * 0.5, paint.lerp(Color("bdb8a8"), 0.55), &"", 14)
		for i in 3:
			var turn := random.randf() * TAU
			var long := random.randf_range(0.04, high * 0.8)
			kit.box(at + Vector3(cos(turn) * (r + 0.005), high - long * 0.5, sin(turn) * (r + 0.005)), Vector3(0.022, long, 0.004), paint, &"", rad_to_deg(PI * 0.5 - turn), 0.0)
		kit.paint(Transform3D(Basis(Vector3.UP, random.randf() * TAU), at + Vector3(0.04, 0.006, 0.03)), Vector2(r * 2.8, r * 2.2), paint)
	var tipped := Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-12.6, 0.09, 19.3))
	kit.cylinder(tipped, 0.09, 0.21, Color("75787a"), &"", 14, M)
	for blob: Array in [[0.22, 0.0, 0.34, 0.2], [0.42, 0.05, 0.28, 0.24], [0.6, -0.02, 0.2, 0.13]]:
		kit.paint(Transform3D(Basis(Vector3.UP, blob[1] * 7.0), Vector3(-12.6 + blob[0], 0.0062, 19.3 + blob[1])), Vector2(blob[2], blob[3]), tones[0])
	# Two half masks on pegs.
	for x: float in [-13.62, -13.2]:
		var face := Transform3D(Basis.IDENTITY, Vector3(x, 1.62, 20.84))
		face.basis = Basis(Vector3.UP, PI)
		kit.extrude(face.translated_local(Vector3(0, 0, 0.05)), PackedVector2Array([Vector2(-0.05, -0.06), Vector2(0.05, -0.06), Vector2(0.065, 0.0), Vector2(0.025, 0.07), Vector2(-0.025, 0.07), Vector2(-0.065, 0.0)]),
				0.07, Color("2a2c2e"), &"", MapMaterials.Kind.MATTE, 0.02)
		for side: float in [-1.0, 1.0]:
			kit.cylinder(face * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(side * 0.062, -0.025, 0.085)), 0.036, 0.04, Color("8a867a"), &"", 12)
		Props.cable(kit, face * Vector3(-0.055, 0.02, 0.05), face * Vector3(0.055, 0.02, 0.05), 0.16, 0.007)
	kit.surf = was


static func _office(map: Drydock, kit: DrydockKit) -> void:
	# x -6..8, two floors, painted white with a green dado inside.
	kit.surf = MapSurf.SMOOTH
	_painted(kit, Vector3(1, 0, 15.5), Color("566a5c"))
	kit.skin = DrydockWalls.BRICKED
	kit.wall(Vector3(-6, 0, FRONT), Vector3(8, 0, FRONT), UPPER, 0.25,
			[[2.6, 1.4, 1.0, 2.2], [7.0, 1.9, 0.0, 2.4], [11.6, 1.4, 1.0, 2.2]], WHITE)
	kit.wall(Vector3(-6, UPPER, FRONT), Vector3(8, UPPER, FRONT), 3.0, 0.25,
			[[2.6, 1.4, 0.95, 2.25], [5.4, 1.4, 0.95, 2.25], [9.6, 1.4, 0.95, 2.25], [12.4, 1.4, 0.95, 2.25]], WHITE)
	kit.wall(Vector3(-6, 0, BACK), Vector3(8, 0, BACK), 6.0, 0.25, [], WHITE)
	kit.wall(Vector3(-6, 0, FRONT), Vector3(-6, 0, BACK), UPPER, 0.25, [[3.0, 1.6, 0.0, 2.3]], WHITE)
	kit.wall(Vector3(-6, UPPER, FRONT), Vector3(-6, UPPER, BACK), 3.0, 0.25, [[4.0, 1.4, 0.95, 2.25]], WHITE)
	kit.wall(Vector3(8, 0, FRONT), Vector3(8, 0, BACK), UPPER, 0.25, [[2.8, 1.6, 0.0, 2.3]], WHITE)
	# Upper door out to the iron stair.
	kit.wall(Vector3(8, UPPER, FRONT), Vector3(8, UPPER, BACK), 3.0, 0.25, [[3.0, 1.4, 0.95, 2.25], [6.4, 1.4, 0.0, 2.3]], WHITE)
	_painted(kit, Vector3.ZERO, Color(0, 0, 0, 0))
	kit.skin = []
	kit.surf = -1
	_upper_floor(kit)
	_roof(kit, -6.0, 8.0, 6.05, Color("77736a"), [])
	_office_things(kit)
	# The clock, the name, and the dark painted base.
	_clock(kit, Vector3(1.0, 5.3, FRONT - 0.2))
	kit.text(Transform3D(Basis(Vector3.UP, PI), Vector3(1.0, 2.68, FRONT - 0.21)), "YARD OFFICE", 0.34, Color("d6d0be"), 0.17)
	# Inside: a partition, inner stair, desks and charts.
	kit.surf = MapSurf.SMOOTH
	kit.wall(Vector3(0.8, 0, FRONT + 0.1), Vector3(0.8, 0, BACK), 2.85, 0.12, [[1.6, 1.5, 0.0, 2.2], [7.8, 1.5, 0.0, 2.2]], Color("8d9288"), &"wood")
	kit.surf = -1
	kit.surf = MapSurf.SMOOTH
	Props.stairs(kit, Vector3(-5.1, 0, 20.1), -90.0, 1.3, 12, 0.25, 0.3, DARK, &"wood")
	kit.surf = -1
	# A painted string board closes the side of the flight.
	kit.surf = MapSurf.SMOOTH
	kit.extrude(Transform3D(Basis.IDENTITY, Vector3(0, 0, 19.43)), PackedVector2Array([Vector2(-5.1, 0.0), Vector2(-1.5, 0.0), Vector2(-1.5, 3.0), Vector2(-5.1, 0.2)]),
			0.03, Color("4e5a4f"))
	kit.surf = -1
	# Each tread wears a pale nosing, rubbed bright by boots.
	for i in 12:
		kit.box(Vector3(-5.09 + 0.3 * i, 0.25 * (i + 1) + 0.006, 20.1), Vector3(0.07, 0.014, 1.32), Color("8a7a5e"), &"", 0.0, 0.0)
	Props.tube(kit, Vector3(-5.1, 1.0, 19.42), Vector3(-1.5, 4.0, 19.42), 0.03, STEEL, 8)
	for i in 4:
		var t := i / 3.0
		var rail := Vector3(-5.1, 1.0, 19.42).lerp(Vector3(-1.5, 4.0, 19.42), t)
		Props.tube(kit, rail - Vector3.UP * 1.0, rail, 0.022, STEEL, 6)
	DrydockFittings.desk(kit, Vector3(-3.0, 0, 12.0), 0.0)
	DrydockFittings.desk(kit, Vector3(4.6, 0, 17.6), 90.0)
	DrydockFittings.cabinet(kit, Vector3(7.5, 0, 19.8), -90.0)
	DrydockFittings.cabinet(kit, Vector3(7.5, 0, 18.9), -90.0)
	_shelves(kit.fine, Vector3(4.2, 0, 20.6), 0.0, 2.8)
	_chart(kit.fine, Transform3D(Basis(Vector3.UP, PI), Vector3(2.8, 1.7, BACK - 0.14)))
	DrydockFittings.desk(kit, Vector3(-3.4, UPPER, 13.4), 0.0)
	DrydockFittings.desk(kit, Vector3(2.6, UPPER, 12.2), 15.0)
	DrydockFittings.desk(kit, Vector3(4.8, UPPER, 18.8), 90.0)
	DrydockFittings.cabinet(kit, Vector3(-5.6, UPPER, 11.2), 90.0)
	kit.crate_stack(Vector3(1.4, UPPER, 16.4), Vector3(1.6, 1.0, 0.8), 0.0)
	_chart(kit.fine, Transform3D(Basis(Vector3.UP, PI), Vector3(2.0, UPPER + 1.7, BACK - 0.14)))
	for spot: Array in [[-3.0, 2.7, 13.0], [4.0, 2.7, 15.0], [-3.0, 2.7, 18.4], [-2.0, 5.7, 14.0], [4.0, 5.7, 17.0]]:
		kit.lamp(Vector3(spot[0], spot[1], spot[2]), Color("ffd2a0"), 6.0, 0.8)
	# The iron stair up the east side, in the wide alley.
	Props.stairs(kit, Vector3(8.85, 0, 20.4), 0.0, 1.2, 12, 0.25, 0.3, STEEL, &"metal")
	kit.box(Vector3(8.85, UPPER - 0.06, 16.0), Vector3(1.25, 0.12, 1.6), STEEL, &"metal", 0.0, 0.015, M)
	for z: float in [15.25, 16.75]:
		Props.tube(kit, Vector3(9.4, 0, z), Vector3(9.4, UPPER + 1.0, z), 0.04, STEEL, 8)
	Props.tube(kit, Vector3(9.45, UPPER + 1.0, 15.2), Vector3(9.45, UPPER + 1.0, 16.8), 0.03, Color("d9782d"), 8)
	Props.tube(kit, Vector3(9.45, 1.0, 20.4), Vector3(9.45, UPPER + 1.0, 16.8), 0.03, Color("d9782d"), 8)
	kit.fence_off(Vector3(9.47, UPPER + 0.7, 16.0), Vector3(0.06, 1.3, 1.6))
	map.climbs.append([Vector3(0.0, 0.05, 9.0), Vector3(0.0, 0.05, 11.0)])


## The first floor, with a hole where the inner stair comes up.
static func _upper_floor(kit: DrydockKit) -> void:
	for piece: Array in [[-5.9, 7.9, FRONT + 0.1, 19.4], [-1.5, 7.9, 19.4, BACK - 0.1], [-5.9, -5.1, 19.4, BACK - 0.1]]:
		kit.box(Vector3((piece[0] + piece[1]) * 0.5, UPPER - 0.08, (piece[2] + piece[3]) * 0.5),
				Vector3(piece[1] - piece[0], 0.16, piece[3] - piece[2]), Color("8c8f7e"), &"wood", 0.0, 0.0)
	for x: float in [-3.5, 0.8, 4.5]:
		kit.box(Vector3(x, UPPER - 0.24, 14.7), Vector3(0.16, 0.16, 9.2), DARK, &"", 0.0, 0.015)
	for y: float in [0.5, 0.98]:
		kit.box(Vector3(-3.3, UPPER + y, 19.35), Vector3(3.66, 0.06, 0.06), DARK, &"", 0.0, 0.0)
	for i in 5:
		kit.box(Vector3(-5.1 + i * 0.9, UPPER + 0.49, 19.35), Vector3(0.07, 1.0, 0.07), DARK, &"", 0.0, 0.0)
	# A pale boarded ceiling under the floor above.
	var was := kit.surf
	kit.surf = MapSurf.SMOOTH
	for piece: Array in [[-5.85, 7.85, FRONT + 0.15, 19.38], [-1.45, 7.85, 19.38, BACK - 0.15]]:
		kit.box(Vector3((piece[0] + piece[1]) * 0.5, UPPER - 0.17, (piece[2] + piece[3]) * 0.5),
				Vector3(piece[1] - piece[0], 0.02, piece[3] - piece[2]), Color("a6a49a"), &"", 0.0, 0.0)
	kit.surf = was
	kit.collide_people(Transform3D(Basis.IDENTITY, Vector3(-3.3, UPPER + 0.5, 19.35)), Vector3(3.6, 1.0, 0.05))


static func _clock(kit: DrydockKit, at: Vector3) -> void:
	var face := Basis(Vector3.RIGHT, PI * 0.5)
	kit.cylinder(Transform3D(face, at), 0.62, 0.07, Color("24282b"), &"", 24, M)
	kit.cylinder(Transform3D(face, at + Vector3(0, 0, -0.03)), 0.55, 0.04, WHITE, &"", 24)
	for i in 12:
		var a := TAU * i / 12.0
		kit.box_xf(Transform3D(Basis(Vector3(0, 0, 1), a), at + Vector3(sin(-a) * 0.45, cos(a) * 0.45, -0.065)),
				Vector3(0.035, 0.11, 0.01), Color("24282b"), &"", 0.0)
	# Twenty past six.
	kit.box_xf(Transform3D(Basis(Vector3(0, 0, 1), 2.1), at + Vector3(0.17, -0.1, -0.075)), Vector3(0.035, 0.4, 0.01), Color("24282b"), &"", 0.0)
	kit.box_xf(Transform3D(Basis(Vector3(0, 0, 1), PI + 0.17), at + Vector3(0.0, -0.13, -0.078)), Vector3(0.06, 0.28, 0.01), Color("24282b"), &"", 0.0)


static func _tool_store(map: Drydock, kit: DrydockKit) -> void:
	# x 10.5..21.
	_painted(kit, Vector3(15.75, 0, 15.5), Color("667079"))
	kit.skin = DrydockWalls.SHEETED
	kit.wall(Vector3(10.5, 0, FRONT), Vector3(21, 0, FRONT), 3.2, 0.25,
			[[2.4, 1.8, 0.0, 2.3], [5.4, 1.6, 1.0, 2.2], [8.2, 1.8, 0.0, 2.3]], BLOCK)
	kit.wall(Vector3(10.5, 0, BACK), Vector3(21, 0, BACK), 3.2, 0.25, [], BLOCK)
	kit.wall(Vector3(10.5, 0, FRONT), Vector3(10.5, 0, BACK), 3.2, 0.25, [[2.2, 1.6, 0.0, 2.3], [7.0, 1.2, 1.0, 2.1]], BLOCK)
	kit.wall(Vector3(21, 0, FRONT), Vector3(21, 0, BACK), 3.2, 0.25, [[6.0, 1.8, 0.0, 2.3]], BLOCK)
	_painted(kit, Vector3.ZERO, Color(0, 0, 0, 0))
	kit.skin = []
	_roof(kit, 10.5, 21.0, 3.25, Color("7a756b"), [[14.0, 15.0], [18.0, 13.0]])
	_store_things(kit)
	_shelves(kit.fine, Vector3(13.0, 0, 15.4), 0.0, 3.0)
	_shelves(kit.fine, Vector3(18.0, 0, 18.0), 90.0, 3.4)
	_shelves(kit.fine, Vector3(14.0, 0, 20.6), 0.0, 4.0)
	_bench(kit.fine, Vector3(17.0, 0, 12.6), 0.0)
	_bench(kit.fine, Vector3(11.3, 0, 19.0), 90.0)
	kit.crate_stack(Vector3(19.8, 0, 20.0), Vector3(1.4, 1.65, 1.2), 0.0)
	kit.crate_stack(Vector3(15.6, 0, 18.3), Vector3(1.0, 1.0, 1.0), 14.0, Color("4b5344"))
	for z: float in [11.0, 11.8]:
		kit.drum(Vector3(20.3, 0, z), STEEL)
	_tool_wall(kit.fine, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(10.63, 1.72, 19.1)))
	_vice(kit.fine, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(11.5, 0.9, 19.75)))
	# Chain hoist on its beam.
	kit.box(Vector3(15.7, 2.95, 13.6), Vector3(10.2, 0.18, 0.14), Color("c08a2a"), &"", 0.0, 0.01, M)
	Props.cable(kit, Vector3(14.6, 2.85, 13.6), Vector3(14.6, 1.5, 13.6), 0.0, 0.015)
	kit.box(Vector3(14.6, 2.7, 13.6), Vector3(0.24, 0.3, 0.2), Color("d9782d"), &"", 0.0, 0.05, M)
	Props.tube(kit, Vector3(14.6, 1.5, 13.6), Vector3(14.6, 1.32, 13.68), 0.025, Color("24282b"), 8)
	kit.text(Transform3D(Basis(Vector3.UP, PI), Vector3(15.7, 2.72, FRONT - 0.17)), "TOOL STORE  3", 0.36, Color("24282b"), 0.17)
	kit.sign_board(Transform3D(Basis(Vector3.UP, PI), Vector3(20.3, 1.6, FRONT - 0.19)), ["SIGN OUT", "EVERY TOOL"], 0.9, 0.65, Color("26455a"))
	kit.lamp(Vector3(13.0, 2.8, 12.6), Color("ffd4a4"), 6.5, 1.0, 3.22)
	kit.lamp(Vector3(18.0, 2.8, 17.0), Color("ffd4a4"), 6.5, 0.9, 3.22)
	kit.lamp(Vector3(13.0, 2.8, 18.5), Color("ffd09a"), 5.5, 0.9, 3.22)


static func _alleys(kit: DrydockKit) -> void:
	# Cover and clutter between the buildings, and posters of our own.
	kit.crate_stack(Vector3(-7.5, 0, 19.6), Vector3(0.8, 1.1, 1.6), 0.0)
	kit.drum(Vector3(-6.6, 0, 11.0), Color("3f6f8f"))
	Props.pipe(kit, [Vector3(-7.85, 0.0, 17.0), Vector3(-7.85, 3.0, 17.0), Vector3(-6.15, 3.0, 17.0)], 0.07, BLOCK)
	Props.junction(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-7.82, 1.4, 16.0)))
	for poster: Array in [[-7.86, 14.6, 1.0, "MIND THE CHAINS"], [10.36, 16.0, -1.0, "HARD HATS ON"], [20.86, 20.0, -1.0, "DRY DOCK SAFETY"]]:
		var turn := Basis(Vector3.UP, PI * 0.5 * poster[2])
		kit.sign_board(Transform3D(turn, Vector3(poster[0], 1.65, poster[1])), [poster[3], "TESSALY YARD"], 0.9, 0.6, Color("26455a"))


## A corrugated roof with glass lights in it, shut off to people from above.
static func _roof(kit: DrydockKit, x0: float, x1: float, y: float, color: Color, lights: Array) -> void:
	var wide := x1 - x0
	var cuts: Array[float] = [x0 - 0.2]
	for light: Array in lights:
		cuts.append_array([light[0] - 0.7, light[0] + 0.7])
	cuts.append(x1 + 0.2)
	for i in range(0, cuts.size(), 2):
		var a := cuts[i]
		var b := cuts[i + 1]
		kit.sheet_roof(Vector3((a + b) * 0.5, y, (FRONT + BACK) * 0.5), b - a, BACK - FRONT + 0.5, color)
	for light: Array in lights:
		# Sheeting either side of the hole in this strip.
		for span: Array in [[FRONT - 0.25, light[1] - 1.0], [light[1] + 1.0, BACK + 0.25]]:
			kit.sheet_roof(Vector3(light[0], y, (span[0] + span[1]) * 0.5), 1.4, span[1] - span[0], color)
		for k in 3:
			kit.box(Vector3(light[0] - 0.7 + k * 0.7, y + 0.03, light[1]), Vector3(0.05, 0.05, 2.0), STEEL, &"", 0.0, 0.0, M)
	for z: float in [12.0, 15.5, 19.0]:
		kit.box(Vector3((x0 + x1) * 0.5, y - 0.12, z), Vector3(wide, 0.14, 0.14), DARK, &"", 0.0, 0.015)
	kit.fence_off(Vector3((x0 + x1) * 0.5, y + 2.6, (FRONT + BACK) * 0.5), Vector3(wide + 0.3, 5.0, BACK - FRONT + 0.3))
	# The closure strip: no daylight between the head of a wall and the sheets above it.
	var was := kit.surf
	kit.surf = MapSurf.SMOOTH
	for z: float in [FRONT, BACK]:
		kit.box(Vector3((x0 + x1) * 0.5, y + 0.035, z), Vector3(wide + 0.25, 0.2, 0.27), Color("3f4448"), &"", 0.0, 0.0)
	for x: float in [x0, x1]:
		kit.box(Vector3(x, y + 0.035, (FRONT + BACK) * 0.5), Vector3(0.27, 0.2, BACK - FRONT - 0.25), Color("3f4448"), &"", 0.0, 0.0)
	kit.surf = was


## Open steel racking: each board and each thing on it stops its own bullets, so what can be seen
## through can be shot through.
static func _shelves(kit: DrydockKit, at: Vector3, yaw: float, length: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	var random := RandomNumberGenerator.new()
	random.seed = int(at.x * 13.0 + at.z * 7.0) + 900
	for y: float in [0.45, 1.1, 1.75]:
		kit.box_xf(xf.translated_local(Vector3(0, y, 0)), Vector3(length, 0.05, 0.6), STEEL, &"metal", 0.0, M)
		kit.box_xf(xf.translated_local(Vector3(0, y - 0.04, 0.29)), Vector3(length, 0.035, 0.025), Color("b36a2a"), &"", 0.0, M)
		var x := -length * 0.5 + 0.12
		while x < length * 0.5 - 0.35:
			var wide := _shelf_thing(kit, xf.translated_local(Vector3(x, y + 0.025, random.randf_range(-0.07, 0.07))), random)
			x += wide + random.randf_range(0.04, 0.2)
	for x: float in [-length * 0.5, 0.0, length * 0.5]:
		for z: float in [-0.29, 0.29]:
			kit.box_xf(xf.translated_local(Vector3(x, 1.0, z)), Vector3(0.045, 2.0, 0.045), STEEL, &"metal", 0.0, M)
		Props.tube(kit, xf * Vector3(x, 0.1, -0.29), xf * Vector3(x, 1.8, 0.29), 0.012, STEEL, 4)
	# Nobody climbs in among it.
	kit.collide_people(xf.translated_local(Vector3(0, 1.0, 0)), Vector3(length, 2.0, 0.62))
	kit.contact(at, Vector2(length, 0.62), deg_to_rad(yaw))


## One thing on a shelf, standing from x = 0 of xf: tins, a case, a coil or a jerrycan.
## Returns how much of the shelf it takes.
static func _shelf_thing(kit: DrydockKit, xf: Transform3D, random: RandomNumberGenerator) -> float:
	var tones := [Color("4b5344"), Color("8a7a5e"), Color("3f6f8f"), Color("8c8f7e"), Color("a39072")]
	var tone: Color = tones[random.randi() % tones.size()]
	match random.randi() % 5:
		0:
			var tall := random.randf_range(0.2, 0.3)
			for i in 3:
				var spot := xf.translated_local(Vector3(0.09 + i * 0.17, tall * 0.5, random.randf_range(-0.05, 0.05)))
				kit.cylinder(spot, 0.075, tall, [Color("a8432f"), Color("d8d6cc"), Color("26455a"), Color("c08a2a")][random.randi() % 4], &"metal", 10, M)
				kit.cylinder(spot.translated_local(Vector3(0, tall * 0.5 + 0.008, 0)), 0.078, 0.016, Color("8c8f7e"), &"", 10, M)
			return 0.52
		1:
			var size := Vector3(random.randf_range(0.4, 0.62), random.randf_range(0.16, 0.34), random.randf_range(0.3, 0.45))
			var box := xf.translated_local(Vector3(size.x * 0.5, size.y * 0.5, 0))
			kit.box_xf(box, size, tone, &"wood", 0.02)
			kit.box_xf(box.translated_local(Vector3(0, size.y * 0.3, 0)), size + Vector3(0.012, -size.y + 0.035, 0.012), tone.darkened(0.35), &"", 0.0)
			kit.box_xf(box.translated_local(Vector3(0, 0, size.z * 0.5 + 0.004)), Vector3(0.14, 0.07, 0.006), Color("cfccc0"), &"", 0.0)
			return size.x
		2:
			for i in 12:
				var a := TAU * i / 12.0
				var b := TAU * (i + 1) / 12.0
				for r: Array in [[0.19, 0.03], [0.17, 0.085]]:
					Props.tube(kit, xf * Vector3(0.21 + cos(a) * r[0], r[1], sin(a) * r[0]), xf * Vector3(0.21 + cos(b) * r[0], r[1], sin(b) * r[0]),
							0.028, Color("24282b") if tone.g > 0.35 else Color("a39072"), 5)
			return 0.44
		3:
			var can := xf.translated_local(Vector3(0.17, 0.19, 0))
			kit.box_xf(can, Vector3(0.33, 0.38, 0.14), Color("4b5344"), &"metal", 0.04, M)
			kit.box_xf(can.translated_local(Vector3(-0.04, 0.215, 0)), Vector3(0.18, 0.045, 0.045), Color("39402f"), &"", 0.0, M)
			kit.cylinder(can.translated_local(Vector3(0.11, 0.215, 0)), 0.03, 0.06, Color("24282b"), &"", 8, M)
			return 0.36
	for i in 3:
		kit.cylinder(Transform3D(xf.basis * Basis(Vector3.RIGHT, PI * 0.5), xf * Vector3(0.06 + i * 0.11, 0.05, 0)), 0.048, 0.46,
				Color("8c8f7e"), &"metal", 8, M)
	return 0.36


## Wall paint for the lower half of the walls built next, on the side towards "inside".
static func _painted(kit: DrydockKit, inside: Vector3, color: Color) -> void:
	kit.room = inside
	kit.dado = color


## The paint shed's spray bay: a sheeted booth frame, extractor duct, air hose, gun and tins.
static func _spray_bay(kit: DrydockKit) -> void:
	for x: float in [-19.7, -14.2]:
		for z: float in [17.0, 20.8]:
			Props.tube(kit, Vector3(x, 0, z), Vector3(x, 2.5, z), 0.035, STEEL, 6)
		Props.tube(kit, Vector3(x, 2.5, 17.0), Vector3(x, 2.5, 20.8), 0.03, STEEL, 6)
	for z: float in [17.0, 20.8]:
		Props.tube(kit, Vector3(-19.7, 2.5, z), Vector3(-14.2, 2.5, z), 0.03, STEEL, 6)
	Props.pipe(kit, [Vector3(-16.5, 3.2, 19.2), Vector3(-16.5, 2.75, 19.2), Vector3(-16.5, 2.75, 20.85)], 0.2, Color("8c8f7e"))
	# The extractor grille on the back wall.
	kit.box(Vector3(-16.9, 1.7, BACK - 0.16), Vector3(2.4, 1.0, 0.05), Color("2b3238"), &"", 0.0, 0.0, M)
	for i in 9:
		kit.box(Vector3(-16.9, 1.28 + i * 0.105, BACK - 0.2), Vector3(2.3, 0.025, 0.04), Color("93968e"), &"", 0.0, 0.0, M)
	# Overspray on the wall round it: a freckling, not a shape.
	var freckle := RandomNumberGenerator.new()
	freckle.seed = 61
	for i in 130:
		var cloud: Array = [[-18.6, 1.3, "8e4a3a"], [-15.5, 1.9, "43627a"], [-18.0, 2.3, "a8662f"]][i % 3]
		var off := Vector2(freckle.randfn(0.0, 0.26), freckle.randfn(0.0, 0.18))
		var size := freckle.randf_range(0.012, 0.06) * (1.0 - minf(off.length(), 0.6))
		kit.paint(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(float(cloud[0]) + off.x, float(cloud[1]) + off.y, BACK - 0.14 - i * 0.00002)),
				Vector2(size, size * freckle.randf_range(0.7, 2.2)), Color(cloud[2] as String))
	# Air line: a reel on the wall, the hose trailing over the floor to the gun.
	kit.cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-19.75, 1.5, 16.6)), 0.26, 0.16, Color("a8432f"), &"", 16, M)
	Props.cable(kit, Vector3(-19.7, 1.3, 16.6), Vector3(-18.9, 0.02, 15.8), 0.05, 0.018)
	var run := [Vector3(-18.9, 0.02, 15.8), Vector3(-17.9, 0.02, 15.4), Vector3(-17.1, 0.02, 16.3), Vector3(-17.6, 0.02, 17.6), Vector3(-16.6, 0.02, 18.4)]
	for i in run.size() - 1:
		Props.tube(kit, run[i], run[i + 1], 0.026, Color("9a6a2c"), 6)
	# Paint tins in a clutter, lids off.
	var random := RandomNumberGenerator.new()
	random.seed = 8
	var paints := [Color("a8432f"), Color("3f6f8f"), Color("d9782d"), Color("cfccc0"), Color("4b5344")]
	for spot: Vector2 in [Vector2(-19.3, 17.5), Vector2(-19.0, 17.8), Vector2(-19.35, 18.1), Vector2(-14.6, 20.3), Vector2(-14.9, 20.5),
			Vector2(-14.5, 19.9), Vector2(-9.0, 12.0), Vector2(-9.3, 12.3), Vector2(-12.6, 20.4)]:
		var tall := random.randf_range(0.2, 0.34)
		var paint: Color = paints[random.randi() % paints.size()]
		var at := Transform3D(Basis.IDENTITY, Vector3(spot.x, tall * 0.5, spot.y))
		kit.cylinder(at, 0.11, tall, Color("8c8f7e"), &"metal", 12, M)
		kit.cylinder(at, 0.113, tall * 0.5, paint, &"", 12, M)
		kit.cylinder(at.translated_local(Vector3(0, tall * 0.5 + 0.004, 0)), 0.095, 0.008, paint, &"", 12)
	kit.sign_board(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-19.84, 2.1, 19.0)), ["SPRAY BAY", "MASKS ON"], 1.0, 0.6, Color("26455a"))
	_conduit(kit, Vector3(-19.8, 2.75, 10.3), Vector3(-19.8, 2.75, 20.7), 0.0)
	_notices(kit, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-8.15, 1.65, 17.8)))


## The office: notices, pigeon holes, a key board and conduit.
static func _office_things(kit: DrydockKit) -> void:
	_notices(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-5.84, 1.65, 16.5)))
	_notices(kit, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(7.84, 1.65, 16.4)))
	_notices(kit, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(7.84, UPPER + 1.65, 14.6)))
	for y: float in [0.0, UPPER]:
		_conduit(kit, Vector3(-5.8, y + 2.55, 10.25), Vector3(-5.8, y + 2.55, 20.7), y)
		_conduit(kit, Vector3(-5.8, y + 2.55, 20.8), Vector3(7.8, y + 2.55, 20.8), y)


## The tool store: a pegboard of tools over the bench, more notices and conduit.
static func _store_things(kit: DrydockKit) -> void:
	_pegboard(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(10.66, 1.65, 19.0)))
	_pegboard(kit, Transform3D(Basis(Vector3.UP, PI), Vector3(17.6, 1.65, BACK - 0.16)))
	_notices(kit, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(20.85, 1.65, 13.0)))
	_conduit(kit, Vector3(10.7, 2.6, 10.3), Vector3(10.7, 2.6, 20.7), 0.0)
	_conduit(kit, Vector3(10.7, 2.6, 20.8), Vector3(20.8, 2.6, 20.8), 0.0)


## A cork board with papers pinned at all angles, facing the z axis of xf.
static func _notices(kit: DrydockKit, xf: Transform3D) -> void:
	kit.box_xf(xf, Vector3(1.3, 0.85, 0.02), DARK, &"", 0.0)
	kit.box_xf(xf.translated_local(Vector3(0, 0, 0.012)), Vector3(1.22, 0.77, 0.006), Color("8a7a5e"), &"", 0.0)
	var random := RandomNumberGenerator.new()
	random.seed = int(xf.origin.x * 5.0 + xf.origin.z * 3.0 + xf.origin.y) + 50
	for i in 8:
		var at := Vector3(-0.45 + (i % 4) * 0.3 + random.randf_range(-0.03, 0.03), 0.17 - (i / 4) * 0.34, 0.019 + i * 0.0007)
		var turn := Transform3D(Basis(Vector3(0, 0, 1), random.randf_range(-0.1, 0.1)), at)
		var size := Vector2(0.21, 0.297) * random.randf_range(0.82, 1.08)
		kit.sheet(xf * turn, size, random.randi() % 16)
		kit.box_xf(xf * turn.translated_local(Vector3(0, size.y * 0.45, 0.004)), Vector3(0.022, 0.022, 0.008), Color("a8432f"), &"", 0.0)


## Spanners, saws, hammers and coils hung in rows on a board.
static func _pegboard(kit: DrydockKit, xf: Transform3D) -> void:
	kit.box_xf(xf, Vector3(2.2, 1.1, 0.03), Color("a39072"), &"", 0.0)
	var steel := Color("8c8f7e")
	for i in 8:
		var long := 0.42 - i * 0.028
		var at := Vector3(-0.95 + i * 0.11, 0.42 - long * 0.5, 0.035)
		kit.box_xf(xf.translated_local(at), Vector3(0.035, long, 0.014), steel, &"", 0.0, M)
		for end: float in [-0.5, 0.5]:
			kit.cylinder(xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0, long * end, 0)), 0.038, 0.016, steel, &"", 8, M)
	for i in 3:
		var at := Vector3(0.1 + i * 0.22, 0.14, 0.04)
		kit.box_xf(xf.translated_local(at), Vector3(0.04, 0.36, 0.028), DARK, &"", 0.0)
		kit.box_xf(xf.translated_local(at + Vector3(0, 0.19, 0)), Vector3(0.15, 0.065, 0.045), Color("3a3d3e"), &"", 0.0, M)
	kit.box_xf(xf * Transform3D(Basis(Vector3(0, 0, 1), 0.5), Vector3(0.82, 0.14, 0.035)), Vector3(0.5, 0.13, 0.008), steel, &"", 0.0, M)
	kit.box_xf(xf * Transform3D(Basis(Vector3(0, 0, 1), 0.5), Vector3(0.56, 0.0, 0.04)), Vector3(0.14, 0.16, 0.035), Color("a8432f"), &"", 0.0)
	for coil: Array in [[-0.75, -0.3, "d9782d"], [-0.2, -0.32, "24282b"], [0.4, -0.3, "a39072"]]:
		for i in 10:
			var a := TAU * i / 10.0
			var b := TAU * (i + 1) / 10.0
			Props.tube(kit, xf * Vector3(coil[0] + cos(a) * 0.16, coil[1] + sin(a) * 0.14, 0.05),
					xf * Vector3(coil[0] + cos(b) * 0.16, coil[1] + sin(b) * 0.14, 0.05), 0.022, Color(coil[2] as String), 5)


## Two runs of conduit along a wall, with a box every few metres and a drop to a switch.
static func _conduit(kit: DrydockKit, from: Vector3, to: Vector3, floor_y: float) -> void:
	for off: float in [0.0, -0.07]:
		Props.tube(kit, from + Vector3.UP * off, to + Vector3.UP * off, 0.016, Color("93968e"), 6)
	var count := int(from.distance_to(to) / 3.4)
	for i in count:
		var at := from.lerp(to, (i + 0.5) / count)
		kit.box(at + Vector3.DOWN * 0.035, Vector3(0.16, 0.18, 0.1), Color("646c64"), &"", 0.0, 0.0, M)
		if i % 2 == 0:
			Props.tube(kit, at + Vector3.DOWN * 0.1, Vector3(at.x, floor_y + 1.4, at.z), 0.014, Color("93968e"), 5)
			kit.box(Vector3(at.x, floor_y + 1.33, at.z), Vector3(0.11, 0.15, 0.09), Color("646c64"), &"", 0.0, 0.0, M)


static func _bench(kit: DrydockKit, at: Vector3, yaw: float) -> void:
	var real := MapModels.size("table")
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	kit.model("table", Transform3D(turn * Basis.from_scale(Vector3(2.0 / real.x, 0.9 / real.y, 0.85 / real.z)), at))
	kit.collide_box(Transform3D(turn, at + Vector3.UP * 0.45), Vector3(2.0, 0.9, 0.85), &"wood")
	var tools := MapModels.size("toolbox")
	kit.model("toolbox", Transform3D(turn * Basis.from_scale(Vector3.ONE * (0.55 / tools.x)), at + turn * Vector3(0.5, 0.9, 0)))
	kit.contact(at, Vector2(2.0, 0.85), turn.get_euler().y)


## The wall the tools hang on, each over its own painted shadow, so a missing one is seen at once.
static func _tool_wall(kit: DrydockKit, xf: Transform3D) -> void:
	var was := kit.surf
	kit.surf = MapSurf.PLYWOOD
	kit.box_xf(xf.translated_local(Vector3(0, 0, 0.012)), Vector3(2.3, 1.05, 0.022), Color("8a7452"), &"", 0.0)
	kit.surf = MapSurf.SMOOTH
	var steel := Color("6f7376")
	var shade := Color("3b352a")
	var grip := Color("6b3326")
	# Spanners, small to large: a shank with an open jaw at each end.
	for i in 7:
		var x := -1.02 + i * 0.095
		var long := 0.2 + i * 0.035
		var at := xf.translated_local(Vector3(x, 0.4 - long * 0.5, 0.035))
		kit.box_xf(at.translated_local(Vector3(0, 0, -0.01)), Vector3(0.042 + i * 0.003, long + 0.07, 0.003), shade, &"", 0.0)
		kit.box_xf(at, Vector3(0.017 + i * 0.0015, long, 0.01), steel, &"", 0.0, M)
		for end: float in [-0.5, 0.5]:
			for jaw: float in [-1.0, 1.0]:
				var half := 0.012 + i * 0.0014
				kit.box_xf(at.translated_local(Vector3(jaw * half, end * (long + 0.02), 0)) * Transform3D(Basis(Vector3.BACK, jaw * end * 0.7), Vector3.ZERO),
						Vector3(0.012 + i * 0.001, 0.04 + i * 0.002, 0.012), steel, &"", 0.0, M)
		kit.box_xf(xf.translated_local(Vector3(x, 0.43, 0.034)), Vector3(0.012, 0.012, 0.022), Color("2b2e30"), &"", 0.0, M)
	# Two hammers and a mallet.
	for i in 3:
		var at := xf.translated_local(Vector3(-0.26 + i * 0.17, 0.14, 0.038))
		kit.box_xf(at.translated_local(Vector3(0, -0.02, -0.013)), Vector3(0.05, 0.38, 0.003), shade, &"", 0.0)
		Props.tube(kit, at * Vector3(0, -0.2, 0), at * Vector3(0, 0.15, 0), 0.015, Color("8a6b45"), 8)
		kit.box_xf(at.translated_local(Vector3(0, 0.17, 0)), Vector3(0.12 + i * 0.012, 0.045 + i * 0.008, 0.04), Color("43474a") if i < 2 else Color("6e5436"), &"", 0.008, M)
	# A hand saw: its blade tapering to the toe.
	var saw := xf.translated_local(Vector3(0.52, 0.22, 0.03)) * Transform3D(Basis(Vector3.BACK, -0.12), Vector3.ZERO)
	kit.extrude(saw, PackedVector2Array([Vector2(-0.26, -0.07), Vector2(-0.26, 0.07), Vector2(0.3, 0.02), Vector2(0.3, -0.035)]), 0.004, Color("8d9194"), &"", M)
	for bar: Array in [[-0.3, 0.0, 0.045, 0.16], [-0.36, 0.065, 0.11, 0.035], [-0.36, -0.065, 0.11, 0.035], [-0.405, 0.0, 0.035, 0.15]]:
		kit.box_xf(saw.translated_local(Vector3(bar[0], bar[1], 0.006)), Vector3(bar[2], bar[3], 0.022), grip, &"", 0.0)
	# Coils of hose and wire on pegs.
	for coil: Array in [[0.88, 0.2, 0.19, Color("1f2224")], [0.86, -0.27, 0.13, Color("7a3a2c")]]:
		var centre := Vector3(coil[0], coil[1], 0.05)
		for turn in 3:
			var radius: float = coil[2] - turn * 0.012
			for i in 12:
				var p := TAU * i / 12.0
				var q := TAU * (i + 1) / 12.0
				var off := Vector3(turn * 0.006, -turn * 0.008, turn * 0.012)
				Props.tube(kit, xf * (centre + off + Vector3(cos(p), sin(p), 0) * radius), xf * (centre + off + Vector3(cos(q), sin(q), 0) * radius), 0.011, coil[3], 5)
		kit.box_xf(xf.translated_local(centre + Vector3(0, coil[2], 0)), Vector3(0.03, 0.03, 0.08), Color("2b2e30"), &"", 0.0, M)
	# A row of files and screwdrivers in a rail.
	kit.box_xf(xf.translated_local(Vector3(-0.55, -0.22, 0.045)), Vector3(0.9, 0.04, 0.05), Color("5a4a38"), &"", 0.0)
	for i in 11:
		var x := -0.95 + i * 0.08
		var long := 0.12 + 0.07 * fposmod(sin(i * 5.1) * 37.1, 1.0)
		Props.tube(kit, xf * Vector3(x, -0.2, 0.072), xf * Vector3(x, -0.2 + 0.1, 0.072), 0.017, grip if i % 3 else Color("8f7428"), 8)
		Props.tube(kit, xf * Vector3(x, -0.24, 0.072), xf * Vector3(x, -0.24 - long, 0.072), 0.006, steel, 5)
	kit.surf = was


## A bench vice: two jaws on a slide, the screw and its bar.
static func _vice(kit: DrydockKit, xf: Transform3D) -> void:
	var was := kit.surf
	kit.surf = MapSurf.SMOOTH
	var body := Color("34495a")
	var bright := Color("82868a")
	kit.box_xf(xf.translated_local(Vector3(0, 0.02, 0)), Vector3(0.14, 0.04, 0.17), body, &"", 0.0, M)
	kit.box_xf(xf.translated_local(Vector3(0, 0.08, -0.03)), Vector3(0.09, 0.09, 0.07), body, &"", 0.01, M)
	for z: float in [0.0, 0.085]:
		kit.box_xf(xf.translated_local(Vector3(0, 0.145, z)), Vector3(0.15, 0.06, 0.035), body, &"", 0.008, M)
		kit.box_xf(xf.translated_local(Vector3(0, 0.178, z)), Vector3(0.15, 0.012, 0.03), bright, &"", 0.0, M)
	Props.tube(kit, xf * Vector3(0, 0.1, 0.0), xf * Vector3(0, 0.1, 0.2), 0.024, body, 10)
	Props.tube(kit, xf * Vector3(-0.11, 0.1, 0.19), xf * Vector3(0.11, 0.07, 0.19), 0.008, bright, 6)
	kit.surf = was


## A tide chart pinned up: paper, a coast line and soundings.
static func _chart(kit: DrydockKit, xf: Transform3D) -> void:
	kit.box_xf(xf, Vector3(1.8, 1.15, 0.02), Color("cfccc0"), &"", 0.0)
	var random := RandomNumberGenerator.new()
	random.seed = 12
	var last := Vector3(-0.85, -0.2, 0.014)
	for i in 14:
		var next := Vector3(-0.85 + (i + 1) * 0.121, last.y + random.randf_range(-0.14, 0.16), 0.014)
		Props.tube(kit, xf * last, xf * next, 0.006, Color("26455a"), 3)
		last = next
	for i in 14:
		kit.text(xf.translated_local(Vector3(random.randf_range(-0.75, 0.75), random.randf_range(-0.45, 0.4), 0.016)),
				str(random.randi_range(3, 40)), 0.055, Color("26333d"), 0.14)
