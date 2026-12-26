// A muzzle flash card: one picture from the sheet, added on top, in the weapon's own view.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://weapons/viewmodel/view.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
// Which of the 8 x 4 pictures.
uniform float cell = 0.0;
uniform float strength = 1.0;
// A flat card seen edge on would show as a line, so side cards fade then.
uniform float edge_fade = 0.0;

void vertex() {
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

void fragment() {
	vec2 uv = (vec2(mod(cell, 8.0), floor(cell / 8.0)) + UV) / vec2(8.0, 4.0);
	float facing = mix(1.0, smoothstep(0.05, 0.4, abs(dot(NORMAL, VIEW))), edge_fade);
	ALBEDO = texture(atlas, uv).rgb * strength * facing;
}
