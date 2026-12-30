shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Light seen in the wet air: the lighthouse's flare (round) and the two beams that turn with it.

uniform vec3 colour = vec3(0.8, 0.9, 1.0);
uniform float strength = 1.0;
uniform bool round_one = true;

void vertex() {
	if (round_one) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

void fragment() {
	float shape;
	if (round_one) {
		float far = length(UV - 0.5) * 2.0;
		shape = exp(-far * far * 40.0) * 1.6 + exp(-far * 4.0) * 0.25;
		shape *= smoothstep(1.0, 0.7, far);
	} else {
		shape = pow(1.0 - UV.x, 1.6) * exp(-pow((UV.y - 0.5) * (7.0 - UV.x * 3.0), 2.0)) * 0.5;
	}
	ALBEDO = colour;
	ALPHA = clamp(shape * strength, 0.0, 1.0);
}
