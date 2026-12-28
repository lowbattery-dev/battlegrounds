// Blue dusk over the ridge: the photographed winter sky, its firs and field taken away below the
// horizon (the game builds its own), the last orange light left where the sun has gone down, and
// the first stars high up.
shader_type sky;

uniform sampler2D picture : source_color, filter_linear, repeat_enable;
uniform float turn = 0.0;
uniform float energy = 1.0;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float u = (atan(d.x, -d.z) + turn) / TAU;
	// Never lower than six degrees up the photograph: below that the haze takes over.
	float low = 0.1;
	float h = max(d.y, low);
	vec3 col = textureLod(picture, vec2(u, acos(clamp(h, -1.0, 1.0)) / PI), 0.0).rgb;
	vec3 west = vec3(LIGHT0_DIRECTION.x, 0.0, LIGHT0_DIRECTION.z);
	float toward = max(dot(normalize(vec3(d.x, 0.0001, d.z)), normalize(west)), 0.0);
	// Below that height the sky is carried down into haze, warm on the sun's side.
	float down = 1.0 - smoothstep(-0.02, low, d.y);
	vec3 haze = mix(vec3(0.3, 0.38, 0.55), vec3(0.72, 0.5, 0.42), toward * toward);
	col = mix(col, haze, down);
	// Deeper overhead.
	col *= mix(vec3(1.0), vec3(0.62, 0.68, 0.86), smoothstep(0.05, 0.7, d.y));
	// The band of last light.
	float band = exp(-abs(d.y - 0.015) * 16.0);
	col += vec3(1.0, 0.42, 0.13) * band * pow(toward, 5.0) * 0.75;
	col += vec3(0.55, 0.22, 0.2) * exp(-abs(d.y - 0.09) * 14.0) * pow(toward, 2.0) * 0.22;
	col += vec3(1.0, 0.62, 0.3) * pow(max(dot(d, LIGHT0_DIRECTION), 0.0), 350.0) * 0.9;
	// Stars.
	vec3 cell = floor(d * 260.0);
	float n = hash(cell);
	if (n > 0.9975 && d.y > 0.2) {
		float round = 1.0 - smoothstep(0.2, 0.55, length(fract(d * 260.0) - 0.5));
		col += vec3(0.8, 0.85, 1.0) * round * smoothstep(0.2, 0.6, d.y) * (n - 0.9975) * 320.0 * (1.0 - toward * 0.6);
	}
	COLOR = col * energy;
}
