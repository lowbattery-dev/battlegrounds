class_name HudStyle
## The one look shared by every part of the screen display: colours, soft-shadowed lettering
## and margins. All sizes are in 1280x720 units; the window stretch scales them for other screens.

## Kept clear round the edge, about three parts in a hundred of the picture.
const MARGIN := 36.0

const WHITE := Color(0.96, 0.96, 0.94)
const DIM := Color(0.74, 0.76, 0.76)
const RED := Color(0.93, 0.27, 0.2)
const GAIN := Color(0.55, 0.82, 0.42)
## The one accent: a warm amber, used sparingly.
const AMBER := Color(0.95, 0.68, 0.24)
const GOLD := Color(1.0, 0.86, 0.45)
const INK := Color(0.02, 0.025, 0.03)

static var _pool: GradientTexture2D
static var _cap: StyleBoxFlat


## Lets go of the shared fonts and textures, so the engine can free them when the game closes.
static func release() -> void:
	_pool = null
	_cap = null
	Type.release()


static func width(value: String, size: int, font: Font = null) -> float:
	return (font if font else Type.label()).get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## White lettering over a soft shadow, so it reads on a bright sky without a box or a hard edge.
## at is on the baseline; align says which end of the text sits there.
static func text(on: CanvasItem, at: Vector2, value: String, size: int, colour: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, font: Font = null) -> void:
	var face := font if font else Type.label()
	var from := at
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		from.x -= width(value, size, face) * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
	var alpha := colour.a * colour.a
	var spread := clampi(roundi(size * 0.14), 2, 7)
	var under := from + Vector2(0.0, 1.0)
	on.draw_string_outline(face, under, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, spread * 2 + 2, Color(INK, 0.07 * alpha))
	on.draw_string_outline(face, under, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, spread, Color(INK, 0.17 * alpha))
	on.draw_string(face, from + Vector2(0.7, 1.3), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, 0.5 * alpha))
	on.draw_string(face, from, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


## A thin smooth line with a hairline of shadow round it.
static func line(on: CanvasItem, from: Vector2, to: Vector2, colour: Color, thick: float = 1.5) -> void:
	on.draw_line(from, to, Color(INK, 0.35 * colour.a), thick + 1.6, true)
	on.draw_line(from, to, colour, thick, true)


## A filled bar or tick with a hairline of shadow round it.
static func bar(on: CanvasItem, rect: Rect2, colour: Color) -> void:
	on.draw_rect(rect.grow(0.8), Color(INK, 0.32 * colour.a))
	on.draw_rect(rect, colour)


## A picture icon with a shadow under it. centre is its middle.
static func icon(on: CanvasItem, picture: Texture2D, centre: Vector2, tall: float, colour: Color) -> void:
	var size := Vector2(picture.get_width(), picture.get_height())
	size *= tall / size.y
	var rect := Rect2(centre - size * 0.5, size)
	on.draw_texture_rect(picture, Rect2(rect.position + Vector2(0.8, 1.4), rect.size), false, Color(0.0, 0.0, 0.0, 0.5 * colour.a))
	on.draw_texture_rect(picture, rect, false, colour)


## A soft dark pool, strongest at the centre, to sit behind a read-out.
static func shade(on: CanvasItem, centre: Vector2, radius: Vector2, strength: float) -> void:
	if _pool == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		fade.colors = PackedColorArray([Color(INK, 1.0), Color(INK, 0.55), Color(INK, 0.0)])
		_pool = GradientTexture2D.new()
		_pool.gradient = fade
		_pool.fill = GradientTexture2D.FILL_RADIAL
		_pool.fill_from = Vector2(0.5, 0.5)
		_pool.fill_to = Vector2(1.0, 0.5)
		_pool.width = 128
		_pool.height = 128
	on.draw_texture_rect(_pool, Rect2(centre - radius, radius * 2.0), false, Color(1.0, 1.0, 1.0, strength))


static func key_width(key: String, size: int) -> float:
	return maxf(width(key, size, Type.caps()) + 11.0, size + 8.0)


## A small rounded keyboard key with its name, standing on the text line at. Returns its width.
static func key_cap(on: CanvasItem, at: Vector2, key: String, size: int, alpha: float = 1.0) -> float:
	var wide := key_width(key, size)
	if _cap == null:
		_cap = StyleBoxFlat.new()
		_cap.set_corner_radius_all(3)
		_cap.set_border_width_all(1)
		_cap.anti_aliasing = true
	_cap.bg_color = Color(INK, 0.42 * alpha)
	_cap.border_color = Color(WHITE, 0.45 * alpha)
	on.draw_style_box(_cap, Rect2(at.x, at.y - size - 2.0, wide, size + 7.0))
	on.draw_string(Type.caps(), Vector2(at.x + (wide - width(key, size, Type.caps())) * 0.5, at.y), key,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(WHITE, alpha))
	return wide
