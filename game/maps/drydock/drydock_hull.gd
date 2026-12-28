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
## Weathered anti-fouling, grey primer and black topsides outside; grey-green paint within.
const RED := Color("7c4a3e")
const PLATE := Color("4a5258")
const PRIMER := Color("77726a")
const WHEELHOUSE := Color("75483e")
const LINING := Color("747a75")
const RIB := Color("555c59")
const RUSTY := Color("6e4c38")


static func build(map: Drydock, kit: DrydockKit) -> void:
	_keel(kit.fine)
	_floor(kit)
	# Doorways: [x, width, sill, head] in metres of height above the inner floor.
	# Painted steel throughout: rust is put where water sits, not sprinkled by the photograph.
	kit.surf = MapSurf.SMOOTH
	var north := [[-6.5, 1.8, 0.0, 2.3], [-1.6, 1.3, 1.1, 1.9], [3.5, 1.8, 0.0, 2.3], [7.2, 1.2, 1.1, 1.9]]
	var south := [[-7.0, 1.2, 1.1, 1.9], [-3.5, 1.8, 0.0, 2.3], [2.0, 1.3, 1.1, 1.9], [6.2, 1.8, 0.0, 2.3]]
	_side(kit, NORTH, -1.0, north)
	_side(kit, SOUTH, 1.0, south)
	DrydockShip.side(kit, NORTH, -1.0, north)
	DrydockShip.side(kit, SOUTH, 1.0, south)
	DrydockShip.scaffold(kit, 4.9, 6.9, NORTH, -1.0)
	DrydockShip.scaffold(kit, -6.4, -4.8, SOUTH, 1.0)
	DrydockShip.hung(kit)
	_bow(kit)
	_deck(kit)
	kit.surf = -1
	_inside(map, kit.fine)
	_engine(kit)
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
		for band: Array in DrydockShip.BANDS:
			var a := maxf(low, band[0])
			var b := minf(high, band[1])
			if b - a < 0.02:
				continue
			var tone: Color = band[2]
			# Here and there a whole plate is new: still in its primer.
			if fposmod(x * 7.3 + a * 3.1, 5.0) < 1.0 and a > -0.2:
				tone = DrydockShip.PRIMER
			kit.surf = MapSurf.SMOOTH
			var seed := fposmod(x * 3.7 + a * 1.9, 1.0)
			kit.box(Vector3(x + wide * 0.5, (a + b) * 0.5, z), Vector3(wide - 0.015, b - a - 0.012, 0.09), tone.darkened(seed * 0.1), &"metal", 0.0, 0.015, M)
			DrydockShip.skin(kit, x + 0.008, x + wide - 0.008, a, b, z, tone.darkened(seed * 0.1))
		x += wide
	_lining(kit, from, to, low, high, z)


## The inside face of a stretch of plating: grey-green paint, rust creeping up from the floor and
## along the welds, and the weld seams themselves.
static func _lining(kit: DrydockKit, from: float, to: float, low: float, high: float, z: float) -> void:
	var inner := z + (0.052 if z < -1.0 else -0.052)
	var long := to - from
	var middle := (from + to) * 0.5
	kit.surf = MapSurf.SMOOTH
	var foot := FLOOR + 0.28
	if low < foot:
		var top := minf(high, foot)
		kit.box(Vector3(middle, (low + top) * 0.5, inner), Vector3(long, top - low, 0.012), RUSTY.lerp(LINING, 0.25), &"", 0.0, 0.0)
	if high > foot:
		var bottom := maxf(low, foot)
		kit.box(Vector3(middle, (bottom + high) * 0.5, inner), Vector3(long, high - bottom, 0.012), LINING, &"", 0.0, 0.0)
	for y: float in [FLOOR + 1.0, FLOOR + 2.3]:
		if y > low + 0.03 and y < high - 0.03:
			kit.box(Vector3(middle, y, inner), Vector3(long, 0.022, 0.024), RIB.darkened(0.2), &"", 0.0, 0.0)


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
	kit.surf = MapSurf.SMOOTH
	for i in 10:
		var x := STERN + 0.15 + i * 2.1
		for z: float in [NORTH + 0.11, SOUTH - 0.11]:
			if not _in_door(x, z):
				var inward := 1.0 if z < -1.0 else -1.0
				kit.box(Vector3(x, (FLOOR + DECK) * 0.5, z), Vector3(0.05, DECK - FLOOR, 0.14), RIB, &"", 0.0, 0.0, M)
				kit.box(Vector3(x, (FLOOR + DECK) * 0.5, z + inward * 0.075), Vector3(0.13, DECK - FLOOR, 0.022), RIB.lightened(0.08), &"", 0.0, 0.0, M)
				# The bracket where the frame meets the deck beam.
				kit.extrude(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, DECK - 0.16, z + inward * 0.09)),
						PackedVector2Array([Vector2(0, 0), Vector2(0, -0.32), Vector2(-0.32 * inward, 0)]), 0.03, RIB, &"", M)
		kit.box(Vector3(x, DECK - 0.06, -1.0), Vector3(0.05, 0.12, 5.9), RIB, &"", 0.0, 0.0, M)
		kit.box(Vector3(x, DECK - 0.13, -1.0), Vector3(0.13, 0.022, 5.9), RIB.lightened(0.08), &"", 0.0, 0.0, M)
	Props.pipe(kit, [Vector3(STERN, DECK - 0.35, -3.6), Vector3(BOW, DECK - 0.35, -3.6)], 0.07, Color("93968e"))
	Props.pipe(kit, [Vector3(STERN, DECK - 0.5, 1.6), Vector3(BOW, DECK - 0.5, 1.6)], 0.05, Color("8a7048"))
	kit.crate_stack(Vector3(-7.9, FLOOR, -1.6), Vector3(1.1, 0.95, 1.4))
	kit.crate_stack(Vector3(5.0, FLOOR, 0.2), Vector3(1.4, 0.95, 1.0))
	kit.drum(Vector3(7.6, FLOOR, -2.6), Color("d9782d"))
	kit.drum(Vector3(8.0, FLOOR, -1.9), Color("4a5258"))
	for lamp_x: float in [-8.5, -0.8, 7.0]:
		kit.lamp(Vector3(lamp_x, DECK - 0.25, -2.2), Color("ffd4a0"), 6.0, 1.0)
		Props.cable(kit, Vector3(lamp_x, DECK - 0.15, -2.2), Vector3(lamp_x + 2.0, DECK - 0.1, -3.5), 0.15)
	map.lamps.append([Vector3(-5.5, FLOOR + 0.3, -1.0), Color("ffa050"), 3.0, 0.35])
	# A cable tray along the south side and the ladder up to the after hatch.
	kit.box(Vector3(-0.5, DECK - 0.28, SOUTH - 0.3), Vector3(18.0, 0.02, 0.26), Color("8c8f7e"), &"", 0.0, 0.0, M)
	for k in 3:
		Props.tube(kit, Vector3(-9.5, DECK - 0.25, SOUTH - 0.38 + k * 0.08), Vector3(8.5, DECK - 0.25, SOUTH - 0.38 + k * 0.08), 0.018, Color("24282b"), 5)
	for x: float in [-4.24, -4.66]:
		Props.tube(kit, Vector3(x, FLOOR, -2.55), Vector3(x, DECK + 0.9, -2.62), 0.025, Color("c08a2a"), 8)
	for i in 10:
		Props.tube(kit, Vector3(-4.66, FLOOR + 0.3 + i * 0.3, -2.56), Vector3(-4.24, FLOOR + 0.3 + i * 0.3, -2.56), 0.015, Color("8c8f7e"), 6)
	kit.surf = -1


static func _in_door(x: float, z: float) -> bool:
	var doors: Array = [-6.5, 3.5] if z < -1.0 else [-3.5, 6.2]
	return doors.any(func(d: float) -> bool: return absf(x - d) < 1.0)


## The red wheelhouse, funnel and masts: seen from everywhere in the yard.
static func _top(kit: DrydockKit) -> void:
	var top := DECK + 0.1
	kit.keep = true
	kit.surf = MapSurf.PAINT_CHIPPED
	kit.box(Vector3(-8.2, top + 1.1, -1.0), Vector3(2.8, 2.2, 3.8), WHEELHOUSE, &"metal", 0.0, 0.08)
	for face: Array in [[Vector3(-8.2, top + 1.1, -2.905), PI, 2.7], [Vector3(-8.2, top + 1.1, 0.905), 0.0, 2.7],
			[Vector3(-6.795, top + 1.1, -1.0), PI * 0.5, 3.7]]:
		DrydockShip.worn_face(kit, Transform3D(Basis(Vector3.UP, face[1]), face[0]), face[2], 2.15, WHEELHOUSE)
	kit.box(Vector3(-8.2, top + 2.3, -1.0), Vector3(3.2, 0.14, 4.2), Color("d8d6cc"), &"", 0.0, 0.03, M)
	for z: float in [-2.2, -1.0, 0.2]:
		kit.box(Vector3(-6.78, top + 1.5, z), Vector3(0.05, 0.6, 0.85), Color("26333d"), &"", 0.0, 0.0, M)
	for x: float in [-9.0, -7.6]:
		for z: float in [-2.92, 0.92]:
			kit.box(Vector3(x, top + 1.5, z), Vector3(0.9, 0.6, 0.05), Color("26333d"), &"", 0.0, 0.0, M)
	kit.cylinder(Transform3D(Basis(Vector3.FORWARD, -0.12), Vector3(-5.2, top + 1.6, -1.0)), 0.75, 3.2, WHEELHOUSE, &"", 16, MapMaterials.Kind.MATTE, 0.62)
	# Riveted bands round the funnel, the soot it has laid on itself, and the runs from its cap.
	var stack := Transform3D(Basis(Vector3.FORWARD, -0.12), Vector3(-5.2, top + 1.6, -1.0))
	for y: float in [-0.7, 0.35]:
		var r := lerpf(0.75, 0.62, (y + 1.6) / 3.2)
		kit.cylinder(stack.translated_local(Vector3(0, y, 0)), r + 0.012, 0.05, WHEELHOUSE.darkened(0.2), &"", 16, M, r + 0.011)
	for i in 22:
		var turn := stack * Transform3D(Basis(Vector3.UP, TAU * i / 22.0 + 0.1), Vector3.ZERO)
		var long := 0.25 + 0.9 * fposmod(sin(i * 12.9) * 437.5, 1.0)
		var y := 1.42 - long * 0.5
		var r := lerpf(0.75, 0.62, (y + 1.6) / 3.2)
		var lean := Transform3D(Basis(Vector3.RIGHT, -0.04), Vector3(0, y, r + 0.004))
		kit.box_xf(turn * lean, Vector3(0.025 + 0.05 * fposmod(i * 0.37, 1.0), long, 0.006), WHEELHOUSE.lerp(Color("1c1b1a"), 0.35 + 0.4 * fposmod(i * 0.61, 1.0)), &"", 0.0)
	kit.cylinder(Transform3D(Basis(Vector3.FORWARD, -0.12), Vector3(-5.0, top + 3.0, -1.0)), 0.66, 0.4, Color("24282b"), &"", 16, M)
	for mast: Array in [[7.0, 5.2], [-8.6, 6.0]]:
		Props.tube(kit, Vector3(mast[0], DECK, -1.0), Vector3(mast[0], DECK + mast[1], -1.0), 0.08, Color("d8d6cc"), 8)
		Props.tube(kit, Vector3(mast[0], DECK + mast[1] - 0.8, -2.0), Vector3(mast[0], DECK + mast[1] - 0.8, 0.0), 0.03, Color("d8d6cc"), 6)
		Props.cable(kit, Vector3(mast[0], DECK + mast[1], -1.0), Vector3(mast[0] - 0.3, DECK + 0.6, -4.0), 0.0, 0.008)
		Props.cable(kit, Vector3(mast[0], DECK + mast[1], -1.0), Vector3(mast[0] - 0.3, DECK + 0.6, 2.0), 0.0, 0.008)
	kit.surf = -1
	kit.keep = false


## The counter stern, the sternpost and its boss, the propeller, and the rudder hung on its stock
## with a heel under it.
static func _stern(kit: DrydockKit) -> void:
	_counter(kit)
	# Below the counter the hull closes in a flat transom with the bilge turned at its foot.
	kit.surf = MapSurf.SMOOTH
	kit.box(Vector3(STERN - 0.02, -0.36, -1.0), Vector3(0.09, 1.02, 5.96), RED, &"metal", 0.0, 0.0, M)
	kit.box(Vector3(STERN - 0.02, -1.08, -1.0), Vector3(0.09, 0.44, 4.9), RED.darkened(0.15), &"metal", 0.0, 0.0, M)
	# Sternpost down to the keel, and the boss the shaft comes out of.
	kit.box(Vector3(STERN - 0.14, -0.55, -1.0), Vector3(0.18, 1.6, 0.3), PLATE, &"metal", 0.0, 0.0, M)
	var lie := Basis(Vector3.FORWARD, PI * 0.5)
	kit.cylinder(Transform3D(lie, Vector3(-10.27, -0.45, -1.0)), 0.25, 0.2, PLATE, &"", 16, M, 0.19)
	Props.tube(kit, Vector3(-10.2, -0.45, -1.0), Vector3(-10.65, -0.45, -1.0), 0.09, Color("8c8f7e"))
	var bronze := Color("8f7a4e")
	var hub := Vector3(-10.62, -0.45, -1.0)
	kit.cylinder(Transform3D(lie, hub), 0.17, 0.3, bronze, &"", 16, M)
	kit.cylinder(Transform3D(lie, hub + Vector3(-0.22, 0, 0)), 0.17, 0.16, bronze, &"", 16, M, 0.03)
	for k in 4:
		_blade(kit, hub, TAU * k / 4.0 + 0.5, bronze)
	kit.surf = MapSurf.SMOOTH
	var rudder := PackedVector2Array([Vector2(-0.42, -0.95), Vector2(0.16, -0.95), Vector2(0.2, 0.2), Vector2(0.14, 0.95),
			Vector2(-0.2, 0.95), Vector2(-0.46, 0.55), Vector2(-0.52, -0.3)])
	kit.extrude(Transform3D(Basis.IDENTITY, Vector3(-11.1, -0.45, -1.0)), rudder, 0.11, RED, &"metal", M, 0.03)
	for y: float in [-0.95, -0.1, 0.3]:
		kit.box(Vector3(-11.3, y, -1.0), Vector3(0.62, 0.05, 0.135), RED.darkened(0.3), &"", 0.0, 0.0, M)
	# The stock up into the counter, and the heel that carries the rudder from the keel.
	Props.tube(kit, Vector3(-11.02, 0.45, -1.0), Vector3(-11.02, 1.15, -1.0), 0.075, Color("8c8f7e"), 10)
	kit.box(Vector3(-10.62, -1.46, -1.0), Vector3(1.2, 0.11, 0.16), PLATE, &"metal", 0.0, 0.0, M)
	Props.tube(kit, Vector3(-11.07, -1.45, -1.0), Vector3(-11.07, -1.34, -1.0), 0.06, Color("8c8f7e"), 10)
	kit.surf = -1
	kit.text(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-11.56, 1.45, -1.0)), "KITTIWAKE", 0.26, Color("d8d6cc"))
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(-10.75, -0.6, -1.0)), Vector3(0.9, 1.7, 0.6), &"metal")


## The curved plating that overhangs the propeller: half ellipses, reaching further aft the higher.
static func _counter(kit: DrydockKit) -> void:
	var levels := [[0.15, 0.02, RED], [0.55, 0.82, PRIMER], [1.15, 1.34, PLATE], [DECK + 0.1, 1.5, PLATE], [DECK + 0.5, 1.52, PLATE]]
	const STEPS := 14
	var rings: Array[PackedVector3Array] = []
	for level: Array in levels:
		var ring := PackedVector3Array()
		for i in STEPS + 1:
			var t := PI * i / STEPS
			ring.append(Vector3(STERN - level[1] * pow(sin(t), 0.6), level[0], -1.0 - 3.0 * cos(t)))
		rings.append(ring)
	kit._layer = MapSurf.SMOOTH
	for j in rings.size() - 1:
		for i in STEPS:
			var quad := PackedVector3Array([rings[j][i], rings[j][i + 1], rings[j + 1][i + 1], rings[j + 1][i]])
			var inside := Vector3(STERN + 1.0, (levels[j][0] + levels[j + 1][0]) * 0.5 + 0.4, -1.0)
			var tone: Color = levels[j][2]
			kit.polygon(quad.duplicate(), inside, tone.darkened(0.07 * float(i % 3)), M)
			# The inside of the bulwark, above the deck.
			if j >= 3:
				var out := (quad[0] + quad[2]) * 0.5
				kit.polygon(quad, out + (out - inside) , PLATE.lightened(0.08), M)
	kit.polygon(rings[3].duplicate(), Vector3(STERN - 0.6, DECK - 1.0, -1.0), PLATE, M)
	for i in STEPS:
		Props.tube(kit, rings[-1][i], rings[-1][i + 1], 0.07, Color("24282b"), 6)
		Props.tube(kit, rings[2][i], rings[2][i + 1], 0.045, Color("24282b"), 5)
	var solid := PackedVector3Array()
	for ring in rings:
		for i in range(0, STEPS + 1, 2):
			solid.append(ring[i])
	kit.collide_convex(solid, &"metal")


## One twisted blade: steep at the root, flat towards the tip, rounded at the end.
static func _blade(kit: DrydockKit, hub: Vector3, round_to: float, color: Color) -> void:
	var turn := Basis(Vector3.RIGHT, round_to)
	# Distance out, half the chord, how far it is pitched, how far it is swept.
	var sections := [[0.13, 0.1, 1.0, 0.0], [0.3, 0.2, 0.85, 0.01], [0.48, 0.24, 0.68, 0.04], [0.66, 0.21, 0.54, 0.08],
			[0.78, 0.13, 0.46, 0.12], [0.84, 0.03, 0.42, 0.15]]
	var lead := PackedVector3Array()
	var trail := PackedVector3Array()
	var middle := PackedVector3Array()
	for s: Array in sections:
		var chord := Vector3(sin(s[2]), 0.0, cos(s[2])) * float(s[1])
		var at := Vector3(0.0, s[0], s[3])
		lead.append(hub + turn * (at + chord))
		trail.append(hub + turn * (at - chord))
		middle.append(hub + turn * (at + Vector3(cos(s[2]), 0.0, -sin(s[2])) * 0.028 * (1.0 - float(s[0]))))
	kit._layer = MapSurf.SMOOTH
	for i in sections.size() - 1:
		for edge: Array in [[lead[i], lead[i + 1]], [trail[i], trail[i + 1]]]:
			var back := turn * Vector3(1, 0, 0)
			var face := PackedVector3Array([edge[0], edge[1], middle[i + 1], middle[i]])
			var centre := (face[0] + face[1] + face[2] + face[3]) * 0.25
			kit.polygon(face.duplicate(), centre - back, color, M)
			var flat := PackedVector3Array([lead[i], lead[i + 1], trail[i + 1], trail[i]])
			kit.polygon(flat, (flat[0] + flat[2]) * 0.5 + back, color.darkened(0.15), M)


## The engine: bedplate, crankcase with its doors, four cylinders with rocker covers, exhaust and
## water manifolds, the flywheel, and the walkway rail beside it. Tall enough to cut the long view.
static func _engine(kit: DrydockKit) -> void:
	var paint := Color("5f6b58")
	var dark := Color("34393b")
	var steel := Color("8c8f7e")
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(-0.8, FLOOR + 0.45, -1.0)), Vector3(2.4, 0.9, 1.7), &"metal")
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(-0.8, FLOOR + 1.3, -1.0)), Vector3(2.0, 0.8, 1.2), &"metal")
	kit.surf = MapSurf.SMOOTH
	kit.box(Vector3(-0.8, FLOOR + 0.09, -1.0), Vector3(2.5, 0.18, 1.6), dark, &"", 0.0, 0.0, M)
	kit.box(Vector3(-0.8, FLOOR + 0.52, -1.0), Vector3(2.3, 0.7, 1.25), paint.darkened(0.12), &"", 0.0, 0.14, M)
	kit.box(Vector3(-0.8, FLOOR + 1.22, -1.0), Vector3(2.1, 0.72, 0.82), paint, &"", 0.0, 0.08, M)
	for k in 4:
		var x := -1.55 + k * 0.5
		for side: float in [-1.0, 1.0]:
			# Crankcase doors with their nuts.
			kit.box(Vector3(x, FLOOR + 0.55, -1.0 + side * 0.63), Vector3(0.34, 0.36, 0.035), paint.lightened(0.06), &"", 0.0, 0.0, M)
			for nut: Array in [[-0.13, -0.14], [0.13, -0.14], [-0.13, 0.14], [0.13, 0.14]]:
				kit.box(Vector3(x + nut[0], FLOOR + 0.55 + nut[1], -1.0 + side * 0.655), Vector3(0.035, 0.035, 0.02), steel, &"", 0.0, 0.0, M)
		# Head, rocker cover and injector pipe.
		kit.box(Vector3(x, FLOOR + 1.68, -1.0), Vector3(0.42, 0.22, 0.66), paint.darkened(0.2), &"", 0.0, 0.0, M)
		kit.box(Vector3(x, FLOOR + 1.86, -1.0), Vector3(0.34, 0.16, 0.44), Color("8a4436"), &"", 0.0, 0.0, M)
		kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, FLOOR + 1.9, -1.0)), 0.085, 0.46, Color("8a4436"), &"", 12, M)
		for off: float in [-0.14, 0.14]:
			kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(x + off, FLOOR + 1.8, -0.74)), 0.022, 0.07, steel, &"", 6, M)
		Props.tube(kit, Vector3(x, FLOOR + 1.66, -0.66), Vector3(x, FLOOR + 1.46, -0.42), 0.06, Color("6e5444"), 8)
		Props.tube(kit, Vector3(x, FLOOR + 1.62, -1.32), Vector3(x, FLOOR + 1.3, -1.5), 0.035, steel, 6)
	Props.pipe(kit, [Vector3(-1.75, FLOOR + 1.45, -0.42), Vector3(0.25, FLOOR + 1.45, -0.42), Vector3(1.4, FLOOR + 1.45, -0.55), Vector3(1.4, DECK, -0.55)], 0.11, Color("6e5444"))
	Props.pipe(kit, [Vector3(-1.75, FLOOR + 1.3, -1.52), Vector3(0.3, FLOOR + 1.3, -1.52), Vector3(0.3, FLOOR, -1.52)], 0.06, Color("3f6f8f"))
	# The flywheel on the after end, and the gearbox forward.
	var lie := Basis(Vector3.FORWARD, PI * 0.5)
	kit.cylinder(Transform3D(lie, Vector3(-2.12, FLOOR + 0.66, -1.0)), 0.62, 0.14, dark, &"", 28, M)
	kit.cylinder(Transform3D(lie, Vector3(-2.2, FLOOR + 0.66, -1.0)), 0.48, 0.04, steel, &"", 28, M)
	kit.cylinder(Transform3D(lie, Vector3(-2.24, FLOOR + 0.66, -1.0)), 0.13, 0.1, dark, &"", 12, M)
	kit.box(Vector3(0.62, FLOOR + 0.6, -1.0), Vector3(0.55, 0.85, 1.0), paint.darkened(0.25), &"", 0.0, 0.1, M)
	# Walkway plate and hand rail along her south side.
	kit.box(Vector3(-0.8, FLOOR + 0.02, 0.05), Vector3(2.9, 0.03, 0.42), steel.darkened(0.25), &"", 0.0, 0.0, M)
	for i in 4:
		Props.tube(kit, Vector3(-2.0 + i * 0.8, FLOOR, -0.08), Vector3(-2.0 + i * 0.8, FLOOR + 0.98, -0.08), 0.018, Color("c08a2a"), 6)
	Props.tube(kit, Vector3(-2.0, FLOOR + 0.98, -0.08), Vector3(0.4, FLOOR + 0.98, -0.08), 0.022, Color("c08a2a"), 8)
	Props.valve(kit, Transform3D(Basis.IDENTITY, Vector3(0.62, FLOOR + 0.9, -0.46)), 0.14)
	kit.surf = -1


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
		kit.box(at + Vector3(0, 0.35, 0), Vector3(2.6, 0.07, 1.0), Color("575047"), &"wood", 0.0, 0.01)
		kit.box(at + Vector3(0.6, PIT + 0.45, 0), Vector3(1.0, 0.9, 0.7), Color("3f6f8f"), &"metal", 0.0, 0.05, M)
		kit.box(at + Vector3(-0.7, PIT + 0.3, 0), Vector3(0.45, 0.6, 0.4), Color("d9782d"), &"metal", 8.0, 0.08, M)
		Props.cable(kit, at + Vector3(-0.7, PIT + 0.65, 0), at + Vector3(0.9, 0.4, -0.45 * stage[2]), 0.5, 0.012)
