// Birches and bushes cut out of the photograph the sky is made of, so they are lit as it was.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	vec4 t = texture(picture, UV);
	// Far copies would lose their twigs to the averaging, so the smaller the card the more they count.
	vec2 texel = UV * vec2(textureSize(picture, 0));
	float far = max(0.0, 0.5 * log2(max(dot(dFdx(texel), dFdx(texel)), dot(dFdy(texel), dFdy(texel)))));
	ALBEDO = t.rgb * COLOR.rgb;
	ALPHA = t.a * (1.0 + far * 0.3);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
