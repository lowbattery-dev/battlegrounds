class_name DrydockKit
extends MapKit
## MapKit with the few things a yard needs: walls with doors and windows, edges people cannot pass,
## and lamps that are written into the baked light.

const Props := preload("res://maps/common/map_props.gd")
var lamps: Array = []
## Every piece of lettering asked for: place, words, height of the capitals, colour.
var words: Array = []
## For small things and things under roofs: the same kind of kit, casting no shadows.
var fine: DrydockKit


## A wall from one spot on the floor to another. Each opening is [distance along, width, sill, head].
func wall(from: Vector3, to: Vector3, height: float, thick: float, openings: Array, color: Color,
		surface: StringName = &"concrete") -> void:
	var run := to - from
	var length := run.length()
	var along := run / length
	var yaw := rad_to_deg(atan2(-run.z, run.x))
	var cursor := 0.0
	openings.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for hole: Array in openings:
		var start: float = hole[0] - hole[1] * 0.5
		var end: float = hole[0] + hole[1] * 0.5
		_piece(from, along, cursor, start, 0.0, height, thick, color, surface, yaw)
		_piece(from, along, start, end, 0.0, hole[2], thick, color, surface, yaw)
		_piece(from, along, start, end, hole[3], height, thick, color, surface, yaw)
		_frame(from, along, hole, thick, yaw)
		cursor = end
	_piece(from, along, cursor, length, 0.0, height, thick, color, surface, yaw)


func _piece(from: Vector3, along: Vector3, start: float, end: float, low: float, high: float, thick: float,
		color: Color, surface: StringName, yaw: float) -> void:
	if end - start < 0.02 or high - low < 0.02:
		return
	var at := from + along * (start + end) * 0.5 + Vector3.UP * (low + high) * 0.5
	box(at, Vector3(end - start, high - low, thick), color, surface, yaw, 0.02)


## Painted timber round a door or window, so openings read from a distance.
func _frame(from: Vector3, along: Vector3, hole: Array, thick: float, yaw: float) -> void:
	var trim := Color("6f573d")
	var middle: Vector3 = from + along * hole[0]
	var sill: float = hole[2]
	var head: float = hole[3]
	for side: float in [-0.5, 0.5]:
		box(middle + along * (hole[1] * side) + Vector3.UP * (sill + head) * 0.5,
				Vector3(0.09, head - sill, thick + 0.06), trim, &"", yaw, 0.0)
	box(middle + Vector3.UP * head, Vector3(hole[1] + 0.09, 0.09, thick + 0.07), trim, &"", yaw, 0.0)
	if sill > 0.1:
		box(middle + Vector3.UP * sill, Vector3(hole[1] + 0.16, 0.07, thick + 0.14), trim, &"", yaw, 0.0)


## Keeps people (not bullets) out of a box of air.
func fence_off(centre: Vector3, size: Vector3) -> void:
	collide_people(Transform3D(Basis.IDENTITY, centre), size)


## A glowing shade with a lamp baked into the light below it.
func lamp(at: Vector3, color: Color = Color("ffb060"), reach: float = 6.0, strength: float = 1.0) -> void:
	box(at + Vector3.UP * 0.07, Vector3(0.34, 0.08, 0.22), Color("24282b"), &"", 0.0, 0.01, Kind.METAL)
	box(at, Vector3(0.22, 0.05, 0.14), Color("ffe2b0"), &"", 0.0, 0.0, Kind.GLOW)
	lamps.append([at + Vector3.DOWN * 0.12, color, reach, strength])


## Army crates nailed up from boards, stacked to fill a space. at is the middle of the underside.
func crate_stack(at: Vector3, size: Vector3, yaw: float = 0.0, color: Color = Color("9a7a54")) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	collide_box(xf.translated_local(Vector3.UP * size.y * 0.5), size, &"wood")
	if at.y < 0.06:
		contact(at, Vector2(size.x, size.z), deg_to_rad(yaw), 0.45, 0.35)
	var rows := maxi(1, roundi(size.y / 0.55))
	var tall := size.y / rows
	for r in rows:
		# Each tier sits a little askew, as a fork lift leaves them.
		var shift := Vector3(sin(r * 7.1 + at.x) * 0.02, tall * (r + 0.5), sin(r * 3.3 + at.z) * 0.02)
		box_xf(xf.translated_local(shift), Vector3(size.x - 0.04, tall - 0.035, size.z - 0.04), color.darkened(0.06 * (r % 2)), &"", 0.0)
		for side: float in [-1.0, 1.0]:
			for x: float in [-0.36, 0.36]:
				box_xf(xf.translated_local(shift + Vector3(x * size.x, 0, side * (size.z * 0.5 - 0.01))),
						Vector3(0.09, tall - 0.03, 0.025), color.darkened(0.28), &"", 0.0)
			box_xf(xf.translated_local(shift + Vector3(side * (size.x * 0.5 - 0.01), 0, 0)),
					Vector3(0.025, 0.09, size.z - 0.1), color.darkened(0.28), &"", 0.0)


## A shipping container, drawn lightly, that cannot be stood on.
func container(at: Vector3, yaw: float, color: Color, length: float = 6.0, high: int = 1) -> void:
	for i in high:
		_one_container(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw + i * 3.0)), at + Vector3.UP * (2.6 * i)), color.darkened(0.12 * i), length)
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	contact(at, Vector2(length, 2.44), deg_to_rad(yaw), 0.5, 0.55)
	collide_people(Transform3D(turn, at + Vector3.UP * (2.6 * high + 2.0)), Vector3(length, 4.0, 2.44))


func _one_container(xf: Transform3D, color: Color, length: float) -> void:
	var frame := color.darkened(0.3)
	var end := length * 0.5
	box_xf(xf.translated_local(Vector3(0, 1.3, 0)), Vector3(length - 0.12, 2.5, 2.32), color, &"", 0.0, Kind.METAL)
	collide_box(xf.translated_local(Vector3(0, 1.3, 0)), Vector3(length, 2.6, 2.44), &"metal")
	for i in int((length - 0.4) / 0.5):
		for side: float in [-1.0, 1.0]:
			box_xf(xf.translated_local(Vector3(-end + 0.42 + i * 0.5, 1.3, side * 1.17)), Vector3(0.22, 2.28, 0.06), color.lightened(0.04), &"", 0.0, Kind.METAL)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			box_xf(xf.translated_local(Vector3(x * (end - 0.08), 1.3, z * 1.16)), Vector3(0.16, 2.62, 0.16), frame, &"", 0.0, Kind.METAL)
	for y: float in [0.08, 2.53]:
		for z: float in [-1.0, 1.0]:
			box_xf(xf.translated_local(Vector3(0, y, z * 1.17)), Vector3(length - 0.3, 0.14, 0.11), frame, &"", 0.0, Kind.METAL)
		box_xf(xf.translated_local(Vector3(-end + 0.05, y, 0)), Vector3(0.1, 0.14, 2.2), frame, &"", 0.0, Kind.METAL)
		box_xf(xf.translated_local(Vector3(end - 0.05, y, 0)), Vector3(0.1, 0.14, 2.2), frame, &"", 0.0, Kind.METAL)
	for z: float in [-0.75, -0.3, 0.3, 0.75]:
		box_xf(xf.translated_local(Vector3(end - 0.03, 1.3, z)), Vector3(0.04, 2.36, 0.045), Color("4a5258"), &"", 0.0, Kind.METAL)
		box_xf(xf.translated_local(Vector3(end, 1.12, z)), Vector3(0.03, 0.04, 0.24), Color("24282b"), &"", 0.0, Kind.METAL)
	var code := "BGU %04d %d" % [absi(int(xf.origin.x * 131.0 + xf.origin.z * 57.0)) % 10000, absi(int(xf.origin.x + xf.origin.z)) % 9]
	text(Transform3D(xf.basis, xf * Vector3(length * 0.22, 2.12, 1.215)), code, 0.16, Color("cfcabb"), 0.17)
	text(Transform3D(xf.basis * Basis(Vector3.UP, PI), xf * Vector3(-length * 0.22, 2.12, -1.215)), code, 0.16, Color("cfcabb"), 0.17)


## With the drawing already kept, only the colliders are left to add.
func finish() -> void:
	if not _skip:
		super()
		return
	for surface: StringName in _bodies:
		add_child(_bodies[surface])
	_bodies.clear()


## Small bevels cost four times the triangles of the box and cannot be seen on small things.
func box_xf(xf: Transform3D, size: Vector3, color: Color, surface: StringName = &"",
		chamfer: float = 0.04, kind: Kind = Kind.MATTE) -> void:
	# Only big things throw shadows worth their cost.
	var longest := maxf(size.x, maxf(size.y, size.z))
	if fine and (longest < 1.0 or size.x + size.y + size.z - longest - minf(size.x, minf(size.y, size.z)) < 0.14):
		fine.box_xf(xf, size, color, surface, chamfer, kind)
		return
	super(xf, size, color, surface, chamfer if minf(size.x, minf(size.y, size.z)) >= 0.3 else 0.0, kind)


## Thin rods get fewer sides.
func cylinder(xf: Transform3D, radius: float, height: float, color: Color, surface: StringName = &"",
		sides: int = 10, kind: Kind = Kind.MATTE, top_radius: float = -1.0) -> void:
	if fine and radius < 0.16:
		fine.cylinder(xf, radius, height, color, surface, sides, kind, top_radius)
		return
	super(xf, radius, height, color, surface, mini(sides, 6) if radius < 0.1 else mini(sides, 14), kind, top_radius)


## Lettering sprayed or printed on something, read from the z side of xf. The words are only noted
## here; drydock_signs.gd draws them all from one picture, in the game's own lettering.
func text(xf: Transform3D, string: String, height: float, color: Color, _stroke: float = 0.0) -> void:
	words.append([xf, string, height, color])


## A painted tin sign with our own words, bolted up and facing the z axis of xf.
func sign_board(xf: Transform3D, lines: Array, width: float, height: float, back: Color = Color("8e2f22")) -> void:
	var pale := Color("ded8c6")
	box_xf(xf, Vector3(width, height, 0.025), pale, &"", 0.0, Kind.METAL)
	box_xf(xf.translated_local(Vector3(0, 0, 0.011)), Vector3(width - 0.06, height - 0.06, 0.008), back, &"", 0.0, Kind.METAL)
	var row := (height - 0.14) / lines.size()
	for i in lines.size():
		var line: String = lines[i]
		var tall := minf(row * (0.8 if i == 0 else 0.62), (width - 0.14) / maxf(line.length() * 0.6, 1.0))
		text(xf.translated_local(Vector3(0, height * 0.5 - 0.07 - row * (i + 0.5), 0.02)), line, tall, pale)


func paint(xf: Transform3D, size: Vector2, color: Color, kind: Kind = Kind.MATTE) -> void:
	if fine:
		fine.paint(xf, size, color, kind)
		return
	super(xf, size, color, kind)


## A drum with two rolled hoops.
func drum(at: Vector3, color: Color) -> void:
	var middle := Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.45)
	cylinder(middle, 0.3, 0.9, color.darkened(0.15), &"metal", 12, Kind.METAL)
	for y: float in [0.55]:
		cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * y), 0.315, 0.035, color.darkened(0.35), &"", 12, Kind.METAL)
	contact(at, Vector2(0.45, 0.45), 0.4, 0.45, 0.25)


## A roof of ridged sheets, the same worn zinc above and below; ridges run along z.
func sheet_roof(centre: Vector3, width: float, depth: float, color: Color) -> void:
	collide_box(Transform3D(Basis.IDENTITY, centre + Vector3.UP * 0.035), Vector3(width, 0.09, depth), &"metal")
	if _skip:
		return
	# Bare faces wear whatever layer was set last, so say which.
	_layer = MapSurf.CORRUGATED
	var count := maxi(1, int(width / 0.34))
	var step := width / count
	for i in count:
		var x := centre.x - width * 0.5 + step * i
		var tone := color.darkened(0.14 * absf(sin(i * 7.77 + centre.x)))
		var profile := [Vector2(x, 0.0), Vector2(x + step * 0.35, 0.07), Vector2(x + step * 0.65, 0.07), Vector2(x + step, 0.0)]
		for n in 3:
			var a: Vector2 = profile[n]
			var b: Vector2 = profile[n + 1]
			var face := PackedVector3Array([Vector3(a.x, centre.y + a.y, centre.z - depth * 0.5), Vector3(b.x, centre.y + b.y, centre.z - depth * 0.5),
					Vector3(b.x, centre.y + b.y, centre.z + depth * 0.5), Vector3(a.x, centre.y + a.y, centre.z + depth * 0.5)])
			polygon(face.duplicate(), Vector3((a.x + b.x) * 0.5, centre.y - 1.0, centre.z), tone, Kind.MATTE)
			polygon(face, Vector3((a.x + b.x) * 0.5, centre.y + 1.0, centre.z), Color("8c8f86").darkened(0.1 * absf(sin(i * 3.1))), Kind.MATTE)
