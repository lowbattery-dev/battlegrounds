// A slanted beam of light through a window or hatch into a dark room: the air inside a
// leaning box, lit. For each pixel the part of the eye's ray that runs through the box is
// found and sampled a few times: soft towards the sides, fading along the beam, with slow
// clouds of dust. It works from outside the beam and from inside it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://sky/cloud_shade.gdshaderinc"

uniform sampler3D noise : filter_linear, repeat_enable;
uniform vec3 colour : source_color = vec3(1.0, 0.86, 0.62);
uniform float strength = 0.55;
// The opening (width, height), how far into the room the beam reaches, and how much it
// leans sideways and up for each metre in.
uniform vec2 opening = vec2(1.0, 0.7);
uniform float deep = 5.0;
uniform vec2 lean = vec2(0.0, -0.4);

varying vec3 here;
varying flat vec3 eye;
varying flat float sunlit;

void vertex() {
	here = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	// A cloud over the sun puts the beam out.
	sunlit = cloud_light((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz).g;
}

// The leaning box straightened into a plain one: x and y from -0.5 to 0.5, z from 0 to 1.
vec3 straight(vec3 p) {
	return vec3((p.xy - lean * p.z) / opening, p.z / deep);
}

void fragment() {
	vec3 from = straight(eye);
	vec3 way = straight(here) - from;
	bool inside = abs(from.x) < 0.5 && abs(from.y) < 0.5 && from.z > 0.0 && from.z < 1.0;
	// From outside draw only the near faces, from inside only the far ones, or it would
	// be counted twice.
	if (inside == FRONT_FACING) {
		discard;
	}
	vec3 inverse_way = 1.0 / (way + vec3(1e-5));
	vec3 a = (vec3(-0.5, -0.5, 0.0) - from) * inverse_way;
	vec3 b = (vec3(0.5, 0.5, 1.0) - from) * inverse_way;
	vec3 low = min(a, b);
	vec3 high = max(a, b);
	float enter = max(max(low.x, low.y), max(low.z, 0.0));
	float leave = min(min(high.x, high.y), high.z);
	// Seen from inside, the wall we are drawing on is where the beam stops.
	float length_in = max(leave - enter, 0.0) * length(here - eye);
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float sum = 0.0;
	for (int i = 0; i < 4; i++) {
		float t = enter + (leave - enter) * (float(i) + jitter) / 4.0;
		vec3 q = from + way * t;
		float soft = (1.0 - smoothstep(0.22, 0.5, abs(q.x))) * (1.0 - smoothstep(0.22, 0.5, abs(q.y)));
		soft *= (1.0 - q.z * 0.75) * smoothstep(0.0, 0.05, q.z) * (1.0 - smoothstep(0.8, 1.0, q.z));
		vec3 place = mix(eye, here, t);
		float dust = textureLod(noise, place * 0.55 + vec3(TIME * 0.018, -TIME * 0.011, TIME * 0.007), 0.0).r;
		sum += soft * (0.35 + 1.3 * dust);
	}
	ALBEDO = colour * strength * sunlit * min(sum / 4.0 * length_in, 1.6);
}
