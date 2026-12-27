shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_back;
// The studio's dark floor: the lamps light a patch round the subject and cast its real shadow on it,
// darker still where it touches. Away from there it melts into the wall.

#include "res://ui/lobby/backdrop.gdshaderinc"

// Where something stands or hangs over the floor: x, z, half length along x, how dark.
uniform vec4 contact_a = vec4(0.0);
uniform vec4 contact_b = vec4(0.0);
uniform float contact_width = 0.14;
uniform float reach = 2.2;

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float touched(vec4 spot) {
	vec2 d = at - spot.xy;
	d.x = max(abs(d.x) - spot.z, 0.0);
	return spot.w * exp(-dot(d, d) / (contact_width * contact_width));
}

void fragment() {
	float lit = 1.0 - smoothstep(reach * 0.25, reach, length(at));
	float shade = (1.0 - touched(contact_a)) * (1.0 - touched(contact_b));
	float grain = 0.93 + 0.14 * studio_noise(at * 9.0);
	ALBEDO = vec3(0.03, 0.032, 0.035) * lit * shade * grain;
	ROUGHNESS = 0.9;
	EMISSION = studio_wall(SCREEN_UV, FRAGCOORD.xy) * mix(1.0, 0.55, lit) * mix(1.0, shade, lit);
}
