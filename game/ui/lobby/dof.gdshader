shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
// Depth of field for the studio: what is nearer or farther than the part in focus goes soft, as
// through a real lens. Read from the depth picture, so it follows the camera. Menus can afford it.

// source_color: the screen holds finished colours, which must come out again as they went in.
uniform sampler2D screen : hint_screen_texture, source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
// Metres from the camera to what is sharp, and how far either side of it stays sharp.
uniform float focus = 1.5;
uniform float sharp = 0.12;
// The widest blur, as a share of the picture's height, reached this many metres beyond the sharp part.
uniform float blur = 0.012;
uniform float falloff = 0.6;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// How soft the point at this place of the picture is, 0 to 1, negative in front of the focus.
float softness(vec2 at, mat4 back) {
	float raw = textureLod(depth, at, 0.0).r;
	vec4 seen = back * vec4(vec3(at, raw) * 2.0 - 1.0, 1.0);
	float away = -seen.z / seen.w - focus;
	return sign(away) * clamp((abs(away) - sharp) / falloff, 0.0, 1.0);
}

void fragment() {
	float mine = softness(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 colour = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float total = 1.0;
	float widest = blur * VIEWPORT_SIZE.y;
	float turn = fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584)))) * 6.2832;
	for (int i = 0; i < 22; i++) {
		float far = sqrt((float(i) + 0.5) / 22.0);
		float angle = float(i) * 2.39996 + turn;
		vec2 at = SCREEN_UV + vec2(cos(angle), sin(angle)) * far * widest / VIEWPORT_SIZE;
		float other = softness(at, INV_PROJECTION_MATRIX);
		// A soft thing in front spreads over a sharp one; a soft thing behind does not.
		float spread = other < mine ? abs(other) : min(abs(other), abs(mine));
		float weight = smoothstep(far - 0.15, far + 0.05, spread);
		colour += textureLod(screen, at, abs(other) * 1.2).rgb * weight;
		total += weight;
	}
	ALBEDO = colour / total;
}
