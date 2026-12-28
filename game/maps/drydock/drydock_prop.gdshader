// The things that dress Drydock: photographed colour, bumps and roughness, lit by the same baked sky
// and lamp light as the walls behind them. The baked light is read at the corners (the things are
// finely made), and bumps only near by.
shader_type spatial;
render_mode diffuse_lambert, cull_back;

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D arm_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler3D light_volume : filter_linear, repeat_disable;
uniform vec3 light_from;
uniform vec3 light_span;
#include "res://sky/cloud_shade.gdshaderinc"

// The light that falls from sky and lamps; a: how open to the sky.
varying vec4 glow;
varying vec3 paint;
varying vec3 cloud;

void vertex() {
	vec3 spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec4 baked = textureLod(light_volume, (spot + facing * 0.3 - light_from) / light_span, 0.0);
	float indoors = 1.0 - smoothstep(0.08, 0.65, baked.a);
	vec3 fill = mix(vec3(0.68, 0.77, 0.98), vec3(0.46, 0.45, 0.45), indoors);
	glow = vec4(baked.rgb * 2.0 * 3.9 + fill * 0.75, smoothstep(0.2, 0.7, baked.a));
	paint = pow(COLOR.rgb, vec3(2.2)) * 0.8;
	cloud = cloud_light(spot);
}

void fragment() {
	vec3 col = texture(albedo_tex, UV).rgb * paint;
	vec3 arm = texture(arm_tex, UV).rgb;
	ALBEDO = col * cloud;
	EMISSION = col * glow.rgb;
	ROUGHNESS = clamp(max(arm.g, 0.6 * (1.0 - glow.a)), 0.3, 1.0);
	METALLIC = arm.b * mix(0.25, 1.0, glow.a) * 0.7;
	SPECULAR = 0.35;
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.3;
	// Past 16 m a thing's bumps are smaller than a dot.
	float away = length(VERTEX);
	if (away < 16.0) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 1.2 * (1.0 - smoothstep(12.0, 16.0, away));
	}
}
