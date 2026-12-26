// Laid over every body while someone looks through a heat sight. It paints a colour nothing in the
// world has, which the sight's own shader reads as warmth: hottest where the surface faces the eye.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;

void fragment() {
	float core = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.0, 1.0) * mix(0.55, 1.0, core * core);
}
