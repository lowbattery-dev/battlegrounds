// Screen-space reflections for overlays: puddles, the sea, wet floors, glass.
//
// The idea: the picture of the solid things is already on the screen, with how far away each
// dot of it is (the depth picture). To see what a wet surface mirrors, walk along the mirrored
// ray, one short step at a time, and look up in the depth picture whether the ray has just gone
// behind something. If it has, close in on the spot and take its colour. Where the screen has
// nothing to give (off its edge, or hidden), show the sky or the surroundings picture instead.
//
// The gun and hands are drawn with their depth pulled right up to the eye (view.gdshaderinc),
// so anything nearer than NEAREST is one of them and is never mirrored.
#include "res://weapons/viewmodel/surroundings.gdshaderinc"

#ifdef MIRROR
uniform sampler2D reflect_screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D reflect_depth : hint_depth_texture, repeat_disable, filter_nearest;

const float NEAREST = 0.3;

// How far from the eye (along the view) the solid thing at this dot of the screen is.
// The sky comes out very far.
float scene_far(vec2 uv, mat4 inv_proj) {
	float d = textureLod(reflect_depth, uv, 0.0).r;
	if (d <= 0.0000001) {
		return 1.0e5;
	}
	float n = d * 2.0 - 1.0;
	return -(inv_proj[2][2] * n + inv_proj[3][2]) / (inv_proj[2][3] * n + inv_proj[3][3]);
}

#endif

// A fixed fine pattern to shift each dot's steps, so that steps do not show as bands.
float scatter(vec2 pixel) {
	return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

// The map all round, for what the screen cannot show. way is in the world.
vec3 reflect_around(vec3 way, float rough) {
	way.y = abs(way.y);
	return _around(way, rough * 6.0);
}

float edge_fade(vec2 uv) {
	vec2 e = smoothstep(vec2(0.0), vec2(0.07, 0.09), min(uv, 1.0 - uv));
	return e.x * e.y;
}

#ifdef MIRROR
// from and way are in view space. Returns the colour met and, in alpha, how sure we are.
vec4 reflect_march(vec3 from, vec3 way, float reach, int steps, float jitter, mat4 proj, mat4 inv_proj) {
	// Stop short of the eye's own plane when the ray comes towards us.
	float long_ = way.z > 0.0 ? min(reach, (-from.z - 0.4) / way.z) : reach;
	if (long_ <= 0.0) {
		return vec4(0.0);
	}
	vec4 a = proj * vec4(from, 1.0);
	vec4 b = proj * vec4(from + way * long_, 1.0);
	vec2 uv0 = a.xy / a.w * 0.5 + 0.5;
	vec2 uv1 = b.xy / b.w * 0.5 + 0.5;
	// Depth along the screen line is straight in 1 / distance.
	float k0 = 1.0 / a.w;
	float k1 = 1.0 / b.w;
	float last = 0.0;
	float last_ray = a.w;
	// The last spot passed that shows the world and not the gun, for when the gun is in the way.
	vec2 clear_uv = uv0;
	float blocked = 0.0;
	for (int i = 0; i < steps; i++) {
		// Short steps first, longer ones further on.
		float s = (float(i) + 0.8 + jitter * 0.2) / float(steps);
		s *= s * 0.6 + s * 0.4;
		vec2 uv = mix(uv0, uv1, s);
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
			break;
		}
		float ray = 1.0 / mix(k0, k1, s);
		float scene = scene_far(uv, inv_proj);
		if (scene <= NEAREST) {
			blocked = 1.0;
		} else if (blocked == 0.0) {
			clear_uv = uv;
		}
		float thick = max(abs(ray - last_ray) * 1.7, 0.35 + ray * 0.08);
		if (ray > scene && ray - scene < thick && scene > NEAREST) {
			float low = last;
			float high = s;
			for (int k = 0; k < 3; k++) {
				float mid = (low + high) * 0.5;
				if (1.0 / mix(k0, k1, mid) > scene_far(mix(uv0, uv1, mid), inv_proj)) {
					high = mid;
				} else {
					low = mid;
				}
			}
			uv = mix(uv0, uv1, high);
			float there = scene_far(uv, inv_proj);
			float past = 1.0 / mix(k0, k1, high) - there;
			// Only if the ray really meets it: not one that has passed behind an edge.
			if (there > NEAREST && past < 0.3 + there * 0.05) {
				float sure = edge_fade(uv) * (1.0 - smoothstep(0.85, 1.0, s));
				return vec4(textureLod(reflect_screen, uv, 0.0).rgb, sure);
			}
		}
		last = s;
		last_ray = ray;
	}
	// Ran behind the gun and met nothing: stretch what was seen just before it, never the gun.
	if (blocked > 0.0 && clear_uv != uv0) {
		return vec4(textureLod(reflect_screen, clear_uv, 0.0).rgb, edge_fade(clear_uv));
	}
	return vec4(0.0);
}

// What lies far off along the mirrored direction, as it is on screen right now: sky with its
// clouds, hills and headlands. It is taken from where the ray would land if it went on for
// ever, unless something near stands in the way there, when a spot just beside is tried
// (between the wires of a fence).
vec4 reflect_sky(vec3 way, mat4 proj, mat4 inv_proj, float beyond) {
	vec4 q = proj * vec4(way, 0.0);
	if (q.w <= 0.001) {
		return vec4(0.0);
	}
	vec2 uv = q.xy / q.w * 0.5 + 0.5;
	for (int i = 0; i < 3; i++) {
		vec2 at = uv + vec2(float(i) * 0.011, float(i * i) * -0.006);
		if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0) {
			break;
		}
		if (scene_far(at, inv_proj) > beyond) {
			return vec4(textureLod(reflect_screen, at, 0.0).rgb, edge_fade(at));
		}
	}
	return vec4(0.0);
}

// Everything together: the screen first, then the sky on screen, then the surroundings.
// from and way in view space, world_way the same ray in the world.
vec3 reflection(vec3 from, vec3 way, vec3 world_way, float rough, float reach, int steps, float jitter, float fallback, mat4 proj, mat4 inv_proj) {
	vec3 colour = reflect_around(world_way, rough) * fallback;
	vec4 sky = reflect_sky(way, proj, inv_proj, max(-from.z * 0.3, 7.0));
	colour = mix(colour, sky.rgb, sky.a * (1.0 - rough));
	// Walking the ray is the dear part; a caller asks for no steps where nothing near could show.
	vec4 hit = steps > 0 ? reflect_march(from, way, reach, steps, jitter, proj, inv_proj) : vec4(0.0);
	return mix(colour, hit.rgb, hit.a * (1.0 - smoothstep(0.3, 0.7, rough)));
}
#else
vec3 reflection(vec3 from, vec3 way, vec3 world_way, float rough, float reach, int steps, float jitter, float fallback, mat4 proj, mat4 inv_proj) {
	return reflect_around(world_way, rough) * fallback;
}
#endif
