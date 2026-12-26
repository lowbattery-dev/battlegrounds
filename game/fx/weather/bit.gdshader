// Sparks, placed each frame by bits.gd: the instance's place is the spark's and its first
// column the velocity. custom: y = how much of its life has gone, z = width, w = its own number.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform,
		fog_disabled, shadows_disabled;

#include "res://fx/weather/bits.gdshaderinc"

void vertex() {
	kind = 0.0;
	vec3 centre = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec2 flight = (VIEW_MATRIX * vec4(MODEL_MATRIX[0].xyz, 0.0)).xy;
	vec3 tint;
	float there;
	float body;
	VERTEX = bit_card(kind, centre, flight, INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w, VERTEX.xy, tint, there, body);
	colour = tint;
	cover = there;
	solid = body;
}
