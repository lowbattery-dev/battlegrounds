// Sea stacks: banded, cracked rock from the photographs, laid on from the sides and the
// top so that nothing smears, with a little rough grass on the flat crowns and a dark wet
// foot at the water.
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
	vec3 w = pow(abs(normalize(facing)), vec3(4.0));
	w /= w.x + w.y + w.z;
	// MapSurf.ROCK, from three sides.
	float rock = dot(texture(albedo_maps, vec3(spot.zy * 0.16, 23.0)).rgb * w.x
			+ texture(albedo_maps, vec3(spot.xz * 0.16, 23.0)).rgb * w.y
			+ texture(albedo_maps, vec3(spot.xy * 0.16, 23.0)).rgb * w.z, vec3(0.66));
	vec4 patches = texture(noise_map, vec2(spot.x + spot.z, spot.y * 3.0) * 0.022);
	float band = sin(spot.y * 2.3 + patches.g * 9.0) * 0.5 + 0.5;
	vec3 col = mix(vec3(0.27, 0.25, 0.23), vec3(0.42, 0.37, 0.31), band * patches.r * 1.6);
	col *= (0.45 + rock * 0.55) * (0.7 + patches.a * 0.6);
	float turf = smoothstep(0.7, 0.88, facing.y + (patches.g - 0.5) * 0.5) * smoothstep(0.0, 2.0, spot.y);
	col = mix(col, vec3(0.3, 0.29, 0.18) * (0.6 + rock * 0.4), turf);
	col *= mix(0.45, 1.0, smoothstep(-3.6, -2.0, spot.y));
	ALBEDO = pow(col, vec3(2.2)) * cloud_light(spot);
	ROUGHNESS = 1.0;
}
