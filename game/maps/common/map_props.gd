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
	var end := length * 0.5
	for z: float in [-0.75, -0.3, 0.3, 0.75]:
		kit.cylinder(xf.translated_local(Vector3(end + 0.005, 1.3, z)), 0.025, 2.4, STEEL, &"", 8, Kind.METAL)
		for y: float in [0.22, 0.95, 2.4]:
			kit.box_xf(xf.translated_local(Vector3(end - 0.02, y, z)), Vector3(0.07, 0.07, 0.13), frame, &"", 0.0, Kind.METAL)
		kit.box_xf(xf.translated_local(Vector3(end + 0.035, 1.12, z + 0.11 * signf(z))), Vector3(0.03, 0.04, 0.26), GUN_BLACK, &"", 0.0, Kind.METAL)
	# The gap between the two doors, and hinges at the outer edges.
	kit.box_xf(xf.translated_local(Vector3(end - 0.055, 1.3, 0)), Vector3(0.02, 2.32, 0.035), GUN_BLACK, &"", 0.0, Kind.METAL)
	for z: float in [-1.06, 1.06]:
		for y: float in [0.45, 1.1, 1.75, 2.3]:
			kit.cylinder(xf.translated_local(Vector3(end - 0.03, y, z)), 0.03, 0.16, frame, &"", 8, Kind.METAL)
	# Corner castings.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			for y: float in [0.08, 2.53]:
				kit.box_xf(xf.translated_local(Vector3(x * (end - 0.07), y, z * 1.16)), Vector3(0.18, 0.17, 0.15), STEEL, &"", 0.02, Kind.METAL)
	# Stencilled owner and number.
	var ink := Color("cfcabb")
	var face := xf.basis
	var code := "BGU %04d %d" % [absi(int(at.x * 131.0 + at.z * 57.0)) % 10000, absi(int(at.x + at.z)) % 9]
	kit.text(Transform3D(face, xf * Vector3(length * 0.22, 2.12, 1.215)), code, 0.15, ink, 0.17)
	kit.text(Transform3D(face * Basis(Vector3.UP, PI), xf * Vector3(-length * 0.22, 2.12, -1.215)), code, 0.15, ink, 0.17)
	kit.text(Transform3D(face * Basis(Vector3.UP, PI * 0.5), xf * Vector3(end + 0.045, 2.05, -0.52)), "MAX 24T", 0.09, ink, 0.17)


## Military crates stacked to fill a space. at is the middle of the underside.
static func crate(kit: MapKit, at: Vector3, size: Vector3, yaw: float = 0.0, color: Color = WOOD) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var xf := Transform3D(turn, at + Vector3.UP * size.y * 0.5)
	kit.collide_box(xf, size, &"wood")
	if at.y < 0.06:
		kit.contact(at, Vector2(size.x, size.z), deg_to_rad(yaw), 0.45, 0.35)
	var real := MapModels.size("crate")
	var rows := maxi(1, roundi(size.y / 0.55))
	# Long side of the crates along the longer side of the space.
	var across := size.z > size.x * 1.05
	var long := size.z if across else size.x
	var deep := size.x if across else size.z
	var along := maxi(1, roundi(long / 1.45))
	var lines := maxi(1, roundi(deep / 0.72))
	var cell := Vector3(long / along, size.y / rows, deep / lines)
	var face := turn * Basis(Vector3.UP, PI * 0.5) if across else turn
	var base := Color(1.05, 1.02, 0.95) if color != OLIVE else Color(0.75, 0.85, 0.68)
	for r in rows:
		for i in along:
			for k in lines:
				var local := Vector3(-long * 0.5 + cell.x * (i + 0.5), r * cell.y - size.y * 0.5, -deep * 0.5 + cell.z * (k + 0.5))
				var flip := Basis(Vector3.UP, PI) if (r + i + k) % 2 == 1 else Basis.IDENTITY
				var scale := Vector3(cell.x * 0.99 / real.x, cell.y / real.y, cell.z * 0.97 / real.z)
				var tone := base * (0.82 + 0.3 * fposmod(sin((r * 7.0 + i * 3.0 + k * 5.0 + at.x) * 12.9), 1.0))
				tone.a = 1.0
				kit.model("crate", Transform3D(face * flip * Basis.from_scale(scale), xf.origin + face * local), tone)


static func barrel(kit: MapKit, at: Vector3, color: Color) -> void:
	var name := "barrel_old" if color == STEEL else "barrel"
	var real := MapModels.size(name)
	var turn := Basis(Vector3.UP, at.x * 5.3 + at.z * 2.1)
	var scale := Vector3(0.61 / real.x, 0.9 / real.y, 0.61 / real.z)
	var tone := Color.WHITE.lerp(color, 0.55) * 1.15
	tone.a = 1.0
	kit.model(name, Transform3D(turn * Basis.from_scale(scale), at), tone)
	var solid := PackedVector3Array()
	for y: float in [0.0, 0.9]:
		for i in 10:
			solid.append(at + Vector3(cos(TAU * i / 10.0) * 0.3, y, sin(TAU * i / 10.0) * 0.3))
	kit.collide_convex(solid, &"metal")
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
			var tilt := Basis(Vector3.UP, sin(i * 12.9 + row * 4.1) * 0.09) * Basis(Vector3.RIGHT, sin(i * 5.1 + row) * 0.05)
			var tone := Color("c4b48c").lerp(Color("a2987a"), absf(sin(i * 3.7 + row * 9.3 + from.x)))
			kit.pillow(Transform3D(basis * tilt, at), Vector3(step * 1.08, 0.245, 0.43), tone)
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
	kit.surf = MapSurf.SMOOTH
	kit.extrude(Transform3D(across, xf * Vector3(1.3, 1.68, 0)), cover, 3.62, TAN.darkened(0.08), &"", Kind.MATTE, 0.04)
	var hoop := PackedVector2Array()
	for p in cover:
		hoop.append(p * 1.025)
	for x: float in [-0.45, 0.72, 1.9, 3.07]:
		kit.extrude(Transform3D(across, xf * Vector3(x, 1.68, 0)), hoop, 0.08, TAN.darkened(0.2))
	kit.surf = -1
	# Doors, handles, mirrors, lamps, grille, exhaust, tank and flaps.
	for side: float in [-1.0, 1.0]:
		for dx: float in [-2.28, -1.22]:
			part.call(Vector3(dx, 1.45, side * 1.152), Vector3(0.025, 1.0, 0.012), GUN_BLACK, 0.0)
		part.call(Vector3(-1.75, 0.96, side * 1.152), Vector3(1.07, 0.025, 0.012), GUN_BLACK, 0.0)
		part.call(Vector3(-1.38, 1.55, side * 1.17), Vector3(0.14, 0.035, 0.03), GUN_BLACK, 0.0, Kind.METAL)
		for y: float in [1.15, 1.75]:
			part.call(Vector3(-2.25, y, side * 1.17), Vector3(0.05, 0.14, 0.03), STEEL, 0.0, Kind.METAL)
		part.call(Vector3(-2.52, 2.02, side * 1.3), Vector3(0.03, 0.03, 0.24), STEEL, 0.0, Kind.METAL)
		part.call(Vector3(-1.75, 0.72, side * 1.12), Vector3(0.7, 0.09, 0.26), STEEL, 0.015, Kind.METAL)
		part.call(Vector3(3.12, 0.6, side * 1.02), Vector3(0.04, 0.55, 0.42), Color("22252a"), 0.0)
		part.call(Vector3(3.19, 1.14, side * 0.9), Vector3(0.05, 0.12, 0.22), Color("7a2a20"), 0.01)
		for i in 7:
			part.call(Vector3(-0.35 + i * 0.55, 1.45, side * 1.19), Vector3(0.07, 0.56, 0.035), body.darkened(0.22), 0.0, Kind.METAL)
		var lamp_at := xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-3.48, 1.3, side * 0.7))
		kit.cylinder(lamp_at, 0.13, 0.1, STEEL, &"", 14, Kind.METAL)
		kit.cylinder(lamp_at.translated_local(Vector3(0, 0.055, 0)), 0.095, 0.02, Color("cfd4c8"), &"", 14, Kind.METAL)
	for i in 6:
		part.call(Vector3(-3.53, 1.08 + i * 0.075, 0), Vector3(0.025, 0.028, 0.86), STEEL.darkened(0.15), 0.0, Kind.METAL)
	kit.cylinder(xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.35, 0.82, 0.92)), 0.26, 0.85, STEEL, &"", 16, Kind.METAL)
	kit.cylinder(xf.translated_local(Vector3(-0.82, 1.9, -1.0)), 0.07, 1.6, Color("3a332d"), &"", 10, Kind.METAL)
	var jerry := MapModels.size("jerrycan")
	kit.model("jerrycan", xf * Transform3D(Basis.from_scale(Vector3.ONE * (0.46 / jerry.y)), Vector3(0.35, 0.78, -1.1)))
	for side: float in [-1.0, 1.0]:
		var flat := Basis(Vector3.UP, 0.0 if side > 0.0 else PI)
		kit.text(Transform3D(xf.basis * flat, xf * Vector3(-1.75, 1.35, side * 1.158)), "BG-047", 0.13, Color("d5d0c0"), 0.18)
	kit.text(Transform3D(xf.basis * Basis(Vector3.UP, PI * 0.5), xf * Vector3(3.19, 1.45, 0)), "BG 7", 0.2, Color("d5d0c0"), 0.18)
	# Wheels.
	var axle := Basis(Vector3.RIGHT, PI * 0.5)
	for x: float in [-2.55, 1.2, 2.45]:
		for z: float in [-1.02, 1.02]:
			var hub := xf * Transform3D(axle, Vector3(x, 0.55, z))
			var rubber := Color("232426")
			kit.surf = MapSurf.ASPHALT
			kit.cylinder(hub, 0.52, 0.36, rubber, &"", 24)
			# Tread blocks round the tyre, two rows staggered.
			for i in 24:
				for row: float in [-0.09, 0.09]:
					var a := TAU * (i + (0.5 if row > 0.0 else 0.0)) / 24.0
					var spot := Basis(Vector3.UP, -a)
					kit.box_xf(hub * Transform3D(spot, spot * Vector3(0.525, row, 0)), Vector3(0.055, 0.15, 0.085), rubber, &"", 0.0)
			kit.surf = -1
			kit.cylinder(hub, 0.31, 0.375, body.darkened(0.15), &"", 24, Kind.METAL)
			kit.cylinder(hub, 0.2, 0.41, body.darkened(0.3), &"", 16, Kind.METAL)
			kit.cylinder(hub, 0.1, 0.46, STEEL, &"", 12, Kind.METAL)
			for i in 8:
				kit.cylinder(hub * Transform3D(Basis.IDENTITY, Vector3(cos(TAU * i / 8.0) * 0.15, 0, sin(TAU * i / 8.0) * 0.15)), 0.018, 0.43, STEEL, &"", 6, Kind.METAL)
	# Cab, bonnet, load and rear wheels, each its own size, so shots over the nose fly on.
	kit.collide_box(xf.translated_local(Vector3(-1.75, 1.35, 0)), Vector3(1.5, 2.0, 2.3), &"metal")
	kit.collide_box(xf.translated_local(Vector3(-3.0, 1.02, 0)), Vector3(1.1, 1.34, 1.9), &"metal")
	kit.collide_box(xf.translated_local(Vector3(-2.55, 0.55, 0)), Vector3(1.0, 1.1, 2.3), &"metal")
	kit.collide_box(xf.translated_local(Vector3(1.8, 0.55, 0)), Vector3(2.4, 1.1, 2.3), &"metal")
	# Nobody stands on the bonnet, which would be a step up to the roof. Bullets pass.
	kit.collide_people(xf.translated_local(Vector3(-3.0, 2.4, 0)), Vector3(1.2, 2.6, 2.3))
	kit.collide_box(xf.translated_local(Vector3(1.3, 1.85, 0)), Vector3(3.8, 2.0, 2.36), &"metal")
	kit.contact(xf * Vector3(0.1, 0, 0), Vector2(6.4, 2.1), deg_to_rad(yaw), 0.5, 0.6)


## A chain-link fence on round posts. Only the look: give the map its own boundary colliders.
static func fence(kit: MapKit, from: Vector3, to: Vector3, height: float = 2.2) -> void:
	var run := to - from
	var count := maxi(1, roundi(run.length() / 3.0))
	var yaw := rad_to_deg(atan2(-run.z, run.x))
	var galvanised := Color("7c8286")
	for i in count + 1:
		var at := from + run * (float(i) / count)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * height * 0.5), 0.045, height, galvanised, &"", 8, Kind.METAL)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * (height + 0.03)), 0.06, 0.06, galvanised, &"", 8, Kind.METAL, 0.02)
		kit.contact(at, Vector2(0.1, 0.1), 0.0, 0.35, 0.18)
		if i % 2 == 0:
			kit.tuft(at, 0.3)
	kit.wire(from + Vector3.UP * 0.08, to + Vector3.UP * 0.08, height - 0.2)
	for y: float in [0.1, height - 0.12]:
		kit.box((from + to) * 0.5 + Vector3.UP * y, Vector3(run.length(), 0.03, 0.03), galvanised, &"", yaw, 0.0, Kind.METAL)
	for y: float in [height + 0.02, height + 0.12]:
		kit.box((from + to) * 0.5 + Vector3.UP * y, Vector3(run.length(), 0.012, 0.012), galvanised.darkened(0.3), &"", yaw, 0.0, Kind.METAL)


## A tuft of stiff coastal grass.
static func grass(kit: MapKit, at: Vector3, size: float) -> void:
	kit.tuft(at, size)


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
	# Rusted if it was painted a warm colour, weathered zinc if not.
	kit.surf = MapSurf.RUST if color.r > color.b else MapSurf.PAINT_CHIPPED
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
	# A nail head on every ridge near each edge.
	for i in count:
		for z: float in [-0.46, 0.0, 0.46]:
			kit.box_xf(xf.translated_local(Vector3(-width * 0.5 + step * (i + 0.45), 0.083, z * depth)), Vector3(0.028, 0.012, 0.028), STEEL, &"", 0.0, Kind.METAL)
	kit.surf = -1
	kit.collide_box(xf.translated_local(Vector3(0, 0.035, 0)), Vector3(width, 0.09, depth), &"metal")


## A tall lamp post with a warm lamp still lit from the night.
static func lamp(kit: MapKit, at: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	kit.cylinder(xf.translated_local(Vector3(0, 2.4, 0)), 0.09, 4.8, STEEL, &"metal", 8, Kind.METAL, 0.06)
	kit.box_xf(xf.translated_local(Vector3(0.4, 4.78, 0)), Vector3(0.9, 0.07, 0.07), STEEL, &"", 0.01, Kind.METAL)
	kit.box_xf(xf.translated_local(Vector3(0.85, 4.72, 0)), Vector3(0.42, 0.16, 0.24), GUN_BLACK, &"", 0.05, Kind.METAL)
	kit.box_xf(xf.translated_local(Vector3(0.85, 4.63, 0)), Vector3(0.3, 0.03, 0.17), Color("ffd79a"), &"", 0.0, Kind.GLOW)
	kit.box_xf(xf.translated_local(Vector3(0, 0.1, 0)), Vector3(0.34, 0.2, 0.34), DARK_CONCRETE, &"", 0.03)
	for x: float in [-0.12, 0.12]:
		for z: float in [-0.12, 0.12]:
			kit.cylinder(xf.translated_local(Vector3(x, 0.22, z)), 0.018, 0.05, RUST, &"", 6, Kind.METAL)
	junction(kit, xf.translated_local(Vector3(0, 1.25, 0.11)))
	cable(kit, xf * Vector3(0.02, 1.42, 0.11), xf * Vector3(0.05, 4.6, 0.08), 0.02)
	kit.contact(at, Vector2(0.2, 0.2), 0.0, 0.4, 0.2)


## A rubber cable hanging between two points.
static func cable(kit: MapKit, from: Vector3, to: Vector3, sag: float = 0.2, radius: float = 0.014) -> void:
	var last := from
	for i in range(1, 9):
		var t := i / 8.0
		var next := from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		tube(kit, last, next, radius, Color("1f2123"), 5)
		last = next


## A round bar from one point to another.
static func tube(kit: MapKit, from: Vector3, to: Vector3, radius: float, color: Color, sides: int = 14) -> void:
	var run := to - from
	var up := run.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.95 else Vector3.RIGHT).normalized()
	kit.cylinder(Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5), radius, run.length() + radius * 0.3, color, &"", sides, Kind.METAL)


## A pipe run through the given points, with flanges at the joints.
static func pipe(kit: MapKit, points: Array, radius: float, color: Color) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		tube(kit, a, b, radius, color)
		var way := (b - a).normalized()
		for at: Vector3 in [a + way * radius * 1.6, b - way * radius * 1.6]:
			tube(kit, at - way * radius * 0.25, at + way * radius * 0.25, radius * 1.4, color.darkened(0.25))


## A hand wheel on a short stem, facing the z axis of xf.
static func valve(kit: MapKit, xf: Transform3D, radius: float = 0.13) -> void:
	var red := Color("9a3b2c")
	tube(kit, xf.origin, xf * Vector3(0, 0, radius), radius * 0.18, STEEL, 8)
	var hub := xf * Vector3(0, 0, radius)
	for i in 14:
		var a := TAU * i / 14.0
		var b := TAU * (i + 1) / 14.0
		tube(kit, xf * Vector3(cos(a) * radius, sin(a) * radius, radius), xf * Vector3(cos(b) * radius, sin(b) * radius, radius), radius * 0.11, red, 6)
		if i % 3 == 0:
			tube(kit, hub, xf * Vector3(cos(a) * radius, sin(a) * radius, radius), radius * 0.07, red, 5)


## A grey electrical box with a lid, a label and glands, facing the z axis of xf.
static func junction(kit: MapKit, xf: Transform3D) -> void:
	var grey := Color("6f7472")
	kit.box_xf(xf, Vector3(0.24, 0.32, 0.11), grey, &"", 0.015, Kind.METAL)
	kit.box_xf(xf.translated_local(Vector3(0, 0, 0.062)), Vector3(0.2, 0.28, 0.012), grey.lightened(0.06), &"", 0.0, Kind.METAL)
	kit.box_xf(xf.translated_local(Vector3(0, 0.05, 0.07)), Vector3(0.09, 0.08, 0.004), Color("d8b23a"), &"", 0.0)
	for x: float in [-0.06, 0.06]:
		kit.cylinder(xf.translated_local(Vector3(x, -0.18, 0)), 0.02, 0.05, GUN_BLACK, &"", 8)


## A painted tin sign with our own words, bolted up and facing the z axis of xf.
static func sign_board(kit: MapKit, xf: Transform3D, lines: Array, width: float, height: float, back: Color = Color("8e2f22")) -> void:
	var pale := Color("ded8c6")
	kit.box_xf(xf, Vector3(width, height, 0.025), pale, &"", 0.0, Kind.METAL)
	kit.box_xf(xf.translated_local(Vector3(0, 0, 0.011)), Vector3(width - 0.06, height - 0.06, 0.008), back, &"", 0.0, Kind.METAL)
	var row := (height - 0.14) / lines.size()
	for i in lines.size():
		var line: String = lines[i]
		var tall := minf(row * (0.72 if i == 0 else 0.55), (width - 0.14) / maxf(line.length() * 0.93, 1.0))
		kit.text(xf.translated_local(Vector3(0, height * 0.5 - 0.07 - row * (i + 0.5), 0.02)), line, tall, pale, 0.18)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			kit.box_xf(xf.translated_local(Vector3(x * (width * 0.5 - 0.035), y * (height * 0.5 - 0.035), 0.02)), Vector3(0.022, 0.022, 0.012), STEEL, &"", 0.0, Kind.METAL)
