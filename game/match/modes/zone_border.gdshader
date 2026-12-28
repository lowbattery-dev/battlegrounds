// A line of light on the ground with a faint drift of dust over it: seen from across the map, never a wall.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0);

float speck(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

float drift(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(speck(i), speck(i + vec2(1.0, 0.0)), f.x), mix(speck(i + vec2(0.0, 1.0)), speck(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	ALBEDO = tint.rgb * 1.1;
	if (UV2.x < 0.5) {
		// Light spilt on the ground, soft to both sides.
		float off = abs(UV.y - 0.5) * 2.0;
		ALPHA = 0.32 * (1.0 - off * off) * (0.75 + 0.25 * drift(vec2(UV.x * 2.0 - TIME * 0.6, 0.0)));
	} else {
		float up = clamp(UV.y, 0.0, 1.0);
		float cloud = drift(vec2(UV.x * 3.0 + TIME * 0.35, up * 4.0 - TIME * 0.7));
		// The line itself, 6 cm high, and the dust that stands over it.
		float core = 0.6 * (1.0 - smoothstep(0.11, 0.17, up));
		ALPHA = max(core, 0.3 * pow(1.0 - up, 1.8) * (0.5 + cloud));
	}
}
