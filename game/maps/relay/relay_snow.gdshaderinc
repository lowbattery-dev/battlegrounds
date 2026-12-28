// What snow looks like here, for the ground and for whatever it lies on: the scanned grain and
// relief of fresh snow, laid by the place in the world so that no two patches line up.
uniform sampler2D snow_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_nor : filter_linear_mipmap, repeat_enable;
const vec3 SNOW_WHITE = vec3(0.66, 0.7, 0.78);

// The grain (about 1 round its middle) and the relief (a normal map's x and y) at a place.
vec4 snow_at(vec2 place) {
	float fine = texture(snow_diff, place / 2.3).g;
	float broad = texture(snow_diff, place / 11.0 + vec2(0.37, 0.61)).g;
	float grain = 1.0 + (fine - 0.62) * 0.55 + (broad - 0.62) * 0.35;
	vec2 bump = (texture(snow_nor, place / 2.3).xy - 0.5) + (texture(snow_nor, place / 7.0 + vec2(0.21)).xy - 0.5) * 0.7;
	return vec4(grain, bump + 0.5, 0.0);
}

// Single crystals catching the light: they come and go as the eye moves.
float snow_glint(vec3 place, vec3 to_eye) {
	vec3 cell = floor(place * 55.0);
	float n = fract(sin(dot(cell, vec3(12.99, 78.23, 37.72))) * 43758.55);
	float turn = fract(n * 91.7 + dot(to_eye, vec3(3.1, 4.7, 2.3)) * 2.6);
	return step(0.986, n) * smoothstep(0.82, 1.0, turn);
}
