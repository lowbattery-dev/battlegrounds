// Fills the view of the camera looking straight down with the height of whatever it sees,
// read from the depth picture and packed into red (coarse) and green (fine).
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

void fragment() {
	float d = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	float height = -16.0;
	if (d > 0.000001) {
		vec4 view = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
		height = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).y;
	}
	float code = floor(clamp((height + 16.0) * 256.0, 0.0, 16383.0));
	// Kept in the upper half of each byte, where the viewport stores a colour exactly as given.
	ALBEDO = vec3(128.0 + floor(code / 128.0), 128.0 + mod(code, 128.0), 0.0) / 255.0;
}
