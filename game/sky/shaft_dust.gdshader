// Specks of dust drifting inside a light shaft, bright only while they are in it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 colour : source_color = vec3(1.0, 0.86, 0.62);
uniform vec2 opening = vec2(1.0, 0.7);
uniform float deep = 5.0;
uniform vec2 lean = vec2(0.0, -0.4);

varying float shine;

void vertex() {
	// Each speck has its own slow round, wrapped so that it never leaves the beam.
	float seed = float(INSTANCE_ID);
	vec3 q = fract(vec3(seed * 0.618, seed * 0.414, seed * 0.732) + TIME * vec3(0.011, -0.017, 0.006)
			+ sin(TIME * 0.23 + seed * vec3(5.0, 7.0, 11.0)) * 0.03);
	float z = q.z * deep;
	vec3 at = vec3((q.xy - 0.5) * opening * 0.8 + lean * z, z);
	shine = (1.0 - smoothstep(0.25, 0.5, abs(q.x - 0.5))) * (1.0 - smoothstep(0.25, 0.5, abs(q.y - 0.5))) * (1.0 - q.z * 0.7);
	MODELVIEW_MATRIX = VIEW_MATRIX * MODEL_MATRIX;
	vec4 seen = MODELVIEW_MATRIX * vec4(at, 1.0);
	seen.xy += VERTEX.xy;
	POSITION = PROJECTION_MATRIX * seen;
	shine *= clamp((-seen.z - 0.5) * 0.8, 0.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = colour * max(1.0 - d, 0.0) * shine * 0.45;
}
