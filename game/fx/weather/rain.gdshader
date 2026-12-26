// Falling rain: thin streaks lying along the way the drops move.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://fx/weather/falling.gdshaderinc"

uniform vec3 box = vec3(14.0, 9.0, 14.0);
// How far the rain has fallen and drifted since it began.
uniform vec3 travel;
uniform vec3 way = vec3(0.1, -1.0, 0.0);
uniform float streak = 0.4;
uniform float width = 0.006;
uniform vec3 colour = vec3(0.66, 0.72, 0.8);
uniform float opacity = 0.3;

varying float alpha;

void vertex() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 ahead = -INV_VIEW_MATRIX[2].xyz;
	vec3 middle = eye + vec3(ahead.x * box.x * 0.25, box.y * 0.2, ahead.z * box.z * 0.25);
	vec3 p = wrapped(INSTANCE_CUSTOM.xyz * box + travel, middle, box);
	float near_ = length(p - eye);
	// UV.y runs from the tail (0) to the head (1) of the streak.
	vec3 at = p - way * streak * (1.0 - UV.y) * (0.7 + 0.6 * INSTANCE_CUSTOM.w);
	vec3 side = normalize(cross(way, eye - at));
	// Never thinner than about a dot, or the rain flickers; fade it instead.
	float thin = max(width, near_ * 0.0011);
	at += side * (UV.x - 0.5) * thin;
	alpha = opacity * (width / thin * 0.5 + 0.5) * smoothstep(0.5, 1.6, near_) * (0.5 + INSTANCE_CUSTOM.w);
	if (p.y < roof_at(p.xz)) {
		alpha = 0.0;
		at = eye;
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	ALBEDO = colour;
	ALPHA = alpha * (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.6, UV.y) * (1.0 - smoothstep(0.85, 1.0, UV.y));
}
