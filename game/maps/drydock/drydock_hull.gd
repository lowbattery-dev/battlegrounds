class_name DrydockHull
extends Object
## The ship in the dock: a small coaster up on keel blocks, half its plates off, with doorways cut
## into her sides, ribs and an engine inside, a red wheelhouse, propeller, rudder and welding stages.
## West is the stern, east the bow.

const Props := preload("res://maps/common/map_props.gd")
const M := MapMaterials.Kind.METAL
const PIT := -1.6
const FLOOR := -1.2
const DECK := 1.75
const NORTH := -4.0
const SOUTH := 2.0
const STERN := -10.0
const BOW := 9.0
const RED := Color("a8432f")
const PLATE := Color("4a5258")
const PRIMER := Color("8a4f36")
const RIB := Color("6b3a2a")


static func build(map: Drydock, kit: DrydockKit) -> void:
	_keel(kit.fine)
	_floor(kit)
	# Doorways: [x, width, sill, head] in metres of height above the inner floor.
	_side(kit, NORTH, -1.0, [[-6.5, 1.8, 0.0, 2.3], [-1.6, 1.3, 1.1, 1.9], [3.5, 1.8, 0.0, 2.3], [7.2, 1.2, 1.1, 1.9]])
	_side(kit, SOUTH, 1.0, [[-7.0, 1.2, 1.1, 1.9], [-3.5, 1.8, 0.0, 2.3], [2.0, 1.3, 1.1, 1.9], [6.2, 1.8, 0.0, 2.3]])
	_bow(kit)
	_deck(kit)
	_inside(map, kit.fine)
	_top(kit)
	_stern(kit)
	_stages(kit)


static func _keel(kit: DrydockKit) -> void:
	for i in 10:
		var x := STERN + 0.9 + i * 2.0
		for z: float in [-3.2, -1.0, 1.2]:
			kit.box(Vector3(x, PIT + 0.08, z), Vector3(0.8, 0.16, 0.6), Color("5f666b"), &"concrete", 0.0, 0.02)
			kit.box(Vector3(x, PIT + 0.23, z), Vector3(0.62, 0.14, 0.5), Color("6f573d"), &"wood", 0.0, 0.02)


static func _floor(kit: DrydockKit) -> void:
	kit.box(Vector3((STERN + BOW) * 0.5, FLOOR - 0.05, -1.0), Vector3(BOW - STERN, 0.1, 5.3), PLATE, &"metal", 0.0, 0.01, M)
	for i in 9:
		kit.box(Vector3(STERN + 1.0 + i * 2.1, FLOOR + 0.006, -1.0), Vector3(0.06, 0.012, 5.2), Color("24282b"), &"", 0.0, 0.0, M)


## One side of the hull: upright plates with openings, red bilge turning in underneath.
static func _side(kit: DrydockKit, z: float, out: float, holes: Array) -> void:
	var cursor := STERN
	for hole: Array in holes:
		var start: float = hole[0] - hole[1] * 0.5
		var end: float = hole[0] + hole[1] * 0.5
		_plates(kit, cursor, start, FLOOR, DECK, z)
		_plates(kit, start, end, FLOOR, FLOOR + hole[2], z)
		_plates(kit, start, end, FLOOR + hole[3], DECK, z)
		_rim(kit, hole, z)
		if hole[2] == 0.0:
			# A cut plate laid down as a step.
			kit.box(Vector3(hole[0], -1.45, z + out * 0.1), Vector3(hole[1] - 0.1, 0.1, 0.6), PLATE, &"metal", 0.0, 0.01, M)
			kit.box(Vector3(hole[0], -1.27, z - out * 0.45), Vector3(hole[1] - 0.1, 0.1, 0.55), PLATE, &"metal", 0.0, 0.01, M)
		cursor = end
	_plates(kit, cursor, BOW, FLOOR, DECK, z)
	_bilge(kit, z, out, holes)


## Plating cut into strakes, patched in different paints as a half-finished repair is.
static func _plates(kit: DrydockKit, from: float, to: float, low: float, high: float, z: float) -> void:
	if to - from < 0.05 or high - low < 0.05:
		return
	var x := from
	while x < to - 0.01:
		var wide := minf(2.0, to - x)
		if to - x - wide < 0.4:
			wide = to - x
		for band: Array in [[FLOOR, -0.1, RED], [-0.1, 0.9, PRIMER], [0.9, DECK, PLATE]]:
			var a := maxf(low, band[0])
			var b := minf(high, band[1])
			if b - a < 0.02:
				continue
			var tone: Color = band[2]
			if fposmod(x * 7.3 + a * 3.1, 5.0) < 1.0 and a > -0.2:
				tone = Color("93968e")
			kit.box(Vector3(x + wide * 0.5, (a + b) * 0.5, z), Vector3(wide - 0.015, b - a - 0.012, 0.09), tone, &"metal", 0.0, 0.015, M)
		x += wide


static func _rim(kit: DrydockKit, hole: Array, z: float) -> void:
	var low: float = FLOOR + hole[2]
	var high: float = FLOOR + hole[3]
	for side: float in [-0.5, 0.5]:
		kit.box(Vector3(hole[0] + hole[1] * side, (low + high) * 0.5, z), Vector3(0.08, high - low + 0.08, 0.17), RIB, &"", 0.0, 0.0, M)
	kit.box(Vector3(hole[0], high, z), Vector3(hole[1], 0.08, 0.17), RIB, &"", 0.0, 0.0, M)
	if hole[2] > 0.0:
		kit.box(Vector3(hole[0], low, z), Vector3(hole[1], 0.08, 0.17), RIB, &"", 0.0, 0.0, M)


## The turn of the bilge: seen from the dock, never walked on.
static func _bilge(kit: DrydockKit, z: float, out: float, holes: Array) -> void:
	var x := STERN
	var cuts: Array = holes.filter(func(h: Array) -> bool: return h[2] == 0.0)
	cuts.append([BOW + 1.0, 2.0])
	for hole: Array in cuts:
		var end: float = minf(hole[0] - hole[1] * 0.5, BOW)
		if end > x:
			kit._layer = MapSurf.PAINT_CHIPPED
			var profile := [Vector2(z, -0.35), Vector2(z + out * 0.16, -0.75), Vector2(z - out * 0.05, -1.12), Vector2(z - out * 0.55, -1.32)]
			for i in profile.size() - 1:
				var a: Vector2 = profile[i]
				var b: Vector2 = profile[i + 1]
				kit.polygon(PackedVector3Array([Vector3(x, a.y, a.x), Vector3(end, a.y, a.x), Vector3(end, b.y, b.x), Vector3(x, b.y, b.x)]),
						Vector3((x + end) * 0.5, -0.3, z - out * 1.5), RED.darkened(0.08 * i), M)
		x = hole[0] + hole[1] * 0.5


static func _bow(kit: DrydockKit) -> void:
	var tip := Vector2(11.3, -1.0)
	for side: Vector2 in [Vector2(BOW, NORTH), Vector2(BOW, SOUTH)]:
		var run := tip - side
		var yaw := rad_to_deg(-run.angle())
		var mid := (tip + side) * 0.5
		for band: Array in [[PIT + 0.3, -0.1, RED], [-0.1, 0.9, PRIMER], [0.9, DECK + 0.5, PLATE]]:
			kit.box(Vector3(mid.x, (band[0] + band[1]) * 0.5, mid.y), Vector3(run.length() + 0.05, band[1] - band[0] - 0.012, 0.12),
					band[2], &"metal", yaw, 0.02, M)
		kit.box(Vector3(mid.x, DECK + 0.55, mid.y), Vector3(run.length() + 0.08, 0.1, 0.22), Color("24282b"), &"", yaw, 0.0, M)
	kit.box(Vector3(11.3, 0.3, -1.0), Vector3(0.18, 3.7, 0.18), Color("24282b"), &"", 0.0, 0.02, M)
	# Draught marks and her name.
	for i in 5:
		var mark := Vector3(9.75, -0.9 + i * 0.42, NORTH + 1.0)
		var turned := Basis(Vector3.UP, deg_to_rad(127.0))
		kit.text(Transform3D(turned, mark + turned.z * 0.09), str(8 + i * 2), 0.2, Color("d8d6cc"), 0.18)
	kit.text(Transform3D(Basis(Vector3.UP, PI), Vector3(7.4, 1.35, NORTH - 0.06)), "KITTIWAKE", 0.42, Color("d8d6cc"), 0.16)
	kit.text(Transform3D(Basis.IDENTITY, Vector3(-8.0, 0.35, SOUTH + 0.06)), "TESSALY REACH", 0.3, Color("d8d6cc"), 0.16)


## The deck overhead with two hatches open to the sky.
static func _deck(kit: DrydockKit) -> void:
	for piece: Array in [[STERN, -7.0, NORTH, SOUTH], [-4.0, 1.0, NORTH, SOUTH], [4.0, BOW, NORTH, SOUTH],
			[-7.0, -4.0, NORTH, -2.6], [-7.0, -4.0, 0.6, SOUTH], [1.0, 4.0, NORTH, -2.6], [1.0, 4.0, 0.6, SOUTH]]:
		kit.box(Vector3((piece[0] + piece[1]) * 0.5, DECK + 0.05, (piece[2] + piece[3]) * 0.5),
				Vector3(piece[1] - piece[0], 0.1, piece[3] - piece[2]), PLATE, &"metal", 0.0, 0.015, M)
	for x: float in [-5.5, 2.5]:
		for z: float in [-2.65, 0.65]:
			kit.box(Vector3(x, DECK + 0.2, z), Vector3(3.1, 0.22, 0.1), Color("d9782d"), &"", 0.0, 0.0, M)
		for end: float in [-1.55, 1.55]:
			kit.box(Vector3(x + end, DECK + 0.2, -1.0), Vector3(0.1, 0.22, 3.3), Color("d9782d"), &"", 0.0, 0.0, M)
	# Bulwark and rail round the deck.
	for z: float in [NORTH, SOUTH]:
		kit.box(Vector3((STERN + BOW) * 0.5, DECK + 0.3, z), Vector3(BOW - STERN, 0.4, 0.07), PLATE, &"metal", 0.0, 0.0, M)
		kit.box(Vector3((STERN + BOW) * 0.5, DECK + 0.95, z), Vector3(BOW - STERN, 0.05, 0.05), Color("d8d6cc"), &"", 0.0, 0.0, M)
		for i in 10:
			kit.box(Vector3(STERN + 0.5 + i * 2.0, DECK + 0.7, z), Vector3(0.045, 0.5, 0.045), Color("d8d6cc"), &"", 0.0, 0.0, M)
	# Nobody gets onto the deck.
	kit.fence_off(Vector3((STERN + BOW) * 0.5, DECK + 2.6, -1.0), Vector3(BOW - STERN + 2.4, 5.0, 6.2))


## Ribs, deck beams, the old engine and a few things the fitters left.
static func _inside(map: Drydock, kit: DrydockKit) -> void:
	for i in 10:
		var x := STERN + 0.15 + i * 2.1
		for z: float in [NORTH + 0.11, SOUTH - 0.11]:
			if not _in_door(x, z):
				kit.box(Vector3(x, (FLOOR + DECK) * 0.5, z), Vector3(0.09, DECK - FLOOR, 0.13), RIB, &"", 0.0, 0.0, M)
		kit.box(Vector3(x, DECK - 0.08, -1.0), Vector3(0.1, 0.16, 5.9), RIB, &"", 0.0, 0.0, M)
	# The engine: tall cover that cuts the long view down her length.
	kit.box(Vector3(-0.8, FLOOR + 0.45, -1.0), Vector3(2.4, 0.9, 1.7), Color("4b5344"), &"metal", 0.0, 0.08, M)
	kit.box(Vector3(-0.8, FLOOR + 1.3, -1.0), Vector3(2.0, 0.8, 1.2), Color("4b5344"), &"metal", 0.0, 0.1, M)
	for k in 4:
		var x := -1.55 + k * 0.5
		kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, FLOOR + 1.85, -1.0)), 0.2, 0.34, Color("4a5258"), &"", 12, M)
		Props.tube(kit, Vector3(x, FLOOR + 1.95, -0.8), Vector3(x, FLOOR + 1.45, -0.3), 0.05, Color("8a4f36"), 8)
	Props.pipe(kit, [Vector3(0.4, FLOOR + 1.2, -1.0), Vector3(1.4, FLOOR + 1.2, -1.0), Vector3(1.4, DECK, -1.0)], 0.12, Color("8a4f36"))
	Props.pipe(kit, [Vector3(STERN, DECK - 0.35, -3.6), Vector3(BOW, DECK - 0.35, -3.6)], 0.07, Color("93968e"))
	Props.pipe(kit, [Vector3(STERN, DECK - 0.5, 1.6), Vector3(BOW, DECK - 0.5, 1.6)], 0.05, Color("d9782d"))
	kit.crate_stack(Vector3(-7.9, FLOOR, -1.6), Vector3(1.1, 0.95, 1.4))
	kit.crate_stack(Vector3(5.0, FLOOR, 0.2), Vector3(1.4, 0.95, 1.0))
	kit.drum(Vector3(7.6, FLOOR, -2.6), Color("d9782d"))
	kit.drum(Vector3(8.0, FLOOR, -1.9), Color("4a5258"))
	for lamp_x: float in [-8.5, -0.8, 7.0]:
		kit.lamp(Vector3(lamp_x, DECK - 0.25, -2.2), Color("ffb868"), 6.5, 1.5)
		Props.cable(kit, Vector3(lamp_x, DECK - 0.15, -2.2), Vector3(lamp_x + 2.0, DECK - 0.1, -3.5), 0.15)
	map.lamps.append([Vector3(-5.5, FLOOR + 0.3, -1.0), Color("ffa050"), 3.0, 0.35])


static func _in_door(x: float, z: float) -> bool:
	var doors: Array = [-6.5, 3.5] if z < -1.0 else [-3.5, 6.2]
	return doors.any(func(d: float) -> bool: return absf(x - d) < 1.0)


## The red wheelhouse, funnel and masts: seen from everywhere in the yard.
static func _top(kit: DrydockKit) -> void:
	var top := DECK + 0.1
	kit.box(Vector3(-8.2, top + 1.1, -1.0), Vector3(2.8, 2.2, 3.8), RED, &"metal", 0.0, 0.08, M)
	kit.box(Vector3(-8.2, top + 2.3, -1.0), Vector3(3.2, 0.14, 4.2), Color("d8d6cc"), &"", 0.0, 0.03, M)
	for z: float in [-2.2, -1.0, 0.2]:
		kit.box(Vector3(-6.78, top + 1.5, z), Vector3(0.05, 0.6, 0.85), Color("26333d"), &"", 0.0, 0.0, M)
	for x: float in [-9.0, -7.6]:
		for z: float in [-2.92, 0.92]:
			kit.box(Vector3(x, top + 1.5, z), Vector3(0.9, 0.6, 0.05), Color("26333d"), &"", 0.0, 0.0, M)
	kit.cylinder(Transform3D(Basis(Vector3.FORWARD, -0.12), Vector3(-5.2, top + 1.6, -1.0)), 0.75, 3.2, RED, &"", 16, M, 0.62)
	kit.cylinder(Transform3D(Basis(Vector3.FORWARD, -0.12), Vector3(-5.0, top + 3.0, -1.0)), 0.66, 0.4, Color("24282b"), &"", 16, M)
	for mast: Array in [[7.0, 5.2], [-8.6, 6.0]]:
		Props.tube(kit, Vector3(mast[0], DECK, -1.0), Vector3(mast[0], DECK + mast[1], -1.0), 0.08, Color("d8d6cc"), 8)
		Props.tube(kit, Vector3(mast[0], DECK + mast[1] - 0.8, -2.0), Vector3(mast[0], DECK + mast[1] - 0.8, 0.0), 0.03, Color("d8d6cc"), 6)
		Props.cable(kit, Vector3(mast[0], DECK + mast[1], -1.0), Vector3(mast[0] - 0.3, DECK + 0.6, -4.0), 0.0, 0.008)
		Props.cable(kit, Vector3(mast[0], DECK + mast[1], -1.0), Vector3(mast[0] - 0.3, DECK + 0.6, 2.0), 0.0, 0.008)


## The propeller on its shaft and the rudder behind it.
static func _stern(kit: DrydockKit) -> void:
	var bronze := Color("8a7a5e")
	var hub := Vector3(-10.55, -0.45, -1.0)
	Props.tube(kit, Vector3(STERN, hub.y, -1.0), hub, 0.13, Color("4a5258"))
	kit.cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), hub), 0.19, 0.3, bronze, &"", 16, M, 0.08)
	var outline := PackedVector2Array([Vector2(0.05, 0.1), Vector2(0.27, 0.34), Vector2(0.3, 0.62), Vector2(0.12, 0.84),
			Vector2(-0.14, 0.78), Vector2(-0.2, 0.45), Vector2(-0.08, 0.12)])
	for k in 4:
		var turn := Basis(Vector3.RIGHT, TAU * k / 4.0 + 0.5)
		var face := turn * Basis(Vector3.UP, PI * 0.5 + 0.42)
		kit.extrude(Transform3D(face, hub), outline, 0.035, bronze, &"", M, 0.01)
	var rudder := PackedVector2Array([Vector2(-0.45, -0.95), Vector2(0.28, -0.95), Vector2(0.28, 1.0), Vector2(-0.3, 1.0), Vector2(-0.5, 0.3)])
	kit.extrude(Transform3D(Basis.IDENTITY, Vector3(-11.05, -0.45, -1.0)), rudder, 0.12, RED, &"metal", M, 0.03)
	Props.tube(kit, Vector3(-10.85, 0.5, -1.0), Vector3(-10.7, DECK, -1.0), 0.07, Color("4a5258"), 10)
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(-10.55, -0.6, -1.0)), Vector3(0.5, 1.6, 0.9), &"metal")


## Welding stages against her sides, with their gear.
static func _stages(kit: DrydockKit) -> void:
	for stage: Array in [[-0.9, NORTH - 0.75, -1.0], [1.4, SOUTH + 0.75, 1.0]]:
		var at := Vector3(stage[0], 0.0, stage[1])
		for x: float in [-1.2, 0.0, 1.2]:
			for z: float in [-0.45, 0.45]:
				Props.tube(kit, at + Vector3(x, PIT, z), at + Vector3(x, 1.5, z), 0.03, Color("93968e"), 6)
		for y: float in [-0.35, 1.0]:
			for z: float in [-0.45, 0.45]:
				Props.tube(kit, at + Vector3(-1.2, y, z), at + Vector3(1.2, y, z), 0.025, Color("93968e"), 6)
		Props.tube(kit, at + Vector3(-1.2, PIT, 0.45 * stage[2]), at + Vector3(1.2, -0.35, 0.45 * stage[2]), 0.02, Color("93968e"), 6)
		# Boards at head height and a tool chest under them: cover from the quay above.
		kit.box(at + Vector3(0, 0.35, 0), Vector3(2.6, 0.07, 1.0), Color("6f573d"), &"wood", 0.0, 0.01)
		kit.box(at + Vector3(0.6, PIT + 0.45, 0), Vector3(1.0, 0.9, 0.7), Color("3f6f8f"), &"metal", 0.0, 0.05, M)
		kit.box(at + Vector3(-0.7, PIT + 0.3, 0), Vector3(0.45, 0.6, 0.4), Color("d9782d"), &"metal", 8.0, 0.08, M)
		Props.cable(kit, at + Vector3(-0.7, PIT + 0.65, 0), at + Vector3(0.9, 0.4, -0.45 * stage[2]), 0.5, 0.012)
