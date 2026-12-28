class_name SwitchyardGround
extends Object
## The ground: the floor of the depot and the land round it (ground.gdshader), the four tracks with
## their sleepers, plates and rail tops polished by wheels, loose stones, and the walls that keep
## people in.

## The middle of each track (z), from north to south; the last runs along the platform.
const TRACKS: Array[float] = [-16.5, -7.2, 3.2, 7.7]
const HALF := Vector2(30.0, 21.0)
## How far the tracks run on into the bushes.
const FAR := 72.0
const RUSTY := Color("5a3a28")
const POLISHED := Color("a7a49c")


static func build(_map: Switchyard, kit: SiteKit) -> void:
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), Vector3(64.0, 1.0, 46.0), &"dirt")
	_tracks(kit)
	_stones(kit)
	_weeds(kit)
	# Nobody leaves: the fences are higher than they look to anyone jumping from a wagon roof.
	for side: float in [-1.0, 1.0]:
		kit.fence_off(Vector3(side * (HALF.x + 0.25), 5.0, 0.0), Vector3(0.5, 12.0, HALF.y * 2.0 + 1.0))
		kit.fence_off(Vector3(0.0, 5.0, side * (HALF.y + 0.25)), Vector3(HALF.x * 2.0 + 1.0, 12.0, 0.5))


static func _tracks(kit: SiteKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 12
	for z: float in TRACKS:
		var x := -FAR
		while x < FAR:
			var near := absf(x) < HALF.x + 4.0
			var tone := random.randf_range(0.65, 1.15)
			var wood := Color(0.215 * tone, 0.165 * tone, 0.125 * tone)
			kit.surf = MapSurf.PLANKS
			var turn := random.randf_range(-1.4, 1.4)
			kit.box(Vector3(x + random.randf_range(-0.03, 0.03), 0.02, z + random.randf_range(-0.04, 0.04)),
					Vector3(0.25, 0.1, 2.55 + random.randf_range(-0.08, 0.08)), wood, &"", turn, 0.0)
			kit.surf = -1
			if near:
				for side: float in [-0.7525, 0.7525]:
					kit.box(Vector3(x, 0.082, z + side), Vector3(0.17, 0.028, 0.34), RUSTY.darkened(0.2), &"", turn, 0.0, MapKit.Kind.METAL)
					kit.box(Vector3(x, 0.11, z + side + 0.115), Vector3(0.035, 0.035, 0.035), RUSTY, &"", 25.0, 0.0, MapKit.Kind.METAL)
			x += 0.63
		for side: float in [-0.7525, 0.7525]:
			var from := -FAR
			while from < FAR:
				_rail(kit, from, minf(from + 8.0, FAR), z + side)
				from += 8.0


## One length of rail: a wide foot, a thin web and the head, its top bright.
static func _rail(kit: SiteKit, x0: float, x1: float, z: float) -> void:
	var mid := (x0 + x1) * 0.5
	var long := x1 - x0 - 0.008
	kit.surf = MapSurf.RUST
	kit.box(Vector3(mid, 0.101, z), Vector3(long, 0.018, 0.12), RUSTY.darkened(0.15), &"", 0.0, 0.0, MapKit.Kind.METAL)
	kit.box(Vector3(mid, 0.135, z), Vector3(long, 0.05, 0.022), RUSTY, &"", 0.0, 0.0, MapKit.Kind.METAL)
	kit.box(Vector3(mid, 0.172, z), Vector3(long, 0.034, 0.068), RUSTY.lightened(0.05), &"", 0.0, 0.0, MapKit.Kind.METAL)
	kit.surf = MapSurf.STEEL
	kit.paint(Transform3D(Basis.IDENTITY, Vector3(mid, 0.1896, z)), Vector2(long, 0.048), POLISHED, MapKit.Kind.METAL)
	kit.surf = -1


## Loose stones that have rolled off the ballast, to give it a broken edge near the eye.
static func _stones(kit: SiteKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 34
	var greys: Array[Color] = [Color("8d887d"), Color("6e685e"), Color("9b9180"), Color("5b5751"), Color("7d6a58")]
	for z: float in TRACKS:
		for i in 520:
			var off := random.randfn(0.0, 0.85)
			var x := random.randf_range(-HALF.x, HALF.x)
			var at := Vector3(x, random.randf_range(0.0, 0.02), z + off)
			if absf(off) > 1.9 or absf(absf(off) - 0.75) < 0.12:
				continue
			# Sleepers keep their tops mostly clear.
			if fposmod(x + FAR + 0.13, 0.63) < 0.28 and absf(off) < 1.3 and random.randf() < 0.85:
				continue
			var big := random.randf_range(0.045, 0.1)
			var turn := Basis.from_euler(Vector3(random.randf_range(-0.5, 0.5), random.randf() * TAU, random.randf_range(-0.5, 0.5)))
			kit.fine.model("yd_stone", Transform3D(turn * Basis.from_scale(Vector3.ONE * big), at), greys[random.randi() % greys.size()])


## Dry grass in the joints of the yard and thick along the fences and beyond them.
static func _weeds(kit: SiteKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 56
	# Along the fences.
	for i in 520:
		var along := random.randf_range(-1.0, 1.0)
		var at := Vector3(along * 31.0, 0.0, (20.9 + random.randfn(0.0, 0.5)) * (-1.0 if i % 3 else 1.0))
		if i % 4 == 0:
			at = Vector3((30.4 + random.randfn(0.0, 0.5)) * (-1.0 if i % 8 else 1.0), 0.0, along * 21.0)
		if _on_track(at.z):
			continue
		kit.tuft(at, random.randf_range(0.12, 0.42))
	# The bank beyond the north fence, shaggy with last year's grass.
	for i in 380:
		var spot := Vector3(random.randf_range(-33.0, 33.0), 0.0, -random.randf_range(21.3, 26.0))
		spot.y = height(spot.x, spot.z)
		kit.tuft(spot, random.randf_range(0.22, 0.55))
	# Clumps between the tracks, where no wheel or boot goes often.
	for clump in 60:
		var middle := Vector3(random.randf_range(-29.0, 29.0), 0.0, [-19.4, -13.9, -9.2, -5.3, 1.2, 5.4][clump % 6] + random.randf_range(-0.3, 0.3))
		for i in random.randi_range(3, 9):
			kit.tuft(middle + Vector3(random.randfn(0.0, 0.3), 0.0, random.randfn(0.0, 0.18)), random.randf_range(0.07, 0.2))


static func _on_track(z: float) -> bool:
	return TRACKS.any(func(track: float) -> bool: return absf(z - track) < 1.1)


## The land itself, out to where the bushes of the photograph begin.
static func dress(map: Switchyard) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://maps/switchyard/ground.gdshader")
	for name: String in ["ballast", "ballast_nor", "cinder", "cinder_nor"]:
		material.set_shader_parameter(name, load("res://art/switchyard/%s.jpg" % name))
	material.set_shader_parameter(&"world_maps", MapSurf.albedo())
	material.set_shader_parameter(&"noise_map", MapSurf.noise())
	material.set_shader_parameter(&"grass_layer", float(MapSurf.GRASS))
	if ResourceLoader.exists("res://maps/switchyard/shade.png"):
		material.set_shader_parameter(&"shade_map", load("res://maps/switchyard/shade.png"))
	map.light(material)
	# Six pieces, so that what is behind the eye is not drawn.
	for cx in range(-1, 2):
		for cz in range(-1, 1):
			var view := MeshInstance3D.new()
			view.mesh = _patch(Vector2(cx * 56.0 - 28.0, cz * 68.0), Vector2(56.0, 68.0))
			view.material_override = material
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			map.add_child(view)


## The height of the land: flat where people walk, a bank with birches on it to the north.
static func height(x: float, z: float) -> float:
	var bank := smoothstep(21.6, 25.0, -z) * (1.0 - smoothstep(27.0, 36.0, -z)) * 1.5
	var rough := (sin(x * 0.19 + z * 0.07) + sin(z * 0.23 - x * 0.11)) * 0.22
	var out := maxf(absf(x) - 36.0, maxf(z - 24.0, -z - 24.0))
	# The tracks cut through the bank and the rough ground.
	var clear := 1.0
	for track: float in TRACKS:
		clear = minf(clear, smoothstep(1.6, 4.0, absf(z - track)))
	return (bank + rough * smoothstep(0.0, 8.0, out)) * clear


static func _patch(from: Vector2, size: Vector2) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := int(size.x / 2.0)
	var deep := int(size.y / 2.0)
	var step := Vector2(size.x / across, size.y / deep)
	for j in deep + 1:
		for i in across + 1:
			var x := from.x + i * step.x
			var z := from.y + j * step.y
			var y := height(x, z)
			tool.set_normal(Vector3(height(x - 0.5, z) - height(x + 0.5, z), 1.0, height(x, z - 0.5) - height(x, z + 0.5)).normalized())
			tool.set_tangent(Plane(1, 0, 0, 1))
			tool.set_uv(Vector2(x, z))
			tool.add_vertex(Vector3(x, y, z))
	for j in deep:
		for i in across:
			var a := j * (across + 1) + i
			var b := a + across + 1
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	return tool.commit()


## Where water stands: x, z, how far across.
const PUDDLES: Array[Vector3] = [Vector3(-19.5, -10.6, 1.5), Vector3(5.6, -11.6, 0.9), Vector3(-7.5, 5.7, 1.3), Vector3(18.4, 5.9, 1.0),
		Vector3(-19.0, 15.6, 1.8), Vector3(25.6, -5.2, 1.1), Vector3(-2.4, -10.2, 0.7), Vector3(11.0, -4.4, 0.8)]


## Which ground the sun reaches, for the frost, and where the puddles are: map_bake asks for it with "shade".
static func bake_shade(space: PhysicsDirectSpaceState3D) -> void:
	const PER_METRE := 4
	var sun := SwitchyardLight.sun_way()
	var image := Image.create_empty(62 * PER_METRE, 44 * PER_METRE, false, Image.FORMAT_RGB8)
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	for y in image.get_height():
		for x in image.get_width():
			ray.from = Vector3(-31.0 + (x + 0.5) / PER_METRE, 0.04, -22.0 + (y + 0.5) / PER_METRE)
			ray.to = ray.from + sun * 40.0
			var water := 0.0
			for puddle in PUDDLES:
				var off := Vector2(ray.from.x - puddle.x, (ray.from.z - puddle.y) * 1.5)
				water = maxf(water, 1.0 - off.length() / puddle.z)
			image.set_pixel(x, y, Color(1.0 if space.intersect_ray(ray).is_empty() else 0.0, water, 0.0))
	image.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	print("shade ", error_string(image.save_png(ProjectSettings.globalize_path("res://maps/switchyard/shade.png"))))
