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
