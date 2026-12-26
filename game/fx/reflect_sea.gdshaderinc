// The body of the sea (maps/common/sea.gdshader and fx/weather/sea_plain.gdshader).
//
// Four long waves lift the surface and tilt it; the same sums are made in sea.gd so that spray
// flies when a crest arrives. Small ripples are laid over them from a picture of slopes. How
// much the water mirrors depends on the angle: little looking down, nearly all along it.
// What lies behind the surface, from the depth picture, gives the shallows and the foam.
#include "res://fx/reflect.gdshaderinc"

uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform sampler2D detail_normals : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.114, 0.227, 0.278);
uniform vec3 far_water : source_color = vec3(0.231, 0.325, 0.376);
uniform vec3 shallow : source_color = vec3(0.2, 0.36, 0.33);
// The land: west, north, east, south.
uniform vec4 shore = vec4(-38.0, -128.0, 60.0, 66.0);
// Towards the sun and its light (linear), and the light of the sky.
uniform vec3 to_sun = vec3(0.73, 0.515, 0.45);
uniform vec3 sun_light = vec3(1.5, 1.25, 0.95);
uniform vec3 sky_light = vec3(0.55, 0.66, 0.82);
// Sea stacks and rocks standing off the shore: x, z and how wide.
uniform vec3 stacks[6];
// Set by sea.gd so that spray keeps time with the waves; below zero the shader's own clock.
uniform float clock = -1.0;
// Snow or rain may be on the water; spray and foam stay.
uniform float rain = 0.0;

varying vec3 spot;

// xy the way it runs, z the length, w the height. Kept in step with sea.gd.
const vec4 WAVES[4] = vec4[](vec4(0.9, 0.436, 17.0, 0.14), vec4(0.5, 0.866, 9.3, 0.08),
		vec4(0.995, -0.1, 6.1, 0.05), vec4(0.2, 0.98, 3.9, 0.028));

// Height in z, and slope along x and z, of the sea at p. Short waves fade out far off.
vec3 waves(vec2 p, float t, float far) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec4 w = WAVES[i];
		float keep = 1.0 - smoothstep(w.z * 9.0, w.z * 20.0, far);
		float k = TAU / w.z;
		float phase = k * dot(w.xy, p) - sqrt(9.8 * k) * t + float(i) * 1.7;
		sum.xy += w.xy * (cos(phase) * k * w.w * keep);
		sum.z += sin(phase) * w.w * keep;
	}
	return sum;
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = clock < 0.0 ? TIME : clock;
	float lift = waves(spot.xz, t, length(spot - INV_VIEW_MATRIX[3].xyz)).z;
	VERTEX.y += lift;
	spot.y += lift;
}

// Whether going from p along way (flat) runs into the land or one of the stacks.
bool toward_rock(vec2 p, vec2 way) {
	way = normalize(way + vec2(0.00001, 0.00002));
	vec2 one = (shore.xy - p) / way;
	vec2 two = (shore.zw - p) / way;
	vec2 low = min(one, two);
	vec2 high = max(one, two);
	if (min(high.x, high.y) > max(max(low.x, low.y), 0.0)) {
		return true;
	}
	for (int i = 0; i < 6; i++) {
		vec2 to = stacks[i].xy - p;
		float along = dot(to, way);
		if (stacks[i].z > 0.0 && along > 0.0 && abs(to.x * way.y - to.y * way.x) < stacks[i].z) {
			return true;
		}
	}
	return false;
}

void fragment() {
	float t = clock < 0.0 ? TIME : clock;
	vec2 p = spot.xz;
	float dist = length(VERTEX);
	float away = smoothstep(40.0, 320.0, dist);
	vec3 w = waves(p, t, dist);
	vec2 slope = w.xy;
	vec2 a = texture(detail_normals, p * 0.085 + t * vec2(0.022, 0.011)).xy - 0.5;
	vec2 b = texture(detail_normals, p.yx * 0.21 - t * vec2(0.033, 0.045)).xy - 0.5;
	// Calm lanes and rough patches, as a real sea has.
	float patchy = texture(ripples, p * 0.006 + t * vec2(0.002, 0.001)).r;
	// Looking down into it the small ripples are calmer, or they break the sky into blotches.
	float down = clamp((INV_VIEW_MATRIX[3].y - spot.y) / max(dist, 0.1), 0.0, 1.0);
	slope += (a * 0.55 + b * 0.35) * (0.35 + patchy * 0.9 + rain * 0.5) * (1.0 - away * 0.8) * (1.0 - smoothstep(0.1, 0.55, down) * 0.55);
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));

	vec3 eye = normalize(INV_VIEW_MATRIX[3].xyz - spot);
	float facing = clamp(dot(n, eye), 0.0, 1.0);
	float mirror = 0.02 + 0.98 * pow(1.0 - facing, 5.0);
	// Far water is seen nearly edge on, but its small slopes keep it from being a mirror.
	mirror = min(mirror, mix(0.85, 0.68, away));
	// The mirrored ray follows gentler slopes than the light does, or the headlands break up entirely.
	vec3 way = reflect(-eye, normalize(vec3(-slope.x * 0.4, 1.0, -slope.y * 0.4)));
	way.y = max(way.y, 0.015);
	way = normalize(way);

	vec3 light = sky_light + sun_light * max(dot(n, to_sun), 0.0) * 0.5;
	vec3 body = mix(deep, far_water, away) * (0.75 + w.z * 0.9 + patchy * 0.3) * light * 0.75;
	float foam = 0.0;
	vec3 through = body;

	vec2 off = max(vec2(shore.x - p.x, shore.y - p.y), p - shore.zw);
	float from_land = length(max(off, vec2(0.0)));
	float grain = texture(ripples, p * 0.23 + t * vec2(0.013, -0.021)).r;
	float fine = texture(ripples, p * 0.61 - t * vec2(0.031, 0.017)).r;
	float wash = sin(from_land * 1.5 - t * 1.5 + grain * 5.0) * 0.5 + 0.5;

#ifdef MIRROR
	float behind_far = scene_far(SCREEN_UV, INV_PROJECTION_MATRIX);
	if (behind_far > NEAREST) {
		vec3 behind = (INV_VIEW_MATRIX * vec4(VERTEX * (behind_far / -VERTEX.z), 1.0)).xyz;
		float gap = length(behind - spot);
		// Foam where the water meets anything standing in it, coming and going with the wash.
		float line = 1.0 - smoothstep(0.1, 0.75 + wash * 0.9 + w.z * 2.0, gap + (grain - 0.5) * 1.1);
		foam = line * smoothstep(0.3, 0.68, fine * 0.75 + line * 0.45);
		// Shallows: the rock shows through a little, green.
		float clear = exp(-gap * 0.55);
		if (clear > 0.03) {
			vec2 uv = SCREEN_UV + slope * 0.03 * min(gap, 1.0);
			float other = scene_far(uv, INV_PROJECTION_MATRIX);
			if (other < -VERTEX.z || other < NEAREST) {
				uv = SCREEN_UV;
			}
			vec3 bed = textureLod(reflect_screen, uv, 0.0).rgb;
			through = mix(body, bed * shallow * 1.9 + shallow * light * 0.12, clear);
		}
	}
#endif
	// A broken band of old foam that drifts along the whole shore.
	float band = (1.0 - smoothstep(1.0, 4.5, from_land + grain * 3.0 - wash * 2.0));
	foam = max(foam, band * smoothstep(0.66, 0.92, grain * 0.55 + fine * 0.45 + wash * 0.12) * 0.5);
	// White caps far out, on the crests of rough patches only.
	foam = max(foam, smoothstep(0.17, 0.24, w.z) * smoothstep(0.62, 0.8, patchy) * smoothstep(0.55, 0.8, fine) * 0.55);

	vec3 view_way = mat3(VIEW_MATRIX) * way;
	// Walking the screen is only worth it where the mirrored ray runs towards the land or a
	// stack; over open water there is nothing to find, and far headlands come with the sky.
	bool rock = dist < 90.0 && toward_rock(p, way.xz);
	int steps = rock && dist < 70.0 && mirror > 0.1 ? 7 : 0;
	vec3 mirrored = reflection(VERTEX, view_way, spot, way, 0.0, 120.0, steps, scatter(FRAGCOORD.xy), rock,
			PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
	// Looked down into, the clouds overhead would break into white scraps on the ripples; they
	// melt into the plain colour of the sky there.
	vec3 overhead = mix(mirror_zenith, mirror_lid * 0.7, overcast);
	mirrored = mix(mirrored, overhead, smoothstep(0.12, 0.5, down) * 0.8);
	vec3 col = mix(through, mirrored, mirror);

	// Sun glitter: each little slope that happens to face half way flashes.
	vec3 half_way = normalize(to_sun + eye);
	float toward = max(dot(n, half_way), 0.0);
	float glint = pow(toward, 900.0) * 7.0 * smoothstep(0.42, 0.75, fine + away * 0.25) + pow(toward, 120.0) * 0.22;
	col += sun_light * glint * (1.0 - foam);

	ALBEDO = mix(col, vec3(0.72, 0.76, 0.77) * (sky_light * 0.55 + sun_light * 0.35), foam);
}
