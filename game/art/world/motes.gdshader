// Dust hanging in the sunlight under a roof: small soft specks that drift and fade.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

void vertex() {
	float seed = float(INSTANCE_ID) * 1.618;
	vec3 drift = vec3(sin(TIME * 0.13 + seed * 7.0), sin(TIME * 0.09 + seed * 3.0) * 0.6, cos(TIME * 0.11 + seed * 5.0));
	VERTEX = (INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz + drift * 0.35;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float fade = clamp((-VERTEX.z - 0.6) * 0.6, 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.85, 0.6) * max(1.0 - d, 0.0) * 0.22 * fade;
}
