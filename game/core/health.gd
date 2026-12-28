class_name Health
extends Node
## Health for anything that can be hurt. Heals itself after a rest if regen is on.

enum Result { NONE, HIT, KILL }

signal damaged(hit: HitInfo)
signal died(hit: HitInfo)
signal changed(current: float)

## Share of blast damage that gets through Padding.
const PADDING := 0.65

@export var maximum: float = 100.0
@export var regenerates: bool = false
@export var regen_delay: float = 5.0
@export var regen_time: float = 1.5

var current: float = 100.0
var dead: bool = false
## Whose health this is. Targets have nobody.
var fighter: Fighter
## Who has hurt them since they were last whole, and by how much: for assists.
var hurt_by: Dictionary[Fighter, float] = {}
## Every body part that feeds this health.
var boxes: Array[Hitbox] = []
var _since_hurt: float = 999.0


func _ready() -> void:
	current = maximum


func _physics_process(delta: float) -> void:
	_since_hurt += delta
	if regenerates and not dead and not (fighter and fighter.gear.last_stand) and current < maximum and _since_hurt >= regen_delay:
		current = minf(maximum, current + maximum / regen_time * delta)
		changed.emit(current)
		if current >= maximum:
			hurt_by.clear()


func apply(hit: HitInfo) -> Result:
	if dead or hit.damage <= 0.0:
		return Result.NONE
	var by := hit.shooter as Fighter
	if Streaks.spares(hit, fighter):
		return Result.NONE
	if fighter and by and by != fighter:
		if Teams.friends(fighter, by):
			return Result.NONE
		hurt_by[by] = hurt_by.get(by, 0.0) + hit.damage
	_since_hurt = 0.0
	var damage := hit.damage
	if fighter and hit.weapon and hit.weapon.is_explosive() and fighter.has_perk(&"padding"):
		damage *= PADDING
	current = maxf(0.0, current - damage)
	changed.emit(current)
	damaged.emit(hit)
	if current <= 0.0 and fighter and fighter.gear.last_word(hit):
		current = FighterGear.LAST_HEALTH
		changed.emit(current)
		return Result.HIT
	if current <= 0.0:
		dead = true
		died.emit(hit)
		return Result.KILL
	return Result.HIT


func reset() -> void:
	dead = false
	current = maximum
	hurt_by.clear()
	_since_hurt = 999.0
	changed.emit(current)
