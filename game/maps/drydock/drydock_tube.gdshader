// The glass of the tube that is on its way out. drydock.gdshader flickers its light by the same figure.
shader_type spatial;
render_mode unshaded;

float flicker() {
	float tick = floor(TIME * 17.0);
	float chance = fract(sin(tick * 91.7) * 43758.5);
	float fit = step(0.78, fract(sin(floor(TIME * 0.7) * 12.9) * 4375.8));
	return 1.0 - fit * step(0.45, chance) * 0.85;
}

void fragment() {
	ALBEDO = vec3(1.0, 0.95, 0.85) * (0.25 + 1.5 * flicker());
}
