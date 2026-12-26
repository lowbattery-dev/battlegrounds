// Embers, ash and drops of water, which nothing needs to collide with: the shader works out
// where each is from the time since it was born (the storage is that of fx/particles.gd).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform,
		fog_disabled, shadows_disabled;

#include "res://fx/weather/bits.gdshaderinc"

uniform float now;
uniform vec3 wind = vec3(0.6, 0.0, 0.25);

// custom: x = kind, y = the height it cannot fall below, w = its own number.
void vertex() {
	float t = now - MODEL_MATRIX[1].x;
	float life = MODEL_MATRIX[1].y;
	kind = INSTANCE_CUSTOM.x;
	float seed = INSTANCE_CUSTOM.w;
	if (t < 0.0 || t >= life) {
		VERTEX = vec3(0.0);
		cover = 0.0;
	} else {
		float drag = max(MODEL_MATRIX[2].x, 0.05);
		bool light_ = kind < 2.5;
		vec3 settle = (light_ ? wind : vec3(0.0)) + vec3(0.0, -MODEL_MATRIX[1].z / drag, 0.0);
		vec3 extra = MODEL_MATRIX[0].xyz - settle;
		float fade = exp(-drag * t);
		vec3 at = MODEL_MATRIX[3].xyz + settle * t + extra * (1.0 - fade) / drag;
		if (light_) {
			// The hot air lifts them at first, and its eddies turn them.
			float grown = 1.0 - exp(-t * 1.2);
			at.y += grown * (1.2 + seed * 1.8);
			at += vec3(sin(t * 2.1 + seed * 31.0) + sin(t * 4.7 + seed * 7.0) * 0.4,
					sin(t * 1.6 + seed * 13.0) * 0.6,
					cos(t * 1.8 + seed * 19.0) + cos(t * 4.1 + seed * 3.0) * 0.4) * 0.4 * grown;
		}
		if (at.y < INSTANCE_CUSTOM.y) {
			at.y = INSTANCE_CUSTOM.y;
		}
		vec3 centre = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		vec2 flight = (VIEW_MATRIX * vec4(settle + extra * fade, 0.0)).xy;
		vec3 tint;
		float there;
		float body;
		VERTEX = bit_card(kind, centre, flight, t / life, MODEL_MATRIX[2].y, seed, VERTEX.xy, tint, there, body);
		colour = tint;
		cover = there;
		solid = body;
	}
}
