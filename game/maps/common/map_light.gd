class_name MapLight
extends Resource
## The baked light of a map: a block of points half a metre apart, each knowing how much sky it sees
## and how much lamp light reaches it. maps/common/lit.gdshader reads it, so rooms are dim, corners
## soft and lamps light what is under them without a single real lamp. As DrydockLight does for
## Drydock, but of any size.

const CELL := 0.5
## Lamp light is stored divided by this, so it may be brighter than white.
const LAMP_SCALE := 2.0

@export var from := Vector3.ZERO
@export var size := Vector3i.ONE
@export var data := PackedByteArray()


func span() -> Vector3:
	return Vector3(size) * CELL


## Hand the light and Drydock's extra surfaces to everything the kits built. Returns the walls'
## material, for the map to say where its doors, paths and stains are; null without baked light.
static func apply(map: Node3D, path: String) -> ShaderMaterial:
	if not ResourceLoader.exists(path):
		return null
	var light := load(path) as MapLight
	var slices: Array[Image] = []
	var layer := light.size.x * light.size.y * 4
	for z in light.size.z:
		slices.append(Image.create_from_data(light.size.x, light.size.y, false, Image.FORMAT_RGBA8, light.data.slice(z * layer, (z + 1) * layer)))
	var volume := ImageTexture3D.new()
	volume.create(Image.FORMAT_RGBA8, light.size.x, light.size.y, light.size.z, false, slices)
	var lit := ShaderMaterial.new()
	lit.shader = load("res://maps/common/lit.gdshader")
	var world := MapSurf.world()
	for name: StringName in [&"albedo_maps", &"normal_maps", &"noise_map"]:
		lit.set_shader_parameter(name, world.get_shader_parameter(name))
	var metal := PackedFloat32Array()
	metal.resize(DrydockSurf.COUNT)
	for index: int in MapSurf.METAL:
		metal[index] = MapSurf.METAL[index]
	for index: int in DrydockSurf.METAL:
		metal[index] = DrydockSurf.METAL[index]
	lit.set_shader_parameter(&"metal_of", metal)
	lit.set_shader_parameter(&"yard_albedo", load(DrydockSurf.DIR + "yard_albedo.webp"))
	lit.set_shader_parameter(&"yard_normal", load(DrydockSurf.DIR + "yard_normal.webp"))
	lit.set_shader_parameter(&"yard_scale", PackedFloat32Array(DrydockSurf.SCALE))
	light.hand_to(lit, volume)
	# The scanned things from Drydock's set take the light the same way.
	for material: ShaderMaterial in DrydockSurf._made:
		light.hand_to(material, volume)
	for view: Node in map.find_children("*", "MeshInstance3D", true, false):
		var mesh := (view as MeshInstance3D).mesh as ArrayMesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			if mesh.surface_get_material(i) == world:
				mesh.surface_set_material(i, lit)
	for view: Node in map.find_children("*", "MultiMeshInstance3D", true, false):
		light._tint(view as MultiMeshInstance3D)
	map.set_meta(&"light_volume", volume)
	map.set_meta(&"light", light)
	return lit


func hand_to(material: ShaderMaterial, volume: Texture3D) -> void:
	material.set_shader_parameter(&"light_volume", volume)
	material.set_shader_parameter(&"light_from", from)
	material.set_shader_parameter(&"light_span", span())


## Copies with their own materials take their share of the sky through their tint. The yard's own
## things read the light themselves, and none of them is worth drawing twice for its shadow.
func _tint(view: MultiMeshInstance3D) -> void:
	var many := view.multimesh
	var model := str(view.get_meta(&"model", ""))
	if model.begins_with("yd_"):
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if model in DrydockSurf.LITTER:
			view.visibility_range_end = 24.0
		return
	if model == "" or not many.use_colors:
		return
	for i in many.instance_count:
		var sky := sky_at(many.get_instance_transform(i).origin + Vector3.UP * 0.6)
		var tone := many.get_instance_color(i) * lerpf(0.5, 1.0, sky)
		tone.a = 1.0
		many.set_instance_color(i, tone)


func sky_at(at: Vector3) -> float:
	var cell := Vector3i((at - from) / CELL).clamp(Vector3i.ZERO, size - Vector3i.ONE)
	return data[((cell.z * size.y + cell.y) * size.x + cell.x) * 4 + 3] / 255.0


## Work the light out with rays against the map's colliders. Slow: run by map_bake.gd only.
## lamps: [where, colour, reach, strength].
static func bake(space: PhysicsDirectSpaceState3D, lamps: Array, bounds: AABB) -> MapLight:
	var made := MapLight.new()
	made.from = bounds.position
	made.size = Vector3i((bounds.size / CELL).ceil())
	var size := made.size
	var count := size.x * size.y * size.z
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
	for z in size.z:
		for y in size.y:
			for x in size.x:
				var index := (z * size.y + y) * size.x + x
				var at := made.from + Vector3(x + 0.5, y + 0.5, z + 0.5) * CELL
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
	made.data.resize(count * 4)
	for index in count:
		var s := sky[index]
		var l := lit[index]
		if buried[index] == 1:
			# Inside something: borrow from the open points beside it.
			var near := 0
			s = 0.0
			l = Vector3.ZERO
			for step: int in [1, -1, size.x, -size.x, size.x * size.y, -size.x * size.y]:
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
