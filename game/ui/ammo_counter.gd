extends HudWidget
## Bottom right: rounds in the magazine (large), spare rounds (small), the gun's name and how
## it fires. Guns that hold only a few always show each round; bigger ones once they run low.

const BIG := 58
const RESERVE_WIDTH := 66.0
const LOW_SHARE := 0.25
## Magazines this small show every place, spent ones faint.
const ALWAYS_SHOWN := 8
## The row of rounds is squeezed to fit this.
const ROUNDS_WIDTH := 190.0
const SLIDE_SECONDS := 0.22
const SLIDE_FROM := 60.0

var _drawn := []
## 0 as a new gun's name starts to slide in, 1 when it has arrived.
var _slide := 1.0


static func is_low(weapon: Weapon) -> bool:
	var size_of := weapon.data.magazine
	return weapon.ammo < size_of and weapon.ammo <= floori(size_of * LOW_SHARE)


func bind(new_player: Player) -> void:
	super(new_player)
	new_player.weapon_changed.connect(func(_weapon: Weapon) -> void: _slide = 0.0)


func _process(delta: float) -> void:
	var now := []
	if has_player():
		_slide = minf(_slide + delta / SLIDE_SECONDS, 1.0)
		var weapon := player.weapon
		now = [weapon.ammo, weapon.reserve, weapon.infinite_reserve, weapon.data.id, _slide]
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	if not has_player():
		return
	var weapon := player.weapon
	var corner := size - Vector2.ONE * HudStyle.MARGIN
	var low := is_low(weapon) or weapon.ammo == 0
	HudStyle.shade(self, size - Vector2(105.0, 62.0), Vector2(230.0, 120.0), 0.42)
	_draw_name(Vector2(corner.x, corner.y - 2.0))

	var base := corner.y - 32.0
	var split := corner.x - RESERVE_WIDTH
	HudStyle.text(self, Vector2(split - 12.0, base), str(weapon.ammo), BIG, HudStyle.RED if low else HudStyle.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(split - 6.0, base), Vector2(split + 5.0, base - 24.0), Color(HudStyle.INK, 0.6), 4.0, true)
	draw_line(Vector2(split - 6.0, base), Vector2(split + 5.0, base - 24.0), HudStyle.DIM, 2.0, true)
	if weapon.infinite_reserve:
		_draw_infinity(Vector2(split + 34.0, base - 9.0))
	else:
		var reserve_colour := HudStyle.RED if weapon.reserve == 0 else HudStyle.DIM
		HudStyle.text(self, Vector2(corner.x, base), str(weapon.reserve), 24, reserve_colour, HORIZONTAL_ALIGNMENT_RIGHT)
	if low or weapon.data.magazine <= ALWAYS_SHOWN:
		_draw_rounds(Vector2(split - 12.0, base - 52.0))


## The name and fire mode, sliding in from the right when the gun is switched.
func _draw_name(end: Vector2) -> void:
	var weapon := player.weapon
	var rest := 1.0 - ease(_slide, 0.35)
	var alpha := 1.0 - rest
	var at := end + Vector2(rest * SLIDE_FROM, 0.0)
	var mode := GunStats.mode_word(weapon.data)
	HudStyle.text(self, at, mode, 13, Color(HudStyle.DIM, alpha), HORIZONTAL_ALIGNMENT_RIGHT)
	var mode_wide := HudStyle.width(mode, 13)
	HudStyle.bar(self, Rect2(at.x - mode_wide - 11.0, at.y - 11.0, 2.0, 12.0), Color(HudStyle.ORANGE, alpha))
	HudStyle.text(self, Vector2(at.x - mode_wide - 18.0, at.y), weapon.data.display_name.to_upper(), 17,
		Color(HudStyle.WHITE, alpha), HORIZONTAL_ALIGNMENT_RIGHT)
	HudStyle.bar(self, Rect2(end.x - 190.0, end.y - 22.0, 190.0, 1.0), Color(HudStyle.WHITE, 0.45))


func _draw_infinity(centre: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 49:
		var t := TAU * i / 48.0
		var squash := 1.0 + sin(t) * sin(t)
		points.append(centre + Vector2(cos(t), sin(t) * cos(t)) * 15.0 / squash)
	draw_polyline(points, Color(HudStyle.INK, 0.65), 5.5, true)
	draw_polyline(points, HudStyle.DIM, 2.5, true)


## One small upright round for each left, right-aligned at the given point, shaped by what the
## gun fires. Small magazines also show the empty places.
func _draw_rounds(right: Vector2) -> void:
	var weapon := player.weapon
	var gun := weapon.data
	var few := gun.magazine <= ALWAYS_SHOWN
	var places := gun.magazine if few else weapon.ammo
	if places <= 0:
		return
	var big := gun.shot != WeaponData.Shot.BULLET
	var shell := gun.pellets > 1
	var wide := 9.0 if big or shell else 5.0
	var step := minf(wide + 4.0, ROUNDS_WIDTH / places)
	wide = minf(wide, step - 2.0)
	for i in places:
		var x := roundf(right.x - wide - i * step)
		_draw_round(Vector2(x, right.y), wide, big, shell, i < weapon.ammo)


## One round standing on the point given: a bullet, a shotgun shell or a rocket.
func _draw_round(foot: Vector2, wide: float, big: bool, shell: bool, loaded: bool) -> void:
	var tall := 17.0 if big else 10.0
	var body := Rect2(foot.x, foot.y - tall, wide, tall)
	if not loaded:
		HudStyle.bar(self, body, Color(HudStyle.WHITE, 0.16))
		return
	var tip_colour := HudStyle.ORANGE
	if shell:
		HudStyle.bar(self, Rect2(foot.x, foot.y - 14.0, wide, 10.0), Color("#b8382c"))
		HudStyle.bar(self, Rect2(foot.x, foot.y - 4.0, wide, 4.0), HudStyle.YELLOW)
		return
	HudStyle.bar(self, body, Color("#8a9095") if big else HudStyle.YELLOW)
	draw_colored_polygon(PackedVector2Array([Vector2(foot.x, body.position.y - 1.0),
		Vector2(foot.x + wide * 0.5, body.position.y - (7.0 if big else 6.0)), Vector2(foot.x + wide, body.position.y - 1.0)]), tip_colour)
