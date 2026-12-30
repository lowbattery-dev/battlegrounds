extends Node3D
## CORVANE's searchlight truck: the army truck of the harbour with a lamp on its cab. It drives up the
## north track, sweeps the control room's windows, and the lamp can be shot out.

signal lamp_shot

const Make := preload("res://story/levels/level3/make.gd")
const Props := preload("res://maps/common/map_props.gd")
## The lamp's mount on the cab roof, from the truck's middle (nose along +x).
const MOUNT := Vector3(1.75, 2.78, 0.0)

var lamp := Node3D.new()
var lit: bool = false
## Where the beam goes: a place to sweep about, or the player once found.
var aim := Vector3(-2.0, 4.8, -5.0)
var follows: Fighter

var _light := SpotLight3D.new()
var _beam := MeshInstance3D.new()
var _glare: MeshInstance3D
var _face: MeshInstance3D
var _target: StaticBody3D
var _path: PackedVector3Array
var _leg: int = 0
var _speed: float = 0.0
var _age: float = 0.0
var _beam_material := ShaderMaterial.new()


class Glass extends StaticBody3D:
	var truck: Node3D

	func take_hit(_hit: HitInfo) -> Health.Result:
		truck.smash()
		return Health.Result.HIT


func build(map: BattleMap, walls: ShaderMaterial, end: Vector3) -> void:
	var kit := Make.kit(self, 1000.0)
	Props.truck(kit, Vector3.ZERO, 180.0)
	var own := walls.duplicate() as ShaderMaterial
	var light := map.get_meta(&"light") as MapLight
	own.set_shader_parameter(&"light_from", light.from - end)
	Make.finish(kit, own)
	set_meta(&"material", own)
	add_child(lamp)
	lamp.position = MOUNT
	_housing()
	_light.spot_range = 46.0
	_light.spot_angle = 8.5
	_light.spot_angle_attenuation = 0.7
	_light.light_color = Color("e4ecff")
	_light.light_energy = 16.0
	_light.spot_attenuation = 0.4
	_light.position = Vector3(0, 0, -0.34)
	_light.shadow_enabled = Settings.on(&"shadows")
	lamp.add_child(_light)
	_make_beam()
	_make_face()
	_glare = Make.glint(lamp, Vector3(0, 0, -0.34), Color(0.85, 0.9, 1.0), 2.4)
	_target = Glass.new()
	(_target as Glass).truck = self
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.36
	shape.shape = ball
	_target.add_child(shape)
	_target.collision_layer = 1
	_target.collision_mask = 0
	_target.set_meta(&"surface", &"metal")
	lamp.add_child(_target)


func _housing() -> void:
	var kit := Make.kit(lamp, 1000.0)
	kit.surf = MapSurf.PAINT_CHIPPED
	var paint := Color(0.2, 0.23, 0.16)
	var lie := Basis(Vector3.RIGHT, PI * 0.5)
	kit.cylinder(Transform3D(lie, Vector3.ZERO), 0.3, 0.42, paint, &"", 20, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(lie, Vector3(0, 0, 0.27)), 0.3, 0.13, paint.darkened(0.2), &"", 20, MapKit.Kind.METAL, 0.16)
	kit.surf = MapSurf.STEEL
	kit.cylinder(Transform3D(lie, Vector3(0, 0, -0.23)), 0.32, 0.05, Color(0.55, 0.57, 0.6), &"", 20, MapKit.Kind.METAL)
	for x: float in [-0.36, 0.36]:
		kit.box(Vector3(x, -0.16, 0), Vector3(0.05, 0.36, 0.09), Color(0.13, 0.14, 0.12), &"", 0.0, 0.008, MapKit.Kind.METAL)
	kit.box(Vector3(0, -0.34, 0), Vector3(0.78, 0.05, 0.12), Color(0.13, 0.14, 0.12), &"", 0.0, 0.008, MapKit.Kind.METAL)
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.46, 0)), 0.07, 0.24, Color(0.13, 0.14, 0.12), &"", 12, MapKit.Kind.METAL)
	Make.finish(kit, null)


## The burning face of the lamp: gone once it is shot out.
func _make_face() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(2.2, 2.3, 2.5)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.27
	disc.bottom_radius = 0.27
	disc.height = 0.03
	disc.radial_segments = 20
	disc.material = material
	_face = MeshInstance3D.new()
	_face.mesh = disc
	_face.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.245))
	_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.add_child(_face)


## The shaft of light in the falling snow: a soft cone, brighter down the middle, fading with distance.
func _make_beam() -> void:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float power = 1.0;
varying float along;
varying vec3 spot;
void vertex() {
	along = clamp(0.5 - VERTEX.y / 30.0, 0.0, 1.0);
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	// Seen edge on it fades to nothing, so the cone has no rim.
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float flakes = fract(sin(dot(floor(spot * 9.0 + vec3(TIME * 14.0, TIME * 7.0, TIME * 9.0)), vec3(12.9, 78.2, 37.7))) * 43758.5);
	float drift = 0.82 + 0.18 * sin(spot.x * 1.7 + TIME * 2.3) * sin(spot.y * 2.1 - TIME * 1.4);
	ALBEDO = vec3(0.62, 0.7, 0.88) * power * (pow(facing, 2.2) * drift * 0.2 + step(0.992, flakes) * 0.5 * facing) * pow(1.0 - along, 1.3);
}"""
	_beam_material.shader = shader
	var cone := CylinderMesh.new()
	cone.top_radius = 0.28
	cone.bottom_radius = 4.0
	cone.height = 30.0
	cone.radial_segments = 24
	cone.rings = 6
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = _beam_material
	_beam.mesh = cone
	# The narrow end at the lamp, pointing along -z.
	_beam.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -15.3))
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.add_child(_beam)


func drive(path: PackedVector3Array, speed: float) -> void:
	_path = path
	_speed = speed
	_leg = 1
	position = path[0]


func arrived() -> bool:
	return _leg >= _path.size()


func switch_on(on: bool) -> void:
	lit = on
	_light.visible = on
	_beam.visible = on
	_glare.visible = on
	_face.visible = on


func smash() -> void:
	if not lit:
		return
	switch_on(false)
	Sfx.play_at(&"ping_steel", lamp.global_position)
	Fx.puff(lamp.global_position, Vector3.UP, 1.2, Color(0.5, 0.5, 0.55, 0.5))
	for i in 7:
		Fx.impact(lamp.global_position, Vector3.UP.rotated(Vector3.RIGHT, randf_range(-1.0, 1.0)).rotated(Vector3.UP, i), &"metal", Vector3.DOWN, _target)
	lamp_shot.emit()


func _physics_process(delta: float) -> void:
	_age += delta
	if _leg < _path.size():
		var to := _path[_leg] - position
		if to.length() <= _speed * delta:
			position = _path[_leg]
			_leg += 1
		else:
			position += to.normalized() * _speed * delta
	if not lit:
		return
	var spot := follows.eyes() if follows else aim + Vector3(sin(_age * 0.55) * 7.5, sin(_age * 1.3) * 0.5, 0.0)
	var want := Transform3D(Basis.IDENTITY, lamp.global_position).looking_at(spot, Vector3.UP).basis
	lamp.global_basis = lamp.global_basis.slerp(want, 1.0 - exp(-delta * (5.0 if follows else 2.5))).orthonormalized()
	# The glare swells when it looks straight at the eye.
	var camera := get_viewport().get_camera_3d()
	if camera:
		var way := (camera.global_position - lamp.global_position).normalized()
		var on := pow(maxf((-lamp.global_basis.z).dot(way), 0.0), 40.0)
		_glare.scale = Vector3.ONE * (0.55 + on * 2.6)
