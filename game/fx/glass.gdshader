shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
// A dirty pane: nearly clear in the middle, grimy towards the frame and streaked by rain, and, after
// the first bullet, a hole with cracks running out of it.

uniform vec2 size = vec2(1.0, 1.0);
// The hole, in metres from the middle; z is 1 once there is one.
uniform vec3 hole = vec3(0.0);
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

float grime(vec2 p) {
	return noise(p * 3.0) * 0.55 + noise(p * 11.0) * 0.3 + noise(p * 41.0) * 0.15;
}

// A thin line d metres off, never thinner than a pixel.
float line(float d, float wide) {
	float soft = max(fwidth(d), 0.0001);
	// A crack catches the light and is seen from much farther than it is wide.
	return (1.0 - smoothstep(wide, wide + soft, d)) * clamp(wide * 5.0 / soft, 0.6, 1.0);
}

void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * size;
	vec2 from_edge = size * 0.5 - abs(p);
	float edge = 1.0 - smoothstep(0.0, 0.16, min(from_edge.x, from_edge.y));
	float low = 1.0 - smoothstep(-0.5, -0.1, p.y / size.y);
	float dirt = grime(p + seed);
	float streak = noise(vec2(p.x * 34.0 + seed, p.y * 1.3)) * noise(vec2(p.x * 9.0, p.y * 0.6 + seed));
	float amount = clamp(edge * (0.4 + dirt) + low * dirt * 0.6 + smoothstep(0.55, 0.85, dirt) * 0.35 + streak * 0.45, 0.0, 1.0);
	vec3 colour = mix(vec3(0.045, 0.07, 0.065), vec3(0.3, 0.27, 0.21), amount);
	float alpha = mix(0.16, 0.62, amount);
	float rough = mix(0.04, 0.65, amount);
	if (hole.z > 0.5) {
		vec2 d = p - hole.xy;
		float r = length(d);
		float turn = atan(d.y, d.x) / TAU + 0.5;
		// Cracks running out, crooked and of different lengths.
		float spokes = 13.0;
		float bent = turn * spokes + (noise(vec2(r * 30.0, floor(turn * spokes) + seed)) - 0.5) * 0.35;
		float which = floor(bent);
		float length_ = 0.07 + 0.42 * pow(hash(vec2(which, seed)), 2.0);
		float off = abs(fract(bent) - 0.5 - (hash(vec2(which, seed + 3.0)) - 0.5) * 0.5) / spokes * TAU * r;
		float crack = line(off, 0.0022 * (1.0 - r / length_) + 0.0004) * step(r, length_);
		// Rings of short chords near the hole.
		for (int k = 0; k < 3; k++) {
			float ring = 0.022 + 0.033 * float(k * k + k) * 0.5 + hash(vec2(which, float(k) + seed)) * 0.016;
			crack = max(crack, line(abs(r - ring), 0.0011) * step(0.35, hash(vec2(which + 7.0, float(k) + seed))));
		}
		float frost = (1.0 - smoothstep(0.015, 0.075, r)) * (0.5 + noise(p * 320.0) * 0.6);
		crack = max(crack, clamp(frost, 0.0, 0.85));
		colour = mix(colour, vec3(0.75, 0.8, 0.8), crack);
		alpha = mix(alpha, 0.9, crack);
		rough = mix(rough, 0.3, crack);
		float open = 0.011 + (noise(vec2(turn * 24.0, seed)) - 0.5) * 0.006;
		if (r < open) {
			discard;
		}
		EMISSION = vec3(0.2, 0.23, 0.25) * crack;
	}
	ALBEDO = colour;
	ALPHA = alpha;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.8;
}
