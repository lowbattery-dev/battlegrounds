extends RefCounted
## Small building helpers for level 3: the map's own box-and-surface kit for new things, painted with
## the map's lit walls, plus colliders and markers.

## Physics layer only the player feels: the trench lids, which friends and bots pass through.
const PLAYER_ONLY := 6


## A kit like the map's. Build with it, then finish() it.
static func kit(into: Node3D, chunk: float = 16.0) -> SiteKit:
	var made := SiteKit.new()
	made.lamps = []
	made.casts_shadows = false
	made.chunk = chunk
	into.add_child(made)
	return made


## Turn what was built into meshes lit like the map's walls.
static func finish(built: SiteKit, walls: ShaderMaterial) -> void:
	built.finish()
	var world := MapSurf.world()
	for node in built.find_children("*", "MeshInstance3D", true, false):
		var view := node as MeshInstance3D
		for i in view.mesh.get_surface_count():
			if view.mesh.surface_get_material(i) == world and walls:
				view.set_surface_override_material(i, walls)


## An unseen solid box. "player_only" lets friends and bots walk through it.
static func wall(into: Node3D, at: Vector3, size: Vector3, player_only: bool = false) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.collision_layer = 1 << (PLAYER_ONLY - 1) if player_only else 1
	body.collision_mask = 0
	into.add_child(body)
	body.position = at
	return body


## A small glowing card that always faces the eye: a distant torch or lamp.
static func glint(into: Node3D, at: Vector3, colour: Color, size: float) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = colour
	material.albedo_texture = _spot()
	material.disable_fog = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = material
	var view := MeshInstance3D.new()
	view.mesh = quad
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	into.add_child(view)
	view.position = at
	return view


static var _spot_picture: ImageTexture


## A soft round glow with a bright heart.
static func _spot() -> ImageTexture:
	if _spot_picture:
		return _spot_picture
	var image := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var r := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var a := clampf(exp(-r * r * 9.0) + 0.35 * exp(-r * 3.5) - 0.02, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, a))
	image.generate_mipmaps()
	_spot_picture = ImageTexture.create_from_image(image)
	return _spot_picture


static var _shaft: Shader


## A shaft of light in falling snow, from "into" along -z: brighter down the middle, fading away.
static func beam(into: Node3D, long: float, wide: float, power: float) -> MeshInstance3D:
	if _shaft == null:
		_shaft = Shader.new()
		_shaft.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float power = 1.0;
uniform float long = 30.0;
varying float along;
varying vec3 spot;
void vertex() {
	along = clamp(0.5 - VERTEX.y / long, 0.0, 1.0);
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	// Seen edge on it fades to nothing, so the cone has no rim.
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float flakes = fract(sin(dot(floor(spot * 9.0 + vec3(TIME * 14.0, TIME * 7.0, TIME * 9.0)), vec3(12.9, 78.2, 37.7))) * 43758.5);
	float drift = 0.82 + 0.18 * sin(spot.x * 1.7 + TIME * 2.3) * sin(spot.y * 2.1 - TIME * 1.4);
	// Nothing right in front of the eye, or it would veil the whole picture.
	float near = smoothstep(0.4, 2.5, -VERTEX.z);
	ALBEDO = vec3(0.62, 0.7, 0.88) * power * near * (pow(facing, 2.2) * drift * 0.2 + step(0.992, flakes) * 0.5 * facing) * pow(1.0 - along, 1.3);
}"""
	var paint := ShaderMaterial.new()
	paint.shader = _shaft
	paint.set_shader_parameter(&"power", power)
	paint.set_shader_parameter(&"long", long)
	var cone := CylinderMesh.new()
	cone.top_radius = wide * 0.07
	cone.bottom_radius = wide
	cone.height = long
	cone.radial_segments = 24
	cone.rings = 6
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = paint
	var view := MeshInstance3D.new()
	view.mesh = cone
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	into.add_child(view)
	# The narrow end at the lamp.
	view.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -long * 0.5))
	return view
