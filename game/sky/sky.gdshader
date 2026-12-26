// The sky of a map with living clouds. Nearly all of it was drawn beforehand into the dome
// pictures (cloud_march.gdshader): there are three that take turns, each drawn a moment ago,
// so each is looked up where its clouds have since blown to, and fading from one to the next
// cannot be seen. Only the sharp sun itself is added here.
shader_type sky;

uniform sampler2D dome_a : filter_linear, repeat_enable;
uniform sampler2D dome_b : filter_linear, repeat_enable;
uniform sampler2D dome_c : filter_linear, repeat_enable;

// Which pictures to show, and how far the clouds have moved since each was drawn.
global uniform vec3 cloud_blend;
global uniform vec3 cloud_moved_x;
global uniform vec3 cloud_moved_z;

uniform vec3 sun_way = vec3(0.0, 0.4, -0.9);
uniform float cover = 0.45;
uniform float middle = 1150.0;
uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform vec3 cloud_light : source_color;
uniform vec3 glow : source_color;
uniform float glow_power = 1.0;
uniform float disc_power = 14.0;
uniform float sky_power = 1.0;
// Rain or snow: a low grey lid over everything.
uniform float overcast = 0.0;
uniform vec3 lid : source_color = vec3(0.56, 0.59, 0.63);

const float PLANET = 400000.0;
const float BRIGHTEST = 2.5;

vec4 look(sampler2D dome, vec3 way, float far, float moved_x, float moved_z) {
	vec3 then = normalize(way * far - vec3(moved_x, 0.0, moved_z));
	float u = atan(then.x, -then.z) / TAU + 0.5;
	float v = sqrt(asin(clamp(then.y, 0.0, 1.0)) / (PI * 0.5));
	vec4 seen = textureLod(dome, vec2(u, clamp(v, 0.0015, 0.9985)), 0.0);
	return vec4(seen.rgb * seen.rgb * BRIGHTEST, seen.a);
}

void sky() {
	vec3 way = EYEDIR;
	float up = max(way.y, 0.0);
	float near = max(dot(way, sun_way), 0.0);
	vec4 seen = vec4(0.0);
	if (AT_CUBEMAP_PASS) {
		// The light the sky throws on the ground: the average sky will do.
		seen.rgb = mix(mix(horizon, zenith, pow(up, 0.45)), cloud_light, cover * 0.6) * sky_power;
		seen.rgb += glow * glow_power * pow(near, 6.0) * 0.1;
		seen.a = cover * 0.5;
	} else {
		vec3 flat_way = normalize(vec3(way.x, up + 0.0001, way.z));
		float b = PLANET * flat_way.y;
		float far = sqrt(b * b + middle * middle + 2.0 * PLANET * middle) - b;
		if (cloud_blend.x > 0.001) {
			seen += look(dome_a, flat_way, far, cloud_moved_x.x, cloud_moved_z.x) * cloud_blend.x;
		}
		if (cloud_blend.y > 0.001) {
			seen += look(dome_b, flat_way, far, cloud_moved_x.y, cloud_moved_z.y) * cloud_blend.y;
		}
		if (cloud_blend.z > 0.001) {
			seen += look(dome_c, flat_way, far, cloud_moved_x.z, cloud_moved_z.z) * cloud_blend.z;
		}
	}
	vec3 col = seen.rgb;
	if (near > 0.99) {
		// The sun: a hot rim of air and the disc, both gone behind cloud.
		float clear = 1.0 - seen.a;
		col += glow * glow_power * pow(near, 900.0) * 0.8 * clear * clear;
		col += mix(glow, vec3(1.0), 0.6) * smoothstep(0.99988, 0.99995, dot(way, sun_way)) * disc_power * clear * clear * clear;
	}
	if (overcast > 0.0) {
		// What is left of the clouds shows as lighter and darker patches in the lid.
		vec3 grey = lid * mix(1.1, 0.62, up) * (0.82 + 0.36 * min(dot(seen.rgb, vec3(0.333)), 1.0));
		col = mix(col, grey, overcast);
	}
	col = mix(col, vec3(0.16, 0.145, 0.12), smoothstep(0.0, -0.09, way.y));
	COLOR = col;
}
