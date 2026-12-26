extends HudWidget
## A short cross at the centre that confirms a hit, with its own sounds.
## Plain hit: white. Headshot: a little longer, warm. Kill: red-tinted and bigger.

enum Kind { BODY, HEAD, KILL }

const LIFE := [0.18, 0.22, 0.34]
const INNER := [5.5, 6.0, 7.0]
const LENGTH := [7.0, 9.5, 11.0]
const THICK := [1.6, 1.8, 2.3]
const COLOUR := [HudStyle.WHITE, Color(1.0, 0.84, 0.52), Color(1.0, 0.3, 0.22)]
## The mark lands slightly large and snaps in over this long.
const POP := 0.05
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
	var pop := 1.0 + 0.3 * clampf(1.0 - _age / POP, 0.0, 1.0)
	var alpha := 1.0 - smoothstep(0.5, 1.0, _age / life)
	var colour := Color(COLOUR[_kind] as Color, alpha)
	var centre := size * 0.5
	var inner: float = INNER[_kind] * pop
	var outer: float = inner + LENGTH[_kind] * pop
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var along := corner.normalized()
		HudStyle.line(self, centre + along * inner, centre + along * outer, colour, THICK[_kind])
