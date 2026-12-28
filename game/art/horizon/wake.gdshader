// The white water astern of the ferry: two spreading arms and churned foam between, thinning.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

void fragment() {
	// astern: 0 at the boat, 1 at the end. across: -1 to 1.
	float astern = 1.0 - UV.x;
	float across = UV.y * 2.0 - 1.0;
	float spread = 0.14 + astern * 0.8;
	float arms = smoothstep(0.16, 0.0, abs(abs(across) - spread));
	float churn = smoothstep(0.3, 0.0, abs(across));
	float broken = smoothstep(0.42, 0.7, texture(noise, vec2(UV.x * 5.0 - TIME * 0.11, UV.y * 2.0)).r);
	ALBEDO = vec3(0.6, 0.65, 0.68);
	ALPHA = clamp((arms * 0.55 + churn * 0.9) * broken, 0.0, 1.0) * (1.0 - astern) * smoothstep(0.0, 0.05, astern);
}
