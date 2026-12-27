extends HudWidget
## The mark at the centre, drawn from the real bullet spread: four lines for most guns, a pair
## of brackets the size of the pellet cone for shotguns, a ladder of drop marks for things that
## arc, and a small dot while a grenade is in the hand.

enum Shape { LINES, BRACKETS, LADDER, DOT }

const LENGTH := 8.0
const THICK := 2.0
const KICK := 4.0
const ENEMY_REACH := 60.0
const ENEMY_CHECK := 0.1
const BULLET_MASK := 0b101
## Metres marked on the drop ladder.
const RUNGS: Array[float] = [20.0, 40.0, 60.0]
## Half of the arc each shotgun bracket covers, in radians, and the smallest they get.
const BRACKET_ARC := 0.75
const BRACKET_LEAST := 14.0

var _gap := 0.0
var _kick := 0.0
var _alpha := 0.0
var _enemy := false
var _shape := Shape.LINES
var _next_check := 0.0
var _drawn := []


func bind(new_player: Player) -> void:
	super(new_player)
	new_player.fired.connect(func(_shot: int, _end: Vector3) -> void: _kick = KICK)


## Distance on screen from the centre to the edge of the spread cone.
func spread_pixels() -> float:
	return _pixels(deg_to_rad(player.weapon.spread()))


## How far from the centre something that many radians off the line of sight appears.
func _pixels(angle: float) -> float:
	return tan(angle) / tan(deg_to_rad(player.camera.fov) * 0.5) * size.y * 0.5


static func shape_for(gun: WeaponData) -> Shape:
	if gun.pellets > 1:
		return Shape.BRACKETS
	if gun.shot == WeaponData.Shot.GRENADE or gun.shot == WeaponData.Shot.BOLT:
		return Shape.LADDER
	return Shape.LINES


func _process(delta: float) -> void:
	_alpha = 0.0
	if has_player():
		_shape = shape_for(player.weapon.data)
		var up := 0.0 if player.sprinting or player.mantling else clampf(player.gun_ready * 2.0 - 1.0, 0.0, 1.0)
		# The ladder stays while aiming: it is the only guide to the drop.
		var aiming := 1.0 if _shape == Shape.LADDER else 1.0 - clampf(player.aim * 2.0, 0.0, 1.0)
		_alpha = aiming * up
		if player.cook_time >= 0.0:
			_shape = Shape.DOT
			_alpha = 1.0
		elif player.knife_out():
			_shape = Shape.DOT
			_alpha = 0.7
		if player.melee_time >= 0.0 or player.diving or player.mantling:
			_alpha = 0.0
		_gap = lerpf(_gap, spread_pixels(), 1.0 - exp(-28.0 * delta))
		_kick = lerpf(_kick, 0.0, 1.0 - exp(-18.0 * delta))
	var now := [snappedf(_gap + _kick, 0.25), snappedf(_alpha, 0.02), _enemy, _shape]
	# The ladder's rungs move with the view's width.
	if _shape == Shape.LADDER and has_player():
		now.append(snappedf(player.camera.fov, 0.1))
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _physics_process(delta: float) -> void:
	_next_check -= delta
	if _next_check > 0.0:
		return
	_next_check = ENEMY_CHECK
	_enemy = has_player() and _enemy_under_it()


func _enemy_under_it() -> bool:
	var from := player.camera.global_transform
	var query := PhysicsRayQueryParameters3D.create(from.origin, from.origin - from.basis.z * ENEMY_REACH, BULLET_MASK)
	query.collide_with_areas = true
	query.exclude = player.weapon.ignore
	var found := player.get_world_3d().direct_space_state.intersect_ray(query)
	# Nobody is given away through smoke.
	return not found.is_empty() and found.collider is Hitbox and not _is_dead(found.collider) \
			and not GearCloud.blocks(from.origin, found.position)


func _is_dead(box: Hitbox) -> bool:
	return box.health != null and box.health.dead


func _draw() -> void:
	if _drawn.is_empty() or _drawn[1] <= 0.01:
		return
	var colour := Color(HudStyle.RED if _enemy else HudStyle.WHITE, _drawn[1] * 0.92)
	var centre := (size * 0.5).round()
	var gap := roundf(maxf(_drawn[0], 2.0))
	match _shape:
		Shape.LINES: _draw_lines(centre, gap, colour)
		Shape.BRACKETS: _draw_brackets(centre, maxf(gap, BRACKET_LEAST), colour)
		Shape.LADDER: _draw_ladder(centre, colour)
		Shape.DOT:
			draw_circle(centre, 3.0, Color(HudStyle.INK, 0.4), true, -1.0, true)
			draw_circle(centre, 1.8, colour, true, -1.0, true)


func _dot(centre: Vector2, colour: Color) -> void:
	HudStyle.bar(self, Rect2(centre - Vector2.ONE, Vector2(2.0, 2.0)), Color(colour, colour.a * 0.8))


func _draw_lines(centre: Vector2, gap: float, colour: Color) -> void:
	var half := THICK * 0.5
	HudStyle.bar(self, Rect2(centre.x - half, centre.y - gap - LENGTH, THICK, LENGTH), colour)
	HudStyle.bar(self, Rect2(centre.x - half, centre.y + gap, THICK, LENGTH), colour)
	HudStyle.bar(self, Rect2(centre.x - gap - LENGTH, centre.y - half, LENGTH, THICK), colour)
	HudStyle.bar(self, Rect2(centre.x + gap, centre.y - half, LENGTH, THICK), colour)


## Two round brackets where the outermost pellets can land.
func _draw_brackets(centre: Vector2, radius: float, colour: Color) -> void:
	for middle: float in [0.0, PI]:
		draw_arc(centre, radius, middle - BRACKET_ARC, middle + BRACKET_ARC, 24, Color(HudStyle.INK, 0.35 * colour.a), 3.0, true)
		draw_arc(centre, radius, middle - BRACKET_ARC, middle + BRACKET_ARC, 24, colour, 1.5, true)
	_dot(centre, colour)


## A small cross, and below it a rung for where the shot comes down at each distance.
func _draw_ladder(centre: Vector2, colour: Color) -> void:
	var gun := player.weapon.data
	_draw_lines(centre, 5.0, colour)
	var lowest := centre.y + 5.0 + LENGTH
	for i in RUNGS.size():
		var seconds := RUNGS[i] / gun.shot_speed
		var fall := 0.5 * Projectile.GRAVITY * gun.shot_drop * seconds * seconds
		var y := roundf(centre.y + _pixels(atan(fall / RUNGS[i])))
		# A rung too near the middle would sit inside the cross.
		if y < lowest + 3.0 or y > size.y - 40.0:
			continue
		var half := 11.0 - i * 2.0
		HudStyle.bar(self, Rect2(centre.x - half, y, half * 2.0, THICK), colour)
		HudStyle.text(self, Vector2(centre.x + half + 6.0, y + 5.0), str(int(RUNGS[i])), 11, colour, HORIZONTAL_ALIGNMENT_LEFT, Type.number())
