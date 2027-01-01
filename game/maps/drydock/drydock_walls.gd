class_name DrydockWalls
extends Object
## Makes the block walls into buildings: plinths, piers, sills and lintels, cornices, gutters and
## downpipes, closed windows and doors, lamps over doors, air conditioners, cable runs and stains.
## All of it lies on the walls and is too thin to stop anyone, so the play is as it was.
## Each piece is placed by a frame on the outer face: x along the wall, y up, z out from it.

const Props := preload("res://maps/common/map_props.gd")
const M := MapMaterials.Kind.METAL
const GLOW := MapMaterials.Kind.GLOW
const FRONT := 10.0
const STONE := Color("8b8578")
const IRON := Color("33383a")
const ZINC := Color("70777a")
const TIMBER := Color("6a5742")
const WARM := Color("ffc47a")
const BRICKS := Color("765247")
## The skins: what each building shows the yard.
const PLASTERED := [DrydockSurf.PLASTER, Color("a89d84")]
const BRICKED := [DrydockSurf.BRICK, Color("7f645b")]
const SHEETED := [DrydockSurf.SHEET, Color("6f7471")]
## Faded paint and enamel: scanned things come out of the box too white for a working yard.
const FADED := Color(0.5, 0.52, 0.5)
const LAMP_METAL := Color(0.22, 0.24, 0.23)


static func build(map: Drydock, kit: DrydockKit) -> void:
	kit.keep = true
	_paint_shed(map, kit)
	_office(map, kit)
	_tool_store(map, kit)
	_yard_wall(kit)
	_hut(kit)
	kit.keep = false


## The frame on a face that looks "out", standing on the ground at x, z.
static func on(x: float, z: float, out: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), Vector3(x, 0, z))


static func _box(kit: DrydockKit, xf: Transform3D, at: Vector3, size: Vector3, color: Color, layer: int = -1,
		kind: MapMaterials.Kind = MapMaterials.Kind.MATTE) -> void:
	var was := kit.surf
	kit.surf = layer
	kit.box_xf(xf.translated_local(at), size, color, &"", 0.012, kind)
	kit.surf = was


static func _tube(kit: DrydockKit, xf: Transform3D, a: Vector3, b: Vector3, radius: float, color: Color) -> void:
	var was := kit.surf
	kit.surf = MapSurf.SMOOTH
	Props.tube(kit, xf * a, xf * b, radius, color, 8)
	kit.surf = was


## A scanned thing hung or stood on the face: its back to the wall.
static func _thing(kit: DrydockKit, xf: Transform3D, name: String, at: Vector3, scale: Vector3 = Vector3.ONE,
		tint: Color = Color.WHITE) -> void:
	var deep := MapModels.size(name).z * scale.z
	kit.model(name, xf * Transform3D(Basis.from_scale(scale), at + Vector3(0, 0, deep * 0.5)), tint)


## A run of weathering down the face: paint the colour of dirt, worn through in patches.
static func drip(kit: DrydockKit, xf: Transform3D, u: float, top: float, long: float, wide: float,
		color: Color = Color("4c463c")) -> void:
	var flat := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP)
	kit.paint(xf * Transform3D(flat, Vector3(u, top - long * 0.5, 0.003)), Vector2(wide, long), color)


static func _drips(kit: DrydockKit, xf: Transform3D, u: float, y: float, wide: float, count: int) -> void:
	for i in count:
		var chance := fposmod(sin(u * 12.9 + y * 7.3 + i * 4.7) * 43758.5, 1.0)
		drip(kit, xf, u + (chance - 0.5) * wide, y, 0.18 + chance * 0.55, 0.015 + 0.04 * fposmod(chance * 7.0, 1.0))


## The base course: what gets kicked, splashed and patched.
static func plinth(kit: DrydockKit, xf: Transform3D, from: float, to: float, high: float = 0.42,
		color: Color = Color("696660"), layer: int = MapSurf.CONCRETE_DIRTY) -> void:
	if to - from < 0.1:
		return
	_box(kit, xf, Vector3((from + to) * 0.5, high * 0.5, 0.025), Vector3(to - from, high, 0.05), color, layer)
	_box(kit, xf, Vector3((from + to) * 0.5, high + 0.02, 0.032), Vector3(to - from, 0.045, 0.064), color.lightened(0.12), MapSurf.CONCRETE)


static func pier(kit: DrydockKit, xf: Transform3D, u: float, high: float, color: Color, layer: int) -> void:
	_box(kit, xf, Vector3(u, high * 0.5, 0.04), Vector3(0.36, high, 0.08), color, layer)
	_box(kit, xf, Vector3(u, 0.27, 0.06), Vector3(0.44, 0.54, 0.12), Color("6e6a63"), MapSurf.CONCRETE_DIRTY)
	_box(kit, xf, Vector3(u, high - 0.05, 0.062), Vector3(0.46, 0.1, 0.125), STONE, MapSurf.CONCRETE)


## A moulded band: two courses, the upper standing further out.
static func band(kit: DrydockKit, xf: Transform3D, long: float, y: float, color: Color = STONE) -> void:
	_box(kit, xf, Vector3(0, y, 0.045), Vector3(long, 0.11, 0.09), color.darkened(0.1), MapSurf.CONCRETE)
	_box(kit, xf, Vector3(0, y + 0.085, 0.07), Vector3(long + 0.08, 0.06, 0.14), color, MapSurf.CONCRETE)


## The roof edge: fascia board, a zinc gutter on brackets.
static func eaves(kit: DrydockKit, xf: Transform3D, long: float, y: float) -> void:
	_box(kit, xf, Vector3(0, y + 0.02, 0.085), Vector3(long, 0.2, 0.035), Color("4a4238"), DrydockSurf.TIMBER)
	_tube(kit, xf, Vector3(-long * 0.5, y - 0.06, 0.175), Vector3(long * 0.5, y - 0.06, 0.175), 0.072, ZINC)
	_box(kit, xf, Vector3(0, y + 0.004, 0.175), Vector3(long, 0.012, 0.1), Color("24282a"), MapSurf.SMOOTH)
	var count := int(long / 0.95)
	for i in count:
		var u := -long * 0.5 + (i + 0.5) * long / count
		_box(kit, xf, Vector3(u, y - 0.075, 0.14), Vector3(0.035, 0.05, 0.19), IRON, MapSurf.STEEL, M)


static func downpipe(kit: DrydockKit, xf: Transform3D, u: float, top: float) -> void:
	var tone := Color("49504f")
	var run := [Vector3(u, top - 0.06, 0.175), Vector3(u, top - 0.2, 0.175), Vector3(u, top - 0.42, 0.085),
			Vector3(u, 0.28, 0.085), Vector3(u, 0.12, 0.2)]
	for i in run.size() - 1:
		_tube(kit, xf, run[i], run[i + 1], 0.048, tone)
	var y := 0.8
	while y < top - 0.45:
		_box(kit, xf, Vector3(u, y, 0.05), Vector3(0.15, 0.045, 0.1), IRON, MapSurf.STEEL, M)
		y += 0.95
	# Where it has leaked for years.
	drip(kit, xf, u + 0.09, 0.75, 0.75, 0.09, Color("5c4330"))


static func sill(kit: DrydockKit, xf: Transform3D, u: float, y: float, wide: float) -> void:
	_box(kit, xf, Vector3(u, y - 0.04, 0.065), Vector3(wide + 0.22, 0.09, 0.13), STONE, MapSurf.CONCRETE)
	_drips(kit, xf, u, y - 0.09, wide + 0.1, 5)


## Bricks on end over an opening.
static func arch(kit: DrydockKit, xf: Transform3D, u: float, y: float, wide: float) -> void:
	var count := int((wide + 0.24) / 0.08)
	var step := (wide + 0.24) / count
	for i in count:
		var shade := 0.14 * fposmod(sin(i * 9.1 + u * 3.3) * 31.7, 1.0)
		_box(kit, xf, Vector3(u - (wide + 0.24) * 0.5 + step * (i + 0.5), y + 0.16, 0.02), Vector3(step - 0.012, 0.23, 0.04),
				BRICKS.darkened(shade), MapSurf.CONCRETE)


static func lintel(kit: DrydockKit, xf: Transform3D, u: float, y: float, wide: float) -> void:
	_box(kit, xf, Vector3(u, y + 0.1, 0.035), Vector3(wide + 0.3, 0.14, 0.07), STONE.darkened(0.06), MapSurf.CONCRETE_DIRTY)


## A window nobody can see through: dirty glass in a frame, or boards nailed over it.
static func blind_window(kit: DrydockKit, xf: Transform3D, u: float, y: float, wide: float, high: float,
		boarded: bool, paint: Color) -> void:
	var middle := Vector3(u, y + high * 0.5, 0)
	_box(kit, xf, middle + Vector3(0, 0, 0.006), Vector3(wide, high, 0.012), Color("22262a"), MapSurf.SMOOTH)
	_box(kit, xf, middle + Vector3(0, 0, 0.016), Vector3(wide - 0.07, high - 0.07, 0.012), Color("39464e"), DrydockSurf.GLASS, M)
	for side: float in [-1.0, 1.0]:
		_box(kit, xf, middle + Vector3(side * (wide - 0.07) * 0.5, 0, 0.035), Vector3(0.07, high, 0.05), paint, MapSurf.PAINT_CHIPPED)
		_box(kit, xf, middle + Vector3(0, side * (high - 0.07) * 0.5, 0.035), Vector3(wide, 0.07, 0.05), paint, MapSurf.PAINT_CHIPPED)
	_box(kit, xf, middle + Vector3(0, 0, 0.033), Vector3(0.045, high - 0.1, 0.04), paint, MapSurf.PAINT_CHIPPED)
	_box(kit, xf, middle + Vector3(0, high * 0.17, 0.031), Vector3(wide - 0.1, 0.04, 0.035), paint, MapSurf.PAINT_CHIPPED)
	sill(kit, xf, u, y, wide)
	lintel(kit, xf, u, y + high, wide)
	if not boarded:
		return
	for i in 3:
		var tilt := [0.11, -0.07, 0.04][i] as float
		var at := xf * Transform3D(Basis(Vector3.BACK, tilt), Vector3(u, y + high * (0.22 + 0.29 * i), 0.074 + 0.004 * i))
		_box(kit, at, Vector3.ZERO, Vector3(wide + 0.16, 0.17, 0.025), TIMBER.darkened(0.08 * i), DrydockSurf.TIMBER)
		for side: float in [-1.0, 1.0]:
			_box(kit, at, Vector3(side * (wide * 0.5 + 0.03), 0, 0.015), Vector3(0.022, 0.022, 0.006), IRON, MapSurf.STEEL, M)


## A lamp on a bracket over a door, throwing its light down the wall and over the step.
static func door_lamp(map: Drydock, kit: DrydockKit, xf: Transform3D, u: float, y: float) -> void:
	_thing(kit, xf, "yd_door_lamp", Vector3(u, y, 0), Vector3.ONE * 0.75, LAMP_METAL)
	_box(kit, xf, Vector3(u, y + 0.04, 0.22), Vector3(0.11, 0.035, 0.11), Color("ffdcae"), -1, GLOW)
	map.lamps.append([xf * Vector3(u, y - 0.05, 0.5), WARM, 3.8, 0.45])


## A caged glass on a short pipe, for the alleys.
static func caged_lamp(map: Drydock, kit: DrydockKit, xf: Transform3D, u: float, y: float) -> void:
	_box(kit, xf, Vector3(u, y + 0.4, 0.015), Vector3(0.14, 0.14, 0.03), IRON, MapSurf.STEEL, M)
	_tube(kit, xf, Vector3(u, y + 0.4, 0), Vector3(u, y + 0.4, 0.2), 0.018, IRON)
	kit.model("yd_caged_lamp", xf * Transform3D(Basis.IDENTITY, Vector3(u, y, 0.2)), LAMP_METAL)
	_box(kit, xf, Vector3(u, y + 0.14, 0.2), Vector3(0.085, 0.1, 0.085), Color("ffd9a6"), -1, GLOW)
	map.lamps.append([xf * Vector3(u, y + 0.1, 0.55), WARM, 3.4, 0.55])


static func aircon(kit: DrydockKit, xf: Transform3D, u: float, y: float) -> void:
	_thing(kit, xf, "yd_aircon", Vector3(u, y, 0.02), Vector3.ONE, Color(0.7, 0.68, 0.62))
	for side: float in [-0.28, 0.28]:
		_box(kit, xf, Vector3(u + side, y - 0.02, 0.2), Vector3(0.04, 0.035, 0.4), IRON, MapSurf.STEEL, M)
		_tube(kit, xf, Vector3(u + side, y - 0.25, 0.01), Vector3(u + side, y - 0.03, 0.32), 0.012, IRON)
	_tube(kit, xf, Vector3(u + 0.3, y + 0.05, 0.1), Vector3(u + 0.42, y - 0.5, 0.03), 0.014, Color("1d1f20"))
	_tube(kit, xf, Vector3(u + 0.42, y - 0.5, 0.03), Vector3(u + 0.42, 0.3, 0.03), 0.014, Color("1d1f20"))
	_drips(kit, xf, u, y - 0.03, 0.7, 5)


## A fuse cabinet or a small switch box with its conduit running up to the cables.
static func wall_box(kit: DrydockKit, xf: Transform3D, u: float, y: float, big: bool, up_to: float) -> void:
	var name := "yd_fuse_cabinet" if big else "yd_power_box"
	_thing(kit, xf, name, Vector3(u, y, 0), Vector3(1, 1, 0.55) if big else Vector3(1, 1, 0.45), FADED)
	var top := y + MapModels.size(name).y
	for off: float in [-0.07, 0.07]:
		_tube(kit, xf, Vector3(u + off, top - 0.04, 0.035), Vector3(u + off, up_to, 0.035), 0.016, ZINC)
	_drips(kit, xf, u, y, 0.4, 3)


## Cables tacked along the wall, hanging slack between the clips.
static func cables(kit: DrydockKit, xf: Transform3D, from: float, to: float, y: float) -> void:
	var count := maxi(1, roundi((to - from) / 1.9))
	var step := (to - from) / count
	var was := kit.surf
	kit.surf = MapSurf.SMOOTH
	for i in count:
		var a := from + step * i
		var sag := 0.06 + 0.07 * fposmod(sin(a * 5.7) * 13.3, 1.0)
		Props.cable(kit, xf * Vector3(a, y, 0.045), xf * Vector3(a + step, y, 0.045), sag, 0.012)
		Props.cable(kit, xf * Vector3(a, y + 0.05, 0.03), xf * Vector3(a + step, y + 0.05, 0.03), sag * 0.4, 0.008)
	kit.surf = was
	for i in count + 1:
		_box(kit, xf, Vector3(from + step * i, y + 0.02, 0.025), Vector3(0.04, 0.11, 0.05), IRON, MapSurf.STEEL, M)


static func vent(kit: DrydockKit, xf: Transform3D, u: float, y: float, wide: float, high: float) -> void:
	_box(kit, xf, Vector3(u, y, 0.012), Vector3(wide, high, 0.024), Color("202427"), MapSurf.SMOOTH)
	var rows := int(high / 0.07)
	for i in rows:
		var at := xf * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(u, y - high * 0.5 + (i + 0.5) * high / rows, 0.035))
		_box(kit, at, Vector3.ZERO, Vector3(wide - 0.04, 0.045, 0.012), ZINC, MapSurf.PAINT_CHIPPED, M)
	_drips(kit, xf, u, y - high * 0.5, wide, 4)


## Where the plaster has come away and shows the brick it was laid on: ragged patches.
static func _broken(kit: DrydockKit, xf: Transform3D, spots: Array) -> void:
	for spot: Vector2 in spots:
		var random := RandomNumberGenerator.new()
		random.seed = int(absf(spot.x * 91.0 + spot.y * 17.0 + xf.origin.x * 5.0 + xf.origin.z)) + 3
		var ring: Array[Vector3] = []
		for i in 13:
			var a := TAU * i / 13.0
			var reach := random.randf_range(0.55, 1.25)
			ring.append(xf * Vector3(spot.x + cos(a) * 0.34 * reach, spot.y + sin(a) * 0.19 * reach, 0.0035))
		var middle := xf * Vector3(spot.x, spot.y, 0.0035)
		var was := kit.surf
		kit.surf = DrydockSurf.BRICK_OLD
		kit._layer = kit.surf
		kit._top = 100.0
		kit._foot = -100.0
		kit._mark = 0.0
		for i in ring.size():
			kit.polygon(PackedVector3Array([middle, ring[i], ring[(i + 1) % ring.size()]]), middle - xf.basis.z, Color("85705f"), MapMaterials.Kind.MATTE)
		kit._done()
		kit.surf = was


## A sliding steel door run back beside its doorway, on its rail.
static func _sliding_door(kit: DrydockKit, xf: Transform3D, u: float, wide: float, rail_to: float) -> void:
	var paint := Color("7a4436")
	_box(kit, xf, Vector3(u, 1.21, 0.085), Vector3(wide, 2.36, 0.045), paint, DrydockSurf.DOOR, M)
	for y: float in [0.1, 1.2, 2.32]:
		_box(kit, xf, Vector3(u, y, 0.115), Vector3(wide, 0.11, 0.02), paint.darkened(0.25), DrydockSurf.DOOR, M)
	for side: float in [-1.0, 1.0]:
		_box(kit, xf, Vector3(u + side * (wide * 0.5 - 0.05), 1.21, 0.117), Vector3(0.1, 2.36, 0.02), paint.darkened(0.25), DrydockSurf.DOOR, M)
		_box(kit, xf, Vector3(u + side * wide * 0.3, 2.45, 0.1), Vector3(0.06, 0.16, 0.05), IRON, MapSurf.STEEL, M)
	var slope := atan2(1.0, wide - 0.2)
	var brace := xf * Transform3D(Basis(Vector3.BACK, slope), Vector3(u, 0.66, 0.113))
	_box(kit, brace, Vector3.ZERO, Vector3(sqrt((wide - 0.2) * (wide - 0.2) + 1.0), 0.09, 0.014), paint.darkened(0.2), DrydockSurf.DOOR, M)
	_tube(kit, xf, Vector3(u + signf(rail_to - u) * -(wide * 0.5 - 0.17), 0.9, 0.15), Vector3(u + signf(rail_to - u) * -(wide * 0.5 - 0.17), 1.3, 0.15), 0.016, IRON)
	_box(kit, xf, Vector3((u + rail_to) * 0.5, 2.53, 0.1), Vector3(absf(rail_to - u) + wide, 0.07, 0.07), IRON, MapSurf.RUST, M)
	_drips(kit, xf, u, 2.5, wide, 4)


## Plastered, ochre washed pale, with big red doors.
static func _paint_shed(map: Drydock, kit: DrydockKit) -> void:
	var tone: Color = PLASTERED[1]
	var front := on(-14.0, FRONT - 0.147, Vector3.FORWARD)
	# Along this face u runs west: u = -14 - x.
	for x: float in [-19.82, -15.7, -12.3, -8.18]:
		pier(kit, front, -14.0 - x, 3.02, tone.darkened(0.08), DrydockSurf.PLASTER)
	for span: Array in [[-19.6, -18.3], [-16.5, -15.9], [-15.5, -12.5], [-12.1, -11.5], [-9.7, -8.4]]:
		plinth(kit, front, -14.0 - span[1], -14.0 - span[0])
	sill(kit, front, 0.0, 1.0, 1.8)
	lintel(kit, front, 0.0, 2.24, 1.8)
	_sliding_door(kit, front, 5.08, 1.45, 3.4)
	_sliding_door(kit, front, -5.08, 1.45, -3.4)
	for u: float in [3.4, -3.4]:
		door_lamp(map, kit, front, u, 2.62)
	band(kit, front, 12.0, 2.96)
	eaves(kit, front, 12.4, 3.26)
	_drips(kit, front, 2.0, 2.95, 2.0, 5)
	_drips(kit, front, -2.2, 2.95, 2.0, 5)
	_broken(kit, front, [Vector2(-5.2, 0.72), Vector2(-2.1, 0.62), Vector2(1.9, 2.5), Vector2(4.1, 0.66)])
	kit.sign_board(front.translated_local(Vector3(-1.7, 1.7, 0.02)), ["SPRAY WORK", "MASKS ON"], 0.55, 0.45, Color("26455a"))
	wall_box(kit, front, 1.55, 1.15, false, 2.8)
	cables(kit, front, -5.6, -2.3, 2.82)
	cables(kit, front, 2.3, 5.6, 2.82)

	# The gable side the west team starts beside.
	var west := on(-20.147, 15.5, Vector3.LEFT)
	# u = z - 15.5.
	for z: float in [10.05, 17.7, 20.82]:
		pier(kit, west, z - 15.5, 3.02, tone.darkened(0.08), DrydockSurf.PLASTER)
	for span: Array in [[10.25, 14.1], [15.9, 17.5], [17.9, 20.6]]:
		plinth(kit, west, span[0] - 15.5, span[1] - 15.5, 0.55)
	_broken(kit, west, [Vector2(-4.9, 0.8), Vector2(0.9, 2.55), Vector2(2.3, 0.75), Vector2(4.6, 0.9)])
	_thing(kit, west, "yd_window_wide", Vector3(-3.3, 0.92, 0), Vector3(0.82, 0.8, 0.5), FADED)
	sill(kit, west, -3.3, 0.94, 1.6)
	lintel(kit, west, -3.3, 2.42, 1.6)
	sill(kit, west, -0.5, 0.0, 1.6)
	lintel(kit, west, -0.5, 2.32, 1.8)
	door_lamp(map, kit, west, -0.5, 2.55)
	wall_box(kit, west, 1.3, 0.75, true, 2.82)
	aircon(kit, west, 3.6, 1.9)
	vent(kit, west, -5.0, 2.45, 0.6, 0.35)
	kit.text(Transform3D(west.basis, west * Vector3(3.9, 1.05, 0.006)), "PAINT SHOP", 0.3, Color("2d333a"))
	kit.sign_board(west.translated_local(Vector3(-1.95, 1.55, 0.03)), ["NO NAKED", "FLAMES"], 0.6, 0.5)
	band(kit, west, 11.1, 2.96)
	eaves(kit, west, 11.3, 3.26)
	downpipe(kit, west, -5.15, 3.26)
	downpipe(kit, west, 5.0, 3.26)
	cables(kit, west, -5.0, 5.0, 2.78)

	var alley := on(-7.853, 15.5, Vector3.RIGHT)
	# u = 15.5 - z.
	for z: float in [10.05, 20.82]:
		pier(kit, alley, 15.5 - z, 3.02, tone.darkened(0.08), DrydockSurf.PLASTER)
	plinth(kit, alley, 15.5 - 20.6, 15.5 - 13.8)
	plinth(kit, alley, 15.5 - 12.2, 15.5 - 10.3)
	sill(kit, alley, -2.5, 1.0, 1.2)
	lintel(kit, alley, -2.5, 2.14, 1.2)
	lintel(kit, alley, 2.5, 2.32, 1.6)
	caged_lamp(map, kit, alley, 1.2, 2.2)
	aircon(kit, alley, -4.5, 1.8)
	band(kit, alley, 11.1, 2.96)
	eaves(kit, alley, 11.3, 3.26)
	downpipe(kit, alley, 5.0, 3.26)
	cables(kit, alley, -5.0, 1.4, 2.72)


## The office of 1930: red brick, stone at the corners, arches over every window.
static func _office(map: Drydock, kit: DrydockKit) -> void:
	var front := on(1.0, FRONT - 0.147, Vector3.FORWARD)
	# u = 1 - x.
	for x: float in [-3.4, 5.6]:
		sill(kit, front, 1.0 - x, 1.0, 1.4)
		arch(kit, front, 1.0 - x, 2.21, 1.4)
	for x: float in [-3.4, -0.6, 3.6, 6.4]:
		sill(kit, front, 1.0 - x, 3.95, 1.4)
		arch(kit, front, 1.0 - x, 5.26, 1.4)
	arch(kit, front, 0.0, 2.41, 1.9)
	for span: Array in [[-6.0, 0.05], [1.95, 8.0]]:
		plinth(kit, front, 1.0 - span[1], 1.0 - span[0], 0.86, Color("77726a"), DrydockSurf.BLOCK)
	_quoins(kit, front, 7.0, -1.0)
	_quoins(kit, front, -7.0, 1.0)
	band(kit, front, 14.1, 2.98)
	band(kit, front, 14.3, 5.78)
	_box(kit, front, Vector3(0, 6.12, -0.04), Vector3(14.2, 0.1, 0.24), STONE, MapSurf.CONCRETE)
	for u: float in [1.35, -1.35]:
		caged_lamp(map, kit, front, u, 1.85)
	downpipe(kit, front, 6.45, 5.85)
	downpipe(kit, front, -6.45, 5.85)
	kit.sign_board(front.translated_local(Vector3(-1.95, 1.6, 0.03)), ["YARD OFFICE", "RING AND WAIT"], 0.62, 0.42, Color("26455a"))
	cables(kit, front, -6.3, -2.2, 2.72)
	cables(kit, front, 2.2, 6.3, 2.72)

	var west := on(-6.147, 15.5, Vector3.LEFT)
	# u = z - 15.5.
	arch(kit, west, -2.5, 2.31, 1.6)
	sill(kit, west, -1.5, 3.95, 1.4)
	arch(kit, west, -1.5, 5.26, 1.4)
	blind_window(kit, west, 2.6, 3.95, 1.4, 1.3, true, Color("5f6a5c"))
	blind_window(kit, west, 2.6, 1.0, 1.4, 1.2, true, Color("5f6a5c"))
	plinth(kit, west, -5.4, -3.4, 0.86, Color("77726a"), DrydockSurf.BLOCK)
	plinth(kit, west, -1.6, 5.4, 0.86, Color("77726a"), DrydockSurf.BLOCK)
	_quoins(kit, west, -5.5, 1.0)
	band(kit, west, 11.1, 2.98)
	band(kit, west, 11.2, 5.78)
	downpipe(kit, west, -5.0, 5.85)
	caged_lamp(map, kit, west, -1.3, 2.0)
	wall_box(kit, west, 4.4, 1.15, false, 2.85)
	cables(kit, west, -5.2, 5.2, 2.66)
	_drips(kit, west, 0.6, 5.75, 3.0, 7)

	var east := on(8.147, 15.5, Vector3.RIGHT)
	# u = 15.5 - z.
	arch(kit, east, 2.7, 2.31, 1.6)
	sill(kit, east, 2.5, 3.95, 1.4)
	arch(kit, east, 2.5, 5.26, 1.4)
	arch(kit, east, -0.9, 5.31, 1.4)
	blind_window(kit, east, -4.0, 3.95, 1.3, 1.3, false, Color("5f6a5c"))
	plinth(kit, east, 3.5, 5.4, 0.86, Color("77726a"), DrydockSurf.BLOCK)
	plinth(kit, east, -5.4, 1.9, 0.86, Color("77726a"), DrydockSurf.BLOCK)
	_quoins(kit, east, 5.5, -1.0)
	band(kit, east, 11.1, 2.98)
	band(kit, east, 11.2, 5.78)
	downpipe(kit, east, -5.0, 5.85)
	aircon(kit, east, 4.6, 4.3)
	caged_lamp(map, kit, east, 1.4, 2.0)


## Stone blocks at a corner, long and short by turns. "inward" points along the wall from the corner.
static func _quoins(kit: DrydockKit, xf: Transform3D, u: float, inward: float) -> void:
	var y := 0.95
	var i := 0
	while y < 5.65:
		if absf(y + 0.15 - 3.0) > 0.25:
			var long := 0.52 if i % 2 == 0 else 0.34
			_box(kit, xf, Vector3(u + inward * long * 0.5, y + 0.15, 0.028), Vector3(long, 0.29, 0.056),
					STONE.darkened(0.1 * fposmod(sin(i * 7.7) * 9.1, 1.0)), MapSurf.CONCRETE)
		y += 0.31
		i += 1


## Corrugated sheet on a steel frame.
static func _tool_store(map: Drydock, kit: DrydockKit) -> void:
	var front := on(15.75, FRONT - 0.147, Vector3.FORWARD)
	# u = 15.75 - x.
	for x: float in [10.55, 14.3, 17.3, 20.95]:
		_box(kit, front, Vector3(15.75 - x, 1.58, 0.03), Vector3(0.13, 3.16, 0.06), Color("505654"), MapSurf.RUST, M)
	for span: Array in [[10.5, 12.0], [13.8, 17.8], [19.6, 21.0]]:
		plinth(kit, front, 15.75 - span[1], 15.75 - span[0], 0.4, Color("7c786f"), DrydockSurf.BLOCK)
	sill(kit, front, -0.15, 1.0, 1.6)
	lintel(kit, front, -0.15, 2.22, 1.6)
	for x: float in [12.9, 18.7]:
		var u := 15.75 - x
		# The roller door, up in its box, and the guides it runs in.
		_box(kit, front, Vector3(u, 2.44, 0.1), Vector3(2.05, 0.26, 0.2), Color("5a6260"), DrydockSurf.DOOR, M)
		for side: float in [-0.96, 0.96]:
			_box(kit, front, Vector3(u + side, 1.16, 0.035), Vector3(0.07, 2.32, 0.07), IRON, MapSurf.RUST, M)
		_box(kit, front, Vector3(u, 2.28, 0.12), Vector3(1.9, 0.07, 0.05), Color("8a7a3a"), DrydockSurf.DOOR, M)
	door_lamp(map, kit, front, 1.45, 2.3)
	door_lamp(map, kit, front, -1.45, 2.3)
	eaves(kit, front, 11.0, 3.26)
	downpipe(kit, front, 5.0, 3.26)
	cables(kit, front, -4.8, -1.6, 2.64)
	cables(kit, front, 1.6, 4.8, 2.64)

	var east := on(21.147, 15.5, Vector3.RIGHT)
	# u = 15.5 - z. The side the east team starts beside.
	for z: float in [10.05, 14.4, 17.6, 20.95]:
		_box(kit, east, Vector3(15.5 - z, 1.58, 0.03), Vector3(0.13, 3.16, 0.06), Color("505654"), MapSurf.RUST, M)
	_thing(kit, east, "yd_shutter_door", Vector3(3.1, 0.0, 0), Vector3(1.6, 1.0, 0.4), FADED)
	_box(kit, east, Vector3(3.1, 2.47, 0.08), Vector3(1.9, 0.16, 0.16), Color("5a6260"), DrydockSurf.DOOR, M)
	plinth(kit, east, 4.2, 5.4, 0.4, Color("7c786f"), DrydockSurf.BLOCK)
	plinth(kit, east, 1.0, 2.1, 0.4, Color("7c786f"), DrydockSurf.BLOCK)
	plinth(kit, east, -5.4, -1.4, 0.4, Color("7c786f"), DrydockSurf.BLOCK)
	_thing(kit, east, "yd_window_square", Vector3(-3.6, 0.95, 0), Vector3(0.9, 0.86, 0.6), FADED)
	sill(kit, east, -3.6, 0.97, 1.4)
	lintel(kit, east, -3.6, 2.3, 1.4)
	lintel(kit, east, -0.5, 2.32, 1.8)
	door_lamp(map, kit, east, -0.5, 2.55)
	wall_box(kit, east, -1.95, 0.8, true, 2.75)
	aircon(kit, east, 1.55, 1.95)
	vent(kit, east, -5.0, 2.45, 0.5, 0.35)
	kit.text(Transform3D(east.basis, east * Vector3(-3.55, 2.62, 0.006)), "TOOL STORE  3", 0.28, Color("d5d0c0"))
	eaves(kit, east, 11.3, 3.26)
	downpipe(kit, east, -5.3, 3.26)
	downpipe(kit, east, 5.3, 3.26)
	cables(kit, east, -5.2, 5.2, 2.9)

	var alley := on(10.353, 15.5, Vector3.LEFT)
	# u = z - 15.5.
	for z: float in [10.05, 14.6, 20.95]:
		_box(kit, alley, Vector3(z - 15.5, 1.58, 0.03), Vector3(0.13, 3.16, 0.06), Color("505654"), MapSurf.RUST, M)
	plinth(kit, alley, -5.3, -4.3, 0.4, Color("7c786f"), DrydockSurf.BLOCK)
	plinth(kit, alley, -2.4, 5.3, 0.4, Color("7c786f"), DrydockSurf.BLOCK)
	sill(kit, alley, 1.5, 1.0, 1.2)
	lintel(kit, alley, 1.5, 2.14, 1.2)
	caged_lamp(map, kit, alley, -1.9, 2.1)
	vent(kit, alley, 3.6, 2.3, 0.7, 0.4)
	eaves(kit, alley, 11.3, 3.26)
	downpipe(kit, alley, -5.0, 3.26)
	cables(kit, alley, -4.0, 5.0, 2.7)


## The boundary wall behind the sheds: old brick, piers, a coping and wire on top.
static func _yard_wall(kit: DrydockKit) -> void:
	for span: Array in [[-30.9, -20.3], [-7.6, -6.4], [8.4, 10.1], [21.4, 30.9]]:
		var long: float = span[1] - span[0]
		var face := on((span[0] + span[1]) * 0.5, 21.27, Vector3.FORWARD)
		_box(kit, face, Vector3(0, 1.4, 0.006), Vector3(long, 2.8, 0.012), Color("8a8073"), DrydockSurf.BRICK_OLD)
		plinth(kit, face, -long * 0.5, long * 0.5, 0.35)
		_box(kit, face, Vector3(0, 2.83, -0.1), Vector3(long, 0.12, 0.42), STONE, MapSurf.CONCRETE)
		var count := int(long / 3.4) + 1
		for i in count + 1:
			var u := -long * 0.5 + 0.22 + i * (long - 0.44) / count
			pier(kit, face, u, 2.78, Color("7d7368"), DrydockSurf.BRICK_OLD)
			_tube(kit, face, Vector3(u, 2.85, -0.1), Vector3(u, 3.25, 0.1), 0.02, IRON)
			_drips(kit, face, u + 0.7, 2.75, 1.0, 4)
		for wire: Vector2 in [Vector2(3.02, -0.02), Vector2(3.14, 0.04), Vector2(3.25, 0.1)]:
			_tube(kit, face, Vector3(-long * 0.5, wire.x, wire.y), Vector3(long * 0.5, wire.x, wire.y), 0.006, IRON)
	var west := on(-25.6, 21.26, Vector3.FORWARD)
	kit.text(Transform3D(west.basis, west * Vector3(0.2, 2.0, 0.018)), "TESSALY SHIP REPAIR", 0.36, Color("d8d2c0"))
	kit.sign_board(west.translated_local(Vector3(-2.4, 1.3, 0.05)), ["LORRIES", "SOUND HORN"], 0.9, 0.55)
	var east := on(26.6, 21.26, Vector3.FORWARD)
	kit.text(Transform3D(east.basis, east * Vector3(0, 2.0, 0.018)), "KEEP CLEAR", 0.36, Color("d8d2c0"))
	kit.sign_board(east.translated_local(Vector3(2.6, 1.35, 0.05)), ["ASSEMBLY", "POINT"], 0.8, 0.55, Color("2f5a3a"))


## The fuel hut: a gutter at the back, its switch gear and an extinguisher by the door.
static func _hut(kit: DrydockKit) -> void:
	var front := on(24.0, -17.9, Vector3.BACK)
	wall_box(kit, front, -1.9, 0.9, false, 2.5)
	_thing(kit, front, "yd_extinguisher", Vector3(1.0, 0.0, 0.02), Vector3.ONE * 0.9)
	kit.contact(front * Vector3(1.0, 0.0, 0.14), Vector2(0.24, 0.24), 0.0, 0.5, 0.14)
	eaves(kit, on(24.0, -17.95, Vector3.BACK), 5.4, 2.74)
	cables(kit, front, -2.4, 2.4, 2.45)
