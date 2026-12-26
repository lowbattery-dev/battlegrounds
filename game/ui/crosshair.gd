extends HudWidget
## Four thin lines whose gap is the real bullet spread, drawn around the centre of the screen.

const LENGTH := 8.0
const THICK := 2.0
const KICK := 4.0
const ENEMY_REACH := 60.0
const ENEMY_CHECK := 0.1
const BULLET_MASK := 0b101

var _gap := 0.0
var _kick := 0.0
var _alpha := 0.0
var _enemy := false
var _next_check := 0.0
var _drawn := Vector3(-1.0, -1.0, -1.0)


func bind(new_player: Player) -> void:
	super(new_player)
	new_player.weapon.fired.connect(func(_shot: int, _end: Vector3) -> void: _kick = KICK)


## Distance on screen from the centre to the edge of the spread cone.
func spread_pixels() -> float:
	var half_view := tan(deg_to_rad(player.camera.fov) * 0.5)
	return tan(deg_to_rad(player.weapon.spread())) / half_view * size.y * 0.5


func _process(delta: float) -> void:
	_alpha = 0.0
	if has_player():
		var aiming := 1.0 - clampf(player.aim * 2.0, 0.0, 1.0)
		var up := 0.0 if player.sprinting or player.mantling else clampf(player.gun_ready * 2.0 - 1.0, 0.0, 1.0)
		_alpha = aiming * up
		_gap = lerpf(_gap, spread_pixels(), 1.0 - exp(-28.0 * delta))
		_kick = lerpf(_kick, 0.0, 1.0 - exp(-18.0 * delta))
	var now := Vector3(snappedf(_gap + _kick, 0.25), snappedf(_alpha, 0.02), float(_enemy))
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
	return not found.is_empty() and found.collider is Hitbox and not _is_dead(found.collider)


func _is_dead(box: Hitbox) -> bool:
	return box.health != null and box.health.dead


func _draw() -> void:
	if _drawn.y <= 0.01:
		return
	var colour := Color(HudStyle.ENEMY.lerp(HudStyle.RED, 0.35) if _enemy else HudStyle.WHITE, _drawn.y * 0.95)
	var centre := (size * 0.5).round()
	var gap := roundf(maxf(_drawn.x, 2.0))
	var half := THICK * 0.5
	HudStyle.bar(self, Rect2(centre.x - half, centre.y - gap - LENGTH, THICK, LENGTH), colour)
	HudStyle.bar(self, Rect2(centre.x - half, centre.y + gap, THICK, LENGTH), colour)
	HudStyle.bar(self, Rect2(centre.x - gap - LENGTH, centre.y - half, LENGTH, THICK), colour)
	HudStyle.bar(self, Rect2(centre.x + gap, centre.y - half, LENGTH, THICK), colour)
	HudStyle.bar(self, Rect2(centre - Vector2.ONE, Vector2(2.0, 2.0)), Color(colour, colour.a * 0.8))
