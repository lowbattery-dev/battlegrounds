extends SceneTree
## Tool: everything about a BuiltMap that is worked out ahead: the drawing, the walkable mesh, the
## baked light, the cover, the plan picture, the lettering and the picture guns mirror.
## godot --headless --path game -s res://maps/common/map_bake.gd -- --map=switchyard mesh nav light covers plan
## (signs needs a window: add --position 4000,4000 and leave out --headless)
## (mirror needs first: blender -b -P art/guns/surroundings.py -- <sky> <map> 0.24,0.21,0.2 0)

var _dir := ""


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var wanted := OS.get_cmdline_user_args()
	var name := ""
	for word in wanted:
		if word.begins_with("--map="):
			name = word.trim_prefix("--map=")
	_dir = "res://maps/%s/" % name
	# Autoloads come up a frame late in a tool.
	await process_frame
	var map: Node3D = (load(_dir + name + ".tscn") as PackedScene).instantiate()
	map.set(&"rebuild", wanted.has("mesh"))
	root.add_child(map)
	for i in 5:
		await physics_frame
	var space := map.get_world_3d().direct_space_state
	var bounds: AABB = map.call(&"_bounds")
	if wanted.has("nav"):
		_navigation(map, bounds)
	if wanted.has("light"):
		var started := Time.get_ticks_msec()
		var light: Resource = load("res://maps/common/map_light.gd").bake(space, map.get(&"lamps"), bounds)
		print("light ", error_string(ResourceSaver.save(light, _dir + "light.res", ResourceSaver.FLAG_COMPRESS)), " in ", Time.get_ticks_msec() - started, " ms")
	if wanted.has("mesh"):
		var walls := ShaderMaterial.new()
		walls.shader = load("res://maps/common/lit.gdshader")
		map.call(&"_surfaces", walls)
		# A map that dresses its walls in a shader of its own needs nothing worked out at the corners.
		if walls.shader.resource_path.ends_with("lit.gdshader"):
			# Loaded here: naming them at the top would compile the game before its autoloads are up.
			var setting: Dictionary = load("res://maps/common/map_baked.gd").setting(walls)
			print("shading ", error_string(load("res://maps/common/surface_shade.gd").keep(_dir + "baked.scn", setting)))
	if wanted.has("covers"):
		var region: NavigationRegion3D = map.get(&"region")
		region.navigation_mesh = load(_dir + "navigation.res")
		for i in 30:
			await physics_frame
		var finder: GDScript = load("res://maps/common/cover_finder.gd")
		var covers: Array = finder.call(&"find", region, space)
		print(covers.size(), " covers ", error_string(finder.call(&"save", covers, _dir + "covers.res")))
	if wanted.has("plan"):
		_plan(space, map.call(&"_plan_rect"), bounds)
	if wanted.has("signs"):
		await load("res://maps/common/map_lettering.gd").paint(map, map.get(&"words"), _dir)
	if wanted.has("mirror"):
		_mirror(name)
	map.call(&"bake_extra", space, wanted)
	quit()


## Pack the picture that guns and gloves mirror, as import_surroundings.gd does for the others.
func _mirror(name: String) -> void:
	var from := ProjectSettings.globalize_path("res://").path_join("../build/surroundings/%s.bin" % name).simplify_path()
	var image := Image.create_from_data(512, 256, true, Image.FORMAT_RGBE9995, FileAccess.get_file_as_bytes(from))
	print("mirror ", error_string(ResourceSaver.save(ImageTexture.create_from_image(image), _dir + "surroundings.res", ResourceSaver.FLAG_COMPRESS)))


func _navigation(map: Node3D, bounds: AABB) -> void:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 0b10001
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.agent_radius = 0.5
	mesh.agent_height = 1.75
	mesh.agent_max_climb = 0.5
	mesh.agent_max_slope = 46.0
	mesh.filter_baking_aabb = bounds
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, map)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	_keep_reachable(mesh, map.get(&"climbs"))
	print("navigation ", mesh.get_polygon_count(), " polygons ", error_string(ResourceSaver.save(mesh, _dir + "navigation.res")))


## Roof tops and crate lids come out as islands nobody can reach: drop them.
func _keep_reachable(mesh: NavigationMesh, climbs: Array) -> void:
	var points := mesh.get_vertices()
	var polygons: Array[PackedInt32Array] = []
	var group: Array[int] = []
	for p in mesh.get_polygon_count():
		polygons.append(mesh.get_polygon(p))
		group.append(p)
	var find := func(i: int) -> int:
		while group[i] != i:
			group[i] = group[group[i]]
			i = group[i]
		return i
	var owner_of := {}
	for p in polygons.size():
		for index in polygons[p]:
			var key := Vector3i((points[index] * 20.0).round())
			if owner_of.has(key):
				group[find.call(p)] = find.call(owner_of[key])
			else:
				owner_of[key] = p
	var nearest := func(at: Vector3) -> int:
		var best := -1
		var far := 2.0
		for p in polygons.size():
			var middle := Vector3.ZERO
			for index in polygons[p]:
				middle += points[index] / polygons[p].size()
			for index in polygons[p]:
				var d := at.distance_to(points[index].lerp(middle, 0.2))
				if d < far:
					far = d
					best = p
		return best
	for climb: Array in climbs:
		var a: int = nearest.call(climb[0])
		var b: int = nearest.call(climb[1])
		if a >= 0 and b >= 0:
			group[find.call(a)] = find.call(b)
	# The yard is the piece with the most ground in it; everything cut off from it is dropped.
	var ground := {}
	for p in polygons.size():
		var corners := polygons[p]
		var size := 0.0
		for i in range(1, corners.size() - 1):
			size += (points[corners[i]] - points[corners[0]]).cross(points[corners[i + 1]] - points[corners[0]]).length() * 0.5
		var piece: int = find.call(p)
		ground[piece] = float(ground.get(piece, 0.0)) + size
	var home := -1
	for piece: int in ground:
		if home < 0 or ground[piece] > ground[home]:
			home = piece
	mesh.clear_polygons()
	var dropped := 0
	for p in polygons.size():
		if find.call(p) == home:
			mesh.add_polygon(polygons[p])
		else:
			dropped += 1
	print("dropped ", dropped, " polygons out of reach")


## The map from straight above, drawn from what is solid there: ground, cover, walls. Rays start at
## head height, so that rooms under roofs show as rooms.
func _plan(space: PhysicsDirectSpaceState3D, area: Rect2, bounds: AABB) -> void:
	const PER_METRE := 10
	var wide := int(area.size.x * PER_METRE)
	var deep := int(area.size.y * PER_METRE)
	var heights := PackedFloat32Array()
	heights.resize(wide * deep)
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	ray.hit_from_inside = true
	var low := bounds.position.y
	for y in deep:
		for x in wide:
			var at := area.position + Vector2(x + 0.5, y + 0.5) / PER_METRE
			# Four rays to a dot, so that thin plates are not missed.
			var top := low
			for off: Vector2 in [Vector2(-0.025, -0.025), Vector2(0.025, -0.025), Vector2(-0.025, 0.025), Vector2(0.025, 0.025)]:
				ray.from = Vector3(at.x + off.x, 2.6, at.y + off.y)
				ray.to = Vector3(at.x + off.x, low, at.y + off.y)
				var hit := space.intersect_ray(ray)
				if not hit.is_empty():
					top = maxf(top, 2.6 if (hit.normal as Vector3) == Vector3.ZERO else hit.position.y)
			heights[y * wide + x] = top
	var picture := Image.create(wide, deep, false, Image.FORMAT_RGBA8)
	for y in deep:
		for x in wide:
			var h := heights[y * wide + x]
			var colour := Color(0.14, 0.19, 0.23, 1.0)
			if h > 1.7:
				colour = Color("d8d6cc")
			elif h > 0.45:
				colour = Color("9a9a90")
			elif h > -0.3:
				colour = Color("55595a")
			elif h > -2.0:
				colour = Color("3a4146")
			for step: int in [-1, 1, -wide, wide]:
				var other := y * wide + x + step
				if other >= 0 and other < heights.size() and h - heights[other] > 0.45:
					colour = colour.lightened(0.25)
					break
			picture.set_pixel(x, y, colour)
	print("plan ", error_string(picture.save_png(ProjectSettings.globalize_path(_dir + "plan.png"))))
