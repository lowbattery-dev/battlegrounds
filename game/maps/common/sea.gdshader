// Cold open water that mirrors the headlands and the sky, breaks into foam where it meets
// rock, and glitters under the sun.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always;

#define MIRROR
#include "res://fx/reflect_sea.gdshaderinc"
