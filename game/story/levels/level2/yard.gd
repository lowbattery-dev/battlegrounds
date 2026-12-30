extends Node3D
## What mission 2 adds to Switchyard: the goods van whose doors are chained, the wagon that is shunted
## into the middle of the fight, the numbers on the two tank cars, and a walking mesh for each state of
## the yard. Made once per mission; reset() puts everything back for a restart.

const ART := "res://art/story/level2/"
const WAGON_SHADER := preload("res://maps/switchyard/wagon.gdshader")
## The chained van stands where the map's western open van stands.
const CAR := Vector3(-13.0, 0.0, 3.2)
## Where its doorway faces, for markers and the hold-F on the lock.
const LOCK := Vector3(-13.0, 2.03, 1.73)
## The shunted wagon rolls from here to there (middle of the wagon, on the third track).
const ROLL_FROM := -3.7
const ROLL_TO := 1.7
const ROLL_Z := 3.2
const ROLL_HALF := 3.5
const TANK_6 := Vector3(3.25, 0.0, -16.5)
const TANK_7 := Vector3(14.75, 0.0, -16.5)
## A closed goods van left standing on the platform track, between the yard and the fence.
const PARKED := Vector3(-23.5, 0.0, 7.7)
## The signal cabin's operating floor, and the stair at its east end.
const UP := 2.8
const STAIR_FOOT := Vector3(10.1, 0.05, -2.9)
const STAIR_TOP := Vector3(4.6, 2.85, -2.6)
## The map's handrail across the east landing, between the stair and the end door.
const OLD_RAIL := AABB(Vector3(3.94, 3.7, -2.23), Vector3(1.32, 0.22, 0.1))
## The map's unseen wall beside that stair, which reaches too near the landing for anybody to turn there.
const OLD_WALL := Vector3(7.4, 3.3, -2.1)

var map: BattleMap
var door_open := false
var rolled := false

var _leaves: Array[Node3D] = []
var _chains: Array[Node3D] = []
var _lock: Node3D
var _door_shape: CollisionShape3D
var _wagon: AnimatableBody3D
var _meshes := {}
var _clock := -1.0
var _rolling := -1.0
var _sounds := 0


func _init(on: BattleMap) -> void:
	map = on


func _ready() -> void:
	_swap_the_van()
	_wagon = _shunted()
	_standing_wagon()
	_numbers()
	_ramp_lips()
	_gallery()
	for state: Array in [[false, false], [true, false], [true, true]]:
		_meshes[state] = _walk_mesh(state[0], state[1])
	reset(false, false)


## Put doors and wagon as they should be, at once.
func reset(open: bool, moved: bool) -> void:
	door_open = open
	rolled = moved
	_clock = -1.0
	_rolling = -1.0
	_sounds = 0
	for i in 2:
		_leaves[i].position = CAR + Vector3((-1.14 if i == 0 else 1.14) if open else 0.0, 0.0, 0.0)
		_chains[i].visible = not open
		_chains[i].rotation = Vector3.ZERO
	_lock.visible = not open
	_door_shape.set_deferred(&"disabled", open)
	_wagon.position = Vector3(ROLL_TO if moved else ROLL_FROM, 0.0, ROLL_Z)
	_apply_walk()


## The chain parts, falls, and the doors are pushed apart.
func open_the_door() -> void:
	if door_open:
		return
	door_open = true
	_clock = 0.0
	Sfx.play_at(&"ping_steel", LOCK, 2.0)
	Sfx.play_at(&"catch_slap", LOCK)


## The wagon on the third track is shunted east: it closes one way through and opens another.
func shunt() -> void:
	if rolled:
		return
	rolled = true
	_rolling = 0.0
	Sfx.play_at(&"impact_metal", _wagon.position + Vector3(-ROLL_HALF, 0.8, 0.0), 8.0)


func is_rolling() -> bool:
	return _rolling >= 0.0


## Nobody may stand where the wagon is going.
func path_is_clear(of_whom: Array) -> bool:
	for who: Node3D in of_whom:
		var at := who.global_position
		if absf(at.z - ROLL_Z) < 1.9 and at.x > ROLL_FROM + ROLL_HALF - 0.4 and at.x < ROLL_TO + ROLL_HALF + 1.0:
			return false
	return true


func _physics_process(delta: float) -> void:
	if _clock >= 0.0:
		_clock += delta
		_fall_and_slide()
	if _rolling >= 0.0:
		_roll(delta)


func _fall_and_slide() -> void:
	# The two ends of the chain swing down on their bars and the lock drops.
	var down := clampf(_clock / 0.45, 0.0, 1.0)
	for i in 2:
		_chains[i].rotation.z = (-1.35 if i == 0 else 1.35) * down * down
	_lock.position.y = lerpf(LOCK.y, 0.06, down * down)
	_lock.rotation.z = down * 1.2
	if _clock > 0.45 and _sounds < 1:
		_sounds = 1
		Sfx.play_at(&"gun_drop", LOCK + Vector3.DOWN, -2.0)
	# Then the doors grind along their runner.
	var slide := smoothstep(0.55, 1.9, _clock)
	for i in 2:
		_leaves[i].position.x = CAR.x + (-1.14 if i == 0 else 1.14) * slide
		_chains[i].visible = slide < 0.02
	if _clock > 0.6 and _sounds < 2:
		_sounds = 2
		Sfx.play_at(&"handle_pull", LOCK, 6.0)
		_door_shape.set_deferred(&"disabled", true)
	if _clock > 2.0:
		_clock = -1.0
		Sfx.play_at(&"impact_wood", LOCK, 4.0)
		_apply_walk()


func _roll(delta: float) -> void:
	_rolling += delta
	var time := 2.6
	var share := clampf(_rolling / time, 0.0, 1.0)
	var was := _wagon.position.x
	_wagon.position.x = lerpf(ROLL_FROM, ROLL_TO, share * share * (3.0 - 2.0 * share))
	# A clank from the wheels at each rail joint.
	if floorf(was / 0.9) != floorf(_wagon.position.x / 0.9):
		Sfx.play_at(&"step_metal", _wagon.position + Vector3(randf_range(-2.0, 2.0), 0.4, 0.0), 9.0)
	if share >= 1.0:
		_rolling = -1.0
		Sfx.play_at(&"impact_metal", _wagon.position + Vector3(ROLL_HALF, 0.8, 0.0), 10.0)
		_apply_walk()


func _apply_walk() -> void:
	map.region.navigation_mesh = _meshes[[door_open, rolled]] if _meshes.has([door_open, rolled]) else _meshes[[false, false]]


# ---------------------------------------------------------------- the chained van

func _swap_the_van() -> void:
	# The map's own open van steps aside for one with its north doors shut.
	for view: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		if view.global_position.distance_to(CAR) < 0.05 and view.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			view.visible = false
	var paint := ShaderMaterial.new()
	paint.shader = WAGON_SHADER
	paint.set_shader_parameter(&"wear", load(ART + "car_chained_wear.jpg"))
	paint.set_shader_parameter(&"paint_tex", load("res://art/switchyard/paint.jpg"))
	paint.set_shader_parameter(&"rust_tex", load("res://art/switchyard/rust.jpg"))
	paint.set_shader_parameter(&"wood_tex", load("res://art/switchyard/wood.jpg"))
	paint.set_shader_parameter(&"tint", Color("7c382a"))
	map.light(paint)
	_model("car_chained", CAR, paint)
	for side in ["leaf_w", "leaf_e"]:
		_leaves.append(_model(side, CAR, paint))
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.36, 0.33, 0.3)
	iron.albedo_texture = load("res://art/switchyard/rust.jpg")
	iron.uv1_triplanar = true
	iron.uv1_scale = Vector3.ONE * 3.0
	iron.metallic = 0.85
	iron.roughness = 0.42
	# Each half hangs from its bar, so that it can swing when cut.
	var bar := CAR + Vector3(0.0, 2.14, -1.45)
	_chains.append(_model("chain_w", bar + Vector3(-0.6, 0.0, 0.0), iron))
	_chains.append(_model("chain_e", bar + Vector3(0.6, 0.0, 0.0), iron))
	_lock = _model("padlock", LOCK + Vector3.UP * 0.01, null)
	var body := StaticBody3D.new()
	body.set_meta(&"surface", &"wood")
	add_child(body)
	_door_shape = _box(Vector3(2.4, 2.4, 0.12), CAR + Vector3(0.0, 2.35, -1.38))
	body.add_child(_door_shape)


func _model(part: String, at: Vector3, paint: Material) -> Node3D:
	var made := (load(ART + part + ".glb") as PackedScene).instantiate() as Node3D
	add_child(made)
	made.position = at
	if paint:
		for mesh: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = paint
	return made


func _box(size: Vector3, at: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	return shape


## The plank ramps end a finger's width under the wagon floor, which stops a walking player dead at the
## doorway: a sliver of wedge over each lip takes him in.
func _ramp_lips() -> void:
	var body := StaticBody3D.new()
	body.set_meta(&"surface", &"wood")
	add_child(body)
	for middle: float in [-13.0, 11.0]:
		for side: float in [-1.0, 1.0]:
			var points := PackedVector3Array()
			for x: float in [middle + side * 0.3 - 0.75, middle + side * 0.3 + 0.75]:
				for corner: Vector2 in [Vector2(1.72, 0.956), Vector2(1.72, 0.85), Vector2(1.34, 1.166), Vector2(1.34, 1.05)]:
					points.append(Vector3(x, corner.y, CAR.z + side * corner.x))
			var shape := CollisionShape3D.new()
			var wedge := ConvexPolygonShape3D.new()
			wedge.points = points
			shape.shape = wedge
			body.add_child(shape)


# ---------------------------------------------------------------- the way up into the cabin

## The map's end stairs stop at a landing beside the end door, not before it: nobody could get upstairs.
## The level widens the east landing into a little gallery that reaches the door, with its own rails, and
## takes out the one handrail that would now stand across the way. It belongs to the map's node, so that
## the walking mesh made below finds it.
func _gallery() -> void:
	_cut_out(OLD_RAIL)
	_shorten(OLD_WALL, 0.65)
	var body := StaticBody3D.new()
	body.name = "CabinGallery"
	body.set_meta(&"surface", &"wood")
	map.add_child(body)
	var wood: Texture2D = load("res://art/switchyard/wood.jpg")
	var boards := _plain(Color("8f8771"), wood, 0.8)
	var posts := _plain(Color("665849"), wood, 0.75)
	var iron := _plain(Color("4a5258"), load("res://art/switchyard/rust.jpg"), 0.55)
	for i in 6:
		_slab(body, Vector3(1.8, 0.14, 0.244), Vector3(4.9, UP - 0.07, -2.025 + i * 0.25), boards)
	body.add_child(_box(Vector3(1.8, 0.14, 1.5), Vector3(4.9, UP - 0.07, -1.4)))
	# The beam under its outer edge and the two posts that carry it.
	_slab(body, Vector3(0.1, 0.16, 1.5), Vector3(5.73, UP - 0.22, -1.4), posts)
	for z: float in [-0.72, -2.08]:
		_slab(body, Vector3(0.1, UP - 0.14, 0.1), Vector3(5.73, (UP - 0.14) * 0.5, z), posts)
	for at: Vector3 in [Vector3(4.12, 0.0, -0.68), Vector3(4.95, 0.0, -0.68), Vector3(5.77, 0.0, -0.68),
			Vector3(5.77, 0.0, -1.43), Vector3(5.77, 0.0, -2.18), Vector3(5.22, 0.0, -2.18)]:
		_slab(body, Vector3(0.06, 1.0, 0.06), at + Vector3.UP * (UP + 0.5), iron)
	for high: float in [UP + 1.0, UP + 0.55]:
		_slab(body, Vector3(1.72, 0.05, 0.05), Vector3(4.92, high, -0.68), iron)
		_slab(body, Vector3(0.05, 0.05, 1.5), Vector3(5.77, high, -1.4), iron)
		_slab(body, Vector3(0.55, 0.05, 0.05), Vector3(5.49, high, -2.18), iron)
	body.add_child(_box(Vector3(1.8, 1.1, 0.06), Vector3(4.9, UP + 0.55, -0.66)))
	body.add_child(_box(Vector3(0.06, 1.1, 1.5), Vector3(5.79, UP + 0.55, -1.4)))


func _plain(color: Color, picture: Texture2D, rough: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color.lightened(0.25)
	paint.albedo_texture = picture
	paint.uv1_triplanar = true
	paint.uv1_scale = Vector3.ONE * 0.9
	paint.roughness = rough
	return paint


func _slab(under: Node3D, size: Vector3, at: Vector3, paint: Material) -> void:
	var view := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	view.mesh = box
	view.material_override = paint
	view.position = at
	under.add_child(view)


## Cut "off" metres from the near (western) end of the map's box shape that sits at "where". The shape is
## copied first: the map's own is shared with the next match.
func _shorten(where: Vector3, off: float) -> void:
	for node: CollisionShape3D in map.find_children("*", "CollisionShape3D", true, false):
		if node.shape is BoxShape3D and node.global_position.distance_to(where) < 0.05:
			var shape := node.shape.duplicate() as BoxShape3D
			shape.size.x -= off
			node.shape = shape
			node.position.x += off * 0.5


## Take the triangles that lie wholly inside "where" out of the map's meshes (on copies: the map's own
## stay as they are for the next match).
func _cut_out(where: AABB) -> void:
	for view: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		var mesh := view.mesh as ArrayMesh
		if mesh == null or not (view.global_transform * mesh.get_aabb()).intersects(where):
			continue
		var made := ArrayMesh.new()
		var cut := 0
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
			var kept := PackedInt32Array()
			for i in range(0, order.size(), 3):
				var within := true
				for k in 3:
					within = within and where.has_point(view.global_transform * points[order[i + k]])
				if within:
					cut += 1
				else:
					kept.append_array(order.slice(i, i + 3))
			arrays[Mesh.ARRAY_INDEX] = kept
			made.add_surface_from_arrays(mesh.surface_get_primitive_type(surface), arrays, [], {}, mesh.surface_get_format(surface))
			made.surface_set_material(surface, mesh.surface_get_material(surface))
		if cut > 0:
			view.mesh = made


# ---------------------------------------------------------------- the wagon that is shunted

## The brake van of the map's own rolling stock, on wheels of its own.
func _shunted() -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.set_meta(&"surface", &"metal")
	body.sync_to_physics = false
	add_child(body)
	var paint: ShaderMaterial = SwitchyardWagons._paint(map as Switchyard, "van", Color("59644c"))
	var view: MeshInstance3D = SwitchyardWagons._view(map as Switchyard, "van", Transform3D.IDENTITY, paint)
	view.reparent(body, false)
	body.add_child(_box(Vector3(4.9, 3.0, 2.7), Vector3(0.0, 2.25, 0.0)))
	for end: float in [-1.0, 1.0]:
		body.add_child(_box(Vector3(1.05, 0.41, 2.7), Vector3(end * 2.97, 0.95, 0.0)))
		body.add_child(_box(Vector3(1.24, 0.84, 2.1), Vector3(end * (ROLL_HALF - 1.45), 0.42, 0.0)))
	return body


## The wagon the way out goes under: solid above the height of a man lying flat, open between its wheels.
func _standing_wagon() -> void:
	var yard_map := map as Switchyard
	var paint: ShaderMaterial = SwitchyardWagons._paint(yard_map, "boxcar", Color("6e4434"))
	var view: MeshInstance3D = SwitchyardWagons._view(yard_map, "boxcar", Transform3D(Basis.IDENTITY, PARKED), paint)
	view.reparent(self)
	var body := StaticBody3D.new()
	body.set_meta(&"surface", &"metal")
	add_child(body)
	var clear := SwitchyardWagons.CLEAR
	var half := SwitchyardWagons.half_of("boxcar")
	body.add_child(_box(Vector3(half * 2.0, 3.95 - clear, 2.8), PARKED + Vector3(0.0, (3.95 + clear) * 0.5, 0.0)))
	for end: float in [-1.0, 1.0]:
		body.add_child(_box(Vector3(1.24, clear + 0.1, 2.1), PARKED + Vector3(end * (half - 1.45), (clear + 0.1) * 0.5, 0.0)))


# ---------------------------------------------------------------- the numbers on the tank cars

## A stencilled 6 and 7 in white on each side of the two tank cars: the player must know which they are.
func _numbers() -> void:
	for pair: Array in [["6", TANK_6], ["7", TANK_7]]:
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = _digit(pair[0])
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paint.alpha_scissor_threshold = 0.5
		paint.roughness = 0.65
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		for side: float in [1.0, -1.0]:
			var view := MeshInstance3D.new()
			view.mesh = _round_the_barrel(0.72, 1.0, 1.252)
			view.material_override = paint
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(view)
			view.position = (pair[1] as Vector3) + Vector3(-2.35 * side, 2.45, 0.0)
			view.rotation.y = 0.0 if side > 0.0 else PI


## A strip that hugs the tank: "wide" along it, "tall" round it, facing +z.
func _round_the_barrel(wide: float, tall: float, radius: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 8
	for i in steps:
		var corners: Array[Array] = []
		for k in [i, i + 1]:
			var turn: float = (0.5 - float(k) / steps) * tall / radius
			var normal := Vector3(0.0, sin(turn), cos(turn))
			corners.append([Vector3(-wide * 0.5, 0.0, 0.0) + normal * radius, Vector2(0.0, float(k) / steps), normal])
			corners.append([Vector3(wide * 0.5, 0.0, 0.0) + normal * radius, Vector2(1.0, float(k) / steps), normal])
		for at: int in [0, 1, 2, 1, 3, 2]:
			tool.set_normal(corners[at][2])
			tool.set_uv(corners[at][1])
			tool.add_vertex(corners[at][0])
	return tool.commit()


func _digit(which: String) -> ImageTexture:
	var strokes: Array[PackedVector2Array] = []
	if which == "7":
		strokes = [PackedVector2Array([Vector2(24, 34), Vector2(108, 34), Vector2(52, 158)])]
	else:
		var six := PackedVector2Array([Vector2(98, 40)])
		for i in 14:
			var t := i / 13.0
			six.append(Vector2(68, 34).lerp(Vector2(30, 118), t) + Vector2(-sin(t * PI) * 14.0, 0.0))
		for i in range(1, 21):
			var a := PI - TAU * i / 20.0
			six.append(Vector2(66, 118) + Vector2(cos(a) * 36.0, sin(a) * 38.0))
		strokes = [six]
	var noise := FastNoiseLite.new()
	noise.seed = int(which)
	noise.frequency = 0.09
	var image := Image.create(132, 192, true, Image.FORMAT_RGBA8)
	for y in 192:
		for x in 132:
			var at := Vector2(x, y)
			var near := 1000.0
			for stroke in strokes:
				for i in stroke.size() - 1:
					near = minf(near, at.distance_to(Geometry2D.get_closest_point_to_segment(at, stroke[i], stroke[i + 1])))
			var wear := noise.get_noise_2d(x, y)
			# The bridges a stencil leaves, and paint that has flaked.
			var bridge := absf(y - 96.0) < 4.0 and which == "7" or which == "6" and (absf(x - 66.0) < 4.0 and (y > 130 or y < 60))
			var on := near < 13.0 + wear * 4.0 and not bridge and noise.get_noise_2d(x * 3.1 + 70.0, y * 3.1) < 0.42
			var tone := 0.74 + wear * 0.14
			image.set_pixel(x, y, Color(tone, tone * 0.96, tone * 0.86, 1.0 if on else 0.0))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


# ---------------------------------------------------------------- where feet can go

## The map's walking mesh made again with the shut door and the shunted wagon in the way.
func _walk_mesh(open: bool, moved: bool) -> NavigationMesh:
	var mesh := map.region.navigation_mesh.duplicate() as NavigationMesh
	mesh.clear()
	mesh.filter_baking_aabb = map.call(&"_bounds")
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, map)
	var at := ROLL_TO if moved else ROLL_FROM
	_block(source, Rect2(at - ROLL_HALF - 1.0, ROLL_Z - 1.8, ROLL_HALF * 2.0 + 2.0, 3.6))
	# The standing wagon: people go round it, only the player and those told to crawl go under.
	_block(source, Rect2(PARKED.x - 5.2, PARKED.z - 1.8, 10.4, 3.6))
	if not open:
		_block(source, Rect2(CAR.x - 1.5, CAR.z - 1.9, 3.0, 0.9))
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	_keep_the_ground(mesh)
	return mesh


func _block(source: NavigationMeshSourceGeometryData3D, area: Rect2) -> void:
	source.add_projected_obstruction(PackedVector3Array([Vector3(area.position.x, 0.0, area.position.y), Vector3(area.end.x, 0.0, area.position.y),
			Vector3(area.end.x, 0.0, area.end.y), Vector3(area.position.x, 0.0, area.end.y)]), -0.5, 3.0, true)


## Wagon roofs and crate lids come out as islands nobody can reach: keep the yard and what joins it.
func _keep_the_ground(mesh: NavigationMesh) -> void:
	var points := mesh.get_vertices()
	var group: Array[int] = []
	var polygons: Array[PackedInt32Array] = []
	for p in mesh.get_polygon_count():
		polygons.append(mesh.get_polygon(p))
		group.append(p)
	var find := func(i: int) -> int:
		while group[i] != i:
			group[i] = group[group[i]]
			i = group[i]
		return i
	var seen := {}
	for p in polygons.size():
		for index in polygons[p]:
			var key := Vector3i((points[index] * 20.0).round())
			if seen.has(key):
				group[find.call(p)] = find.call(seen[key])
			else:
				seen[key] = p
	var size := {}
	for p in polygons.size():
		var root: int = find.call(p)
		size[root] = size.get(root, 0) + 1
	var yard := 0
	for root: int in size:
		if size[root] > size.get(yard, 0):
			yard = root
	mesh.clear_polygons()
	for p in polygons.size():
		if find.call(p) == yard:
			mesh.add_polygon(polygons[p])
