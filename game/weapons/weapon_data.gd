class_name WeaponData
extends Resource
## All the numbers for one gun. Change a .tres file to change how a gun feels.

enum FireMode { AUTO, SEMI }

@export var id: StringName = &"kestrel"
@export var display_name: String = "Kestrel"
@export var fire_mode: FireMode = FireMode.AUTO

@export_group("Damage")
@export var damage_near: float = 36.0
@export var damage_far: float = 26.0
## Full damage up to range_near metres, falling evenly to damage_far at range_far.
@export var range_near: float = 30.0
@export var range_far: float = 50.0
@export var max_range: float = 250.0
@export var pellets: int = 1
@export var head_multiplier: float = 1.4
@export var limb_multiplier: float = 1.0

@export_group("Firing")
@export var rounds_per_minute: float = 700.0
@export var magazine: int = 30
@export var reserve: int = 120

@export_group("Handling")
@export var aim_time: float = 0.24
@export var raise_time: float = 0.55
@export var sprint_out_time: float = 0.2
@export var reload_time: float = 2.4
@export var reload_empty_time: float = 3.0
## Seconds into the reload when the new rounds count. After this it can be cut short.
@export var reload_commit: float = 1.55
@export var reload_empty_commit: float = 1.7
@export var move_multiplier: float = 0.95
@export var aim_move_multiplier: float = 0.42
## Field of view while aiming, as a share of the normal one.
@export var aim_zoom: float = 0.8

@export_group("Spread, in degrees from the centre")
@export var hip_spread: float = 2.2
@export var hip_spread_moving: float = 1.6
@export var hip_spread_air: float = 3.0
@export var hip_spread_per_shot: float = 0.35
@export var hip_spread_max: float = 5.5
@export var crouch_spread_multiplier: float = 0.75
@export var aim_spread: float = 0.03

@export_group("Recoil, in degrees")
## Where the aim drifts, shot by shot (x right, y up). The last entries repeat.
@export var climb: PackedVector2Array = PackedVector2Array()
@export var climb_loop_from: int = 0
@export var climb_random: Vector2 = Vector2(0.1, 0.05)
## The sharp jolt on each shot, which springs straight back.
@export var punch: Vector2 = Vector2(0.25, 0.55)
@export var punch_roll: float = 0.5
@export var hip_recoil_multiplier: float = 0.85
@export var crouch_recoil_multiplier: float = 0.85
## How fast the aim settles after you stop firing. Higher is faster.
@export var settle_speed: float = 6.0


func seconds_per_shot() -> float:
	return 60.0 / rounds_per_minute


func damage_at(distance: float, zone: StringName) -> float:
	var amount := damage_near
	if distance > range_near:
		amount = lerpf(damage_near, damage_far, clampf((distance - range_near) / maxf(range_far - range_near, 0.01), 0.0, 1.0))
	match zone:
		&"head": amount *= head_multiplier
		&"limb": amount *= limb_multiplier
	return amount


func climb_step(shot: int) -> Vector2:
	if climb.is_empty():
		return Vector2.ZERO
	if shot < climb.size():
		return climb[shot]
	var loop := maxi(climb.size() - climb_loop_from, 1)
	return climb[mini(climb_loop_from + (shot - climb.size()) % loop, climb.size() - 1)]
