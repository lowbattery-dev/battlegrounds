extends HudWidget
## Under the ammo: a little grenade for each one carried and the knife, with a ring that fills
## while a grenade is cooking. A small figure shows when you crouch or lie down.

const FRAG := preload("res://ui/icons/frag.svg")
const KNIFE := preload("res://ui/icons/knife.svg")
const STANCES: Array[Texture2D] = [preload("res://ui/icons/stance_stand.svg"),
	preload("res://ui/icons/stance_crouch.svg"), preload("res://ui/icons/stance_prone.svg")]
const TALL := 21.0
const STEP := 16.0
const RING := 14.0
## The ring turns red for this last part of the fuse.
const DANGER := 0.65
## The figure stays this long after standing back up, then leaves.
const STANCE_SECONDS := 1.4
## Left of the ammo block.
const STANCE_IN := 176.0

## The ring has its own layer, so the rest is not redrawn while it fills.
var _ring := Control.new()
var _drawn := []
var _cooked := -1.0
var _stance := 0
var _stood := 99.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring.draw.connect(_draw_ring)
	add_child(_ring)


func _process(delta: float) -> void:
	var now := []
	var cooked := -1.0
	if has_player():
		var stance := 0 if player.level < 0.5 else (1 if player.level < 1.5 else 2)
		if stance != _stance:
			_stance = stance
			_stood = 0.0
		_stood = minf(_stood + delta, 99.0)
		var figure := 1.0 if _stance > 0 else clampf((STANCE_SECONDS - _stood) / 0.3, 0.0, 1.0)
		if player.cook_time >= 0.0:
			cooked = snappedf(clampf(player.cook_time / Player.FRAG.shot_fuse, 0.0, 1.0), 0.01)
		now = [_stance, snappedf(figure, 0.05), player.grenades, player.infinite_grenades, cooked >= 0.0]
	if now != _drawn:
		_drawn = now
		queue_redraw()
	if cooked != _cooked:
		_cooked = cooked
		_ring.queue_redraw()


## Middle of the first grenade, counted in from the bottom right.
func _grenade_spot() -> Vector2:
	return size - Vector2.ONE * HudStyle.MARGIN - Vector2(7.0, 8.0)


func _draw_ring() -> void:
	if _cooked < 0.0:
		return
	var at := _grenade_spot() + Vector2(0.0, 1.0)
	var colour := HudStyle.RED if _cooked > DANGER else HudStyle.AMBER
	_ring.draw_arc(at, RING, 0.0, TAU, 40, Color(HudStyle.INK, 0.35), 3.6, true)
	_ring.draw_arc(at, RING, -PI * 0.5, -PI * 0.5 + TAU * _cooked, 40, colour, 2.0, true)


func _draw() -> void:
	if _drawn.is_empty():
		return
	var at := _grenade_spot()
	var left: int = _drawn[2]
	var endless: bool = _drawn[3]
	var cooking: bool = _drawn[4]
	var next := at.x
	if endless:
		HudStyle.icon(self, FRAG, at, TALL, HudStyle.WHITE)
		HudStyle.text(self, Vector2(at.x - 14.0, at.y + 7.0), "\u221e", 18, HudStyle.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
		next -= 40.0
	else:
		# The one being cooked has left the pouch but still shows, under its ring.
		var shown := mini(left + (1 if cooking else 0), 4)
		if shown == 0:
			HudStyle.icon(self, FRAG, at, TALL, Color(HudStyle.WHITE, 0.25))
		for i in shown:
			HudStyle.icon(self, FRAG, at - Vector2(i * STEP, 0.0), TALL, HudStyle.WHITE)
		next -= STEP * maxi(shown, 1)
	HudStyle.icon(self, KNIFE, Vector2(next - 18.0, at.y + 1.0), 18.0, Color(HudStyle.WHITE, 0.6))
	var figure: float = _drawn[1]
	if figure > 0.0:
		var spot := Vector2(size.x - HudStyle.MARGIN - STANCE_IN, size.y - HudStyle.MARGIN - 30.0)
		HudStyle.icon(self, STANCES[_drawn[0]], spot, 30.0, Color(HudStyle.WHITE, figure * 0.9))
