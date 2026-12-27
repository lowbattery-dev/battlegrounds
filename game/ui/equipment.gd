extends HudWidget
## Under the ammo: what you carry to throw and to place, each with its picture, how many are left and its
## key, and beside them the three weapons by name, with a ring that fills while a frag is cooking. A small figure shows when you crouch
## or lie down.

const STANCES: Array[Texture2D] = [preload("res://ui/icons/stance_stand.svg"),
	preload("res://ui/icons/stance_crouch.svg"), preload("res://ui/icons/stance_prone.svg")]
const TALL := 21.0
## Room for one kind of thing: picture, count and key.
const SLOT := 46.0
const RING := 14.0
## The ring turns red for this last part of the fuse.
const DANGER := 0.65
## The figure stays this long after standing back up, then leaves.
const STANCE_SECONDS := 1.4
## Left of the ammo block.
const STANCE_IN := 196.0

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
		if player.cook_time >= 0.0 and player.gear.held == &"frag":
			cooked = snappedf(clampf(player.cook_time / Player.FRAG.shot_fuse, 0.0, 1.0), 0.01)
		now = [_stance, snappedf(figure, 0.05), _carried(), player.infinite_grenades, _hands(), player.slot]
	if now != _drawn:
		_drawn = now
		queue_redraw()
	if cooked != _cooked:
		_cooked = cooked
		_ring.queue_redraw()


## The three weapons by name, in the order of their keys.
func _hands() -> PackedStringArray:
	var names := PackedStringArray()
	for i in 2:
		var data := player.weapons[i].data
		names.append(data.display_name if data else "")
	names.append("Knife")
	return names


## "1 M4A1   2 M1911   3 Knife" to the left of the pictures, the one in the hand lit.
func _draw_hands(right: float, y: float) -> void:
	var names: PackedStringArray = _drawn[4]
	var x := right
	for i in range(names.size() - 1, -1, -1):
		var held: bool = _drawn[5] == i
		var words := "%d  %s" % [i + 1, names[i].to_upper()]
		x -= HudStyle.width(words, 13, Type.caps())
		HudStyle.text(self, Vector2(x, y), words, 13, HudStyle.AMBER if held else Color(HudStyle.DIM, 0.8),
				HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
		x -= 18.0


## One entry for each kind carried, right to left: [name, how many, key].
func _carried() -> Array:
	var kit := player.kit
	var out := []
	# What is in the hand has left the pouch but still shows.
	var in_hand := player.gear.held if player.cook_time >= 0.0 else &""
	if kit.lethal != &"":
		out.append([kit.lethal, player.grenades, InputSetup.key_name(&"grenade")])
	if kit.tactical != &"":
		out.append([kit.tactical, player.gear.tacticals, InputSetup.key_name(&"tactical")])
	if kit.gadget != &"":
		out.append([kit.gadget, player.gear.gadgets, InputSetup.key_name(&"gadget")])
	for entry: Array in out:
		if entry[0] == in_hand:
			entry[1] = maxi(entry[1], 1)
	return out


## Middle of the first picture, counted in from the bottom right.
func _first_spot() -> Vector2:
	return size - Vector2.ONE * HudStyle.MARGIN - Vector2(26.0, 10.0)


func _draw_ring() -> void:
	if _cooked < 0.0:
		return
	var at := _first_spot() + Vector2(0.0, 1.0)
	var colour := HudStyle.RED if _cooked > DANGER else HudStyle.AMBER
	_ring.draw_arc(at, RING, 0.0, TAU, 40, Color(HudStyle.INK, 0.35), 3.6, true)
	_ring.draw_arc(at, RING, -PI * 0.5, -PI * 0.5 + TAU * _cooked, 40, colour, 2.0, true)


func _draw() -> void:
	if _drawn.is_empty():
		return
	var at := _first_spot()
	var endless: bool = _drawn[3]
	for entry: Array in _drawn[2]:
		var alpha := 1.0 if endless or entry[1] > 0 else 0.28
		HudStyle.icon(self, Gear.icon(entry[0]), at, TALL, Color(HudStyle.WHITE, alpha))
		HudStyle.text(self, Vector2(at.x + 13.0, at.y + 9.0), "\u221e" if endless else str(entry[1]), 14,
				Color(HudStyle.WHITE, alpha), HORIZONTAL_ALIGNMENT_LEFT, Type.number())
		HudStyle.text(self, Vector2(at.x, at.y + 25.0), entry[2], 10, Color(HudStyle.DIM, alpha * 0.85),
				HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
		at.x -= SLOT
	_draw_hands(at.x + 14.0, at.y + 7.0)
	var figure: float = _drawn[1]
	if figure > 0.0:
		var spot := Vector2(size.x - HudStyle.MARGIN - STANCE_IN, size.y - HudStyle.MARGIN - 30.0)
		HudStyle.icon(self, STANCES[_drawn[0]], spot, 30.0, Color(HudStyle.WHITE, figure * 0.9))
