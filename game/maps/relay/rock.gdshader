// A scanned boulder in winter: its own stone, cold and grey, with snow lying wherever it faces up.
shader_type spatial;

#include "res://maps/relay/relay_snow.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;

varying vec3 spot;
varying vec3 facing;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 stone = texture(albedo_tex, UV).rgb;
	stone = mix(vec3(dot(stone, vec3(0.3, 0.59, 0.11))), stone, 0.35) * vec3(0.75, 0.8, 0.9);
	float snow = snow_grain(spot.xz + spot.y * 0.5);
	float drifted = sin(spot.x * 7.3 + spot.y * 5.1) * sin(spot.z * 6.1 - spot.y * 4.3);
	float lying = smoothstep(0.25, 0.8, facing.y + (snow - 1.0) * 1.1 + drifted * 0.14);
	vec3 white = SNOW_WHITE * snow;
	ALBEDO = mix(stone, white * white, lying);
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	EMISSION = ALBEDO * vec3(0.14, 0.2, 0.34);
}
