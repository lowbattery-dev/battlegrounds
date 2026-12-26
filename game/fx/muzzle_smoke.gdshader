// Gun smoke at the muzzle: a soft moving picture in the weapon's own view.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://weapons/viewmodel/view.gdshaderinc"

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float cell = 32.0;
uniform float strength = 0.2;

void vertex() {
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

void fragment() {
	vec2 uv = (vec2(mod(cell, 16.0), floor(cell / 16.0)) + UV) / vec2(16.0, 8.0);
	vec4 tex = texture(atlas, uv);
	ALBEDO = vec3(0.44, 0.44, 0.45) + vec3(0.46, 0.41, 0.34) * tex.r;
	ALPHA = clamp(tex.a * strength * 1.5, 0.0, 1.0);
}
