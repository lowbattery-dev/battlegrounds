// Far hills and sea stacks: rough coast grass on the flats, bare rock on the slopes and
// at the water, both from the photographs, so no large flat facet is left.
shader_type spatial;
render_mode specular_disabled;

uniform sampler2DArray albedo_maps : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

#include "res://sky/cloud_shade.gdshaderinc"

varying vec3 spot;
varying vec3 facing;

void vertex() {
	spot = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec4 patches = texture(noise_map, spot.xz * 0.006 + spot.y * 0.011);
	// MapSurf.COAST and ROCK.
	vec3 turf = texture(albedo_maps, vec3(spot.xz * 0.05, 20.0)).rgb * 2.0 * vec3(0.33, 0.34, 0.22);
	vec3 rock = texture(albedo_maps, vec3(vec2(spot.x + spot.z, spot.y * 2.0) * 0.035, 23.0)).rgb * 2.0 * vec3(0.4, 0.38, 0.35);
	float steep = smoothstep(0.66, 0.86, facing.y + (patches.g - 0.5) * 0.5);
	float shore = smoothstep(-2.5, 1.5, spot.y + (patches.b - 0.5) * 3.0);
	vec3 col = mix(rock, turf, steep * shore);
	col = mix(col, col * vec3(1.35, 1.15, 0.8), smoothstep(0.52, 0.72, patches.r) * steep);
	col *= 0.7 + patches.a * 0.6;
	col *= mix(0.55, 1.0, smoothstep(-3.9, -2.2, spot.y));
	ALBEDO = pow(col, vec3(2.2));
	ALBEDO *= cloud_light(spot);
	ROUGHNESS = 1.0;
}
