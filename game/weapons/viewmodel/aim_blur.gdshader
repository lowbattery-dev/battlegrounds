shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
// Depth of field while aiming: what is close before the eye (stock, rear sight, hands, the tube of a
// telescope) goes soft, the front sight and the world stay sharp. Only pixels of the gun and the hands are
// softened; their depth tells them apart, because everything held is drawn pulled towards the eye.
// Drawn over the finished picture by aim_blur.gd, which also gives the distances.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
// The same value as view.gdshaderinc: how far the depth of held things was pulled in.
uniform float depth_scale = 0.2;
// Metres before the eye: wholly soft up to here, wholly sharp from here on.
uniform float soft_to = 0.25;
uniform float sharp_from = 0.45;
// The widest the blur gets, in screen heights, and how far the eye has come to the sights (0 to 1).
uniform float spread = 0.006;
uniform float amount = 0.0;

varying flat float near_depth;

void vertex() {
	// Only the part of the screen where near things lie at the sights: not the top, not the far sides.
	float up = mix(-1.0, 0.65, VERTEX.y * 0.5 + 0.5);
	POSITION = vec4(VERTEX.x * 0.75, up * sign(PROJECTION_MATRIX[1][1]), 0.0, 1.0);
	vec4 near_point = PROJECTION_MATRIX * vec4(0.0, 0.0, -0.0501, 1.0);
	near_depth = sign(near_point.z / near_point.w);
}

// How soft the pixel at "uv" is: 0 for the world and for held things far enough off.
float softness(vec2 uv, mat4 back) {
	float flat_depth = textureLod(depths, uv, 0.0).r * 2.0 - 1.0;
	float real = near_depth + (flat_depth - near_depth) / depth_scale;
	if (abs(real) > 1.0) {
		return 0.0;
	}
	vec4 at = back * vec4(uv * 2.0 - 1.0, real, 1.0);
	return 1.0 - smoothstep(soft_to, sharp_from, -at.z / at.w);
}

void fragment() {
	vec2 step_uv = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * spread * amount;
	float here = softness(SCREEN_UV, INV_PROJECTION_MATRIX);
	// Eight points on two rings round the pixel. Soft ones spread over their neighbours, the world too,
	// so that the outline of a near part melts as it would in a lens.
	const vec2 ring[8] = vec2[8](vec2(1.0, 0.0), vec2(0.0, 1.0), vec2(-1.0, 0.0), vec2(0.0, -1.0),
			vec2(0.39, 0.39), vec2(-0.39, 0.39), vec2(-0.39, -0.39), vec2(0.39, -0.39));
	// Most pixels are the world with nothing soft beside them: four looks tell, and they are left alone.
	if (here <= 0.0 && softness(SCREEN_UV + ring[0] * step_uv, INV_PROJECTION_MATRIX) + softness(SCREEN_UV + ring[1] * step_uv, INV_PROJECTION_MATRIX)
			+ softness(SCREEN_UV + ring[2] * step_uv, INV_PROJECTION_MATRIX) + softness(SCREEN_UV + ring[3] * step_uv, INV_PROJECTION_MATRIX) <= 0.0) {
		discard;
	}
	vec3 sum = vec3(0.0);
	float weight = 0.0;
	float covered = 0.0;
	for (int i = 0; i < 8; i++) {
		vec2 uv = SCREEN_UV + ring[i] * step_uv;
		float there = softness(uv, INV_PROJECTION_MATRIX);
		// A soft pixel takes in everything round it that is not sharp metal; a sharp or distant one only
		// takes what spills over from soft ones.
		float share = here > 0.0 ? max(there, here * 0.35) : there;
		sum += textureLod(screen, uv, 0.0).rgb * share;
		weight += share;
		covered += there;
	}
	if (weight <= 0.001) {
		discard;
	}
	vec3 middle = textureLod(screen, SCREEN_UV, 0.0).rgb;
	ALBEDO = (sum + middle * 0.5) / (weight + 0.5);
	ALPHA = max(here, covered * 0.125) * step(0.001, amount);
}
