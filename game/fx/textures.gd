extends RefCounted
## Paints the small effect pictures when the game starts, so no image files are needed.
## Two atlases of 4 x 2 tiles: sprites (grey with coverage) and bullet marks (colour).

const TILE := 64

# Sprite tiles.
const PUFF_A := 0
const PUFF_B := 1
const SPRAY := 2
const GLOW := 3
const STAR := 4
const STREAK := 5
const FIRE := 6
const SPECKS := 7

# Mark tiles. Concrete, metal and wood have two looks each.
const HOLE_CONCRETE := 0
const HOLE_METAL := 2
const HOLE_WOOD := 4
const SCUFF_DIRT := 6
const SCORCH := 7


static func sprites() -> ImageTexture:
	var image := Image.create(TILE * 4, TILE * 2, false, Image.FORMAT_RGBA8)
	var noise := _noise(11, 0.055)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for tile: int in [PUFF_A, PUFF_B, GLOW, STAR, STREAK, FIRE]:
		for y in TILE:
			for x in TILE:
				image.set_pixel(tile % 4 * TILE + x, tile / 4 * TILE + y, _sprite_pixel(tile, _point(x, y), noise))
	# Clumps thrown in a fan, and a loose scatter of drops.
	_dots(image, SPRAY, rng, 90, Vector2(0.5, 0.85), 1.0, 4.0)
	_dots(image, SPECKS, rng, 26, Vector2(0.8, 0.8), 1.2, 3.4)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func marks() -> ImageTexture:
	var image := Image.create(TILE * 4, TILE * 2, false, Image.FORMAT_RGBA8)
	var noise := _noise(3, 0.06)
	var fine := _noise(29, 0.17)
	for tile in 8:
		for y in TILE:
			for x in TILE:
				image.set_pixel(tile % 4 * TILE + x, tile / 4 * TILE + y, _mark_pixel(tile, _point(x, y), noise, fine))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _noise(noise_seed: int, frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	noise.fractal_octaves = 3
	return noise


## Position inside a tile, from -1 to 1.
static func _point(x: int, y: int) -> Vector2:
	return Vector2(x + 0.5, y + 0.5) / TILE * 2.0 - Vector2.ONE


static func _sprite_pixel(tile: int, p: Vector2, noise: FastNoiseLite) -> Color:
	var r := p.length()
	var light := 1.0
	var cover := 0.0
	var at := p * 32.0 + Vector2(tile * 97.0, 0.0)
	var n := noise.get_noise_2dv(at)
	match tile:
		PUFF_A, PUFF_B:
			# A lumpy cloud: the edge is pushed in and out by noise.
			cover = smoothstep(1.0, 0.3, r + n * 0.6) * clampf(0.95 + noise.get_noise_2dv(at * 2.3) * 0.8, 0.0, 1.0)
			light = clampf(0.92 + noise.get_noise_2dv(at + Vector2(0, 9)) * 0.5 - p.y * 0.18, 0.55, 1.0)
		GLOW:
			cover = pow(maxf(1.0 - r, 0.0), 2.0)
		STAR:
			var angle := p.angle()
			var spikes := pow(absf(cos(angle * 3.0)), 14.0) + 0.6 * pow(absf(sin(angle * 2.0 + 0.7)), 20.0)
			cover = maxf(pow(maxf(1.0 - r * 2.0, 0.0), 1.2), spikes * pow(maxf(1.0 - r, 0.0), 1.5))
		STREAK:
			cover = pow(maxf(1.0 - absf(p.x), 0.0), 1.6) * pow(maxf(1.0 - absf(p.y), 0.0), 0.6)
		FIRE:
			cover = smoothstep(0.95, 0.45, r + n * 0.7)
			light = clampf(0.75 + noise.get_noise_2dv(at * 1.7) * 0.9, 0.3, 1.0)
	return Color(light, light, light, clampf(cover, 0.0, 1.0))


## Small lumps scattered inside an ellipse, for thrown earth and drops.
static func _dots(image: Image, tile: int, rng: RandomNumberGenerator, count: int, spread: Vector2,
		smallest: float, biggest: float) -> void:
	var corner := Vector2i(tile % 4, tile / 4) * TILE
	image.fill_rect(Rect2i(corner, Vector2i(TILE, TILE)), Color(1, 1, 1, 0))
	for i in count:
		var spot := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * spread
		var centre := (spot + Vector2.ONE) * 0.5 * TILE
		var radius := lerpf(biggest, smallest, sqrt(rng.randf()))
		var light := rng.randf_range(0.6, 1.0)
		for y in range(maxi(int(centre.y - radius), 0), mini(int(centre.y + radius) + 2, TILE)):
			for x in range(maxi(int(centre.x - radius), 0), mini(int(centre.x + radius) + 2, TILE)):
				var cover := clampf(radius - Vector2(x + 0.5, y + 0.5).distance_to(centre) + 0.5, 0.0, 1.0)
				if cover > image.get_pixel(corner.x + x, corner.y + y).a:
					image.set_pixel(corner.x + x, corner.y + y, Color(light, light, light, cover))


static func _mark_pixel(tile: int, p: Vector2, noise: FastNoiseLite, fine: FastNoiseLite) -> Color:
	var at := p * 32.0 + Vector2(tile * 131.0, tile * 17.0)
	var n := noise.get_noise_2dv(at)
	var f := fine.get_noise_2dv(at)
	var r := p.length()
	if tile < HOLE_METAL:
		return _concrete(p, r, n, f, noise, at)
	if tile < HOLE_WOOD:
		return _metal(p, r, n, f)
	if tile < SCUFF_DIRT:
		return _wood(p, n, f, fine, at)
	if tile == SCUFF_DIRT:
		var rough := r + n * 0.55 + f * 0.25
		var earth := Color(0.17, 0.13, 0.09).lerp(Color(0.34, 0.27, 0.18), clampf(f * 2.0, 0.0, 1.0))
		earth = earth.lerp(Color(0.07, 0.05, 0.035), smoothstep(0.45, 0.15, rough))
		earth.a = maxf(smoothstep(0.8, 0.4, rough), 0.8 * smoothstep(0.34, 0.48, f) * smoothstep(1.0, 0.6, r))
		return earth
	# Scorch: black centre, sooty rays.
	var rays := noise.get_noise_2dv(Vector2(p.angle() * 26.0, 400.0))
	var soot := Color(0.035, 0.03, 0.028).lerp(Color(0.16, 0.14, 0.12), clampf(f * 1.5 + r - 0.3, 0.0, 1.0))
	soot.a = smoothstep(0.98, 0.3, r - rays * 0.18 + n * 0.45) * clampf(0.88 + f * 0.6, 0.0, 1.0)
	return soot


static func _concrete(p: Vector2, r: float, n: float, f: float, noise: FastNoiseLite, at: Vector2) -> Color:
	# Dark ragged hole, pale broken-out crater round it, a few cracks and a faint dust halo.
	var hole := r + f * 0.16
	var chip := r + n * 0.45 + f * 0.12
	var light := clampf(0.5 - p.dot(Vector2(0.5, 0.8)) * 0.6, 0.0, 1.0)
	var crater := Color(0.42, 0.42, 0.41).lerp(Color(0.82, 0.81, 0.77), 1.0 - light + f * 0.5)
	var colour := Color(0.75, 0.74, 0.71, 0.45 * smoothstep(0.95, 0.45, r - n * 0.3))
	var crack := 1.0 - absf(noise.get_noise_2dv(Vector2(p.angle() * 34.0, 70.0 + at.x)))
	if crack > 0.93 and r < 0.75 + n * 0.5:
		colour = Color(0.2, 0.2, 0.2, 0.8)
	colour = colour.lerp(crater, smoothstep(0.55, 0.47, chip))
	return colour.lerp(Color(0.05, 0.05, 0.055, 1.0), smoothstep(0.25, 0.19, hole))


static func _metal(p: Vector2, r: float, n: float, f: float) -> Color:
	# Dark punched centre, a pushed-in ring of bare steel lit from above, soot and scratches outside.
	var colour := Color(0.06, 0.06, 0.065, 0.55 * smoothstep(0.85, 0.4, r + n * 0.25))
	var flare := 1.0 - absf(sin(p.angle() * 5.0 + n * 6.0))
	if r < 0.45 + flare * flare * 0.4 and f > 0.05:
		colour = Color(0.72, 0.75, 0.78, 0.8)
	var lit := clampf(0.55 + p.normalized().dot(Vector2(0.45, 0.9)) * 0.55, 0.0, 1.0)
	var bare := Color(0.34, 0.37, 0.4).lerp(Color(0.97, 0.97, 0.95), lit)
	colour = colour.lerp(bare, smoothstep(0.47, 0.4, r + f * 0.07))
	return colour.lerp(Color(0.035, 0.035, 0.04, 1.0), smoothstep(0.24, 0.18, r + f * 0.05))


static func _wood(p: Vector2, n: float, f: float, fine: FastNoiseLite, at: Vector2) -> Color:
	# The grain runs up and down: a narrow hole with long pale splinters torn above and below.
	var grain := fine.get_noise_2d(at.x * 2.6, at.y * 0.22)
	var torn := Vector2(p.x * 2.1, p.y / maxf(1.0 + grain * 1.3, 0.35)).length() + f * 0.14
	var fresh := Color(0.62, 0.45, 0.24).lerp(Color(0.93, 0.78, 0.5), clampf(0.5 + grain * 1.8, 0.0, 1.0))
	var colour := Color(0.24, 0.15, 0.08, 0.5 * smoothstep(0.95, 0.5, Vector2(p.x * 1.6, p.y).length() + n * 0.3))
	colour = colour.lerp(fresh, smoothstep(0.82, 0.72, torn))
	var hole := Vector2(p.x * 1.25, p.y * 0.85).length() + f * 0.12
	return colour.lerp(Color(0.075, 0.045, 0.025, 1.0), smoothstep(0.24, 0.17, hole))
