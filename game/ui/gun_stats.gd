class_name GunStats
extends Object
## The words and bar lengths that describe a gun, worked out from its WeaponData.
## Every formula is here, so guns of different groups are measured with the same ruler.

enum Bar { DAMAGE, RANGE, FIRE_RATE, CONTROL, SPEED }

const BAR_NAMES: Array[String] = ["Damage", "Range", "Fire rate", "Control", "Speed on your feet"]
## Damage from one pull of the trigger that fills the bar: twice what it takes to drop someone.
const FULL_DAMAGE := 200.0
## Share of a shotgun's pellets that can be counted on to hit.
const PELLETS_LANDING := 0.6
## Metres of useful reach, and of flight speed, that count as long and fast.
const FAR_REACH := 55.0
const FAST_SHOT := 100.0
## Shots a second that fill the bar, and the most a finger manages on single shots.
const FULL_RATE := 16.0
const FINGER_RATE := 7.5


## The short word on the screen display.
static func mode_word(gun: WeaponData) -> String:
	match gun.shot:
		WeaponData.Shot.ROCKET: return "ROCKET"
		WeaponData.Shot.BLADE: return "BLADE"
		WeaponData.Shot.BOLT: return "CROSSBOW"
	match gun.action:
		WeaponData.Action.PUMP: return "PUMP"
		WeaponData.Action.BOLT: return "BOLT"
	match gun.fire_mode:
		WeaponData.FireMode.AUTO: return "AUTO"
		WeaponData.FireMode.BURST: return "BURST"
	return "SEMI"


static func how_it_fires(gun: WeaponData) -> String:
	match mode_word(gun):
		"ROCKET": return "Rocket"
		"BLADE": return "Shoots its blade"
		"CROSSBOW": return "Exploding bolts"
		"PUMP": return "Pump action"
		"BOLT": return "Bolt action"
		"AUTO": return "Automatic"
		"BURST": return "Three-round burst"
	return "Single shots"


static func rounds(gun: WeaponData) -> String:
	return "%d + %d" % [gun.magazine, gun.reserve]


static func rate(gun: WeaponData) -> String:
	return "one per reload" if gun.magazine == 1 else str(roundi(gun.rounds_per_minute))


static func reload_words(gun: WeaponData) -> String:
	if gun.reserve == 0:
		return "no spare rounds"
	if gun.reload_style == WeaponData.Reload.ROUNDS:
		return "%.1f s + %.2f s a round" % [gun.first_round_time, gun.next_round_time]
	if is_equal_approx(gun.reload_time, gun.reload_empty_time):
		return "%.1f s" % gun.reload_time
	return "%.1f s, %.1f s if empty" % [gun.reload_time, gun.reload_empty_time]


static func aiming(gun: WeaponData) -> String:
	return "%.2f s" % gun.aim_time


## All five bars, each from 0 to 1, in Bar order.
static func bars(gun: WeaponData) -> PackedFloat32Array:
	return PackedFloat32Array([damage(gun), reach(gun), fire_rate(gun), control(gun), speed(gun)])


## What one pull of the trigger does to a body close up. The square root spreads out the
## low end, where most guns are.
static func damage(gun: WeaponData) -> float:
	var hit := gun.damage_near * gun.chest_multiplier
	if gun.pellets > 1:
		hit *= gun.pellets * PELLETS_LANDING
	if gun.shot != WeaponData.Shot.BULLET:
		hit = gun.direct_damage + gun.blast_near
	return sqrt(clampf(hit / FULL_DAMAGE, 0.0, 1.0))


## Bullets: how far they stay strong, how much is left after that, and how much the sights magnify.
## Things that fly: how fast, less how much they drop, plus the ability to follow a target.
static func reach(gun: WeaponData) -> float:
	if gun.shot != WeaponData.Shot.BULLET:
		var score := gun.shot_speed / FAST_SHOT * (1.0 - 0.4 * gun.shot_drop)
		return clampf(score + (0.08 if gun.lock != WeaponData.Lock.NONE else 0.0), 0.0, 1.0)
	var metres := (gun.range_near + gun.range_far) * 0.5
	var kept := gun.damage_far / maxf(gun.damage_near, 1.0)
	return clampf(0.6 * clampf(metres / FAR_REACH, 0.0, 1.0) + 0.2 * kept + 0.25 * (1.0 - gun.aim_zoom), 0.0, 1.0)


## Shots a second as really fired, a reload counted for guns that hold one. Square root again.
static func fire_rate(gun: WeaponData) -> float:
	return sqrt(clampf(shots_a_second(gun) / FULL_RATE, 0.0, 1.0))


static func shots_a_second(gun: WeaponData) -> float:
	var between := gun.seconds_per_shot()
	if gun.magazine == 1:
		return 1.0 / (gun.reload_time + between)
	if gun.fire_mode == WeaponData.FireMode.BURST:
		return gun.burst_count / ((gun.burst_count - 1) * between + gun.burst_pause)
	if gun.fire_mode == WeaponData.FireMode.SEMI:
		return minf(1.0 / between, FINGER_RATE)
	return 1.0 / between


## How little the view jumps. Each shot travels speed squared over twice the pull back, in
## degrees; guns that keep firing add to the climb before it has settled.
static func control(gun: WeaponData) -> float:
	var travel := (_mean_square(gun.kick_up) + _mean_square(gun.kick_side)) / (2.0 * gun.center_speed)
	if gun.fire_mode == WeaponData.FireMode.AUTO:
		travel *= 1.0 + 0.15 * shots_a_second(gun)
	elif gun.fire_mode == WeaponData.FireMode.BURST:
		travel *= 1.0 + 0.1 * gun.burst_count
	return 1.0 / (1.0 + travel / 2.5)


## The average square of a speed picked evenly between the two ends.
static func _mean_square(ends: Vector2) -> float:
	return (ends.x * ends.x + ends.x * ends.y + ends.y * ends.y) / 3.0


## Mostly how fast you walk with it, then how soon it is up after a sprint, then walking aimed.
static func speed(gun: WeaponData) -> float:
	return 0.55 * clampf(inverse_lerp(0.75, 1.0, gun.move_multiplier), 0.0, 1.0) \
		+ 0.25 * clampf(inverse_lerp(0.45, 0.15, gun.sprint_out_time), 0.0, 1.0) \
		+ 0.2 * clampf(inverse_lerp(0.3, 0.8, gun.aim_move_multiplier), 0.0, 1.0)
