// The studio's dark wall as a picture on the screen: one soft pool of light behind the subject, a
// quiet mottle and grain, dark corners. The floor mixes into the same, so no edge ever shows.

uniform vec2 pool_at = vec2(0.5, 0.42);
uniform float pool_size = 1.0;
uniform float screen_aspect = 1.777;

float studio_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float studio_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(studio_hash(i), studio_hash(i + vec2(1.0, 0.0)), f.x),
			mix(studio_hash(i + vec2(0.0, 1.0)), studio_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 studio_wall(vec2 uv, vec2 pixel) {
	vec2 q = vec2(uv.x * screen_aspect, uv.y);
	vec2 from = (uv - pool_at) * vec2(screen_aspect, 1.25) / pool_size;
	float lamp = exp(-dot(from, from) * 2.4);
	vec3 colour = mix(vec3(0.022, 0.027, 0.034), vec3(0.155, 0.175, 0.205), lamp);
	// Procedural noise: broad stains and a fine mottle, as on a painted studio wall.
	float stain = studio_noise(q * 3.3) * 0.65 + studio_noise(q * 9.0 + 3.1) * 0.35;
	float mottle = studio_noise(q * 33.0);
	colour *= 0.78 + stain * 0.38 + mottle * 0.08;
	vec2 corner = uv - 0.5;
	colour *= 1.0 - dot(corner, corner) * 0.9;
	// Grain hides the steps in so dark a slope.
	return colour + (studio_hash(pixel) - 0.5) * 0.008;
}
