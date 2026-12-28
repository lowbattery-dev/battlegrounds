// The picture through a gun camera: a little washed out, grain that crawls, faint lines and dark corners.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float light = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(light) * vec3(0.93, 1.02, 0.96), 0.55);
	c = (c - 0.5) * 1.12 + 0.5;
	c += (chance(floor(FRAGCOORD.xy * 0.75) + floor(TIME * 24.0) * 7.31) - 0.5) * 0.14;
	c *= 0.95 + 0.05 * step(0.5, fract(FRAGCOORD.y / 3.0));
	vec2 off = SCREEN_UV - 0.5;
	c *= 1.0 - smoothstep(0.28, 0.75, dot(off, off) * 1.6);
	COLOR = vec4(c, 1.0);
}
