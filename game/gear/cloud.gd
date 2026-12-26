class_name GearCloud
extends Node3D
## A cloud from a smoke or gas canister: soft lit puffs that swell, hang and thin out. Smoke blocks sight
## (GearCloud.blocks); gas chokes whoever stands in it.

const SHADER := preload("res://gear/cloud.gdshader")
const PUFFS := 30
const KINDS := {
	&"smoke": {"seconds": 14.0, "radius": 4.6, "colour": Color(0.52, 0.53, 0.54, 1.0), "tall": 0.68, "sound": &"smoke_hiss"},
	&"gas": {"seconds": 9.0, "radius": 3.8, "colour": Color(0.4, 0.43, 0.22, 0.6), "tall": 0.45, "sound": &"gas_hiss"},
}
const SWELL := 1.6
const THIN := 2.5

static var live: Array[GearCloud] = []

var kind: StringName = &"smoke"
var by: Fighter
var age: float = 0.0
var seconds: float = 10.0
var radius: float = 4.0
var _material := ShaderMaterial.new()


static func make(into: Node, at: Vector3, of: StringName, owner_fighter: Fighter) -> GearCloud:
	var cloud := GearCloud.new()
	cloud.kind = of
	cloud.by = owner_fighter
	cloud.position = at
	into.add_child(cloud)
	return cloud


## Is there smoke thick enough between two places to hide one from the other?
static func blocks(from: Vector3, to: Vector3) -> bool:
	for cloud in live:
		if cloud.kind != &"smoke" or cloud.age < SWELL * 0.6 or cloud.age > cloud.seconds - THIN * 0.5:
			continue
		var middle := cloud.global_position + Vector3.UP * cloud.radius * 0.3
		var near := Geometry3D.get_closest_point_to_segment(middle, from, to)
		var off := near - middle
		off.y /= 0.75
		if off.length() < cloud.radius * 0.85:
			return true
	return false


## 0 outside, 1 deep inside the cloud at this moment.
func thickness(at: Vector3) -> float:
	var off := at - (global_position + Vector3.UP * radius * 0.25)
	off.y /= 0.75
	var grown := radius * smoothstep(0.0, SWELL, age)
	var fading := 1.0 - smoothstep(seconds - THIN, seconds, age)
	return clampf((grown - off.length()) / 1.2, 0.0, 1.0) * fading


func _ready() -> void:
	var about: Dictionary = KINDS[kind]
	seconds = about.seconds
	radius = about.radius
	live.append(self)
	GearSound.at(about.sound, global_position, 0.0, 9.0)
	var quad := QuadMesh.new()
	var puffs := MultiMesh.new()
	puffs.transform_format = MultiMesh.TRANSFORM_3D
	puffs.use_custom_data = true
	puffs.mesh = quad
	puffs.instance_count = PUFFS
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	var space := get_world_3d().direct_space_state
	var heart := global_position + Vector3.UP * 0.7
	for i in PUFFS:
		# A dome, filled evenly, with no puff pushed through a wall.
		var turn := i * 2.4
		var out := sqrt((i + 0.5) / PUFFS)
		var spot := Vector3(cos(turn) * out * radius * 0.78, rng.randf_range(0.15, 1.0) * radius * about.tall * (1.0 - out * 0.5),
				sin(turn) * out * radius * 0.78)
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(heart, global_position + spot, 1))
		if not wall.is_empty():
			spot = (wall.position as Vector3).lerp(heart, 0.2) - global_position
		puffs.set_instance_transform(i, Transform3D(Basis.IDENTITY, spot))
		puffs.set_instance_custom_data(i, Color(float(rng.randi() % 16), rng.randf(), rng.randf_range(0.85, 1.2) * radius * 1.05, rng.randf_range(0.82, 1.05)))
	var view := MultiMeshInstance3D.new()
	view.multimesh = puffs
	view.custom_aabb = AABB(Vector3.ONE * -radius * 2.0, Vector3.ONE * radius * 4.0)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = SHADER
	_material.set_shader_parameter(&"atlas", preload("res://fx/textures.gd").SPRITES)
	_material.set_shader_parameter(&"tint", about.colour)
	for light: StringName in [&"sun_colour", &"sky_colour"]:
		var found: Variant = Fx.puffs.material.get_shader_parameter(light)
		if found != null:
			_material.set_shader_parameter(light, found)
	view.material_override = _material
	add_child(view)


func _exit_tree() -> void:
	live.erase(self)


func _physics_process(delta: float) -> void:
	age += delta
	_material.set_shader_parameter(&"age", age)
	_material.set_shader_parameter(&"thin", smoothstep(seconds - THIN, seconds, age))
	_material.set_shader_parameter(&"grow", 1.0 - pow(1.0 - clampf(age / SWELL, 0.0, 1.0), 3.0))
	if age >= seconds:
		queue_free()
		return
	if kind != &"gas":
		return
	for who: Fighter in get_tree().get_nodes_in_group(&"fighters"):
		var friend := is_instance_valid(by) and who != by and Teams.friends(who, by)
		if not who.down and not friend and thickness(who.eyes()) > 0.15:
			who.gear.effects.choke()
			if is_instance_valid(by) and who != by:
				who.gear.marked_by(by)
