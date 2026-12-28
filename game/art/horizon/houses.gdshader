// The houses in one material, under the map's sun. The tint's alpha says what a piece wears: 1 the
// rendered fronts (their own alpha below one marks a lit pane, which gives a warm light), 0.5 the
// tiles, 0 the slates.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tiles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slates : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tile_tone : source_color = vec3(0.44, 0.41, 0.39);
uniform vec3 slate_tone : source_color = vec3(0.56, 0.57, 0.58);
uniform float tone = 0.76;

void fragment() {
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	if (COLOR.a > 0.75) {
		vec4 seen = texture(picture, UV);
		ALBEDO = seen.rgb * COLOR.rgb * tone;
		EMISSION = seen.rgb * clamp((1.0 - seen.a) * 1.8, 0.0, 1.0);
	} else if (COLOR.a > 0.25) {
		ALBEDO = texture(tiles, UV).rgb * COLOR.rgb * tile_tone;
	} else {
		ALBEDO = texture(slates, UV).rgb * COLOR.rgb * slate_tone;
	}
}
