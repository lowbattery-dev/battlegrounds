// Draws a piece of the dome picture of the sky: clear sky, high streaks and clouds. Across the
// picture is the way round the compass, up it is the height above the horizon (more rows near
// the horizon, where clouds crowd together). For the clouds a ray is walked through their layer:
//   where they are comes from the map seen from above (the same one the ground shadows use),
//   their shape from the baked 3D noise, and at each step a few more steps go towards the sun
//   to see how much light gets this far.
// Only one narrow strip is drawn each frame, so this can afford the work; the screen then just
// looks the colour up (sky.gdshader).
//   RGB  square root of the colour, of BRIGHTEST
//   A    how much of the sun's disc would be hidden
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler3D noise : filter_linear, repeat_enable;
uniform sampler2D cloud_map : filter_linear, repeat_enable;
uniform vec2 dome_size = vec2(1024.0, 400.0);
uniform vec3 sun_way = vec3(0.0, 0.4, -0.9);
uniform float cover = 0.45;
uniform float base = 1400.0;
uniform float thickness = 900.0;
uniform float density = 0.028;
uniform vec2 drift = vec2(0.0);
uniform float cirrus = 0.5;
uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform vec3 sun_side : source_color;
uniform vec3 cloud_sun : source_color;
uniform float cloud_sun_power = 1.3;
uniform vec3 cloud_light : source_color;
uniform vec3 cloud_dark : source_color;
uniform vec3 glow : source_color;
uniform float glow_power = 1.0;
uniform float sky_power = 1.0;

const float PLANET = 400000.0;
const float MAP_METRES = 9000.0;
const float SHAPE_METRES = 2100.0;
const float FAR = 30000.0;
uniform int steps = 40;
const float BRIGHTEST = 2.5;

varying vec2 pixel;

void vertex() {
	pixel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// Distance along a ray from the ground to a height, over a round earth.
float to_height(float up, float height) {
	float b = PLANET * up;
	return sqrt(b * b + height * height + 2.0 * PLANET * height) - b;
}

float height_of(vec3 p) {
	return p.y + dot(p.xz, p.xz) / (2.0 * PLANET);
}

// How much cloud is at a point, 0 to 1. "fine" adds the small ragged edges.
// "fine" fades the ragged edges out far away, where they would only turn into stripes.
float cloud_at(vec3 p, float fine) {
	float h = (height_of(p) - base) / thickness;
	if (h <= 0.0 || h >= 1.0) {
		return 0.0;
	}
	float there = textureLod(cloud_map, (p.xz - drift) / MAP_METRES, 0.0).r;
	float deep = clamp((there - (1.0 - cover)) / 0.3, 0.0, 1.0);
	if (deep <= 0.0) {
		return 0.0;
	}
	// Flat below, and taller in the middle of a cloud than at its rim.
	float top = mix(0.45, 1.0, deep);
	float profile = smoothstep(0.0, 0.09, h) * (1.0 - smoothstep(top * 0.45, top, h));
	float body = sqrt(deep) * profile;
	if (body <= 0.0) {
		return 0.0;
	}
	vec3 at = (p - vec3(drift.x, 0.0, drift.y) * 1.08) / SHAPE_METRES;
	// Bend the look-up a little with a slower copy of itself, so that no edge stays round.
	at += (textureLod(noise, at * 1.9 + vec3(0.7, 0.2, 0.4), 0.0).gr - 0.5).xyx * vec3(0.09, 0.05, -0.09);
	vec2 grain = textureLod(noise, at, 0.0).rg;
	// The last, smaller cut drops the thinnest scraps, which read as dirt on the blue.
	float d = clamp((body - (1.0 - grain.r) * 0.8 - 0.07) * 2.9, 0.0, 1.0);
	if (fine > 0.01 && d > 0.0 && d < 0.95) {
		float e = textureLod(noise, at * 3.7 + vec3(0.31, 0.17, 0.53), 0.0).g;
		d = clamp(d - (1.0 - mix(0.6, e, fine)) * 0.85 * (1.0 - d), 0.0, 1.0);
	}
	return d;
}

float henyey(float cosine, float g) {
	float gg = g * g;
	return (1.0 - gg) / pow(1.0 + gg - 2.0 * g * cosine, 1.5);
}

void fragment() {
	vec2 at = pixel / dome_size;
	float turn = (at.x - 0.5) * TAU;
	float rise = at.y * at.y * PI * 0.5;
	vec3 way = vec3(sin(turn) * cos(rise), sin(rise), -cos(turn) * cos(rise));

	float up = way.y;
	float cosine = dot(way, sun_way);
	float near = max(cosine, 0.0);
	float near2 = near * near;

	// The clear sky: deep overhead, pale at the horizon, warm on the sun's side.
	vec3 col = mix(horizon, zenith, pow(up, 0.45));
	col = mix(col, sun_side, near2 * near * exp(-up * 3.5));
	col *= sky_power;
	vec3 haze = mix(horizon, sun_side, near2 * near2) * sky_power;

	// High ice streaks.
	if (cirrus > 0.0) {
		vec2 high = way.xz / (up + 0.12) * 0.19 + drift * 0.000006;
		float c = textureLod(cloud_map, high, 0.0).g * cirrus * smoothstep(0.01, 0.2, up);
		col = mix(col, mix(cloud_light, cloud_sun * 1.35, 0.25 + 0.75 * near2) * 1.05, c * 0.75);
	}

	float from = to_height(up, base);
	float to = to_height(up, base + thickness);
	to = min(to, from + min(thickness * 3.6, 3000.0));
	float through = 1.0;
	float sunlight = 0.0;
	float skylight = 0.0;
	float distance_sum = 0.0;
	float jitter = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	if (from < FAR) {
		// Bright ring round the sun (the silver edges), and a little light thrown back.
		float phase = mix(henyey(cosine, -0.25), henyey(cosine, 0.52), 0.6);
		float stride = (to - from) / float(steps);
		// A fixed scatter of where each ray starts, so steps never show as rings.
		float t = from + stride * (0.3 + 0.4 * jitter);
		for (int i = 0; i < steps; i++) {
			vec3 p = way * t;
			float d = cloud_at(p, 1.0 - smoothstep(3500.0, 9000.0, t));
			if (d > 0.002) {
				float lost = 0.0;
				float reach = 60.0;
				float gone = 0.0;
				for (int k = 0; k < 4; k++) {
					lost += cloud_at(p + sun_way * (gone + reach * 0.5), k < 2 ? 0.7 : 0.0) * reach;
					gone += reach;
					reach *= 2.1;
				}
				lost *= density;
				// Light that bounced about inside reaches deeper than the straight beam.
				float lit = exp(-lost) * phase + 0.42 * exp(-lost * 0.2);
				// No single step swallows everything, or thick cloud turns to hatching.
				float step_through = exp(-d * min(density * stride, 0.9));
				float share = through * (1.0 - step_through);
				float h = clamp((height_of(p) - base) / thickness, 0.0, 1.0);
				// Thin wisps catch less than full cloud when looking away from the sun.
				float powder = mix(1.0 - 0.6 * exp(-d * 5.0), 1.0, near);
				sunlight += share * lit * powder;
				skylight += share * (0.12 + 0.88 * smoothstep(0.02, 0.6, h));
				distance_sum += share * t;
				through *= step_through;
				if (through < 0.02) {
					through = 0.0;
					break;
				}
			}
			t += stride;
		}
	}
	// Far clouds melt into the haze of the horizon.
	float fade = 1.0 - smoothstep(FAR * 0.55, FAR, from);
	float hidden = (1.0 - through) * fade;

	// The sun's glow in the air, dimmed by cloud in front.
	col += glow * glow_power * (pow(near, 6.0) * 0.05 + pow(near, 90.0) * 0.14) * (1.0 - 0.65 * hidden);

	if (hidden > 0.002) {
		vec3 lit = cloud_dark * hidden + (cloud_light - cloud_dark) * skylight * fade
				+ cloud_sun * cloud_sun_power * min(sunlight * fade, 5.0) * 0.55;
		float far = distance_sum / max(1.0 - through, 0.001) / FAR;
		float mist = max(clamp(1.0 - exp(-far * far * 7.0), 0.0, 1.0), exp(-up * 22.0) * 0.85);
		lit = mix(lit, haze * hidden, mist);
		// Roll the brightest edges off, so that a cloud by the sun keeps its shape.
		lit /= 1.0 + max(dot(lit, vec3(0.3, 0.59, 0.11)) - 0.75, 0.0) * 0.7;
		col = col * (1.0 - hidden) + lit;
	}
	col = mix(col, haze, exp(-up * 16.0) * 0.7);
	// A grain of noise hides the steps of eight bits in the smooth blue.
	COLOR = vec4(sqrt(clamp(col / BRIGHTEST, 0.0, 1.0)) + (jitter - 0.5) / 255.0, hidden);
}
