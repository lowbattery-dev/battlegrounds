shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Muzzle flame: the vertex colours added on top of the picture.

#include "res://weapons/viewmodel/view.gdshaderinc"

uniform float strength = 1.0;

void vertex() {
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

void fragment() {
	ALBEDO = COLOR.rgb * COLOR.a * strength * 1.3;
}
