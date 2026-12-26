// The dark studio wall behind the title screen and the armoury: worn plate, one soft lamp,
// a floor the gun can stand its shadow on, darker corners.
shader_type canvas_item;
render_mode unshaded;

// Where the lamp falls and where the floor starts, as shares of the screen.
uniform vec2 spot = vec2(0.5, 0.45);
uniform float floor_at = 0.72;
uniform float shadow = 0.0;
// Width over height of the screen, so circles stay round.
uniform float aspect = 1.777;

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
	vec2 q = vec2(UV.x * aspect, UV.y);
	// Broad stains, smaller mottle and a fine grain.
	float stain = noise(q * 3.1) * 0.6 + noise(q * 8.3 + 4.0) * 0.4;
	float mottle = noise(q * 27.0) * 0.55 + noise(q * 71.0) * 0.45;
	float scratch = smoothstep(0.78, 0.95, noise(vec2(q.x * 4.0 + q.y * 9.0, q.y * 170.0 - q.x * 40.0)));
	float grain = hash(floor(FRAGCOORD.xy)) - 0.5;

	vec2 from = (UV - spot) * vec2(aspect, 1.35);
	float lamp = exp(-dot(from, from) * 2.6);
	vec3 colour = mix(vec3(0.03, 0.035, 0.042), vec3(0.17, 0.188, 0.206), lamp);
	colour *= 0.78 + stain * 0.36 + (mottle - 0.5) * 0.14;
	colour += vec3(0.05, 0.055, 0.06) * scratch * lamp * 0.14;

	// The floor: a little darker, with a soft glancing light and the gun's shadow.
	float below = smoothstep(floor_at - 0.012, floor_at + 0.012, UV.y);
	float depth = clamp((UV.y - floor_at) / max(1.0 - floor_at, 0.01), 0.0, 1.0);
	float sheen = exp(-pow((UV.x - spot.x) * aspect * 1.7, 2.0)) * (1.0 - depth);
	vec3 ground = vec3(0.028, 0.031, 0.036) + vec3(0.13, 0.138, 0.146) * sheen * (0.7 + mottle * 0.5);
	colour = mix(colour, ground, below);
	vec2 under = vec2((UV.x - spot.x) * aspect * 2.4, (UV.y - floor_at - 0.045) * 22.0);
	colour *= 1.0 - shadow * 0.6 * exp(-dot(under, under));

	vec2 corner = UV - 0.5;
	colour *= 1.0 - dot(corner, corner) * 0.9;
	COLOR = vec4(colour + grain * 0.018, COLOR.a);
}
