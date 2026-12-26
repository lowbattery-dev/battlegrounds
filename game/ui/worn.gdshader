// Wears big lettering like paint sprayed through a stencil long ago: thin patches and nicks.
shader_type canvas_item;
render_mode unshaded;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 23758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = FRAGCOORD.xy / max(1.0 / SCREEN_PIXEL_SIZE.y / 720.0, 1.0);
	float patches = noise(p * 0.07) * 0.6 + noise(p * 0.23) * 0.4;
	float nicks = smoothstep(0.8, 0.9, noise(p * 0.6));
	COLOR.a *= 1.0 - smoothstep(0.58, 0.88, patches) * 0.14 - nicks * 0.14;
	COLOR.rgb *= 0.9 + noise(p * 0.13 + 7.0) * 0.14;
}
