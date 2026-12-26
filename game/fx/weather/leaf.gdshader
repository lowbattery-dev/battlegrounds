// Dry leaves and scraps lying about or blowing by: a pointed shape cut from a flat card,
// with a darker middle rib.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;

varying vec3 tint;

void vertex() {
	tint = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float edge = (1.0 - c.y * c.y) * 0.62 + sin(c.y * 14.0) * 0.05;
	ALPHA = step(abs(c.x), edge);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = tint * (1.0 - 0.35 * step(abs(c.x), 0.07)) * (0.85 + 0.3 * UV.x);
	// Lit as the ground is, whichever way it has tumbled, or it flashes black.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	BACKLIGHT = tint * 0.5;
}
