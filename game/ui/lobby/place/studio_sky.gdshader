shader_type sky;
// What polished things on the soldier mirror: the soft box and the strip of the studio's lamps, the
// blue doorway behind him and a warm lamp at his side.

#include "res://ui/lobby/softbox.gdshaderinc"

void sky() {
	vec3 room = studio_around(EYEDIR, 0.16) * 0.7;
	vec3 door = vec3(0.12, 0.22, 0.45) * pow(max(dot(EYEDIR, normalize(vec3(-0.35, 0.15, -0.9))), 0.0), 6.0);
	vec3 lamp = vec3(1.4, 0.7, 0.25) * pow(max(dot(EYEDIR, normalize(vec3(0.9, 0.2, -0.2))), 0.0), 60.0);
	COLOR = room + door + lamp;
}
