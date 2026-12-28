// The fronts of the houses: the rendered picture under the map's sun; alpha below one marks a lit
// pane, which gives its own warm light.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float tone = 0.76;

void fragment() {
	vec4 seen = texture(picture, UV);
	ALBEDO = seen.rgb * COLOR.rgb * tone;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	EMISSION = seen.rgb * clamp((1.0 - seen.a) * 1.8, 0.0, 1.0);
}
