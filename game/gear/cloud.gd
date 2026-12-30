class_name GearCloud
extends Node3D
## A cloud from a smoke or gas canister: soft lit puffs that swell, hang and thin out. Smoke blocks sight
## (GearCloud.blocks); gas chokes whoever stands in it.

const SHADER := preload("res://gear/cloud.gdshader")
const Outline := preload("res://fx/outline.gd")
const PUFFS := 30
const KINDS := {
	&"smoke": {"seconds": 14.0, "radius": 4.6, "colour": Color(0.52, 0.53, 0.54, 1.0), "tall": 0.68, "sound": &"smoke_hiss"},
	&"gas": {"seconds": 9.0, "radius": 3.8, "colour": Color(0.86, 0.7, 0.42, 0.34), "tall": 0.45, "sound": &"gas_hiss"},
}
const SWELL := 1.6
const THIN := 2.5
## A puff's picture is clear beyond this share of its width from the middle.
const EDGE := 0.42

static var live: Array[GearCloud] = []

var kind: StringName = &"smoke"
var by: Fighter
var age: float = 0.0
var seconds: float = 10.0
var radius: float = 4.0
var _material := ShaderMaterial.new()
## Where each puff hangs in the world, and how far it reaches from there.
var _spots := PackedVector3Array()
var _reach := PackedFloat32Array()
var _shade := StandardMaterial3D.new()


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
		if cloud._between(from, to) >= 1.0:
			return true
	return false


## How much of the cloud lies between two places: 1 or more hides one from the other. It adds up the puffs,
## so a cloud stopped by a wall hides nothing on the wall's far side.
func _between(from: Vector3, to: Vector3) -> float:
	var middle := global_position + Vector3.UP * radius * 0.3
	if Geometry3D.get_closest_point_to_segment(middle, from, to).distance_to(middle) > radius * 1.4:
		return 0.0
	var sum := 0.0
	for i in _spots.size():
		var off := Geometry3D.get_closest_point_to_segment(_spots[i], from, to).distance_to(_spots[i])
		sum += 1.0 - smoothstep(_reach[i] * 0.5, _reach[i], off)
		if sum >= 1.0:
			break
	return sum


## 0 outside, 1 deep inside the cloud at this moment.
func thickness(at: Vector3) -> float:
	if at.distance_to(global_position) > radius * 2.0:
		return 0.0
	var sum := 0.0
	for i in _spots.size():
		sum += 1.0 - smoothstep(_reach[i] * 0.45, _reach[i], at.distance_to(_spots[i]))
		if sum >= 1.0:
			break
	return clampf(sum, 0.0, 1.0) * smoothstep(0.0, SWELL, age) * (1.0 - smoothstep(seconds - THIN, seconds, age))


func _ready() -> void:
	var about: Dictionary = KINDS[kind]
	seconds = about.seconds
	radius = about.radius
	live.append(self)
	GearSound.at(about.sound, global_position, 0.0, 9.0)
	var puffs := MultiMesh.new()
	puffs.transform_format = MultiMesh.TRANSFORM_3D
	puffs.use_custom_data = true
	puffs.mesh = Outline.card()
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
		var reach := _room(space, global_position + spot, rng.randf_range(0.85, 1.2) * radius * 1.05 * EDGE)
		_spots.append(global_position + spot)
		_reach.append(reach)
		puffs.set_instance_transform(i, Transform3D(Basis.IDENTITY, spot))
		# Uneven: some knots of it are darker than others.
		# Gas takes the older, torn frames: thinner and less like a bush.
		puffs.set_instance_custom_data(i, Color(float(rng.randi() % 10) + (8.0 if kind == &"gas" else 0.0), rng.randf(), reach / EDGE, rng.randf_range(0.65, 1.15)))
	var view := MultiMeshInstance3D.new()
	view.multimesh = puffs
	view.custom_aabb = AABB(Vector3.ONE * -radius * 2.0, Vector3.ONE * radius * 4.0)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = SHADER
	_material.set_shader_parameter(&"outlines", Outline.texture())
	_material.set_shader_parameter(&"atlas", preload("res://fx/textures.gd").BLAST)
	_material.set_shader_parameter(&"tint", about.colour)
	for light: StringName in [&"sun_colour", &"sky_colour"]:
		var found: Variant = Fx.puffs.material.get_shader_parameter(light)
		if found != null:
			_material.set_shader_parameter(light, found)
	view.material_override = _material
	add_child(view)
	_cast_shade(space)


## How far a puff may reach before it would show on the other side of a wall.
func _room(space: PhysicsDirectSpaceState3D, at: Vector3, wanted: float) -> float:
	var least := wanted
	for i in 9:
		var way := Vector3.UP if i == 8 else Vector3(cos(i * PI * 0.25), 0.0, sin(i * PI * 0.25))
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + way * wanted, 1))
		if not wall.is_empty():
			least = minf(least, at.distance_to(wall.position) * 1.1)
	return maxf(least, 0.35)


## A soft dark patch under it: without one the cloud seems to float before the picture.
func _cast_shade(space: PhysicsDirectSpaceState3D) -> void:
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3, global_position + Vector3.DOWN * 1.2, 1))
	if ground.is_empty():
		return
	var fall := GradientTexture2D.new()
	fall.fill = GradientTexture2D.FILL_RADIAL
	fall.fill_from = Vector2(0.5, 0.5)
	fall.fill_to = Vector2(0.5, 0.0)
	fall.gradient = Gradient.new()
	fall.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fall.gradient.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.6), Color(1.0, 1.0, 1.0, 0.0)])
	_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shade.albedo_texture = fall
	_shade.albedo_color = Color(0.02, 0.025, 0.03, 0.0)
	_shade.render_priority = -1
	var patch := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * radius * 2.1
	patch.mesh = sheet
	patch.material_override = _shade
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)
	patch.global_position = ground.position + Vector3.UP * 0.02


func _exit_tree() -> void:
	live.erase(self)


func _physics_process(delta: float) -> void:
	age += delta
	_material.set_shader_parameter(&"age", age)
	_material.set_shader_parameter(&"thin", smoothstep(seconds - THIN, seconds, age))
	_material.set_shader_parameter(&"grow", 1.0 - pow(1.0 - clampf(age / SWELL, 0.0, 1.0), 3.0))
	_shade.albedo_color.a = 0.4 * KINDS[kind].colour.a * smoothstep(0.0, SWELL, age) * (1.0 - smoothstep(seconds - THIN, seconds, age))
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
