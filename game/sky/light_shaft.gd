class_name LightShaft
extends Node3D
## A beam of light with drifting dust from a window or hatch into a dark room. Put the node
## at the middle of the opening, turned so that its +Z points into the room, and add it:
##   var beam := LightShaft.new(Vector2(1.1, 0.6), 6.5, -atmosphere.sun_way())
##   beam.position = Vector3(27.86, 2.35, 5.6)
##   beam.rotation.y = -PI * 0.5
##   map.add_child(beam)
## It costs only the pixels it covers. When a cloud crosses the sun the beam, the dust, the
## window and the patch of light where the beam lands all go down together.

const SHAFT := preload("res://sky/light_shaft.gdshader")
const DUST := preload("res://sky/shaft_dust.gdshader")
const NOISE := preload("res://sky/cloud_noise.res")
const SPECKS := 90

## Width and height of the opening.
var opening: Vector2
## How far into the room the light reaches, measured straight in from the opening.
var reach: float
## The way the light travels, in world terms.
var way: Vector3
var colour: Color
var strength: float
## Also draw a window (bright sky in a framed, barred opening), for a wall with no hole in it.
var pane := false

var _beam := ShaderMaterial.new()
var _dust := ShaderMaterial.new()
var _sky: StandardMaterial3D
var _pool: StandardMaterial3D
var _through := 1.0
var _looked := false


func _init(size: Vector2, length: float, travels: Vector3, light: Color = Color("ffdcae"), power: float = 0.55) -> void:
	opening = size
	reach = length
	way = travels.normalized()
	colour = light
	strength = power


func _ready() -> void:
	var local := global_basis.orthonormalized().inverse() * way
	# A beam that barely enters would lean without end.
	var into := maxf(local.z, 0.2)
	var lean := Vector2(local.x, local.y) / into
	var deep := reach * into
	var material := _beam
	material.shader = SHAFT
	material.set_shader_parameter(&"noise", NOISE)
	material.set_shader_parameter(&"strength", strength)
	var dust := _dust
	dust.shader = DUST
	for both: ShaderMaterial in [material, dust]:
		both.set_shader_parameter(&"colour", colour)
		both.set_shader_parameter(&"opening", opening)
		both.set_shader_parameter(&"deep", deep)
		both.set_shader_parameter(&"lean", lean)
	var box := MeshInstance3D.new()
	box.mesh = _box(lean, deep)
	box.material_override = material
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(box)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.012, 0.012)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = SPECKS
	for i in SPECKS:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	var specks := MultiMeshInstance3D.new()
	specks.multimesh = many
	specks.material_override = dust
	specks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	specks.custom_aabb = box.mesh.get_aabb()
	add_child(specks)
	if pane:
		_add_window()


func _physics_process(_delta: float) -> void:
	# Once, when the walls are there: find where the beam lands.
	if not _looked:
		_looked = true
		_add_pool()


func _process(delta: float) -> void:
	var atmosphere := get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere
	var now := atmosphere.sun_through(global_position) if atmosphere != null else 1.0
	_through = lerpf(_through, now, 1.0 - exp(-delta * 1.6))
	var lit := lerpf(0.12, 1.0, _through)
	_beam.set_shader_parameter(&"sunlit", lit)
	_dust.set_shader_parameter(&"colour", colour * Color(lit, lit, lit))
	if _sky != null:
		# The sky outside is still there under a cloud, only duller and bluer.
		_sky.albedo_color = Color(0.62, 0.68, 0.8).lerp(Color.WHITE, _through)
	if _pool != null:
		_pool.albedo_color = colour * Color(_through, _through, _through) * 0.4


## A barred window: sky behind, a deep wooden frame and two bars in front.
func _add_window() -> void:
	var shades := Gradient.new()
	shades.set_color(0, Color("b9cde6"))
	shades.set_color(1, Color("fff1d8"))
	var picture := GradientTexture2D.new()
	picture.gradient = shades
	picture.width = 4
	picture.height = 64
	picture.fill_to = Vector2(0.0, 1.0)
	_sky = _flat(picture)
	var glass := QuadMesh.new()
	glass.size = opening
	_add_piece(glass, _sky, Vector3(0.0, 0.0, 0.012))
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("2b231c")
	wood.roughness = 0.9
	var w := opening.x
	var h := opening.y
	# Size and place of each piece: head, sill, two sides, then the bars.
	for bar: Array in [[Vector3(w + 0.16, 0.08, 0.14), Vector3(0.0, h * 0.5 + 0.04, 0.07)],
			[Vector3(w + 0.22, 0.09, 0.2), Vector3(0.0, -h * 0.5 - 0.045, 0.1)],
			[Vector3(0.08, h, 0.14), Vector3(w * 0.5 + 0.04, 0.0, 0.07)],
			[Vector3(0.08, h, 0.14), Vector3(-w * 0.5 - 0.04, 0.0, 0.07)],
			[Vector3(0.03, h, 0.03), Vector3(-w / 6.0, 0.0, 0.05)],
			[Vector3(0.03, h, 0.03), Vector3(w / 6.0, 0.0, 0.05)]]:
		var box := BoxMesh.new()
		box.size = bar[0]
		_add_piece(box, wood, bar[1])


## A soft patch of light on the first thing the middle of the beam meets.
func _add_pool() -> void:
	var from := global_position + way * 0.3
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, global_position + way * reach * 1.4, 1))
	if hit.is_empty():
		return
	var normal: Vector3 = hit.normal
	var soft := Gradient.new()
	soft.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	soft.colors = PackedColorArray([Color.WHITE, Color(0.7, 0.7, 0.7), Color.BLACK])
	var round_spot := GradientTexture2D.new()
	round_spot.gradient = soft
	round_spot.fill = GradientTexture2D.FILL_RADIAL
	round_spot.fill_from = Vector2(0.5, 0.5)
	round_spot.fill_to = Vector2(1.0, 0.5)
	_pool = _flat(round_spot)
	_pool.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_pool.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pool.albedo_color = colour * 0.4
	# Stretched along the way the light falls across the surface.
	var along := way - normal * way.dot(normal)
	along = along.normalized() if along.length() > 0.01 else normal.cross(Vector3.RIGHT).normalized()
	var across := normal.cross(along)
	var stretch := clampf(1.0 / maxf(absf(way.dot(normal)), 0.2), 1.0, 3.0)
	var patch := QuadMesh.new()
	patch.size = Vector2(opening.x * 1.5, opening.y * 1.7 * stretch)
	var view := _add_piece(patch, _pool, Vector3.ZERO)
	view.top_level = true
	view.global_transform = Transform3D(Basis(across, along, normal), (hit.position as Vector3) + normal * 0.015)


## An unshaded, fogless material showing a picture.
func _flat(picture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = picture
	material.disable_fog = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _add_piece(mesh: PrimitiveMesh, material: Material, at: Vector3) -> MeshInstance3D:
	mesh.material = material
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.position = at
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	return view


## The leaning box, its faces turned outwards.
func _box(lean: Vector2, deep: float) -> ArrayMesh:
	var corners: Array[Vector3] = []
	for z: float in [0.0, deep]:
		for y: float in [-0.5, 0.5]:
			for x: float in [-0.5, 0.5]:
				corners.append(Vector3(x * opening.x + lean.x * z, y * opening.y + lean.y * z, z))
	var middle := Vector3(lean.x * deep * 0.5, lean.y * deep * 0.5, deep * 0.5)
	var points := PackedVector3Array()
	for face: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		for tri: Array in [[0, 1, 2], [0, 2, 3]]:
			var a := corners[face[tri[0]]]
			var b := corners[face[tri[1]]]
			var c := corners[face[tri[2]]]
			# The engine takes clockwise as the front.
			if (b - a).cross(c - a).dot((a + b + c) / 3.0 - middle) > 0.0:
				var keep := b
				b = c
				c = keep
			points.append_array(PackedVector3Array([a, b, c]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
