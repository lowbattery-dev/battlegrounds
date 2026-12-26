// Drifting snow: soft flakes that sway as they sink.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://fx/weather/falling.gdshaderinc"

uniform float now;
uniform vec3 box = vec3(14.0, 8.0, 14.0);
uniform vec3 travel;
uniform float size = 0.016;
uniform vec3 colour = vec3(0.86, 0.89, 0.95);
uniform float opacity = 0.85;

varying float alpha;

void vertex() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 ahead = -INV_VIEW_MATRIX[2].xyz;
	vec3 middle = eye + vec3(ahead.x * box.x * 0.3, box.y * 0.15, ahead.z * box.z * 0.3);
	float seed = INSTANCE_CUSTOM.w;
	vec3 sway = vec3(sin(now * (0.6 + seed) + seed * 40.0), sin(now * 1.7 + seed * 11.0) * 0.3,
			cos(now * (0.5 + seed * 0.8) + seed * 23.0)) * 0.28;
	vec3 p = wrapped(INSTANCE_CUSTOM.xyz * box + travel * (0.85 + 0.3 * seed) + sway, middle, box);
	float near_ = length(p - eye);
	float want = size * (0.6 + seed * 0.8);
	float big = max(want, near_ * 0.0016);
	alpha = opacity * min(want / big + 0.25, 1.0) * smoothstep(0.35, 1.0, near_);
	vec3 centre = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	VERTEX = centre + vec3((UV - 0.5) * big * 2.0, 0.0);
	if (p.y < roof_at(p.xz)) {
		alpha = 0.0;
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = colour;
	ALPHA = alpha * (1.0 - smoothstep(0.25, 1.0, d));
}
