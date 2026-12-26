class_name SoldierBody
extends Node3D
## The body of a fighter as others see it: uniform, gun, movement, and the hitboxes bullets look for.
## It decides nothing. Feed it a BodyState every frame with show_state().
## THIS IS A STAND-IN made of capsules, so that bots and matches can be built before the real soldier exists.
## The real one keeps this class name and these functions.

const COLORS: Array[Color] = [Color("8a8f86"), Color("5f7f9c"), Color("9a5a3c")]

var team: int = 0
var _health: Health
var _boxes: Array[Hitbox] = []
var _trunk := MeshInstance3D.new()
var _head := MeshInstance3D.new()
var _gun := MeshInstance3D.new()
var _fallen: float = 0.0


## Make the body for a team. Its hitboxes feed "health"; leave it null for a replay's ghost.
func setup(for_team: int, health: Health = null) -> void:
	team = for_team
	_health = health
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = COLORS[team]
	var trunk := CapsuleMesh.new()
	trunk.radius = 0.24
	trunk.height = 1.5
	_trunk.mesh = trunk
	var head := SphereMesh.new()
	head.radius = 0.13
	head.height = 0.28
	_head.mesh = head
	var gun := BoxMesh.new()
	gun.size = Vector3(0.05, 0.08, 0.7)
	_gun.mesh = gun
	for part: MeshInstance3D in [_trunk, _head, _gun]:
		part.material_override = cloth
		add_child(part)
	if health:
		_box(&"head", 0.15, 0.0)
		_box(&"chest", 0.24, 0.55)
		_box(&"stomach", 0.22, 0.45)
		_box(&"limb", 0.2, 0.8)


func _box(zone: StringName, radius: float, tall: float) -> void:
	var box := Hitbox.new()
	box.zone = zone
	box.health = _health
	var shape := CollisionShape3D.new()
	if tall > 0.0:
		var form := CapsuleShape3D.new()
		form.radius = radius
		form.height = tall
		shape.shape = form
	else:
		var form := SphereShape3D.new()
		form.radius = radius
		shape.shape = form
	box.add_child(shape)
	add_child(box)
	_boxes.append(box)


## Pose the body for this moment.
func show_state(state: BodyState, delta: float) -> void:
	global_position = state.at
	rotation = Vector3(0.0, deg_to_rad(state.yaw), 0.0)
	_fallen = move_toward(_fallen, 1.0 if state.down else 0.0, delta / 0.5)
	var lying := maxf(clampf(state.level - 1.0, 0.0, 1.0), _fallen)
	var tall := lerpf(lerpf(1.8, 1.2, clampf(state.level, 0.0, 1.0)), 0.5, lying)
	_trunk.rotation.x = lying * PI * 0.5
	_trunk.position.y = lerpf(tall * 0.42, 0.25, lying)
	_trunk.scale.y = lerpf(tall / 1.8, 1.0, lying)
	_head.position = Vector3(0.0, tall - 0.16, -0.1).lerp(Vector3(0.0, 0.3, -0.85), lying)
	_gun.position = Vector3(0.12, tall * 0.76, -0.35)
	_gun.rotation.x = deg_to_rad(state.pitch)
	_gun.visible = not state.down
	if _health:
		var heights := [tall - 0.16, tall * 0.72, tall * 0.5, tall * 0.22]
		for i in _boxes.size():
			_boxes[i].position = Vector3(0.0, heights[i], 0.0)
			_boxes[i].collision_layer = 0 if state.down else 4


## The end of the barrel in the world, for flashes and tracers.
func muzzle() -> Vector3:
	return _gun.global_transform * Vector3(0.0, 0.0, -0.38)


## Where the eyes are drawn, for the camera of someone watching or a replay.
func eyes() -> Vector3:
	return _head.global_position


## Hide or show the head and arms, when a camera looks out of this body's own eyes.
func show_from_inside(inside: bool) -> void:
	_head.visible = not inside
