// The ground of the depot: broken stone under the tracks, oily between the rails and rust-stained
// beside them, cinder paths, dead grass and earth beyond the fences, hoar frost and frozen puddles
// where the low sun does not reach.
shader_type spatial;
render_mode diffuse_lambert;

uniform sampler2D ballast : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ballast_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cinder : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cinder_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray world_maps : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
// Red: where the sun reaches the ground (black: something stands in its way). Green: standing
// water, frozen, where the yard has sunk. Both painted by map_bake.
uniform sampler2D shade_map : filter_linear, repeat_disable;
uniform vec4 shade_rect = vec4(-31.0, -22.0, 62.0, 44.0);
uniform vec4 tracks = vec4(-16.5, -7.2, 3.2, 7.7);
uniform float grass_layer = 19.0;
uniform sampler3D light_volume : filter_linear, repeat_disable;
uniform vec3 light_from;
uniform vec3 light_span;
uniform vec3 fill_open = vec3(0.52, 0.68, 1.02);
uniform vec3 fill_in = vec3(0.46, 0.45, 0.45);
#include "res://sky/cloud_shade.gdshaderinc"

varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	// Two reads of the noise serve for everything that varies.
	vec4 broad = texture(noise_map, spot.xz * 0.031);
	vec4 fine = texture(noise_map, spot.xz * 0.29 + vec2(0.4, 0.2));
	float d = min(min(abs(spot.z - tracks.x), abs(spot.z - tracks.y)), min(abs(spot.z - tracks.z), abs(spot.z - tracks.w)));
	float ragged = (fine.r - 0.5) * 0.9;
	float stone = 1.0 - smoothstep(1.3, 1.85, d + ragged);
	vec3 col_b = vec3(0.0);
	vec3 col_c = vec3(0.0);
	vec3 nor = vec3(0.5, 0.5, 1.0);
	if (stone > 0.01) {
		vec2 at = spot.xz * 0.72;
		col_b = texture(ballast, at).rgb * mix(vec3(0.66, 0.57, 0.47), vec3(1.05, 1.02, 0.96), smoothstep(0.3, 0.75, broad.g));
		col_b *= 0.75 + fine.b * 0.5;
		nor = texture(ballast_nor, at).rgb;
	}
	if (stone < 0.99) {
		vec2 at = spot.xz * 0.46;
		vec3 cind = texture(cinder, at).rgb;
		col_c = cind * mix(vec3(0.95, 0.86, 0.72), vec3(1.25, 1.18, 1.05), smoothstep(0.3, 0.7, fine.g));
		// Cinders trodden into pale earth in patches.
		col_c = mix(col_c, vec3(0.13, 0.098, 0.065) * (0.6 + cind.g * 4.0), smoothstep(0.55, 0.74, broad.r + (fine.a - 0.5) * 0.25) * 0.85);
		if (stone <= 0.5) {
			nor = texture(cinder_nor, at).rgb;
		}
	}
	vec3 col = mix(col_c, col_b, stone);
	float rough = 0.92;
	// Oil and brake dust between the rails, rust washed off them beside.
	float oil = (1.0 - smoothstep(0.25, 0.72, d + ragged * 0.3)) * smoothstep(0.25, 0.75, fine.b);
	col *= mix(vec3(1.0), vec3(0.42, 0.36, 0.3), oil * 0.85);
	rough = mix(rough, 0.55, oil * 0.6);
	float rust = 1.0 - smoothstep(0.05, 0.32, abs(d - 0.75) + (fine.a - 0.5) * 0.15);
	col = mix(col, col * vec3(1.05, 0.66, 0.43), rust * 0.75);
	// Beyond the fences, and in ragged tufts at the foot of them: dead grass.
	float out_x = abs(spot.x) - 29.0;
	float out_z = abs(spot.z) - 19.8;
	float wild = smoothstep(0.0, 2.2, max(out_x, out_z) + (fine.a - 0.5) * 3.0);
	wild = max(wild, smoothstep(0.62, 0.76, broad.b + (fine.g - 0.5) * 0.3) * (1.0 - stone) * 0.7);
	if (wild > 0.01) {
		vec3 dead = texture(world_maps, vec3(spot.xz * 0.5, grass_layer)).rgb;
		dead = dot(dead, vec3(0.3, 0.6, 0.1)) * vec3(0.28, 0.22, 0.14) * (0.4 + 1.2 * fine.a);
		col = mix(col, mix(dead, vec3(0.09, 0.07, 0.048), smoothstep(0.55, 0.75, fine.r)), wild);
		nor = mix(nor, vec3(0.5, 0.5, 1.0), wild * 0.5);
	}

	vec4 baked = texture(light_volume, (spot + vec3(0.0, 0.3, 0.0) - light_from) / light_span);
	float open = smoothstep(0.2, 0.7, baked.a);
	// Where the sun does not come: frost on the stones, and puddles frozen at their edges.
	vec2 at_shade = (spot.xz - shade_rect.xy) / shade_rect.zw;
	vec2 painted = at_shade == clamp(at_shade, vec2(0.0), vec2(1.0)) ? textureLod(shade_map, at_shade, 0.0).rg : vec2(1.0, 0.0);
	float sunlit = painted.r;
	float shaded = (1.0 - sunlit) * open;
	float grain = dot(col, vec3(0.3, 0.6, 0.1));
	float frost = shaded * smoothstep(0.38, 0.68, fine.g * 0.55 + fine.r * 0.3 + broad.r * 0.25) * smoothstep(0.02, 0.09, grain);
	col = mix(col, vec3(0.3, 0.35, 0.43) * (0.6 + grain * 3.0), frost * 0.62);
	rough = mix(rough, 0.6, frost);
	float pool = smoothstep(0.42, 0.55, painted.g + (fine.g - 0.5) * 0.3) * (1.0 - wild);
	if (pool > 0.0) {
		// Ice: black water under a skin, white and crazed round the rim.
		float depth = smoothstep(0.62, 0.9, painted.g + (fine.r - 0.5) * 0.2);
		vec3 ice = mix(vec3(0.34, 0.38, 0.44) * (0.7 + fine.b * 0.6), vec3(0.07, 0.08, 0.09), depth);
		float crack = 1.0 - smoothstep(0.0, 0.015, abs(fine.b - 0.5));
		ice += vec3(0.12) * crack * (1.0 - depth * 0.6);
		col = mix(col, ice, pool);
		rough = mix(rough, mix(0.45, 0.06, depth), pool);
		nor = mix(nor, vec3(0.5, 0.5, 1.0), pool);
	}

	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	NORMAL_MAP = nor;
	NORMAL_MAP_DEPTH = 1.3;
	float indoors = 1.0 - smoothstep(0.08, 0.65, baked.a);
	EMISSION = ALBEDO * (baked.rgb * 2.0 * 3.9 + mix(fill_open, fill_in, indoors) * 0.8);
	ALBEDO *= cloud_light(spot);
	AO = mix(0.4, 1.0, smoothstep(0.0, 0.75, baked.a));
	AO_LIGHT_AFFECT = 0.4;
}
