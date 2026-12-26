// Tufts of dry grass on crossed cards, leaning in the wind. Lit as the ground is.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D blades : source_color, filter_linear_mipmap, repeat_disable;

#include "res://sky/cloud_shade.gdshaderinc"

varying flat vec3 shade;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tip = 1.0 - UV.y;
	float gust = sin(TIME * 1.1 + at.x * 0.21 + at.z * 0.17) * 0.5 + 0.7;
	VERTEX.x += sin(TIME * 2.6 + at.x * 1.7 + at.z * 1.3) * 0.11 * tip * tip * gust;
	VERTEX.z += cos(TIME * 2.1 + at.z * 1.9) * 0.06 * tip * tip * gust;
	shade = cloud_light(at);
}

void fragment() {
	vec4 t = texture(blades, UV);
	ALBEDO = t.rgb * COLOR.rgb * shade;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
