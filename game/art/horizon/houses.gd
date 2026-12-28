class_name DrydockHouses
extends Object
## The street of houses that looks over Drydock's south wall: eight fronts of real brick and
## plaster rendered by art/horizon/houses.py, on houses with roofs of tile and slate, sills, gutters,
## downpipes, chimneys, aerials and washing. Nobody can walk there, so nothing has a collider.

const Props := preload("res://maps/common/map_props.gd")
const FRONTS := preload("res://art/horizon/house_fronts.gd")
## One house after another from west to east: front, roof (0 tiles, 1 slate), ridge (0 along the
## street, 1 gable to the yard, 2 flat behind a parapet), how far it stands back, its tint.
const ROW := [
	[3, 1, 2, 0.6, Color(0.95, 0.95, 0.95)], [1, 0, 0, -0.4, Color.WHITE], [0, 1, 0, 1.1, Color.WHITE],
	[4, 0, 1, -0.9, Color.WHITE], [2, 0, 0, 0.3, Color(0.93, 0.95, 0.96)], [7, 1, 1, 1.8, Color.WHITE],
	[6, 1, 0, -0.2, Color.WHITE], [5, 0, 0, 0.9, Color.WHITE], [1, 1, 0, 2.0, Color(0.88, 0.84, 0.8)],
	[3, 1, 2, 0.2, Color(1.0, 0.93, 0.86)], [4, 1, 0, -0.7, Color(0.86, 0.88, 0.9)], [0, 0, 0, 1.4, Color(0.84, 0.82, 0.82)],
]
const FRONT_Z := 36.5
const GROUND := -0.1
const DEEP := 7.0
const STONE := Color("6f6b62")
const IRON := Color("232628")
const TIMBER := Color("4d4033")


static func build(kit: MapKit, map: Node3D, random: RandomNumberGenerator) -> void:
	var walls := _sheet()
	var roofs: Array[SurfaceTool] = [_sheet(), _sheet()]
	var x := -42.0
	for i in ROW.size():
		var house: Array = ROW[i]
		var size: Vector2 = FRONTS.SIZES[house[0]]
		var front: float = FRONT_Z + float(house[3])
		var tint: Color = house[4]
		_walls(walls, house[0], Vector3(x, GROUND, front), size, tint)
		_trim(kit, house[0], Vector3(x, GROUND, front), size, random)
		_roof(kit, walls, roofs[house[1]], house[2], Vector3(x, GROUND + size.y, front), size.x, house[0], tint, random)
		# Most stand wall to wall, a few leave a gap one can see through.
		x += size.x + (random.randf_range(0.9, 1.8) if i % 5 == 2 else 0.04)
	var made := ShaderMaterial.new()
	made.shader = preload("res://art/horizon/houses.gdshader")
	made.set_shader_parameter(&"picture", preload("res://art/horizon/houses.png"))
	_hang(map, walls, made)
	_hang(map, roofs[0], _roofing(preload("res://art/horizon/roof_tiles.jpg"), Color("8a7e78")))
	_hang(map, roofs[1], _roofing(preload("res://art/horizon/roof_slates.jpg"), Color("8e9092")))
	_washing(kit, random)
	_back_wall(kit)


static func _sheet() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


static func _roofing(picture: Texture2D, tone: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = picture
	made.albedo_color = tone
	made.roughness = 0.95
	made.metallic_specular = 0.1
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return made


static func _hang(map: Node3D, sheet: SurfaceTool, material: Material) -> void:
	sheet.generate_tangents()
	var mesh := sheet.commit()
	mesh.surface_set_material(0, material)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(view)


## A flat piece with four corners, going round; uvs in the same order. normal is the side it is seen
## from: the corners are put clockwise from there, or the light would take it for the back.
static func _quad(sheet: SurfaceTool, points: Array, uvs: Array, normal: Vector3, tint: Color) -> void:
	var against: bool = (points[1] - points[0]).cross(points[2] - points[0]).dot(normal) > 0.0
	for i: int in ([0, 2, 1, 0, 3, 2] if against else [0, 1, 2, 0, 2, 3]):
		sheet.set_normal(normal)
		sheet.set_color(tint)
		sheet.set_uv(uvs[i])
		sheet.add_vertex(points[i])


## Where a spot on a front is in the picture: metres from its left end and from its foot.
static func _spot(front: int, along: float, up: float) -> Vector2:
	return Vector2((front % 4) * 0.25 + along / 32.0, floorf(front / 4.0) * 0.5 + 0.5 - up / 16.0)


## The front, towards the yard (its left end is the eastern one), and the two side walls, which
## wear the blind front.
static func _walls(sheet: SurfaceTool, front: int, at: Vector3, size: Vector2, tint: Color) -> void:
	var east := at.x + size.x
	var top := at.y + size.y
	_quad(sheet, [Vector3(east, at.y, at.z), Vector3(at.x, at.y, at.z), Vector3(at.x, top, at.z), Vector3(east, top, at.z)],
			[_spot(front, 0.0, 0.0), _spot(front, size.x, 0.0), _spot(front, size.x, size.y), _spot(front, 0.0, size.y)],
			Vector3.FORWARD, tint)
	var side: Vector2 = FRONTS.SIZES[7]
	for x: float in [at.x, east]:
		var out := Vector3.LEFT if x == at.x else Vector3.RIGHT
		var near := 0.0 if x == at.x else side.x
		_quad(sheet, [Vector3(x, at.y, at.z), Vector3(x, at.y, at.z + DEEP), Vector3(x, top, at.z + DEEP), Vector3(x, top, at.z)],
				[_spot(7, near, 0.0), _spot(7, side.x - near, 0.0), _spot(7, side.x - near, side.y), _spot(7, near, side.y)], out,
				tint.darkened(0.08))


## Sills that stand out of the wall, the downpipe, and a lamp or a cable here and there.
static func _trim(kit: MapKit, front: int, at: Vector3, size: Vector2, random: RandomNumberGenerator) -> void:
	kit.surf = MapSurf.CONCRETE_DIRTY
	for sill: Vector3 in FRONTS.SILLS[front]:
		kit.box(Vector3(at.x + size.x - sill.x - sill.z * 0.5, at.y + sill.y + 0.045, at.z - 0.06), Vector3(sill.z, 0.07, 0.13),
				STONE, &"", 0.0, 0.0)
	var x := at.x + (0.14 if random.randf() < 0.5 else size.x - 0.14)
	kit.surf = MapSurf.RUST
	var head := Vector3(x, at.y + size.y - 0.1, at.z - 0.16)
	Props.tube(kit, head, Vector3(x, at.y + 0.2, at.z - 0.16), 0.055, Color("34302c"), 5)
	Props.tube(kit, Vector3(x, at.y + 0.2, at.z - 0.16), Vector3(x, at.y + 0.05, at.z - 0.4), 0.055, Color("34302c"), 5)
	# A wire sagging from house to house.
	kit.surf = MapSurf.STEEL
	Props.cable(kit, Vector3(at.x, at.y + 3.0 + random.randf(), at.z - 0.08),
			Vector3(at.x + size.x, at.y + 2.9 + random.randf(), at.z - 0.08), 0.22, 0.014)


static func _roof(kit: MapKit, walls: SurfaceTool, tiles: SurfaceTool, kind: int, at: Vector3, wide: float,
		front: int, tint: Color, random: RandomNumberGenerator) -> void:
	var rise := random.randf_range(1.5, 2.6)
	var east := at.x + wide
	var back := at.z + DEEP
	var crest := 0.0
	if kind == 2:
		# A flat roof behind a parapet with a stone coping.
		kit.surf = MapSurf.CONCRETE_DIRTY
		kit.box(Vector3(at.x + wide * 0.5, at.y + 0.07, at.z), Vector3(wide + 0.12, 0.14, 0.3), STONE, &"", 0.0, 0.0)
		for x: float in [at.x, east]:
			kit.box(Vector3(x, at.y + 0.07, at.z + DEEP * 0.5), Vector3(0.3, 0.14, DEEP), STONE, &"", 0.0, 0.0)
		kit.box(Vector3(at.x + wide * 0.3, at.y + 0.5, at.z + 3.0), Vector3(1.6, 1.0, 1.4), Color("55564f"), &"", 0.0, 0.0)
		crest = 0.1
	elif kind == 0:
		# Ridge along the street.
		var eave := 0.28
		var mid := at.z + DEEP * 0.5
		var long := Vector2(DEEP * 0.5 + eave, rise).length()
		for side: float in [-1.0, 1.0]:
			var low := mid + side * (DEEP * 0.5 + eave)
			var under := at.y - rise * eave / (DEEP * 0.5)
			_quad(tiles, [Vector3(at.x - 0.15, under, low), Vector3(east + 0.15, under, low), Vector3(east + 0.15, at.y + rise, mid),
					Vector3(at.x - 0.15, at.y + rise, mid)],
					[Vector2(0, long / 2.2), Vector2(wide / 2.2, long / 2.2), Vector2(wide / 2.2, 0), Vector2(0, 0)],
					Vector3(0, DEEP * 0.5, side * rise).normalized(), tint)
		for x: float in [at.x, east]:
			var out := Vector3.LEFT if x == at.x else Vector3.RIGHT
			_quad(walls, [Vector3(x, at.y, at.z), Vector3(x, at.y, back), Vector3(x, at.y + rise, mid), Vector3(x, at.y + rise, mid)],
					[_spot(7, 0.4, 0.3), _spot(7, 3.0, 0.3), _spot(7, 1.7, 2.0), _spot(7, 1.7, 2.0)], out, tint.darkened(0.1))
		kit.surf = MapSurf.CONCRETE_DIRTY
		kit.box(Vector3(at.x + wide * 0.5, at.y + rise + 0.03, mid), Vector3(wide + 0.34, 0.11, 0.24), Color("5a4a42"), &"", 0.0, 0.0)
		# The gutter along the eaves.
		kit.surf = MapSurf.STEEL
		Props.tube(kit, Vector3(at.x - 0.15, at.y - 0.2, at.z - eave - 0.03), Vector3(east + 0.15, at.y - 0.2, at.z - eave - 0.03), 0.075, IRON, 6)
		crest = rise * 0.6
	else:
		# Gable to the yard.
		var mid := at.x + wide * 0.5
		var long := Vector2(wide * 0.5 + 0.2, rise).length()
		for side: float in [-1.0, 1.0]:
			var low := mid + side * (wide * 0.5 + 0.2)
			var under := at.y - rise * 0.2 / (wide * 0.5)
			_quad(tiles, [Vector3(low, under, at.z - 0.22), Vector3(low, under, back), Vector3(mid, at.y + rise, back),
					Vector3(mid, at.y + rise, at.z - 0.22)],
					[Vector2(0, long / 2.2), Vector2(DEEP / 2.2, long / 2.2), Vector2(DEEP / 2.2, 0), Vector2(0, 0)],
					Vector3(side * rise, wide * 0.5, 0).normalized(), tint)
			kit.surf = MapSurf.WOOD
			Props.tube(kit, Vector3(low, under, at.z - 0.22), Vector3(mid, at.y + rise, at.z - 0.22), 0.06, TIMBER, 4)
		_quad(walls, [Vector3(at.x, at.y, at.z), Vector3(east, at.y, at.z), Vector3(mid, at.y + rise, at.z), Vector3(mid, at.y + rise, at.z)],
				[_spot(front, 1.9, 0.0) + Vector2(0, -0.14), _spot(front, 3.9, 0.0) + Vector2(0, -0.14), _spot(front, 2.9, 1.0) + Vector2(0, -0.14),
				_spot(front, 2.9, 1.0) + Vector2(0, -0.14)], Vector3.FORWARD, tint.darkened(0.12))
		crest = rise * 0.75
	_chimney(kit, walls, at + Vector3(wide * random.randf_range(0.12, 0.88), crest, DEEP * random.randf_range(0.3, 0.6)), random)


## A brick stack with its pots, and now and then an aerial on it.
static func _chimney(kit: MapKit, walls: SurfaceTool, foot: Vector3, random: RandomNumberGenerator) -> void:
	var wide := random.randf_range(0.55, 1.0)
	var tall := random.randf_range(0.9, 1.5)
	var x0 := foot.x - wide * 0.5
	var faces := [[Vector3(x0 + wide, 0, -0.25), Vector3(x0, 0, -0.25), Vector3.FORWARD],
			[Vector3(x0, 0, -0.25), Vector3(x0, 0, 0.25), Vector3.LEFT], [Vector3(x0 + wide, 0, 0.25), Vector3(x0 + wide, 0, -0.25), Vector3.RIGHT]]
	for face: Array in faces:
		var a: Vector3 = face[0] + Vector3(0, foot.y - 0.4, foot.z)
		var b: Vector3 = face[1] + Vector3(0, foot.y - 0.4, foot.z)
		var up := Vector3(0, tall + 0.4, 0)
		_quad(walls, [a, b, b + up, a + up], [_spot(7, 0.3, 0.9), _spot(7, 0.3 + wide, 0.9), _spot(7, 0.3 + wide, 1.3 + tall), _spot(7, 0.3, 1.3 + tall)],
				face[2], Color(0.85, 0.82, 0.8))
	var head := Vector3(foot.x, foot.y + tall, foot.z)
	kit.surf = MapSurf.CONCRETE_DIRTY
	kit.box(head + Vector3(0, 0.05, 0), Vector3(wide + 0.14, 0.1, 0.64), STONE, &"", 0.0, 0.0)
	kit.surf = MapSurf.RUST
	for i in 1 + random.randi() % 3:
		kit.cylinder(Transform3D(Basis.IDENTITY, head + Vector3((i - 1) * wide * 0.3, 0.26, 0)), 0.095, 0.34, Color("6e4434"), &"", 7)
	if random.randf() < 0.5:
		kit.surf = MapSurf.STEEL
		var mast := head + Vector3(wide * 0.45, -0.3, 0)
		Props.tube(kit, mast, mast + Vector3(0, 2.0, 0), 0.022, IRON, 3)
		for k in 5:
			var half := 0.42 - k * 0.055
			Props.tube(kit, mast + Vector3(-half, 2.0 - k * 0.17, 0), mast + Vector3(half, 2.0 - k * 0.17, 0), 0.011, IRON, 3)


## Washing hung between upper windows and on a line in the lane.
static func _washing(kit: MapKit, random: RandomNumberGenerator) -> void:
	var cloths: Array[Color] = [Color("a8a49a"), Color("56636f"), Color("75493c"), Color("94896f"), Color("3f4a40")]
	for line: Array in [[Vector3(-30.0, 3.5, 35.4), 5.0], [Vector3(-4.0, 2.6, 34.6), 6.5], [Vector3(17.0, 3.7, 35.6), 4.5]]:
		var from: Vector3 = line[0]
		var run: float = line[1]
		kit.surf = MapSurf.STEEL
		Props.cable(kit, from, from + Vector3(run, 0, 0), 0.2, 0.01)
		var at := 0.25
		while at < run - 0.7:
			var wide := random.randf_range(0.35, 0.85)
			var tall := random.randf_range(0.45, 0.95)
			var t := (at + wide * 0.5) / run
			var hang := from + Vector3(at + wide * 0.5, -0.2 * 4.0 * t * (1.0 - t) - 0.01, 0.0)
			var tone: Color = cloths[random.randi() % cloths.size()]
			kit.surf = MapSurf.SACK
			# Two leaves that do not hang quite alike, so that it is cloth and not a board.
			for half: float in [-0.25, 0.25]:
				kit.box(hang + Vector3(half * wide, -tall * 0.5 - half * 0.08, half * 0.1), Vector3(wide * 0.52, tall, 0.012), tone, &"", half * 24.0, 0.0)
			at += wide + random.randf_range(0.08, 0.4)


## A low brick wall with its coping along the back lane.
static func _back_wall(kit: MapKit) -> void:
	kit.surf = MapSurf.CINDER
	kit.box(Vector3(-1.0, 0.55, 33.6), Vector3(82.0, 1.3, 0.3), Color("6a5248"), &"", 0.0, 0.0)
	kit.surf = MapSurf.CONCRETE_DIRTY
	kit.box(Vector3(-1.0, 1.25, 33.6), Vector3(82.0, 0.1, 0.42), STONE, &"", 0.0, 0.0)
