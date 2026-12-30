shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_back;
// The wet concrete: dry and damp patches, puddles that mirror the soldier, the lamps and the sky,
// tar, drips, tyre marks, and the soldier's shadow from the key light.

#include "res://ui/lobby/place/lit.gdshaderinc"

uniform sampler2D mirror_map : source_color, filter_linear, repeat_disable;
uniform bool mirrored = true;
// The two feet: x, z, how dark, how wide.
uniform vec4 foot_a = vec4(0.0);
uniform vec4 foot_b = vec4(0.0);

// The key light's share of what the eye sees, taken away again where the soldier shades it.
const float KEY_SHARE = 0.34;

varying vec3 world;
varying vec3 keyed;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float blob(vec2 at, vec2 centre, vec2 size) {
	vec2 d = (at - centre) / size;
	return exp(-dot(d, d));
}

// Rings that spread from drops falling off the roof.
vec2 drip(vec2 at, vec2 centre, float seed) {
	vec2 d = at - centre;
	float far = length(d);
	float age = fract(TIME * 0.72 + seed);
	float ring = sin((far - age * 0.32) * 90.0) * exp(-pow((far - age * 0.32) * 22.0, 2.0)) * (1.0 - age);
	return d / max(far, 0.001) * ring;
}

void fragment() {
	vec2 at = world.xz;
	float wide = texture(noise_map, at * 0.085 + 0.13).r;
	float fine = texture(noise_map, at * 0.41 + 0.71).r;
	float grit = texture(noise_map, at * 1.9).r;
	// Puddles where the floor sags; two of them laid where the soldier stands.
	float hollow = wide + (fine - 0.5) * 0.35;
	hollow += blob(at, vec2(-0.62, 0.34), vec2(0.62, 0.36)) * 0.34 + blob(at, vec2(0.78, -0.42), vec2(0.45, 0.3)) * 0.32
			+ blob(at, vec2(0.3, 1.5), vec2(0.9, 0.5)) * 0.2 + blob(at, vec2(-2.4, -0.5), vec2(1.3, 0.6)) * 0.3;
	float puddle = smoothstep(0.665, 0.69, hollow);
	// Damp round each puddle and along the edge of the slip.
	float damp = max(smoothstep(0.52, 0.66, hollow), smoothstep(0.9, 0.0, abs(at.y + 1.0)) * step(at.x, 1.3) * 0.9);
	// Tar trodden in, oil by the stove, and the tracks of a trolley's wheels curving to the bench.
	float tar = smoothstep(0.72, 0.8, texture(noise_map, at * 0.23 + 0.57).r) * 0.8 + blob(at, vec2(2.1, -2.9), vec2(0.34, 0.3)) * fine;
	float bend = 0.09 * (at.y - 1.0) * (at.y - 1.0);
	float track = 0.0;
	for (int i = 0; i < 2; i++) {
		float off = abs(at.x - (1.25 + float(i) * 0.46 - bend * 0.5));
		track += smoothstep(0.07, 0.04, off) * (0.55 + 0.45 * step(0.5, fract(at.y * 14.0 + off * 30.0)));
	}
	track *= smoothstep(-1.2, -0.6, at.y) * smoothstep(6.0, 2.0, at.y) * smoothstep(0.3, 0.6, fine);
	float spots = smoothstep(0.77, 0.83, texture(noise_map, at * 0.93 + 0.29).r);
	vec3 colour = texture(albedo_map, UV).rgb * tint;
	colour *= mix(1.0, 0.45, damp) * mix(1.0, 0.25, clamp(tar, 0.0, 1.0)) * (1.0 - track * 0.6) * (1.0 - spots * 0.45);
	colour *= 0.85 + 0.3 * grit;
	vec3 orm = texture(orm_map, UV).rgb;
	float rough = clamp(orm.g * rough_scale, 0.2, 1.0);
	rough = mix(rough, 0.24, damp);
	rough = mix(rough, 0.2, clamp(tar, 0.0, 1.0) * 0.6);
	rough = mix(rough, 0.04, puddle);
	vec3 stored = texture(light_map, UV2).rgb;
	vec3 light = stored * stored * light_range;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 rings = vec3(drip(at, vec2(-0.85, 0.3), 0.1) + drip(at, vec2(0.9, -0.55), 0.55) + drip(at, vec2(-2.3, -0.6), 0.8), 0.0);
	vec3 n = bumped(normalize(NORMAL), TANGENT, BINORMAL, UV, INV_VIEW_MATRIX);
	n = normalize(mix(n, normalize(up + vec3(rings.x, 0.0, rings.y) * 0.45), puddle));
	vec3 seen = shade(world, up, n, eye, colour * (1.0 - puddle * 0.55), rough, 0.0, orm.r, light);
	if (mirrored) {
		vec3 v = normalize(eye - world);
		float fresnel = 0.03 + 0.97 * pow(1.0 - max(v.y, 0.0), 5.0);
		vec2 lean = vec2(n.x, n.z) * mix(0.09, 0.02, puddle);
		vec2 uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + lean;
		// Standing water mirrors clearly; damp concrete only smears the lamps downward.
		vec3 clear = texture(mirror_map, uv).rgb;
		vec3 smeared = vec3(0.0);
		for (int i = -3; i <= 3; i++) {
			smeared += texture(mirror_map, uv + vec2((grit - 0.5) * 0.012, float(i) * 0.011)).rgb;
		}
		smeared /= 7.0;
		float amount = min(fresnel * 2.6 + 0.13, 1.0);
		seen = mix(seen, seen * 0.55, puddle * 0.5);
		seen += clear * amount * puddle * 1.25 + smeared * min(fresnel * 1.5 + 0.02, 0.5) * damp * (1.0 - puddle) * (0.6 + grit);
	}
	float touch = (1.0 - blob(at, foot_a.xy, vec2(foot_a.w)) * foot_a.z) * (1.0 - blob(at, foot_b.xy, vec2(foot_b.w)) * foot_b.z);
	vec3 final = film(hazed(seen, world, eye)) * touch;
	// Two passes add up in screen colour, so the shares are split there.
	keyed = final * pow(KEY_SHARE, 2.2);
	EMISSION = final * pow(1.0 - KEY_SHARE, 2.2);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT = keyed * clamp(ATTENUATION, 0.0, 1.0);
	}
}
