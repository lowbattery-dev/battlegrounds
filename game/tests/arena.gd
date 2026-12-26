extends BattleMap
## A small plain yard to fight in until the real maps are there: walls and crates, three ways across,
## spawns at both ends, walkable ground for bots and a plan picture.

const HALF := Vector2(30.0, 22.0)
const PLAN_SCALE := 8
const GROUND := Color("7d776a")
const WALL := Color("8b8578")
const CRATE := Color("6f6248")
const BLUE := Color("4f6473")

## Solid things as [x, z, wide, deep, tall, colour].
const SOLIDS := [
	[-18.0, -8.0, 1.0, 12.0, 3.2, WALL], [18.0, 8.0, 1.0, 12.0, 3.2, WALL],
	[-18.0, 13.0, 1.0, 8.0, 3.2, WALL], [18.0, -13.0, 1.0, 8.0, 3.2, WALL],
	[0.0, 0.0, 12.0, 4.0, 3.0, BLUE], [-9.0, -12.0, 6.0, 2.4, 2.6, BLUE], [9.0, 12.0, 6.0, 2.4, 2.6, BLUE],
	[-8.0, 7.0, 2.4, 6.0, 2.6, WALL], [8.0, -7.0, 2.4, 6.0, 2.6, WALL],
	[3.0, -15.0, 1.4, 1.4, 1.1, CRATE], [-3.0, 15.0, 1.4, 1.4, 1.1, CRATE], [-12.0, 0.0, 1.6, 1.6, 1.1, CRATE],
	[12.0, 0.0, 1.6, 1.6, 1.1, CRATE], [0.0, 9.0, 3.0, 1.0, 1.1, CRATE], [0.0, -9.0, 3.0, 1.0, 1.1, CRATE],
	[-24.0, 0.0, 1.0, 7.0, 3.0, WALL], [24.0, 0.0, 1.0, 7.0, 3.0, WALL],
	[11.0, -18.0, 1.0, 8.0, 3.0, WALL], [-11.0, 18.0, 1.0, 8.0, 3.0, WALL],
]


func _ready() -> void:
	title = "Test Yard"
	var atmosphere := MapAtmosphere.new()
	add_child(atmosphere)
	add_child(Grade.new({&"contrast": 1.03, &"saturation": 0.9}))
	region = NavigationRegion3D.new()
	add_child(region)
	var kit := MapKit.new()
	region.add_child(kit)
	kit.box(Vector3(0.0, -0.5, 0.0), Vector3(HALF.x * 2.0, 1.0, HALF.y * 2.0), GROUND, &"concrete")
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.0, 2.0, side * (HALF.y + 0.5)), Vector3(HALF.x * 2.0 + 2.0, 4.0, 1.0), WALL, &"concrete")
		kit.box(Vector3(side * (HALF.x + 0.5), 2.0, 0.0), Vector3(1.0, 4.0, HALF.y * 2.0), WALL, &"concrete")
	for solid: Array in SOLIDS:
		kit.box(Vector3(solid[0], solid[4] * 0.5, solid[1]), Vector3(solid[2], solid[4], solid[3]), solid[5],
				&"wood" if solid[5] == CRATE else &"metal" if solid[5] == BLUE else &"concrete")
	kit.finish()
	_add_spawns()
	_bake()
	_draw_plan()


## Lantern starts west, Corvane east, and a few places in between are anyone's.
func _add_spawns() -> void:
	for side: float in [-1.0, 1.0]:
		for z: float in [-18.0, -12.0, -5.0, 2.0, 9.0, 16.0]:
			_spawn(Vector3(side * 27.0, 0.02, z), 90.0 * side, Teams.LANTERN if side < 0.0 else Teams.CORVANE)
		for z: float in [-10.0, 12.0]:
			_spawn(Vector3(side * 21.0, 0.02, z), 90.0 * side, Teams.LANTERN if side < 0.0 else Teams.CORVANE)
	for spot: Vector2 in [Vector2(-5, -19), Vector2(5, 19), Vector2(-14, 19), Vector2(14, -19), Vector2(-4, 4), Vector2(4, -4)]:
		_spawn(Vector3(spot.x, 0.02, spot.y), rad_to_deg(atan2(spot.x, spot.y)), Teams.NONE)


func _spawn(at: Vector3, facing: float, side: int) -> void:
	var spawn := Spawn.new()
	spawn.at = Transform3D(Basis(Vector3.UP, deg_to_rad(facing)), at)
	spawn.side = side
	spawns.append(spawn)


func _bake() -> void:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.agent_radius = 0.5
	mesh.agent_height = 1.75
	mesh.agent_max_climb = 0.25
	# Nothing above the walls, or their tops would count as floor.
	mesh.filter_baking_aabb = AABB(Vector3(-HALF.x, -1.0, -HALF.y), Vector3(HALF.x * 2.0, 1.6, HALF.y * 2.0))
	region.navigation_mesh = mesh
	region.bake_navigation_mesh(false)


func _draw_plan() -> void:
	plan_rect = Rect2(-HALF.x, -HALF.y, HALF.x * 2.0, HALF.y * 2.0)
	var image := Image.create_empty(int(plan_rect.size.x) * PLAN_SCALE, int(plan_rect.size.y) * PLAN_SCALE, false, Image.FORMAT_RGBA8)
	image.fill(Color("5d5a52"))
	for solid: Array in SOLIDS:
		var rect := Rect2(solid[0] - solid[2] * 0.5, solid[1] - solid[3] * 0.5, solid[2], solid[3])
		var at := Rect2i((rect.position - plan_rect.position) * PLAN_SCALE, rect.size * PLAN_SCALE)
		image.fill_rect(at, Color("b9b4a6") if solid[4] > 2.0 else Color("8d8877"))
	plan = ImageTexture.create_from_image(image)
