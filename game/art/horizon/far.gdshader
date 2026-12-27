// The far picture ring: painted with its own light and haze, so it takes none from the scene.
shader_type spatial;
render_mode unshaded, fog_disabled, depth_prepass_alpha, cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float exposure = 1.0;

void fragment() {
	vec4 seen = texture(picture, UV);
	ALBEDO = seen.rgb * exposure;
	ALPHA = seen.a;
}
