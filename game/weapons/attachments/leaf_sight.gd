extends Object
## The launcher's own sight: a thin ladder that flips up beside the rifle. The bead at the top is where the
## grenade leaves; put a target on one of the bars below it and the grenade lands there at that many metres.

const Projectiles := preload("res://weapons/projectile.gd")
## From the eye to the ladder when aiming through it.
const EYE := 0.24
## The distances marked, in metres.
const MARKS: Array[int] = [20, 35, 50]
## The held gun's field of view; the world's comes from the settings.
const HELD_FOV := 52.0
const STEEL := Color(0.085, 0.09, 0.095)
const BEAD := Color(0.85, 0.82, 0.6)
const BAR := 0.0016
## Which of seven strokes each figure has: top, top right, bottom right, bottom, bottom left, top left, middle.
const FIGURES := {0: "abcdef", 2: "abged", 3: "abgcd", 5: "afgcd"}


## How far above the line of sight a grenade must leave to land at this distance, in radians.
static func elevation(metres: int, data: WeaponData) -> float:
	return 0.5 * asin(Projectiles.GRAVITY * data.shot_drop * metres / (data.shot_speed * data.shot_speed))


## How far below the bead the bar for this distance sits.
static func below(metres: int, data: WeaponData) -> float:
	var world := deg_to_rad(Player.vertical_fov(Settings.num(&"fov")) * data.aim_zoom)
	return EYE * tan(elevation(metres, data)) * tan(deg_to_rad(HELD_FOV) * 0.5) / tan(world * 0.5)


## A model of one part, "body", with the bead at the origin and its foot at "drop" below.
static func model(data: WeaponData, drop: float) -> GunModel:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := below(MARKS[-1], data)
	# The foot and the bracket back to the gun.
	_box(tool, Vector3(0.0, -drop, 0.0), Vector3(0.012, 0.006, 0.009), STEEL)
	_box(tool, Vector3(0.011, -drop, 0.0), Vector3(0.024, 0.004, 0.006), STEEL)
	_box(tool, Vector3(0.0, -(low + drop) * 0.5, 0.0), Vector3(BAR, drop - low, BAR), STEEL)
	for side: float in [-1.0, 1.0]:
		_box(tool, Vector3(side * 0.011, -low * 0.5, 0.0), Vector3(BAR, low + BAR, BAR * 2.0), STEEL)
	_box(tool, Vector3(0.0, -low, 0.0), Vector3(0.022, BAR, BAR), STEEL)
	# The bead: a post with a pale head.
	_box(tool, Vector3(0.0, -0.004, 0.0), Vector3(BAR * 0.7, 0.006, BAR), STEEL)
	_box(tool, Vector3.ZERO, Vector3(0.0022, 0.0022, 0.0014), BEAD)
	for metres in MARKS:
		var y := -below(metres, data)
		# A bar from each side, open in the middle so the target is not covered.
		for side: float in [-1.0, 1.0]:
			_box(tool, Vector3(side * 0.0068, y, 0.0), Vector3(0.0076, BAR * 0.8, BAR), BEAD)
		_number(tool, metres, Vector3(-0.0215, y, 0.0))
	tool.generate_normals()
	var out := GunModel.new()
	out.parts = {&"body": tool.commit()} as Dictionary[StringName, Mesh]
	return out


static func _number(tool: SurfaceTool, value: int, at: Vector3) -> void:
	var wide := 0.0034
	var tall := 0.0062
	var digits := str(value)
	# A plate behind, so the pale figures read against sky and ground alike.
	_box(tool, at + Vector3(0.0, 0.0, -0.0006), Vector3(0.0118, 0.0088, 0.0008), STEEL)
	for i in digits.length():
		var middle := at + Vector3((i - 0.5) * 0.0052, 0.0, 0.0002)
		for stroke in String(FIGURES[int(digits[i])]):
			var level: float = {"a": 0.5, "g": 0.0, "d": -0.5}.get(stroke, 0.25 if stroke in "bf" else -0.25)
			var across: float = {"b": 0.5, "c": 0.5, "e": -0.5, "f": -0.5}.get(stroke, 0.0)
			var size := Vector3(wide, 0.0009, 0.0006) if stroke in "agd" else Vector3(0.0009, tall * 0.5, 0.0006)
			_box(tool, middle + Vector3(across * wide, level * tall, 0.0), size, BEAD)


## A box with its colour in the corners and its steel in the texture coordinates, as the gun shader reads it.
static func _box(tool: SurfaceTool, at: Vector3, size: Vector3, colour: Color) -> void:
	var box := BoxMesh.new()
	box.size = size
	var arrays := box.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		tool.set_color(colour)
		tool.set_uv(Vector2(0.35, 0.55) if colour == STEEL else Vector2(0.0, 0.8))
		tool.add_vertex(points[index] + at)
