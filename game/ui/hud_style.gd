class_name HudStyle
## The one look shared by every part of the screen display: colours, type and margins.
## All sizes are in 1280x720 units; the window stretch scales them for other screens.

const MARGIN := 24.0

const WHITE := Color(0.95, 0.96, 0.94)
const DIM := Color(0.72, 0.76, 0.77)
const RED := Color("#ff4b3a")
const ENEMY := Color("#f08a2c")
const YELLOW := Color("#ffd23c")
const ORANGE := Color("#d9782d")
const INK := Color(0.03, 0.04, 0.05)
const PANEL := Color(0.075, 0.09, 0.105, 0.88)

static var _font: FontVariation
static var _pool: GradientTexture2D


## Lets go of the shared font and texture, so the engine can free them when the game closes.
static func release() -> void:
	_font = null
	_pool = null


## Godot's built-in face, made heavier and narrower so it reads as stencilled signage.
static func font() -> Font:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = ThemeDB.fallback_font
		_font.variation_embolden = 0.55
		_font.variation_transform = Transform2D(Vector2(0.92, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
		_font.spacing_glyph = 1
	return _font


static func width(value: String, size: int) -> float:
	return font().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Text with a dark edge and shadow so it reads over a bright sky.
## at is on the baseline; align says which end of the text sits there.
static func text(on: CanvasItem, at: Vector2, value: String, size: int, colour: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var from := at
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		from.x -= width(value, size) * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
	var alpha := colour.a * colour.a
	var edge := clampi(roundi(size * 0.16), 3, 7)
	on.draw_string_outline(font(), from + Vector2(0.0, 1.5), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge + 2, Color(INK, 0.22 * alpha))
	on.draw_string_outline(font(), from, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge, Color(INK, 0.6 * alpha))
	on.draw_string(font(), from, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


## A filled bar or tick with a dark edge around it.
static func bar(on: CanvasItem, rect: Rect2, colour: Color) -> void:
	on.draw_rect(rect.grow(1.0), Color(INK, 0.6 * colour.a))
	on.draw_rect(rect, colour)


## A soft dark pool, strongest at the centre, to sit behind a corner read-out.
static func shade(on: CanvasItem, centre: Vector2, radius: Vector2, strength: float) -> void:
	if _pool == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		fade.colors = PackedColorArray([Color(INK, 1.0), Color(INK, 0.6), Color(INK, 0.0)])
		_pool = GradientTexture2D.new()
		_pool.gradient = fade
		_pool.fill = GradientTexture2D.FILL_RADIAL
		_pool.fill_from = Vector2(0.5, 0.5)
		_pool.fill_to = Vector2(1.0, 0.5)
		_pool.width = 128
		_pool.height = 128
	on.draw_texture_rect(_pool, Rect2(centre - radius, radius * 2.0), false, Color(1.0, 1.0, 1.0, strength))


static func key_width(key: String, size: int) -> float:
	return maxf(width(key, size) + 10.0, size + 8.0)


## A small keyboard key with its letter. Returns the width it took.
static func key_cap(on: CanvasItem, at: Vector2, key: String, size: int, alpha: float = 1.0) -> float:
	var wide := key_width(key, size)
	var rect := Rect2(at.x, at.y - size - 2.0, wide, size + 8.0)
	on.draw_rect(rect, Color(INK, 0.62 * alpha))
	on.draw_rect(rect, Color(WHITE, 0.55 * alpha), false, 1.0)
	text(on, Vector2(at.x + wide * 0.5, at.y), key, size, Color(WHITE, alpha), HORIZONTAL_ALIGNMENT_CENTER)
	return wide
