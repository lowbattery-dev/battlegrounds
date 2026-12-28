// The far picture ring: painted with its own light and haze, so it takes none from the scene.
shader_type spatial;
render_mode unshaded, fog_disabled, depth_prepass_alpha, cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float exposure = 1.0;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
// Which quarter of the ring this is, so that the cloud shadows run on round it.
uniform float quarter = 0.0;

void fragment() {
	vec4 seen = texture(picture, UV);
	// Shadows of the clouds, drifting slowly over the far shore.
	float over = texture(clouds, vec2((quarter + UV.x) * 1.25 + TIME * 0.0032, UV.y * 0.7 - TIME * 0.0009)).r;
	float shade = smoothstep(0.47, 0.66, over);
	ALBEDO = seen.rgb * exposure * mix(vec3(1.05, 1.03, 1.0), vec3(0.77, 0.8, 0.87), shade);
	ALPHA = seen.a;
}
