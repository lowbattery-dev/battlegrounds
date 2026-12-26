// A bar of dawn light in dusty air: brightest under the opening, soft at its sides and gone
// before it reaches the floor or the eye.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

void fragment() {
	float side = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x);
	float fall = smoothstep(0.0, 0.08, UV.y) * (1.0 - UV.y);
	float grain = 0.75 + 0.25 * sin(UV.x * 23.0 + sin(UV.x * 7.0 + TIME * 0.2) * 3.0);
	float near = clamp((-VERTEX.z - 0.5) * 0.4, 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.62, 0.36) * side * fall * grain * near * 0.11;
}
