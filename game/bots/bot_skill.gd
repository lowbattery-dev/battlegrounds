class_name BotSkill
extends RefCounted
## How good a bot is. Difficulty changes how fast it reacts, how well it aims and notices, and how cleverly
## it moves. It never changes health or damage.

enum Level { RECRUIT, REGULAR, VETERAN, ELITE }

const NAMES: Array[String] = ["Recruit", "Regular", "Veteran", "Elite"]

## Every number, for Recruit, Regular, Veteran and Elite.
const TABLE := {
	## Seconds between seeing someone and doing something about it.
	&"reaction": [0.70, 0.45, 0.28, 0.20],
	## Half the width of what they can see, in degrees.
	&"view_half": [55.0, 65.0, 72.0, 80.0],
	## How fast someone in plain view is noticed, per second.
	&"notice": [5.0, 7.0, 10.0, 14.0],
	## Share of a noise's true range they pick up.
	&"ears": [0.7, 0.85, 1.0, 1.1],
	## Top turning speed in degrees a second, and how stiffly the hand settles.
	&"turn_speed": [240.0, 340.0, 460.0, 600.0],
	&"turn_stiffness": [9.0, 11.5, 14.0, 17.0],
	## Aim error in metres at the target: what is left after settling, and what a new target adds.
	&"error": [0.82, 0.42, 0.3, 0.11],
	&"first_error": [1.5, 1.05, 0.6, 0.3],
	## Seconds for the extra error to fall to a third.
	&"settle": [0.75, 0.55, 0.4, 0.28],
	## How far behind a moving target the hand is, in seconds.
	&"lag": [0.16, 0.11, 0.055, 0.025],
	## Share of the gun's kick they pull back down.
	&"recoil_control": [0.4, 0.66, 0.8, 0.9],
	## Clicks a second with a single-shot gun.
	&"click_rate": [3.2, 4.5, 5.8, 7.0],
	## Chance to go for the head.
	&"head": [0.03, 0.08, 0.2, 0.38],
	## Sidestepping in a duel: share of the time spent moving.
	&"strafe": [0.1, 0.5, 0.8, 0.95],
	## How likely to get behind something.
	&"cover": [0.15, 0.6, 0.85, 1.0],
	&"flank": [0.05, 0.3, 0.65, 0.85],
	## Chance each second to throw at someone who is staying put.
	&"grenade": [0.02, 0.08, 0.25, 0.4],
	## How well a grenade is held back before it is thrown, 0 to 1.
	&"cook": [0.0, 0.0, 0.6, 1.0],
	&"teamwork": [0.1, 0.4, 0.8, 1.0],
	## Lies down in long duels.
	&"prone": [0.0, 0.0, 0.0, 0.5],
}

## 0 to 3, and in between for a mixed lobby.
var grade: float = 1.0
var reaction: float
var view_half: float
var notice: float
var ears: float
var turn_speed: float
var turn_stiffness: float
var error: float
var first_error: float
var settle: float
var lag: float
var recoil_control: float
var click_rate: float
var head: float
var strafe: float
var cover: float
var flank: float
var grenade: float
var cook: float
var teamwork: float
var prone: float


## The skill of one bot. With "spread", it lands a little above or below the level asked for.
static func make(level: int, spread: RandomNumberGenerator = null) -> BotSkill:
	var skill := BotSkill.new()
	var at := float(clampi(level, 0, 3))
	if spread:
		at = clampf(at + spread.randf_range(-0.3, 0.3), 0.0, 3.0)
	skill.grade = at
	var low := int(floor(at))
	var high := mini(low + 1, 3)
	for key: StringName in TABLE:
		var values: Array = TABLE[key]
		skill.set(key, lerpf(values[low], values[high], at - low))
	return skill


func level() -> int:
	return roundi(grade)
