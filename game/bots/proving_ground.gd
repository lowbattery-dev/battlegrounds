class_name ProvingGround
extends BattleMap
## A plain little map for trying the bots on: walls, crates, stairs, a two-storey house, a ledge to
## climb and a long lane, with a baked navigation mesh. Made of boxes; it is not meant to be looked at.

const SIZE := Vector2(60.0, 45.0)
const WALL := Color(0.55, 0.53, 0.5)
const CRATE := Color(0.55, 0.42, 0.25)
const FLOOR := Color(0.36, 0.37, 0.38)

var _solid := StaticBody3D.new()
var _materials := {}


func _ready() -> void:
	title = "Proving ground"
	plan_rect = Rect2(-SIZE * 0.5, SIZE)
	region = NavigationRegion3D.new()
	add_child(region)
	_solid.collision_layer = 1
	region.add_child(_solid)
	_build()
	_bake()
	_add_spawns()


func _box(at: Vector3, size: Vector3, color: Color = WALL) -> void:
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size
	shape.shape = form
	shape.position = at
	_solid.add_child(shape)
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_materials[color] = material
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	view.material_override = _materials[color]
	view.position = at
	add_child(view)


## A box standing on the floor at x, z.
func _stand(x: float, z: float, width: float, depth: float, height: float, color: Color = WALL) -> void:
	_box(Vector3(x, height * 0.5, z), Vector3(width, height, depth), color)


func _build() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(SIZE.x, 1.0, SIZE.y), FLOOR)
	for side: float in [-1.0, 1.0]:
		_stand(side * (SIZE.x * 0.5 + 0.5), 0.0, 1.0, SIZE.y, 4.0)
		_stand(0.0, side * (SIZE.y * 0.5 + 0.5), SIZE.x + 2.0, 1.0, 4.0)
	# The long lane along the north, split off by a broken wall.
	for x: float in [-20.0, -2.0, 16.0]:
		_stand(x, -13.0, 12.0, 0.6, 3.0)
	for spot: Vector2 in [Vector2(-14, -19), Vector2(-3, -16.5), Vector2(9, -20), Vector2(19, -17)]:
		_stand(spot.x, spot.y, 2.2, 1.2, 1.1, CRATE)
	# The house in the middle.
	_house(Vector3(0.0, 0.0, 0.0))
	# Crates and walls in the yards.
	for side: float in [-1.0, 1.0]:
		_stand(side * 18.0, -4.0 * side, 0.6, 9.0, 2.6)
		_stand(side * 13.0, 6.0, 2.4, 2.4, 1.1, CRATE)
		_stand(side * 14.0, -6.0, 3.0, 1.0, 1.1, CRATE)
		_stand(side * 23.0, 9.0, 1.2, 3.0, 2.2, CRATE)
		_stand(side * 24.0, -7.0, 2.0, 2.0, 1.1, CRATE)
		_stand(side * 9.0, 14.0, 4.0, 0.6, 1.15)
		_stand(side * 20.0, 17.0, 0.6, 6.0, 3.0)
	_stand(0.0, 11.0, 6.0, 0.6, 2.6)
	_stand(0.0, 17.5, 2.0, 2.0, 1.1, CRATE)
	# A ledge in the south that has to be climbed.
	_stand(-4.0, 20.5, 5.0, 4.0, 1.2, CRATE)


## Two floors: doors east and west below, windows above, stairs along the north wall inside.
func _house(at: Vector3) -> void:
	var half := Vector2(5.0, 4.0)
	for side: float in [-1.0, 1.0]:
		# East and west walls, with a door below and a window above.
		for part: float in [-1.0, 1.0]:
			_box(at + Vector3(side * half.x, 1.5, part * 2.45), Vector3(0.4, 3.0, 3.1))
			_box(at + Vector3(side * half.x, 4.3, part * 2.65), Vector3(0.4, 2.6, 2.7))
		_box(at + Vector3(side * half.x, 2.75, 0.0), Vector3(0.4, 0.5, 1.8))
		_box(at + Vector3(side * half.x, 3.45, 0.0), Vector3(0.4, 0.9, 2.6))
		# North and south walls.
		_box(at + Vector3(0.0, 1.5, side * half.y), Vector3(10.4, 3.0, 0.4))
		for part: float in [-1.0, 1.0]:
			_box(at + Vector3(part * 3.2, 4.3, side * half.y), Vector3(3.8, 2.6, 0.4))
		_box(at + Vector3(0.0, 3.45, side * half.y), Vector3(2.6, 0.9, 0.4))
	# The upper floor, open over the stairs.
	_box(at + Vector3(0.0, 2.88, 0.8), Vector3(9.6, 0.24, 6.0))
	_box(at + Vector3(-3.9, 2.88, -3.0), Vector3(1.8, 0.24, 1.6))
	for i in 12:
		var height := 0.25 * (i + 1)
		_box(at + Vector3(3.6 - i * 0.55, height * 0.5, -2.9), Vector3(0.55, height, 1.6))


func _bake() -> void:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.agent_radius = 0.5
	mesh.agent_height = 1.75
	mesh.agent_max_climb = 0.5
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, region)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	region.navigation_mesh = mesh
	var link := NavigationLink3D.new()
	link.start_position = Vector3(-4.0, 0.2, 17.7)
	link.end_position = Vector3(-4.0, 1.45, 19.4)
	add_child(link)


func _add_spawns() -> void:
	for i in 8:
		for team: int in [Teams.LANTERN, Teams.CORVANE]:
			var side := -1.0 if team == Teams.LANTERN else 1.0
			var spawn := Spawn.new()
			spawn.side = team
			spawn.at = Transform3D(Basis(Vector3.UP, side * PI * 0.5), position + Vector3(side * 27.5, 0.05, -14.0 + i * 4.0))
			spawns.append(spawn)
