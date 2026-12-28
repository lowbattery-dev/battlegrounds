// A site's letter sprayed on the floor through a stencil: worn through where boots go, soft at its edges.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_disabled;

uniform vec3 paint : source_color = vec3(0.72, 0.6, 0.24);
// 0 is A, 1 is B.
uniform int letter = 0;

float speck(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453);
}

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(speck(i), speck(i + vec2(1.0, 0.0)), f.x), mix(speck(i + vec2(0.0, 1.0)), speck(i + vec2(1.0)), f.x), f.y);
}

float line(vec2 p, vec2 a, vec2 b) {
	vec2 way = b - a;
	return length(p - a - way * clamp(dot(p - a, way) / dot(way, way), 0.0, 1.0));
}

// The right half of a round, centred at c.
float bowl(vec2 p, vec2 c, float r) {
	vec2 q = p - c;
	return q.x > 0.0 ? abs(length(q) - r) : length(vec2(q.x, abs(q.y) - r));
}

void fragment() {
	// x -0.5..0.5 across, y -0.5..0.5 downwards.
	vec2 p = UV - 0.5;
	float d;
	if (letter == 0) {
		d = min(line(p, vec2(-0.26, 0.4), vec2(0.0, -0.4)), line(p, vec2(0.26, 0.4), vec2(0.0, -0.4)));
		d = min(d, line(p, vec2(-0.13, 0.12), vec2(0.13, 0.12)));
	} else {
		d = line(p, vec2(-0.2, -0.39), vec2(-0.2, 0.39));
		d = min(d, min(line(p, vec2(-0.2, -0.39), vec2(0.02, -0.39)), line(p, vec2(-0.2, 0.39), vec2(0.02, 0.39))));
		d = min(d, min(line(p, vec2(-0.2, -0.02), vec2(0.02, -0.02)), bowl(p, vec2(0.02, -0.205), 0.185)));
		d = min(d, bowl(p, vec2(0.02, 0.185), 0.205));
	}
	float rough = grain(UV * 90.0) * 0.6 + grain(UV * 23.0) * 0.4;
	float body = 1.0 - smoothstep(0.05, 0.072, d + (rough - 0.5) * 0.035);
	// Worn off in patches, and speckled by the spray round about.
	float worn = smoothstep(0.28, 0.62, grain(UV * 7.0) * 0.55 + grain(UV * 31.0) * 0.45);
	float mist = (1.0 - smoothstep(0.07, 0.13, d)) * step(0.72, grain(UV * 140.0)) * 0.35;
	ALBEDO = paint * (0.8 + 0.3 * rough);
	ROUGHNESS = 0.8;
	ALPHA = max(body * mix(0.25, 0.8, worn), mist);
}
