class_name Companion
extends StoryBot
## One of Lantern at the player's side. Takes the same orders as anyone, cannot die unless the script
## says so (mortal), and shoots softly enough that the player gets the kills.

const SOFT := 0.35

var mortal: bool = false:
	set(value):
		mortal = value
		if health:
			health.maximum = 100.0 if value else 1.0e7
			health.current = health.maximum


## "who" is a name in Cast.
static func join(who: StringName) -> Companion:
	var person := Cast.of(who)
	var guns: Array = []
	for key: StringName in person.guns:
		var soft := Arsenal.data(key).duplicate() as WeaponData
		soft.damage_near *= SOFT
		soft.damage_far *= SOFT
		guns.append(soft)
	var made := StoryBot.make(Companion, Teams.LANTERN, person.name, BotSkill.Level.REGULAR, guns, person.look) as Companion
	made.cast_name = who
	made.tight = true
	return made


func _ready() -> void:
	super()
	mortal = mortal


## The nearest cover that faces the danger, and stay behind it.
func take_cover(from: Vector3, within: float = 8.0) -> void:
	var spot: BattleMap.Cover = world.pick_cover(self, from, within)
	if spot:
		go(spot.at, true, from)
		kneeling = spot.low


func hold_door(where: Vector3, outward: Vector3) -> void:
	go(where, false, outward)
	kneeling = true
