// The solids of a map with baked light (Switchyard): the same wear as Drydock's walls, with broad
// patches that tiling cannot show through. The work is in surface.gdshaderinc.
shader_type spatial;
render_mode diffuse_lambert;

#define LARGE_PATCHES
#include "res://maps/common/surface.gdshaderinc"
