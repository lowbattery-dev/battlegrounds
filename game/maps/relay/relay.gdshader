// Relay's walls with winter on them: snow lies on whatever faces the open sky, is splashed up the
// foot of walls, and frost greys the rest. The work is in maps/common/surface.gdshaderinc.
shader_type spatial;
render_mode diffuse_lambert;

#define WINTER
#define FILL_OPEN vec3(0.3, 0.38, 0.6)
#define FILL_IN vec3(0.62, 0.52, 0.45)
#define LAMP_POWER 2.6
#include "res://maps/common/surface.gdshaderinc"
