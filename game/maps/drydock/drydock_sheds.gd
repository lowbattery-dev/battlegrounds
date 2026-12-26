class_name DrydockSheds
extends Object
## The south route, indoors: the paint shed, the white office with its clock and upper floor, and
## the tool store, joined by doors and two alleys.

const Props := preload("res://maps/common/map_props.gd")
const M := MapMaterials.Kind.METAL
const G := MapMaterials.Kind.GLOW
const WHITE := Color("b4b2a8")
const BLOCK := Color("93968e")
const PLY := Color("a39072")
const DARK := Color("6f573d")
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
	kit.wall(Vector3(-20, 0, FRONT), Vector3(-8, 0, FRONT), 3.2, 0.25,
			[[2.6, 1.8, 0.0, 2.3], [6.0, 1.8, 1.0, 2.2], [9.4, 1.8, 0.0, 2.3]], BLOCK)
	kit.wall(Vector3(-20, 0, BACK), Vector3(-8, 0, BACK), 3.2, 0.25, [], BLOCK)
	kit.wall(Vector3(-20, 0, FRONT), Vector3(-20, 0, BACK), 3.2, 0.25, [[5.0, 1.8, 0.0, 2.3]], BLOCK)
	kit.wall(Vector3(-8, 0, FRONT), Vector3(-8, 0, BACK), 3.2, 0.25, [[3.0, 1.6, 0.0, 2.3], [8.0, 1.2, 1.0, 2.1]], BLOCK)
	_roof(kit, -20.0, -8.0, 3.25, Color("9a6a58"), [[-16.0, 13.5], [-12.0, 17.0]])
	# A spray screen across the middle, drums, shelves and splashes.
	kit.wall(Vector3(-14.0, 0, 13.4), Vector3(-14.0, 0, BACK), 2.4, 0.08, [[4.6, 1.5, 0.0, 2.2]], PLY, &"wood")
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
	kit.text(Transform3D(Basis(Vector3.UP, PI), Vector3(-14.0, 2.75, FRONT - 0.14)), "PAINT SHED  2", 0.36, Color("24282b"), 0.17)
	kit.sign_board(Transform3D(Basis(Vector3.UP, PI), Vector3(-19.0, 1.7, FRONT - 0.15)), ["NO NAKED", "FLAMES"], 0.8, 0.65)
	kit.lamp(Vector3(-17.0, 2.8, 16.0), Color("ffc47a"), 6.5, 0.9)
	kit.lamp(Vector3(-11.0, 2.8, 16.0), Color("cfe0ff"), 6.0, 0.7)


static func _office(map: Drydock, kit: DrydockKit) -> void:
	# x -6..8, two floors, white.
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
	_upper_floor(kit)
	_roof(kit, -6.0, 8.0, 6.05, Color("6d7f87"), [])
	# The clock, the name, and the dark painted base.
	_clock(kit, Vector3(1.0, 5.35, FRONT - 0.14))
	kit.text(Transform3D(Basis(Vector3.UP, PI), Vector3(1.0, 2.72, FRONT - 0.14)), "YARD OFFICE", 0.34, Color("26333d"), 0.17)
	kit.surf = MapSurf.SMOOTH
	for x: float in [-3.3, 5.3]:
		kit.box(Vector3(x, 0.45, FRONT), Vector3(5.4 if x < 0.0 else 5.4, 0.9, 0.27), Color("646c64"), &"", 0.0, 0.0)
	kit.surf = -1
	# Inside: a partition, inner stair, desks and charts.
	kit.wall(Vector3(0.8, 0, FRONT + 0.1), Vector3(0.8, 0, BACK), 2.85, 0.12, [[1.6, 1.5, 0.0, 2.2], [7.8, 1.5, 0.0, 2.2]], PLY, &"wood")
	Props.stairs(kit, Vector3(-5.1, 0, 20.1), -90.0, 1.3, 12, 0.25, 0.3, DARK, &"wood")
	Props.tube(kit, Vector3(-5.1, 1.0, 19.42), Vector3(-1.5, 4.0, 19.42), 0.03, STEEL, 8)
	_desk(kit.fine, Vector3(-3.0, 0, 12.0), 0.0)
	_desk(kit.fine, Vector3(4.6, 0, 17.6), 90.0)
	_cabinet(kit.fine, Vector3(7.5, 0, 19.8), -90.0)
	_cabinet(kit.fine, Vector3(7.5, 0, 18.9), -90.0)
	_shelves(kit.fine, Vector3(4.2, 0, 20.6), 0.0, 2.8)
	_chart(kit.fine, Transform3D(Basis(Vector3.UP, PI), Vector3(2.8, 1.7, BACK - 0.14)))
	_desk(kit.fine, Vector3(-3.4, UPPER, 13.4), 0.0)
	_desk(kit.fine, Vector3(2.6, UPPER, 12.2), 15.0)
	_desk(kit.fine, Vector3(4.8, UPPER, 18.8), 90.0)
	_cabinet(kit.fine, Vector3(-5.6, UPPER, 11.2), 90.0)
	kit.crate_stack(Vector3(1.4, UPPER, 16.4), Vector3(1.6, 1.0, 0.8), 0.0)
	_chart(kit.fine, Transform3D(Basis(Vector3.UP, PI), Vector3(2.0, UPPER + 1.7, BACK - 0.14)))
	for spot: Array in [[-3.0, 2.7, 13.0], [4.0, 2.7, 15.0], [-3.0, 2.7, 18.4], [-2.0, 5.7, 14.0], [4.0, 5.7, 17.0]]:
		kit.lamp(Vector3(spot[0], spot[1], spot[2]), Color("ffb868"), 6.0, 0.85)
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
	kit.box(Vector3(-3.3, UPPER + 0.95, 19.35), Vector3(3.6, 0.06, 0.06), DARK, &"", 0.0, 0.0)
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
	kit.wall(Vector3(10.5, 0, FRONT), Vector3(21, 0, FRONT), 3.2, 0.25,
			[[2.4, 1.8, 0.0, 2.3], [5.4, 1.6, 1.0, 2.2], [8.2, 1.8, 0.0, 2.3]], BLOCK)
	kit.wall(Vector3(10.5, 0, BACK), Vector3(21, 0, BACK), 3.2, 0.25, [], BLOCK)
	kit.wall(Vector3(10.5, 0, FRONT), Vector3(10.5, 0, BACK), 3.2, 0.25, [[2.2, 1.6, 0.0, 2.3], [7.0, 1.2, 1.0, 2.1]], BLOCK)
	kit.wall(Vector3(21, 0, FRONT), Vector3(21, 0, BACK), 3.2, 0.25, [[6.0, 1.8, 0.0, 2.3]], BLOCK)
	_roof(kit, 10.5, 21.0, 3.25, Color("6d7f87"), [[14.0, 15.0], [18.0, 13.0]])
	_shelves(kit.fine, Vector3(13.0, 0, 15.4), 0.0, 3.0)
	_shelves(kit.fine, Vector3(18.0, 0, 18.0), 90.0, 3.4)
	_shelves(kit.fine, Vector3(14.0, 0, 20.6), 0.0, 4.0)
	_bench(kit.fine, Vector3(17.0, 0, 12.6), 0.0)
	_bench(kit.fine, Vector3(11.3, 0, 19.0), 90.0)
	kit.crate_stack(Vector3(19.8, 0, 20.0), Vector3(1.4, 1.65, 1.2), 0.0)
	kit.crate_stack(Vector3(15.6, 0, 18.3), Vector3(1.0, 1.0, 1.0), 14.0, Color("4b5344"))
	for z: float in [11.0, 11.8]:
		kit.drum(Vector3(20.3, 0, z), STEEL)
	# Chain hoist on its beam.
	kit.box(Vector3(15.7, 2.95, 13.6), Vector3(10.2, 0.18, 0.14), Color("c08a2a"), &"", 0.0, 0.01, M)
	Props.cable(kit, Vector3(14.6, 2.85, 13.6), Vector3(14.6, 1.5, 13.6), 0.0, 0.015)
	kit.box(Vector3(14.6, 2.7, 13.6), Vector3(0.24, 0.3, 0.2), Color("d9782d"), &"", 0.0, 0.05, M)
	Props.tube(kit, Vector3(14.6, 1.5, 13.6), Vector3(14.6, 1.32, 13.68), 0.025, Color("24282b"), 8)
	kit.text(Transform3D(Basis(Vector3.UP, PI), Vector3(15.7, 2.75, FRONT - 0.14)), "TOOL STORE  3", 0.36, Color("24282b"), 0.17)
	kit.sign_board(Transform3D(Basis(Vector3.UP, PI), Vector3(20.3, 1.7, FRONT - 0.15)), ["SIGN OUT", "EVERY TOOL"], 0.9, 0.65, Color("26455a"))
	kit.lamp(Vector3(13.0, 2.8, 12.6), Color("ffc47a"), 6.0, 0.9)
	kit.lamp(Vector3(18.0, 2.8, 17.0), Color("ffc47a"), 6.0, 0.8)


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


static func _shelves(kit: DrydockKit, at: Vector3, yaw: float, length: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	for y: float in [0.45, 1.1, 1.75]:
		kit.box_xf(xf.translated_local(Vector3(0, y, 0)), Vector3(length, 0.05, 0.6), STEEL, &"", 0.0, M)
		for i in int(length / 0.62):
			if fposmod(i * 2.7 + y * 4.0, 3.0) < 2.2:
				var tall := 0.22 + fposmod(i * 0.37 + y, 0.2)
				kit.box_xf(xf.translated_local(Vector3(-length * 0.5 + 0.4 + i * 0.62, y + tall * 0.5 + 0.03, 0)),
						Vector3(0.46, tall, 0.45), [Color("4b5344"), Color("8a7a5e"), Color("3f6f8f")][(i + int(y * 3.0)) % 3], &"", 0.02)
	for x: float in [-length * 0.5, 0.0, length * 0.5]:
		kit.box_xf(xf.translated_local(Vector3(x, 1.0, 0)), Vector3(0.06, 2.0, 0.62), STEEL, &"", 0.0, M)
	kit.collide_box(xf.translated_local(Vector3(0, 1.0, 0)), Vector3(length, 2.0, 0.62), &"wood")
	kit.contact(at, Vector2(length, 0.62), deg_to_rad(yaw))


static func _bench(kit: DrydockKit, at: Vector3, yaw: float) -> void:
	var real := MapModels.size("table")
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	kit.model("table", Transform3D(turn * Basis.from_scale(Vector3(2.0 / real.x, 0.9 / real.y, 0.85 / real.z)), at))
	kit.collide_box(Transform3D(turn, at + Vector3.UP * 0.45), Vector3(2.0, 0.9, 0.85), &"wood")
	var tools := MapModels.size("toolbox")
	kit.model("toolbox", Transform3D(turn * Basis.from_scale(Vector3.ONE * (0.55 / tools.x)), at + turn * Vector3(0.5, 0.9, 0)))
	kit.contact(at, Vector2(2.0, 0.85), turn.get_euler().y)


static func _desk(kit: DrydockKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var xf := Transform3D(turn, at)
	kit.box_xf(xf.translated_local(Vector3(0, 0.76, 0)), Vector3(1.6, 0.06, 0.75), DARK, &"wood", 0.012)
	for x: float in [-0.55, 0.55]:
		kit.box_xf(xf.translated_local(Vector3(x, 0.37, 0)), Vector3(0.42, 0.72, 0.68), Color("646c64"), &"wood", 0.02)
	kit.box_xf(xf.translated_local(Vector3(0.1, 0.795, 0.02)), Vector3(0.6, 0.006, 0.45), Color("cfccc0"), &"", 0.0)
	kit.box_xf(xf.translated_local(Vector3(-0.45, 0.83, -0.1)), Vector3(0.28, 0.07, 0.2), Color("4b5344"), &"", 0.015)
	# A lamp nobody switched off.
	kit.cylinder(xf.translated_local(Vector3(0.6, 0.98, -0.2)), 0.012, 0.36, Color("24282b"), &"", 6, M)
	kit.cylinder(xf.translated_local(Vector3(0.55, 1.16, -0.18)), 0.1, 0.09, Color("3f6f8f"), &"", 12, M, 0.04)
	kit.box_xf(xf.translated_local(Vector3(0.55, 1.11, -0.18)), Vector3(0.09, 0.012, 0.09), Color("ffe2b0"), &"", 0.0, G)
	kit.lamps.append([xf * Vector3(0.5, 1.05, -0.1), Color("ffb050"), 2.4, 0.9])
	kit.contact(at, Vector2(1.6, 0.75), turn.get_euler().y)


static func _cabinet(kit: DrydockKit, at: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	kit.box_xf(xf.translated_local(Vector3(0, 0.7, 0)), Vector3(0.75, 1.4, 0.55), Color("646c64"), &"metal", 0.02, M)
	for y: float in [0.35, 0.8, 1.2]:
		kit.box_xf(xf.translated_local(Vector3(0, y, 0.285)), Vector3(0.18, 0.04, 0.02), Color("24282b"), &"", 0.0, M)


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
