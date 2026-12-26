// Gulls far off: each circles its own spot and beats its wings now and then.
shader_type spatial;
render_mode unshaded, cull_disabled;

void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	float beat = sin(TIME * 6.0 + seed * 9.0) * smoothstep(-0.2, 0.6, sin(TIME * 0.5 + seed * 4.0));
	VERTEX.y += abs(VERTEX.x) * (0.18 + 0.35 * beat);
	float a = TIME * (0.14 + seed * 0.07) + seed * 6.28;
	float r = 9.0 + seed * 16.0;
	mat3 turn = mat3(vec3(cos(a), 0.0, sin(a)), vec3(0.0, 1.0, 0.0), vec3(-sin(a), 0.0, cos(a)));
	VERTEX = turn * VERTEX + vec3(cos(a) * r, sin(TIME * 0.3 + seed * 5.0) * 1.5, sin(a) * r);
}

void fragment() {
	ALBEDO = vec3(0.62, 0.64, 0.66) * (FRONT_FACING ? 1.0 : 0.6);
}
