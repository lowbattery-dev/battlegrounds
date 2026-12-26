shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// See-through extras on the weapon: the sight's soft edge, and round puffs of smoke.

#include "res://weapons/viewmodel/view.gdshaderinc"

uniform float strength = 1.0;
// 1 shapes a square card into a ragged round puff.
uniform float puff = 0.0;
uniform float seed = 0.0;

void vertex() {
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	vec4 h = fract(sin(vec4(dot(cell, vec2(12.9, 78.2)), dot(cell + vec2(1.0, 0.0), vec2(12.9, 78.2)),
		dot(cell + vec2(0.0, 1.0), vec2(12.9, 78.2)), dot(cell + vec2(1.0), vec2(12.9, 78.2)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	float alpha = COLOR.a * strength;
	if (puff > 0.5) {
		float round_edge = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
		alpha *= round_edge * (0.35 + noise(UV * 4.0 + seed));
	}
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
