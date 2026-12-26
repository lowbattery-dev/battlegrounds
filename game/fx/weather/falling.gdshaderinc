// Shared by rain, splashes and snow: a box of them goes wherever the eye goes, but each one
// stays put in the world as the box moves over it, and none shows where a roof is over it.

uniform sampler2D heights : filter_nearest, repeat_disable;
// x and z of the picture's north west corner, then its size.
uniform vec4 area;

float roof_at(vec2 at) {
	vec2 uv = (at - area.xy) / area.zw;
	return textureLod(heights, uv, 0.0).r;
}

// The one copy of p (repeating every box) that lies in the box round middle.
vec3 wrapped(vec3 p, vec3 middle, vec3 box) {
	return mod(p - middle + box * 0.5, box) - box * 0.5 + middle;
}
