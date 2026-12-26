// Dry coastal grass: bent cards of thin blades. The instance colour tints the clump, its
// alpha says which of the four drawn kinds it wears. Gusts travel through the field.
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert;

uniform sampler2D blades : filter_linear_mipmap, repeat_disable;

#include "res://sky/cloud_shade.gdshaderinc"
#include "res://fx/weather/surfaces.gdshaderinc"

varying flat vec3 shade;
varying vec3 spot;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tip = 1.0 - UV.y;
	// A wave of wind running across the ground, and a small quick shiver on top.
	float wave = sin(dot(at.xz, vec2(0.23, 0.11)) - TIME * 1.7);
	float gust = smoothstep(0.1, 1.0, wave);
	float shiver = sin(TIME * 3.1 + at.x * 2.3 + at.z * 1.9);
	float bend = (0.05 + gust * 0.22 + shiver * 0.035) * tip * tip;
	VERTEX.x += bend;
	VERTEX.z += bend * 0.45;
	VERTEX.y -= gust * 0.08 * tip * tip;
	UV.x = (UV.x + floor(COLOR.a * 4.0)) * 0.25;
	shade = cloud_light(at);
	spot = at;
}

void fragment() {
	vec4 t = texture(blades, UV);
	// Dead grass under a low warm sun turns yellow by itself, so its own colour is kept grey.
	vec3 straw = t.rgb * COLOR.rgb;
	straw = mix(vec3(dot(straw, vec3(0.33))), straw, 0.55) * vec3(1.46, 1.44, 1.42);
	ALBEDO = pow(min(straw, vec3(1.0)), vec3(2.2)) * shade;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	// Lit as the ground is, from both sides, so no card shows as a dark flap.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	BACKLIGHT = ALBEDO * 0.15;
	ROUGHNESS = 1.0;
	vec3 albedo = ALBEDO;
	float rough = ROUGHNESS;
	float specular = 0.0;
	// Blades catch less than flat ground, their tips most.
	weather_surface(spot, mix(0.75, 0.98, 1.0 - UV.y), 0.62 - UV.y * 0.2, albedo, rough, specular);
	ALBEDO = albedo;
	BACKLIGHT = albedo * 0.15;
}
