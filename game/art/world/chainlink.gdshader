// Chain-link wire: a tiling picture cut out, over metres of fence.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D wire : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec4 t = texture(wire, UV * 2.0);
	ALBEDO = t.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.3;
	METALLIC = 0.6;
	ROUGHNESS = 0.5;
}
