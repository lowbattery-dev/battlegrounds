// Standing water, damp floors and window glass, mirroring what is on the screen.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

#define MIRROR
#include "res://maps/common/puddles_body.gdshaderinc"
