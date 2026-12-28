class_name AirHealth
extends Health
## The hull of a helicopter: rifle bullets wear it down slowly (about 250), two rockets or one Strela
## bring it down. Its own side cannot hurt it.

const HULL := 250.0
const ROCKET := 130.0
const STRELA := 260.0

var team: int = 0
var _blasted: int = -1000


func _init() -> void:
	maximum = HULL


func apply(hit: HitInfo) -> Result:
	var by := hit.shooter as Fighter
	if dead or (by and by.team == team) or hit.damage <= 0.0:
		return Result.NONE
	var harm := 1.0
	if hit.weapon and hit.weapon.is_explosive():
		# A rocket strikes and then bursts: count it once.
		if Engine.get_physics_frames() - _blasted < 6:
			return Result.NONE
		_blasted = Engine.get_physics_frames()
		harm = STRELA if hit.weapon.id == &"strela3" else ROCKET
	elif hit.weapon and hit.weapon.group == WeaponData.Group.SNIPER:
		harm = 4.0
	elif hit.weapon and hit.weapon.group == WeaponData.Group.LMG:
		harm = 1.4
	current = maxf(0.0, current - harm)
	changed.emit(current)
	damaged.emit(hit)
	if current <= 0.0:
		dead = true
		died.emit(hit)
		return Result.KILL
	return Result.HIT
