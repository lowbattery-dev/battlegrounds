class_name BotTrigger
extends RefCounted
## The trigger finger: when to shoot, how long a burst, how fast to click, and whether to aim down the sights.

var bot: Bot
var _burst_left: int = 0
var _rest: float = 0.0
var _hold: float = 0.0
var _click_in: float = 0.0
var _shots_seen: int = 0


func _init(owner: Bot) -> void:
	bot = owner


func reset() -> void:
	_burst_left = 0
	_rest = 0.0
	_hold = 0.0
	_click_in = 0.0


## Should the sights come up for a fight at this range?
func wants_sights(far: float) -> bool:
	var data := bot.weapon.data
	match data.group:
		WeaponData.Group.SHOTGUN:
			return far > 9.0
		WeaponData.Group.SMG, WeaponData.Group.PISTOL:
			return far > 9.0
		WeaponData.Group.SNIPER:
			return far > 4.0
	return far > 6.5


## One tick with a target in sight. "point" is what they mean to hit.
func tick(delta: float, point: Vector3, far: float) -> void:
	_rest -= delta
	_hold -= delta
	_click_in -= delta
	var data := bot.weapon.data
	var shots := bot.state.shots
	if shots != _shots_seen:
		_burst_left -= shots - _shots_seen
		_shots_seen = shots
		if _burst_left <= 0 and data.fire_mode == WeaponData.FireMode.AUTO:
			_rest = _pause(far)
	# An empty gun would start loading by itself on a click; when to load is decided elsewhere.
	var on_target := bot.weapon.ammo > 0 and _on_target(point, far)
	if bot.weapon.ammo == 0:
		_burst_left = 0
		_hold = 0.0
	if data.fire_mode == WeaponData.FireMode.AUTO:
		if _burst_left <= 0 and _rest <= 0.0 and on_target:
			_burst_left = _burst(far)
		bot.hold_button(&"fire", _burst_left > 0 and _rest <= 0.0)
		# A burst that has drifted well off is let go.
		if _burst_left > 0 and far > 12.0 and bot.aim_hand.off_by(point) > _tolerance(far) * 3.0 + 2.0:
			_burst_left = 0
			_rest = 0.1
		return
	if _click_in <= 0.0 and on_target:
		var rate := bot.skill.click_rate * bot.rng.randf_range(0.8, 1.15)
		if data.scoped or data.group == WeaponData.Group.SHOTGUN:
			rate = minf(rate, 2.0 + bot.skill.grade * 0.4)
		elif data.fire_mode == WeaponData.FireMode.BURST:
			rate *= 0.6
		# The far shot is taken with more care.
		_click_in = maxf(1.0 / rate, far / 160.0)
		_hold = 0.04
	bot.hold_button(&"fire", _hold > 0.0)


func _on_target(point: Vector3, far: float) -> bool:
	var data := bot.weapon.data
	if data.group == WeaponData.Group.SHOTGUN and far > data.range_far + 2.0:
		return false
	if data.scoped and far > 8.0 and (bot.aim < 0.97 or bot.aim_hand.off_by(point) > rad_to_deg(atan(0.5 / far)) + 0.25):
		return false
	# Waiting for the sights is worth it at range.
	if far > 22.0 and bot.aim < 0.8 and wants_sights(far):
		return false
	return bot.aim_hand.off_by(point) <= _tolerance(far)


## Degrees of error they still pull the trigger at.
func _tolerance(far: float) -> float:
	var body := rad_to_deg(atan(0.45 / maxf(far, 1.0)))
	return body * lerpf(2.6, 1.5, bot.skill.grade / 3.0) + 0.6


func _burst(far: float) -> int:
	if far < 11.0:
		return bot.rng.randi_range(14, 30)
	if far < 26.0:
		return bot.rng.randi_range(4, 8)
	return bot.rng.randi_range(2, 4)


func _pause(far: float) -> float:
	var pause := bot.rng.randf_range(0.14, 0.3) + maxf(far - 20.0, 0.0) * 0.004
	return pause * lerpf(1.5, 1.0, bot.skill.grade / 3.0)
