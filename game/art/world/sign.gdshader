// Painted boards, stencils and target faces, all cut from the one sheet of signs.
// Paint is dull; only the colour of a vertex or instance tints it.
shader_type spatial;
render_mode diffuse_lambert, depth_prepass_alpha;

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	vec4 paint = texture(sheet, UV);
	ALBEDO = paint.rgb * COLOR.rgb;
	ALPHA = paint.a;
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
}
