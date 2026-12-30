shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
// The finished picture, in one pass over the hall: depth of field, light standing in the wet air
// (round the lamps and in shafts through the doorway), bloom, dark glass behind the words, and the
// colour grade.

#include "res://ui/lobby/place/light.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
// Metres from the camera to what is sharp, how far either side of it stays sharp, and the widest
// blur as a share of the height, reached this far beyond.
uniform float focus = 4.0;
uniform float sharp = 0.5;
uniform float falloff = 5.0;
uniform float blur = 0.008;
// Panels of dark glass: left, top, width, height of the picture. And the darkened edges.
uniform vec4 glass_a = vec4(0.0);
uniform vec4 glass_b = vec4(0.0);
uniform vec4 shade = vec4(0.0);
// The lamps that hang visibly in the haze.
#define HALOS 7
uniform vec3 halo_at[HALOS];
uniform vec3 halo_colour[HALOS];

varying vec2 place;

void vertex() {
	place = VERTEX.xy;
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float softness(float away) {
	away -= focus;
	return sign(away) * clamp((abs(away) - sharp) / falloff, 0.0, 1.0);
}

float far_of(vec2 at, mat4 back) {
	float raw = textureLod(depth, at, 0.0).r;
	vec4 seen = back * vec4(vec3(at, raw) * 2.0 - 1.0, 1.0);
	return -seen.z / seen.w;
}

float inside_glass(vec4 rect, vec2 at, float aspect) {
	if (rect.z <= 0.0) {
		return 0.0;
	}
	vec2 d = abs(at - rect.xy - rect.zw * 0.5) - rect.zw * 0.5;
	d.x *= aspect;
	return 1.0 - smoothstep(-0.004, 0.004, max(d.x, d.y));
}

void fragment() {
	float dist = far_of(SCREEN_UV, INV_PROJECTION_MATRIX);
	float mine = softness(dist);
	float widest = blur * VIEWPORT_SIZE.y;
	float turn = fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584)))) * 6.2832;
	vec3 colour = textureLod(screen, SCREEN_UV, 0.0).rgb;
	// Sharp things in the middle of the picture need no gathering.
	if (abs(mine) > 0.02 || abs(place.x) > 0.55 || abs(place.y) > 0.6) {
		float total = 1.0;
		for (int i = 0; i < 16; i++) {
			float far = sqrt((float(i) + 0.5) / 16.0);
			float angle = float(i) * 2.39996 + turn;
			vec2 at = SCREEN_UV + vec2(cos(angle), sin(angle)) * far * widest / VIEWPORT_SIZE;
			float other = softness(far_of(at, INV_PROJECTION_MATRIX));
			// A soft thing in front spreads over a sharp one; a soft thing behind does not.
			float spread = other < mine ? abs(other) : min(abs(other), abs(mine));
			float weight = smoothstep(far - 0.2, far + 0.05, spread);
			colour += textureLod(screen, at, spread * 1.8).rgb * weight;
			total += weight;
		}
		colour /= total;
	}

	// Light in the air, along the line of sight up to what is seen.
	vec4 to_view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 1.0, 1.0);
	vec3 view_ray = to_view.xyz / to_view.w;
	view_ray /= -view_ray.z;
	vec3 ray = (INV_VIEW_MATRIX * vec4(view_ray, 0.0)).xyz;
	float stretch = length(ray);
	ray /= stretch;
	float reach = min(dist * stretch, 30.0);
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 air = vec3(0.0);
	for (int i = 0; i < HALOS; i++) {
		vec3 to = halo_at[i] - eye;
		float along = dot(to, ray);
		float off = sqrt(max(dot(to, to) - along * along, 0.0)) + 0.14;
		air += halo_colour[i] * (atan((reach - along) / off) + atan(along / off)) / off * exp(-off * 0.9);
	}
	// Shafts through the doorway: the evening sky's, always; the lighthouse's, when it comes round.
	float start = 3.0 + fract(turn) * 0.9;
	float end = min(reach, (BACK - eye.z) / min(ray.z, -0.05));
	float step_long = max(end - start, 0.0) / 12.0;
	vec3 sky_from = normalize(vec3(0.12, 0.3, -0.95));
	float sky_in = 0.0;
	float beam_in = 0.0;
	for (int i = 0; i < 12; i++) {
		vec3 p = eye + ray * (start + step_long * (float(i) + 0.5));
		if (p.y < 0.0 || p.y > 6.3) {
			continue;
		}
		float swirl = 0.45 + texture(noise_map, p.xz * 0.11 + p.y * 0.07 + vec2(TIME * 0.012, -TIME * 0.008)).r * 1.1;
		vec3 hit = p + sky_from * ((BACK - p.z) / sky_from.z);
		sky_in += step(DOOR.x, hit.x) * step(hit.x, DOOR.y) * step(hit.y, DOOR.z) * step(0.0, hit.y) * swirl * step_long;
		if (beam_power > 0.001) {
			beam_in += through_door(p) * swirl * step_long;
		}
	}
	air += vec3(0.2, 0.34, 0.62) * sky_in * 0.0022 + BEAM_COLOUR * beam_in * beam_power * 0.011;
	colour += air * 0.65;

	// Bloom: what is brighter than paper spills over, wider and wider.
	vec3 spill = vec3(0.0);
	for (int i = 2; i <= 6; i++) {
		vec2 px = exp2(float(i)) / VIEWPORT_SIZE * 0.5;
		vec3 around = textureLod(screen, SCREEN_UV + px, float(i)).rgb + textureLod(screen, SCREEN_UV - px, float(i)).rgb
				+ textureLod(screen, SCREEN_UV + vec2(px.x, -px.y), float(i)).rgb + textureLod(screen, SCREEN_UV + vec2(-px.x, px.y), float(i)).rgb;
		spill += max(around * 0.25 - 0.42, 0.0);
	}
	colour += spill * 0.16;

	// Dark glass behind the words, soft at the back.
	vec2 at = vec2(place.x * 0.5 + 0.5, 0.5 - place.y * 0.5);
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float glass = max(inside_glass(glass_a, at, aspect), inside_glass(glass_b, at, aspect));
	if (glass > 0.001) {
		vec2 px = 9.0 / VIEWPORT_SIZE;
		vec3 frosted = (textureLod(screen, SCREEN_UV + px, 4.0).rgb + textureLod(screen, SCREEN_UV - px, 4.0).rgb
				+ textureLod(screen, SCREEN_UV + vec2(px.x, -px.y), 4.0).rgb + textureLod(screen, SCREEN_UV + vec2(-px.x, px.y), 4.0).rgb) * 0.25;
		colour = mix(colour, frosted * 0.34 + vec3(0.0035, 0.0045, 0.0065), glass);
	}
	float edges = shade.x * smoothstep(0.46, 0.0, at.x) + shade.y * smoothstep(0.66, 1.0, at.x)
			+ shade.z * smoothstep(0.24, 0.0, at.y) + shade.w * smoothstep(0.74, 1.0, at.y);
	colour *= 1.0 - clamp(edges, 0.0, 0.9) * 0.82;

	// Grade: blue in the shadows, amber in the light, a soft corner fall-off, never pure black.
	float bright = dot(colour, vec3(0.2126, 0.7152, 0.0722));
	colour *= mix(vec3(0.92, 0.99, 1.1), vec3(1.03, 1.0, 0.95), smoothstep(0.0, 0.35, bright));
	colour = mix(vec3(bright), colour, 0.93);
	colour += vec3(0.0034, 0.0048, 0.0084) * (1.0 - clamp(colour, 0.0, 1.0));
	colour *= 1.0 - 0.28 * smoothstep(0.55, 1.45, length(place));
	// A grain of noise, still, so the dark slopes do not band.
	colour += (fract(turn * 7.31) - 0.5) * 0.0012;
	ALBEDO = colour;
}
