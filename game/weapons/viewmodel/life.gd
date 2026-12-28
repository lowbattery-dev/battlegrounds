extends RefCounted
## The little things that make the gun feel carried by somebody: after some quiet seconds it is turned in the
## light and looked over, on the first draw of a life its action is worked once, and close to a wall it is
## taken aside. All of it is only seen: any key, shot or movement of the mouse breaks it off at once.

const Action := preload("res://weapons/viewmodel/action.gd")
const Chamber := preload("res://weapons/viewmodel/actions_chamber.gd")
const Rest := preload("res://weapons/viewmodel/rest.gd")
const E := Action.Ease

## Seconds without a key or the mouse before the gun is looked over, the first time and after that.
const QUIET := 9.0
const QUIET_AGAIN := 17.0
## Metres to a wall at which the gun starts to give way, and at which it is fully aside.
const NEAR := 0.85
const CLOSE := 0.4
## Added to the gun's place and turn when it is fully aside: up, in, and muzzle to the upper left.
const ASIDE_MOVE := Vector3(-0.03, -0.035, 0.1)
const ASIDE_TURN := Vector3(24.0, 38.0, 14.0)

var _quiet: float = 0.0
var _wait: float = QUIET
## How far the gun is taken aside, 0 to 1.
var _aside: float = 0.0
## The guns already drawn in this life, by their key.
var _drawn := {}


## A new life: every gun is new in the hands again.
func reborn() -> void:
	_drawn.clear()


## The action of a first draw, or none: worked once as the gun comes up. Guns whose bolt stays back on an
## empty magazine are left out, or the bolt would jump back to show it.
func first_draw(rest: Rest, key: Variant) -> Action:
	if _drawn.has(key):
		return null
	_drawn[key] = true
	var model := rest.model
	if model.chamber == GunModel.Chamber.NONE or model.locks_open or model.chamber == GunModel.Chamber.CATCH \
			or model.chamber == GunModel.Chamber.THUMB:
		return null
	var a := Action.new()
	var start := 0.22
	a.length = start + Chamber.length(model.chamber) + 0.3
	a.gun(0.0, Vector3.ZERO, Vector3.ZERO)
	Chamber.add(a, rest, start)
	rest.home(a, Action.LEFT, a.length - 0.02)
	a.gun(a.length, Vector3.ZERO, Vector3.ZERO)
	return a


## Turned to the left side, then over to the other to see into the action, and back.
static func look_over() -> Action:
	var a := Action.new()
	a.length = 3.9
	a.gun(0.0, Vector3.ZERO, Vector3.ZERO)
	a.gun(0.6, Vector3(-0.055, 0.03, 0.015), Vector3(7.0, 30.0, -34.0))
	a.gun(1.6, Vector3(-0.06, 0.035, 0.02), Vector3(10.0, 37.0, -40.0))
	a.gun(2.3, Vector3(-0.04, 0.028, -0.005), Vector3(13.0, -7.0, 36.0))
	a.gun(3.1, Vector3(-0.042, 0.03, 0.0), Vector3(16.0, -10.0, 43.0))
	a.gun(a.length, Vector3.ZERO, Vector3.ZERO)
	a.sound(0.15, &"reload_foley")
	a.sound(1.75, &"reload_foley")
	return a


## Is the player doing anything at all?
static func busy(player: Player) -> bool:
	if player.look_delta.length_squared() > 0.000001 or player.velocity.length_squared() > 0.04:
		return true
	if player.aim > 0.0 or player.hands_busy() or player.weapon.state != Weapon.State.READY:
		return true
	return not player.script_buttons.is_empty() if player.scripted else Input.is_anything_pressed()


## True on the frame the gun should start to be looked over.
func idle(delta: float, player: Player) -> bool:
	if busy(player) or player.knife_out() or not player.on_ground:
		_quiet = 0.0
		_wait = QUIET
		return false
	_quiet += delta
	if _quiet < _wait:
		return false
	_quiet = 0.0
	_wait = QUIET_AGAIN
	return true


## How far a wall right ahead has the gun taken aside, eased, 0 to 1. Not while aiming.
func aside(delta: float, player: Player) -> float:
	var eye := player.camera.global_transform
	var ahead := PhysicsRayQueryParameters3D.create(eye.origin, eye.origin - eye.basis.z * NEAR, 1)
	var wall := player.get_world_3d().direct_space_state.intersect_ray(ahead)
	var wanted := 0.0
	if not wall.is_empty():
		wanted = clampf((NEAR - eye.origin.distance_to(wall.position)) / (NEAR - CLOSE), 0.0, 1.0)
	_aside = move_toward(_aside, wanted, delta * 4.5)
	return smoothstep(0.0, 1.0, _aside) * (1.0 - smoothstep(0.0, 1.0, player.aim))
