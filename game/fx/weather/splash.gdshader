// Where drops land: a ring spreading on the ground and a little crown thrown up, on whatever
// the sky can see there: earth, roofs, crates and the sea.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

#include "res://fx/weather/falling.gdshaderinc"

uniform float now;
uniform float reach = 11.0;
uniform vec3 colour = vec3(0.7, 0.76, 0.84);
uniform float opacity = 0.3;

varying float age;
varying float kind;
varying float turn;

void vertex() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec2 ahead = -INV_VIEW_MATRIX[2].xz;
	float life = 0.26 + 0.12 * INSTANCE_CUSTOM.w;
	float t = now / life + INSTANCE_CUSTOM.z * 17.0;
	age = fract(t);
	// A new spot each time round.
	vec2 spot = fract(INSTANCE_CUSTOM.xy + floor(t) * vec2(0.7548777, 0.569840));
	vec3 box = vec3(reach * 2.0, 1.0, reach * 2.0);
	vec3 middle = eye + vec3(ahead.x, 0.0, ahead.y) * reach * 0.55;
	vec3 p = wrapped(vec3(spot.x, 0.0, spot.y) * box, middle, box);
	p.y = roof_at(p.xz) + 0.012;
	kind = UV2.x;
	turn = INSTANCE_CUSTOM.w * 40.0 + floor(t) * 2.4;
	vec3 at;
	if (kind < 0.5) {
		float r = 0.012 + age * (0.045 + 0.03 * INSTANCE_CUSTOM.w);
		at = p + vec3(VERTEX.x, 0.0, VERTEX.y) * r * 2.0;
	} else {
		vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
		float tall = sin(min(age * 1.7, 1.0) * PI) * (0.07 + 0.08 * INSTANCE_CUSTOM.w);
		at = p + side * VERTEX.x * (0.03 + age * 0.08) + vec3(0.0, (VERTEX.y + 0.5) * tall, 0.0);
	}
	// None on what is above the eye: a ring seen from below hangs in the air.
	if (p.y > eye.y - 0.2 || eye.y - p.y > 8.0) {
		at = eye;
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float shape;
	if (kind < 0.5) {
		float r = length(c);
		// A broken ring, not a drawn circle.
		float round_ = atan(c.y, c.x);
		shape = smoothstep(0.5, 0.78, r) * (1.0 - smoothstep(0.82, 1.0, r))
				* smoothstep(-0.35, 0.8, sin(round_ * 3.0 + turn) + sin(round_ * 5.0 - turn * 1.7) * 0.6);
	} else {
		// A few spikes of water.
		float spikes = pow(abs(cos(c.x * 7.0)), 4.0);
		shape = spikes * smoothstep(1.0, 0.2, abs(c.x)) * (1.0 - smoothstep(-0.2, 1.0, -c.y));
	}
	ALBEDO = colour;
	ALPHA = shape * opacity * (1.0 - age) * (1.0 - age * 0.6) * (kind < 0.5 ? 1.0 : 1.5);
}
