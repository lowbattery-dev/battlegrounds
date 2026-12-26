class_name WeaponData
extends Resource
## All the numbers for one gun. Change a file in weapons/data to change how a gun plays.

enum Group { RIFLE, SMG, LMG, SNIPER, SHOTGUN, PISTOL, LAUNCHER, SPECIAL }
enum FireMode { AUTO, SEMI, BURST }
## What readies the next round: the gun itself, or the shooter's hand.
enum Action { SELF, PUMP, BOLT }
## A whole magazine at once, or one round at a time.
enum Reload { MAGAZINE, ROUNDS }
enum Shot { BULLET, ROCKET, GRENADE, BOLT, BLADE, FRAG }
## Whether a rocket can follow an aircraft, or refuses to fire without one.
enum Lock { NONE, OPTIONAL, NEEDED }

const GROUP_NAMES: Array[String] = ["Assault rifles", "Submachine guns", "Machine guns", "Sniper rifles",
	"Shotguns", "Pistols", "Launchers", "Special"]

@export var id: StringName = &"m4a1"
@export var display_name: String = "M4A1"
## One plain line for the armoury.
@export var blurb: String = ""
@export var group: Group = Group.RIFLE
## What is mounted on it, by name. Set by Attachments, never in the data files.
@export var fitted: Array[StringName] = []
## One name for the gun and what is on it, such as m4a1+red_dot. Arsenal.data() understands it.
var key: StringName:
	get: return id if fitted.is_empty() else StringName("%s+%s" % [id, "+".join(PackedStringArray(fitted))])

@export_group("Damage")
## Full damage up to range_near metres, falling evenly to damage_far at range_far.
@export var damage_near: float = 40.0
@export var damage_far: float = 30.0
@export var range_near: float = 37.5
@export var range_far: float = 50.0
## Past this the shot does nothing.
@export var max_range: float = 250.0
@export var pellets: int = 1
@export var head_multiplier: float = 1.4
@export var chest_multiplier: float = 1.0
@export var stomach_multiplier: float = 1.0
@export var limb_multiplier: float = 1.0
## Metres of wood a bullet can go through. Harder things stop it sooner.
@export var penetration: float = 0.5

@export_group("Firing")
@export var fire_mode: FireMode = FireMode.AUTO
@export var action: Action = Action.SELF
@export var rounds_per_minute: float = 750.0
@export var burst_count: int = 3
## Seconds between the last shot of a burst and the next burst.
@export var burst_pause: float = 0.26
@export var magazine: int = 30
@export var reserve: int = 90

@export_group("Rockets, bolts and grenades")
@export var shot: Shot = Shot.BULLET
@export var shot_speed: float = 45.0
## Share of normal gravity that pulls it down.
@export var shot_drop: float = 0.0
@export var shot_fuse: float = 0.0
## Closer than this it has not armed yet and only hits like a thrown brick.
@export var arm_distance: float = 0.0
@export var direct_damage: float = 0.0
@export var blast_radius: float = 0.0
@export var blast_near: float = 0.0
@export var blast_far: float = 0.0
@export var lock: Lock = Lock.NONE

@export_group("Handling")
@export var aim_time: float = 0.25
@export var raise_time: float = 0.55
@export var lower_time: float = 0.35
@export var sprint_out_time: float = 0.25
@export var move_multiplier: float = 0.95
@export var aim_move_multiplier: float = 0.4
## Field of view while aiming, as a share of the normal one.
@export var aim_zoom: float = 0.8
## Looks through a telescopic sight that fills the screen.
@export var scoped: bool = false
## How far the sight wanders while scoped, in degrees.
@export var sway: float = 0.0

@export_group("Reloading")
@export var reload_style: Reload = Reload.MAGAZINE
@export var reload_time: float = 2.5
@export var reload_empty_time: float = 3.25
## Seconds into the reload when the new rounds count. After this it can be cut short.
@export var reload_commit: float = 1.8
## One at a time: until the first is in, for each one after, and to close up.
@export var first_round_time: float = 1.0
@export var next_round_time: float = 0.567
@export var finish_time: float = 0.4

@export_group("Spread, in degrees from the centre")
@export var hip_spread: float = 2.6
@export var hip_spread_max: float = 6.0
@export var hip_spread_moving: float = 1.6
@export var hip_spread_air: float = 3.0
@export var hip_spread_per_shot: float = 0.6
@export var aim_spread: float = 0.03

@export_group("Recoil")
## Each shot throws the view up at a random speed between these, in degrees a second.
@export var kick_up: Vector2 = Vector2(-25.0, 55.0)
## And sideways between these: left is negative.
@export var kick_side: Vector2 = Vector2(-30.0, 40.0)
## How hard the view is pulled back to where you were aiming. Higher is steadier.
@export var center_speed: float = 1500.0
## How far the gun itself jumps on screen, compared with the M4A1.
@export var gun_kick: float = 1.0


func seconds_per_shot() -> float:
	return 60.0 / rounds_per_minute


func is_explosive() -> bool:
	return blast_radius > 0.0


func damage_at(distance: float, zone: StringName) -> float:
	if distance > max_range:
		return 0.0
	var amount := damage_near
	if distance > range_near:
		amount = lerpf(damage_near, damage_far, clampf((distance - range_near) / maxf(range_far - range_near, 0.01), 0.0, 1.0))
	match zone:
		&"head": amount *= head_multiplier
		&"chest": amount *= chest_multiplier
		&"stomach": amount *= stomach_multiplier
		&"limb": amount *= limb_multiplier
	return amount


## Blast damage falls evenly from the middle to the edge.
func blast_at(distance: float) -> float:
	if blast_radius <= 0.0 or distance > blast_radius:
		return 0.0
	return lerpf(blast_near, blast_far, distance / blast_radius)
