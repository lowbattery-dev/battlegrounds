class_name DrydockShip
extends Object
## What makes the ship in the dock read as riveted steel and not as a smooth sheet: plates that
## dish between their frames, lapped seams with rows of rivets, rust that runs from every opening,
## red lead and primer where plates are being worked, chalked numbers, a tube scaffold with boards
## and clamps, a rope ladder and welding leads. All of it is thin and without collision, so the
## play is as it was. drydock_hull.gd calls it.

const Props := preload("res://maps/common/map_props.gd")
const M := MapMaterials.Kind.METAL
const PIT := -1.6
const FLOOR := -1.2
const DECK := 1.75
const NORTH := -4.0
const SOUTH := 2.0
const STERN := -10.0
const BOW := 9.0
## From frame to frame, and where the first one stands: the ribs inside are every third.
const FRAME := 0.7
const FIRST := -9.85
## How far a plate is pushed out over a frame.
const BULGE := 0.011
## The paint of each strake, from the keel up: foot, head, colour.
const BANDS := [[-1.2, -0.1, Color("71463b")], [-0.1, 0.9, Color("6f6b63")], [0.9, 1.75, Color("42494f")]]
const RUST := Color("6b3f26")
const RED_LEAD := Color("86412f")
const PRIMER := Color("8a867a")
const CHALK := Color("bdbbae")
const TUBE := Color("7b8083")
const BOARD := Color("5f564a")


## How far out of the flat the plating stands at x.
static func _dish(x: float) -> float:
	return BULGE * (1.0 + cos(TAU * (x - FIRST) / FRAME))


static func _chance(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


static func _tone_at(y: float) -> Color:
	for band: Array in BANDS:
		if y < band[1]:
			return band[2]
	return BANDS[-1][2]


## A point on the outer face of a side: "out" is -1 on the north side, 1 on the south.
static func _on(x: float, y: float, z: float, out: float, proud: float) -> Vector3:
	return Vector3(x, y, z + out * (0.047 + _dish(x) + proud))


static func _normal(x: float, out: float) -> Vector3:
	var slope := -BULGE * TAU / FRAME * sin(TAU * (x - FIRST) / FRAME)
	return Vector3(-slope, 0.0, out).normalized()


## One corner of paint on the plating.
static func _put(kit: DrydockKit, batch: Variant, x: float, y: float, z: float, out: float,
		proud: float, color: Color) -> void:
	var normal := _normal(x, out)
	var along := Vector3(out, 0.0, 0.0)
	kit._vertex(batch, _on(x, y, z, out, proud), normal, color, Vector2(x * out, -y) * 0.5, along)


## A four-cornered patch of the plating, its corners as (x, y) from the lower left going up,
## across and down, each with its own colour.
static func _quad(kit: DrydockKit, z: float, out: float, corners: Array, colors: Array, proud: float,
		layer: int = MapSurf.PAINT_CHIPPED) -> void:
	kit._layer = layer
	kit._top = DECK
	kit._foot = FLOOR
	kit._plain = true
	var batch: Variant = kit._batch(MapKit.Group.WORLD, Vector3(corners[0].x, corners[0].y, z))
	var order: Array = [0, 1, 2, 0, 2, 3]
	# Seen from the north the same corners run the other way round.
	if (out > 0.0) == ((corners[3] as Vector2).x > (corners[0] as Vector2).x):
		order = [0, 1, 2, 0, 2, 3]
	else:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		var p: Vector2 = corners[i]
		_put(kit, batch, p.x, p.y, z, out, proud, colors[i])
	kit._done()


## The painted face of a stretch of plating: dished between the frames, the paint paler on the high
## spots and rusting along the bottom of each strake. from..to and low..high are one colour.
static func skin(kit: DrydockKit, from: float, to: float, low: float, high: float, z: float,
		color: Color) -> void:
	if kit._skip or to - from < 0.05 or high - low < 0.03:
		return
	var out := -1.0 if z < -1.0 else 1.0
	var steps := maxi(1, ceili((to - from) / (FRAME * 0.25)))
	var rows: Array[float] = [low, minf(low + 0.14, high), high]
	if high - low > 0.5:
		rows = [low, low + 0.14, lerpf(low, high, 0.6), high]
	for i in steps:
		var a := lerpf(from, to, float(i) / steps)
		var b := lerpf(from, to, float(i + 1) / steps)
		for r in rows.size() - 1:
			var corners := [Vector2(a, rows[r]), Vector2(a, rows[r + 1]), Vector2(b, rows[r + 1]), Vector2(b, rows[r])]
			var colors: Array = []
			for p: Vector2 in corners:
				var tone := color.lightened(0.05 * cos(TAU * (p.x - FIRST) / FRAME) + 0.02)
				tone = tone.darkened(0.16 * _chance(snappedf(p.x, 0.01), snappedf(p.y, 0.01)))
				if p.y - low < 0.05:
					tone = tone.lerp(RUST, 0.55 * _chance(p.x * 3.1, p.y))
				colors.append(tone)
			_quad(kit, z, out, corners, colors, 0.0)


## Everything that lies on one side: seams, rivets, rust, patches and chalk.
static func side(kit: DrydockKit, z: float, out: float, holes: Array) -> void:
	if kit._skip:
		return
	_seams(kit, z, out, holes)
	_streaks(kit, z, out, holes)
	_patches(kit, z, out, holes)
	_chalk(kit, z, out)


## True where there is plating at this place, with room to spare round the openings.
static func _solid(x: float, y: float, holes: Array, room: float = 0.06) -> bool:
	if x < STERN + 0.05 or x > BOW - 0.05:
		return false
	for hole: Array in holes:
		if absf(x - float(hole[0])) < float(hole[1]) * 0.5 + room and y > FLOOR + float(hole[2]) - room \
				and y < FLOOR + float(hole[3]) + room:
			return false
	return true


## One rivet head, a low four-sided dome that catches the light on one flank.
static func _rivet(kit: DrydockKit, x: float, y: float, z: float, out: float, color: Color) -> void:
	var r := 0.017
	var at := _on(x, y, z, out, 0.0)
	var tip := at + Vector3(0, 0, out * 0.02)
	var ring := [at + Vector3(-r, 0, out * 0.004), at + Vector3(0, r, out * 0.004),
			at + Vector3(r, 0, out * 0.004), at + Vector3(0, -r, out * 0.004)]
	var tones := [color, color.lightened(0.18), color.darkened(0.1), color.darkened(0.38)]
	for i in 4:
		kit.polygon(PackedVector3Array([ring[i], ring[(i + 1) % 4], tip]), at - Vector3(0, 0, out * 0.05),
				tones[(i + 1) % 4], M)


## The strakes lap along their edges and the plates butt every two metres; rivets hold both.
static func _seams(kit: DrydockKit, z: float, out: float, holes: Array) -> void:
	var was: int = kit.surf
	kit.surf = MapSurf.SMOOTH
	kit.fine.surf = MapSurf.SMOOTH
	for y: float in [-0.72, -0.1, 0.42, 0.9, 1.38]:
		var x := STERN
		var tone := _tone_at(y - 0.02)
		while x < BOW - 0.01:
			var next := minf(x + FRAME * 0.5, BOW)
			var middle := (x + next) * 0.5
			if _solid(x + 0.02, y, holes, 0.0) and _solid(next - 0.02, y, holes, 0.0):
				var tilt := atan2(_dish(next) - _dish(x), next - x) * -out
				var xf := Transform3D(Basis(Vector3.UP, tilt), _on(middle, y, z, out, 0.0))
				xf.origin.z = z + out * (0.047 + (_dish(x) + _dish(next)) * 0.5)
				# The edge of the upper plate, standing proud, with its own shadow under it.
				kit.box_xf(xf.translated_local(Vector3(0, 0.022, 0)), Vector3(next - x + 0.004, 0.044, 0.018),
						tone.lightened(0.05), &"", 0.0, M)
				kit.box_xf(xf.translated_local(Vector3(0, -0.008, 0)), Vector3(next - x + 0.004, 0.014, 0.008),
						tone.darkened(0.55).lerp(RUST, 0.3), &"", 0.0)
			x = next
		var at := STERN + 0.06
		while at < BOW:
			if _solid(at, y + 0.022, holes):
				_rivet(kit.fine, at, y + 0.022, z + out * 0.012, out, tone)
			at += 0.13
	var butt := STERN + 2.0
	var course := 0
	while butt < BOW - 0.5:
		for band: Array in BANDS:
			var x := butt + (0.0 if course % 2 == 0 else 0.35)
			course += 1
			var y: float = band[0] + 0.06
			while y < float(band[1]) - 0.04:
				if _solid(x, y, holes):
					var tone: Color = band[2]
					_rivet(kit.fine, x - 0.045, y, z, out, tone)
					_rivet(kit.fine, x + 0.045, y, z, out, tone)
				y += 0.12
			var top := float(band[1])
			if _solid(x, (float(band[0]) + top) * 0.5, holes):
				_quad(kit, z, out, [Vector2(x - 0.008, band[0]), Vector2(x - 0.008, top), Vector2(x + 0.008, top), Vector2(x + 0.008, band[0])],
						[RUST.darkened(0.5), RUST.darkened(0.5), RUST.darkened(0.5), RUST.darkened(0.5)], 0.003, MapSurf.SMOOTH)
		butt += 2.0
	kit.surf = was
	kit.fine.surf = was


## A run of rust from a point downwards, fading into the paint below it.
static func _run_of_rust(kit: DrydockKit, x: float, top: float, long: float, wide: float, z: float,
		out: float, holes: Array, strength: float) -> void:
	var bottom := maxf(top - long, FLOOR + 0.02)
	if top - bottom < 0.08 or not _solid(x, (top + bottom) * 0.5, holes, 0.0) or not _solid(x, bottom + 0.02, holes, 0.0):
		return
	var middle := lerpf(top, bottom, 0.35)
	var head := _tone_at(top - 0.02).lerp(RUST, strength)
	var waist := _tone_at(middle).lerp(RUST, strength * 0.65)
	var tail := _tone_at(bottom + 0.02)
	var lean := (_chance(x, top) - 0.5) * 0.04
	_quad(kit, z, out, [Vector2(x - wide * 0.34, middle), Vector2(x - wide * 0.5, top), Vector2(x + wide * 0.5, top), Vector2(x + wide * 0.34, middle)],
			[waist, head, head, waist], 0.005, MapSurf.SMOOTH)
	_quad(kit, z, out, [Vector2(x + lean - wide * 0.14, bottom), Vector2(x - wide * 0.34, middle), Vector2(x + wide * 0.34, middle), Vector2(x + lean + wide * 0.14, bottom)],
			[tail, waist, waist, tail], 0.005, MapSurf.SMOOTH)


static func _streaks(kit: DrydockKit, z: float, out: float, holes: Array) -> void:
	for hole: Array in holes:
		# From the lower corners of every window, and from the deck above every opening.
		for edge: float in [-0.5, -0.36, 0.38, 0.5]:
			var x: float = hole[0] + float(hole[1]) * edge + (0.05 if edge > 0.0 else -0.05)
			if float(hole[2]) > 0.0:
				_run_of_rust(kit, x, FLOOR + float(hole[2]) - 0.06, 0.45 + _chance(x, z) * 0.8, 0.05 + 0.08 * _chance(z, x), z, out, holes, 0.85)
			_run_of_rust(kit, x, DECK - 0.01, DECK - FLOOR - float(hole[3]) - 0.08, 0.04 + 0.05 * _chance(x, 3.0), z, out, holes, 0.6)
	for i in 46:
		var x := STERN + 0.2 + _chance(i * 1.7, z) * (BOW - STERN - 0.4)
		var top: float = [DECK - 0.01, 0.89, -0.11, 1.37, 0.41][i % 5]
		_run_of_rust(kit, x, top, 0.2 + 0.9 * pow(_chance(z, i * 3.3), 2.0), 0.018 + 0.07 * _chance(i * 0.7, z), z, out, holes,
				0.45 + 0.45 * _chance(i, z * 2.0))


## Plates burnt out and welded back in wear red lead or grey primer, brushed on roughly.
static func _patches(kit: DrydockKit, z: float, out: float, holes: Array) -> void:
	var placed := 0
	for i in 40:
		if placed >= 6:
			break
		var w := 0.35 + 0.8 * _chance(i * 2.3, z)
		var h := 0.25 + 0.55 * _chance(z, i * 4.1)
		var x := STERN + 0.3 + _chance(i * 9.1, z) * (BOW - STERN - 1.6)
		var y := -0.95 + _chance(i * 5.7, z + 1.0) * (2.4 - h)
		if not (_solid(x, y, holes, 0.1) and _solid(x + w, y + h, holes, 0.1) and _solid(x, y + h, holes, 0.1)
				and _solid(x + w, y, holes, 0.1) and _solid(x + w * 0.5, y + h * 0.5, holes, 0.3)):
			continue
		placed += 1
		var color := RED_LEAD if placed % 3 != 0 else PRIMER
		var steps := maxi(2, ceili(w / (FRAME * 0.25)))
		var lower: Array[float] = []
		var upper: Array[float] = []
		for k in steps + 1:
			lower.append(y + (_chance(k * 3.1, x) - 0.5) * 0.07)
			upper.append(y + h + (_chance(x, k * 5.3) - 0.5) * 0.07)
		for k in steps:
			var a := x + w * k / steps
			var b := x + w * (k + 1) / steps
			var tone := color.darkened(0.12 * _chance(a, y))
			var next := color.darkened(0.12 * _chance(b, y))
			_quad(kit, z, out, [Vector2(a, lower[k]), Vector2(a, upper[k]), Vector2(b, upper[k + 1]), Vector2(b, lower[k + 1])],
					[tone.darkened(0.06), tone, next, next.darkened(0.06)], 0.0065)


## What the foreman chalked up: frame numbers, and what is to be cut.
static func _chalk(kit: DrydockKit, z: float, out: float) -> void:
	var facing := Basis(Vector3.UP, 0.0 if out > 0.0 else PI)
	var notes: Array = [[-8.3, -0.45, "FR 9"], [-4.9, 0.15, "27"], [0.55, -0.35, "CUT"], [5.1, 0.2, "FR 22"], [8.35, -0.6, "31"]]
	if out > 0.0:
		notes = [[-8.8, -0.35, "FR 7"], [-5.3, -0.5, "X 14"], [-0.9, 0.25, "RENEW"], [4.3, -0.4, "FR 19"], [7.9, 0.3, "33"]]
	for note: Array in notes:
		kit.text(Transform3D(facing, _on(note[0], note[1], z, out, 0.03)), note[2], 0.16, CHALK)
	# Draught marks up the stern.
	for i in 6:
		kit.text(Transform3D(facing, _on(STERN + 0.45, -0.95 + i * 0.36, z, out, 0.03)), str(6 + i * 2), 0.13, Color("cfccc0"))


## Tubes, boards and clamps against her side, standing on the dock floor. No one can reach it from
## the quay and the boards are over head height in the dock, so none of it has a collider.
static func scaffold(kit: DrydockKit, from: float, to: float, z: float, out: float) -> void:
	if kit._skip:
		return
	var was: int = kit.surf
	kit.surf = MapSurf.SMOOTH
	var bays := maxi(1, roundi((to - from) / 1.3))
	var near := z + out * 0.22
	var far := z + out * 0.82
	for i in bays + 1:
		var x := lerpf(from, to, float(i) / bays)
		for d: float in [near, far]:
			Props.tube(kit, Vector3(x, PIT, d), Vector3(x, 2.85, d), 0.024, TUBE, 6)
			kit.box(Vector3(x, PIT + 0.01, d), Vector3(0.15, 0.02, 0.15), Color("3b3f41"), &"", 0.0, 0.0, M)
		for y: float in [-0.32, 0.95, 1.86]:
			Props.tube(kit, Vector3(x, y, near - out * 0.08), Vector3(x, y, far + out * 0.08), 0.022, TUBE, 6)
			for d: float in [near, far]:
				# The clamps, brown where the zinc has gone.
				kit.box(Vector3(x, y, d), Vector3(0.075, 0.075, 0.075), Color("6a5140"), &"", 0.0, 0.0, M)
	for y: float in [-0.32, 1.86]:
		Props.tube(kit, Vector3(from - 0.15, y, far), Vector3(to + 0.15, y, far), 0.022, TUBE, 6)
	for y: float in [2.35, 2.82]:
		Props.tube(kit, Vector3(from - 0.1, y, far), Vector3(to + 0.1, y, far), 0.02, TUBE, 6)
	Props.tube(kit, Vector3(from, PIT + 0.1, far + out * 0.03), Vector3(to, 0.9, far + out * 0.03), 0.02, TUBE, 6)
	kit.surf = MapSurf.PLANKS
	for y: float in [1.9]:
		for k in 3:
			var long := to - from + 0.3 - 0.12 * k
			kit.box(Vector3((from + to) * 0.5 + 0.05 * (k - 1), y + 0.006 * (k % 2), near + out * (0.1 + k * 0.2)), Vector3(long, 0.045, 0.185),
					BOARD.darkened(0.12 * _chance(k, from)), &"", 0.0, 0.0)
		kit.box(Vector3((from + to) * 0.5, y + 0.1, far - out * 0.04), Vector3(to - from, 0.15, 0.035), BOARD.darkened(0.2), &"", 0.0, 0.0)
	kit.surf = was


## A rope ladder over the bulwark, and the welders' leads hung down her side.
static func hung(kit: DrydockKit) -> void:
	if kit._skip:
		return
	var rope := Color("8d7c5c")
	var z := NORTH - 0.13
	for x: float in [8.22, 8.62]:
		Props.tube(kit, Vector3(x, 2.25, NORTH - 0.06), Vector3(x, DECK - 0.05, z), 0.014, rope, 5)
		Props.tube(kit, Vector3(x, DECK - 0.05, z), Vector3(x, -1.25, z), 0.014, rope, 5)
	var was: int = kit.surf
	kit.surf = MapSurf.PLANKS
	for i in 9:
		var y := 1.55 - i * 0.32
		kit.box(Vector3(8.42, y, z), Vector3(0.48, 0.035, 0.085), BOARD.darkened(0.2 * _chance(i, 4.0)), &"", 0.0, 0.0)
	kit.surf = was
	var lead := Color("23262a")
	Props.cable(kit, Vector3(1.3, 2.25, NORTH - 0.08), Vector3(0.95, 0.05, NORTH - 0.14), 0.12, 0.016)
	Props.cable(kit, Vector3(0.95, 0.05, NORTH - 0.14), Vector3(-0.45, 0.42, NORTH - 0.55), 0.28, 0.016)
	Props.cable(kit, Vector3(1.3, 2.25, NORTH - 0.08), Vector3(2.45, 2.27, NORTH - 0.08), 0.2, 0.014)
	Props.cable(kit, Vector3(-5.0, 2.25, SOUTH + 0.08), Vector3(-5.35, -1.55, SOUTH + 0.5), 0.3, 0.018)
	Props.tube(kit, Vector3(0.93, 0.12, NORTH - 0.14), Vector3(0.9, 0.2, NORTH - 0.07), 0.012, lead, 5)


## Rivet rows and old runs on a flat upright face of her upperworks, centred on xf, facing its +z.
static func worn_face(kit: DrydockKit, xf: Transform3D, wide: float, high: float, color: Color) -> void:
	if kit._skip:
		return
	var was: int = kit.surf
	kit.surf = MapSurf.SMOOTH
	for i in int(wide / 0.16):
		var x := -wide * 0.5 + 0.1 + i * 0.16
		for y: float in [-high * 0.5 + 0.07, high * 0.5 - 0.07]:
			kit.box_xf(xf.translated_local(Vector3(x, y, 0.004)), Vector3(0.024, 0.024, 0.012), color.lightened(0.1), &"", 0.0, M)
	for i in int(wide / 0.45):
		var x := -wide * 0.5 + 0.25 + i * 0.45 + (_chance(i, wide) - 0.5) * 0.25
		var long := 0.18 + 0.8 * _chance(wide, i * 3.0)
		var half := 0.008 + 0.016 * _chance(i * 2.0, high)
		var top := high * 0.5 - 0.02
		var head := color.lerp(RUST, 0.75)
		for side: float in [-1.0, 1.0]:
			var points := PackedVector3Array([xf * Vector3(x, top, 0.006), xf * Vector3(x + half * side, top, 0.006),
					xf * Vector3(x, top - long, 0.006)])
			kit.polygon(points, xf * Vector3(x, top - long * 0.5, -0.2), head.darkened(0.06 * (side + 1.0)), MapMaterials.Kind.MATTE)
	kit.surf = was
