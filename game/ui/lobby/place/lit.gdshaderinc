// A surface under the baked light: the relief of its normal map and its own roughness are worked
// out from the lamps, over the soft light that was baked.

#include "res://ui/lobby/place/light.gdshaderinc"

uniform sampler2D albedo_map : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D glow_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float rough_scale = 1.0;
uniform float metal = 0.0;
uniform float emit = 0.0;
uniform float relief = 1.0;
uniform float light_range = 4.0;
// The large surfaces carry their light in a picture, the small things in their corners.
uniform bool from_picture = false;

// The relief of the normal map, in the world.
vec3 bumped(vec3 normal, vec3 tangent, vec3 binormal, vec2 uv, mat4 to_world) {
	vec2 tilt = (texture(normal_map, uv).rg * 2.0 - 1.0) * relief;
	vec3 n = tangent * tilt.x + binormal * tilt.y + normal * sqrt(max(1.0 - dot(tilt, tilt), 0.05));
	return normalize((to_world * vec4(n, 0.0)).xyz);
}

// The light of a surface at "at": flat_n is its own face, n the one with relief.
vec3 shade(vec3 at, vec3 flat_n, vec3 n, vec3 eye, vec3 colour, float rough, float mtl, float open, vec3 light) {
	vec3 v = normalize(eye - at);
	float lies = 0.0;
	float bumps = 0.0;
	vec3 shine = vec3(0.0);
	for (int i = 0; i < LAMPS; i++) {
		vec3 to = lamp_at[i] - at;
		float d2 = dot(to, to) + 0.04;
		vec3 l = to * inversesqrt(d2);
		vec3 power = lamp_power[i] / d2;
		float w = dot(power, vec3(0.3, 0.55, 0.15));
		// A lamp too far to be seen here is not worth working out.
		if (w < 0.004) {
			continue;
		}
		float facing = max(dot(flat_n, l), 0.0);
		lies += w * facing;
		bumps += w * max(dot(n, l), 0.0);
		shine += power * ggx(n, v, l, rough) * max(dot(n, l), 0.0) * step(0.001, facing);
	}
	// Where the bake found shadow, no lamp may glint.
	float reached = clamp(dot(light, vec3(2.5)), 0.0, 1.0);
	light *= clamp((bumps + 0.12) / (lies + 0.12), 0.3, 1.9);
	vec3 f0 = mix(vec3(0.04), colour, mtl);
	float grazing = pow(1.0 - max(dot(n, v), 0.0), 5.0);
	vec3 f = f0 + (1.0 - f0) * grazing;
	vec3 out_light = colour * light * (1.0 - mtl * 0.65) * open;
	out_light += shine * f * reached * open;
	// Wet and polished things take the colour of the room round them.
	vec3 r = reflect(-v, n);
	vec3 around = mix(vec3(0.012, 0.014, 0.02), vec3(0.05, 0.075, 0.14), max(-r.z, 0.0));
	out_light += around * f * (1.0 - rough) * open;
	if (beam_power > 0.001) {
		float seen = through_door(at);
		vec3 l = beam_from;
		out_light += BEAM_COLOUR * beam_power * seen * (colour * max(dot(n, l), 0.0) * 0.9 + f * ggx(n, v, l, max(rough, 0.18)) * max(dot(n, l), 0.0) * 0.5);
	}
	return out_light;
}

// Lamp light thrown up off the moving water, dancing on what stands over it.
vec3 dancing(vec3 at, vec3 n) {
	float high = at.y - WATER;
	if (high < 0.02 || high > 3.2 || n.y > 0.45 || at.x > 1.6 || at.z > -1.0) {
		return vec3(0.0);
	}
	vec2 p = vec2(at.x + at.z, at.y * 1.6 + at.z * 0.23);
	float a = texture(noise_map, p * 0.21 + vec2(TIME * 0.021, -TIME * 0.033)).r;
	float b = texture(noise_map, p * 0.27 + vec2(-TIME * 0.026, -TIME * 0.019) + 0.43).r;
	float web = pow(1.0 - abs(a - b), 14.0);
	float near_wall = max(1.0 - smoothstep(0.0, 2.2, at.z - BACK), 1.0 - smoothstep(0.0, 2.4, at.x + 7.0));
	float fade = exp(-high * 0.9) * max(near_wall, 0.35);
	return vec3(0.34, 0.25, 0.14) * web * fade;
}
