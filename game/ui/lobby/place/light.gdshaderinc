// What every surface of the boathouse shares: the film curve, the haze, the evening outside, the
// lighthouse beam through the great doors and the glints of the lamps.

#define LAMPS 8
uniform vec3 lamp_at[LAMPS];
// Colour times strength, as the bake had it: the light at one metre.
uniform vec3 lamp_power[LAMPS];
// Which way the lighthouse shines from (toward it), and how strongly just now.
uniform vec3 beam_from = vec3(0.0, 0.22, -0.97);
uniform float beam_power = 0.0;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
// The doorway: left, right, its height, the top of the window over it; and where the back wall is.
const vec4 DOOR = vec4(-5.2, 0.9, 4.4, 5.6);
const float BACK = -12.8;
const float WATER = -0.22;
const float GAIN = 1.25;
const vec3 BEAM_COLOUR = vec3(0.75, 0.86, 1.0);

vec3 film(vec3 x) {
	x *= GAIN;
	// Softer than a print: the shade stays readable and the lamps roll off instead of burning out.
	return clamp(x * (1.0 + x * 0.06) / (x + 0.72) * 1.05, 0.0, 1.0);
}

vec3 hazed(vec3 colour, vec3 at, vec3 eye) {
	float far = max(distance(at, eye) - 7.0, 0.0);
	return mix(colour, vec3(0.016, 0.026, 0.05), 1.0 - exp(-far * 0.028));
}

// 1 where the lighthouse is seen from here through the doorway or a pane of the window above it.
float through_door(vec3 at) {
	if (beam_from.z > -0.05 || at.z < BACK) {
		return 0.0;
	}
	vec3 hit = at + beam_from * ((BACK - at.z) / beam_from.z);
	float wide = smoothstep(DOOR.x, DOOR.x + 0.25, hit.x) * (1.0 - smoothstep(DOOR.y - 0.25, DOOR.y, hit.x));
	float low = smoothstep(-0.2, 0.0, hit.y) * (1.0 - smoothstep(DOOR.z - 0.12, DOOR.z, hit.y));
	float pane = fract((hit.x - DOOR.x) / (DOOR.y - DOOR.x) * 8.0);
	float high = step(DOOR.z + 0.2, hit.y) * step(hit.y, DOOR.w - 0.1) * smoothstep(0.05, 0.14, pane) * (1.0 - smoothstep(0.86, 0.95, pane));
	return wide * max(low, high);
}

// The evening seen in a direction: deep blue above, a pale band over the sea, rain cloud, far land.
vec3 evening(vec3 d) {
	float up = d.y;
	float round_it = atan(d.x, -d.z);
	vec3 sky = mix(vec3(0.085, 0.125, 0.18), vec3(0.018, 0.028, 0.055), smoothstep(0.0, 0.28, up));
	// The last of the day, low and a little to the right.
	sky += vec3(0.17, 0.075, 0.035) * exp(-up * 28.0) * exp(-pow((round_it - 0.02) * 2.6, 2.0));
	vec2 cloud_at = vec2(round_it * 1.3, up / (abs(up) + 0.18) * 2.2);
	float cloud = texture(noise_map, cloud_at * 0.33).r * 0.65 + texture(noise_map, cloud_at * 0.9 + 0.37).r * 0.35;
	sky = mix(sky, vec3(0.016, 0.025, 0.05), smoothstep(0.46, 0.7, cloud) * smoothstep(0.015, 0.09, up) * 0.85);
	// Hills over the water, with a few windows lit.
	float ridge = 0.004 + max(texture(noise_map, vec2(round_it * 0.55, 0.21)).r - 0.42, 0.0) * 0.085
			+ texture(noise_map, vec2(round_it * 3.1, 0.6)).r * 0.006;
	if (up < ridge && abs(round_it + 0.1) > 0.06) {
		sky = mix(vec3(0.012, 0.019, 0.038), vec3(0.04, 0.065, 0.11), smoothstep(0.0, 0.03, up) * 0.3);
		float lit = step(0.83, texture(noise_map, vec2(round_it * 23.0, up * 40.0)).r) * step(up, 0.01) * step(0.003, up);
		sky += vec3(0.9, 0.5, 0.18) * lit;
	}
	return sky;
}

float ggx(vec3 n, vec3 v, vec3 l, float rough) {
	vec3 h = normalize(v + l);
	float a = max(rough * rough, 0.004);
	float nh = max(dot(n, h), 0.0);
	float d = nh * nh * (a * a - 1.0) + 1.0;
	return a * a / (3.14159 * d * d) / (4.0 * max(dot(n, v), 0.2));
}
