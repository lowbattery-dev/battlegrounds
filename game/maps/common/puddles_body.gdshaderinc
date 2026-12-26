// The body of puddles.gdshader and puddles_plain.gdshader.
//
// Each patch is a flat quad. Inside it, noise gives a ragged outline: water in the middle, a
// ring of damp darkened ground round it, nothing beyond. The water shows the ground under it,
// darkened, and over that the mirrored world, more of it the flatter the eye looks across it.
// Its surface is bent a little by the wind, by rain drops and by steps.
#include "res://fx/reflect.gdshaderinc"

uniform sampler2D edge_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D ripple_normals : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;
uniform float rain = 0.0;
// How full the hollows are: 0 an old puddle, 1 after a long downpour.
uniform float fill = 0.0;
uniform vec2 wind = vec2(0.5, 0.2);
// x, z of a footfall, when it was, how hard.
uniform vec4 steps_at[8];
// How much snow lies: the water freezes over and rims with white.
uniform float lying = 0.0;

varying vec2 local;
varying vec3 spot;
varying flat vec3 up;
// x: 0 puddle, 1 polished floor, 2 glass. y: its own random number.
varying flat vec2 sort;
varying vec3 seen;

void vertex() {
	local = VERTEX.xz;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	sort = INSTANCE_CUSTOM.xy;
	seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.103, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

// Rings spreading from drops: one drop to a cell, each at its own moment.
vec2 rain_rings(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 h = hash2(cell);
	float age = fract(t * 1.1 + h.x * 7.0);
	vec2 centre = 0.3 + 0.4 * hash2(cell + floor(t * 1.1 + h.x * 7.0));
	vec2 d = fract(p) - centre;
	float r = length(d);
	float off = r - age * 0.45;
	float wave = sin(off * 48.0) * exp(-abs(off) * 22.0) * (1.0 - age) * step(h.y, rain * 0.9 + 0.1);
	return d / max(r, 0.001) * wave;
}

void fragment() {
	int kind = int(sort.x + 0.5);
	float water;
	float damp;
	vec2 bend = vec2(0.0);
	float grain = texture(edge_noise, spot.xz * 0.11 + sort.y).r;
	if (kind == 0) {
		float fine = texture(edge_noise, spot.xz * 0.53).r;
		float shape = length(local) + (grain - 0.5) * 1.25 + (fine - 0.5) * 0.45;
		float edge = 0.66 + fill * 0.2;
		// The water thins out gently, clods stand up through the shallows, and a wide ring of
		// damp ground fades away round it.
		water = 1.0 - smoothstep(edge - 0.2, edge + 0.02, shape);
		float clod = texture(edge_noise, spot.xz * 1.7).r;
		water *= 1.0 - smoothstep(0.6, 0.76, clod - fill * 0.2) * 0.8 * smoothstep(edge - 0.32, edge - 0.06, shape);
		damp = 1.0 - smoothstep(edge - 0.08, edge + 0.5, shape + (clod - 0.5) * 0.25);
		// Never a straight cut where the quad ends.
		damp *= 1.0 - smoothstep(0.86, 1.0, max(abs(local.x), abs(local.y)));
		water *= damp;
	} else {
		vec2 in_ = 1.0 - abs(local);
		float soft = kind == 1 ? smoothstep(0.0, 0.3, min(in_.x, in_.y) + (grain - 0.5) * 0.25) : 1.0;
		water = soft;
		damp = soft;
	}
	if (damp < 0.01) {
		discard;
	}

	if (kind == 0) {
		// The wind shivers it in passing patches.
		vec2 drift = wind * now;
		vec2 a = texture(ripple_normals, spot.xz * 0.7 - drift * 0.21).xy - 0.5;
		vec2 b = texture(ripple_normals, spot.xz * 1.9 - drift.yx * vec2(-0.37, 0.43)).xy - 0.5;
		float gust = smoothstep(0.45, 0.75, texture(edge_noise, spot.xz * 0.06 - drift * 0.05).r);
		bend = (a + b) * (0.008 + 0.06 * gust * length(wind)) * (1.0 - lying);
		if (rain > 0.001) {
			bend += (rain_rings(spot.xz * 3.1, now) + rain_rings(spot.xz * 4.3 + 0.37, now + 0.41)
					+ rain_rings(spot.xz * 2.3 + 11.1, now + 0.77)) * 0.09 * min(rain * 2.0, 1.0);
		}
		for (int i = 0; i < 8; i++) {
			float age = now - steps_at[i].z;
			if (age > 0.0 && age < 1.8) {
				vec2 d = spot.xz - steps_at[i].xy;
				float r = length(d);
				float off = r - age * 0.75;
				bend += d / max(r, 0.001) * sin(off * 38.0) * exp(-abs(off) * 11.0) * (1.0 - age / 1.8) * steps_at[i].w * 0.16;
			}
		}
	} else if (kind == 1) {
		bend = (texture(ripple_normals, spot.xz * 0.45).xy - 0.5) * 0.02;
	} else {
		// Old glass is never quite flat.
		bend = (texture(ripple_normals, (spot.xy + spot.zy) * 0.6).xy - 0.5) * 0.015;
	}

	vec3 n = up;
	if (abs(up.y) > 0.5) {
		n = normalize(up + vec3(bend.x, 0.0, bend.y));
	} else {
		n = normalize(up + vec3(bend.x * abs(up.z), bend.y, bend.x * abs(up.x)));
	}
	vec3 eye = normalize(INV_VIEW_MATRIX[3].xyz - spot);
	float facing = clamp(dot(n, eye), 0.0, 1.0);
	vec3 way = reflect(-eye, n);
	// Never let a ripple send the ray down into the floor.
	way = normalize(way - up * min(dot(way, up) - 0.02, 0.0));
	float grazing = pow(1.0 - facing, kind == 0 ? 2.2 : 3.0);
	float shine = kind == 0 ? mix(0.07, 0.95, grazing) : (kind == 1 ? mix(0.025, 0.5, grazing) : mix(0.09, 0.8, grazing));
	float rough = kind == 1 ? 0.22 : 0.0;
	vec3 view_way = mat3(VIEW_MATRIX) * way;
	// The damp ring round a puddle mirrors nothing worth the work: only the water does.
	vec3 mirrored = vec3(0.0);
	if (water > 0.02) {
		mirrored = reflection(seen, view_way, spot, way, rough, kind == 2 ? 60.0 : 35.0, 12,
				scatter(FRAGCOORD.xy), true, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
		// Silt in the water takes the glare off a bright sky.
		mirrored *= 0.92 / (1.0 + max(dot(mirrored, vec3(0.3, 0.59, 0.11)) - 0.6, 0.0) * 0.8);
	}

#ifdef MIRROR
	// What is under it, pushed about by the ripples, unless that would fetch the gun.
	vec2 uv = SCREEN_UV + bend * 0.12 / max(-seen.z * 0.35, 1.0);
	if (scene_far(uv, INV_PROJECTION_MATRIX) < NEAREST) {
		uv = SCREEN_UV;
	}
	vec3 under = textureLod(reflect_screen, uv, 0.0).rgb;
	float cover = shine * water;
	if (kind == 0) {
		// Damp ground is darker and richer; under water darker still, and a touch brown.
		float grey = dot(under, vec3(0.3, 0.59, 0.11));
		under = max(mix(vec3(grey), under, 1.0 + 0.3 * damp), vec3(0.0));
		under *= mix(1.0, 0.7, damp) * mix(vec3(1.0), vec3(0.7, 0.68, 0.62), water);
	} else if (kind == 1) {
		under *= 0.93;
	} else {
		under *= vec3(0.78, 0.86, 0.86);
	}
	ALBEDO = mix(under, mirrored, clamp(cover, 0.0, 1.0));
	ALPHA = clamp(damp * 1.6, 0.0, 1.0);
	if (kind == 0 && lying > 0.01) {
		// Frozen: dull ice in the middle, snow crusting in from the edges and lying in patches.
		float crust = smoothstep(0.75, 1.15, lying * (1.35 - water) + (grain - 0.5) * 1.1 + (texture(edge_noise, spot.xz * 0.7).r - 0.5) * 0.9);
		vec3 ice = mix(ALBEDO, vec3(0.2, 0.22, 0.24), lying * 0.35 * water);
		ALBEDO = mix(ice, vec3(0.33, 0.345, 0.37) * (0.85 + grain * 0.3), crust * min(lying * 1.5, 1.0));
	}
#else
	float gloss = shine * water;
	float shade = kind == 0 ? damp * 0.22 + water * 0.18 : (kind == 1 ? 0.04 * damp : 0.2);
	float alpha = clamp(shade + gloss, 0.0, 1.0);
	ALBEDO = mirrored * gloss / max(alpha, 0.001);
	ALPHA = alpha * damp;
#endif
}
