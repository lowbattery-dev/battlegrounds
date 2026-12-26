// The same water with screen reflections switched off: it only mirrors the surroundings
// picture and never reads the screen, so it costs next to nothing.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://maps/common/puddles_body.gdshaderinc"
