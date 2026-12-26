class_name RangeArsenal
extends Object
## What lets all the guns be tried out: the bay to shoot through, the pit for
## explosives, the two long shots for the snipers and the armoury table.

const Props := preload("res://maps/common/map_props.gd")
const TEXT := Color("e9e4d2")
const DARK := Color("2b3238")
const YELLOW := Color("ffd23c")

## The penetration bay: each wall's middle x, and the z of walls, plates and shooter.
const BAY_X: Array[float] = [-13.9, -12.5, -11.1, -9.7]
const BAY_WALL_Z := -9.0
const BAY_PLATE_Z := -9.9
const BAY_STAND_Z := -2.0
const BAY_PLATE_Y := 1.15
const BAY_HEIGHT := 1.5
## Where the four targets of the blast pit stand, close together.
const PIT_SPOTS: Array[Vector2] = [Vector2(8.6, -30.1), Vector2(9.5, -30.8), Vector2(10.4, -30.1), Vector2(11.3, -30.8)]
## The long plates: distance written on the board, the middle of the plate and its width.
const LONG_SHOTS := [[150, Vector3(24.0, 8.0, -148.0), 1.0], [200, Vector3(-44.0, 11.0, -195.0), 1.3]]


static func build(map: Node3D, kit: MapKit) -> RangePlates:
	var plates := RangePlates.new()
	map.add_child(plates)
	# Signs and small things cast no shadow and go into one mesh, to stay cheap.
	var detail := MapKit.new()
	detail.casts_shadows = false
	map.add_child(detail)
	_bay(kit, detail, plates)
	_pit(kit, detail)
	_long_shots(detail, plates)
	_armoury(detail)
	# The course's wire and mat: too thin and flat for their shadows to be seen.
	RangeCourse.crawl_wire(detail)
	RangeCourse.dive_mat(detail)
	RangeDressing.build(map, kit, detail)
	plates.finish()
	var view := MeshInstance3D.new()
	view.mesh = detail.take_mesh()
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail.add_child(view)
	detail.finish()
	return plates


## Four walls of different strength with the same plate behind each.
static func _bay(kit: MapKit, detail: MapKit, plates: RangePlates) -> void:
	var names: Array[String] = ["PLYWOOD", "THIN STEEL", "BRICK", "CONCRETE"]
	var thick: Array[String] = ["3 CM", "2.5 CM", "10 CM", "25 CM"]
	for i in 4:
		var x := BAY_X[i]
		var front := BAY_WALL_Z
		match i:
			0:
				front += 0.015
				kit.box(Vector3(x, BAY_HEIGHT * 0.5, BAY_WALL_Z), Vector3(1.0, BAY_HEIGHT, 0.03), Color("b99a68"), &"wood", 0.0, 0.0)
				_frame(detail, x, Props.DARK_WOOD, &"wood")
			1:
				front += 0.0125
				kit.box(Vector3(x, BAY_HEIGHT * 0.5, BAY_WALL_Z), Vector3(1.0, BAY_HEIGHT, 0.025), Color("687a88"), &"metal", 0.0, 0.0, MapMaterials.Kind.METAL)
				_frame(detail, x, Props.STEEL, &"metal")
			2:
				front += 0.05
				kit.box(Vector3(x, BAY_HEIGHT * 0.5, BAY_WALL_Z), Vector3(1.0, BAY_HEIGHT, 0.1), Color("7f4636"), &"concrete", 0.0, 0.0)
				var mortar := Color("a8a292")
				for row in 9:
					var y := 0.15 * (row + 1)
					detail.paint(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, front + 0.002)), Vector2(1.0, 0.014), mortar)
					for k in 4:
						var bx := x - 0.375 + k * 0.25 + (0.125 if row % 2 == 1 else 0.0)
						if bx < x + 0.49:
							detail.paint(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(bx, y - 0.075, front + 0.002)), Vector2(0.014, 0.15), mortar)
			3:
				front += 0.125
				kit.box(Vector3(x, BAY_HEIGHT * 0.5, BAY_WALL_Z), Vector3(1.0, BAY_HEIGHT, 0.25), Props.CONCRETE, &"concrete", 0.0, 0.03)
		# Where to aim: the plate seen through the wall from the standing line.
		var share := (BAY_STAND_Z - front) / (BAY_STAND_Z - BAY_PLATE_Z)
		_cross(detail, Vector3(x, lerpf(1.62, BAY_PLATE_Y, share), front + 0.006))
		detail.box(Vector3(x, 0.46, front + 0.012), Vector3(0.94, 0.34, 0.012), DARK, &"", 0.0, 0.0)
		detail.text(Transform3D(Basis.IDENTITY, Vector3(x, 0.54, front + 0.022)), names[i], 0.095, YELLOW)
		detail.text(Transform3D(Basis.IDENTITY, Vector3(x, 0.38, front + 0.022)), thick[i], 0.095, TEXT)
		plates.add(Vector3(x, BAY_PLATE_Y, BAY_PLATE_Z), 0.4, 0.0, 0.8)
		# The plate's gallows, and the stalk its lamp stands on.
		for side: float in [-0.32, 0.32]:
			detail.box(Vector3(x + side, 0.76, BAY_PLATE_Z), Vector3(0.06, 1.52, 0.06), Props.STEEL, &"metal", 0.0, 0.0, MapMaterials.Kind.METAL)
		detail.box(Vector3(x, BAY_PLATE_Y + 0.31, BAY_PLATE_Z), Vector3(0.7, 0.05, 0.06), Props.STEEL, &"", 0.0, 0.0, MapMaterials.Kind.METAL)
		detail.box(Vector3(x, 1.67, BAY_PLATE_Z - 0.02), Vector3(0.03, 0.44, 0.03), Props.STEEL, &"", 0.0, 0.0, MapMaterials.Kind.METAL)
		kit.contact(Vector3(x, 0, BAY_WALL_Z), Vector2(1.0, 0.25), 0.0, 0.4, 0.3)
	# Where to stand, and the name over it all.
	var middle := (BAY_X[0] + BAY_X[3]) * 0.5
	detail.paint(Transform3D(Basis.IDENTITY, Vector3(middle, 0.021, BAY_STAND_Z)), Vector2(5.2, 0.12), Props.ORANGE)
	detail.text(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(middle, 0.022, BAY_STAND_Z + 0.55)), "SHOOT THROUGH", 0.4, TEXT)
	for x: float in [-14.7, -8.9]:
		detail.box(Vector3(x, 1.2, -10.4), Vector3(0.1, 2.4, 0.1), Props.DARK_WOOD, &"wood", 0.0, 0.02)
	detail.box(Vector3(middle, 2.3, -10.4), Vector3(3.2, 0.42, 0.06), DARK, &"wood", 0.0, 0.0)
	detail.text(Transform3D(Basis.IDENTITY, Vector3(middle, 2.3, -10.36)), "PENETRATION", 0.24, YELLOW)


## Posts at the edges that hold a thin sheet up.
static func _frame(kit: MapKit, x: float, color: Color, surface: StringName) -> void:
	for side: float in [-0.53, 0.53]:
		kit.box(Vector3(x + side, 0.78, BAY_WALL_Z), Vector3(0.07, 1.56, 0.09), color, surface, 0.0, 0.0)


static func _cross(kit: MapKit, at: Vector3) -> void:
	var front := Basis(Vector3.RIGHT, PI * 0.5)
	kit.paint(Transform3D(front, at), Vector2(0.26, 0.03), Props.ORANGE)
	kit.paint(Transform3D(front, at + Vector3(0, 0, 0.001)), Vector2(0.03, 0.26), Props.ORANGE)


## Earth banks on three sides and a low wall in front to lob over.
static func _pit(kit: MapKit, detail: MapKit) -> void:
	RangeLine.bank(kit, Vector3(6.6, 0, -34.0), Vector3(13.4, 0, -34.0), 1.9, 0.9, 0.4)
	for x: float in [7.0, 13.0]:
		RangeLine.bank(kit, Vector3(x, 0, -28.6), Vector3(x, 0, -33.2), 1.1, 0.55, 0.3)
	kit.box(Vector3(10.0, 0.4, -27.8), Vector3(3.8, 0.8, 0.25), Props.DARK_CONCRETE, &"concrete", 0.0, 0.03)
	Props.sandbags(detail, Vector3(8.2, 0.8, -27.8), Vector3(11.8, 0.8, -27.8), 1)
	kit.paint(Transform3D(Basis.IDENTITY, Vector3(10.0, 0.016, -30.5)), Vector2(4.8, 4.8), Props.DIRT.darkened(0.25))
	for x: float in [8.6, 11.4]:
		detail.box(Vector3(x, 1.3, -34.0), Vector3(0.1, 2.6, 0.1), Props.DARK_WOOD, &"", 0.0, 0.02)
	detail.box(Vector3(10.0, 2.55, -33.95), Vector3(3.2, 0.62, 0.07), DARK, &"wood", 0.0, 0.0)
	detail.text(Transform3D(Basis.IDENTITY, Vector3(10.0, 2.55, -33.9)), "BLAST PIT", 0.34, YELLOW)


## Plates on rocks in the sea, far past anywhere anyone can walk.
static func _long_shots(kit: MapKit, plates: RangePlates) -> void:
	for shot: Array in LONG_SHOTS:
		var at: Vector3 = shot[1]
		var size: float = shot[2]
		# Turned towards the firing line.
		var turn := atan2(-at.x, -at.z)
		var face := Basis(Vector3.UP, turn)
		var top := at.y - size * 0.5 - 0.35
		var foot := RangeScenery.SEA_LEVEL - 1.0
		kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(at.x, (top + foot) * 0.5, at.z)), 3.6, top - foot,
				RangeScenery.ROCK.lightened(0.08), &"concrete", 7, MapMaterials.Kind.MATTE, 2.4)
		for i in 5:
			var a := i * 1.4 + 0.3
			kit.rock(Vector3(at.x + cos(a) * 3.4, RangeScenery.SEA_LEVEL + 0.6, at.z + sin(a) * 3.4), Vector3(3.4, 2.8, 3.4), RangeScenery.ROCK)
		plates.add(at, size, turn)
		# A dark sheet behind, so the pale plate stands out against hill and sky.
		kit.box(at - face.z * 0.35, Vector3(size * 1.6, size * 1.6, 0.08), DARK, &"", rad_to_deg(turn), 0.0)
		var rail := at.y + size * RangePlates.HINGE
		for side: float in [-1.0, 1.0]:
			kit.box(at + face * Vector3(side * size * 0.75, 0, 0) + Vector3.UP * (rail - at.y + top - at.y) * 0.5,
					Vector3(0.14, rail - top, 0.14), Props.DARK_WOOD, &"wood", rad_to_deg(turn), 0.0)
		kit.box(Vector3(at.x, rail, at.z), Vector3(size * 1.7, 0.14, 0.14), Props.DARK_WOOD, &"", rad_to_deg(turn), 0.0)
		# The board stands above, big enough to read through a sight.
		var height := int(shot[0]) * 0.011
		var board := Vector3(at.x, rail + height * 0.5 + 0.7, at.z)
		kit.box(board, Vector3(height * 3.6, height * 1.3, 0.12), DARK, &"metal", rad_to_deg(turn), 0.0)
		kit.box(board + face * Vector3(0, -height * 0.58, 0.07), Vector3(height * 3.6, height * 0.09, 0.02), Props.ORANGE, &"", rad_to_deg(turn), 0.0)
		kit.text(Transform3D(face, board + face * Vector3(0, height * 0.02, 0.08)), "%dM" % shot[0], height * 0.85, YELLOW, 0.19)
		kit.box(Vector3(at.x, rail + 0.35, at.z), Vector3(0.14, 0.7, 0.14), Props.DARK_WOOD, &"", rad_to_deg(turn), 0.0)


## A table and a rack of gun shapes under the roof: there is more to try.
static func _armoury(kit: MapKit) -> void:
	const X := 3.9
	const Z := 3.5
	# A heavy scanned table. Its cupboards fill the space under the top.
	var real := MapModels.size("table")
	kit.model("table", Transform3D(Basis.from_scale(Vector3(2.0 / real.x, 0.895 / real.y, 0.72 / real.z)), Vector3(X, 0.0, Z)))
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(X, 0.86, Z)), Vector3(2.0, 0.07, 0.72), &"wood")
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(X, 0.42, Z)), Vector3(1.96, 0.82, 0.66), &"wood")
	kit.contact(Vector3(X, 0, Z), Vector2(2.0, 0.7), 0.0, 0.45, 0.3)
	# Two pistols, a box of rounds and a launcher tube lying on top.
	for spot: Array in [[-0.65, 18.0], [-0.3, -24.0]]:
		var turn := Basis(Vector3.UP, deg_to_rad(spot[1]))
		var at := Vector3(X + spot[0], 0.92, Z - 0.06)
		kit.box(at, Vector3(0.22, 0.04, 0.05), Props.GUN_BLACK, &"", spot[1], 0.0)
		kit.box(at + turn * Vector3(0.07, -0.002, 0.07), Vector3(0.05, 0.035, 0.11), Props.GUN_BLACK, &"", spot[1], 0.0)
	kit.box(Vector3(X + 0.05, 0.95, Z + 0.1), Vector3(0.18, 0.12, 0.14), Props.OLIVE, &"", 12.0, 0.0)
	kit.cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(X + 0.55, 0.96, Z)), 0.065, 0.8, Props.OLIVE, &"", 8)
	# The rack behind, with long guns lying across it one above another.
	for x: float in [-1.05, 0.0, 1.05]:
		kit.box(Vector3(X + x, 0.95, 4.14), Vector3(0.07, 1.9, 0.07), Props.DARK_WOOD, &"wood", 0.0, 0.0)
	for i in 6:
		_long_gun(kit, Vector3(X - 0.52 + (i % 2) * 1.04, 1.12 + (i / 2) * 0.3, 4.06), i)
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(X, 0.95, 4.12)), Vector3(2.1, 1.9, 0.12), &"wood")
	# Nobody climbs the rack towards the roof.
	kit.collide_people(Transform3D(Basis.IDENTITY, Vector3(X, 2.45, 4.1)), Vector3(2.2, 1.1, 0.3))
	var facing := Basis(Vector3.UP, PI)
	kit.box(Vector3(X, 2.2, 4.12), Vector3(2.1, 0.44, 0.05), DARK, &"", 0.0, 0.0)
	kit.text(Transform3D(facing, Vector3(X, 2.2, 4.09)), "ARMOURY  B", 0.19, YELLOW)
	# And a board on the front beam that is seen from the spot the range starts at.
	kit.box(Vector3(5.95, 2.68, -0.74), Vector3(1.18, 0.28, 0.05), DARK, &"", 0.0, 0.0)
	kit.text(Transform3D(Basis.IDENTITY, Vector3(5.95, 2.68, -0.71)), "ARMOURY B", 0.12, YELLOW)


## One gun lying level on the rack: a shaped stock, receiver, barrel, fore-end, grip,
## magazine and sights, each a little different.
static func _long_gun(kit: MapKit, at: Vector3, kind: int) -> void:
	var tone: Color = [Props.GUN_BLACK, Props.TAN, Props.STEEL, Props.OLIVE, Props.GUN_BLACK, Props.STEEL.darkened(0.3)][kind]
	var wood := Props.WOOD.darkened(0.15) if kind % 2 == 0 else tone
	var metal := MapMaterials.Kind.METAL
	var barrel := 0.2 + 0.05 * ((kind * 3) % 5)
	var here := Transform3D(Basis.IDENTITY, at)
	kit.extrude(here, PackedVector2Array([Vector2(-0.47, -0.085), Vector2(-0.45, 0.038), Vector2(-0.23, 0.035), Vector2(-0.23, -0.02)]), 0.04, wood)
	kit.box(at + Vector3(-0.08, 0.005, 0), Vector3(0.3, 0.075, 0.05), tone, &"", 0.0, 0.015, metal)
	kit.box(at + Vector3(0.14, 0.0, 0), Vector3(0.15, 0.055, 0.048), wood, &"", 0.0, 0.015)
	Props.tube(kit, at + Vector3(0.2, 0.015, 0), at + Vector3(0.22 + barrel, 0.015, 0), 0.011, Props.GUN_BLACK, 10)
	Props.tube(kit, at + Vector3(0.2 + barrel, 0.015, 0), at + Vector3(0.25 + barrel, 0.015, 0), 0.017, Props.GUN_BLACK, 10)
	kit.box(at + Vector3(0.19 + barrel, 0.045, 0), Vector3(0.012, 0.035, 0.01), Props.GUN_BLACK, &"", 0.0, 0.0, metal)
	var lean := 0.022 * (kind % 3)
	kit.extrude(here, PackedVector2Array([Vector2(-0.01, -0.03), Vector2(0.055, -0.03), Vector2(0.055 + lean, -0.15 - lean), Vector2(-0.01 + lean, -0.145 - lean)]), 0.028, Props.GUN_BLACK)
	kit.extrude(here, PackedVector2Array([Vector2(-0.19, -0.03), Vector2(-0.14, -0.03), Vector2(-0.175, -0.115), Vector2(-0.22, -0.11)]), 0.032, Props.GUN_BLACK)
	if kind == 3:
		Props.tube(kit, at + Vector3(-0.17, 0.085, 0), at + Vector3(0.08, 0.085, 0), 0.025, Props.GUN_BLACK, 12)
		for x: float in [-0.1, 0.02]:
			kit.box(at + Vector3(x, 0.05, 0), Vector3(0.025, 0.035, 0.02), Props.GUN_BLACK, &"", 0.0, 0.0, metal)
	else:
		kit.box(at + Vector3(-0.19, 0.055, 0), Vector3(0.03, 0.025, 0.035), Props.GUN_BLACK, &"", 0.0, 0.0, metal)
