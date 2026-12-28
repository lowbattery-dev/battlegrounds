// Gulls far off: each circles its own spot and beats its wings now and then. One with a perch
// (custom data gba, from its spot) glides down to it now and then, folds its wings and sits.
shader_type spatial;
render_mode unshaded, cull_disabled;

varying float out_along;

void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	vec3 perch = INSTANCE_CUSTOM.yzw;
	float out_at = abs(VERTEX.x);
	out_along = out_at;
	// 0 on the wing, 1 sitting.
	float down = 0.0;
	if (dot(perch, perch) > 0.0001) {
		float round_of = fract(TIME / (40.0 + seed * 25.0) + seed * 3.7);
		down = smoothstep(0.42, 0.62, round_of) - smoothstep(0.9, 1.0, round_of);
	}
	float fold = smoothstep(0.93, 1.0, down);
	float beat = sin(TIME * 6.0 + seed * 9.0) * smoothstep(-0.2, 0.6, sin(TIME * 0.5 + seed * 4.0));
	// Braking before it lands: quick strokes.
	beat = mix(beat, sin(TIME * 13.0), smoothstep(0.7, 0.85, down));
	vec3 body = VERTEX;
	body.y += out_at * (0.18 + 0.35 * beat) * (1.0 - fold);
	if (out_at > 0.041) {
		// Folded, the wings lie back along the sides with the tips over the tail.
		body.x = mix(body.x, sign(body.x) * (0.05 + (out_at - 0.04) * 0.02), fold);
		body.z = mix(body.z, body.z * 0.4 + (out_at - 0.04) * 0.42, fold);
		body.y += fold * 0.025;
	}
	// The head is at the front of the way it flies.
	body.xz = -body.xz;
	float a = TIME * (0.14 + seed * 0.07) + seed * 6.28;
	float r = 9.0 + seed * 16.0;
	vec3 at = vec3(cos(a) * r, sin(TIME * 0.3 + seed * 5.0) * 1.5, sin(a) * r);
	float heading = a;
	if (down > 0.0) {
		float rest = seed * 17.0 + sin(floor(TIME * 0.25 + seed * 8.0) * 4.1) * 0.6;
		heading = a + atan(sin(rest - a), cos(rest - a)) * smoothstep(0.55, 0.95, down);
		at = mix(at, perch, down);
		at.y += down * (1.0 - down) * 3.0;
	}
	mat3 turn = mat3(vec3(cos(heading), 0.0, sin(heading)), vec3(0.0, 1.0, 0.0), vec3(-sin(heading), 0.0, cos(heading)));
	VERTEX = turn * body + at;
}

void fragment() {
	vec3 white = vec3(0.7, 0.71, 0.7);
	vec3 grey = vec3(0.36, 0.39, 0.43);
	vec3 col = mix(white, grey, step(0.045, out_along));
	col = mix(col, vec3(0.05), smoothstep(0.58, 0.66, out_along));
	ALBEDO = col * (FRONT_FACING ? 1.0 : 0.72);
}
