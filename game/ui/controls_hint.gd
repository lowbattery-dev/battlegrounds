extends HudWidget
## Key reminders: small, at the bottom, one or two at a time, only in the first moments of play.
## A hint leaves once you use its key (or after a while) and never comes back.
## The full list is in the pause menu.

## Name, key, words. Shown in this order.
const HINTS := [
	[&"move", "W A S D", "Move"],
	[&"aim", "Right mouse", "Aim"],
	[&"sprint", "Shift", "Sprint"],
	[&"reload", "R", "Reload"],
	[&"armoury", "B", "Change weapons"],
	[&"crouch", "C", "Crouch; running: slide"],
	[&"prone", "Z", "Lie down"],
	[&"grenade", "G", "Grenade"],
	[&"melee", "V", "Knife (or wheel click)"],
	[&"switch", "1  2  3", "Swap weapon"],
	[&"menu", "Esc", "Menu and all keys"],
]
const AT_ONCE := 2
const STAY := 7.0
## No new hint is brought in after this much play.
const WINDOW := 40.0
const FADE := 0.35
const GAP := 26.0
const PATH := "user://hints.cfg"

## Names of hints already used or seen, kept between runs.
static var _done := {}
static var _loaded := false

## Each entry: index into HINTS, seconds shown, opacity.
var _up: Array[Dictionary] = []
var _next := 0
var _age := 0.0
var _gun: StringName
var _drawn := []


static func is_done(id: StringName) -> bool:
	_load()
	return _done.has(id)


static func mark(id: StringName) -> void:
	_load()
	if _done.has(id):
		return
	_done[id] = true
	# Test runs must not change what the player has seen.
	if not Settings.read_only:
		var file := ConfigFile.new()
		for key: StringName in _done:
			file.set_value("seen", key, true)
		file.save(PATH)


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var file := ConfigFile.new()
	if not Settings.read_only and file.load(PATH) == OK and file.has_section("seen"):
		for key in file.get_section_keys("seen"):
			_done[StringName(key)] = true


func bind(new_player: Player) -> void:
	super(new_player)
	_gun = &""


## Has the player just done what a hint is about?
func _watch() -> void:
	if Vector2(player.velocity.x, player.velocity.z).length() > 1.0:
		mark(&"move")
	if player.aim > 0.6:
		mark(&"aim")
	if player.sprinting:
		mark(&"sprint")
	if player.weapon.state == Weapon.State.RELOADING:
		mark(&"reload")
	if player.level > 0.6:
		mark(&"prone" if player.level > 1.6 else &"crouch")
	if player.cook_time >= 0.0:
		mark(&"grenade")
	if player.melee_time >= 0.0:
		mark(&"melee")
	if _gun != &"" and player.weapon.data.id != _gun:
		mark(&"switch")
	_gun = player.weapon.data.id


func _process(delta: float) -> void:
	# Nothing counts while the loading cover or a menu holds the player.
	if not has_player() or player.frozen:
		return
	_watch()
	_age += delta
	for hint in _up:
		hint.time += delta
		if hint.time > STAY:
			mark(HINTS[hint.index][0])
		var going := is_done(HINTS[hint.index][0])
		hint.alpha = move_toward(hint.alpha, 0.0 if going else 1.0, delta / FADE)
	_up = _up.filter(func(hint: Dictionary) -> bool: return hint.alpha > 0.0 or not is_done(HINTS[hint.index][0]))
	while _up.size() < AT_ONCE and _next < HINTS.size() and _age < WINDOW and _age > 1.0:
		if not is_done(HINTS[_next][0]):
			_up.append({"index": _next, "time": 0.0, "alpha": 0.0})
		_next += 1
	# Out of the way of the sights.
	self_modulate.a = 1.0 - clampf(player.aim * 2.0, 0.0, 1.0)
	var now := []
	for hint in _up:
		now.append_array([hint.index, snappedf(hint.alpha, 0.05)])
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	if _up.is_empty():
		return
	var total := -GAP
	for hint in _up:
		total += _wide(hint.index) + GAP
	var x := roundf((size.x - total) * 0.5)
	var base := size.y - HudStyle.MARGIN - 4.0
	for hint in _up:
		var alpha: float = hint.alpha
		var row: Array = HINTS[hint.index]
		var key := HudStyle.key_cap(self, Vector2(x, base), row[1], 11, alpha)
		HudStyle.text(self, Vector2(x + key + 7.0, base), row[2], 14, Color(HudStyle.WHITE, alpha * 0.9))
		x += _wide(hint.index) + GAP


func _wide(index: int) -> float:
	return HudStyle.key_width(HINTS[index][1], 11) + 7.0 + HudStyle.width(HINTS[index][2], 14)
