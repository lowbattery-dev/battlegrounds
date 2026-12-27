shader_type spatial;
// The wall, the ground and the steel plates of the sight view: enough of the range to judge a sight by.

// 0 the wall of concrete blocks, 1 the gravel ground, 2 a plate with rings.
uniform int kind = 0;
uniform vec2 size_of = vec2(1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = UV * size_of;
	float grain = noise(at * 46.0) - 0.5;
	float patch = noise(at * 1.7) * 0.6 + noise(at * 6.0) * 0.4;
	vec3 colour;
	if (kind == 0) {
		vec2 block = at / vec2(0.9, 0.42);
		block.x += 0.5 * mod(floor(block.y), 2.0);
		vec2 edge = abs(fract(block) - 0.5) * vec2(0.9, 0.42);
		float joint = max(smoothstep(0.438, 0.447, edge.x), smoothstep(0.199, 0.208, edge.y));
		colour = vec3(0.23, 0.215, 0.19) * (0.82 + 0.3 * hash(floor(block)) * 0.5 + patch * 0.28 + grain * 0.18);
		colour *= 1.0 - joint * 0.35;
		// Darker where rain splashes it, at the foot.
		colour *= mix(0.62, 1.0, smoothstep(0.0, 1.1, size_of.y - at.y + patch * 0.5));
	} else if (kind == 1) {
		colour = vec3(0.16, 0.135, 0.105) * (0.7 + patch * 0.5 + grain * 0.5 + (noise(at * 14.0) - 0.5) * 0.4);
	} else {
		vec2 from = at - vec2(size_of.x * 0.5, size_of.y * 0.28);
		float ring = step(0.5, fract(length(from) / 0.14)) * step(length(from), 0.27);
		colour = mix(vec3(0.42, 0.4, 0.36), vec3(0.45, 0.08, 0.05), ring) * (0.8 + patch * 0.35 + grain * 0.15);
	}
	ALBEDO = colour;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
