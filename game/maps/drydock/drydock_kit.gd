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
## While set, nothing goes to the small-things kit: parts of the skyline must never be culled.
var keep := false
## What the walls now being built show outside: [layer, colour]; empty, the same as inside.
var skin: Array = []
## Painted lower half of the walls now being built, and a point inside that room (alpha 0: none).
var dado := Color(0, 0, 0, 0)
var room := Vector3.ZERO

const DADO := 1.15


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
	var floor_y := from.y
	if not skin.is_empty():
		var away := along.cross(Vector3.UP)
		away *= -signf(away.dot(room - from))
		var worn := surf
		surf = skin[0]
		box(at + away * (thick * 0.5 + 0.006), Vector3(end - start, high - low, 0.012), skin[1], &"", yaw, 0.0)
		surf = worn
	if dado.a > 0.0 and low < DADO:
		var out := along.cross(Vector3.UP)
		out *= signf(out.dot(room - from))
		var foot := from + along * (start + end) * 0.5 + out * (thick * 0.5 + 0.006)
		var top := minf(high, DADO)
		var was := surf
		surf = MapSurf.SMOOTH
		box(Vector3(foot.x, floor_y + (low + top) * 0.5, foot.z), Vector3(end - start, top - low, 0.012), dado, &"", yaw, 0.0)
		if top >= DADO:
			box(Vector3(foot.x, floor_y + DADO + 0.03, foot.z), Vector3(end - start, 0.05, 0.016), dado.darkened(0.45), &"", yaw, 0.0)
		surf = was


## Painted timber round a door or window, so openings read from a distance.
func _frame(from: Vector3, along: Vector3, hole: Array, thick: float, yaw: float) -> void:
	var trim := Color("584a3c")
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


## A printed sheet: one of the sixteen on drydock_surf's paper layer, facing the z axis of xf.
func sheet(xf: Transform3D, size: Vector2, cell: int) -> void:
	if fine and not keep:
		fine.sheet(xf, size, cell)
		return
	if _skip:
		return
	var h := size * 0.5
	var from := Vector2(cell % 4, (cell / 4) % 4) * 0.25 + Vector2(0.008, 0.008)
	var span := Vector2(0.234, 0.234)
	_layer = DrydockSurf.PAPER
	_top = 1000.0
	_foot = -1000.0
	_mark = 0.0
	var batch := _batch(Group.PLAIN, xf.origin)
	var normal := xf.basis.z.normalized()
	var across := xf.basis.x.normalized()
	var corners := [[Vector2(-1, 1), Vector2(0, 0)], [Vector2(1, 1), Vector2(1, 0)], [Vector2(1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2(0, 1)]]
	for i: int in [0, 1, 2, 0, 2, 3]:
		var corner: Vector2 = corners[i][0]
		_vertex(batch, xf * Vector3(corner.x * h.x, corner.y * h.y, 0), normal, Color(0.82, 0.8, 0.76), from + (corners[i][1] as Vector2) * span, across)
	_done()


## A lamp one can see, with its light baked in under it: two tubes in a tray, or an enamel shade
## hung on a chain from "ceiling".
func lamp(at: Vector3, color: Color = Color("ffb060"), reach: float = 6.0, strength: float = 1.0,
		ceiling: float = 0.0) -> void:
	lamps.append([at + Vector3.DOWN * 0.12, color, reach, strength])
	var was := keep
	keep = true
	if ceiling > 0.0:
		var scale := 0.62
		var foot := Vector3(at.x, minf(at.y - 0.12, ceiling - MapModels.size("yd_hanging_lamp").y * scale), at.z)
		model("yd_hanging_lamp", Transform3D(Basis.from_scale(Vector3.ONE * scale), foot), Color(0.2, 0.24, 0.22))
		box(foot + Vector3.UP * 0.07, Vector3(0.15, 0.04, 0.15), Color("fff0cc"), &"", 0.0, 0.0, Kind.GLOW)
	else:
		box(at + Vector3.UP * 0.07, Vector3(1.04, 0.05, 0.26), Color("8c8f7e"), &"", 0.0, 0.0, Kind.METAL)
		for z: float in [-0.07, 0.07]:
			box(at + Vector3(0, 0.02, z), Vector3(0.92, 0.035, 0.045), Color("fff4de"), &"", 0.0, 0.0, Kind.GLOW)
		for x: float in [-0.49, 0.49]:
			box(at + Vector3(x, 0.028, 0), Vector3(0.05, 0.065, 0.22), Color("4a5258"), &"", 0.0, 0.0, Kind.METAL)
	keep = was


## Army crates nailed up from boards, stacked to fill a space. at is the middle of the underside.
func crate_stack(at: Vector3, size: Vector3, yaw: float = 0.0, color: Color = Color("9a7a54")) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	collide_box(xf.translated_local(Vector3.UP * size.y * 0.5), size, &"wood")
	if at.y < 0.06:
		contact(at, Vector2(size.x, size.z), deg_to_rad(yaw), 0.45, 0.35)
	var real := MapModels.size("yd_crate")
	shadow_box(xf.translated_local(Vector3.UP * size.y * 0.5), size * 0.96)
	# As many as fill the space at the size such a box really is: handles and boards stay true.
	var rows := maxi(1, roundi(size.y / 0.42))
	var across := size.z > size.x * 1.05
	var long := size.z if across else size.x
	var deep := size.x if across else size.z
	var along := maxi(1, roundi(long / real.x))
	var lines := maxi(1, roundi(deep / real.z))
	var cell := Vector3(long / along, size.y / rows, deep / lines)
	var face := Basis(Vector3.UP, deg_to_rad(yaw + (90.0 if across else 0.0)))
	# Weathered pine or faded army green, whichever the colour asked for is nearer.
	var paint := Color(0.86, 0.82, 0.76) if color.r > color.g else Color(0.72, 0.82, 0.7)
	for r in rows:
		for i in along:
			for k in lines:
				# Those shut in by their neighbours are never seen.
				if r < rows - 1 and k > 0 and k < lines - 1 and i > 0 and i < along - 1:
					continue
				var chance := fposmod(sin((r * 7.0 + i * 3.0 + k * 5.0 + at.x * 1.7 + at.z) * 12.9) * 43758.5, 1.0)
				# Each sits a little askew, as a fork lift leaves them.
				var local := Vector3(-long * 0.5 + cell.x * (i + 0.5) + (chance - 0.5) * 0.05, r * cell.y,
						-deep * 0.5 + cell.z * (k + 0.5) + (fposmod(chance * 7.0, 1.0) - 0.5) * 0.05)
				var turn := Basis(Vector3.UP, (PI if chance > 0.5 else 0.0) + (fposmod(chance * 13.0, 1.0) - 0.5) * 0.07)
				var scale := Vector3(cell.x * 0.985 / real.x, cell.y * 0.995 / real.y, cell.z * 0.97 / real.z)
				var tone := paint * (0.75 + 0.45 * fposmod(chance * 3.0, 1.0))
				tone.a = 1.0
				model("yd_crate", Transform3D(face * turn * Basis.from_scale(scale), at + face * local), tone)
				if chance > 0.82 and (k == 0 or k == lines - 1):
					var out_z := -1.0 if k == 0 else 1.0
					var side := face * Basis(Vector3.UP, PI if out_z < 0.0 else 0.0)
					text(Transform3D(side, at + face * (local + Vector3(0, cell.y * 0.5, out_z * (cell.z * 0.5 + 0.004)))),
							["KEEP DRY", "TESSALY YARD", "LOT 27"][i % 3], 0.06, Color("2b281f"))


## A shipping container that cannot be stood on: real corrugated steel, door end and castings.
func container(at: Vector3, yaw: float, color: Color, length: float = 6.0, high: int = 1) -> void:
	for i in high:
		_one_container(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw + i * 3.0)), at + Vector3.UP * (2.6 * i)), color.darkened(0.12 * i), length)
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	contact(at, Vector2(length, 2.44), deg_to_rad(yaw), 0.5, 0.55)
	collide_people(Transform3D(turn, at + Vector3.UP * (2.6 * high + 2.0)), Vector3(length, 4.0, 2.44))


func _one_container(xf: Transform3D, color: Color, length: float) -> void:
	collide_box(xf.translated_local(Vector3(0, 1.3, 0)), Vector3(length, 2.6, 2.44), &"metal")
	var seed := absi(int(xf.origin.x * 131.0 + xf.origin.z * 57.0 + xf.origin.y * 17.0))
	var frame := color.darkened(0.28)
	var end := length * 0.5
	var was := surf
	# Smooth paint: the wear is put on corner by corner, so no two faces carry the same blots.
	surf = MapSurf.SMOOTH
	for z: float in [-1.0, 1.0]:
		_corrugated_face(xf * Transform3D(Basis(Vector3.UP, 0.0 if z > 0.0 else PI), Vector3(0, 0, z * 1.212)),
				length - 0.3, color, seed + int(z) * 7)
	_corrugated_face(xf * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-end + 0.012, 0, 0)), 2.14, color, seed + 3)
	_door_end(xf.translated_local(Vector3(end - 0.04, 0, 0)), color, seed)
	_container_roof(xf, color, length, seed)
	# Its shadow and its floor are one plain box inside the sheets.
	shadow_box(xf.translated_local(Vector3(0, 1.3, 0)), Vector3(length - 0.1, 2.56, 2.3))
	box_xf(xf.translated_local(Vector3(0, 0.1, 0)), Vector3(length - 0.3, 0.06, 2.3), frame.darkened(0.3), &"", 0.0)
	keep = true
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			box_xf(xf.translated_local(Vector3(x * (end - 0.08), 1.3, z * 1.155)), Vector3(0.14, 2.3, 0.14), frame, &"", 0.0, Kind.METAL)
			for y: float in [0.07, 2.53]:
				# Corner castings with their slots, where the crane takes hold.
				var cast := xf.translated_local(Vector3(x * (end - 0.085), y, z * 1.16))
				box_xf(cast, Vector3(0.19, 0.14, 0.17), frame.darkened(0.25), &"", 0.0, Kind.METAL)
				box_xf(cast.translated_local(Vector3(0, 0, z * 0.087)), Vector3(0.09, 0.06, 0.006), Color("17191a"), &"", 0.0)
				box_xf(cast.translated_local(Vector3(x * 0.097, 0, 0)), Vector3(0.006, 0.07, 0.07), Color("17191a"), &"", 0.0)
	for z: float in [-1.0, 1.0]:
		# Rails: the bottom one rusts where the water sits.
		box_xf(xf.translated_local(Vector3(0, 0.085, z * 1.17)), Vector3(length - 0.34, 0.16, 0.1), frame.lerp(Color("6e4630"), 0.55), &"", 0.0, Kind.METAL)
		box_xf(xf.translated_local(Vector3(0, 2.54, z * 1.175)), Vector3(length - 0.34, 0.11, 0.09), frame, &"", 0.0, Kind.METAL)
		if length > 4.0:
			# Fork pockets.
			for x: float in [-1.0, 1.0]:
				box_xf(xf.translated_local(Vector3(x, 0.08, z * 1.222)), Vector3(0.36, 0.11, 0.006), Color("17191a"), &"", 0.0)
	for y: float in [0.085, 2.54]:
		for x: float in [-1.0, 1.0]:
			box_xf(xf.translated_local(Vector3(x * (end - 0.06), y, 0)), Vector3(0.1, 0.13, 2.18), frame, &"", 0.0, Kind.METAL)
	keep = false
	surf = was
	var owners: Array[String] = ["TESSALY LINE", "NORTHMARK", "KORVA FREIGHT", "BALTIC ORE CO"]
	var code := "BGU %04d %d" % [seed % 10000, seed % 9]
	for z: float in [-1.0, 1.0]:
		var side := xf.basis * Basis(Vector3.UP, 0.0 if z > 0.0 else PI)
		var at := xf * Vector3(z * length * 0.22, 2.12, z * 1.222)
		text(Transform3D(side, at), code, 0.15, Color("cfcabb"))
		if seed % 4 != 3:
			text(Transform3D(side, xf * Vector3(-z * length * 0.12, 1.55, z * 1.222)), owners[seed % 4], 0.34, Color("bdb8a8"))


## One long side: trapezoid corrugations, 30 cm from rib to rib and 45 mm deep, faded at the top,
## rusting from the bottom rail up and down the odd seam, with a dent here and there.
func _corrugated_face(xf: Transform3D, wide: float, color: Color, seed: int) -> void:
	if _skip:
		return
	var periods := maxi(1, roundi(wide / 0.34))
	var pitch := wide / periods
	var random := RandomNumberGenerator.new()
	random.seed = seed
	var wear := 0.5 + random.randf()
	var rusted := Color("6e4630")
	var profile: Array[Vector2] = []
	for i in periods:
		var x := -wide * 0.5 + pitch * i
		profile.append_array([Vector2(x, 0.0), Vector2(x + pitch * 0.34, 0.0), Vector2(x + pitch * 0.5, -0.045), Vector2(x + pitch * 0.84, -0.045)])
	profile.append(Vector2(wide * 0.5, 0.0))
	var heights: Array[float] = [0.16, 0.3 + 0.3 * random.randf(), 2.49]
	var dent := Vector2(random.randf_range(-wide * 0.4, wide * 0.4), random.randf_range(0.5, 1.7))
	var dented := random.randf() < 0.6
	var columns: Array = []
	for i in profile.size():
		var p := profile[i]
		var seam := 1.0 if random.randf() < 0.035 * wear else 0.0
		var rise := random.randf()
		var points := PackedVector3Array()
		var tones := PackedColorArray()
		for k in heights.size():
			var y := heights[k]
			if k == 1:
				y += 0.2 * rise * wear
			var z := p.y
			if dented:
				z -= 0.035 * maxf(1.0 - Vector2(p.x - dent.x, y - dent.y).length() / 0.45, 0.0)
			points.append(Vector3(p.x, y, z))
			# The rib flanks are a shade apart, so the ribs read even in flat light.
			var tone := color.lightened(0.05) if p.y == 0.0 else color.darkened(0.14)
			if k == 2:
				tone = tone.lerp(Color(0.62, 0.62, 0.6), 0.09 * wear)
			if k == 0:
				tone = tone.lerp(rusted, 0.85)
			elif k == 1:
				tone = tone.lerp(rusted, 0.45 * rise * wear)
			if seam > 0.0:
				tone = tone.lerp(rusted, 0.55 if k > 1 else 0.8)
			tones.append(_vary(tone, 0.6))
		columns.append([points, tones])
	_layer = surf
	_top = xf.origin.y + 2.5
	_foot = xf.origin.y
	_plain = true
	var batch := _batch(Group.WORLD, xf.origin)
	for i in columns.size() - 1:
		var a: PackedVector3Array = columns[i][0]
		var b: PackedVector3Array = columns[i + 1][0]
		var ca: PackedColorArray = columns[i][1]
		var cb: PackedColorArray = columns[i + 1][1]
		var run := Vector3(b[0].x - a[0].x, 0.0, b[0].z - a[0].z).normalized()
		var normal := (xf.basis * Vector3(-run.z, 0.0, run.x)).normalized()
		var along := (xf.basis * run).normalized()
		for k in a.size() - 1:
			var quad := [[a[k], ca[k]], [a[k + 1], ca[k + 1]], [b[k + 1], cb[k + 1]], [b[k], cb[k]]]
			for n: int in [0, 1, 2, 0, 2, 3]:
				var v: Vector3 = quad[n][0]
				_vertex(batch, xf * v, normal, quad[n][1], Vector2(v.x, -v.y) * 0.5, along)
	_done()


## The doors: two leaves with their gaskets, four locking bars with keepers and handles,
## hinges and the safety plate.
func _door_end(xf: Transform3D, color: Color, seed: int) -> void:
	var bar := Color("8a8d88") if seed % 3 == 0 else color.darkened(0.2)
	keep = true
	for side: float in [-1.0, 1.0]:
		box_xf(xf.translated_local(Vector3(0, 1.31, side * 0.545)), Vector3(0.05, 2.3, 1.05), color.darkened(0.04 + 0.05 * float(seed % 2)), &"", 0.0, Kind.METAL)
		for y: float in [0.22, 2.4]:
			box_xf(xf.translated_local(Vector3(0.03, y, side * 0.545)), Vector3(0.012, 0.09, 0.98), color.darkened(0.14), &"", 0.0, Kind.METAL)
		for z: float in [0.015, 1.075]:
			box_xf(xf.translated_local(Vector3(0.028, 1.31, side * z)), Vector3(0.012, 2.28, 0.022), Color("17191a"), &"", 0.0)
		for y: float in [0.45, 1.05, 1.65, 2.2]:
			box_xf(xf.translated_local(Vector3(0.04, y, side * 1.085)), Vector3(0.035, 0.16, 0.05), color.darkened(0.45), &"", 0.0, Kind.METAL)
	for z: float in [-0.78, -0.3, 0.3, 0.78]:
		cylinder(xf.translated_local(Vector3(0.055, 1.31, z)), 0.018, 2.4, bar, &"", 6, Kind.METAL)
		for y: float in [0.16, 2.46]:
			box_xf(xf.translated_local(Vector3(0.055, y, z)), Vector3(0.05, 0.08, 0.08), Color("3a3d3e"), &"", 0.0, Kind.METAL)
		box_xf(xf.translated_local(Vector3(0.078, 1.12, z + 0.13 * signf(z))), Vector3(0.018, 0.035, 0.3), Color("2b2e30"), &"", 0.0, Kind.METAL)
	# The plate every box carries.
	box_xf(xf.translated_local(Vector3(0.034, 0.82, -0.54)), Vector3(0.008, 0.22, 0.34), Color("b9b6aa"), &"", 0.0, Kind.METAL)
	keep = false
	var face := xf.basis * Basis(Vector3.UP, PI * 0.5)
	for i in 3:
		text(Transform3D(face, xf * Vector3(0.042, 0.88 - i * 0.06, -0.54)), ["CSC SAFETY APPROVAL", "MAX GROSS 30480 KG", "TARE 2200 KG"][i], 0.022, Color("22262a"))
	text(Transform3D(face, xf * Vector3(0.033, 2.02, -0.52)), "BGU %04d %d" % [seed % 10000, seed % 9], 0.11, Color("cfcabb"))


## The roof: flat sheet with pressed ribs across it, seen from the upper floor.
func _container_roof(xf: Transform3D, color: Color, length: float, seed: int) -> void:
	var tone := color.lerp(Color("7a756a"), 0.25)
	box_xf(xf.translated_local(Vector3(0, 2.555, 0)), Vector3(length - 0.2, 0.03, 2.26), tone, &"", 0.0)
	var count := int((length - 0.4) / 0.6)
	for i in count:
		var x := -length * 0.5 + 0.45 + i * 0.6
		box_xf(xf.translated_local(Vector3(x, 2.585, 0)), Vector3(0.22, 0.03, 2.14), tone.lightened(0.05 * float((i + seed) % 2)), &"", 0.0)


## MapKit lays the soft shade of a box that reaches below the ground at ground level, which over
## the open dock would hang in the air as a dark pane.
func contact(at: Vector3, size: Vector2, yaw_radians: float = 0.0, strength: float = 0.4, spread: float = 0.4) -> void:
	if at.y == 0.0 and Rect2(-16.0, -8.0, 32.0, 14.0).has_point(Vector2(at.x, at.z)):
		return
	super(at, size, yaw_radians, strength, spread)


## With the drawing already kept, only the colliders are left to add.
func finish() -> void:
	if not _skip:
		var numbers := _instance_numbers()
		super()
		# The bake runs without a window, which keeps no instance numbers, so they go on the nodes.
		for view: Node in get_children():
			if view is MultiMeshInstance3D:
				view.set_meta(&"numbers", numbers.pop_front())
		return
	for surface: StringName in _bodies:
		add_child(_bodies[surface])
	_bodies.clear()


## Each group of copies as the graphics card takes it, in the order MapKit makes the groups.
func _instance_numbers() -> Array:
	var groups: Array = []
	for key: Array in _models:
		groups.append(_models[key])
	var squares := {}
	for i in _tufts.size():
		var square := Vector2i(floori(_tufts[i].origin.x / 24.0), floori(_tufts[i].origin.z / 24.0))
		if not squares.has(square):
			squares[square] = []
		(squares[square] as Array).append([_tufts[i], _tints[i]])
	groups.append_array(squares.values())
	return groups.map(func(group: Array) -> PackedFloat32Array:
		var numbers := PackedFloat32Array()
		for copy: Array in group:
			var xf: Transform3D = copy[0]
			var tint: Color = copy[1]
			for row in 3:
				numbers.append_array(PackedFloat32Array([xf.basis.x[row], xf.basis.y[row], xf.basis.z[row], xf.origin[row]]))
			numbers.append_array(PackedFloat32Array([tint.r, tint.g, tint.b, tint.a]))
		return numbers)


## Small bevels cost four times the triangles of the box and cannot be seen on small things.
func box_xf(xf: Transform3D, size: Vector3, color: Color, surface: StringName = &"",
		chamfer: float = 0.04, kind: Kind = Kind.MATTE) -> void:
	# Only big things throw shadows worth their cost.
	var longest := maxf(size.x, maxf(size.y, size.z))
	var middle := size.x + size.y + size.z - longest - minf(size.x, minf(size.y, size.z))
	# Long thin things make outlines against the sky, so only short ones may be culled.
	if fine and not keep and (longest < 1.0 or (middle < 0.14 and longest < 2.0)):
		fine.surf = surf
		fine.box_xf(xf, size, color, surface, chamfer, kind)
		return
	super(xf, size, color, surface, chamfer if minf(size.x, minf(size.y, size.z)) >= 0.3 else 0.0, kind)


## Thin rods get fewer sides.
func cylinder(xf: Transform3D, radius: float, height: float, color: Color, surface: StringName = &"",
		sides: int = 10, kind: Kind = Kind.MATTE, top_radius: float = -1.0) -> void:
	if fine and not keep and radius < 0.16 and height < 1.3:
		fine.surf = surf
		fine.cylinder(xf, radius, height, color, surface, sides, kind, top_radius)
		return
	super(xf, radius, height, color, surface, mini(sides, 6) if radius < 0.1 else mini(sides, 14), kind, top_radius)


## Lettering sprayed or printed on something, read from the z side of xf. The words are only noted
## here; drydock_signs.gd draws them all from one picture, in the game's own lettering.
func text(xf: Transform3D, string: String, height: float, color: Color, _stroke: float = 0.0) -> void:
	words.append([xf, string, height, color])


## A painted tin sign with our own words, bolted up and facing the z axis of xf.
func sign_board(xf: Transform3D, lines: Array, width: float, height: float, back: Color = Color("8e2f22")) -> void:
	var pale := Color("b4ae9e")
	var was := surf
	surf = MapSurf.SMOOTH
	box_xf(xf, Vector3(width, height, 0.025), pale, &"", 0.0)
	box_xf(xf.translated_local(Vector3(0, 0, 0.011)), Vector3(width - 0.06, height - 0.06, 0.008), back.lerp(Color("6c685e"), 0.18), &"", 0.0)
	# Enamel gone at the four bolts, and a little run below each.
	for x: float in [-0.5, 0.5]:
		for y: float in [-0.5, 0.5]:
			var bolt := Vector3(x * (width - 0.09), y * (height - 0.09), 0.017)
			box_xf(xf.translated_local(bolt), Vector3(0.026, 0.026, 0.008), Color("4a2f20"), &"", 0.0)
			box_xf(xf.translated_local(bolt + Vector3(0.003, -0.03, -0.001)), Vector3(0.01, 0.05, 0.004), Color("6b4630"), &"", 0.0)
	surf = was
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
	# Plain painted steel: the ridges are real here, and a photograph's grain only reads as timber.
	_layer = MapSurf.SMOOTH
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
			polygon(face, Vector3((a.x + b.x) * 0.5, centre.y + 1.0, centre.z), Color("8e9397").darkened(0.12 * absf(sin(i * 3.1))), Kind.MATTE)
