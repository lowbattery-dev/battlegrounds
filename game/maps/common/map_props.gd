class_name MapProps
## Ready-made things for the maps, built from MapKit solids: containers, crates,
## barrels, sandbags, a truck, fences, stairs, roofs, grass.

const CONCRETE := Color("8b9296")
const DARK_CONCRETE := Color("5f666b")
const STEEL := Color("4a5258")
const BLUE := Color("3f6f8f")
const ORANGE := Color("d9782d")
const WOOD := Color("9a7a54")
const DARK_WOOD := Color("6f573d")
const DIRT := Color("7d6e58")
const GRASS := Color("6d7a4c")
const GUN_BLACK := Color("24282b")
const TAN := Color("8a7a5e")
const OLIVE := Color("4b5344")
const RUST := Color("8a4f36")
const WHITE := Color("d8d6cc")
const SAND := Color("8f8262")
const Kind := MapMaterials.Kind


## A 6 m shipping container. at is the middle of its floor.
static func container(kit: MapKit, at: Vector3, yaw: float, color: Color, length: float = 6.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	var frame := color.darkened(0.3)
	kit.box_xf(xf.translated_local(Vector3(0, 1.3, 0)), Vector3(length - 0.12, 2.5, 2.32), color, &"", 0.03, Kind.METAL)
	kit.collide_box(xf.translated_local(Vector3(0, 1.3, 0)), Vector3(length, 2.6, 2.44), &"metal")
	kit.contact(at, Vector2(length, 2.44), deg_to_rad(yaw), 0.5, 0.55)
	# Corrugation: raised ribs down both long sides.
	var ribs := int((length - 0.4) / 0.42)
	for i in ribs:
		var x := -length * 0.5 + 0.38 + i * 0.42
		for side: float in [-1.0, 1.0]:
			kit.box_xf(xf.translated_local(Vector3(x, 1.3, side * 1.17)), Vector3(0.18, 2.28, 0.07), color.lightened(0.04), &"", 0.0, Kind.METAL)
	# Corner posts and top and bottom rails.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box_xf(xf.translated_local(Vector3(x * (length * 0.5 - 0.07), 1.3, z * 1.15)), Vector3(0.14, 2.6, 0.14), frame, &"", 0.02, Kind.METAL)
	for y: float in [0.08, 2.53]:
		for z: float in [-1.0, 1.0]:
			kit.box_xf(xf.translated_local(Vector3(0, y, z * 1.17)), Vector3(length, 0.14, 0.11), frame, &"", 0.02, Kind.METAL)
		for x: float in [-1.0, 1.0]:
			kit.box_xf(xf.translated_local(Vector3(x * (length * 0.5 - 0.06), y, 0)), Vector3(0.12, 0.14, 2.3), frame, &"", 0.02, Kind.METAL)
	# Doors with locking bars at one end.
	for z: float in [-0.75, -0.3, 0.3, 0.75]:
		kit.box_xf(xf.translated_local(Vector3(length * 0.5 - 0.04, 1.3, z)), Vector3(0.05, 2.3, 0.05), STEEL, &"", 0.0, Kind.METAL)


## A wooden crate with a dark frame. at is the middle of its underside.
static func crate(kit: MapKit, at: Vector3, size: Vector3, yaw: float = 0.0, color: Color = WOOD) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at + Vector3.UP * size.y * 0.5)
	kit.box_xf(xf, size - Vector3.ONE * 0.05, color, &"", 0.02)
	kit.collide_box(xf, size, &"wood")
	if at.y < 0.06:
		kit.contact(at, Vector2(size.x, size.z), deg_to_rad(yaw), 0.45, 0.35)
	var beam := 0.09
	var h := (size - Vector3.ONE * beam) * 0.5
	var frame := color.darkened(0.22)
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			kit.box_xf(xf.translated_local(Vector3(0, a * h.y, b * h.z)), Vector3(size.x, beam, beam), frame, &"", 0.015)
			kit.box_xf(xf.translated_local(Vector3(a * h.x, 0, b * h.z)), Vector3(beam, size.y, beam), frame, &"", 0.015)
			kit.box_xf(xf.translated_local(Vector3(a * h.x, b * h.y, 0)), Vector3(beam, beam, size.z), frame, &"", 0.015)


static func barrel(kit: MapKit, at: Vector3, color: Color) -> void:
	var xf := Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.45)
	kit.cylinder(xf, 0.3, 0.9, color, &"metal", 10, Kind.METAL)
	for y: float in [-0.43, -0.15, 0.15, 0.43]:
		kit.cylinder(xf.translated_local(Vector3(0, y, 0)), 0.32, 0.045, color.darkened(0.2), &"", 10, Kind.METAL)
	kit.contact(at, Vector2(0.45, 0.45), 0.4, 0.45, 0.25)


## A wall of sandbags from one point to another on the floor, with one solid collider.
static func sandbags(kit: MapKit, from: Vector3, to: Vector3, rows: int = 4) -> void:
	var run := to - from
	var length := run.length()
	var yaw := atan2(-run.z, run.x)
	var basis := Basis(Vector3.UP, yaw)
	var count := maxi(1, roundi(length / 0.62))
	var step := length / count
	var along := run / length
	for row in rows:
		var shift := 0.5 if row % 2 == 1 else 0.0
		for i in count - (row % 2):
			var at := from + along * (step * (i + 0.5 + shift)) + Vector3.UP * (row * 0.2 + 0.11)
			var tilt := Basis(Vector3.UP, sin(i * 12.9 + row * 4.1) * 0.09)
			var tone := SAND.darkened(0.07 * absf(sin(i * 3.7 + row * 9.3)))
			kit.box_xf(Transform3D(basis * tilt, at), Vector3(step * 1.04, 0.23, 0.42), tone, &"", 0.09)
	var height := rows * 0.2 + 0.03
	var middle := (from + to) * 0.5
	kit.collide_box(Transform3D(basis, middle + Vector3.UP * height * 0.5), Vector3(length, height, 0.4), &"dirt")
	kit.contact(middle, Vector2(length, 0.42), yaw, 0.45, 0.35)


## A parked cargo truck facing along -x before turning.
static func truck(kit: MapKit, at: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	var body := OLIVE.lightened(0.08)
	var part := func(p: Vector3, size: Vector3, color: Color, chamfer: float = 0.05, kind: MapMaterials.Kind = Kind.MATTE) -> void:
		kit.box_xf(xf.translated_local(p), size, color, &"", chamfer, kind)
	part.call(Vector3(0.3, 0.85, 0), Vector3(5.6, 0.22, 1.1), GUN_BLACK)
	# Cab, bonnet and glass.
	part.call(Vector3(-1.75, 1.6, 0), Vector3(1.5, 1.5, 2.3), body, 0.18)
	part.call(Vector3(-2.95, 1.27, 0), Vector3(1.0, 0.82, 1.7), body, 0.2)
	part.call(Vector3(-2.46, 2.0, 0), Vector3(0.1, 0.55, 1.95), Color("26333d"), 0.02, Kind.METAL)
	for z: float in [-1.16, 1.16]:
		part.call(Vector3(-1.8, 2.0, z), Vector3(0.95, 0.5, 0.04), Color("26333d"), 0.01, Kind.METAL)
		part.call(Vector3(-2.5, 1.9, z * 1.12), Vector3(0.08, 0.34, 0.18), GUN_BLACK, 0.02)
		part.call(Vector3(-2.9, 1.0, z * 0.9), Vector3(0.95, 0.12, 0.34), body.darkened(0.2))
	part.call(Vector3(-3.48, 1.25, 0), Vector3(0.08, 0.55, 1.1), STEEL.darkened(0.3))
	part.call(Vector3(-3.55, 0.82, 0), Vector3(0.22, 0.24, 2.2), STEEL, 0.05, Kind.METAL)
	for z: float in [-0.65, 0.65]:
		kit.box_xf(xf.translated_local(Vector3(-3.47, 1.32, z)), Vector3(0.06, 0.18, 0.2), Color("e8dfc0"), &"", 0.02)
	# Cargo bed with a canvas cover on hoops.
	part.call(Vector3(1.3, 1.15, 0), Vector3(3.7, 0.2, 2.34), body.darkened(0.15))
	for z: float in [-1.14, 1.14]:
		part.call(Vector3(1.3, 1.45, z), Vector3(3.7, 0.5, 0.08), body)
	part.call(Vector3(3.14, 1.45, 0), Vector3(0.08, 0.5, 2.34), body)
	var cover := PackedVector2Array([Vector2(-1.16, 0), Vector2(1.16, 0), Vector2(1.14, 0.75), Vector2(0.75, 1.1), Vector2(-0.75, 1.1), Vector2(-1.14, 0.75)])
	var across := xf.basis * Basis(Vector3.UP, PI * 0.5)
	kit.extrude(Transform3D(across, xf * Vector3(1.3, 1.68, 0)), cover, 3.62, TAN, &"", Kind.MATTE, 0.04)
	var hoop := PackedVector2Array()
	for p in cover:
		hoop.append(p * 1.025)
	for x: float in [-0.45, 0.72, 1.9, 3.07]:
		kit.extrude(Transform3D(across, xf * Vector3(x, 1.68, 0)), hoop, 0.08, TAN.darkened(0.2))
	# Wheels.
	var axle := Basis(Vector3.RIGHT, PI * 0.5)
	for x: float in [-2.55, 1.2, 2.45]:
		for z: float in [-1.02, 1.02]:
			var hub := xf * Transform3D(axle, Vector3(x, 0.55, z))
			kit.cylinder(hub, 0.55, 0.36, Color("1d1f21"), &"", 12)
			kit.cylinder(hub, 0.27, 0.4, body.darkened(0.1), &"", 8, Kind.METAL)
			kit.cylinder(hub, 0.1, 0.46, STEEL, &"", 6, Kind.METAL)
	# Cab, bonnet, load and rear wheels, each its own size, so shots over the nose fly on.
	kit.collide_box(xf.translated_local(Vector3(-1.75, 1.35, 0)), Vector3(1.5, 2.0, 2.3), &"metal")
	kit.collide_box(xf.translated_local(Vector3(-3.0, 1.02, 0)), Vector3(1.1, 1.34, 1.9), &"metal")
	kit.collide_box(xf.translated_local(Vector3(-2.55, 0.55, 0)), Vector3(1.0, 1.1, 2.3), &"metal")
	kit.collide_box(xf.translated_local(Vector3(1.8, 0.55, 0)), Vector3(2.4, 1.1, 2.3), &"metal")
	# Nobody stands on the bonnet, which would be a step up to the roof. Bullets pass.
	kit.collide_people(xf.translated_local(Vector3(-3.0, 2.4, 0)), Vector3(1.2, 2.6, 2.3))
	kit.collide_box(xf.translated_local(Vector3(1.3, 1.85, 0)), Vector3(3.8, 2.0, 2.36), &"metal")
	kit.contact(xf * Vector3(0.1, 0, 0), Vector2(6.4, 2.1), deg_to_rad(yaw), 0.5, 0.6)


## A post and wire fence. Only the look: give the map its own boundary colliders.
static func fence(kit: MapKit, from: Vector3, to: Vector3, height: float = 2.2) -> void:
	var run := to - from
	var count := maxi(1, roundi(run.length() / 3.0))
	var yaw := rad_to_deg(atan2(-run.z, run.x))
	for i in count + 1:
		var at := from + run * (float(i) / count)
		kit.box(at + Vector3.UP * height * 0.5, Vector3(0.11, height, 0.11), DARK_CONCRETE, &"", yaw, 0.02)
		kit.contact(at, Vector2(0.12, 0.12), 0.0, 0.35, 0.18)
	for y: float in [0.35, 0.8, 1.25, 1.7, height - 0.08]:
		kit.box((from + to) * 0.5 + Vector3.UP * y, Vector3(run.length(), 0.022, 0.022), STEEL, &"", yaw, 0.0, Kind.METAL)


## A tuft of stiff coastal grass.
static func grass(kit: MapKit, at: Vector3, size: float) -> void:
	for i in 5:
		var a := i * 1.3 + at.x * 3.1 + at.z
		var lean := Vector3(cos(a), 0, sin(a))
		var side := lean.cross(Vector3.UP) * size * 0.09
		var root := at + lean * size * 0.14
		var tip := at + lean * size * (0.35 + 0.2 * sin(a * 2.3)) + Vector3.UP * size * (0.7 + 0.3 * cos(a * 1.7))
		var tone := GRASS.lerp(Color("a39a62"), 0.5 + 0.5 * sin(a * 5.0))
		kit.polygon(PackedVector3Array([root - side, root + side, tip]), at - lean, tone, Kind.FOLIAGE)


## Steps climbing along -z from the middle of the foot of the flight.
static func stairs(kit: MapKit, foot: Vector3, yaw: float, width: float, count: int, rise: float, tread: float, color: Color, surface: StringName) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), foot)
	for i in count:
		var height := rise * (i + 1)
		var at := xf * Vector3(0, height * 0.5, -tread * (i + 0.5))
		kit.box(at, Vector3(width, height, tread), color, surface, yaw, 0.015)


## A solid slope climbing along -z from the middle of its foot.
static func ramp(kit: MapKit, foot: Vector3, yaw: float, width: float, length: float, height: float, color: Color, surface: StringName) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.UP, PI * 0.5), foot)
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(length, 0), Vector2(length, height)])
	kit.extrude(xf, outline, width, color, surface)


## A sheet of corrugated iron: xf is its middle, ridges run along its z axis.
static func corrugated(kit: MapKit, xf: Transform3D, width: float, depth: float, color: Color) -> void:
	var pitch := 0.28
	var count := int(width / pitch)
	var step := width / count
	for i in count:
		var x := -width * 0.5 + step * i
		var profile := [Vector2(x, 0.0), Vector2(x + step * 0.3, 0.075), Vector2(x + step * 0.6, 0.075), Vector2(x + step * 0.9, 0.0), Vector2(x + step, 0.0)]
		var tone := color.darkened(0.12 * absf(sin(i * 7.77)))
		for k in profile.size() - 1:
			var a: Vector2 = profile[k]
			var b: Vector2 = profile[k + 1]
			var face := PackedVector3Array([xf * Vector3(a.x, a.y, -depth * 0.5), xf * Vector3(b.x, b.y, -depth * 0.5),
				xf * Vector3(b.x, b.y, depth * 0.5), xf * Vector3(a.x, a.y, depth * 0.5)])
			kit.polygon(face.duplicate(), xf * Vector3((a.x + b.x) * 0.5, -1.0, 0), tone, Kind.METAL)
			kit.polygon(face, xf * Vector3((a.x + b.x) * 0.5, 1.0, 0), tone.darkened(0.15), Kind.METAL)
	kit.collide_box(xf.translated_local(Vector3(0, 0.035, 0)), Vector3(width, 0.09, depth), &"metal")


## A tall lamp post with a warm lamp still lit from the night.
static func lamp(kit: MapKit, at: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	kit.cylinder(xf.translated_local(Vector3(0, 2.4, 0)), 0.09, 4.8, STEEL, &"metal", 8, Kind.METAL, 0.06)
	kit.box_xf(xf.translated_local(Vector3(0.4, 4.78, 0)), Vector3(0.9, 0.07, 0.07), STEEL, &"", 0.01, Kind.METAL)
	kit.box_xf(xf.translated_local(Vector3(0.85, 4.72, 0)), Vector3(0.42, 0.16, 0.24), GUN_BLACK, &"", 0.05, Kind.METAL)
	kit.box_xf(xf.translated_local(Vector3(0.85, 4.63, 0)), Vector3(0.3, 0.03, 0.17), Color("ffd79a"), &"", 0.0, Kind.GLOW)
	kit.contact(at, Vector2(0.2, 0.2), 0.0, 0.4, 0.2)
