// The harbour water that one can see into (the screen is read once, behind the water).
shader_type spatial;
render_mode unshaded, depth_draw_always;

#define REFRACT
uniform sampler2D screen_picture : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_picture : hint_depth_texture, repeat_disable, filter_nearest;
#include "water.gdshaderinc"
