class_name DrydockLight
extends Resource
## The baked light of the yard: a block of points half a metre apart, each knowing how much sky it
## sees and how much lamp light reaches it. The map's shader reads it, so rooms are dim, corners are
## soft and lamps light what is under them without a single real lamp.

const FROM := Vector3(-33.0, -2.0, -24.0)
const CELL := 0.5
const SIZE := Vector3i(132, 18, 96)
## Lamp light is stored divided by this, so it may be brighter than white.
const LAMP_SCALE := 2.0

@export var data := PackedByteArray()

## Where the morning sun stands: degrees up, and round the compass as a light is turned.
const SUN_HEIGHT := 16.0
const SUN_TURN := 158.0


## The sun's place as a bearing, in degrees from -z towards +x.
static func sun_bearing() -> float:
	var toward := Basis.from_euler(Vector3(deg_to_rad(-SUN_HEIGHT), deg_to_rad(SUN_TURN), 0.0)).z
	return rad_to_deg(atan2(toward.x, -toward.z))


## The sky, the sun, the fill in the shade and the grade: a clear early morning, the low sun pale
## and warm from one side, a cool grey sky filling the shadows, haze over the water.
static func morning(map: Node3D) -> void:
	var air := MapAtmosphere.new()
	# Living cloud when it is switched on, the photograph when not.
	air.weather = _weather()
	air.sky_picture = "res://maps/drydock/sky.hdr"
	# The sun of this photograph (seen with clouds off) is this far round it.
	air.picture_sun_at = 0.613
	air.sun_height = SUN_HEIGHT
	air.sun_turn = SUN_TURN
	air.sun_color = Color(1.0, 0.85, 0.66)
	air.sun_energy = 1.9
	air.sky_energy = 1.0
	air.ambient_energy = 2.0
	air.fog_color = Color("aab6c2")
	air.fog_density = 0.0022
	air.hands_light = 1.3
	map.add_child(air)
	for child in air.get_children():
		if child is WorldEnvironment:
			var environment := (child as WorldEnvironment).environment
			# The shade: a grey sky blue, strong enough that nothing is ever black.
			environment.ambient_light_color = Color("98a6bc")
			environment.fog_sun_scatter = 0.08
			environment.fog_aerial_perspective = 0.5
			# What is brighter than white glows a little: the sun on water and wet steel, lamps,
			# fire and tracers.
			environment.glow_enabled = Settings.values.get(&"glow", true)
			environment.glow_intensity = 0.55
			environment.glow_strength = 0.9
			environment.glow_bloom = 0.0
			environment.glow_hdr_threshold = 0.95
			environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
			Settings.changed.connect(func(key: StringName) -> void:
				if key == &"glow":
					environment.glow_enabled = Settings.on(&"glow"))
			var sky := environment.sky.sky_material as ShaderMaterial
			if not Settings.values.get(&"clouds", true):
				sky.set_shader_parameter(&"haze", Color("c9d0d6"))
				sky.set_shader_parameter(&"sun_glow", Color("ffe2b8"))
		elif child is DirectionalLight3D:
			(child as DirectionalLight3D).directional_shadow_max_distance = 28.0
	if ResourceLoader.exists("res://maps/drydock/surroundings.res"):
		RenderingServer.global_shader_parameter_set(&"surroundings", load("res://maps/drydock/surroundings.res"))
	map.add_child(Grade.new({&"contrast": 1.03, &"saturation": 0.92, &"lift": 0.03,
			&"shadow_tint": Vector3(0.97, 1.0, 1.04), &"light_tint": Vector3(1.025, 1.005, 0.97)}))


## Fair, high broken cloud with the sun clear of it.
static func _weather() -> SkyWeather:
	var w := SkyWeather.new()
	w.cover = 0.36
	w.base = 1100.0
	w.thickness = 500.0
	w.wind = Vector2(9.0, -4.0)
	w.shade = 0.22
	w.cirrus = 0.8
	w.start = Vector2(8100.0, 4950.0)
	w.zenith = Color("5c7ea8")
	w.horizon = Color("c3ccd3")
	w.sun_side = Color("ecdcc2")
	w.cloud_sun = Color("fff0d6")
	w.cloud_sun_power = 1.15
	w.cloud_light = Color("b4bdc8")
	w.cloud_dark = Color("778192")
	w.glow = Color("ffe6bc")
	w.glow_power = 1.0
	w.fog = Color("aeb9c4")
	w.rays = 0.6
	w.streak = 0.4
	return w


## Hand the light to the shaders of everything the kit built.
static func apply(map: Node3D, path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var light := load(path) as DrydockLight
	var slices: Array[Image] = []
	var layer := SIZE.x * SIZE.y * 4
	for z in SIZE.z:
		slices.append(Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8, light.data.slice(z * layer, (z + 1) * layer)))
	var volume := ImageTexture3D.new()
	volume.create(Image.FORMAT_RGBA8, SIZE.x, SIZE.y, SIZE.z, false, slices)
	var yard := ShaderMaterial.new()
	yard.shader = preload("res://maps/drydock/drydock.gdshader")
	var world := MapSurf.world()
	for name: StringName in [&"albedo_maps", &"normal_maps", &"noise_map", &"metal_of"]:
		yard.set_shader_parameter(name, world.get_shader_parameter(name))
	yard.set_shader_parameter(&"light_volume", volume)
	yard.set_shader_parameter(&"light_from", FROM)
	yard.set_shader_parameter(&"light_span", Vector3(SIZE) * CELL)
	for view: Node in map.find_children("*", "MeshInstance3D", true, false):
		var mesh := (view as MeshInstance3D).mesh as ArrayMesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			if mesh.surface_get_material(i) == world:
				mesh.surface_set_material(i, yard)
	for view: Node in map.find_children("*", "MultiMeshInstance3D", true, false):
		_tint((view as MultiMeshInstance3D).multimesh, light)


## Scanned props have their own materials, so their share of the sky goes into their tint.
static func _tint(many: MultiMesh, light: DrydockLight) -> void:
	if not many.use_colors:
		return
	for i in many.instance_count:
		var at := many.get_instance_transform(i).origin + Vector3.UP * 0.6
		var sky := light.sky_at(at)
		var tone := many.get_instance_color(i) * lerpf(0.5, 1.0, sky)
		tone.a = 1.0
		many.set_instance_color(i, tone)


func sky_at(at: Vector3) -> float:
	var cell := Vector3i((at - FROM) / CELL).clamp(Vector3i.ZERO, SIZE - Vector3i.ONE)
	var index := ((cell.z * SIZE.y + cell.y) * SIZE.x + cell.x) * 4 + 3
	return data[index] / 255.0


## Work the light out with rays against the map's colliders. Slow: run by bake.gd only.
static func bake(space: PhysicsDirectSpaceState3D, lamps: Array) -> DrydockLight:
	var count := SIZE.x * SIZE.y * SIZE.z
	var sky := PackedFloat32Array()
	var lit := PackedVector3Array()
	var buried := PackedByteArray()
	sky.resize(count)
	lit.resize(count)
	buried.resize(count)
	# Ways to look for sky, more weight overhead.
	var ways: Array[Vector3] = [Vector3.UP]
	for ring: Array in [[55.0, 5], [22.0, 7]]:
		for i in ring[1]:
			var a: float = TAU * (i + 0.3 * ring[1]) / ring[1]
			var h: float = deg_to_rad(ring[0])
			ways.append(Vector3(cos(a) * cos(h), sin(h), sin(a) * cos(h)))
	var inside := PhysicsPointQueryParameters3D.new()
	inside.collision_mask = 1
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	for z in SIZE.z:
		for y in SIZE.y:
			for x in SIZE.x:
				var index := (z * SIZE.y + y) * SIZE.x + x
				var at := FROM + Vector3(x + 0.5, y + 0.5, z + 0.5) * CELL
				inside.position = at
				if not space.intersect_point(inside, 1).is_empty():
					buried[index] = 1
					continue
				var seen := 0.0
				var all := 0.0
				for way in ways:
					var weight := 0.4 + way.y
					all += weight
					ray.from = at
					ray.to = at + way * 14.0
					if space.intersect_ray(ray).is_empty():
						seen += weight
				sky[index] = seen / all
				var warm := Vector3.ZERO
				for lamp: Array in lamps:
					var off: Vector3 = lamp[0] - at
					var reach: float = lamp[2]
					var far := off.length()
					if far >= reach:
						continue
					ray.from = at
					ray.to = lamp[0]
					if not space.intersect_ray(ray).is_empty():
						continue
					var fall := pow(1.0 - far / reach, 2.0) * float(lamp[3])
					var colour: Color = lamp[1]
					warm += Vector3(colour.r, colour.g, colour.b) * fall
				lit[index] = warm
	var made := DrydockLight.new()
	made.data.resize(count * 4)
	for index in count:
		var s := sky[index]
		var l := lit[index]
		if buried[index] == 1:
			# Inside something: borrow from the open points beside it.
			var near := 0
			s = 0.0
			l = Vector3.ZERO
			for step: int in [1, -1, SIZE.x, -SIZE.x, SIZE.x * SIZE.y, -SIZE.x * SIZE.y]:
				var other := index + step
				if other >= 0 and other < count and buried[other] == 0:
					s += sky[other]
					l += lit[other]
					near += 1
			if near > 0:
				s /= near
				l /= near
		made.data[index * 4] = clampi(int(l.x / LAMP_SCALE * 255.0), 0, 255)
		made.data[index * 4 + 1] = clampi(int(l.y / LAMP_SCALE * 255.0), 0, 255)
		made.data[index * 4 + 2] = clampi(int(l.z / LAMP_SCALE * 255.0), 0, 255)
		made.data[index * 4 + 3] = clampi(int(s * 255.0), 0, 255)
	return made
