// Screen-space reflections for overlays: puddles, the sea, wet floors, glass.
//
// The idea: the picture of the solid things is already on the screen, with how far away each
// dot of it is (the depth picture). To see what a wet surface mirrors, walk along the mirrored
// ray, one short step at a time, and look up in the depth picture whether the ray has just gone
// behind something. If it has, close in on the spot and take its colour.
//
// Where the screen has nothing to give (off its edge, or hidden), the map's height picture says
// whether a wall or roof stands along the ray. If one does, the water shows that wall (the
// nearest bit of it that is on screen, or a dark wall colour); if not, the map's real sky, read
// from the same cloud pictures the sky is drawn from. fx/weather/mirror_sky.gd fills these in.
//
// The gun and hands are drawn with their depth pulled right up to the eye (view.gdshaderinc),
// so anything nearer than NEAREST is one of them and is never mirrored.
// The living sky's three pictures (sky/sky_dome.gd), and what to use when clouds are off.
uniform sampler2D mirror_dome_a : filter_linear, repeat_enable;
uniform sampler2D mirror_dome_b : filter_linear, repeat_enable;
uniform sampler2D mirror_dome_c : filter_linear, repeat_enable;
uniform float mirror_domes = 0.0;
uniform float mirror_middle = 1150.0;
uniform vec3 mirror_zenith : source_color = vec3(0.31, 0.47, 0.69);
uniform vec3 mirror_horizon : source_color = vec3(0.73, 0.78, 0.82);
uniform float overcast = 0.0;
uniform vec3 mirror_lid : source_color = vec3(0.56, 0.59, 0.63);
// How high things stand, one value a metre, and where that picture lies (z of 0: none).
uniform sampler2D mirror_heights : filter_nearest, repeat_disable;
uniform vec4 mirror_area = vec4(0.0);
uniform vec3 wall_colour = vec3(0.07, 0.062, 0.052);
global uniform vec3 cloud_blend;
global uniform vec3 cloud_moved_x;
global uniform vec3 cloud_moved_z;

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

// One dome picture along this way (the same sums as sky/sky.gdshader).
vec3 sky_look(sampler2D dome, vec3 way, float far, float moved_x, float moved_z) {
	vec3 then = normalize(way * far - vec3(moved_x, 0.0, moved_z));
	float u = atan(then.x, -then.z) / TAU + 0.5;
	float v = sqrt(asin(clamp(then.y, 0.0, 1.0)) / (PI * 0.5));
	vec3 seen = textureLod(dome, vec2(u, clamp(v, 0.0015, 0.9985)), 0.0).rgb;
	return seen * seen * 2.5;
}

// The sky in the direction way (in the world), clouds and all, without the sun's disc.
vec3 sky_seen(vec3 way) {
	way = normalize(vec3(way.x, max(way.y, 0.02), way.z));
	vec3 col = vec3(0.0);
	if (mirror_domes > 0.5) {
		float b = 400000.0 * way.y;
		float far = sqrt(b * b + mirror_middle * mirror_middle + 800000.0 * mirror_middle) - b;
		if (cloud_blend.x > 0.001) {
			col += sky_look(mirror_dome_a, way, far, cloud_moved_x.x, cloud_moved_z.x) * cloud_blend.x;
		}
		if (cloud_blend.y > 0.001) {
			col += sky_look(mirror_dome_b, way, far, cloud_moved_x.y, cloud_moved_z.y) * cloud_blend.y;
		}
		if (cloud_blend.z > 0.001) {
			col += sky_look(mirror_dome_c, way, far, cloud_moved_x.z, cloud_moved_z.z) * cloud_blend.z;
		}
	} else {
		col = mix(mirror_horizon, mirror_zenith, pow(way.y, 0.45));
	}
	if (overcast > 0.0) {
		vec3 grey = mirror_lid * mix(1.1, 0.62, way.y) * (0.82 + 0.36 * min(dot(col, vec3(0.333)), 1.0));
		col = mix(col, grey, overcast);
	}
	return col;
}

// Walk the height picture along the ray from from (in the world): 1 if something stands in the
// way, 0 for open sky, and where it was met.
float way_blocked(vec3 from, vec3 way, out vec3 met) {
	met = from;
	if (mirror_area.z <= 0.0) {
		return 0.0;
	}
	float t = 0.45;
	for (int i = 0; i < 10; i++) {
		vec3 p = from + way * t;
		float over = textureLod(mirror_heights, (p.xz - mirror_area.xy) / mirror_area.zw, 0.0).r - p.y;
		if (over > 0.06) {
			met = p;
			// Softer as the ray only just catches the top.
			return smoothstep(0.06, 0.3, over);
		}
		t += 0.55 + t * 0.16;
	}
	return 0.0;
}

// Fade out what is taken from near the edge of the screen; widely at the top, where walls
// leave the picture as the eye looks down.
float edge_fade(vec2 uv) {
	vec2 e = smoothstep(vec2(0.0), vec2(0.07), min(uv, 1.0 - uv));
	return e.x * e.y * (1.0 - smoothstep(0.8, 0.98, uv.y));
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

// The wall met by the ray, taken from where it shows on screen, held inside the frame.
vec3 wall_seen(vec3 view_met, mat4 proj, mat4 inv_proj) {
	vec4 q = proj * vec4(view_met, 1.0);
	if (q.w <= 0.001) {
		return wall_colour;
	}
	vec2 uv = clamp(q.xy / q.w * 0.5 + 0.5, vec2(0.012), vec2(0.988));
	float there = scene_far(uv, inv_proj);
	// Not the gun, and nothing that is not roughly as far off as the wall (the sky, for one).
	if (there < NEAREST || there > -view_met.z * 1.4 + 2.0) {
		return wall_colour;
	}
	return textureLod(reflect_screen, uv, 0.0).rgb;
}

// Everything together: the sky or a wall behind, the sky and headlands on screen, then what
// the screen really shows along the ray. from and way in view space, world_from and world_way
// the same ray in the world.
vec3 reflection(vec3 from, vec3 way, vec3 world_from, vec3 world_way, float rough, float reach, int steps, float jitter, bool walls, mat4 proj, mat4 inv_proj) {
	// Where the caller knows that no wall can be there, the height picture is not walked.
	vec3 met = world_from;
	float blocked = walls ? way_blocked(world_from, world_way, met) : 0.0;
	vec3 colour = blocked < 1.0 ? sky_seen(world_way) : wall_colour;
	// Headlands and the like stand low over the horizon: a steep ray meets only sky.
	if (blocked < 1.0 && world_way.y < 0.2) {
		vec4 sky = reflect_sky(way, proj, inv_proj, max(-from.z * 0.3, 7.0));
		colour = mix(colour, sky.rgb, sky.a * (1.0 - rough));
	}
	if (blocked > 0.0) {
		colour = mix(colour, wall_seen(from + way * distance(met, world_from), proj, inv_proj), blocked);
	}
	// Walking the ray is the dear part; a caller asks for no steps where nothing near could show.
	vec4 hit = steps > 0 ? reflect_march(from, way, reach, steps, jitter, proj, inv_proj) : vec4(0.0);
	return mix(colour, hit.rgb, hit.a * (1.0 - smoothstep(0.3, 0.7, rough)));
}
#else
vec3 reflection(vec3 from, vec3 way, vec3 world_from, vec3 world_way, float rough, float reach, int steps, float jitter, bool walls, mat4 proj, mat4 inv_proj) {
	vec3 met = world_from;
	float blocked = walls ? way_blocked(world_from, world_way, met) : 0.0;
	// No screen to show the wall itself, so a lighter wall colour, and never wholly.
	return mix(sky_seen(world_way), wall_colour * 1.8, blocked * 0.85);
}
#endif
