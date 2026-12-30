shader_type spatial;
render_mode unshaded, cull_disabled;
// The small things on the floor, under the baked light of where they lie (in the instance).

#include "res://ui/lobby/place/light.gdshaderinc"

varying vec3 world;
varying vec3 face;
varying vec3 baked;
varying vec3 paint;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	baked = INSTANCE_CUSTOM.rgb;
	paint = COLOR.rgb;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 v = normalize(eye - world);
	vec3 n = normalize(face);
	n *= sign(dot(n, v) + 0.001);
	vec3 lamps = vec3(0.0);
	float lies = 0.0;
	float bumps = 0.0;
	for (int i = 0; i < LAMPS; i++) {
		vec3 to = lamp_at[i] - world;
		float d2 = dot(to, to) + 0.04;
		vec3 l = to * inversesqrt(d2);
		float w = dot(lamp_power[i], vec3(0.33)) / d2;
		lies += w * max(l.y, 0.0);
		bumps += w * max(dot(n, l), 0.0);
		lamps += lamp_power[i] / d2 * ggx(n, v, l, 0.3) * max(dot(n, l), 0.0);
	}
	float reached = clamp(dot(baked, vec3(2.0)), 0.0, 1.0);
	vec3 colour = paint * baked * clamp((bumps + 0.15) / (lies + 0.15), 0.35, 1.8) * 1.15 + lamps * 0.03 * reached;
	colour += BEAM_COLOUR * beam_power * through_door(world) * paint * max(dot(n, beam_from), 0.0);
	ALBEDO = film(hazed(colour, world, eye));
}
