class_name BodyState
extends RefCounted
## Everything about a fighter that can be seen from outside, at one moment. The body on screen is drawn from
## this and nothing else, so a kill replay can feed it the past just as a fighter feeds it the present.
## Things that happen (shots, stabs, throws, hits) are counters: one more than before means it just happened.

var at := Vector3.ZERO
var velocity := Vector3.ZERO
## Degrees. Pitch is up.
var yaw: float = 0.0
var pitch: float = 0.0
## 0 standing, 1 crouched, 2 lying down.
var level: float = 0.0
## 0 from the hip, 1 aimed.
var aim: float = 0.0
var sprinting: bool = false
var on_ground: bool = true
var mantling: bool = false
var diving: bool = false
## Sliding, and how far down it, 0 to 1.
var sliding: bool = false
var slide: float = 0.0
var slides: int = 0
var down: bool = false
## The gun in hand, and what is being done with it (Weapon.State).
var gun: StringName = &"m4a1"
var gun_state: int = Weapon.State.READY
## How far a reload is, 0 to 1.
var reload: float = 0.0
var cooking: bool = false
## Which thrown thing is in the hand or just left it.
var held: StringName = &"frag"
## Down with a pistol and one more chance.
var last_stand: bool = false
## 0 to 1: blinded by a flash; reeling from a stun or gas.
var blind: float = 0.0
var daze: float = 0.0
## Both hands at work on something in front: arming a bomb, opening a crate.
var using: bool = false
var shots: int = 0
var stabs: int = 0
## Which cut the last one was (Fighter.melee_kind).
var stab_kind: StringName = &"quick"
var throws: int = 0
var hurts: int = 0
## The last thing that hit them: which way it was going, where on the body, and how hard.
var hit_way := Vector3.FORWARD
var hit_zone: StringName = &"chest"
var hit_force: float = 1.0
## Where it landed, in the world, and what did it: "rifle", "pistol", "heavy" (a shotgun close up or a sniper
## rifle), "knife" or "blast". The last decides how a killed body falls.
var hit_at := Vector3.ZERO
var hit_kind: StringName = &"rifle"


## The kind of blow a hit was, as the body shows it.
static func kind_of(hit: HitInfo) -> StringName:
	var by := hit.shooter as Fighter
	var gun := hit.weapon
	if gun == null:
		return &"knife" if by != null and by.melee_time >= 0.0 else &"rifle"
	if gun.is_explosive():
		return &"blast"
	if gun.group == WeaponData.Group.SNIPER or (gun.group == WeaponData.Group.SHOTGUN and hit.distance < 9.0):
		return &"heavy"
	return &"pistol" if gun.group == WeaponData.Group.PISTOL else &"rifle"


func copy_from(other: BodyState) -> void:
	at = other.at
	velocity = other.velocity
	yaw = other.yaw
	pitch = other.pitch
	level = other.level
	aim = other.aim
	sprinting = other.sprinting
	on_ground = other.on_ground
	mantling = other.mantling
	diving = other.diving
	sliding = other.sliding
	slide = other.slide
	slides = other.slides
	down = other.down
	gun = other.gun
	gun_state = other.gun_state
	reload = other.reload
	cooking = other.cooking
	held = other.held
	last_stand = other.last_stand
	blind = other.blind
	daze = other.daze
	using = other.using
	shots = other.shots
	stabs = other.stabs
	stab_kind = other.stab_kind
	throws = other.throws
	hurts = other.hurts
	hit_way = other.hit_way
	hit_zone = other.hit_zone
	hit_force = other.hit_force
	hit_at = other.hit_at
	hit_kind = other.hit_kind
