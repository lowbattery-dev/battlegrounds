class_name RelayScenery
extends Object
## Everything beyond the fences: the ridge falling away into a deep valley, the mountains round it,
## forests of firs on the slopes and a village far below with its windows lit. None of it casts shadows
## or takes part in the game; it is lit by its own small shaders and lost in the blue haze.

const RINGS := 40
const AROUND := 120
## The player's eye sees 400 metres, so the land ends inside that.
const FAR := 385.0
## Where the village lies, from the middle of the map: south, a little west.
const VILLAGE := Vector2(-40.0, 235.0)

## The light of the dusk, shared by the three shaders.
const AIR := """
uniform vec3 sun_way;
vec3 haze_of(vec3 away) {
	float west = max(dot(normalize(vec3(away.x, 0.0, away.z)), normalize(vec3(sun_way.x, 0.0, sun_way.z))), 0.0);
	return mix(vec3(0.27, 0.34, 0.49), vec3(0.6, 0.4, 0.34), west * west * west);
}
vec3 hazed(vec3 colour, vec3 world, vec3 eye) {
	float far = length(world - eye);
	// Haze lies thicker in the valley than on the peaks.
	float thick = 0.0037 * (1.0 + 0.8 * smoothstep(20.0, -40.0, world.y));
	return mix(colour, haze_of(world - eye), (1.0 - exp(-max(far - 40.0, 0.0) * thick)) * 0.95);
}
"""

static var _noise: FastNoiseLite


static func build(map: Node3D) -> void:
	_noise = FastNoiseLite.new()
	_noise.seed = 11
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.fractal_octaves = 5
	_noise.frequency = 1.0
	var sun := Basis.from_euler(Vector3(deg_to_rad(-RelayLight.SUN_HEIGHT - 3.0), deg_to_rad(RelayLight.SUN_TURN), 0.0)).z
	_land(map, sun)
	_forests(map, sun)
	_village(map, sun)


## How high the land stands far from the station.
static func land(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var fall := smoothstep(45.0, 170.0, r)
	var y := lerpf(RelayGround.height(x, z), -52.0, fall)
	y += _noise.get_noise_2d(x * 0.012, z * 0.012) * 16.0 * smoothstep(35.0, 120.0, r)
	# Ridges behind ridges: nearer and lower to the north, the widest valley to the south.
	var south := clampf(z / maxf(r, 1.0), 0.0, 1.0)
	var start := 165.0 + 105.0 * south
	var rise := smoothstep(start, start + 185.0, r)
	# Broad shoulders, with spurs and gullies cut into them: no lone teeth.
	var mass := smoothstep(-0.45, 0.55, _noise.get_noise_2d(x * 0.0042 + 7.0, z * 0.0042 - 3.0))
	var spur := 1.0 - absf(_noise.get_noise_2d(x * 0.011, z * 0.011))
	var gully := 1.0 - absf(_noise.get_noise_2d(x * 0.029 + 3.0, z * 0.029))
	y += rise * (44.0 + mass * 52.0 + pow(spur, 3.0) * 17.0 + pow(gully, 2.0) * 5.0)
	# The village stands on a level floor.
	var village := 1.0 - smoothstep(55.0, 110.0, Vector2(x, z).distance_to(VILLAGE))
	return lerpf(y, -48.0, village)


static func _material(sun: Vector3, code: String, modes: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled, shadows_disabled%s;\n%s\n%s" % [modes, AIR, code]
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"sun_way", sun)
	return material


static func _add(map: Node3D, mesh: Mesh, material: Material) -> void:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(view)


## One sheet of land in rings round the station, finer close by.
static func _land(map: Node3D, sun: Vector3) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	for i in RINGS + 1:
		var r := 22.0 * pow(FAR / 22.0, float(i) / RINGS)
		for k in AROUND:
			var a := TAU * k / AROUND
			var x := cos(a) * r
			var z := sin(a) * r
			# Under the station's own snow it stays well out of sight, trench and all.
			var under := 7.0 if RelayGround.CREST.grow(3.0).has_point(Vector2(x, z)) else (1.2 if r < 75.0 else 0.0)
			points.append(Vector3(x, land(x, z) - under, z))
			var d := maxf(2.0, r * 0.055)
			normals.append(Vector3(land(x - d, z) - land(x + d, z), 2.0 * d, land(x, z - d) - land(x, z + d)).normalized())
	for i in RINGS:
		for k in AROUND:
			var a := i * AROUND + k
			var b := i * AROUND + (k + 1) % AROUND
			index.append_array(PackedInt32Array([a, a + AROUND, b + AROUND, a, b + AROUND, b]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := _material(sun, """
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock : filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying vec3 slope;
void vertex() {
	world = VERTEX;
	slope = NORMAL;
}
void fragment() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec4 broad = texture(grain, world.xz * 0.008);
	vec4 near = texture(grain, world.xz * 0.027 + vec2(0.3, 0.7));
	// The relief of real rock breaks up the smooth sides.
	vec3 face = texture(rock, vec2(world.x + world.z, world.y * 2.0) * 0.012).rgb;
	vec3 n = normalize(slope + vec3(face.r - 0.5, 0.0, 0.5 - face.g) * 0.9 + vec3(near.r - 0.5, 0.0, near.g - 0.5) * 0.5);
	float steep = 1.0 - n.y + (broad.b - 0.5) * 0.14 + (near.a - 0.5) * 0.1;
	vec3 snow = vec3(0.7, 0.73, 0.8) * (0.9 + 0.2 * near.b);
	vec3 stone = vec3(0.075, 0.075, 0.09) * (0.5 + near.b * 1.1 + (face.r - 0.5));
	vec3 base = mix(snow, stone, smoothstep(0.34, 0.6, steep) * 0.75);
	// Woods on the lower slopes: dark, broken into single crowns.
	float woods = smoothstep(0.46, 0.56, broad.r + (near.g - 0.5) * 0.35) * (1.0 - smoothstep(-8.0, 30.0, world.y)) * (1.0 - smoothstep(0.34, 0.5, steep));
	float crowns = texture(grain, world.xz * 0.11).r;
	base = mix(base, mix(vec3(0.018, 0.03, 0.045), vec3(0.16, 0.2, 0.27), smoothstep(0.55, 0.85, crowns)), woods);
	float lit = max(dot(n, sun_way), 0.0);
	// The last sun still reaches the high snow that faces it.
	float glow = smoothstep(-15.0, 45.0, world.y);
	vec3 colour = base * (vec3(0.27, 0.34, 0.5) * (0.65 + 0.35 * n.y) + vec3(1.35, 0.62, 0.36) * pow(lit, 0.9) * glow * 1.6);
	ALBEDO = hazed(colour, world, eye);
}
""", "")
	material.set_shader_parameter(&"grain", MapSurf.noise())
	material.set_shader_parameter(&"rock", load("res://art/relay/rock.jpg"))
	_add(map, mesh, material)


## Firs: cards cut from art/relay/build_trees.py's four shapes, thousands in two draws.
static func _forests(map: Node3D, sun: Vector3) -> void:
	var material := _material(sun, """
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 world;
varying flat float shape;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	shape = INSTANCE_CUSTOM.x;
}
void fragment() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec4 card = texture(atlas, vec2((clamp(UV.x, 0.01, 0.99) + shape) * 0.25, UV.y));
	// Far off the mip pictures thin out, so what counts as solid is eased.
	float far = length(world - eye);
	ALPHA = card.a;
	ALPHA_SCISSOR_THRESHOLD = mix(0.5, 0.22, smoothstep(30.0, 220.0, far));
	vec3 west = normalize(vec3(sun_way.x, 0.0, sun_way.z));
	float side = max(dot(normalize(world - eye), -west), 0.0);
	float white = smoothstep(0.1, 0.45, card.b);
	float away = smoothstep(50.0, 160.0, far);
	vec3 colour = mix(card.rgb, card.rgb * 0.45, away) * (vec3(0.34, 0.46, 0.75) + vec3(0.8, 0.35, 0.16) * side * white * (1.0 - UV.y));
	ALBEDO = hazed(colour, world, eye);
}
""", ", cull_disabled")
	material.set_shader_parameter(&"atlas", load("res://art/relay/firs.png"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	# Close by, down the slopes just beyond the fences: full trees, three cards each.
	var near: Array[Transform3D] = []
	for clump: Array in [[-44.0, 24.0, 11], [-27.0, 30.0, 9], [-6.0, 36.0, 6], [27.0, 29.0, 10], [46.0, 18.0, 12], [50.0, -6.0, 9],
			[46.0, -32.0, 12], [26.0, -38.0, 8], [-21.0, 23.0, 4], [8.0, 23.5, 3], [28.0, 22.5, 5], [-37.0, 9.0, 5], [37.0, -1.0, 4], [-36.0, -18.0, 5], [20.0, -28.0, 4], [-14.0, -37.0, 7], [-34.0, -34.0, 12], [-50.0, -12.0, 10], [-50.0, 6.0, 8], [12.0, 40.0, 5]]:
		for i in clump[2]:
			var at := Vector2(clump[0], clump[1]) + Vector2(rng.randfn(0.0, 4.0), rng.randfn(0.0, 4.0))
			if RelayGround.CREST.grow(1.4).has_point(at):
				continue
			# The wind off the valley has bent those on the south edge.
			var lean := -0.24 if at.y > 18.0 else 0.0
			var tree := _tree(Vector3(at.x, RelayGround.height(at.x, at.y) - 0.6, at.y), rng.randf_range(0.55, 1.05), rng)
			near.append(Transform3D(Basis(Vector3.BACK, lean) * tree.basis, tree.origin))
	_cards(map, near, 3, material, rng)
	var far: Array[Transform3D] = []
	var tries := 0
	while far.size() < 2000 and tries < 30000:
		tries += 1
		var a := rng.randf() * TAU
		var r := 62.0 + 280.0 * pow(rng.randf(), 1.3)
		var x := cos(a) * r
		var z := sin(a) * r
		if _noise.get_noise_2d(x * 0.014 + 30.0, z * 0.014) < 0.04 or Vector2(x, z).distance_to(VILLAGE) < 75.0:
			continue
		var y := land(x, z)
		if y > 18.0:
			continue
		far.append(_tree(Vector3(x, y - 0.5, z), rng.randf_range(0.7, 1.35), rng))
	_cards(map, far, 2, material, rng)


static func _tree(at: Vector3, size: float, rng: RandomNumberGenerator) -> Transform3D:
	var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randfn(0.0, 0.035))
	return Transform3D(basis * Basis.from_scale(Vector3(size * rng.randf_range(0.85, 1.15), size, size)), at)


static func _cards(map: Node3D, trees: Array[Transform3D], faces: int, material: Material, rng: RandomNumberGenerator) -> void:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	for f in faces:
		var turn := Basis(Vector3.UP, PI * f / faces)
		var first := points.size()
		for corner: Vector2 in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]:
			points.append(turn * Vector3((corner.x - 0.5) * 4.2, (1.0 - corner.y) * 9.0, 0.0))
			uvs.append(corner)
		index.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = trees.size()
	for i in trees.size():
		many.set_instance_transform(i, trees[i])
		many.set_instance_custom_data(i, Color(float(rng.randi() % 4), 0.0, 0.0, 0.0))
	var view := MultiMeshInstance3D.new()
	view.multimesh = many
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(view)


## The village: houses with snow on their roofs, warm windows, a church and a few street lamps.
static func _village(map: Node3D, sun: Vector3) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var houses: Array = []
	for i in 46:
		var at := VILLAGE + Vector2(rng.randfn(0.0, 34.0), rng.randfn(0.0, 22.0))
		if houses.any(func(other: Vector2) -> bool: return other.distance_to(at) < 11.0):
			continue
		houses.append(at)
		_house(tool, Vector3(at.x, land(at.x, at.y) - 0.3, at.y), Vector3(rng.randf_range(7.0, 11.0), rng.randf_range(4.0, 6.0), rng.randf_range(5.5, 7.5)),
				rng.randf() * PI, rng)
	# The church and its tower.
	var church := Vector3(VILLAGE.x + 8.0, land(VILLAGE.x + 8.0, VILLAGE.y - 4.0) - 0.3, VILLAGE.y - 4.0)
	_house(tool, church, Vector3(16.0, 8.0, 9.0), 0.3, rng)
	_block(tool, Transform3D(Basis(Vector3.UP, 0.3), church + Vector3(-10.0, 0, 3.0)), Vector3(4.5, 17.0, 4.5), Color(0.14, 0.15, 0.2))
	_roof(tool, Transform3D(Basis(Vector3.UP, 0.3), church + Vector3(-10.0, 17.0, 3.0)), Vector3(5.0, 9.0, 5.0), Color(0.1, 0.11, 0.16))
	# Lone farms up the sides of the valley, and lamps along the road.
	for farm: Vector2 in [Vector2(150, 190), Vector2(-190, 120), Vector2(120, 290), Vector2(-200, 230), Vector2(230, 60), Vector2(-120, -210)]:
		_house(tool, Vector3(farm.x, land(farm.x, farm.y) - 0.3, farm.y), Vector3(9.0, 4.5, 6.0), rng.randf() * PI, rng)
	for i in 16:
		var x := VILLAGE.x - 80.0 + i * 11.0
		var z := VILLAGE.y + 9.0 * sin(i * 0.45) + 6.0
		_quad(tool, Vector3(x, land(x, z) + 3.5, z), Vector3(0.55, 0, 0), Vector3(0, 0.55, 0), Color(1.0, 0.55, 0.2, 1.0))
	tool.generate_normals()
	var material := _material(sun, """
varying vec3 world;
void vertex() {
	world = VERTEX;
}
void fragment() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	// Alpha marks what gives light of its own.
	bool lit = COLOR.a > 0.75;
	vec3 colour = lit ? COLOR.rgb * 3.2 : COLOR.rgb;
	vec3 seen = hazed(colour, world, eye);
	ALBEDO = lit ? mix(seen, colour, 0.5) : seen;
}
""", ", cull_disabled")
	_add(map, tool.commit(), material)


static func _house(tool: SurfaceTool, at: Vector3, size: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	var wall: Color = [Color(0.16, 0.16, 0.2), Color(0.11, 0.09, 0.09), Color(0.2, 0.19, 0.21)][rng.randi() % 3]
	wall.a = 0.5
	_block(tool, xf, size, wall)
	_roof(tool, xf.translated_local(Vector3.UP * size.y), Vector3(size.x + 0.8, rng.randf_range(2.2, 3.2), size.z + 0.9), Color(0.46, 0.53, 0.68, 0.5))
	for side: float in [-1.0, 1.0]:
		for i in int(size.x / 2.2):
			if rng.randf() < 0.55:
				continue
			var x := -size.x * 0.5 + 1.4 + i * 2.2
			var warm := Color(1.0, rng.randf_range(0.5, 0.68), rng.randf_range(0.18, 0.32), 1.0)
			_quad(tool, xf * Vector3(x, size.y * 0.45, side * (size.z * 0.5 + 0.06)), xf.basis.x * 0.5, Vector3(0, 0.65, 0), warm)


static func _block(tool: SurfaceTool, xf: Transform3D, size: Vector3, color: Color) -> void:
	var h := size * 0.5
	for side: float in [-1.0, 1.0]:
		_quad(tool, xf * Vector3(0, h.y, side * h.z), xf.basis.x * h.x, xf.basis.y * h.y, color)
		_quad(tool, xf * Vector3(side * h.x, h.y, 0), xf.basis.z * h.z, xf.basis.y * h.y, color.darkened(0.2))


## A ridged roof sitting on xf, its ridge along x.
static func _roof(tool: SurfaceTool, xf: Transform3D, size: Vector3, color: Color) -> void:
	var h := size * 0.5
	for side: float in [-1.0, 1.0]:
		var corners := [xf * Vector3(-h.x, 0, side * h.z), xf * Vector3(h.x, 0, side * h.z), xf * Vector3(h.x, size.y, 0), xf * Vector3(-h.x, size.y, 0)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.set_color(color if side > 0.0 else color.darkened(0.3))
			tool.add_vertex(corners[i])
		for p: Vector3 in [xf * Vector3(side * h.x, 0, -h.z), xf * Vector3(side * h.x, 0, h.z), xf * Vector3(side * h.x, size.y, 0)]:
			tool.set_color(color.darkened(0.55))
			tool.add_vertex(p)


static func _quad(tool: SurfaceTool, middle: Vector3, across: Vector3, up: Vector3, color: Color) -> void:
	var corners := [middle - across - up, middle + across - up, middle + across + up, middle - across + up]
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(color)
		tool.add_vertex(corners[i])
