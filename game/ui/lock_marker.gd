extends HudWidget
## Corner brackets that close in on whatever a launcher is locking on to, and a diamond that
## seats round it when it has it.

const WIDE := 90.0
const TIGHT := 26.0
const ARM := 9.0
## Seconds between seeking beeps at the start of a lock and just before it holds.
const SLOW_BEEP := 0.4
const FAST_BEEP := 0.12

var _spot := Vector2.ZERO
var _progress := 0.0
## A launcher that cannot fire without a target is being aimed at none.
var _searching := false
var _seen := false
var _beep := 0.0
var _locked := false
var _drawn := []


func _process(delta: float) -> void:
	_seen = false
	_searching = false
	var locked := false
	if has_player():
		var weapon := player.weapon
		var target := weapon.lock_target
		if is_instance_valid(target) and not player.camera.is_position_behind(target.global_position):
			_seen = true
			_spot = player.camera.unproject_position(target.global_position).round()
			_progress = weapon.lock_progress
			locked = _progress >= 1.0
			_sound(delta, locked)
		else:
			_searching = weapon.data.lock == WeaponData.Lock.NEEDED and player.aim > 0.9 and weapon.ammo > 0
	_locked = locked
	if not _seen:
		_beep = 0.0
	var now := [_seen, _searching, locked, _spot if _seen else Vector2.ZERO, snappedf(_progress, 0.01) if _seen else 0.0]
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _sound(delta: float, locked: bool) -> void:
	if locked:
		if not _locked:
			Sfx.play(&"lock_on")
		return
	_beep -= delta
	if _beep <= 0.0:
		Sfx.play(&"lock_seek")
		_beep = lerpf(SLOW_BEEP, FAST_BEEP, _progress)


func _draw() -> void:
	var centre := (size * 0.5).round()
	if _searching:
		HudStyle.text(self, centre + Vector2(0.0, 62.0), "No target", 14, Color(HudStyle.DIM, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	if not _seen:
		return
	var done := _progress >= 1.0
	var colour := HudStyle.RED if done else Color(HudStyle.WHITE, 0.55 + 0.45 * _progress)
	var half := roundf(lerpf(WIDE, TIGHT, _progress))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var tip := _spot + corner * half
		HudStyle.line(self, tip, tip - Vector2(corner.x * ARM, 0.0), colour, 1.6)
		HudStyle.line(self, tip, tip - Vector2(0.0, corner.y * ARM), colour, 1.6)
	if done:
		var reach := half * 0.72
		var points: Array[Vector2] = [Vector2(0.0, -reach), Vector2(reach, 0.0), Vector2(0.0, reach), Vector2(-reach, 0.0)]
		for i in 4:
			HudStyle.line(self, _spot + points[i], _spot + points[(i + 1) % 4], colour, 1.6)
		HudStyle.text(self, _spot + Vector2(0.0, half + 20.0), "LOCKED", 16, colour, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	else:
		HudStyle.text(self, _spot + Vector2(0.0, half + 20.0), "SEEKING", 13, colour, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
