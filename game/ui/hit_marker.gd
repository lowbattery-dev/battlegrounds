extends HudWidget
## The cross at the centre that confirms a hit, with its own sounds. It lands large and snaps in. A plain
## hit is small and white, a head shot longer, thicker and warm, a kill big and red and it bursts outwards.

enum Kind { BODY, HEAD, KILL }

const LIFE := [0.2, 0.26, 0.52]
const INNER := [6.5, 7.0, 8.5]
const LENGTH := [8.0, 11.0, 13.5]
## Width of a stroke at its inner and outer end.
const THIN := [1.4, 2.2, 2.6]
const WIDE := [2.8, 4.4, 4.8]
## How much too large it lands.
const POP := [1.45, 1.6, 1.75]
const COLOUR := [HudStyle.WHITE, Color(1.0, 0.8, 0.42), Color(1.0, 0.22, 0.16)]
const SNAP := 0.06
## A plain hit this soon after a kill must not paint over the red marker.
const KILL_HOLD := 0.16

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
	var snap := clampf(1.0 - _age / SNAP, 0.0, 1.0)
	var pop := lerpf(1.0, POP[_kind], snap * snap)
	if _kind == Kind.KILL:
		pop += 0.22 * ease(_age / life, 0.4)
	var alpha := 1.0 - smoothstep(0.55, 1.0, _age / life)
	var colour := Color(COLOUR[_kind] as Color, alpha)
	var centre := size * 0.5
	var inner: float = INNER[_kind] * pop
	var outer: float = inner + LENGTH[_kind] * pop
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var along := corner.normalized()
		var from := centre + along * inner
		var to := centre + along * outer
		_stroke(from - along, to + along, THIN[_kind] + 1.8, WIDE[_kind] + 1.8, Color(HudStyle.INK, 0.5 * alpha))
		_stroke(from, to, THIN[_kind], WIDE[_kind], colour)


## A stroke that widens outwards, with smoothed edges.
func _stroke(from: Vector2, to: Vector2, thin: float, wide: float, colour: Color) -> void:
	var across := (to - from).orthogonal().normalized() * 0.5
	var points := PackedVector2Array([from + across * thin, to + across * wide, to - across * wide, from - across * thin])
	draw_colored_polygon(points, colour)
	points.append(points[0])
	draw_polyline(points, Color(colour, colour.a * 0.6), 0.8, true)
