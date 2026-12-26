extends HudWidget
## Diagonal ticks at the centre that confirm a hit, with their own sounds.
## Plain hit: white. Headshot: longer, yellow, with a diamond. Kill: big and red.

enum Kind { BODY, HEAD, KILL }

const LIFE := [0.2, 0.24, 0.35]
const INNER := [7.0, 8.0, 10.0]
const LENGTH := [8.0, 12.0, 15.0]
const THICK := [2.6, 3.0, 4.2]
const COLOUR := [HudStyle.WHITE, HudStyle.YELLOW, HudStyle.RED]
const POP := 0.06
## A plain hit this soon after a kill must not paint over the red marker.
const KILL_HOLD := 0.12

var _kind := Kind.BODY
var _age := 99.0


func _ready() -> void:
	Events.player_hit.connect(_on_hit)


func _on_hit(result: int, hit: HitInfo) -> void:
	var kind := Kind.BODY
	var sound := &"hit"
	if result == Health.Result.KILL:
		kind = Kind.KILL
		sound = &"kill"
	elif hit.zone == &"head":
		kind = Kind.HEAD
		sound = &"hit_head"
	Sfx.play(sound)
	if _kind == Kind.KILL and kind != Kind.KILL and _age < KILL_HOLD:
		return
	_kind = kind
	_age = 0.0
	queue_redraw()


func rehearse(step: int) -> void:
	_kind = step % Kind.size() as Kind
	_age = 0.0
	queue_redraw()


func end_rehearsal() -> void:
	_age = 99.0
	queue_redraw()


func _process(delta: float) -> void:
	if _age > LIFE[_kind]:
		return
	_age += delta
	queue_redraw()


func _draw() -> void:
	var life: float = LIFE[_kind]
	if _age > life:
		return
	var pop := 1.0 + 0.45 * clampf(1.0 - _age / POP, 0.0, 1.0)
	var alpha := 1.0 - smoothstep(0.55, 1.0, _age / life)
	var colour := Color(COLOUR[_kind] as Color, alpha)
	var centre := (size * 0.5).round()
	var inner: float = INNER[_kind] * pop
	var outer: float = inner + LENGTH[_kind] * pop
	var half: float = THICK[_kind] * 0.5
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var along := corner.normalized()
		var side := along.orthogonal() * half
		# Pointed toward the centre, broad at the far end.
		var shape := PackedVector2Array([centre + along * inner, centre + along * (inner + 3.0) + side,
			centre + along * outer + side, centre + along * outer - side, centre + along * (inner + 3.0) - side])
		_outlined(shape, colour)
	if _kind == Kind.HEAD:
		var r := 5.0 * pop
		var diamond := PackedVector2Array([centre + Vector2(0, -r), centre + Vector2(r, 0),
			centre + Vector2(0, r), centre + Vector2(-r, 0), centre + Vector2(0, -r)])
		draw_polyline(diamond, Color(HudStyle.INK, 0.55 * alpha), 3.5, true)
		draw_polyline(diamond, colour, 1.5, true)


func _outlined(shape: PackedVector2Array, colour: Color) -> void:
	var loop := shape.duplicate()
	loop.append(shape[0])
	draw_polyline(loop, Color(HudStyle.INK, 0.6 * colour.a), 2.5, true)
	draw_colored_polygon(shape, colour)
