extends "res://ui/match/match_widget.gd"
## The three rewards, stacked above the ammunition: dim until earned with a mark for how near, lit with
## its key when ready. Also the line that says one is earned, and marks at the screen's edge for the other
## side's shells, fire and helicopter, as for grenades.

const ROW := 38.0
## Bottom of the column, this far above the bottom margin.
const ABOVE := 142.0
const TALL := 22.0
const SAY_SECONDS := 3.2
const RING := 168.0

var _keeper: Streaks
var _words := ""
var _picture: Texture2D
var _said := 99.0
var _drawn := []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_keeper = game.streaks
	_keeper.earned.connect(_on_earned)


func _on_earned(id: StringName) -> void:
	var slot := game.player.kit.streaks.find(id)
	_words = "%s ready  \u00b7  %s" % [StreakList.title(id), InputSetup.key_name(StreakCall.KEYS[maxi(slot, 0)])]
	_picture = StreakList.icon(id)
	_said = 0.0
	StreakSound.play(&"earned")


func _process(delta: float) -> void:
	_said = minf(_said + delta, 99.0)
	if _keeper.call_up.id != &"":
		_said = 99.0
	var now := _rows()
	if now != _drawn or _said < SAY_SECONDS or not _dangers().is_empty():
		_drawn = now
		queue_redraw()


## One entry per chosen reward: [id, ready, share of the kills for it, waiting for room, being called].
func _rows() -> Array:
	var player := game.player
	var out := []
	var has := _keeper.held(player)
	for id in player.kit.streaks:
		var share := clampf(float(_keeper.runs.get(player, 0)) / StreakList.cost(player, id), 0.0, 1.0)
		var queued := _keeper.waiting.any(func(entry: Array) -> bool: return entry[0] == id and entry[1] == player)
		out.append([id, has.has(id), share, queued, _keeper.call_up.id == id])
	return out


func _draw() -> void:
	if not is_instance_valid(game.player) or game.player.down:
		return
	_draw_dangers()
	var right := size.x - HudStyle.MARGIN
	var bottom := size.y - HudStyle.MARGIN - ABOVE
	var top := bottom - ROW * _drawn.size()
	for i in _drawn.size():
		var entry: Array = _drawn[i]
		var y := top + ROW * i + ROW * 0.5
		var lit: bool = entry[1]
		var colour := HudStyle.AMBER if lit else Color(HudStyle.WHITE, 0.34)
		if entry[4]:
			colour = HudStyle.WHITE
		HudStyle.shade(self, Vector2(right - 34.0, y), Vector2(60.0, 24.0), 0.28 if lit else 0.16)
		HudStyle.icon(self, StreakList.icon(entry[0]), Vector2(right - 22.0, y), TALL, colour)
		var left := right - 52.0
		if lit:
			var key := InputSetup.key_name(StreakCall.KEYS[i])
			HudStyle.key_cap(self, Vector2(left - HudStyle.key_width(key, 13), y + 5.0), key, 13)
		elif entry[3]:
			HudStyle.text(self, Vector2(left, y + 5.0), "WAITING", 11, HudStyle.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Type.caps())
		else:
			HudStyle.text(self, Vector2(left, y + 3.0), str(StreakList.cost(game.player, entry[0])), 13,
					Color(HudStyle.DIM, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
			HudStyle.bar(self, Rect2(left - 26.0, y + 8.0, 26.0 * entry[2], 2.0), Color(HudStyle.WHITE, 0.55))
	_draw_earned()


func _draw_earned() -> void:
	if _said >= SAY_SECONDS or _words == "":
		return
	var alpha := clampf(_said / 0.12, 0.0, 1.0) * clampf((SAY_SECONDS - _said) / 0.5, 0.0, 1.0)
	var at := Vector2(size.x * 0.5, size.y * 0.72 + (1.0 - ease(minf(_said / 0.2, 1.0), 0.4)) * 10.0)
	HudStyle.shade(self, at + Vector2(0.0, -14.0), Vector2(170.0, 46.0), 0.35 * alpha)
	HudStyle.icon(self, _picture, at + Vector2(0.0, -30.0), 30.0, Color(HudStyle.AMBER, alpha))
	HudStyle.text(self, at + Vector2(0.0, 6.0), _words.to_upper(), 20, Color(HudStyle.WHITE, alpha), HORIZONTAL_ALIGNMENT_CENTER, Type.sign())


## What of the other side's is coming: [where, which reward, how near 0 to 1].
func _dangers() -> Array:
	var out := []
	var player := game.player
	if not is_instance_valid(player) or player.down or game.replay.playing:
		return out
	for thing in _keeper.threats():
		var far := thing.at.origin.distance_to(player.global_position)
		var id: StringName = thing.get_meta(&"reward", &"")
		out.append([thing.at.origin, id, 1.0 - clampf((far - 8.0) / 40.0, 0.0, 1.0)])
	return out


func _draw_dangers() -> void:
	var player := game.player
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * 3.0)
	var turn := Basis(Vector3.UP, deg_to_rad(player.yaw)).inverse()
	for entry: Array in _dangers():
		var local: Vector3 = turn * ((entry[0] as Vector3) - player.global_position)
		var way := Vector2.UP.rotated(atan2(local.x, -local.z))
		var spot := size * 0.5 + way * RING
		var colour := HudStyle.WHITE.lerp(HudStyle.RED, 0.4 + 0.6 * float(entry[2]))
		HudStyle.icon(self, StreakList.icon(entry[1]), spot, 18.0, colour)
		var tip := spot + way * (19.0 + 2.0 * beat)
		var side := way.orthogonal() * 7.0
		draw_colored_polygon(PackedVector2Array([tip + way * 8.0, tip + side, tip + way * 2.5, tip - side]), colour)
