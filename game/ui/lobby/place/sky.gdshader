shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// The evening beyond the great doors.

#include "res://ui/lobby/place/light.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// From the floor's own height, so that the mirror sees the same sky.
	vec3 d = normalize(world - vec3(0.0, 1.2, 4.7));
	ALBEDO = film(evening(vec3(d.x, abs(d.y), d.z)));
}
