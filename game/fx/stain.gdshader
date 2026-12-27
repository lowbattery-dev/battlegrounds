// Blood on walls and ground, drawn from noise: a thrown splash of drops, or a pool that creeps outwards.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform float now;

// x = when it appeared, y = seconds to spread (0: a splash), z = its own seed.
varying vec3 data;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	data = INSTANCE_CUSTOM.xyz;
}

// Drops on a grid, each jittered: many and big in the middle, few and small far out.
float drops(vec2 p, float cells, float seed, float thick) {
	vec2 at = p * cells;
	vec2 home = floor(at);
	float cover = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = home + vec2(float(x), float(y));
			vec2 spot = c + vec2(hash(c + seed), hash(c + seed + 7.3));
			float far = length(spot / cells);
			float size = thick * (1.0 - far) * step(far * 0.9, hash(c + seed + 3.1));
			// Drawn out along the way they flew, which is away from the middle.
			vec2 to = at - spot;
			vec2 out_way = normalize(spot + 0.001);
			vec2 local = vec2(dot(to, out_way) / (1.0 + far * 2.2), dot(to, vec2(-out_way.y, out_way.x)));
			cover = max(cover, 1.0 - smoothstep(size * 0.8, size, length(local)));
		}
	}
	return cover;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float seed = data.z;
	float r = length(p);
	float cover;
	float depth;
	if (data.y > 0.0) {
		float grown = clamp((now - data.x) / data.y, 0.0, 1.0);
		float reach = mix(0.08, 0.64, 1.0 - (1.0 - grown) * (1.0 - grown));
		// A ragged, lopsided edge that creeps out, further one way than another, with a few narrow runs.
		float round_at = atan(p.y, p.x);
		float ragged = (noise(p * 2.4 + seed) - 0.5) * 0.85 + (noise(p * 6.5 + seed * 1.7) - 0.5) * 0.32;
		float runs = pow(noise(vec2(round_at * 3.2 + seed, seed)), 4.0) * 0.75;
		float edge = reach * (1.0 + ragged + runs);
		cover = 1.0 - smoothstep(edge - 0.02, edge, r);
		// Thick and dark in the middle, a thin red film towards the rim.
		depth = smoothstep(0.02, 0.22, edge - r);
	} else {
		float core = 0.3 + (noise(p * 4.0 + seed) - 0.5) * 0.42 + (noise(p * 11.0 + seed) - 0.5) * 0.2;
		cover = 1.0 - smoothstep(core - 0.05, core, length(p * vec2(1.0, 0.8)));
		cover = max(cover, drops(p, 5.0, seed, 0.42));
		cover = max(cover, drops(p, 13.0, seed + 11.0, 0.34));
		cover *= 1.0 - smoothstep(0.85, 1.0, r);
		depth = noise(p * 9.0 + seed);
	}
	if (cover < 0.01) {
		discard;
	}
	ALBEDO = mix(vec3(0.17, 0.008, 0.004), vec3(0.06, 0.001, 0.001), depth);
	// Wet: it catches the sky and the sun.
	ROUGHNESS = data.y > 0.0 ? 0.55 : 0.65;
	SPECULAR = 0.12;
	ALPHA = cover * mix(data.y > 0.0 ? 0.5 : 0.8, 0.92, depth);
}
