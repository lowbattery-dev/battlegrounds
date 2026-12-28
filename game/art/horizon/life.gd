class_name DrydockLife
extends Node3D
## The quiet things that move far off round Drydock: a little ferry that crosses now and then, a
## crane that slews slowly, smoke from two chimneys that leans with the wind, and a flag. None of
## it can be reached, so nothing has a collider. (The gulls are in drydock_scenery.gd.)

const FewKit := preload("res://art/horizon/few_kit.gd")
## Where the wind blows to; the same as the clouds' wind (drydock_light.gd).
const WIND := Vector3(0.91, 0.0, -0.41)
## The ferry's line across the harbour, and how long a crossing and the wait after it take.
const FERRY_Z := -32.0
const FERRY_REACH := 150.0
const CROSSING := 95.0
const WAIT := 40.0
## Where the slewing crane's cab turns.
const CRANE_HEAD := Vector3(15.0, 25.5, -75.0)

var _ferry := Node3D.new()
var _crane: Node3D
var _clock := 0.0


func _init(water: float, crane: Node3D) -> void:
	name = "Life"
	_crane = crane
	_ferry.position = Vector3(0, water, FERRY_Z)
	add_child(_ferry)
	_build_ferry(water)
	# The tall brick stack behind the second yard, and a house behind the south wall.
	_smoke(Vector3(-28.0, 22.8, -96.0), 1.2, 6.5, 13.0, Color(0.56, 0.55, 0.55, 0.42))
	_smoke(Vector3(-12.6, 9.4, 40.6), 0.35, 2.2, 7.0, Color(0.66, 0.66, 0.68, 0.24))
	_flag(Vector3(-41.0, 8.0, -84.0))


func _ready() -> void:
	# Someone looking round at the start finds it already under way.
	_clock = CROSSING * 0.35
	_process(0.0)


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, (CROSSING + WAIT) * 2.0)
	var leg := fmod(_clock, CROSSING + WAIT)
	var way := 1.0 if _clock < CROSSING + WAIT else -1.0
	var share := clampf(leg / CROSSING, 0.0, 1.0)
	_ferry.visible = leg < CROSSING
	_ferry.position.x = way * lerpf(-FERRY_REACH, FERRY_REACH, share)
	_ferry.rotation.y = 0.0 if way > 0.0 else PI
	if _crane:
		_crane.rotation.y = 0.45 * sin(Time.get_ticks_msec() * 0.001 * TAU / 70.0)


func _build_ferry(water: float) -> void:
	var kit := FewKit.new()
	kit.casts_shadows = false
	_ferry.add_child(kit)
	var random := RandomNumberGenerator.new()
	random.seed = 15
	var at := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	DrydockMiddle.hull(kit, at, 15.0, 4.6, 1.3, Color("4a1e18"), Color("2c4256"))
	DrydockMiddle.house(kit, random, at, -1.0, 7.0, 3.6, 1.5, 2.0)
	DrydockMiddle.house(kit, random, at, 0.6, 2.8, 2.6, 1.3, 3.5)
	kit.surf = MapSurf.PAINT_CHIPPED
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(-2.6, 4.3, 0)), 0.5, 1.6, Color("8a5a2a"), &"", 10)
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(-2.6, 5.2, 0)), 0.52, 0.3, Color("202224"), &"", 10)
	kit.finish()
	for view: Node in kit.get_children():
		if view is VisualInstance3D:
			(view as VisualInstance3D).layers |= DrydockHarbour.MIRRORED_LAYER
	# Its wake: broken white water that widens and fades astern.
	var wake := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(34.0, 9.0)
	var foam := ShaderMaterial.new()
	foam.shader = preload("res://art/horizon/wake.gdshader")
	foam.set_shader_parameter(&"noise", MapAtmosphere.noise())
	sheet.material = foam
	wake.mesh = sheet
	wake.position = Vector3(-22.0, 0.05, 0)
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ferry.add_child(wake)


## Puffs that rise, swell, thin out and drift away down the wind.
func _smoke(at: Vector3, small: float, big: float, life: float, color: Color) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.billboard_keep_scale = true
	material.albedo_texture = _puff()
	quad.material = material
	var smoke := CPUParticles3D.new()
	smoke.mesh = quad
	smoke.amount = 13
	smoke.lifetime = life
	smoke.preprocess = life
	smoke.direction = Vector3(WIND.x * 0.35, 1.0, WIND.z * 0.35)
	smoke.spread = 9.0
	smoke.gravity = WIND * 0.13
	smoke.initial_velocity_min = big * 0.12
	smoke.initial_velocity_max = big * 0.18
	smoke.angle_min = -180.0
	smoke.angle_max = 180.0
	smoke.angular_velocity_min = -6.0
	smoke.angular_velocity_max = 6.0
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, small / big))
	swell.add_point(Vector2(1.0, 1.0))
	smoke.scale_amount_curve = swell
	smoke.scale_amount_min = big * 0.8
	smoke.scale_amount_max = big * 1.15
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.08, 0.45, 1.0])
	fade.colors = PackedColorArray([Color(color, 0.0), color, Color(color.lightened(0.15), color.a * 0.55), Color(color.lightened(0.25), 0.0)])
	smoke.color_ramp = fade
	smoke.position = at
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.visibility_aabb = AABB(Vector3(-20, -2, -40), Vector3(60, 40, 60))
	add_child(smoke)


## A soft, ragged round: a ball of noise that dies away to its rim.
static func _puff() -> ImageTexture:
	var source := FastNoiseLite.new()
	source.seed = 31
	source.frequency = 0.05
	source.fractal_octaves = 4
	var image := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var off := Vector2(x - 47.5, y - 47.5) / 47.5
			var lumpy := source.get_noise_2d(x, y)
			var alpha := clampf((1.0 - off.length() + lumpy * 0.55) * 1.7, 0.0, 1.0) * clampf(0.75 + lumpy, 0.0, 1.0)
			alpha *= clampf((1.0 - off.length()) * 4.0, 0.0, 1.0)
			var light := 0.92 + 0.16 * source.get_noise_2d(x + 200, y) - off.y * 0.06
			image.set_pixel(x, y, Color(light, light, light, alpha))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _flag(at: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var mast := CylinderMesh.new()
	mast.top_radius = 0.05
	mast.bottom_radius = 0.09
	mast.height = 5.0
	mast.radial_segments = 6
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("c4c2ba")
	mast.material = paint
	pole.mesh = mast
	pole.position = at + Vector3(0, 2.5, 0)
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pole)
	var cloth := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(2.6, 1.6)
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.center_offset = Vector3(1.3, 0, 0)
	sheet.subdivide_width = 14
	var wave := ShaderMaterial.new()
	wave.shader = preload("res://art/horizon/flag.gdshader")
	sheet.material = wave
	cloth.mesh = sheet
	cloth.position = at + Vector3(0, 4.1, 0)
	cloth.rotation.y = atan2(-WIND.z, WIND.x)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloth)
