class_name DrydockMiddle
extends Object
## The middle distance of Drydock, between the yard and the photograph of the far shore: the second
## yard over the basin (workshops with real windows and gutters, slender cranes, a ship on the slip),
## boats and buoys on the water, the strips of quay outside the fences, the fenders on our own quay
## and (houses.gd) the backs of the houses that look over the south wall. Nobody can walk there, so nothing here
## has a collider.

const Props := preload("res://maps/common/map_props.gd")
const FewKit := preload("res://art/horizon/few_kit.gd")
const WHITE := Color("b9b6ac")
const DARK := Color("2a2c2e")
const RUBBER := Color("17181a")
const RUSTY := Color("5a3a2a")
const GLASS := Color("222c33")
const SKY_GLASS := Color("6d8294")
## Paint of the boxes behind the side fences: faded, and light enough to be read in shade.
const CARGO: Array[Color] = [Color("96553a"), Color("4f7690"), Color("969887"), Color("6c7458"), Color("b0a488"), Color("587876"), Color("87524a")]


## The yard's good container (drydock_kit.gd) for places nobody reaches: no walls, no lettering.
class Cargo extends DrydockKit:
	## Ribs further apart than on the yard's own boxes: half the triangles, and behind a fence nobody
	## can count them.
	func _corrugated_face(xf: Transform3D, wide: float, color: Color, seed: int) -> void:
		super(Transform3D(xf.basis * Basis.from_scale(Vector3(1.6, 1.0, 1.0)), xf.origin), wide / 1.6, color, seed)

	## One piece for each side of the yard.
	func _batch(group: Group, at: Vector3) -> Batch:
		chunk = 100000.0
		return super(group, Vector3((0.0 if at.x < 0.0 else chunk) + 1.0, 0.0, CHUNK_SHIFT + 1.0))

	func put(at: Vector3, yaw: float, color: Color) -> void:
		_one_container(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at), color, 6.0)

	func collide_box(_xf: Transform3D, _size: Vector3, _surface: StringName) -> void:
		pass

	func shadow_box(_xf: Transform3D, _size: Vector3) -> void:
		pass

	func text(_xf: Transform3D, _string: String, _height: float, _color: Color, _stroke: float = 0.0) -> void:
		pass


static func build(map: Node3D, water: float) -> void:
	var kit := FewKit.new()
	kit.casts_shadows = false
	kit.variation = 0.08
	kit.name = "Middle"
	map.add_child(kit)
	var random := RandomNumberGenerator.new()
	random.seed = 77
	var links: Array[Transform3D] = []
	_fenders(kit, links, random, water)
	var cargo := Cargo.new()
	cargo.casts_shadows = false
	cargo.name = "Cargo"
	map.add_child(cargo)
	_side_quays(kit, cargo, random, water)
	_second_quay(kit, random, water)
	_second_yard(kit, random)
	var swing := FewKit.new()
	swing.casts_shadows = false
	swing.position = DrydockLife.CRANE_HEAD
	swing.name = "Crane"
	map.add_child(swing)
	_cranes(kit, swing)
	_ship(kit, random, Vector3(-30.0, water, -62.0), deg_to_rad(8.0))
	_boats(kit, random, water)
	DrydockHouses.build(kit, map, random)
	kit.finish()
	cargo.finish()
	swing.finish()
	for view: Node in swing.get_children():
		if view is VisualInstance3D:
			(view as VisualInstance3D).layers |= DrydockHarbour.MIRRORED_LAYER
	map.add_child(DrydockLife.new(water, swing))
	_hang_links(map, links)
	# Only what stands over the basin is ever seen in it.
	for view: Node in kit.get_children():
		if view is VisualInstance3D and (view as VisualInstance3D).get_aabb().end.z < -20.0:
			(view as VisualInstance3D).layers |= DrydockHarbour.MIRRORED_LAYER


static func _box(kit: MapKit, layer: int, at: Vector3, size: Vector3, color: Color, yaw: float = 0.0) -> void:
	kit.surf = layer
	kit.box(at, size, color, &"", yaw, 0.0)


## Old tyres on chains against the north quay and two rusty ladders, standing half in the water.
static func _fenders(kit: MapKit, links: Array[Transform3D], random: RandomNumberGenerator, water: float) -> void:
	kit.surf = MapSurf.SMOOTH
	for i in 13:
		var x := -30.0 + i * 5.0 + random.randf_range(-1.2, 1.2)
		var at := Vector3(x, water + random.randf_range(-0.06, 0.14), -22.24)
		_tyre(kit, at, random.randf_range(-0.08, 0.08), 0.0, 14)
		for side: float in [-0.28, 0.28]:
			_chain(kit, links, at + Vector3(side, 0.36, 0.0), Vector3(x + side * 1.6, -0.12, -22.03))
	for x: float in [-17.0, 19.0]:
		_ladder(kit, Vector3(x, 0.0, -22.1), water)


## A worn tyre: a fat ring with blocks of tread, dull above, dark and shining where it is wet.
static func _tyre(kit: MapKit, at: Vector3, sway: float, yaw: float, parts: int) -> void:
	var across := Vector3(cos(yaw), 0.0, -sin(yaw))
	for k in parts:
		var a := TAU * k / parts
		var b := TAU * (k + 1) / parts
		var wet := sin(a) < -0.1
		kit.surf = MapSurf.STEEL if wet else MapSurf.SMOOTH
		Props.tube(kit, at + across * (cos(a) * 0.42 + sin(a) * sway) + Vector3.UP * sin(a) * 0.42,
				at + across * (cos(b) * 0.42 + sin(b) * sway) + Vector3.UP * sin(b) * 0.42, 0.15 if k % 2 == 0 else 0.132,
				Color("0c0d0e") if wet else Color("16171a"), 7 if parts > 16 else 4)


## A chain of oval links, every other one turned: all of one chain's links are drawn at once.
static func _chain(_kit: MapKit, links: Array[Transform3D], from: Vector3, to: Vector3) -> void:
	var run := to - from
	var count := int(run.length() / 0.11)
	var along := run.normalized()
	var side := along.cross(Vector3.FORWARD).normalized()
	for i in count:
		var face := side if i % 2 == 0 else along.cross(side).normalized()
		# A ring lying in the plane of "along" and "face", drawn out along the chain.
		var basis := Basis(face * 1.15, face.cross(along).normalized(), along * 2.2)
		links.append(Transform3D(basis, from.lerp(to, (i + 0.5) / count)))


static func _hang_links(map: Node3D, links: Array[Transform3D]) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.022
	ring.outer_radius = 0.042
	ring.rings = 4
	ring.ring_segments = 3
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("4a3428")
	iron.metallic = 0.6
	iron.roughness = 0.45
	ring.material = iron
	# A west half and an east half, each with its own middle to be judged from.
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(16.0 * side, -1.3, -22.0)
		var mine: Array[Transform3D] = []
		for link in links:
			if (link.origin.x < 0.0) == (side < 0.0):
				mine.append(Transform3D(link.basis, link.origin - middle))
		_one_half(map, ring, middle, mine)


static func _one_half(map: Node3D, ring: Mesh, middle: Vector3, links: Array[Transform3D]) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = ring
	many.instance_count = links.size()
	for i in links.size():
		many.set_instance_transform(i, links[i])
	var view := MultiMeshInstance3D.new()
	view.multimesh = many
	view.position = middle
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Links a few centimetres long are nothing from far off.
	view.visibility_range_end = 24.0
	view.name = "Chains"
	map.add_child(view)


static func _ladder(kit: MapKit, top: Vector3, water: float) -> void:
	for side: float in [-0.25, 0.25]:
		Props.tube(kit, top + Vector3(side, 0.45, 0.0), Vector3(top.x + side, water - 1.1, top.z), 0.04, RUSTY, 6)
	for rung in 12:
		var y := top.y - rung * 0.3
		Props.tube(kit, Vector3(top.x - 0.25, y, top.z), Vector3(top.x + 0.25, y, top.z), 0.022, RUSTY, 4)


## The strips of quay outside the west, east and south fences: worn concrete with things on it.
static func _side_quays(kit: MapKit, cargo: Cargo, random: RandomNumberGenerator, water: float) -> void:
	var concrete := Color("77756e")
	for side: float in [-1.0, 1.0]:
		_box(kit, MapSurf.CONCRETE_CRACKED, Vector3(36.0 * side, -1.9, 4.0), Vector3(9.8, 3.6, 52.0), concrete)
		_box(kit, MapSurf.CONCRETE_DIRTY, Vector3(41.0 * side, -0.02, 4.0), Vector3(0.45, 0.2, 52.0), concrete.darkened(0.2))
		for i in 8:
			var z := -20.0 + i * 6.8
			# Bollards at the edge, tyres below them.
			kit.surf = MapSurf.STEEL
			kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(40.4 * side, 0.12, z)), 0.16, 0.45, DARK, &"", 7)
			kit.surf = MapSurf.SMOOTH
			if i % 2 == 0:
				_tyre(kit, Vector3(41.2 * side, water + 0.3, z + 2.0), 0.0, PI * 0.5, 10)
		# A row of stacked containers seen over the fence, no two alike in colour, turn or end.
		for i in 5:
			var z := -16.0 + i * 9.5 + random.randf_range(-1.5, 1.5)
			var yaw := (90.0 if random.randf() < 0.5 else -90.0) + random.randf_range(-5.0, 5.0)
			for level in 1 + int(random.randf() < 0.4):
				var tone: Color = CARGO[(i * 3 + level * 2 + (0 if side < 0.0 else 4)) % CARGO.size()]
				cargo.put(Vector3(37.0 * side + level * 0.15, -0.1 + level * 2.6, z), yaw + level * 3.0, tone)
		for i in 3:
			_lamp(kit, Vector3(39.6 * side, -0.1, -12.0 + i * 16.0), -side)
	_box(kit, MapSurf.CONCRETE_CRACKED, Vector3(0.0, -1.9, 27.0), Vector3(62.0, 3.6, 9.8), concrete)
	_box(kit, MapSurf.ASPHALT, Vector3(0.0, -1.88, 41.0), Vector3(82.0, 3.6, 18.2), Color("55544f"))


## A shipping container, its long side along z: posts, rails, ribs and the locking rods of its doors.
static func _container(kit: MapKit, at: Vector3, color: Color, yaw: float) -> void:
	_box(kit, MapSurf.PAINT_CHIPPED, at, Vector3(2.34, 2.47, 5.94), color, yaw)
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var edge := color.darkened(0.3)
	for x: float in [-1.18, 1.18]:
		for z: float in [-2.97, 2.97]:
			_box(kit, MapSurf.STEEL, at + turn * Vector3(x, 0, z), Vector3(0.14, 2.56, 0.14), edge, yaw)
		for y: float in [-1.23, 1.23]:
			_box(kit, MapSurf.STEEL, at + turn * Vector3(x, y, 0), Vector3(0.1, 0.13, 6.0), edge, yaw)
		for i in 9:
			_box(kit, MapSurf.PAINT_CHIPPED, at + turn * Vector3(x, 0, -2.48 + i * 0.62), Vector3(0.05, 2.3, 0.2), color.darkened(0.08), yaw)
	for x: float in [-0.75, -0.25, 0.25, 0.75]:
		_box(kit, MapSurf.STEEL, at + turn * Vector3(x, 0, 3.0), Vector3(0.05, 2.3, 0.05), edge.lightened(0.2), yaw)


static func _lamp(kit: MapKit, foot: Vector3, way: float) -> void:
	kit.surf = MapSurf.STEEL
	var top := foot + Vector3(0, 6.2, 0)
	Props.tube(kit, foot, top, 0.08, Color("3a4044"), 6)
	Props.tube(kit, top, top + Vector3(way * 1.0, 0.25, 0), 0.05, Color("3a4044"), 6)
	_box(kit, MapSurf.SMOOTH, top + Vector3(way * 1.15, 0.22, 0), Vector3(0.5, 0.18, 0.28), Color("4a5054"))


## The far side of the basin: its wall with fenders and ladders, lamps, poles and wires.
static func _second_quay(kit: MapKit, random: RandomNumberGenerator, water: float) -> void:
	_box(kit, MapSurf.CONCRETE_DIRTY, Vector3(8.0, -2.1, -86.0), Vector3(150.0, 3.2, 34.0), Color("55524b"))
	_box(kit, MapSurf.CONCRETE_DIRTY, Vector3(8.0, -0.45, -69.1), Vector3(150.0, 0.3, 0.5), Color("5c5a55"))
	_box(kit, MapSurf.CONCRETE_DIRTY, Vector3(8.0, water + 0.12, -68.9), Vector3(150.0, 0.5, 0.12), Color("1f2a1e"))
	kit.surf = MapSurf.SMOOTH
	for i in 37:
		var x := -64.0 + i * 4.0 + random.randf_range(-0.6, 0.6)
		_tyre(kit, Vector3(x, water + random.randf_range(0.4, 1.0), -68.7), random.randf_range(-0.1, 0.1), 0.0, 6)
	for x: float in [-41.0, -6.0, 23.0, 58.0]:
		_ladder(kit, Vector3(x, -0.4, -68.75), water)
	for i in 9:
		var x := -60.0 + i * 16.0
		kit.surf = MapSurf.STEEL
		kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(x + 5.0, -0.15, -69.6)), 0.22, 0.55, DARK, &"", 7)
		_lamp(kit, Vector3(x, -0.5, -71.0), 1.0 if i % 2 == 0 else -1.0)
	# Electricity poles behind the quay, with their wires.
	var last := Vector3.INF
	for i in 8:
		var foot := Vector3(-62.0 + i * 19.0, -0.5, -73.5)
		kit.surf = MapSurf.WOOD
		Props.tube(kit, foot, foot + Vector3(0, 8.6, 0), 0.13, Color("4a3a2c"), 7)
		_box(kit, MapSurf.WOOD, foot + Vector3(0, 8.3, 0), Vector3(1.5, 0.12, 0.12), Color("4a3a2c"))
		var top := foot + Vector3(0, 8.45, 0)
		if last != Vector3.INF:
			for off: float in [-0.6, 0.6]:
				Props.cable(kit, last + Vector3(off, 0, 0), top + Vector3(off, 0, 0), 0.5, 0.015)
		last = top
	# Stores on the quay: stacks of steel plate, drums, crates and two containers.
	for i in 40:
		var x := random.randf_range(-58.0, 70.0)
		var z := random.randf_range(-79.0, -71.5)
		match i % 4:
			0:
				for k in 1 + random.randi() % 4:
					_box(kit, MapSurf.RUST, Vector3(x, -0.42 + k * 0.14, z), Vector3(3.2, 0.1, 1.5), Color("6a4232"), random.randf_range(-8, 8))
			1:
				kit.surf = MapSurf.PAINT_CHIPPED
				for k in 1 + random.randi() % 4:
					kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(x + k * 0.66, -0.05, z)), 0.3, 0.9, [Color("3d5564"), Color("8a4f36"), Color("55604a")][k % 3], &"", 7)
			2:
				_box(kit, MapSurf.PLANKS, Vector3(x, 0.0, z), Vector3(1.1, 1.0, 1.1), Color("7a6448"), random.randf_range(-30, 30))
			3:
				if i < 16:
					_container(kit, Vector3(x, 0.8, z), [Color("7d4f3e"), Color("4d6574")][i % 2], 90.0 + random.randf_range(-6, 6))


## A window on a wall face. xf stands in the wall's face with +z out of it. So far off, the frame is
## one plate behind the glass that shows round its edge.
static func _window(kit: MapKit, xf: Transform3D, wide: float, high: float, frame: Color, lively: float, bars: int = 2) -> void:
	kit.surf = MapSurf.SMOOTH
	var glass := GLASS.lerp(SKY_GLASS, lively)
	kit.box_xf(xf.translated_local(Vector3(0, 0, -0.02)), Vector3(wide + 0.14, high + 0.14, 0.08), frame, &"", 0.0)
	kit.box_xf(xf.translated_local(Vector3(0, 0, -0.01)), Vector3(wide, high, 0.12), glass, &"", 0.0)
	if bars > 1:
		kit.box_xf(xf.translated_local(Vector3(0, 0, 0.06)), Vector3(0.06, high, 0.04), frame, &"", 0.0)
	kit.box_xf(xf.translated_local(Vector3(0, high * 0.18, 0.06)), Vector3(wide, 0.05, 0.04), frame, &"", 0.0)
	kit.box_xf(xf.translated_local(Vector3(0, -high * 0.5 - 0.09, 0.09)), Vector3(wide + 0.3, 0.09, 0.22), Color("8a867c"), &"", 0.0)


## A pitched roof of two sheets with a ridge, gutters and closed gables; its ridge runs along x.
static func _roof(kit: MapKit, middle: Vector3, wide: float, deep: float, rise: float, sheet: int, color: Color, wall: int, wall_color: Color) -> void:
	var half := deep * 0.5 + 0.35
	var slant := Vector2(half, rise).length()
	var angle := atan2(rise, half)
	for side: float in [-1.0, 1.0]:
		var xf := Transform3D(Basis(Vector3.RIGHT, side * angle), middle + Vector3(0, rise * 0.5, side * half * 0.5))
		kit.surf = sheet
		kit.box_xf(xf, Vector3(wide + 0.5, 0.09, slant), color, &"", 0.0)
		kit.surf = MapSurf.STEEL
		Props.tube(kit, middle + Vector3(-wide * 0.5 - 0.25, -0.05, side * half), middle + Vector3(wide * 0.5 + 0.25, -0.05, side * half), 0.08, DARK, 5)
	_box(kit, MapSurf.STEEL, middle + Vector3(0, rise + 0.05, 0), Vector3(wide + 0.55, 0.12, 0.3), color.darkened(0.3))
	kit.surf = wall
	for end: float in [-1.0, 1.0]:
		kit.extrude(Transform3D(Basis(Vector3.UP, PI * 0.5), middle + Vector3(end * (wide * 0.5 - 0.1), 0, 0)),
				PackedVector2Array([Vector2(-deep * 0.5, 0), Vector2(deep * 0.5, 0), Vector2(0, rise * (1.0 - 0.35 / half))]), 0.2, wall_color)


## A downpipe from the eaves, with the rust stain it leaves.
static func _pipe(kit: MapKit, top: Vector3, ground: float) -> void:
	kit.surf = MapSurf.RUST
	Props.tube(kit, top, Vector3(top.x, ground + 0.15, top.z), 0.07, Color("3a3430"), 6)
	for k in 3:
		_box(kit, MapSurf.STEEL, Vector3(top.x, lerpf(ground + 0.5, top.y - 0.3, k / 2.0), top.z - 0.05), Vector3(0.22, 0.06, 0.1), DARK)


static func _second_yard(kit: MapKit, random: RandomNumberGenerator) -> void:
	var ground := -0.5
	# x from, x to, height, wall layer, wall colour, roof colour, front face z, kind.
	var row := [
		[-66.0, -48.0, 6.2, MapSurf.CORRUGATED, Color("7b8079"), Color("6b4036"), -81.0, &"shop"],
		[-44.0, -32.0, 8.4, MapSurf.CONCRETE, Color("b3a68d"), Color("55514c"), -83.0, &"office"],
		[-24.0, -4.0, 7.4, MapSurf.CORRUGATED_RUST, Color("8a7568"), Color("5d5f5e"), -82.0, &"shop"],
		[2.0, 13.0, 5.0, MapSurf.CINDER, Color("8f8a7e"), Color("6b4036"), -79.0, &"store"],
		[19.0, 44.0, 9.2, MapSurf.CORRUGATED, Color("5f6c74"), Color("4c4f52"), -86.0, &"shop"],
		[49.0, 60.0, 6.6, MapSurf.CONCRETE, Color("a89a86"), Color("71433a"), -81.0, &"office"],
		[64.0, 82.0, 5.6, MapSurf.CORRUGATED_RUST, Color("77675c"), Color("55514c"), -84.0, &"store"],
	]
	for one: Array in row:
		var wide: float = one[1] - one[0]
		var tall: float = one[2]
		var front: float = one[6]
		var deep := 10.0
		var middle := Vector3((one[0] + one[1]) * 0.5, ground + tall * 0.5, front - deep * 0.5)
		var wall: int = one[3]
		var tone: Color = one[4]
		_box(kit, wall, middle, Vector3(wide, tall, deep), tone)
		_box(kit, MapSurf.CONCRETE_DIRTY, Vector3(middle.x, ground + 0.35, front + 0.03), Vector3(wide + 0.1, 0.7, 0.08), Color("4c4a46"))
		if one[7] == &"office":
			# Flat roof with a parapet, two floors of windows, a door with a hood and air units.
			_box(kit, MapSurf.CONCRETE, Vector3(middle.x, ground + tall + 0.25, front - deep * 0.5), Vector3(wide + 0.35, 0.5, deep + 0.35), tone.darkened(0.15))
			_box(kit, MapSurf.STEEL, Vector3(middle.x, ground + tall + 0.55, front - deep * 0.5), Vector3(wide + 0.45, 0.1, deep + 0.45), DARK)
			var across := int((wide - 1.0) / 2.1)
			for floor_up in int((tall - 1.0) / 2.7):
				for i in across:
					var at := Vector3(one[0] + 1.6 + i * (wide - 2.0) / across, ground + 1.9 + floor_up * 2.8, front + 0.02)
					if floor_up == 0 and i == 1:
						_box(kit, MapSurf.PAINT_CHIPPED, at + Vector3(0, -0.8, 0.0), Vector3(1.1, 2.2, 0.1), Color("3e4c48"))
						_box(kit, MapSurf.STEEL, at + Vector3(0, 0.45, 0.35), Vector3(1.6, 0.08, 0.8), DARK)
						continue
					_window(kit, Transform3D(Basis.IDENTITY, at), 1.2, 1.4, WHITE.darkened(random.randf() * 0.2), random.randf() * random.randf())
					if random.randf() < 0.22:
						_box(kit, MapSurf.SMOOTH, at + Vector3(0.1, -1.15, 0.2), Vector3(0.75, 0.5, 0.35), Color("a8a89e"))
			_pipe(kit, Vector3(one[0] + 0.3, ground + tall, front + 0.14), ground)
		else:
			_roof(kit, Vector3(middle.x, ground + tall, front - deep * 0.5), wide, deep, 2.0 + wide * 0.03, MapSurf.CORRUGATED, one[5], wall, tone.darkened(0.08))
			# A big roller door in its frame, a small door, a band of works windows high up.
			var door_x: float = one[0] + wide * 0.34
			_box(kit, MapSurf.SHUTTER, Vector3(door_x, ground + 1.9, front + 0.04), Vector3(3.6, 3.8, 0.08), Color("4f5a60") if random.randf() < 0.5 else Color("6e4436"))
			for side: float in [-1.85, 1.85]:
				_box(kit, MapSurf.STEEL, Vector3(door_x + side, ground + 1.95, front + 0.1), Vector3(0.16, 3.9, 0.16), Color("8c7a2e"))
			_box(kit, MapSurf.STEEL, Vector3(door_x, ground + 4.0, front + 0.14), Vector3(4.0, 0.42, 0.3), Color("4a4540"))
			_box(kit, MapSurf.PAINT_CHIPPED, Vector3(door_x + 3.0, ground + 1.05, front + 0.04), Vector3(0.95, 2.1, 0.08), Color("3b433f"))
			var panes := int((wide - 2.0) / 2.3)
			for i in panes:
				_window(kit, Transform3D(Basis.IDENTITY, Vector3(one[0] + 2.0 + i * (wide - 3.2) / maxf(panes - 1, 1.0), ground + tall - 1.2, front + 0.02)),
						1.6, 1.15, DARK, random.randf() * 0.5, 4)
			# Sheet joints and posts, so that the wall is not one flat face.
			for i in int(wide / 3.2) + 1:
				_box(kit, MapSurf.STEEL, Vector3(minf(one[0] + i * 3.2, one[1]), ground + tall * 0.5, front + 0.06), Vector3(0.09, tall, 0.09), tone.darkened(0.35))
			_pipe(kit, Vector3(one[0] + 0.25, ground + tall, front + 0.18), ground)
			_pipe(kit, Vector3(one[1] - 0.25, ground + tall, front + 0.18), ground)
			for i in int(wide / 7.0):
				var at := Vector3(one[0] + 3.5 + i * 7.0, ground + tall + 2.0 + wide * 0.03 + 0.3, front - deep * 0.5)
				kit.surf = MapSurf.STEEL
				kit.cylinder(Transform3D(Basis.IDENTITY, at), 0.35, 0.7, Color("5a5c5c"), &"", 7)
				kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3(0, 0.42, 0)), 0.55, 0.16, Color("4a4c4c"), &"", 7)
	# A tank on legs and a tall brick stack behind.
	kit.surf = MapSurf.RUST
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(16.0, 7.6, -90.0)), 2.0, 3.2, Color("7b7268"), &"", 14)
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(16.0, 9.5, -90.0)), 2.1, 0.7, Color("5a4a40"), &"", 14, MapKit.Kind.METAL, 0.3)
	for x: float in [-1.3, 1.3]:
		for z: float in [-1.3, 1.3]:
			Props.tube(kit, Vector3(16.0 + x, -0.5, -90.0 + z), Vector3(16.0 + x * 0.8, 6.0, -90.0 + z * 0.8), 0.12, RUSTY, 6)
	kit.surf = MapSurf.CINDER
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(-28.0, 11.0, -96.0)), 1.15, 23.0, Color("8a5a46"), &"", 12, MapKit.Kind.MATTE, 0.75)
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(-28.0, 22.3, -96.0)), 0.9, 0.5, Color("4a342c"), &"", 12)


static func _cranes(kit: MapKit, swing: MapKit) -> void:
	_crane(kit, Vector3(-52.0, -0.5, -74.5), 21.0, 0.9, Color("9a7a34"))
	_tower(kit, Vector3(15.0, -0.5, -75.0), 26.0, Color("8c4434"))
	_jib(swing, Vector3.ZERO, 26.0, -0.7, Color("8c4434"))
	_crane(kit, Vector3(68.0, -0.5, -94.0), 24.0, -1.0, Color("84795c"))


## A lattice jib crane: a braced four-legged tower, a cab with windows and a long trussed jib.
static func _crane(kit: MapKit, foot: Vector3, tall: float, way: float, color: Color) -> void:
	_tower(kit, foot, tall, color)
	_jib(kit, foot + Vector3.UP * tall, tall, way, color)


static func _tower(kit: MapKit, foot: Vector3, tall: float, color: Color) -> void:
	kit.surf = MapSurf.PAINT_CHIPPED
	var head := foot + Vector3.UP * tall
	var bays := 8
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Props.tube(kit, foot + Vector3(sx * 2.3, 0, sz * 1.9), head + Vector3(sx * 0.8, 0, sz * 0.7), 0.13, color, 5)
	for i in bays:
		var low := float(i) / bays
		var high := float(i + 1) / bays
		var flip := 1.0 if i % 2 == 0 else -1.0
		for sz: float in [-1.0, 1.0]:
			var a := (foot + Vector3(-2.3 * flip, 0, sz * 1.9)).lerp(head + Vector3(-0.8 * flip, 0, sz * 0.7), low)
			var b := (foot + Vector3(2.3 * flip, 0, sz * 1.9)).lerp(head + Vector3(0.8 * flip, 0, sz * 0.7), high)
			Props.tube(kit, a, b, 0.06, color, 3)
			Props.tube(kit, b, Vector3(2.0 * foot.x - b.x, b.y, b.z), 0.06, color, 3)
		for sx: float in [-1.0, 1.0]:
			var a := (foot + Vector3(sx * 2.3, 0, -1.9 * flip)).lerp(head + Vector3(sx * 0.8, 0, -0.7 * flip), low)
			var b := (foot + Vector3(sx * 2.3, 0, 1.9 * flip)).lerp(head + Vector3(sx * 0.8, 0, 0.7 * flip), high)
			Props.tube(kit, a, b, 0.06, color, 3)


## Cab, counterweight, jib, cables and hook: what turns on top of a tower.
static func _jib(kit: MapKit, head: Vector3, tall: float, way: float, color: Color) -> void:
	_box(kit, MapSurf.PAINT_CHIPPED, head + Vector3(-way * 0.6, 1.3, 0), Vector3(3.8, 2.3, 2.6), color.darkened(0.15))
	_box(kit, MapSurf.STEEL, head + Vector3(-way * 0.6, 2.55, 0), Vector3(4.1, 0.2, 2.9), DARK)
	for i in 3:
		_window(kit, Transform3D(Basis.IDENTITY, head + Vector3(-way * 0.6 - 1.0 + i, 1.5, 1.32)), 0.8, 0.9, DARK, 0.5, 1)
	var start := head + Vector3(way * 1.4, 1.8, 0)
	var tip := start + Vector3(way * tall * 0.72, tall * 0.34, 3.0)
	var chords := [Vector3(0, 0, -0.7), Vector3(0, 0, 0.7), Vector3(0, 1.5, 0)]
	for c: Vector3 in chords:
		Props.tube(kit, start + c, tip + c * 0.2, 0.1, color, 4)
	for i in 14:
		var t := i / 14.0
		var n := (i + 1) / 14.0
		for c: Vector3 in [chords[0], chords[1]]:
			var low: Vector3 = start.lerp(tip, t) + c * (1.0 - 0.8 * t)
			var top: Vector3 = start.lerp(tip, n) + chords[2] * (1.0 - 0.8 * n)
			Props.tube(kit, low, top, 0.045, color, 3)
			Props.tube(kit, low, start.lerp(tip, t) + chords[2] * (1.0 - 0.8 * t), 0.045, color, 3)
	var mast := head + Vector3(-way * 2.0, 6.5, 0)
	Props.tube(kit, head + Vector3(-way * 0.6, 2.6, 0), mast, 0.12, color, 4)
	kit.surf = MapSurf.STEEL
	Props.cable(kit, mast, tip + Vector3(0, 0.35, 0), 0.25, 0.035)
	Props.cable(kit, mast, head + Vector3(-way * 3.6, 2.6, 0), 0.0, 0.035)
	Props.cable(kit, tip, tip + Vector3(0, -tall * 0.6, 0), 0.0, 0.025)
	_box(kit, MapSurf.PAINT_CHIPPED, tip + Vector3(0, -tall * 0.6 - 0.4, 0), Vector3(0.55, 0.9, 0.4), Color("a88a2a"))
	_box(kit, MapSurf.CONCRETE, head + Vector3(-way * 3.0, 1.0, 0), Vector3(1.2, 1.4, 2.2), Color("5c5a55"))


## The shape of a hull at t from stern (0) to bow (1): x half breadth, y how high its deck stands.
static func _hull_at(t: float, beam: float, free: float) -> Vector2:
	var breadth := beam * 0.5 * minf(1.0, 0.72 + t * 1.6)
	if t > 0.62:
		breadth = beam * 0.5 * sqrt(maxf(1.0 - pow((t - 0.62) / 0.385, 2.0), 0.02))
	return Vector2(breadth, free * (1.0 + 0.3 * pow(absf(t - 0.45) / 0.55, 2.0)))


## A smooth hull drawn section by section, red below the water line, a white stripe, dark above.
static func hull(kit: MapKit, xf: Transform3D, long: float, beam: float, free: float, under: Color, over: Color) -> void:
	kit.surf = MapSurf.PAINT
	const STEPS := 26
	var last: Array = []
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var s := _hull_at(t, beam, free)
		var x := (t - 0.5) * long
		# The bow leans out over the water.
		var rake := maxf(t - 0.8, 0.0) * long * 0.14
		var ring := [Vector3(x - rake, -0.6, s.x * 0.72), Vector3(x, 0.45, s.x * 0.96), Vector3(x + rake * 0.2, 0.62, s.x * 0.975),
				Vector3(x + rake, s.y, s.x), Vector3(x + rake, s.y + 0.45, s.x)]
		if i > 0:
			for side: float in [1.0, -1.0]:
				for k in 4:
					var color: Color = [under, WHITE, over, over][k]
					var quad := PackedVector3Array()
					for p: Vector3 in [last[k], ring[k], ring[k + 1], last[k + 1]]:
						quad.append(xf * Vector3(p.x, p.y, p.z * side))
					kit.polygon(quad, xf * Vector3(x, free * 0.4, 0.0), color, MapKit.Kind.MATTE)
			# The deck.
			var deck := PackedVector3Array()
			for p: Vector3 in [Vector3(last[3].x, last[3].y, last[3].z), Vector3(ring[3].x, ring[3].y, ring[3].z),
					Vector3(ring[3].x, ring[3].y, -ring[3].z), Vector3(last[3].x, last[3].y, -last[3].z)]:
				deck.append(xf * p)
			kit.polygon(deck, xf * Vector3(x, -10.0, 0.0), Color("4a3a32"), MapKit.Kind.MATTE)
		if i == 0:
			var stern := PackedVector3Array()
			for k in [0, 3, 4]:
				stern.append(xf * Vector3(ring[k].x, ring[k].y, ring[k].z))
			for k in [4, 3, 0]:
				stern.append(xf * Vector3(ring[k].x, ring[k].y, -ring[k].z))
			kit.polygon(stern, xf * Vector3(x + 2.0, free * 0.4, 0.0), over, MapKit.Kind.MATTE)
		last = ring


## A rail: posts and two wires from one point to another.
static func _rail(kit: MapKit, from: Vector3, to: Vector3) -> void:
	var posts := maxi(int(from.distance_to(to) / 2.4), 1)
	for i in posts + 1:
		var at := from.lerp(to, float(i) / posts)
		Props.tube(kit, at, at + Vector3(0, 1.0, 0), 0.035, WHITE, 3)
	for y: float in [0.55, 1.0]:
		Props.tube(kit, from + Vector3(0, y, 0), to + Vector3(0, y, 0), 0.03, WHITE, 3)


## A deck house with its roof, a row of windows on both sides and a rail on top. along: where on
## the hull it stands; deck: how high its floor is.
static func house(kit: MapKit, random: RandomNumberGenerator, xf: Transform3D, along: float, long: float, wide: float,
		high: float, deck: float) -> void:
	var mid := xf * Vector3(along, deck + high * 0.5, 0.0)
	var yaw := rad_to_deg(xf.basis.get_euler().y)
	_box(kit, MapSurf.PAINT_CHIPPED, mid, Vector3(long, high, wide), WHITE, yaw)
	_box(kit, MapSurf.STEEL, mid + Vector3(0, high * 0.5 + 0.06, 0), Vector3(long + 0.4, 0.1, wide + 0.4), Color("5a5e62"), yaw)
	for side: float in [-1.0, 1.0]:
		for i in int(long / 1.1):
			var face := Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(along - long * 0.5 + 0.8 + i * 1.1, deck + high * 0.6, side * (wide * 0.5 + 0.02)))
			_window(kit, xf * face, 0.6, 0.55, DARK, random.randf() * 0.6, 1)
		_rail(kit, xf * Vector3(along - long * 0.5 - 0.15, deck + high + 0.1, side * (wide * 0.5 + 0.15)),
				xf * Vector3(along + long * 0.5 + 0.15, deck + high + 0.1, side * (wide * 0.5 + 0.15)))


## A coaster lying at the far quay: hull, deck house with windows, funnel, masts and derricks.
static func _ship(kit: MapKit, random: RandomNumberGenerator, at: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	hull(kit, xf, 36.0, 7.6, 3.4, Color("7a2a1e"), Color("1e2226"))
	var deck := 3.5
	for tier: Array in [[-11.5, 7.5, 5.6, 2.4, deck], [-12.0, 5.0, 4.8, 2.1, deck + 2.4]]:
		var mid := xf * Vector3(tier[0], tier[4] + tier[3] * 0.5, 0.0)
		_box(kit, MapSurf.PAINT_CHIPPED, mid, Vector3(tier[1], tier[3], tier[2]), WHITE, rad_to_deg(yaw))
		_box(kit, MapSurf.STEEL, mid + Vector3(0, tier[3] * 0.5 + 0.08, 0), Vector3(tier[1] + 0.5, 0.14, tier[2] + 0.5), Color("5a5e62"), rad_to_deg(yaw))
		for i in int(tier[1] / 1.1):
			_window(kit, xf * Transform3D(Basis.IDENTITY, Vector3(tier[0] - tier[1] * 0.5 + 0.8 + i * 1.1, tier[4] + tier[3] * 0.6, tier[2] * 0.5 + 0.02)),
					0.6, 0.6, DARK, random.randf() * 0.6, 1)
		_rail(kit, xf * Vector3(tier[0] - tier[1] * 0.5 - 0.2, tier[4] + tier[3] + 0.15, tier[2] * 0.5 + 0.2),
				xf * Vector3(tier[0] + tier[1] * 0.5 + 0.2, tier[4] + tier[3] + 0.15, tier[2] * 0.5 + 0.2))
	kit.surf = MapSurf.PAINT_CHIPPED
	kit.cylinder(xf * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-13.2, deck + 5.9, 0.0)), 1.05, 2.6, Color("8a3222"), &"", 14)
	kit.cylinder(xf * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-13.4, deck + 7.5, 0.0)), 1.08, 0.6, DARK, &"", 14)
	# Hatches, a midships derrick mast and a foremast with their stays.
	for x: float in [-3.5, 3.5]:
		_box(kit, MapSurf.RUST, xf * Vector3(x, deck + 0.35, 0.0), Vector3(5.6, 0.7, 4.4), Color("5a4a3e"), rad_to_deg(yaw))
	_rail(kit, xf * Vector3(-7.5, deck, 3.75), xf * Vector3(5.5, deck, 3.75))
	for mast: Array in [[0.0, 9.5], [12.5, 8.0]]:
		var foot := xf * Vector3(mast[0], deck, 0.0)
		kit.surf = MapSurf.PAINT_CHIPPED
		Props.tube(kit, foot, foot + Vector3(0, mast[1], 0), 0.16, Color("c0a860"), 6)
		Props.tube(kit, foot + Vector3(0, 1.0, 0), xf * Vector3(mast[0] - 6.0, deck + 5.0, 0.0), 0.09, Color("c0a860"), 5)
		Props.cable(kit, foot + Vector3(0, mast[1], 0), xf * Vector3(mast[0] - 6.0, deck + 5.0, 0.0), 0.2, 0.02)
		Props.cable(kit, foot + Vector3(0, mast[1], 0), xf * Vector3(mast[0] + 5.0, deck + 0.6, 0.0), 0.0, 0.02)
	_box(kit, MapSurf.STEEL, xf * Vector3(15.0, 5.0, 3.0), Vector3(0.7, 0.9, 0.15), DARK, rad_to_deg(yaw))


## Work boats at their moorings and a red buoy.
static func _boats(kit: MapKit, random: RandomNumberGenerator, water: float) -> void:
	for one: Array in [[14.0, -52.0, 0.35, 8.5, Color("2e4a5e")], [27.0, -63.0, -0.1, 11.0, Color("394a38")],
			[-55.0, -40.0, 1.2, 7.0, Color("b0aca0")], [46.0, -45.0, 2.0, 7.5, Color("73332a")], [55.0, 8.0, 1.65, 9.0, Color("31465c")]]:
		var xf := Transform3D(Basis(Vector3.UP, one[2]), Vector3(one[0], water, one[1]))
		var long: float = one[3]
		hull(kit, xf, long, long * 0.32, 0.85, Color("58231c"), one[4])
		var house := xf * Vector3(-long * 0.12, 1.75, 0.0)
		_box(kit, MapSurf.PAINT_CHIPPED, house, Vector3(long * 0.24, 1.6, long * 0.2), WHITE, rad_to_deg(one[2]))
		_box(kit, MapSurf.STEEL, house + Vector3(0, 0.85, 0), Vector3(long * 0.28, 0.1, long * 0.24), Color("4a4e52"), rad_to_deg(one[2]))
		for side: float in [-1.0, 1.0]:
			_window(kit, xf * Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(-long * 0.12, 2.0, side * (long * 0.1 + 0.02))),
					long * 0.18, 0.55, DARK, random.randf() * 0.7, 3)
		var mast := xf * Vector3(-long * 0.12, 2.6, 0.0)
		kit.surf = MapSurf.STEEL
		Props.tube(kit, mast, mast + Vector3(0, long * 0.42, 0), 0.045, DARK, 4)
		Props.cable(kit, mast + Vector3(0, long * 0.42, 0), xf * Vector3(long * 0.48, 1.1, 0.0), 0.05, 0.012)
		Props.cable(kit, xf * Vector3(long * 0.5, 0.9, 0.0), xf * Vector3(long * 0.66, -0.2, 0.3), 0.1, 0.03)
	for at: Vector3 in [Vector3(-4.0, water, -41.0), Vector3(36.0, water, -48.0)]:
		kit.surf = MapSurf.PAINT_CHIPPED
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3(0, 0.25, 0)), 0.75, 0.9, Color("8a2e20"), &"", 14, MapKit.Kind.METAL, 0.55)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3(0, 1.1, 0)), 0.42, 0.9, Color("8a2e20"), &"", 10, MapKit.Kind.METAL, 0.08)
		Props.tube(kit, at + Vector3(0, 1.5, 0), at + Vector3(0, 2.3, 0), 0.04, DARK, 4)
