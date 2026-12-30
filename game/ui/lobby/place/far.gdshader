shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
// The lighthouse and its rock, seen across the water at dusk.

#include "res://ui/lobby/place/light.gdshaderinc"

uniform vec3 colour = vec3(0.5);
uniform float glows = 0.0;

varying vec3 world;
varying vec3 face;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(face);
	float sky = 0.45 + 0.55 * max(dot(n, normalize(vec3(-0.5, 0.45, 0.6))), 0.0);
	float grain = 0.75 + 0.5 * texture(noise_map, world.xy * 0.31 + world.z * 0.13).r;
	vec3 lit = colour * vec3(0.12, 0.17, 0.28) * sky * grain;
	lit = mix(lit, evening(normalize(world - vec3(0.0, 1.2, 4.7))), 0.22);
	ALBEDO = film(lit + colour * glows);
}
