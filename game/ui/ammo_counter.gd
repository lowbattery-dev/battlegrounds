extends HudWidget
## Bottom right: rounds in the magazine (large) and spare rounds (small). The gun's name and how
## it fires show for a moment after you switch. Guns that hold only a few show each round;
## bigger ones once they run low.

const BIG := 56
const SMALL := 23
## Room kept for the spare rounds at the right.
const RESERVE_WIDTH := 46.0
## The number's baseline, above the bottom margin; the grenades sit under it.
const LIFT := 26.0
const LOW_SHARE := 0.25
## Magazines this small show every place, spent ones faint.
const ALWAYS_SHOWN := 8
## The row of rounds is squeezed to fit this.
const ROUNDS_WIDTH := 150.0
const NAME_SECONDS := 2.5
const NAME_FADE := 0.35
const SLIDE_SECONDS := 0.18
const SLIDE_FROM := 18.0

var _drawn := []
var _id: StringName
## Seconds since this gun came into the hands.
var _held := 99.0


static func is_low(weapon: Weapon) -> bool:
	var size_of := weapon.data.magazine
	return weapon.ammo < size_of and weapon.ammo <= floori(size_of * LOW_SHARE)


func bind(new_player: Player) -> void:
	super(new_player)
	_id = &""


func _process(delta: float) -> void:
	var now := []
	if has_player():
		var weapon := player.weapon
		if weapon.data.id != _id:
			_id = weapon.data.id
			_held = 0.0
		# The clock waits while the loading cover or a menu holds the player.
		if not player.frozen:
			_held = minf(_held + delta, 99.0)
		now = [weapon.ammo, weapon.reserve, weapon.infinite_reserve, _id, _name_alpha(),
			minf(_held / SLIDE_SECONDS, 1.0)]
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _name_alpha() -> float:
	return snappedf(clampf((NAME_SECONDS + NAME_FADE - _held) / NAME_FADE, 0.0, 1.0), 0.02)


func _draw() -> void:
	if not has_player():
		return
	var weapon := player.weapon
	var corner := size - Vector2.ONE * HudStyle.MARGIN
	var base := corner.y - LIFT
	var split := corner.x - RESERVE_WIDTH
	var low := is_low(weapon) or weapon.ammo == 0
	HudStyle.shade(self, Vector2(corner.x - 50.0, base - 12.0), Vector2(170.0, 80.0), 0.3)
	if player.knife_out():
		HudStyle.text(self, Vector2(corner.x, base), "KNIFE", 32, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, Type.sign())
		return

	var colour := HudStyle.WHITE
	if weapon.ammo == 0:
		colour = HudStyle.RED
	elif low:
		colour = HudStyle.AMBER
	HudStyle.text(self, Vector2(split - 9.0, base), str(weapon.ammo), BIG, colour, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
	HudStyle.line(self, Vector2(split - 1.0, base - 1.0), Vector2(split + 6.0, base - 17.0), Color(HudStyle.WHITE, 0.45), 1.2)
	if weapon.infinite_reserve:
		HudStyle.text(self, Vector2(corner.x, base + 1.0), "\u221e", SMALL + 7, HudStyle.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
	else:
		var reserve_colour := HudStyle.RED if weapon.reserve == 0 else HudStyle.DIM
		HudStyle.text(self, Vector2(corner.x, base), str(weapon.reserve), SMALL, reserve_colour, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())

	var rounds := low or weapon.data.magazine <= ALWAYS_SHOWN
	if rounds:
		_draw_rounds(Vector2(split - 9.0, base - 45.0))
	_draw_name(Vector2(corner.x, base - (68.0 if rounds else 52.0)))


## The name and fire mode: in from the right when the gun is switched, then gone.
func _draw_name(end: Vector2) -> void:
	var alpha := _name_alpha()
	if alpha <= 0.0:
		return
	var rest := 1.0 - ease(minf(_held / SLIDE_SECONDS, 1.0), 0.35)
	alpha *= 1.0 - rest
	var at := end + Vector2(rest * SLIDE_FROM, 0.0)
	var mode := GunStats.mode_word(player.weapon.data)
	HudStyle.text(self, at, mode, 12, Color(HudStyle.AMBER, alpha), HORIZONTAL_ALIGNMENT_RIGHT, Type.caps())
	HudStyle.text(self, at - Vector2(HudStyle.width(mode, 12, Type.caps()) + 10.0, 0.0),
		player.weapon.data.display_name.to_upper(), 21, Color(HudStyle.WHITE, alpha), HORIZONTAL_ALIGNMENT_RIGHT, Type.sign())


## One thin upright sliver for each round, right-aligned at the given point. Small magazines
## also show the empty places.
func _draw_rounds(right: Vector2) -> void:
	var weapon := player.weapon
	var gun := weapon.data
	var places := gun.magazine if gun.magazine <= ALWAYS_SHOWN else weapon.ammo
	if places <= 0:
		return
	var big := gun.shot != WeaponData.Shot.BULLET or gun.pellets > 1
	var wide := 5.0 if big else 2.5
	var step := minf(wide + 3.5, ROUNDS_WIDTH / places)
	wide = minf(wide, maxf(step - 1.5, 1.0))
	var tall := 12.0 if big else 9.0
	for i in places:
		var rect := Rect2(right.x - wide - i * step, right.y - tall, wide, tall)
		HudStyle.bar(self, rect, HudStyle.WHITE if i < weapon.ammo else Color(HudStyle.WHITE, 0.2))
