shader_type spatial;
render_mode unshaded, cull_back;
// The water of the slip and the sea beyond the doors: small waves from noise, the steps, rails and
// chain seen through it and bent by them, and the lamps, boat and sky mirrored in it.

#include "res://ui/lobby/place/light.gdshaderinc"

uniform sampler2D wave_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// What is under the water, drawn by its own camera from the same place.
uniform sampler2D below_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mirror_map : source_color, filter_linear, repeat_disable;
uniform bool mirrored = true;

const vec3 DEEP = vec3(0.004, 0.018, 0.016);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 wave(vec2 at, float scale, vec2 run) {
	return texture(wave_map, at * scale + run * TIME).rg * 2.0 - 1.0;
}

void fragment() {
	vec2 at = world.xz;
	bool inside = at.y > BACK;
	// Rougher outside, where the wind gets at it.
	float rise = inside ? 1.0 : 2.2;
	vec2 slope = wave(at, 0.23, vec2(0.016, 0.022)) * 0.11 + wave(at, 0.71, vec2(-0.031, 0.017)) * 0.07
			+ wave(at, 1.9, vec2(0.012, -0.043)) * 0.028;
	slope *= rise;
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 v = normalize(eye - world);
	float fresnel = 0.02 + 0.98 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	vec3 r = reflect(-v, n);
	r.y = abs(r.y) + 0.001;
	vec3 sky = film(evening(r));
	vec3 above = sky;
	vec3 under = film(DEEP);
	if (inside) {
		// What the reflected ray meets: the walls of the hall, the boat's side, or the open door.
		float reach = min(min((r.x > 0.0 ? 1.6 - world.x : -7.0 - world.x) / r.x, (6.4 - world.y) / r.y),
				(r.z > 0.0 ? 8.0 - world.z : BACK - world.z) / r.z);
		vec3 hit = world + r * reach;
		bool open = hit.z < BACK + 0.05 && hit.x > DOOR.x && hit.x < DOOR.y && hit.y < DOOR.w;
		if (!open && mirrored) {
			vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(hit.x, -hit.y, hit.z, 1.0);
			vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
			above = texture(mirror_map, clamp(vec2(1.0 - uv.x, uv.y), vec2(0.002), vec2(0.998))).rgb;
		}
		// Through the surface: farther from the surface, more bent and greener.
		vec3 down = refract(-v, n, 0.75);
		float to_bed = (-2.0 - world.y) / min(down.y, -0.05);
		float to_side = down.x > 0.0 ? (1.15 - world.x) / down.x : (-5.6 - world.x) / min(down.x, -0.001);
		float to_end = down.z > 0.0 ? (-1.25 - world.z) / down.z : (BACK - world.z) / min(down.z, -0.001);
		float deep = min(min(to_bed, to_side), to_end);
		vec2 bent = slope * 0.09 / (1.0 + distance(eye, world) * 0.09);
		vec3 seen = textureLod(below_map, SCREEN_UV + bent, 0.6).rgb;
		// Lamp light through the waves, moving over the steps, the rails and the bed.
		vec2 on_bed = (world + down * deep).xz + vec2((world + down * deep).y * 0.6, 0.0);
		float a = texture(noise_map, on_bed * 0.33 + vec2(TIME * 0.02, -TIME * 0.031)).r;
		float b = texture(noise_map, on_bed * 0.41 + vec2(-TIME * 0.027, TIME * 0.016) + 0.57).r;
		float web = pow(1.0 - abs(a - b), 11.0) * exp(-max(-world.z - 3.0, 0.0) * 0.3);
		seen = seen * (3.2 + web * 7.0) + vec3(0.016, 0.03, 0.024) * web;
		under = mix(film(DEEP), seen * vec3(0.7, 0.96, 0.84), exp(-deep * 0.33));
	}
	vec3 colour = mix(under, above, clamp(fresnel * 0.95 + 0.012, 0.0, 1.0));
	// The lamps break into bright splinters on the waves.
	vec3 glint = vec3(0.0);
	for (int i = 0; i < LAMPS; i++) {
		vec3 to = lamp_at[i] - world;
		float d2 = dot(to, to) + 0.5;
		glint += lamp_power[i] / d2 * ggx(n, v, to * inversesqrt(d2), 0.12);
	}
	vec3 flash = BEAM_COLOUR * beam_power * ggx(n, v, beam_from, 0.2) * (inside ? through_door(world) : 1.0);
	colour += film((glint * 0.03 + flash * 0.028) * (0.3 + fresnel));
	ALBEDO = hazed(colour, world, eye);
}
