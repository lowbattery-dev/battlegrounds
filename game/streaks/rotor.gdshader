// A rotor at speed: the two blades as soft dark streaks, smeared the way they travel, in a barely there disc.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float turn = 0.0;
uniform float radius = 7.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float r = length(at);
	if (r > 1.0 || r < 0.08) {
		discard;
	}
	// How far round from the nearer blade, one way and the other.
	float a = mod(atan(at.y, at.x) - turn + 1.5708, 3.14159265) - 1.5708;
	// The blade's own width in metres, and its smear, which widens with the arc it covers.
	float solid = exp(-pow(a * r * radius / 0.3, 2.0));
	float trail = exp(-pow((a + 0.2) / 0.19, 2.0));
	float blade = max(solid, trail * 0.55) * smoothstep(0.08, 0.2, r);
	float tip = smoothstep(0.93, 0.96, r) * (1.0 - smoothstep(0.98, 1.0, r));
	float edge = 1.0 - smoothstep(0.975, 1.0, r);
	ALBEDO = mix(vec3(0.03, 0.033, 0.035), vec3(0.3, 0.23, 0.04), tip * step(0.2, blade));
	ALPHA = (0.022 + 0.34 * blade + 0.03 * tip) * edge;
}
