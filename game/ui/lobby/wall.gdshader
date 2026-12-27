shader_type spatial;
render_mode unshaded, cull_disabled;
// Fills the far plane with the studio's wall.

#include "res://ui/lobby/backdrop.gdshaderinc"

void fragment() {
	ALBEDO = studio_wall(SCREEN_UV, FRAGCOORD.xy);
}
