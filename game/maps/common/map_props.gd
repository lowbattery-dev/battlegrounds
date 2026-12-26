class_name MapProps
## Ready-made things for the maps, built from MapKit solids: containers, crates,
## barrels, sandbags, a truck, fences, stairs, roofs, grass.

const CONCRETE := Color("8b9296")
const DARK_CONCRETE := Color("5f666b")
const STEEL := Color("4a5258")
const BLUE := Color("3f6f8f")
const ORANGE := Color("a96c39")
const WOOD := Color("8e7b5e")
const DARK_WOOD := Color("665849")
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
			# Thinner than the middle size that casts a shadow, on purpose.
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
		kit.cylinder(xf.translated_local(Vector3(end + 0.005, 1.3, z)), 0.025, 2.4, STEEL, &"", 6, Kind.METAL)
		for y: float in [0.22, 0.95, 2.4]:
			kit.box_xf(xf.translated_local(Vector3(end - 0.02, y, z)), Vector3(0.07, 0.07, 0.13), frame, &"", 0.0, Kind.METAL)
		kit.box_xf(xf.translated_local(Vector3(end + 0.035, 1.12, z + 0.11 * signf(z))), Vector3(0.03, 0.04, 0.26), GUN_BLACK, &"", 0.0, Kind.METAL)
	# The gap between the two doors, and hinges at the outer edges.
	kit.box_xf(xf.translated_local(Vector3(end - 0.055, 1.3, 0)), Vector3(0.02, 2.32, 0.035), GUN_BLACK, &"", 0.0, Kind.METAL)
	for z: float in [-1.06, 1.06]:
		for y: float in [0.45, 1.1, 1.75, 2.3]:
			kit.box_xf(xf.translated_local(Vector3(end - 0.03, y, z)), Vector3(0.055, 0.16, 0.055), frame, &"", 0.0, Kind.METAL)
	# Corner castings.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			for y: float in [0.08, 2.53]:
				kit.box_xf(xf.translated_local(Vector3(x * (end - 0.07), y, z * 1.16)), Vector3(0.18, 0.17, 0.15), STEEL, &"", 0.02, Kind.METAL)
	# Stencilled owner and number.
	var face := xf.basis
	var code: String = ["box_a", "box_b", "box_c"][absi(int(at.x * 131.0 + at.z * 57.0)) % 3]
	kit.hang(code, Transform3D(face, xf * Vector3(length * 0.22, 2.12, 1.209)), 0.19)
	kit.hang(code, Transform3D(face * Basis(Vector3.UP, PI), xf * Vector3(-length * 0.22, 2.12, -1.209)), 0.19)
	kit.hang("max24", Transform3D(face * Basis(Vector3.UP, PI * 0.5), xf * Vector3(end + 0.04, 2.05, -0.52)), 0.1)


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
	var count := maxi(1, roundi(length / 0.52))
	var step := length / count
	var along := run / length
	for row in rows:
		var shift := 0.5 if row % 2 == 1 else 0.0
		for i in count - (row % 2):
			var at := from + along * (step * (i + 0.5 + shift)) + Vector3.UP * (row * 0.195 + 0.11)
			at += basis.z * sin(i * 8.3 + row * 2.9) * 0.022
			var tilt := Basis(Vector3.UP, sin(i * 12.9 + row * 4.1) * 0.13) * Basis(Vector3.RIGHT, sin(i * 5.1 + row) * 0.09) * Basis(Vector3.FORWARD, sin(i * 3.3 + row * 7.0) * 0.045)
			# Some bags are newer, some faded, some dark with damp.
			var mix := absf(sin(i * 3.7 + row * 9.3 + from.x + from.z * 0.7))
			var tone := Color("cdb98c").lerp(Color("9a9270"), mix)
			if int(mix * 17.0) % 5 == 0:
				tone = Color("8a7a58")
			# Mouths turn outward at both ends of the wall.
			var flip := Basis(Vector3.UP, PI if i == 0 else 0.0)
			kit.pillow(Transform3D(basis * tilt * flip, at), Vector3(step * 1.1, 0.255, 0.44), tone)
	var height := rows * 0.2 + 0.03
	var middle := (from + to) * 0.5
	kit.shadow_box(Transform3D(basis, middle + Vector3.UP * (height - 0.07) * 0.5), Vector3(length * 0.97, height - 0.07, 0.34))
	kit.collide_box(Transform3D(basis, middle + Vector3.UP * height * 0.5), Vector3(length, height, 0.4), &"dirt")
	kit.contact(middle, Vector2(length, 0.42), yaw, 0.45, 0.35)


## A parked six-wheel army truck, its nose along -x before turning. The model is made by
## art/world/build_truck.py; the colliders are here.
static func truck(kit: MapKit, at: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	var paint := Color("555c41")
	var paints := {
		"paint": [paint, MapSurf.PAINT_CHIPPED], "paint_dark": [paint.darkened(0.28), MapSurf.PAINT_CHIPPED],
		"chassis": [Color("2a2b28"), MapSurf.STEEL], "steel": [Color("6a6c68"), MapSurf.STEEL],
		"rim": [paint.darkened(0.1), MapSurf.PAINT], "rubber": [Color("262625"), MapSurf.ASPHALT],
		"glass": [Color("1c252b"), MapSurf.SMOOTH], "seal": [Color("161715"), MapSurf.SMOOTH],
		"lens": [Color("c9cbbd"), MapSurf.SMOOTH], "amber": [Color("b0731f"), MapSurf.SMOOTH], "red": [Color("7e2a20"), MapSurf.SMOOTH],
		"rust": [Color("5e4433"), MapSurf.RUST], "canvas": [Color("77725a"), MapSurf.SACK],
		"canvas_dark": [Color("59553f"), MapSurf.SACK], "strap": [Color("3d3a2c"), MapSurf.SACK],
	}
	kit.solid_model("res://art/world/props/truck.glb", xf, paints, 1.05)
	var jerry := MapModels.size("jerrycan")
	kit.model("jerrycan", xf * Transform3D(Basis.from_scale(Vector3.ONE * (0.46 / jerry.y)), Vector3(0.42, 0.66, -1.12)))
	for side: float in [-1.0, 1.0]:
		var flat := Basis(Vector3.UP, 0.0 if side > 0.0 else PI)
		kit.hang("truck_no", Transform3D(xf.basis * flat, xf * Vector3(-1.75, 1.42, side * 1.148)), 0.15)
	kit.hang("truck_no", Transform3D(xf.basis * Basis(Vector3.UP, PI * 0.5), xf * Vector3(3.19, 1.44, 0.63)), 0.13)
	# Its shadow, from a few plain blocks: cab, bonnet, load and wheels.
	for part: Array in [[Vector3(-1.75, 1.67, 0), Vector3(1.45, 1.45, 2.2)], [Vector3(-3.0, 1.35, 0), Vector3(0.9, 0.7, 1.4)],
			[Vector3(1.3, 1.95, 0), Vector3(3.6, 1.6, 2.28)], [Vector3(1.82, 0.5, -1.0), Vector3(2.2, 0.85, 0.34)],
			[Vector3(1.82, 0.5, 1.0), Vector3(2.2, 0.85, 0.34)], [Vector3(-2.55, 0.5, -1.0), Vector3(0.9, 0.85, 0.34)],
			[Vector3(-2.55, 0.5, 1.0), Vector3(0.9, 0.85, 0.34)]]:
		kit.shadow_box(xf.translated_local(part[0]), part[1])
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
			# The underside is dull zinc: smooth, and pale enough to be read in the shade.
			var outside := kit.surf
			kit.surf = MapSurf.PAINT
			kit.polygon(face, xf * Vector3((a.x + b.x) * 0.5, 1.0, 0), Color("9a9c94").darkened(0.12 * absf(sin(i * 3.1))), Kind.MATTE)
			kit.surf = outside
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


## A printed tin sign from MapSigns, bolted up and facing the z axis of xf.
static func sign_board(kit: MapKit, xf: Transform3D, name: String, height: float) -> void:
	kit.board(name, xf, height, Color("8a877c"), &"", 0.02)
